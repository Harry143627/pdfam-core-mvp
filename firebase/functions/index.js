const { onCall, onRequest, HttpsError } = require('firebase-functions/v2/https');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const Stripe = require('stripe');
const crypto = require('crypto');
const { defineSecret } = require('firebase-functions/params');
const { RtcTokenBuilder, RtcRole } = require('agora-token');

const AGORA_APP_CERTIFICATE = defineSecret('AGORA_APP_CERTIFICATE');

initializeApp();
const db = getFirestore();

const REGION = 'us-central1';
const hooks = {}; // filled by m4.js
const SITE = 'https://pdfam-e9erit.web.app';

function stripeClient() {
  return new Stripe(process.env.STRIPE_SECRET_KEY);
}

// True when Stripe says an id (account, customer, session) doesn't exist, e.g. an id saved in test mode.
function isMissingResource(e) {
  if (!e) return false;
  const msg = String(e.message || '');
  return e.code === 'resource_missing' || e.statusCode === 404 ||
    /No such (account|customer|checkout|payment)|resource_missing|does not exist|not.*(connected|have access)/i.test(msg);
}

const MAX_GIFT_CENTS = 25000;      // $250 per Love Token
const MAX_DAILY_CENTS = 50000;     // $500 per sender per rolling 24h
const FEE_RATE = 0.04;

function requireAuth(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError('unauthenticated', 'Please sign in first.');
  }
  return request.auth.uid;
}

function normalizeHandle(h) {
  return String(h || '').trim().replace(/^@+/, '').toLowerCase();
}

// Returns { uid, data } or null. Never exposes private fields to callers.
async function findUserByHandle(handleRaw) {
  const h = normalizeHandle(handleRaw);
  if (!h || h.length > 60) return null;
  const users = db.collection('users');
  const withHandle = (uid, data) => ({
    uid,
    data: { ...data, _orig_user_handle: data.user_handle || '', user_handle: data.user_handle || h },
  });
  const loadUser = async (uid) => {
    if (!uid || typeof uid !== 'string') return null;
    const s = await users.doc(uid).get();
    return s.exists ? withHandle(s.id, s.data()) : null;
  };
  const variants = [h, '@' + h];

  // 1. users.user_handle (with and without "@")
  for (const candidate of variants) {
    const snap = await users.where('user_handle', '==', candidate).limit(1).get();
    if (!snap.empty) return withHandle(snap.docs[0].id, snap.docs[0].data());
  }
  // 2. publicProfiles.handle
  for (const candidate of variants) {
    const snap = await db.collection('publicProfiles').where('handle', '==', candidate).limit(1).get();
    if (!snap.empty) {
      const d = snap.docs[0];
      const u = (await loadUser(d.get('uid'))) || (await loadUser(d.id));
      if (u) return u;
    }
  }
  // 3. usernames (doc id or handle field)
  for (const id of variants) {
    const s = await db.collection('usernames').doc(id).get();
    if (s.exists) {
      const u = (await loadUser(s.get('uid'))) || (await loadUser(s.get('user_id')));
      if (u) return u;
    }
  }
  for (const candidate of variants) {
    const snap = await db.collection('usernames').where('handle', '==', candidate).limit(1).get();
    if (!snap.empty) {
      const u = await loadUser(snap.docs[0].get('uid'));
      if (u) return u;
    }
  }
  // 4. Case-insensitive scan (small collections only)
  const scan = async (col, field, resolve) => {
    const c = db.collection(col);
    const count = (await c.count().get()).data().count;
    if (count >= 2000) return null;
    const all = await c.select(field).get();
    for (const d of all.docs) {
      if (normalizeHandle(d.get(field)) === h) {
        const u = await resolve(d);
        if (u) return u;
      }
    }
    return null;
  };
  return (
    (await scan('users', 'user_handle', (d) => loadUser(d.id))) ||
    (await scan('publicProfiles', 'handle', async (d) => {
      const full = await d.ref.get();
      return (await loadUser(full.get('uid'))) || (await loadUser(d.id));
    })) ||
    (await scan('usernames', 'handle', async (d) => {
      const full = await d.ref.get();
      return loadUser(full.get('uid'));
    })) ||
    null
  );
}

function displayHandle(data, fallback) {
  const h = normalizeHandle(data && data.user_handle) ||
    normalizeHandle(data && data.public_handle) ||
    normalizeHandle(data && data.username_handle) ||
    normalizeHandle(fallback);
  return h ? '@' + h : '';
}

// Handle priority: users.user_handle, else publicProfiles.handle, else usernames.handle, else searched text.
async function resolveHandle(user, searched) {
  let h = normalizeHandle(user.data && user.data._orig_user_handle);
  if (h) return '@' + h;
  try {
    const p = await db.collection('publicProfiles').doc(user.uid).get();
    h = p.exists ? normalizeHandle(p.get('handle')) : '';
    if (!h) {
      const q = await db.collection('publicProfiles').where('uid', '==', user.uid).limit(1).get();
      h = q.empty ? '' : normalizeHandle(q.docs[0].get('handle'));
    }
    if (!h) {
      const q = await db.collection('usernames').where('uid', '==', user.uid).limit(1).get();
      h = q.empty ? '' : normalizeHandle(q.docs[0].get('handle') || q.docs[0].id);
    }
  } catch (e) { /* fall through to searched text */ }
  return '@' + (h || normalizeHandle(searched));
}

// ---------- Accounts v2 helpers ----------
// A v2 recipient is "verified" when its stripe_transfers capability is active and
// the account has no currently_due / past_due requirements.
function v2Verified(account) {
  const recipient = account && account.configuration && account.configuration.recipient;
  const caps = recipient && recipient.capabilities;
  const transfers = caps && caps.stripe_balance && caps.stripe_balance.stripe_transfers;
  const transfersActive = !!transfers && transfers.status === 'active';
  const deadline = account && account.requirements && account.requirements.summary &&
    account.requirements.summary.minimum_deadline;
  const due = !!deadline && (deadline.status === 'currently_due' || deadline.status === 'past_due');
  return { verified: transfersActive && !due, transfersActive, requirementsDue: due };
}

const V2_INCLUDE = ['configuration.recipient', 'requirements'];

// Marks a love token completed (once) and, for live love tokens, posts a "token" message.
async function completeLoveToken(ref, paymentIntentId) {
  const info = await db.runTransaction(async (tx) => {
    const doc = await tx.get(ref);
    if (!doc.exists || doc.get('status') === 'completed') return null;
    tx.update(ref, {
      status: 'completed',
      completed_at: FieldValue.serverTimestamp(),
      payment_intent_id: paymentIntentId || '',
    });
    return {
      live: doc.get('live_session_id') || '',
      senderUid: doc.get('sender_uid') || '',
      senderHandle: doc.get('sender_handle') || '',
      amount: doc.get('amount_cents') || 0,
    };
  });
  if (info && info.live) {
    try {
      const dollars = info.amount / 100;
      const txt = Number.isInteger(dollars) ? String(dollars) : dollars.toFixed(2);
      await db.collection('liveMessages').doc('token_' + ref.id).set({
        session_id: info.live,
        sender_uid: info.senderUid,
        sender_handle: info.senderHandle,
        text: `${info.senderHandle} sent a $${txt} love token`,
        type: 'token',
        deleted: false,
        created_at: FieldValue.serverTimestamp(),
      });
    } catch (e) {
      console.error('live token message failed', e.code || '', String(e.message || '').split(String.fromCharCode(10))[0]);
    }
  }
  return !!info;
}

// ---------- 1. createPayoutOnboardingLink ----------
exports.createPayoutOnboardingLink = onCall(
  { region: REGION },
  async (request) => {
    const uid = requireAuth(request);
    const stripe = stripeClient();
    const ref = db.collection('stripePrivate').doc(uid);
    const snap = await ref.get();
    let accountId = snap.exists ? snap.get('stripe_account_id') : null;
    try {
      if (!accountId) {
        const userSnap = await db.collection('users').doc(uid).get();
        const handle = userSnap.exists && userSnap.get('user_handle')
          ? displayHandle(userSnap.data())
          : 'PDFAM member';
        const email = request.auth.token && request.auth.token.email;
        const account = await stripe.v2.core.accounts.create({
          ...(email ? { contact_email: email } : {}),
          display_name: handle,
          dashboard: 'express',
          identity: { country: 'us', entity_type: 'individual' },
          configuration: {
            recipient: {
              capabilities: { stripe_balance: { stripe_transfers: { requested: true } } },
            },
          },
          defaults: {
            currency: 'usd',
            responsibilities: { fees_collector: 'application', losses_collector: 'application' },
          },
          metadata: { firebase_uid: uid },
        });
        accountId = account.id;
        await ref.set(
          { stripe_account_id: accountId, api: 'v2', created_at: FieldValue.serverTimestamp() },
          { merge: true }
        );
        // Best effort: manual payouts so love tokens stay in the PDFAM balance until withdrawal.
        try {
          await stripe.balanceSettings.update(
            { payments: { payouts: { schedule: { interval: 'manual' } } } },
            { stripeAccount: accountId }
          );
        } catch (e) {
          console.warn('manual payout schedule not set', e.code || '', String(e.message || '').split('\n')[0]);
        }
      }
      const link = await stripe.v2.core.accountLinks.create({
        account: accountId,
        use_case: {
          type: 'account_onboarding',
          account_onboarding: {
            refresh_url: `${SITE}/stripe-return.html?flow=onboarding&status=refresh`,
            return_url: `${SITE}/stripe-return.html?flow=onboarding&status=done`,
          },
        },
      });
      return { url: link.url };
    } catch (e) {
      console.error('createPayoutOnboardingLink failed', e.type || '', e.code || '', e.message);
      throw new HttpsError('internal', 'Could not start payout setup: ' + String(e.message || 'unknown error').split('\n')[0].slice(0, 200));
    }
  }
);

// ---------- 2. refreshPayoutStatus ----------
exports.refreshPayoutStatus = onCall(
  { region: REGION },
  async (request) => {
    const uid = requireAuth(request);
    const ref = db.collection('stripePrivate').doc(uid);
    const snap = await ref.get();
    const accountId = snap.exists ? snap.get('stripe_account_id') : null;
    if (!accountId) {
      return { verified: false, charges_enabled: false, payouts_enabled: false, has_account: false };
    }
    try {
      const account = await stripeClient().v2.core.accounts.retrieve(accountId, { include: V2_INCLUDE });
      const { verified, transfersActive, requirementsDue } = v2Verified(account);
      await ref.set(
        {
          transfers_active: transfersActive,
          requirements_due: requirementsDue,
          verified,
          updated_at: FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      await db.collection('users').doc(uid).set({ verified_beneficiary: verified || (await hooks.payoutHold(uid)).anyVerified }, { merge: true });
      return { verified, transfers_active: transfersActive, requirements_due: requirementsDue, has_account: true };
    } catch (e) {
      if (isMissingResource(e)) {
        return { verified: false, charges_enabled: false, payouts_enabled: false, has_account: false };
      }
      console.error('refreshPayoutStatus failed', e.type || '', e.code || '', e.message);
      throw new HttpsError('internal', 'Could not refresh payout status: ' + String(e.message || 'unknown error').split('\n')[0].slice(0, 200));
    }
  }
);

// ---------- 3. lookupHandle ----------
exports.lookupHandle = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const user = await findUserByHandle(request.data && request.data.handle);
  if (!user) return { found: false };
  if (user.uid === uid) return { found: false, self: true };
  return {
    found: true,
    uid: user.uid,
    handle: await resolveHandle(user, request.data && request.data.handle),
    profile_image_url: user.data.profile_image_url || '',
    verified: user.data.verified_beneficiary === true,
  };
});

// ---------- 4. createLoveTokenCheckout ----------
exports.createLoveTokenCheckout = onCall(
  { region: REGION },
  async (request) => {
    const uid = requireAuth(request);
    const data = request.data || {};
    const amount = data.amountCents;
    if (!Number.isInteger(amount) || amount < 100) {
      throw new HttpsError('invalid-argument', 'The minimum Love Token is $1.00.');
    }
    if (amount > MAX_GIFT_CENTS) {
      throw new HttpsError('invalid-argument', 'The maximum Love Token is $250.');
    }
    const note = data.note == null ? '' : String(data.note);
    if (note.length > 500) {
      throw new HttpsError('invalid-argument', 'Note must be 500 characters or fewer.');
    }
    if (!data.recipientHandle || typeof data.recipientHandle !== 'string') {
      throw new HttpsError('invalid-argument', 'Recipient handle is required.');
    }

    // A memorial @handle pays the family steward's own connected account.
    let memorialId = '', memorialHandle = '';
    let recipient = null;
    const nameKey = normalizeHandle(data.recipientHandle);
    if (/^[a-z0-9_.]{3,20}$/.test(nameKey)) {
      const n = await db.collection('usernames').doc(nameKey).get();
      if (n.exists && n.get('type') === 'memorial') {
        const m = await db.collection('memorialPages').doc(String(n.get('memorial_id'))).get();
        if (m.exists && m.get('frozen') === true) {
          throw new HttpsError('failed-precondition', 'Love Tokens are paused on this page for now.');
        }
        const s = m.exists ? await db.collection('users').doc(m.get('steward_uid')).get() : null;
        if (s && s.exists) {
          memorialId = m.id;
          memorialHandle = '@' + nameKey;
          recipient = { uid: s.id, data: s.data() };
        }
      }
    }
    recipient = recipient || (await findUserByHandle(data.recipientHandle));
    if (!recipient) throw new HttpsError('not-found', 'No member found with that handle.');
    const notReady = memorialId ? 'Love Tokens open once the family finishes payout setup.' : "This member hasn't finished setting up payouts yet.";

    // Optional: contribution to a Care Pool in a chat thread.
    let poolId = '';
    if (data.poolId) {
      const p = await db.collection('carePools').doc(strArg(data.poolId, 'poolId')).get();
      const today = new Date(Date.now() - 12 * 3600e3).toISOString().slice(0, 10);
      if (!p.exists || p.get('status') !== 'open' || (p.get('end_date') && p.get('end_date') < today)) {
        throw new HttpsError('failed-precondition', 'This Care Pool is closed.');
      }
      if (p.get('recipient_uid') !== recipient.uid) throw new HttpsError('failed-precondition', 'Please contribute from the Care Pool card.');
      poolId = p.id;
    }
    if (recipient.uid === uid) throw new HttpsError('failed-precondition', "You can't send a love token to yourself.");

    // Optional: love token sent during a live session.
    let liveSessionId = '';
    if (data.liveSessionId != null && data.liveSessionId !== '') {
      if (typeof data.liveSessionId !== 'string') {
        throw new HttpsError('invalid-argument', 'Invalid live session.');
      }
      const liveSnap = await db.collection('liveSessions').doc(data.liveSessionId).get();
      if (!liveSnap.exists) throw new HttpsError('not-found', 'Live session not found.');
      if (liveSnap.get('status') !== 'live') {
        throw new HttpsError('failed-precondition', 'This live has ended.');
      }
      const featured = normalizeHandle(liveSnap.get('featured_handle'));
      let expectedUid = liveSnap.get('host_uid');
      if (featured) {
        const f = await findUserByHandle(featured);
        if (!f) throw new HttpsError('failed-precondition', 'The featured member could not be found.');
        expectedUid = f.uid;
      }
      if (recipient.uid !== expectedUid) {
        throw new HttpsError(
          'failed-precondition',
          featured
            ? 'During this live, love tokens go to the featured member.'
            : 'During this live, love tokens go to the host.'
        );
      }
      liveSessionId = liveSnap.id;
    }

    // The sender only needs to be signed in: no Financial Activation, verification or Stripe account required.
    const senderSnap = await db.collection('users').doc(uid).get();
    const senderHandle = senderSnap.exists && senderSnap.get('user_handle')
      ? displayHandle(senderSnap.data())
      : 'A member';
    const recipientHandle = memorialHandle || displayHandle(recipient.data);

    const priv = await db.collection('stripePrivate').doc(recipient.uid).get();
    const accountId = priv.exists ? priv.get('stripe_account_id') : null;
    if (!accountId) throw new HttpsError('failed-precondition', notReady);

    // Rolling 24h sender limit (completed + pending Love Tokens).
    const sinceMs = Date.now() - 24 * 60 * 60 * 1000;
    const recent = await db.collection('loveTokens').where('sender_uid', '==', uid).get();
    let last24 = 0;
    recent.forEach((d) => {
      const st = d.get('status');
      if (st !== 'completed' && st !== 'pending') return;
      const c = d.get('created_at');
      const ms = c && typeof c.toMillis === 'function' ? c.toMillis() : 0;
      if (ms < sinceMs) return;
      const g = d.get('gift_cents');
      const a = Number.isFinite(g) ? g : d.get('amount_cents');
      last24 += Number.isFinite(a) ? a : 0;
    });
    if (last24 + amount > MAX_DAILY_CENTS) {
      throw new HttpsError('resource-exhausted', "You've reached the $500 daily Love Token limit. Please try again tomorrow.");
    }

    const stripe = stripeClient();
    let account;
    try {
      account = await stripe.v2.core.accounts.retrieve(accountId, { include: V2_INCLUDE });
    } catch (e) {
      console.error('account retrieve failed', e.type || '', e.code || '', String(e.message || '').split('\n')[0]);
      if (isMissingResource(e)) {
        throw new HttpsError('failed-precondition', notReady);
      }
      throw new HttpsError('failed-precondition', "This member can't receive Love Tokens right now. Please try again later.");
    }
    if (!v2Verified(account).verified) {
      throw new HttpsError('failed-precondition', notReady);
    }

    // Sender pays the 4% PDFAM fee on top; the recipient receives 100% of the gift.
    const fee = Math.round(amount * FEE_RATE);
    const charge = amount + fee;
    const net = amount;

    const tokenRef = db.collection('loveTokens').doc();
    await tokenRef.set({
      sender_uid: uid,
      recipient_uid: recipient.uid,
      participants: [uid, recipient.uid],
      sender_handle: senderHandle,
      recipient_handle: recipientHandle,
      amount_cents: amount,
      gift_cents: amount,
      fee_cents: fee,
      total_cents: charge,
      net_cents: net,
      charge_cents: charge,
      note,
      status: 'pending',
      checkout_session_id: '',
      created_at: FieldValue.serverTimestamp(),
      completed_at: null,
      ...(liveSessionId ? { live_session_id: liveSessionId } : {}),
      ...(poolId ? { pool_id: poolId } : {}),
      ...(memorialId ? { memorial_id: memorialId } : {}),
    });

    try {
      const session = await stripe.checkout.sessions.create({
        mode: 'payment',
        line_items: [
          {
            quantity: 1,
            price_data: {
              currency: 'usd',
              unit_amount: charge,
              product_data: { name: `PDFAM Love Token to ${recipientHandle}` },
            },
          },
        ],
        payment_intent_data: {
          application_fee_amount: fee,
          transfer_data: { destination: accountId },
          description: 'PDFAM Love Token',
          statement_descriptor_suffix: 'LOVE TOKEN',
          metadata: { love_token_id: tokenRef.id, sender_uid: uid, recipient_uid: recipient.uid, ...(poolId ? { pool_id: poolId } : {}) },
        },
        // No payment_method_types: dynamic methods keep Apple Pay / Google Pay available.
        payment_method_options: { card: { request_three_d_secure: 'automatic' } },
        metadata: { love_token_id: tokenRef.id, ...(poolId ? { pool_id: poolId } : {}), ...(memorialId ? { memorial_id: memorialId } : {}) },
        success_url: `${SITE}/stripe-return.html?flow=checkout&status=success`,
        cancel_url: `${SITE}/stripe-return.html?flow=checkout&status=cancel`,
      });
      await tokenRef.update({ checkout_session_id: session.id });
      return {
        url: session.url,
        loveTokenId: tokenRef.id,
        chargeCents: charge,
        giftCents: amount,
        feeCents: fee,
        totalCents: charge,
        netCents: net,
      };
    } catch (e) {
      console.error('checkout create failed', e.type || '', e.code || '', e.message);
      await tokenRef.update({ status: 'expired' });
      if (isMissingResource(e)) {
        throw new HttpsError('failed-precondition', notReady);
      }
      throw new HttpsError('internal', 'Could not start checkout. Please try again.');
    }
  }
);

// ---------- 5. stripeWebhook ----------
exports.stripeWebhook = onRequest(
  { region: REGION },
  async (req, res) => {
    const stripe = stripeClient();
    let event;
    try {
      event = stripe.webhooks.constructEvent(
        req.rawBody,
        req.headers['stripe-signature'],
        process.env.STRIPE_WEBHOOK_SECRET
      );
    } catch (e) {
      console.warn('Webhook signature verification failed');
      res.status(400).send('Bad signature');
      return;
    }
    try {
      if (event.type === 'checkout.session.completed') {
        const s = event.data.object;
        const id = s.metadata && s.metadata.love_token_id;
        if (s.mode === 'subscription') {
          const subUid = s.metadata && s.metadata.uid;
          if (subUid) await setTierFromSubscription(subUid, 'active');
        } else if (id && s.payment_status === 'paid') {
          await completeLoveToken(
            db.collection('loveTokens').doc(id),
            typeof s.payment_intent === 'string' ? s.payment_intent : ''
          );
        }
      } else if (event.type === 'checkout.session.expired') {
        const s = event.data.object;
        const id = s.metadata && s.metadata.love_token_id;
        if (id) {
          const ref = db.collection('loveTokens').doc(id);
          const doc = await ref.get();
          if (doc.exists && doc.get('status') === 'pending') await ref.update({ status: 'expired' });
        }
      } else if (event.type === 'customer.subscription.updated' || event.type === 'customer.subscription.deleted') {
        const sub = event.data.object;
        const subUid = await uidForSubscription(sub);
        if (subUid) {
          await setTierFromSubscription(subUid, event.type === 'customer.subscription.deleted' ? 'canceled' : sub.status);
        }
      }
      res.status(200).send('ok');
    } catch (e) {
      console.error('Webhook handler error', e.message);
      res.status(500).send('error');
    }
  }
);

// ---------- 6. confirmLoveTokenPayment (fallback while the webhook is not deployed) ----------
exports.confirmLoveTokenPayment = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const stripe = stripeClient();
  const id = request.data && typeof request.data.loveTokenId === 'string' ? request.data.loveTokenId.trim() : '';
  let docs = [];
  if (id) {
    const d = await db.collection('loveTokens').doc(id).get();
    if (d.exists) docs = [d];
  } else {
    const q = await db
      .collection('loveTokens')
      .where('sender_uid', '==', uid)
      .where('status', '==', 'pending')
      .limit(20)
      .get();
    docs = q.docs;
  }
  let checked = 0, completed = 0, expired = 0;
  for (const d of docs) {
    const parts = d.get('participants') || [];
    if (!parts.includes(uid)) continue;
    const sessionId = d.get('checkout_session_id');
    if (!sessionId || d.get('status') !== 'pending') continue;
    checked++;
    try {
      const s = await stripe.checkout.sessions.retrieve(sessionId);
      if (s.payment_status === 'paid') {
        await completeLoveToken(d.ref, typeof s.payment_intent === 'string' ? s.payment_intent : '');
        completed++;
      } else if (s.status === 'expired') {
        await d.ref.update({ status: 'expired' });
        expired++;
      }
    } catch (e) {
      console.error('confirm check failed', e.type || '', e.code || '');
      if (isMissingResource(e)) {
        // Session id from test mode: it can never complete in live.
        await d.ref.update({ status: 'expired' });
        expired++;
      }
    }
  }
  return { checked, completed, expired };
});

// =====================================================================
// Milestone 7: Live Sanctuary (Agora)
// =====================================================================
const TOKEN_TTL_SECONDS = 2 * 60 * 60;

async function userDoc(uid) {
  const s = await db.collection('users').doc(uid).get();
  return s.exists ? s : null;
}

async function isAdmin(uid) {
  const u = await userDoc(uid);
  return !!u && u.get('is_admin') === true;
}

async function isHost(uid) {
  const u = await userDoc(uid);
  return !!u && (u.get('is_host') === true || u.get('is_admin') === true);
}

async function handleOf(uid) {
  const u = await userDoc(uid);
  return u ? displayHandle(u.data()) : '';
}

// Stable positive 31-bit integer (1..2^31-1) derived from the Firebase uid.
function agoraUidFor(uid) {
  const h = crypto.createHash('sha256').update(String(uid)).digest();
  const n = h.readUInt32BE(0) & 0x7fffffff;
  return n === 0 ? 1 : n;
}

function buildAgoraToken(channelName, uid, publisher, ttlSeconds) {
  const appId = process.env.AGORA_APP_ID;
  const cert = AGORA_APP_CERTIFICATE.value();
  if (!appId || !cert) throw new HttpsError('failed-precondition', 'Live streaming is not configured.');
  const token = RtcTokenBuilder.buildTokenWithUid(
    appId,
    cert,
    channelName,
    agoraUidFor(uid),
    publisher ? RtcRole.PUBLISHER : RtcRole.SUBSCRIBER,
    ttlSeconds || TOKEN_TTL_SECONDS,
    ttlSeconds || TOKEN_TTL_SECONDS
  );
  return { appId, token };
}

function strArg(v, name) {
  if (typeof v !== 'string' || !v.trim() || v.length > 200) {
    throw new HttpsError('invalid-argument', name + ' is required.');
  }
  return v.trim();
}

async function loadSession(sessionId, opts) {
  const requireLive = !opts || opts.requireLive !== false;
  const ref = db.collection('liveSessions').doc(strArg(sessionId, 'sessionId'));
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError('not-found', 'Live session not found.');
  if (requireLive && snap.get('status') !== 'live') {
    throw new HttpsError('failed-precondition', 'This live has ended.');
  }
  return { ref, snap };
}

function liveMessage(sessionId, type, text, senderUid, senderHandle) {
  return db.collection('liveMessages').add({
    session_id: sessionId,
    sender_uid: senderUid || '',
    sender_handle: senderHandle || '',
    text,
    type,
    deleted: false,
    created_at: FieldValue.serverTimestamp(),
  });
}

async function requireHostOrAdmin(uid, snap) {
  if (snap.get('host_uid') === uid) return;
  if (await isAdmin(uid)) return;
  throw new HttpsError('permission-denied', 'Only the host or an admin can do this.');
}

async function endSessionRef(ref) {
  const ended = await db.runTransaction(async (tx) => {
    const s = await tx.get(ref);
    if (!s.exists || s.get('status') !== 'live') return false;
    tx.update(ref, {
      status: 'ended',
      ended_at: FieldValue.serverTimestamp(),
      raised_hand_uids: [],
    });
    return true;
  });
  if (ended) await liveMessage(ref.id, 'system', 'Live ended');
  return ended;
}

// Decrements viewer_count if the viewer doc exists and was counted; deletes the viewer doc.
async function releaseViewer(sessionRef, uid) {
  const vref = sessionRef.collection('viewers').doc(uid);
  await db.runTransaction(async (tx) => {
    const v = await tx.get(vref);
    const s = await tx.get(sessionRef);
    if (!v.exists) return;
    if (v.get('counted') === true && s.exists) {
      const cur = Number(s.get('viewer_count')) || 0;
      tx.update(sessionRef, { viewer_count: Math.max(0, cur - 1) });
    }
    tx.delete(vref);
  });
}

// ---------- a) startLiveSession ----------
exports.startLiveSession = onCall(
  { region: REGION, secrets: [AGORA_APP_CERTIFICATE] },
  async (request) => {
    const uid = requireAuth(request);
    if (!(await isHost(uid))) throw new HttpsError('permission-denied', 'Only approved hosts can go live.');
    const d = request.data || {};
    const title = typeof d.title === 'string' ? d.title.trim() : '';
    if (title.length < 3 || title.length > 80) {
      throw new HttpsError('invalid-argument', 'Title must be 3 to 80 characters.');
    }
    if (d.mode !== 'video' && d.mode !== 'audio') {
      throw new HttpsError('invalid-argument', 'Mode must be "video" or "audio".');
    }
    const description = d.description == null ? '' : String(d.description).trim();
    if (description.length > 500) throw new HttpsError('invalid-argument', 'Description is too long.');
    const category = d.category == null ? '' : String(d.category).trim();
    if (category.length > 60) throw new HttpsError('invalid-argument', 'Category is too long.');
    const fh = normalizeHandle(d.featuredHandle);
    if (fh.length > 60) throw new HttpsError('invalid-argument', 'Featured handle is too long.');

    // End any live session this host already has.
    const existing = await db.collection('liveSessions')
      .where('host_uid', '==', uid).where('status', '==', 'live').get();
    for (const doc of existing.docs) await endSessionRef(doc.ref);

    const hostHandle = await handleOf(uid);
    const ref = db.collection('liveSessions').doc();
    const channelName = 'pdfam_' + ref.id;
    await ref.set({
      host_uid: uid,
      host_handle: hostHandle,
      title,
      description,
      mode: d.mode,
      category,
      status: 'live',
      channel_name: channelName,
      featured_handle: fh ? '@' + fh : '',
      viewer_count: 0,
      heart_count: 0,
      speaker_uids: [],
      raised_hand_uids: [],
      muted_uids: [],
      removed_uids: [],
      started_at: FieldValue.serverTimestamp(),
      ended_at: null,
    });
    await liveMessage(ref.id, 'system', 'Live started');
    const { appId, token } = buildAgoraToken(channelName, uid, true);
    return { sessionId: ref.id, channelName, appId, token, agoraUid: agoraUidFor(uid), role: 'host' };
  }
);

// ---------- b) joinLiveSession ----------
exports.joinLiveSession = onCall(
  { region: REGION, secrets: [AGORA_APP_CERTIFICATE] },
  async (request) => {
    const uid = requireAuth(request);
    const { ref, snap } = await loadSession(request.data && request.data.sessionId);
    if ((snap.get('removed_uids') || []).includes(uid)) {
      throw new HttpsError('permission-denied', 'You were removed from this live');
    }
    const role = snap.get('host_uid') === uid
      ? 'host'
      : (snap.get('speaker_uids') || []).includes(uid) ? 'speaker' : 'audience';
    if (role === 'audience') {
      const vref = ref.collection('viewers').doc(uid);
      await db.runTransaction(async (tx) => {
        const v = await tx.get(vref);
        const s = await tx.get(ref);
        if (v.exists && v.get('counted') === true) return;
        tx.set(vref, { counted: true, joined_at: FieldValue.serverTimestamp() }, { merge: true });
        tx.update(ref, { viewer_count: (Number(s.get('viewer_count')) || 0) + 1 });
      });
    }
    if (hooks.roomJoin) await hooks.roomJoin(ref, snap, uid);
    const channelName = snap.get('channel_name');
    const { appId, token } = buildAgoraToken(channelName, uid, role !== 'audience');
    return { channelName, appId, token, agoraUid: agoraUidFor(uid), role, mode: snap.get('mode') };
  }
);

// ---------- c) leaveLiveSession ----------
exports.leaveLiveSession = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const { ref } = await loadSession(request.data && request.data.sessionId, { requireLive: false });
  await releaseViewer(ref, uid);
  if (hooks.roomLeave) await hooks.roomLeave(ref, uid);
  return { ok: true };
});

// ---------- d) endLiveSession ----------
exports.endLiveSession = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const { ref, snap } = await loadSession(request.data && request.data.sessionId, { requireLive: false });
  await requireHostOrAdmin(uid, snap);
  await endSessionRef(ref);
  return { ok: true };
});

// ---------- e) raiseHand ----------
exports.raiseHand = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const raised = !!(request.data && request.data.raised);
  const { ref, snap } = await loadSession(request.data && request.data.sessionId);
  if (snap.get('host_uid') === uid || (snap.get('speaker_uids') || []).includes(uid)) {
    throw new HttpsError('failed-precondition', 'Only audience members can raise a hand.');
  }
  if ((snap.get('removed_uids') || []).includes(uid)) {
    throw new HttpsError('permission-denied', 'You were removed from this live');
  }
  if ((snap.get('muted_uids') || []).includes(uid)) {
    throw new HttpsError('permission-denied', 'You are muted in this live.');
  }
  await ref.update({
    raised_hand_uids: raised ? FieldValue.arrayUnion(uid) : FieldValue.arrayRemove(uid),
  });
  return { ok: true };
});

// ---------- f) respondToHand ----------
exports.respondToHand = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const d = request.data || {};
  const targetUid = strArg(d.targetUid, 'targetUid');
  const { ref, snap } = await loadSession(d.sessionId);
  await requireHostOrAdmin(uid, snap);
  const approve = d.approve === true;
  if (approve && snap.get('host_uid') !== uid) {
    throw new HttpsError('permission-denied', 'Only the host can invite someone to the stage.');
  }
  if (approve && (snap.get('removed_uids') || []).includes(targetUid)) {
    throw new HttpsError('failed-precondition', 'That member was removed from this live.');
  }
  const update = { raised_hand_uids: FieldValue.arrayRemove(targetUid) };
  if (approve) {
    update.speaker_uids = FieldValue.arrayUnion(targetUid);
    update.muted_uids = FieldValue.arrayRemove(targetUid);
  }
  await ref.update(update);
  if (approve) {
    const h = await handleOf(targetUid);
    await liveMessage(ref.id, 'system', (h || 'A viewer') + ' is now speaking');
  }
  return { ok: true };
});

// ---------- g) moderateLive ----------
exports.moderateLive = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const d = request.data || {};
  const targetUid = strArg(d.targetUid, 'targetUid');
  const action = d.action;
  if (!['mute', 'unmute', 'remove', 'unspeak'].includes(action)) {
    throw new HttpsError('invalid-argument', 'Unknown action.');
  }
  const { ref, snap } = await loadSession(d.sessionId);
  await requireHostOrAdmin(uid, snap);
  if (targetUid === snap.get('host_uid')) {
    throw new HttpsError('failed-precondition', "You can't moderate the host.");
  }
  if (action === 'mute') {
    await ref.update({
      muted_uids: FieldValue.arrayUnion(targetUid),
      speaker_uids: FieldValue.arrayRemove(targetUid),
    });
  } else if (action === 'unmute') {
    await ref.update({ muted_uids: FieldValue.arrayRemove(targetUid) });
  } else if (action === 'unspeak') {
    await ref.update({ speaker_uids: FieldValue.arrayRemove(targetUid) });
  } else {
    await ref.update({
      removed_uids: FieldValue.arrayUnion(targetUid),
      speaker_uids: FieldValue.arrayRemove(targetUid),
      raised_hand_uids: FieldValue.arrayRemove(targetUid),
    });
    await releaseViewer(ref, targetUid);
    if (hooks.roomLeave) await hooks.roomLeave(ref, targetUid);
    await liveMessage(ref.id, 'system', 'A viewer was removed');
  }
  return { ok: true };
});

// ---------- h) deleteLiveMessage ----------
exports.deleteLiveMessage = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const d = request.data || {};
  const { snap } = await loadSession(d.sessionId, { requireLive: false });
  await requireHostOrAdmin(uid, snap);
  const mref = db.collection('liveMessages').doc(strArg(d.messageId, 'messageId'));
  const m = await mref.get();
  if (!m.exists || m.get('session_id') !== snap.id) {
    throw new HttpsError('not-found', 'Message not found.');
  }
  await mref.update({ deleted: true, text: '' });
  return { ok: true };
});

// ---------- i) sendLiveHeart ----------
exports.sendLiveHeart = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const { ref, snap } = await loadSession(request.data && request.data.sessionId);
  if ((snap.get('removed_uids') || []).includes(uid)) {
    throw new HttpsError('permission-denied', 'You were removed from this live');
  }
  const vref = ref.collection('viewers').doc(uid);
  const accepted = await db.runTransaction(async (tx) => {
    const v = await tx.get(vref);
    const last = v.exists ? v.get('last_heart_ms') : 0;
    const now = Date.now();
    if (typeof last === 'number' && now - last < 1000) return false;
    tx.set(vref, { last_heart_ms: now }, { merge: true });
    tx.update(ref, { heart_count: FieldValue.increment(1) });
    return true;
  });
  if (!accepted) throw new HttpsError('resource-exhausted', 'Too many hearts. Slow down.');
  return { ok: true };
});

// ---------- j) reviewHostApplication ----------
exports.reviewHostApplication = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  if (!(await isAdmin(uid))) throw new HttpsError('permission-denied', 'Admins only.');
  const d = request.data || {};
  const appRef = db.collection('hostApplications').doc(strArg(d.applicationId, 'applicationId'));
  const a = await appRef.get();
  if (!a.exists) throw new HttpsError('not-found', 'Application not found.');
  const approve = d.approve === true;
  const note = d.note == null ? '' : String(d.note).slice(0, 1000);
  await appRef.update({
    status: approve ? 'Approved' : 'Rejected',
    admin_note: note,
    reviewed_at: FieldValue.serverTimestamp(),
  });
  if (approve && a.get('applicant_uid')) {
    await db.collection('users').doc(a.get('applicant_uid')).set({ is_host: true }, { merge: true });
  }
  return { ok: true };
});

// ---------- k) setHostStatus ----------
exports.setHostStatus = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  if (!(await isAdmin(uid))) throw new HttpsError('permission-denied', 'Admins only.');
  const d = request.data || {};
  const targetUid = strArg(d.targetUid, 'targetUid');
  if (typeof d.isHost !== 'boolean') throw new HttpsError('invalid-argument', 'isHost must be true or false.');
  await db.collection('users').doc(targetUid).set({ is_host: d.isHost }, { merge: true });
  return { ok: true };
});

// Milestone 8: Plaid round-up engine
Object.assign(exports, require('./roundups'));

// ---------- M9: one-step payout setup ----------
async function createRecipientAccount(stripe, uid, request) {
  const userSnap = await db.collection('users').doc(uid).get();
  const handle = userSnap.exists && userSnap.get('user_handle')
    ? displayHandle(userSnap.data())
    : 'PDFAM member';
  const email = request.auth.token && request.auth.token.email;
  const base = {
    ...(email ? { contact_email: email } : {}),
    display_name: handle,
    dashboard: 'express',
    identity: { country: 'us', entity_type: 'individual' },
    defaults: {
      currency: 'usd',
      responsibilities: { fees_collector: 'application', losses_collector: 'application' },
    },
    metadata: { firebase_uid: uid },
  };
  try {
    // Request bank payouts too, so onboarding collects a bank account.
    return await stripe.v2.core.accounts.create({
      ...base,
      configuration: {
        recipient: {
          capabilities: { stripe_balance: { stripe_transfers: { requested: true }, payouts: { requested: true } } },
        },
      },
    });
  } catch (e) {
    console.warn('account create with payouts failed, retrying transfers only', e.code || '', String(e.message || '').split('\n')[0]);
    return await stripe.v2.core.accounts.create({
      ...base,
      configuration: {
        recipient: { capabilities: { stripe_balance: { stripe_transfers: { requested: true } } } },
      },
    });
  }
}

// One call for "Set up payouts": creates/reuses the Stripe account, sets the activation flags
// server-side, switches payouts to automatic and returns the onboarding (or update) link.
exports.startPayoutSetup = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const stripe = stripeClient();
  const ref = db.collection('stripePrivate').doc(uid);
  try {
    const snap = await ref.get();
    let accountId = snap.exists ? snap.get('stripe_account_id') : null;
    if (accountId) {
      // An id saved in test mode doesn't exist in live: treat as not set up and start fresh.
      try {
        await stripe.v2.core.accounts.retrieve(accountId, { include: V2_INCLUDE });
      } catch (e) {
        if (isMissingResource(e)) {
          console.warn('stored stripe account not found, creating a fresh one');
          accountId = null;
        }
      }
    }
    if (!accountId) {
      const account = await createRecipientAccount(stripe, uid, request);
      accountId = account.id;
      await ref.set(
        { stripe_account_id: accountId, api: 'v2', verified: false, created_at: FieldValue.serverTimestamp() },
        { merge: true }
      );
    }
    // Love tokens now pay out to the member's bank automatically.
    try {
      const { hold } = await hooks.payoutHold(uid);
      if (!hold) {
        await stripe.balanceSettings.update(
          { payments: { payouts: { schedule: { interval: 'daily' } } } },
          { stripeAccount: accountId }
        );
      }
    } catch (e) {
      console.warn('automatic payout schedule not set', e.code || '', String(e.message || '').split('\n')[0]);
    }
    let account = null;
    let status = 'in_progress';
    try {
      account = await stripe.v2.core.accounts.retrieve(accountId, { include: V2_INCLUDE });
      status = v2Verified(account).verified ? 'ready' : 'in_progress';
    } catch (e) {
      console.warn('account retrieve failed', e.code || '', String(e.message || '').split('\n')[0]);
    }
    // Whatever Financial Activation used to set, server-side.
    await db.collection('users').doc(uid).set(
      {
        Financial_Activation_Enabled: true,
        financialActivation: true,
        verified_beneficiary: status === 'ready' || (await hooks.payoutHold(uid)).anyVerified,
      },
      { merge: true }
    );
    await ref.set({ verified: status === 'ready', updated_at: FieldValue.serverTimestamp() }, { merge: true });

    const urls = {
      refresh_url: `${SITE}/stripe-return.html?flow=onboarding&status=refresh`,
      return_url: `${SITE}/stripe-return.html?flow=onboarding&status=done`,
    };
    let link;
    if (status === 'ready') {
      try {
        link = await stripe.v2.core.accountLinks.create({
          account: accountId,
          use_case: { type: 'account_update', account_update: urls },
        });
      } catch (e) {
        console.warn('account_update link failed, using onboarding link', e.code || '', String(e.message || '').split('\n')[0]);
      }
    }
    if (!link) {
      link = await stripe.v2.core.accountLinks.create({
        account: accountId,
        use_case: { type: 'account_onboarding', account_onboarding: urls },
      });
    }
    return { url: link.url, status };
  } catch (e) {
    console.error('startPayoutSetup failed', e.type || '', e.code || '', e.message);
    throw new HttpsError('internal', 'Could not start payout setup: ' + String(e.message || 'unknown error').split('\n')[0].slice(0, 200));
  }
});

// ---------- M9: Love Token balance ----------
exports.getMyLoveTokenBalance = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  let receivedCents = 0;
  let count = 0;
  const snap = await db
    .collection('loveTokens')
    .where('recipient_uid', '==', uid)
    .where('status', '==', 'completed')
    .get();
  snap.forEach((d) => {
    const n = d.get('net_cents');
    receivedCents += Number.isFinite(n) ? n : 0;
    count += 1;
  });
  const out = {
    receivedCents,
    count,
    hasAccount: false,
    verified: false,
    payoutsEnabled: false,
    availableCents: 0,
    pendingCents: 0,
  };
  const priv = await db.collection('stripePrivate').doc(uid).get();
  const accountId = priv.exists ? priv.get('stripe_account_id') : null;
  if (!accountId) return out;
  out.hasAccount = true;
  const stripe = stripeClient();
  try {
    const account = await stripe.v2.core.accounts.retrieve(accountId, { include: V2_INCLUDE });
    const v = v2Verified(account);
    out.verified = v.verified;
    out.payoutsEnabled = v.verified;
  } catch (e) {
    console.warn('balance: account retrieve failed', e.code || '', String(e.message || '').split('\n')[0]);
    if (isMissingResource(e)) {
      out.hasAccount = false;
      return out;
    }
  }
  try {
    const bal = await stripe.balance.retrieve({}, { stripeAccount: accountId });
    const sum = (arr) => (arr || []).filter((x) => x.currency === 'usd').reduce((a, x) => a + (x.amount || 0), 0);
    out.availableCents = sum(bal.available);
    out.pendingCents = sum(bal.pending);
  } catch (e) {
    console.warn('balance retrieve failed', e.code || '', String(e.message || '').split('\n')[0]);
  }
  return out;
});

// ---------- M10: Pitch Demo Mode (isolated from real money flows) ----------
const PITCH = {
  // uids are resolved by email at call time (see resolvePitch); never hardcode.
  emails: {
    friend: 'friend.pitch@pdfam.app', marcus: 'marcus.pitch@pdfam.app', maya: 'maya.pitch@pdfam.app',
    carlos: 'carlos.pitch@pdfam.app', priya: 'priya.pitch@pdfam.app', elena: 'elena.pitch@pdfam.app',
    jordan: 'jordan.pitch@pdfam.app', sofia: 'sofia.pitch@pdfam.app', arjun: 'arjun.pitch@pdfam.app',
  },
  names: {
    friend: 'PDFAM Friend', marcus: 'Marcus Vance', maya: 'Maya Lin-Carter', carlos: 'Carlos Rivera',
    priya: 'Priya Patel', elena: 'Elena Vance', jordan: 'Jordan Carter', sofia: 'Sofia Rivera', arjun: 'Arjun Patel',
  },
  handles: {
    marcus: '@MarcusVanceLegacy', maya: '@MayaCarter', carlos: '@CarlosRivera', priya: '@PriyaPatelLegacy',
  },
  displayHandles: { elena: '@ElenaVance', jordan: '@JordanCarter', sofia: '@SofiaRivera', arjun: '@ArjunPatel', friend: '@PDFAMFriend' },
  // legacy key -> beneficiary key
  beneficiary: { marcus: 'elena', maya: 'jordan', carlos: 'sofia', priya: 'arjun' },
};
const PITCH_START_CENTS = 125000;

// Resolve every pitch account's CURRENT uid by email (accounts may be re-created).
async function resolvePitch() {
  const uids = {};
  for (const [k, email] of Object.entries(PITCH.emails)) {
    try {
      uids[k] = (await getAuth().getUserByEmail(email)).uid;
    } catch (e) {
      if (e && e.code === 'auth/user-not-found') continue;
      throw e;
    }
  }
  return uids;
}
async function requirePitch(request) {
  const uid = requireAuth(request);
  const uids = await resolvePitch();
  if (!Object.values(uids).includes(uid)) throw new HttpsError('permission-denied', 'Not a demo account.');
  return { uid, uids };
}
async function writePitchConfig(uids) {
  const legacy = {};
  for (const [lk, bk] of Object.entries(PITCH.beneficiary)) {
    legacy[lk] = {
      legacy_uid: uids[lk], legacy_name: PITCH.names[lk], legacy_handle: PITCH.handles[lk],
      beneficiary_uid: uids[bk], beneficiary_name: PITCH.names[bk],
    };
  }
  await db.collection('pitchDemoConfig').doc('main').set(
    { uids, emails: PITCH.emails, legacy, updated_at: FieldValue.serverTimestamp() },
    { merge: false }
  );
}
// Keep usernames/{id} docs for pitch handles pointing at the current uids (admin-only write).
async function repairPitchUsernames(uids) {
  const want = {};
  for (const k of Object.keys(PITCH.emails)) {
    const h = (PITCH.handles[k] || PITCH.displayHandles[k] || '').replace(/^@/, '').toLowerCase();
    if (h && uids[k]) want[h] = uids[k];
  }
  for (const [h, uid] of Object.entries(want)) {
    const snap = await db.collection('usernames').where('handle', '==', h).get();
    if (snap.empty) { await db.collection('usernames').add({ handle: h, uid, created_time: FieldValue.serverTimestamp() }); continue; }
    for (const d of snap.docs) if (d.get('uid') !== uid) await d.ref.update({ uid });
  }
  // a demo account's accidental sign-up handle (e.g. 'elena') is not its demo handle
  const wrong = await db.collection('usernames').where('handle', '==', 'elena').get();
  for (const d of wrong.docs) if (d.get('uid') === uids.elena) await d.ref.delete();
}

exports.pitchDemoReset = onCall({ region: REGION }, async (request) => {
  const { uids } = await requirePitch(request);
  await writePitchConfig(uids);
  await repairPitchUsernames(uids);
  const batch = db.batch();
  const fundKeys = ['friend', 'elena', 'jordan', 'sofia', 'arjun'];
  for (const k of fundKeys) {
    batch.set(db.collection('pitchDemo').doc(uids[k]), {
      balance_cents: PITCH_START_CENTS,
      label: 'Legacy Fund Balance',
      updated_at: FieldValue.serverTimestamp(),
    });
  }
  const events = await db.collection('pitchDemoEvents').get();
  events.forEach((d) => batch.delete(d.ref));
  await batch.commit();
  const balances = {};
  for (const k of fundKeys) {
    const d = await db.collection('pitchDemo').doc(uids[k]).get();
    balances[k] = d.exists ? d.get('balance_cents') : null;
  }
  return { ok: true, balances };
});

exports.pitchDemoSend = onCall({ region: REGION }, async (request) => {
  const { uid: senderUid, uids } = await requirePitch(request);
  const data = request.data || {};
  const h = normalizeHandle(data.handle);
  const amount = data.amount_cents === undefined || data.amount_cents === null ? 5000 : Math.round(Number(data.amount_cents));
  if (!Number.isFinite(amount) || amount <= 0 || amount > 1000000) {
    throw new HttpsError('invalid-argument', 'Invalid amount.');
  }
  const legacyKey = Object.keys(PITCH.beneficiary).find((k) => normalizeHandle(PITCH.handles[k]) === h);
  if (!legacyKey) throw new HttpsError('not-found', 'Legacy profile not found.');
  const benKey = PITCH.beneficiary[legacyKey];
  const benUid = uids[benKey];
  if (benUid === senderUid) throw new HttpsError('invalid-argument', 'You cannot send to yourself.');
  const senderKey = Object.keys(uids).find((k) => uids[k] === senderUid);
  const senderRef = db.collection('pitchDemo').doc(senderUid);
  const benRef = db.collection('pitchDemo').doc(benUid);
  const evRef = db.collection('pitchDemoEvents').doc();
  const newBalance = await db.runTransaction(async (tx) => {
    const [s, b] = await Promise.all([tx.get(senderRef), tx.get(benRef)]);
    const sb = s.exists ? s.get('balance_cents') || 0 : PITCH_START_CENTS;
    const bb = b.exists ? b.get('balance_cents') || 0 : PITCH_START_CENTS;
    if (sb < amount) throw new HttpsError('failed-precondition', 'Insufficient demo balance.');
    tx.set(senderRef, { balance_cents: sb - amount, label: 'Legacy Fund Balance', updated_at: FieldValue.serverTimestamp() });
    tx.set(benRef, { balance_cents: bb + amount, label: 'Legacy Fund Balance', updated_at: FieldValue.serverTimestamp() });
    tx.set(evRef, {
      to_uid: benUid,
      from_name: PITCH.names[senderKey],
      legacy_handle: PITCH.handles[legacyKey],
      legacy_name: PITCH.names[legacyKey],
      beneficiary_name: PITCH.names[benKey],
      amount_cents: amount,
      fee_cents: 0,
      created_at: FieldValue.serverTimestamp(),
    });
    return sb - amount;
  });
  return { ok: true, balance_cents: newBalance, new_balance_cents: newBalance, beneficiary_name: PITCH.names[benKey], fee_cents: 0 };
});

// =====================================================================
// Phase 2 / Module 1: Privacy Wall & Account Controls
// =====================================================================

const TIERS = ['free', 'legacy_plus', 'employer', 'employer_sponsored'];

async function memberHandle(uid) {
  try {
    const u = await db.collection('users').doc(uid).get();
    const h = u.exists ? normalizeHandle(u.get('user_handle') || u.get('handle')) : '';
    if (h) return '@' + h;
    const p = await db.collection('publicProfiles').doc(uid).get();
    const ph = p.exists ? normalizeHandle(p.get('handle')) : '';
    return ph ? '@' + ph : '@member';
  } catch (e) { return '@member'; }
}

// Idempotent when an id is given (retries never duplicate a notification).
async function notify(toUid, { id, type, title, body, fromUid, linkUid }) {
  const col = db.collection('users').doc(toUid).collection('notifications');
  const ref = id ? col.doc(id) : col.doc();
  await ref.set({
    type, title, body,
    from_uid: fromUid || '',
    link_uid: linkUid || '',
    created_at: FieldValue.serverTimestamp(),
    read: false,
  });
}

async function requireAdmin(request) {
  const uid = requireAuth(request);
  const u = await db.collection('users').doc(uid).get();
  if (!u.exists || u.get('is_admin') !== true) throw new HttpsError('permission-denied', 'Admins only.');
  return uid;
}

// ---------- follows (callables, Admin SDK) ----------
const userRef = (uid) => db.collection('users').doc(uid);

async function isBlocked(owner, other) {
  return (await userRef(owner).collection('blocked').doc(other).get()).exists;
}

exports.requestFollow = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const target = await findUserByHandle(request.data && request.data.targetHandle);
  if (!target) throw new HttpsError('not-found', 'No member found with that handle.');
  if (target.uid === me) throw new HttpsError('failed-precondition', "You can't follow yourself.");
  if ((await isBlocked(target.uid, me)) || (await isBlocked(me, target.uid))) {
    throw new HttpsError('permission-denied', "You can't follow this member.");
  }
  const existing = await userRef(target.uid).collection('followers').doc(me).get();
  if (existing.exists) return { ok: true, status: existing.get('status') };
  const mine = await userRef(me).get();
  const myHandle = displayHandle(mine.exists ? mine.data() : {}, '') || (await memberHandle(me));
  const name = mine.exists ? String(mine.get('display_name') || '') : '';
  await userRef(target.uid).collection('followers').doc(me).set({
    status: 'pending', created_at: FieldValue.serverTimestamp(),
    follower_handle: myHandle.replace(/^@/, ''), follower_name: name,
  });
  await userRef(me).collection('following').doc(target.uid).set({
    status: 'pending', target_uid: target.uid, target_handle: normalizeHandle(target.data.user_handle || request.data.targetHandle),
    created_at: FieldValue.serverTimestamp(),
  });
  await notify(target.uid, {
    id: 'follow_request_' + me, type: 'follow_request', title: 'New follow request',
    body: `New follow request from ${myHandle}`, fromUid: me, linkUid: me,
  });
  return { ok: true, status: 'pending' };
});

exports.respondFollow = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const f = request.data && request.data.followerUid;
  if (typeof f !== 'string' || !f) throw new HttpsError('invalid-argument', 'followerUid is required.');
  const ref = userRef(me).collection('followers').doc(f);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError('not-found', 'Follow request not found.');
  const mirror = userRef(f).collection('following').doc(me);
  if (request.data.approve === true) {
    if (await isBlocked(me, f)) throw new HttpsError('permission-denied', 'This member is blocked.');
    await ref.update({ status: 'approved' });
    await mirror.set({ status: 'approved', target_uid: me }, { merge: true });
    const h = await memberHandle(me);
    await notify(f, {
      id: 'follow_approved_' + me, type: 'follow_approved', title: 'Follow request approved',
      body: `${h} approved your follow request`, fromUid: me, linkUid: me,
    });
    return { ok: true, status: 'approved' };
  }
  await ref.delete();
  await mirror.delete().catch(() => {});
  return { ok: true, status: 'declined' };
});

exports.unfollowOrRemove = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const other = request.data && request.data.otherUid;
  if (typeof other !== 'string' || !other || other === me) throw new HttpsError('invalid-argument', 'otherUid is required.');
  const batch = db.batch();
  batch.delete(userRef(other).collection('followers').doc(me));   // I unfollow them
  batch.delete(userRef(me).collection('following').doc(other));
  batch.delete(userRef(me).collection('followers').doc(other));   // I remove them
  batch.delete(userRef(other).collection('following').doc(me));
  await batch.commit();
  return { ok: true };
});

// ---------- Memorial / Mutual Aid mode ----------
exports.setMemorialMode = onCall({ region: REGION }, async (request) => {
  await requireAdmin(request);
  const d = request.data || {};
  const user = await findUserByHandle(d.handle);
  if (!user) throw new HttpsError('not-found', 'No member found with that handle.');
  const prev = (await db.collection('users').doc(user.uid).get()).get('memorial_mode') === true;
  await db.collection('users').doc(user.uid).set({ memorial_mode: d.on === true }, { merge: true });
  let notified = 0;
  if (d.on === true && !prev) {
    const h = await memberHandle(user.uid);
    const snap = await db.collection('users').doc(user.uid).collection('followers').where('status', '==', 'approved').get();
    for (const f of snap.docs) {
      await notify(f.id, {
        id: 'memorial_' + user.uid + '_' + Date.now(), type: 'memorial_mode', title: 'Memorial / Mutual Aid mode',
        body: `${h}'s profile is now in Memorial / Mutual Aid mode`, fromUid: user.uid, linkUid: user.uid,
      });
      notified++;
    }
  }
  return { ok: true, uid: user.uid, memorial_mode: d.on === true, notified };
});

// ---------- employer codes & tiers ----------
exports.redeemEmployerCode = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const code = String((request.data && request.data.code) || '').trim().toUpperCase();
  if (!code || code.length > 64 || code.includes('/')) throw new HttpsError('failed-precondition', 'Invalid or expired code');
  const ref = db.collection('employerCodes').doc(code);
  const employer = await db.runTransaction(async (tx) => {
    const s = await tx.get(ref);
    if (!s.exists || s.get('active') !== true || !((s.get('uses') || 0) < (s.get('max_uses') || 0))) return null;
    tx.update(ref, { uses: FieldValue.increment(1) });
    tx.set(db.collection('accountTiers').doc(uid), {
      tier: 'employer', employer_name: s.get('employer_name') || '', source: 'code', updated_at: FieldValue.serverTimestamp(),
    }, { merge: true });
    return s.get('employer_name') || '';
  });
  if (employer === null) throw new HttpsError('failed-precondition', 'Invalid or expired code');
  return { ok: true, tier: 'employer', employer_name: employer };
});

exports.adminSetTier = onCall({ region: REGION }, async (request) => {
  await requireAdmin(request);
  const d = request.data || {};
  if (!TIERS.includes(d.tier)) throw new HttpsError('invalid-argument', 'Choose Free, Legacy+ or Employer-Sponsored.');
  const user = await findUserByHandle(d.handle);
  if (!user) throw new HttpsError('not-found', 'No member found with that handle.');
  await db.collection('accountTiers').doc(user.uid).set({
    tier: d.tier,
    employer_name: ['employer','employer_sponsored'].includes(d.tier) ? String(d.employer_name || '') : '',
    source: 'admin',
    updated_at: FieldValue.serverTimestamp(),
  }, { merge: true });
  return { ok: true, uid: user.uid, tier: d.tier };
});

exports.adminCreateEmployerCode = onCall({ region: REGION }, async (request) => {
  await requireAdmin(request);
  const d = request.data || {};
  const code = String(d.code || '').trim().toUpperCase();
  const max = d.max_uses;
  if (!/^[A-Z0-9_-]{3,40}$/.test(code)) throw new HttpsError('invalid-argument', 'Code must be 3-40 letters, numbers, - or _.');
  if (!Number.isInteger(max) || max < 1 || max > 100000) throw new HttpsError('invalid-argument', 'max_uses must be a whole number of at least 1.');
  const ref = db.collection('employerCodes').doc(code);
  if ((await ref.get()).exists) throw new HttpsError('already-exists', 'That code already exists.');
  await ref.set({
    employer_name: String(d.employer_name || '').slice(0, 120), active: true, max_uses: max, uses: 0,
    created_at: FieldValue.serverTimestamp(),
  });
  return { ok: true, code };
});

// ---------- Legacy Plus subscription ----------
async function setTierFromSubscription(uid, status) {
  const ref = db.collection('accountTiers').doc(uid);
  const active = status === 'active' || status === 'trialing';
  const cur = await ref.get();
  const curTier = cur.exists ? cur.get('tier') : 'free';
  if (active) {
    if (curTier === 'legacy_plus') return;
    await ref.set({ tier: 'legacy_plus', employer_name: '', source: 'stripe', updated_at: FieldValue.serverTimestamp() }, { merge: true });
  } else if (curTier === 'legacy_plus') {   // never downgrade an employer tier
    await ref.set({ tier: 'free', source: 'stripe', updated_at: FieldValue.serverTimestamp() }, { merge: true });
  }
}

async function uidForSubscription(sub) {
  if (sub.metadata && sub.metadata.uid) return sub.metadata.uid;
  const cust = typeof sub.customer === 'string' ? sub.customer : sub.customer && sub.customer.id;
  if (!cust) return '';
  const q = await db.collection('stripePrivate').where('stripe_customer_id', '==', cust).limit(1).get();
  return q.empty ? '' : q.docs[0].id;
}

exports.createLegacyPlusCheckout = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const interval = request.data && request.data.interval === 'year' ? 'year' : 'month';
  const stripe = stripeClient();
  let price = null;
  try {
    const found = await stripe.prices.list({ lookup_keys: [interval === 'year' ? 'legacy_plus_yearly' : 'legacy_plus_monthly'], active: true, limit: 1 });
    if (found.data && found.data.length) price = found.data[0].id;
  } catch (e) {
    console.error('legacy plus price lookup failed', e.type || '', e.code || '');
  }
  if (!price && interval === 'month') price = process.env.LEGACY_PLUS_PRICE_ID;
  if (!price) throw new HttpsError('failed-precondition', 'Legacy Plus is not available yet.');
  const ref = db.collection('stripePrivate').doc(uid);
  const snap = await ref.get();
  let customerId = snap.exists ? snap.get('stripe_customer_id') : null;
  try {
    if (customerId) {
      try {
        const c = await stripe.customers.retrieve(customerId);
        if (c.deleted) customerId = null;
      } catch (e) {
        if (isMissingResource(e)) customerId = null; else throw e;
      }
    }
    if (!customerId) {
      const email = request.auth.token && request.auth.token.email;
      const c = await stripe.customers.create({ ...(email ? { email } : {}), metadata: { uid } });
      customerId = c.id;
      await ref.set({ stripe_customer_id: customerId }, { merge: true });
    }
    const session = await stripe.checkout.sessions.create({
      mode: 'subscription',
      customer: customerId,
      line_items: [{ price, quantity: 1 }],
      metadata: { uid },
      subscription_data: { metadata: { uid } },
      success_url: `${SITE}/stripe-return.html?legacy=success`,
      cancel_url: `${SITE}/stripe-return.html?legacy=cancel`,
    });
    return { url: session.url };
  } catch (e) {
    console.error('legacy plus checkout failed', e.type || '', e.code || '', String(e.message || '').split('\n')[0]);
    throw new HttpsError('internal', 'Could not start checkout. Please try again.');
  }
});


// PDFAM plan limits. Existing employer codes use "employer".
const {getDownloadURL} = require('firebase-admin/storage');
const vaultBucket = () => getStorage().bucket('pdfam-e9erit.firebasestorage.app');
const paidTier = tier => ['legacy_plus', 'employer_sponsored', 'employer'].includes(tier);
const tierRef = uid => db.collection('accountTiers').doc(uid);
const vaultLimit = tier => (paidTier(tier) ? 25 : 1) * 1024 ** 3;
const vaultMaxFile = 200 * 1024 ** 2;

exports.manageLegacyPlus = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const [plan, billing] = await Promise.all([tierRef(uid).get(), db.collection('stripePrivate').doc(uid).get()]);
  const customer = billing.get('stripe_customer_id');
  if (plan.get('tier') !== 'legacy_plus' || !customer) {
    throw new HttpsError('failed-precondition', 'This plan is managed by your sponsor or PDFAM. Please contact them for changes.');
  }
  try {
    const session = await stripeClient().billingPortal.sessions.create({
      customer, return_url: SITE + '/stripe-return.html?legacy=manage',
    });
    return {url: session.url};
  } catch (_) {
    throw new HttpsError('unavailable', 'Plan management is unavailable right now. Please contact PDFAM support.');
  }
});

function profilePayload(uid, type, p) {
  const fail = () => { throw new HttpsError('invalid-argument', 'Please check the details of this profile item.'); };
  if (!p || !['public','circle'].includes(p.visibility)) fail();
  const text = (key, max, optional = false) => {
    const v = p[key] ?? '';
    if (typeof v !== 'string' || (!optional && !v.trim()) || v.length > max) fail();
    return v.trim();
  };
  const url = raw => {
    let u;
    try { u = new URL(raw); } catch (_) { fail(); }
    if (u.protocol !== 'https:' || u.username || u.password) fail();
    return u;
  };
  const media = (key, folder) => {
    const u = url(text(key, 4096));
    const prefix = '/v0/b/pdfam-e9erit.firebasestorage.app/o/';
    if (u.hostname !== 'firebasestorage.googleapis.com' || !u.pathname.startsWith(prefix)) fail();
    let path;
    try { path = decodeURIComponent(u.pathname.slice(prefix.length)); } catch (_) { fail(); }
    const base = 'users/' + uid + '/' + folder + '/';
    if (!path.startsWith(base) || !/^[a-zA-Z0-9_.-]+$/.test(path.slice(base.length))) fail();
    return u.href;
  };
  const result = {type, visibility: p.visibility, created_at: FieldValue.serverTimestamp(), updated_at: FieldValue.serverTimestamp()};
  if (type === 'reel') {
    if (!['photo','video'].includes(p.media_type)) fail();
    result.media_type = p.media_type;
    result.media_url = media('media_url', 'reels');
    result.caption = text('caption', 150, true);
    if (p.media_type === 'video') {
      if (!Number.isInteger(p.duration_sec) || p.duration_sec < 1 || p.duration_sec > 30) fail();
      result.duration_sec = p.duration_sec;
    }
  } else if (type === 'card') {
    result.title = text('title', 60);
    result.body = text('body', 600);
    if (p.image_url) result.image_url = media('image_url', 'cards');
  } else if (type === 'anthem') {
    result.title = text('title', 80);
    result.artist = text('artist', 80);
    const u = url(text('url', 300));
    const h = u.hostname;
    if (['open.spotify.com','spotify.link'].includes(h)) result.service = 'spotify';
    else if (h === 'music.apple.com') result.service = 'apple_music';
    else if (h === 'youtube.com' || h.endsWith('.youtube.com') || h === 'youtu.be') result.service = 'youtube';
    else fail();
    result.url = u.href;
  } else fail();
  return result;
}

exports.createProfileItem = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const {type, payload} = request.data || {};
  if (!['card','reel','anthem'].includes(type)) throw new HttpsError('invalid-argument', 'Unknown profile section.');
  const pageId = request.data.pageId ? strArg(request.data.pageId, 'pageId') : '';
  if (pageId) {
    const page = await db.collection('memorialPages').doc(pageId).get();
    if (!page.exists || page.get('steward_uid') !== uid) throw new HttpsError('permission-denied', 'Only the family steward can change this page.');
  }
  const items = pageId
    ? db.collection('memorialPages').doc(pageId).collection('items')
    : db.collection('profileItems').doc(uid).collection('items');
  const ref = type === 'anthem' ? items.doc('anthem') : items.doc();
  // Serialize even when the first query returns zero rows.
  const lock = userRef(uid).collection('meta').doc('profileWrites');
  const replaceAnthem = !!pageId && type === 'anthem';
  return db.runTransaction(async tx => {
    await tx.get(lock);
    const tier = (await tx.get(tierRef(uid))).get('tier');
    if (!paidTier(tier) && type === 'anthem') {
      throw new HttpsError('permission-denied', 'Profile Anthem is included with Legacy+.');
    }
    if (!replaceAnthem && (!paidTier(tier) || type === 'anthem')) {
      const existing = await tx.get(items.where('type','==',type).limit(1));
      if (!existing.empty) {
        if (type === 'anthem') throw new HttpsError('already-exists', 'You already have a Profile Anthem. Edit your existing song.');
        const label = type === 'card' ? 'Pass-It-On card' : 'Story Reel';
        throw new HttpsError('resource-exhausted', 'Free includes one ' + label + '. Choose Legacy+ to add more.');
      }
    }
    const item = profilePayload(uid, type, payload);
    tx.set(lock, {updatedAt: FieldValue.serverTimestamp()});
    if (replaceAnthem) tx.set(ref, item); else tx.create(ref, item);
    return {id: ref.id};
  });
});

function vaultPath(uid, path) {
  const prefix = 'users/' + uid + '/vault/';
  if (typeof path !== 'string' || !path.startsWith(prefix) ||
      !/^(photos|documents)\/[^/\\\x00-\x1f]{1,512}$/.test(path.slice(prefix.length)) ||
      ['.', '..'].includes(path.split('/').pop())) {
    throw new HttpsError('invalid-argument', 'Invalid vault path.');
  }
  return path;
}

const vaultRefs = uid => ({
  usage: userRef(uid).collection('meta').doc('vaultUsage'),
  items: userRef(uid).collection('vaultPhotos'),
  holds: userRef(uid).collection('vaultReservations'),
});

async function usageState(tx, refs) {
  const snap = await tx.get(refs.usage);
  if (snap.exists && Number.isSafeInteger(snap.get('bytesUsed'))) return snap.get('bytesUsed');
  // Include photos, cherished moments, letters and other files uploaded before quotas.
  const old = await tx.get(refs.items.select('size_bytes'));
  return old.docs.reduce((n,d) => n + Math.max(0, Number(d.get('size_bytes')) || 0), 0);
}

exports.registerVaultUpload = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const {op = 'reserve', path, bytes, name, source} = request.data || {};
  const refs = vaultRefs(uid);
  if (op === 'sync') {
    // Recover interrupted uploads without ever removing an existing file.
    const old = await refs.holds.where('createdAt','<',new Date(Date.now()-2*3600000)).limit(20).get();
    for (const entry of old.docs) {
      const h=entry.data();
      const file=vaultBucket().file(vaultPath(uid,h.path));
      const [exists] = await file.exists();
      if (exists) {
        const [meta]=await file.getMetadata();
        if(Number(meta.size)!==h.bytes) continue;
      }
      const url=exists?await getDownloadURL(file):null;
      await db.runTransaction(async tx=>{
        const used=await usageState(tx,refs);
        const current=await tx.get(entry.ref);
        if(!current.exists || !current.updateTime.isEqual(entry.updateTime)) return;
        if (exists) {
          const photo=h.path.startsWith('users/'+uid+'/vault/photos/');
          tx.create(refs.items.doc(entry.id),{type:photo?'photo':'document', storage_path:h.path,
            url,size_bytes:h.bytes,name:h.name||h.path.split('/').pop(),source:h.source||'vault',
            created_at:h.createdAt});
        } else {
          tx.set(refs.usage,{bytesUsed:Math.max(0,used-h.bytes)},{merge:true});
        }
        tx.delete(entry.ref);
      });
    }
    return db.runTransaction(async tx => {
      const bytesUsed = await usageState(tx, refs);
      const cap = vaultLimit((await tx.get(tierRef(uid))).get('tier'));
      tx.set(refs.usage, {bytesUsed}, {merge:true});
      return {bytesUsed, limit: cap};
    });
  }
  vaultPath(uid, path);
  if (!Number.isSafeInteger(bytes) || bytes < 1 || bytes > vaultMaxFile ||
      !['reserve','finish','cancel'].includes(op)) {
    throw new HttpsError('invalid-argument','Please choose a file up to 200 MB.');
  }
  const id = crypto.createHash('sha256').update(path).digest('hex');
  const dest = refs.items.doc(id);
  const hold = refs.holds.doc(id);
  const file = vaultBucket().file(path);
  let download;
  if (op === 'finish') {
    const [meta] = await file.getMetadata();
    if (Number(meta.size) !== bytes) throw new HttpsError('failed-precondition','The uploaded file size changed. Please try again.');
    download = await getDownloadURL(file);
  }
  if (op === 'cancel' && (await file.exists())[0]) {
    throw new HttpsError('failed-precondition','This file was uploaded. Finish saving it instead.');
  }
  return db.runTransaction(async tx => {
    const used = await usageState(tx, refs);
    const cap = vaultLimit((await tx.get(tierRef(uid))).get('tier'));
    const item = await tx.get(dest);
    if (item.exists) return {id, bytesUsed: used, saved:true};
    const pending = await tx.get(hold);
    if (pending.exists && pending.get('bytes') !== bytes) throw new HttpsError('failed-precondition','Start a new upload for this file.');
    if (op === 'reserve') {
      if (pending.exists) return {id,bytesUsed:used};
      if (used + bytes > cap) throw new HttpsError('resource-exhausted', cap === vaultLimit('free')
        ? 'Your 1 GB Private Vault is full. Upgrade for 25 GB or free up space.'
        : 'Your 25 GB Legacy Vault is full. Free up space before adding another file.');
      tx.create(hold,{bytes,path,name:typeof name==='string'?name.slice(0,512):'',source:['cherished_moments','reset'].includes(source)?source:'vault',createdAt:FieldValue.serverTimestamp()});
      tx.set(refs.usage,{bytesUsed:used+bytes},{merge:true});
      return {id,bytesUsed:used+bytes};
    }
    if (!pending.exists) {
      if (op === 'cancel') return {bytesUsed:used};
      throw new HttpsError('failed-precondition','Please register this upload first.');
    }
    tx.delete(hold);
    if (op === 'cancel') {
      const bytesUsed = Math.max(0,used-pending.get('bytes'));
      tx.set(refs.usage,{bytesUsed},{merge:true});
      return {bytesUsed};
    }
    const photo = path.startsWith('users/' + uid + '/vault/photos/');
    tx.create(dest, {type:photo?'photo':'document', storage_path:path, url:download, size_bytes:bytes,
      name: typeof name === 'string' ? name.slice(0,512) : path.split('/').pop(),
      source:source==='reset'?'reset':photo && source==='cherished_moments'?'cherished_moments':'vault', created_at: FieldValue.serverTimestamp()});
    return {id,bytesUsed:used,saved:true};
  });
});

exports.deleteVaultItem = onCall({region:REGION}, async request => {
  const uid = requireAuth(request);
  const {id} = request.data || {};
  if (typeof id !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(id)) throw new HttpsError('invalid-argument','Invalid vault item.');
  const refs = vaultRefs(uid);
  const ref = refs.items.doc(id);
  const original = await ref.get();
  if (!original.exists) return {deleted:true};
  if (original.get('source') === 'reset') throw new HttpsError('failed-precondition','Remove this from My own reset instead.');
  const path = vaultPath(uid, original.get('storage_path'));
  await vaultBucket().file(path).delete({ignoreNotFound:true});
  return db.runTransaction(async tx => {
    const used = await usageState(tx,refs);
    const item = await tx.get(ref);
    if (!item.exists) return {deleted:true};
    if (item.get('storage_path') !== path) throw new HttpsError('aborted','File changed. Refresh the vault.');
    const bytesUsed = Math.max(0,used - Math.max(0,Number(item.get('size_bytes'))||0));
    tx.delete(ref);
    tx.set(refs.usage,{bytesUsed},{merge:true});
    return {deleted:true,bytesUsed};
  });
});

// ---------- Reset Me "My own reset" items & Soundscape saved songs ----------
// Free = 1 of each, Legacy+/employer tiers = unlimited. Owner-only; written by callables only.
const musicService = raw => {
  let u;
  try { u = new URL(typeof raw === 'string' ? raw.trim() : ''); } catch (_) { return null; }
  if (u.protocol !== 'https:' || u.username || u.password || u.href.length > 300) return null;
  const h = u.hostname.toLowerCase();
  let service = null;
  if (['open.spotify.com', 'spotify.link'].includes(h)) service = 'spotify';
  else if (h === 'music.apple.com') service = 'apple_music';
  else if (h === 'youtube.com' || h.endsWith('.youtube.com') || h === 'youtu.be') service = 'youtube';
  return service ? {service, url: u.href} : null;
};
const itemTitle = (v, max, fallback) => {
  const t = typeof v === 'string' ? v.trim() : '';
  if (t.length > max) throw new HttpsError('invalid-argument', 'Titles can be up to ' + max + ' characters.');
  return t || fallback;
};
const itemId = v => {
  if (typeof v !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(v)) throw new HttpsError('invalid-argument', 'Invalid item.');
  return v;
};
const ownerList = (uid, name) => userRef(uid).collection(name);
const listLock = (uid, name) => userRef(uid).collection('meta').doc(name + 'Writes');

// Creates one owner item, enforcing the Free limit inside a transaction.
async function addOwnerItem(uid, name, makeRef, build, limitMessage) {
  const col = ownerList(uid, name);
  const lock = listLock(uid, name);
  return db.runTransaction(async tx => {
    await tx.get(lock);
    const tier = (await tx.get(tierRef(uid))).get('tier');
    if (!paidTier(tier)) {
      const existing = await tx.get(col.limit(1));
      if (!existing.empty) throw new HttpsError('resource-exhausted', limitMessage);
    }
    const ref = makeRef(col);
    const dup = await tx.get(ref);
    if (dup.exists) return {id: ref.id, saved: true};
    const item = await build(tx);
    tx.set(lock, {updatedAt: FieldValue.serverTimestamp()});
    tx.create(ref, {...item, created_at: FieldValue.serverTimestamp()});
    return {id: ref.id, saved: true};
  });
}

exports.addResetItem = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const d = request.data || {};
  const kind = d.kind;
  if (!['photo', 'video', 'voice', 'link'].includes(kind)) throw new HttpsError('invalid-argument', 'Choose a photo, video, voice note or song link.');
  const limitMessage = 'Free includes one reset item. Choose Legacy+ to add more.';
  if (kind === 'link') {
    const m = musicService(d.url);
    if (!m) throw new HttpsError('invalid-argument', 'Use a link from YouTube, Spotify or Apple Music.');
    const title = itemTitle(d.title, 80, '');
    if (!title) throw new HttpsError('invalid-argument', 'Add a title for this link.');
    return addOwnerItem(uid, 'resetItems', c => c.doc(), async () => ({kind, title, url: m.url, service: m.service}), limitMessage);
  }
  // File kinds: the file was uploaded and registered through registerVaultUpload (vault quota).
  const path = vaultPath(uid, d.path);
  const vaultId = crypto.createHash('sha256').update(path).digest('hex');
  let duration = null;
  if (kind === 'video') {
    duration = d.duration_sec;
    if (!Number.isInteger(duration) || duration < 1 || duration > 30) throw new HttpsError('invalid-argument', 'Videos can be up to 30 seconds.');
  }
  const title = itemTitle(d.title, 80, kind === 'photo' ? 'Comfort photo' : kind === 'video' ? 'Comfort video' : 'Voice note');
  return addOwnerItem(uid, 'resetItems', c => c.doc(vaultId), async tx => {
    const vault = await tx.get(vaultRefs(uid).items.doc(vaultId));
    if (!vault.exists || vault.get('storage_path') !== path || vault.get('source') !== 'reset') {
      throw new HttpsError('failed-precondition', 'Please finish uploading the file first.');
    }
    return {kind, title, url: vault.get('url'), storage_path: path, vault_id: vaultId,
      size_bytes: Math.max(0, Number(vault.get('size_bytes')) || 0), ...(duration ? {duration_sec: duration} : {})};
  }, limitMessage);
});

exports.deleteResetItem = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const id = itemId((request.data || {}).id);
  const ref = ownerList(uid, 'resetItems').doc(id);
  const snap = await ref.get();
  if (!snap.exists) return {deleted: true};
  const path = snap.get('storage_path');
  if (typeof path === 'string' && path) {
    // Free the vault quota the file was using.
    const refs = vaultRefs(uid);
    vaultPath(uid, path);
    await vaultBucket().file(path).delete({ignoreNotFound: true});
    await db.runTransaction(async tx => {
      const used = await usageState(tx, refs);
      const vref = refs.items.doc(String(snap.get('vault_id')));
      const v = await tx.get(vref);
      if (v.exists && v.get('storage_path') === path) {
        tx.delete(vref);
        tx.set(refs.usage, {bytesUsed: Math.max(0, used - Math.max(0, Number(v.get('size_bytes')) || 0))}, {merge: true});
      }
      tx.delete(ref);
    });
    return {deleted: true};
  }
  await ref.delete();
  return {deleted: true};
});

exports.addSavedSong = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const d = request.data || {};
  const m = musicService(d.url);
  if (!m) throw new HttpsError('invalid-argument', 'Use a link from YouTube, Spotify or Apple Music.');
  const title = itemTitle(d.title, 80, '');
  if (!title) throw new HttpsError('invalid-argument', 'Add a title for this song.');
  const genre = d.genre ? String(d.genre) : '';
  if (genre && !SOUND_GENRES.includes(genre)) throw new HttpsError('invalid-argument', 'Pick a genre.');
  return addOwnerItem(uid, 'savedSongs', c => c.doc(), async () => ({title, url: m.url, service: m.service, ...(genre ? {genre} : {})}),
    'Free includes one saved song or playlist. Choose Legacy+ to save more.');
});

exports.deleteSavedSong = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  await ownerList(uid, 'savedSongs').doc(itemId((request.data || {}).id)).delete();
  return {deleted: true};
});

// ---------- Sounds catalog (server-only collection, read through listSounds) ----------
const SOUND_GENRES = ['hiphop', 'rnb_soul', 'jazz', 'gospel', 'islamic', 'classical', 'calm'];

function soundItem(raw) {
  const d = raw || {};
  const title = String(d.title || '').trim().slice(0, 100);
  const kind = d.kind === 'audio' ? 'audio' : 'link';
  let url = String(d.url || '').trim();
  if (kind === 'audio') {
    if (!url.startsWith('https://pdfam-e9erit.web.app/')) throw new HttpsError('invalid-argument', 'Audio must be hosted by PDFAM.');
  } else {
    const m = musicService(url);
    if (!m) throw new HttpsError('invalid-argument', 'Use a link from YouTube, Spotify or Apple Music.');
    url = m.url;
  }
  if (!title) throw new HttpsError('invalid-argument', 'Every item needs a title.');
  return {title, subtitle: String(d.subtitle || '').trim().slice(0, 100), url, kind};
}

exports.adminUpsertSounds = onCall({region: REGION}, async request => {
  await requireAdmin(request);
  const d = request.data || {};
  const batch = db.batch();
  for (const g of Array.isArray(d.genres) ? d.genres : []) {
    if (!SOUND_GENRES.includes(g.id) || !Array.isArray(g.items) || !g.items.length || g.items.length > 40) {
      throw new HttpsError('invalid-argument', 'Each genre needs 1 to 40 items.');
    }
    batch.set(db.collection('soundsCatalog').doc(g.id), {
      reflection: String(g.reflection || '').trim().slice(0, 300), items: g.items.map(soundItem), updated_at: FieldValue.serverTimestamp(),
    });
  }
  if (d.featured) batch.set(db.collection('soundsCatalog').doc('featured'), soundItem(d.featured));
  await batch.commit();
  return {ok: true};
});

exports.listSounds = onCall({region: REGION}, async request => {
  requireAuth(request);
  const docs = new Map((await db.collection('soundsCatalog').get()).docs.map(x => [x.id, x.data()]));
  const genres = {};
  for (const id of SOUND_GENRES) {
    const g = docs.get(id);
    if (g) genres[id] = {reflection: g.reflection, items: g.items};
  }
  const f = docs.get('featured');
  return {genres, featured: f ? {title: f.title, subtitle: f.subtitle, url: f.url} : null};
});

// ---------- Owner-only sample starter content (server-only state) ----------
const SAMPLE_SECTIONS = ['home_story', 'feed_table', 'feed_grandma', 'tributes', 'memorial_reels', 'memorial_cards', 'memorial_tributes',
  'msg_guide', 'msg_pool', 'live_room', 'live_upcoming', 'music_soul', 'music_jazz', 'vault_voice', 'vault_letters',
  'beneficiary', 'shop_catering', 'shop_flowers', 'reset_photo', 'reset_voice', 'wallet_contacts', 'wallet_activity'];

exports.dismissSample = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const list = [].concat((request.data || {}).section || []).map(String);
  if (!list.length || list.length > SAMPLE_SECTIONS.length || !list.every(x => SAMPLE_SECTIONS.includes(x))) {
    throw new HttpsError('invalid-argument', 'Unknown sample.');
  }
  await db.collection('sampleState').doc(uid).set({dismissed: Object.fromEntries(list.map(x => [x, true]))}, {merge: true});
  return {ok: true};
});

exports.getSampleState = onCall({region: REGION}, async request => {
  const uid = requireAuth(request);
  const ref = db.collection('sampleState').doc(uid);
  const dismissed = ((await ref.get()).data() || {}).dismissed || {};
  const found = {};
  // Sections whose real items the app cannot see from one screen: once one exists, the samples stay gone.
  if (!dismissed.feed_table || !dismissed.feed_grandma) {
    if (!(await db.collection('topicPosts').where('author_uid', '==', uid).limit(1).get()).empty) found.feed_table = found.feed_grandma = true;
  }
  if (!dismissed.home_story) {
    if (!(await db.collection('profileItems').doc(uid).collection('items').where('type', '==', 'reel').limit(1).get()).empty) found.home_story = true;
  }
  if (Object.keys(found).length) await ref.set({dismissed: found}, {merge: true});
  return {dismissed: Object.keys({...dismissed, ...found})};
});

// ---------- one-time bio migration (admin only, idempotent) ----------
exports.adminMigrateBios = onCall({ region: REGION, timeoutSeconds: 300 }, async (request) => {
  await requireAdmin(request);
  const out = { publicProfiles: { found: 0, copied: 0, removed: 0 }, users: { found: 0, copied: 0, removed: 0 } };
  for (const col of ['publicProfiles', 'users']) {
    const snap = await db.collection(col).get();
    for (const d of snap.docs) {
      const bio = d.get('bio');
      if (bio === undefined) continue;
      out[col].found++;
      const target = db.collection('profileDetails').doc(d.id);
      const t = await target.get();
      const existing = t.exists ? t.get('bio') : '';
      if (typeof bio === 'string' && bio.trim() && !(typeof existing === 'string' && existing.trim())) {
        await target.set({ bio }, { merge: true });
        out[col].copied++;
      }
      await d.ref.update({ bio: FieldValue.delete() });
      out[col].removed++;
    }
  }
  return out;
});

// ============================================================
// Phase 2 Module 2: Profile Customization Studio
// ============================================================
const { getStorage } = require('firebase-admin/storage');

function tsMillis(v) {
  if (!v) return 0;
  if (typeof v.toMillis === 'function') return v.toMillis();
  if (typeof v === 'number') return v;
  return 0;
}

// Same visibility logic as the Firestore rules: owner, public item on a profile the
// caller can see (not private, or approved follower), or Legacy Circle member. Blocks win.
async function canSeeItem(me, ownerUid, item) {
  if (me === ownerUid) return true;
  if ((await isBlocked(ownerUid, me)) || (await isBlocked(me, ownerUid))) return false;
  if (item.visibility === 'circle') {
    return (await userRef(ownerUid).collection('legacyCircle').doc(me).get()).exists;
  }
  if (item.visibility !== 'public') return false;
  const ps = await db.collection('profileSettings').doc(ownerUid).get();
  if (!ps.exists || ps.get('is_private') !== true) return true;
  const f = await userRef(ownerUid).collection('followers').doc(me).get();
  return f.exists && f.get('status') === 'approved';
}

exports.votePoll = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const d = request.data || {};
  const ownerUid = strArg(d.ownerUid, 'ownerUid');
  const pollId = strArg(d.pollId, 'pollId');
  const option = d.option;
  if (!Number.isInteger(option) || option < 0 || option > 3) {
    throw new HttpsError('invalid-argument', 'Pick a valid option.');
  }
  const pollRef = db.collection('profileItems').doc(ownerUid).collection('items').doc(pollId);
  const voteRef = pollRef.collection('votes').doc(me);
  const result = await db.runTransaction(async (tx) => {
    const [poll, vote] = await Promise.all([tx.get(pollRef), tx.get(voteRef)]);
    if (!poll.exists || poll.get('type') !== 'poll') throw new HttpsError('not-found', 'Poll not found.');
    if (!(await canSeeItem(me, ownerUid, poll.data()))) {
      throw new HttpsError('permission-denied', "You can't vote on this poll.");
    }
    const options = poll.get('options') || [];
    if (option >= options.length) throw new HttpsError('invalid-argument', 'Pick a valid option.');
    const closes = tsMillis(poll.get('closes_at'));
    if (closes && Date.now() > closes) throw new HttpsError('failed-precondition', 'This poll is closed.');
    if (vote.exists) throw new HttpsError('already-exists', 'You already voted on this poll.');
    const counts = (poll.get('counts') || options.map(() => 0)).map((n) => Number(n) || 0);
    while (counts.length < options.length) counts.push(0);
    counts[option] += 1;
    const total = counts.reduce((a, b) => a + b, 0);
    tx.set(voteRef, { option, voted_at: FieldValue.serverTimestamp() });
    tx.update(pollRef, { counts, total });
    return { counts, total };
  });
  return { ok: true, ...result };
});

exports.addToLegacyCircle = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const member = strArg(request.data && request.data.memberUid, 'memberUid');
  if (member === me) throw new HttpsError('invalid-argument', "You can't add yourself.");
  if ((await isBlocked(me, member)) || (await isBlocked(member, me))) {
    throw new HttpsError('permission-denied', "You can't add this member.");
  }
  const f = await userRef(me).collection('followers').doc(member).get();
  if (!f.exists || f.get('status') !== 'approved') {
    throw new HttpsError('failed-precondition', 'Only approved followers can join your Legacy Circle.');
  }
  const handle = String(f.get('follower_handle') || '') || normalizeHandle((await memberHandle(member)));
  await userRef(me).collection('legacyCircle').doc(member).set({
    added_at: FieldValue.serverTimestamp(),
    handle: String(handle).replace(/^@/, ''),
    name: String(f.get('follower_name') || ''),
  });
  return { ok: true };
});

exports.removeFromLegacyCircle = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const member = strArg(request.data && request.data.memberUid, 'memberUid');
  await userRef(me).collection('legacyCircle').doc(member).delete();
  return { ok: true };
});

// ---------- reports (admin) ----------
function itemPathParts(path) {
  const m = /^profileItems\/([^/]+)\/items\/([^/]+)$/.exec(String(path || ''));
  if (!m) throw new HttpsError('invalid-argument', 'Invalid item path.');
  return { uid: m[1], id: m[2] };
}

exports.adminListReports = onCall({ region: REGION }, async (request) => {
  await requireAdmin(request);
  const snap = await db.collection('contentReports').orderBy('created_at', 'desc').limit(100).get();
  const out = [];
  for (const r of snap.docs) {
    const d = r.data();
    let exists = false, type = '', preview = '';
    try {
      const tp = /^topicPosts\/([^/]+)$/.exec(String(d.item_path || ''));
      if (tp) {
        const it = await db.collection('topicPosts').doc(tp[1]).get();
        if (it.exists) {
          exists = true;
          type = 'topic post';
          preview = String(it.get('text') || '').slice(0, 120);
        }
      } else if (/^(chatMessages|pendingTributes)\//.test(String(d.item_path || ''))) {
        exists = true;
        type = d.item_path.startsWith('chat') ? 'chat message' : 'tribute';
        preview = String(d.preview || '');
      } else {
        const { uid, id } = itemPathParts(d.item_path);
        const it = await db.collection('profileItems').doc(uid).collection('items').doc(id).get();
        if (it.exists) {
          exists = true;
          type = String(it.get('type') || '');
          preview = String(it.get('title') || it.get('question') || it.get('caption') || '').slice(0, 120);
        }
      }
    } catch (e) { /* bad path: show as missing */ }
    out.push({
      id: r.id,
      reason: String(d.reason || ''),
      item_path: String(d.item_path || ''),
      reporter_uid: String(d.reporter_uid || ''),
      reporter_handle: await memberHandle(String(d.reporter_uid || '')),
      owner_uid: String(d.owner_uid || ''),
      owner_handle: await memberHandle(String(d.owner_uid || '')),
      created_at: tsMillis(d.created_at),
      exists, type, preview,
    });
  }
  return { reports: out };
});

exports.adminDismissReport = onCall({ region: REGION }, async (request) => {
  await requireAdmin(request);
  const id = strArg(request.data && request.data.reportId, 'reportId');
  await db.collection('contentReports').doc(id).delete();
  return { ok: true };
});

async function deleteStorageUrl(url) {
  const m = /^https:\/\/firebasestorage\.googleapis\.com\/v0\/b\/([^/]+)\/o\/([^?]+)/.exec(String(url || ''));
  if (!m) return;
  try {
    await getStorage().bucket(m[1]).file(decodeURIComponent(m[2])).delete({ ignoreNotFound: true });
  } catch (e) { console.warn('storage delete failed', e.message); }
}

exports.adminDeleteItem = onCall({ region: REGION }, async (request) => {
  await requireAdmin(request);
  const path = strArg(request.data && request.data.path, 'path');
  const other = /^(chatMessages|pendingTributes)\/([A-Za-z0-9_-]+)$/.exec(path);
  if (other) {
    if (other[1] === 'chatMessages') await hooks.deleteChatMessage(other[2]);
    else await db.collection('pendingTributes').doc(other[2]).delete();
    const reps = await db.collection('contentReports').where('item_path', '==', path).get();
    await Promise.all(reps.docs.map((r) => r.ref.delete()));
    return { ok: true, deleted: true, reportsCleared: reps.size };
  }
  const { uid, id } = itemPathParts(path);
  const ref = db.collection('profileItems').doc(uid).collection('items').doc(id);
  const snap = await ref.get();
  if (snap.exists) {
    for (const f of ['media_url', 'thumb_url', 'image_url']) await deleteStorageUrl(snap.get(f));
    await db.recursiveDelete(ref);
  }
  const reps = await db.collection('contentReports').where('item_path', '==', path).get();
  await Promise.all(reps.docs.map((r) => r.ref.delete()));
  return { ok: true, deleted: snap.exists, reportsCleared: reps.size };
});

// ---------- Stale live rooms: heartbeat + cleanup ----------
const LIVE_STALE_MS = 10 * 60 * 1000;

exports.liveHeartbeat = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const { ref, snap } = await loadSession(request.data && request.data.sessionId);
  if (snap.get('host_uid') !== uid) {
    throw new HttpsError('permission-denied', 'Only the host can send a heartbeat.');
  }
  await ref.update({ last_heartbeat: FieldValue.serverTimestamp() });
  return { ok: true };
});

exports.closeStaleLiveSessions = onCall({ region: REGION }, async (request) => {
  requireAuth(request);
  const snaps = await db.collection('liveSessions').where('status', '==', 'live').get();
  const cutoff = Date.now() - LIVE_STALE_MS;
  let closed = 0;
  for (const doc of snaps.docs) {
    const t = doc.get('last_heartbeat') || doc.get('started_at') || doc.get('created_at');
    const ms = t && typeof t.toMillis === 'function' ? t.toMillis() : 0;
    if (ms < cutoff) {
      if (await endSessionRef(doc.ref)) closed++;
    }
  }
  return { ok: true, closed };
});


// ---------- Milestone 3: Daily Peace Check-In, streak, Topic Feed ----------
const { FieldPath } = require('firebase-admin/firestore');
const TOPICS = ['everyday_life', 'good_vibes', 'food', 'music_fun', 'community_local', 'family_stories', 'grief_healing', 'legacy_planning', 'faith_calm'];
const DAY_RE = /^\d{4}-\d{2}-\d{2}$/;
const dayMs = (day) => { const [y, m, d] = day.split('-').map(Number); return Date.UTC(y, m - 1, d); };
const dayOf = (ms) => new Date(ms).toISOString().slice(0, 10);

// Peace Streak: consecutive check-in days ending today or yesterday (the member's local day).
exports.getPeaceStreak = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const d = request.data || {};
  const off = Number.isFinite(d.offsetMin) && Math.abs(d.offsetMin) <= 840 ? Math.trunc(d.offsetMin) : 0;
  const nowLocal = Date.now() + off * 60000;
  const today = dayOf(nowLocal);
  // Default id order needs no index; one doc per day, so reading the lot stays small.
  let q = userRef(uid).collection('checkIns');
  if (d.history !== true) q = q.select('mood');
  const snap = await q.get();
  const byDay = new Map();
  for (const doc of snap.docs.reverse()) if (DAY_RE.test(doc.id)) byDay.set(doc.id, doc.data());
  const DAY = 86400000;
  let cur = byDay.has(today) ? dayMs(today) : (byDay.has(dayOf(dayMs(today) - DAY)) ? dayMs(today) - DAY : null);
  let streak = 0;
  while (cur !== null && byDay.has(dayOf(cur))) { streak++; cur -= DAY; }
  const sunday = dayMs(today) - new Date(nowLocal).getUTCDay() * DAY;
  const week = [];
  for (let i = 0; i < 7; i++) {
    const day = dayOf(sunday + i * DAY);
    week.push({ day, checked: byDay.has(day), today: day === today });
  }
  const out = {
    streak, week, today,
    checkedToday: byDay.has(today),
    todayMood: byDay.has(today) ? String(byDay.get(today).mood || '') : '',
  };
  if (d.history === true) {
    out.history = [...byDay.entries()].slice(0, 90).map(([day, v]) => ({
      day, mood: String(v.mood || ''), note: String(v.note || ''),
    }));
  }
  return out;
});

async function canSeeTopicPost(me, post) {
  const author = String(post.author_uid || '');
  if (!author) return false;
  if (me === author) return true;
  if ((await isBlocked(author, me)) || (await isBlocked(me, author))) return false;
  if (post.audience === 'circle') {
    return (await userRef(author).collection('legacyCircle').doc(me).get()).exists;
  }
  if (post.audience !== 'community') return false;
  const ps = await db.collection('profileSettings').doc(author).get();
  if (!ps.exists || ps.get('is_private') !== true) return true;
  const f = await userRef(author).collection('followers').doc(me).get();
  return f.exists && f.get('status') === 'approved';
}

// Feed reads go through this callable: it applies private-profile, Legacy Circle and block rules together.
exports.listTopicPosts = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const topic = request.data && request.data.topic;
  if (topic !== 'all' && !TOPICS.includes(topic)) throw new HttpsError('invalid-argument', 'Pick a valid topic.');
  const snap = await db.collection('topicPosts').orderBy('created_at', 'desc').limit(200).get();
  const photos = new Map();
  const photoOf = async (u) => {
    if (!photos.has(u)) {
      let v = '';
      try { v = String((await db.collection('publicProfiles').doc(u).get()).get('photo_url') || ''); } catch (_) {}
      photos.set(u, v);
    }
    return photos.get(u);
  };
  const cache = new Map();
  const posts = [];
  for (const doc of snap.docs) {
    const p = doc.data();
    if (p.hidden === true || (topic !== 'all' && p.topic !== topic)) continue;
    const key = p.author_uid + '|' + p.audience;
    if (!cache.has(key)) cache.set(key, await canSeeTopicPost(me, p));
    if (!cache.get(key)) continue;
    posts.push({
      id: doc.id, author_uid: p.author_uid, handle: String(p.handle || ''),
      topic: p.topic, text: String(p.text || ''), image_url: String(p.image_url || ''),
      audience: p.audience, created_at: tsMillis(p.created_at), mine: p.author_uid === me,
      photo_url: await photoOf(p.author_uid),
    });
    if (posts.length >= 50) break;
  }
  // Only the caller's own encouragements are returned. There are no counts.
  if (posts.length) {
    const marks = await db.getAll(...posts.map((p) => db.collection('encouragements').doc(p.id + '_' + me)));
    posts.forEach((p, i) => { p.encouraged = marks[i].exists; });
  }
  return { posts };
});

exports.createTopicPost = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const d = request.data || {};
  const topic = d.topic || 'everyday_life';
  if (!TOPICS.includes(topic)) throw new HttpsError('invalid-argument', 'Pick a topic.');
  if (!['community', 'circle'].includes(d.audience)) throw new HttpsError('invalid-argument', 'Pick an audience.');
  const text = typeof d.text === 'string' ? d.text.trim() : '';
  if (!text && !d.image_url) throw new HttpsError('invalid-argument', 'Add a photo or write something first.');
  if (text.length > 1000) throw new HttpsError('invalid-argument', 'Please keep it under 1000 characters.');
  let image = '';
  if (d.image_url) {
    const bad = () => { throw new HttpsError('invalid-argument', 'That photo could not be used.'); };
    let u;
    try { u = new URL(String(d.image_url)); } catch (_) { bad(); }
    const prefix = '/v0/b/pdfam-e9erit.firebasestorage.app/o/';
    if (u.protocol !== 'https:' || u.username || u.password ||
        u.hostname !== 'firebasestorage.googleapis.com' || !u.pathname.startsWith(prefix)) bad();
    let path;
    try { path = decodeURIComponent(u.pathname.slice(prefix.length)); } catch (_) { bad(); }
    const base = 'users/' + uid + '/topics/';
    if (!path.startsWith(base) || !/^[a-zA-Z0-9_.-]+$/.test(path.slice(base.length))) bad();
    image = u.href;
  }
  const me = await userRef(uid).get();
  const handle = (displayHandle(me.exists ? me.data() : {}, '') || (await memberHandle(uid))).replace(/^@/, '');
  const day = new Date().toISOString().slice(0, 10);
  const rateRef = userRef(uid).collection('meta').doc('topicPostRate');
  const postRef = db.collection('topicPosts').doc();
  await db.runTransaction(async (tx) => {
    const r = await tx.get(rateRef);
    const count = r.exists && r.get('day') === day ? Number(r.get('count') || 0) : 0;
    if (count >= 10) throw new HttpsError('resource-exhausted', "You've shared 10 thoughts today. Please come back tomorrow.");
    tx.set(rateRef, { day, count: count + 1 });
    tx.set(postRef, {
      author_uid: uid, handle, topic, text, image_url: image,
      audience: d.audience, created_at: FieldValue.serverTimestamp(), hidden: false,
    });
  });
  return { ok: true, id: postRef.id };
});

exports.deleteTopicPost = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const id = strArg(request.data && request.data.postId, 'postId');
  const ref = db.collection('topicPosts').doc(id);
  const snap = await ref.get();
  if (snap.exists && snap.get('author_uid') !== uid) {
    const u = await userRef(uid).get();
    if (!u.exists || u.get('is_admin') !== true) throw new HttpsError('permission-denied', 'You can only delete your own posts.');
  }
  if (snap.exists) {
    await deleteStorageUrl(snap.get('image_url'));
    await ref.delete();
  }
  const marks = await db.collection('encouragements').where('post_id', '==', id).get();
  await Promise.all(marks.docs.map((m) => m.ref.delete()));
  const reps = await db.collection('contentReports').where('item_path', '==', 'topicPosts/' + id).get();
  await Promise.all(reps.docs.map((r) => r.ref.delete()));
  return { ok: true, deleted: snap.exists };
});


// One private "Encourage" per member per post. Server-only collection, never counted publicly.
exports.encouragePost = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const id = strArg(request.data && request.data.postId, 'postId');
  const post = await db.collection('topicPosts').doc(id).get();
  if (!post.exists || post.get('hidden') === true || !(await canSeeTopicPost(uid, post.data()))) {
    throw new HttpsError('not-found', 'That post is no longer available.');
  }
  const author = post.get('author_uid');
  if (author === uid) throw new HttpsError('failed-precondition', 'This is your own post.');
  const ref = db.collection('encouragements').doc(id + '_' + uid);
  const created = await db.runTransaction(async (tx) => {
    if ((await tx.get(ref)).exists) return false;
    tx.set(ref, { post_id: id, uid, author_uid: author, created_at: FieldValue.serverTimestamp() });
    return true;
  });
  if (created) {
    const inCircle = post.get('audience') === 'circle';
    await notify(author, {
      id: 'encourage_' + id + '_' + uid, type: 'encourage', title: 'Encouragement',
      body: (await memberHandle(uid)) + (inCircle ? ' in your Family Circle' : '') + ' encouraged your post.',
      fromUid: uid, linkUid: uid,
    });
  }
  return { ok: true };
});

// ---------- Batch F1: stories row, account deletion ----------
exports.listStories = onCall({ region: REGION }, async (request) => {
  const me = requireAuth(request);
  const ids = new Set();
  (await userRef(me).collection('legacyCircle').limit(60).get()).forEach((d) => ids.add(d.id));
  (await userRef(me).collection('following').where('status', '==', 'approved').limit(60).get()).forEach((d) => ids.add(d.id));
  ids.delete(me);
  const out = [];
  for (const uid of [...ids].slice(0, 80)) {
    try {
      if ((await isBlocked(uid, me)) || (await isBlocked(me, uid))) continue;
      const snap = await db.collection('profileItems').doc(uid).collection('items').where('type', '==', 'reel').limit(20).get();
      if (snap.empty) continue;
      const inCircle = (await userRef(uid).collection('legacyCircle').doc(me).get()).exists;
      let pub = null;
      const items = [];
      for (const d of snap.docs) {
        const v = d.data();
        if (v.visibility === 'circle') { if (!inCircle) continue; }
        else if (v.visibility === 'public') {
          if (pub === null) {
            const ps = await db.collection('profileSettings').doc(uid).get();
            if (!ps.exists || ps.get('is_private') !== true) pub = true;
            else { const f = await userRef(uid).collection('followers').doc(me).get(); pub = f.exists && f.get('status') === 'approved'; }
          }
          if (!pub) continue;
        } else continue;
        items.push({ _id: d.id, type: 'reel', visibility: v.visibility, media_type: v.media_type || 'photo',
          media_url: String(v.media_url || ''), caption: String(v.caption || ''),
          duration_sec: Number(v.duration_sec) || 0, created_at: tsMillis(v.created_at) });
      }
      if (!items.length) continue;
      items.sort((a, b) => b.created_at - a.created_at);
      const prof = await db.collection('publicProfiles').doc(uid).get();
      out.push({ uid, handle: String(prof.get('handle') || '').replace(/^@/, ''), photo_url: String(prof.get('photo_url') || ''),
        latest: items[0].created_at, items });
    } catch (e) { console.error('story skip', e.code || ''); }
  }
  out.sort((a, b) => b.latest - a.latest);
  return { stories: out.slice(0, 30) };
});

exports.deleteMyAccount = onCall({ region: REGION, timeoutSeconds: 300, memory: '512MiB' }, async (request) => {
  const uid = requireAuth(request);
  if (!request.data || request.data.confirm !== 'DELETE') throw new HttpsError('failed-precondition', 'Please confirm the deletion.');
  const step = async (fn) => { try { await fn(); } catch (e) { console.error('delete step failed', e.code || e.type || ''); } };
  // 1. Stripe subscription (active/trialing/past_due) is cancelled first; a failure stops the deletion so nobody is billed after deleting.
  const billing = await db.collection('stripePrivate').doc(uid).get();
  const customer = billing.exists ? billing.get('stripe_customer_id') : null;
  if (customer) {
    try {
      const stripe = stripeClient();
      const subs = await stripe.subscriptions.list({ customer, status: 'all', limit: 20 });
      for (const sub of subs.data) {
        if (['active', 'trialing', 'past_due', 'unpaid'].includes(sub.status)) await stripe.subscriptions.cancel(sub.id);
      }
    } catch (e) {
      console.error('delete: stripe cancel failed', e.type || '', e.code || '');
      throw new HttpsError('unavailable', 'We could not cancel your subscription, so nothing was deleted. Please try again or contact pdfaminc@gmail.com.');
    }
  }
  // 2. Public/profile docs
  const handleSnap = await Promise.all([
    db.collection('publicProfiles').doc(uid).get(),
    userRef(uid).get(),
  ]);
  const handles = new Set();
  for (const sn of handleSnap) {
    for (const k of ['handle', 'user_handle']) {
      const h = sn.exists ? String(sn.get(k) || '') : '';
      if (h) { handles.add(h); handles.add(h.replace(/^@/, '')); handles.add(h.replace(/^@/, '').toLowerCase()); }
    }
  }
  for (const h of handles) {
    if (!h) continue;
    await step(async () => {
      const r = db.collection('usernames').doc(h);
      const sn = await r.get();
      const owner = sn.exists ? (sn.get('uid') || sn.get('owner_uid') || sn.get('user_id') || '') : '';
      if (sn.exists && (!owner || owner === uid)) await r.delete();
    });
  }
  await step(async () => {
    const q = await db.collection('usernames').where('uid', '==', uid).get();
    for (const d of q.docs) await d.ref.delete();
  });
  for (const col of ['publicProfiles', 'profileSettings', 'profileDetails', 'profileLayout', 'accountTiers', 'stripePrivate', 'sampleState']) {
    await step(() => db.collection(col).doc(uid).delete());
  }
  await step(() => db.recursiveDelete(db.collection('profileItems').doc(uid)));
  // 3. topic posts (and images) + reports about them
  await step(async () => {
    const posts = await db.collection('topicPosts').where('author_uid', '==', uid).get();
    for (const d of posts.docs) {
      const reps = await db.collection('contentReports').where('item_path', '==', 'topicPosts/' + d.id).get();
      for (const r of reps.docs) await r.ref.delete();
      await d.ref.delete();
    }
  });
  // 4. followers/following mirrors on other members
  await step(async () => {
    for (const sub of ['followers', 'following']) {
      const mine = await userRef(uid).collection(sub).get();
      const other = sub === 'followers' ? 'following' : 'followers';
      for (const d of mine.docs) await userRef(d.id).collection(other).doc(uid).delete();
    }
    const circ = await userRef(uid).collection('legacyCircle').get();
    for (const d of circ.docs) await userRef(d.id).collection('legacyCircle').doc(uid).delete();
  });
  // 5. users/{uid} and all subcollections (love token records live in loveTokens and are kept)
  await step(() => db.recursiveDelete(userRef(uid)));
  // Memorial pages, tributes and the Stream chat user
  await step(() => hooks.removeAccountData(uid));
  await step(async () => {
    for (const field of ['uid', 'author_uid']) {
      const q = await db.collection('encouragements').where(field, '==', uid).get();
      await Promise.all(q.docs.map((m) => m.ref.delete()));
    }
  });
  // 6. Storage
  await step(() => getStorage().bucket('pdfam-e9erit.firebasestorage.app').deleteFiles({ prefix: 'users/' + uid + '/', force: true }));
  // 7. Auth user last
  await getAuth().deleteUser(uid);
  return { ok: true };
});

// ---------- F2: billing portal + data export ----------
exports.createBillingPortalSession = onCall({ region: REGION }, async (request) => {
  const uid = requireAuth(request);
  const billing = await db.collection('stripePrivate').doc(uid).get();
  const customer = billing.exists ? billing.get('stripe_customer_id') : null;
  if (!customer) {
    throw new HttpsError('failed-precondition', 'There is no paid subscription on this account. Sponsor-provided plans are managed by your sponsor.');
  }
  try {
    const session = await stripeClient().billingPortal.sessions.create({
      customer, return_url: SITE + '/stripe-return.html?legacy=manage',
    });
    return { url: session.url };
  } catch (_) {
    throw new HttpsError('unavailable', 'Plan management is unavailable right now. Please contact PDFAM support.');
  }
});

// Builds a JSON of the member's own data in their own Storage folder and returns a download link.
exports.exportMyData = onCall({ region: REGION, timeoutSeconds: 120, memory: '512MiB' }, async (request) => {
  const uid = requireAuth(request);
  const clean = (v) => {
    if (v && typeof v.toDate === 'function') return v.toDate().toISOString();
    if (Array.isArray(v)) return v.map(clean);
    if (v && typeof v === 'object') { const o = {}; for (const k of Object.keys(v)) o[k] = clean(v[k]); return o; }
    return v;
  };
  const dump = async (q) => (await q.get()).docs.map((d) => ({ id: d.id, ...clean(d.data()) }));
  const out = { exported_at: new Date().toISOString(), uid };
  const userSnap = await db.collection('users').doc(uid).get();
  out.profile = userSnap.exists ? clean(userSnap.data()) : null;
  for (const col of ['publicProfiles', 'profileSettings', 'profileDetails', 'profileLayout', 'accountTiers']) {
    const s = await db.collection(col).doc(uid).get();
    out[col] = s.exists ? clean(s.data()) : null;
  }
  out.collections = {};
  const subs = await db.collection('users').doc(uid).listCollections();
  for (const c of subs) {
    if (['notifications'].includes(c.id)) continue;
    out.collections[c.id] = await dump(c.limit(1000));
  }
  out.profileItems = await dump(db.collection('profileItems').doc(uid).collection('items').limit(1000));
  out.topicPosts = await dump(db.collection('topicPosts').where('author_uid', '==', uid).limit(1000));
  out.loveTokens = (await dump(db.collection('loveTokens').where('participants', 'array-contains', uid).limit(1000)))
    .map((t) => { const { checkout_session_id, ...rest } = t; return rest; });
  const path = 'users/' + uid + '/exports/pdfam-export-' + Date.now() + '.json';
  const file = vaultBucket().file(path);
  const token = crypto.randomUUID();
  await file.save(JSON.stringify(out, null, 2), {
    contentType: 'application/json',
    metadata: { metadata: { firebaseStorageDownloadTokens: token } },
  });
  const url = 'https://firebasestorage.googleapis.com/v0/b/pdfam-e9erit.firebasestorage.app/o/' +
    encodeURIComponent(path) + '?alt=media&token=' + token;
  return { url };
});

// ---------- Milestone 4: chat, Care Pools, memorial pages ----------
Object.assign(exports, require('./m4')({
  db, FieldValue, REGION, requireAuth, requireAdmin, normalizeHandle, findUserByHandle,
  memberHandle, isBlocked, userRef, notify, strArg, stripeClient, v2Verified, V2_INCLUDE, hooks,
}));

// ---------- Milestone 5: audio rooms, weekly rooms, Thank-You calls ----------
Object.assign(exports, require('./m5')({
  db, FieldValue, REGION, requireAuth, requireAdmin, isAdmin, isHost, findUserByHandle, memberHandle, isBlocked,
  userRef, notify, strArg, buildAgoraToken, agoraUidFor, endSessionRef, liveMessage, loadSession,
  requireHostOrAdmin, AGORA_APP_CERTIFICATE, hooks,
}));
