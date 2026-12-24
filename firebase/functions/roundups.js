// Milestone 8 - Micro-Savings Round-Up Engine (Plaid). Sandbox only; no real money moves.
// Round-up policy: if a purchase's round-up would push the daily or weekly total
// over a non-zero limit, the WHOLE round-up is skipped (status "skipped_limit");
// partial round-ups are never saved.
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { defineSecret } = require('firebase-functions/params');
const { getFirestore, FieldValue, Timestamp } = require('firebase-admin/firestore');
const { Configuration, PlaidApi, PlaidEnvironments } = require('plaid');

const PLAID_CLIENT_ID = defineSecret('PLAID_CLIENT_ID');
const PLAID_SECRET = defineSecret('PLAID_SECRET');
const REGION = 'us-central1';
const SECRETS = [PLAID_CLIENT_ID, PLAID_SECRET];

const db = () => getFirestore();

function plaidClient() {
  const envName = process.env.PLAID_ENV || 'sandbox';
  const env = PlaidEnvironments[envName];
  if (!env) throw new HttpsError('failed-precondition', 'Plaid environment "' + envName + '" is not valid (use sandbox or production).');
  return new PlaidApi(new Configuration({
    basePath: env,
    baseOptions: { headers: {
      'PLAID-CLIENT-ID': PLAID_CLIENT_ID.value(),
      'PLAID-SECRET': PLAID_SECRET.value(),
    } },
  }));
}

function requireAuth(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError('unauthenticated', 'Please sign in first.');
  }
  return request.auth.uid;
}

// Log/throw only the Plaid error code, never request/response bodies (may hold tokens).
function plaidErr(e, what) {
  const code = e && e.response && e.response.data && e.response.data.error_code;
  console.error(`${what} failed`, code || (e && e.message ? String(e.message).slice(0, 120) : 'unknown'));
  return new HttpsError('internal', `${what} failed${code ? ' (' + code + ')' : ''}.`);
}

// ISO week key "YYYY-Www" from a "YYYY-MM-DD" date string.
function weekKey(dateStr) {
  const [y, m, d] = dateStr.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  const day = dt.getUTCDay() || 7;
  dt.setUTCDate(dt.getUTCDate() + 4 - day);
  const yearStart = Date.UTC(dt.getUTCFullYear(), 0, 1);
  const week = Math.ceil(((dt - yearStart) / 86400000 + 1) / 7);
  return `${dt.getUTCFullYear()}-W${String(week).padStart(2, '0')}`;
}

function todayNY() {
  return new Date().toLocaleDateString('en-CA', { timeZone: 'America/New_York' });
}

// Pure helper (also used by the self-test logic): round-up in cents for a dollar amount.
function roundupCents(amount) {
  const cents = Math.round(amount * 100);
  return { amountCents: cents, roundup: (100 - (cents % 100)) % 100 };
}

async function syncItem(plaid, accessToken, startCursor) {
  // Pull every page; on a mutation-during-pagination error restart from the first cursor.
  for (let attempt = 0; attempt < 3; attempt++) {
    let cursor = startCursor || '';
    const added = [];
    try {
      let hasMore = true;
      while (hasMore) {
        const r = (await plaid.transactionsSync({ access_token: accessToken, cursor, count: 500 })).data;
        added.push(...r.added);
        hasMore = r.has_more;
        cursor = r.next_cursor;
      }
      return { added, cursor };
    } catch (e) {
      const code = e && e.response && e.response.data && e.response.data.error_code;
      if (code === 'TRANSACTIONS_SYNC_MUTATION_DURING_PAGINATION' && attempt < 2) continue;
      throw e;
    }
  }
}

async function runEngine(uid, plaid) {
  const firestore = db();
  const result = { newTransactions: 0, savedCents: 0, skipped: 0 };
  const privRef = firestore.collection('plaidPrivate').doc(uid);
  const privSnap = await privRef.get();
  const items = (privSnap.exists && privSnap.data().items) || {};
  const itemIds = Object.keys(items);
  const userRef = firestore.collection('users').doc(uid);
  const user = (await userRef.get()).data() || {};
  const paused = user.roundup_enabled === false || user.roundup_paused === true;
  const dailyLimit = Number(user.roundup_daily_limit_cents) || 0;
  const weeklyLimit = Number(user.roundup_weekly_limit_cents) || 0;

  const savedByWeek = new Map(); // weekKey -> { week: cents, days: Map(date -> cents) }
  async function totalsFor(wk) {
    if (!savedByWeek.has(wk)) {
      const q = await firestore.collection('roundUps')
        .where('owner_uid', '==', uid).where('status', '==', 'saved').where('week_key', '==', wk).get();
      const t = { week: 0, days: new Map() };
      q.forEach((doc) => {
        const d = doc.data();
        t.week += d.roundup_cents || 0;
        t.days.set(d.transaction_date, (t.days.get(d.transaction_date) || 0) + (d.roundup_cents || 0));
      });
      savedByWeek.set(wk, t);
    }
    return savedByWeek.get(wk);
  }

  for (const itemId of itemIds) {
    const item = items[itemId];
    let sync;
    try {
      sync = await syncItem(plaid, item.access_token, item.cursor);
    } catch (e) {
      console.error('sync item failed', (e && e.response && e.response.data && e.response.data.error_code) || 'unknown');
      continue;
    }
    const accSnap = await firestore.collection('linkedAccounts')
      .where('owner_uid', '==', uid).where('item_id', '==', itemId).where('status', '==', 'active').get();
    const activeAccounts = new Set(accSnap.docs.map((d) => d.data().account_id));

    const candidates = sync.added
      .filter((t) => t.amount > 0 && t.pending === false && activeAccounts.has(t.account_id))
      .sort((a, b) => (a.date < b.date ? -1 : a.date > b.date ? 1 : 0));

    // Idempotency: skip transactions already recorded.
    const refs = candidates.map((t) => firestore.collection('roundUps').doc(`${uid}_${t.transaction_id}`));
    const existing = refs.length ? await firestore.getAll(...refs) : [];
    const fresh = candidates.filter((_, i) => !existing[i].exists);

    const docs = [];
    for (const t of fresh) {
      const { amountCents, roundup } = roundupCents(t.amount);
      const wk = weekKey(t.date);
      let status = 'saved';
      if (roundup === 0) status = 'skipped_zero';
      else if (paused) status = 'skipped_paused';
      else {
        const tot = await totalsFor(wk);
        const day = tot.days.get(t.date) || 0;
        if ((dailyLimit > 0 && day + roundup > dailyLimit) || (weeklyLimit > 0 && tot.week + roundup > weeklyLimit)) {
          status = 'skipped_limit';
        } else {
          tot.week += roundup;
          tot.days.set(t.date, day + roundup);
        }
      }
      docs.push({
        ref: firestore.collection('roundUps').doc(`${uid}_${t.transaction_id}`),
        data: {
          owner_uid: uid, transaction_id: t.transaction_id, account_id: t.account_id,
          merchant_name: t.merchant_name || t.name || '', amount_cents: amountCents,
          roundup_cents: roundup, status, week_key: wk, transaction_date: t.date,
          created_at: FieldValue.serverTimestamp(),
        },
      });
    }

    // Commit in chunks; each chunk carries its own deposit + increments so a retry never double-counts.
    for (let i = 0; i < docs.length; i += 400) {
      const chunk = docs.slice(i, i + 400);
      const batch = firestore.batch();
      let saved = 0; let count = 0;
      for (const d of chunk) {
        batch.set(d.ref, d.data);
        if (d.data.status === 'saved') { saved += d.data.roundup_cents; count++; } else result.skipped++;
      }
      if (saved > 0) {
        const amount = saved / 100;
        batch.set(firestore.collection('savingsDeposits').doc(), {
          owner_uid: uid, amount, note: `Round-ups (${count} purchases)`,
          source: 'roundup', created_at: FieldValue.serverTimestamp(),
        });
        batch.set(userRef, {
          savings_total: FieldValue.increment(amount),
          roundup_total_cents: FieldValue.increment(saved),
        }, { merge: true });
      }
      await batch.commit();
      result.savedCents += saved;
    }
    result.newTransactions += docs.length;

    // Persist cursor only after all writes succeeded (and never an empty one).
    if (sync.cursor) {
      await privRef.set({ items: { [itemId]: { cursor: sync.cursor } } }, { merge: true });
    }
  }

  // Recompute this week's saved total and stamp last sync.
  const wkNow = weekKey(todayNY());
  const weekSnap = await firestore.collection('roundUps')
    .where('owner_uid', '==', uid).where('status', '==', 'saved').where('week_key', '==', wkNow).get();
  let weekCents = 0;
  weekSnap.forEach((d) => { weekCents += d.data().roundup_cents || 0; });
  await userRef.set({ roundup_week_cents: weekCents, roundup_last_sync: Timestamp.now() }, { merge: true });
  return result;
}

exports.createPlaidLinkToken = onCall({ region: REGION, secrets: SECRETS }, async (request) => {
  const uid = requireAuth(request);
  try {
    const r = await plaidClient().linkTokenCreate({
      user: { client_user_id: uid }, client_name: 'PDFAM',
      products: ['transactions'], country_codes: ['US'], language: 'en',
    });
    return { linkToken: r.data.link_token };
  } catch (e) { throw plaidErr(e, 'Link token creation'); }
});

exports.exchangePlaidPublicToken = onCall({ region: REGION, secrets: SECRETS }, async (request) => {
  const uid = requireAuth(request);
  const publicToken = request.data && request.data.publicToken;
  if (typeof publicToken !== 'string' || !publicToken) throw new HttpsError('invalid-argument', 'publicToken is required.');
  const institutionName = String((request.data && request.data.institutionName) || 'Bank').slice(0, 100);
  const plaid = plaidClient();
  let accessToken; let itemId; let accounts;
  try {
    const ex = (await plaid.itemPublicTokenExchange({ public_token: publicToken })).data;
    accessToken = ex.access_token; itemId = ex.item_id;
    accounts = (await plaid.accountsGet({ access_token: accessToken })).data.accounts;
  } catch (e) { throw plaidErr(e, 'Bank link'); }

  const firestore = db();
  await firestore.collection('plaidPrivate').doc(uid).set({
    items: { [itemId]: { access_token: accessToken, item_id: itemId, institution_name: institutionName, cursor: '' } },
  }, { merge: true });

  const keep = accounts.filter((a) => a.type === 'depository' || a.type === 'credit');
  const batch = firestore.batch();
  for (const a of keep) {
    batch.set(firestore.collection('linkedAccounts').doc(`${uid}_${a.account_id}`), {
      owner_uid: uid, item_id: itemId, account_id: a.account_id, institution_name: institutionName,
      account_name: a.name || a.official_name || '', mask: a.mask || '',
      account_type: a.subtype || a.type, status: 'active', linked_at: FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();

  const userRef = firestore.collection('users').doc(uid);
  const u = (await userRef.get()).data() || {};
  const defaults = {};
  if (u.roundup_enabled === undefined || u.roundup_enabled === null) defaults.roundup_enabled = true;
  if (u.roundup_paused === undefined || u.roundup_paused === null) defaults.roundup_paused = false;
  if (u.roundup_daily_limit_cents === undefined || u.roundup_daily_limit_cents === null) defaults.roundup_daily_limit_cents = 0;
  if (u.roundup_weekly_limit_cents === undefined || u.roundup_weekly_limit_cents === null) defaults.roundup_weekly_limit_cents = 0;
  if (Object.keys(defaults).length) await userRef.set(defaults, { merge: true });

  try { await runEngine(uid, plaid); } catch (e) { console.error('initial sync failed', e && e.message ? String(e.message).slice(0, 120) : 'unknown'); }
  return { accounts: keep.length };
});

exports.syncRoundUps = onCall({ region: REGION, secrets: SECRETS, timeoutSeconds: 300 }, async (request) => {
  const uid = requireAuth(request);
  try { return await runEngine(uid, plaidClient()); } catch (e) { throw plaidErr(e, 'Round-up sync'); }
});

exports.unlinkBank = onCall({ region: REGION, secrets: SECRETS }, async (request) => {
  const uid = requireAuth(request);
  const itemId = request.data && request.data.itemId;
  if (typeof itemId !== 'string' || !itemId) throw new HttpsError('invalid-argument', 'itemId is required.');
  const firestore = db();
  const privRef = firestore.collection('plaidPrivate').doc(uid);
  const item = ((await privRef.get()).data() || {}).items;
  if (!item || !item[itemId]) throw new HttpsError('not-found', 'Linked bank not found.');
  try {
    await plaidClient().itemRemove({ access_token: item[itemId].access_token });
  } catch (e) {
    const code = e && e.response && e.response.data && e.response.data.error_code;
    if (code !== 'ITEM_NOT_FOUND') throw plaidErr(e, 'Bank unlink');
  }
  await privRef.update({ [`items.${itemId}`]: FieldValue.delete() });
  const accs = await firestore.collection('linkedAccounts').where('owner_uid', '==', uid).where('item_id', '==', itemId).get();
  const batch = firestore.batch();
  accs.forEach((d) => batch.update(d.ref, { status: 'removed' }));
  await batch.commit();
  return { ok: true };
});

exports.dailyRoundUps = onSchedule(
  { schedule: 'every day 23:30', timeZone: 'America/New_York', region: REGION, secrets: SECRETS, timeoutSeconds: 540 },
  async () => {
    const plaid = plaidClient();
    const snap = await db().collection('plaidPrivate').get();
    let users = 0; let saved = 0; let failed = 0;
    for (const doc of snap.docs) {
      try {
        const r = await runEngine(doc.id, plaid);
        users++; saved += r.savedCents;
      } catch (e) { failed++; }
    }
    console.log(`dailyRoundUps users=${users} failed=${failed} savedCents=${saved}`);
  });

// ---------- deleteMyAccount ----------
// Permanently deletes the caller's personal data. loveTokens / Stripe records are kept
// (legal), with the caller's display name/handle replaced by "Deleted member". Logs counts only.
const { getAuth } = require('firebase-admin/auth');
const { getStorage } = require('firebase-admin/storage');

async function deleteStorageFiles(prefix) {
  const names = [];
  const project = process.env.GCLOUD_PROJECT || 'pdfam-e9erit';
  try {
    const cfg = JSON.parse(process.env.FIREBASE_CONFIG || '{}');
    if (cfg.storageBucket) names.push(cfg.storageBucket);
  } catch (_) { /* ignore */ }
  names.push(`${project}.firebasestorage.app`, `${project}.appspot.com`);
  for (const name of [...new Set(names)]) {
    try {
      const bucket = getStorage().bucket(name);
      const [files] = await bucket.getFiles({ prefix });
      await Promise.all(files.map((f) => f.delete({ ignoreNotFound: true })));
      return files.length;
    } catch (_) { /* try next bucket */ }
  }
  return 0;
}

exports.deleteMyAccount = onCall({ region: REGION, secrets: SECRETS, timeoutSeconds: 300 }, async (request) => {
  const uid = requireAuth(request);
  const firestore = db();
  const counts = { plaidItems: 0, subcollections: 0, owned: 0, tokensAnonymized: 0, files: 0 };

  // (a) Plaid items
  try {
    const privRef = firestore.collection('plaidPrivate').doc(uid);
    const items = ((await privRef.get()).data() || {}).items || {};
    const plaid = plaidClient();
    for (const id of Object.keys(items)) {
      try { await plaid.itemRemove({ access_token: items[id].access_token }); counts.plaidItems++; } catch (_) { /* ignore */ }
    }
    await privRef.delete();
  } catch (e) { console.error('deleteMyAccount plaid step failed'); }

  const userRef = firestore.collection('users').doc(uid);

  // (b) every subcollection under users/{uid}
  try {
    const subs = await userRef.listCollections();
    for (const c of subs) { await firestore.recursiveDelete(c); counts.subcollections++; }
  } catch (e) { console.error('deleteMyAccount subcollection step failed'); }

  // (c) linkedAccounts, roundUps, savingsDeposits belonging to the uid
  for (const col of ['linkedAccounts', 'roundUps', 'savingsDeposits']) {
    try {
      const snap = await firestore.collection(col).where('owner_uid', '==', uid).get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = firestore.batch();
        snap.docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref));
        await batch.commit();
      }
      counts.owned += snap.size;
    } catch (e) { console.error('deleteMyAccount owned-docs step failed', col); }
  }

  // (d) publicProfiles/{uid}
  try { await firestore.collection('publicProfiles').doc(uid).delete(); } catch (e) { console.error('publicProfiles delete failed'); }

  // (e) Storage files users/{uid}/
  try { counts.files = await deleteStorageFiles(`users/${uid}/`); } catch (e) { console.error('storage delete failed'); }

  // (f) keep loveTokens, anonymize this member's name/handle
  try {
    for (const [field, handleField] of [['sender_uid', 'sender_handle'], ['recipient_uid', 'recipient_handle']]) {
      const snap = await firestore.collection('loveTokens').where(field, '==', uid).get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = firestore.batch();
        snap.docs.slice(i, i + 400).forEach((d) => batch.update(d.ref, { [handleField]: 'Deleted member' }));
        await batch.commit();
      }
      counts.tokensAnonymized += snap.size;
    }
  } catch (e) { console.error('loveTokens anonymize failed'); }

  // (g) stripePrivate/{uid}
  try { await firestore.collection('stripePrivate').doc(uid).delete(); } catch (e) { console.error('stripePrivate delete failed'); }

  // (h) users/{uid}
  try { await userRef.delete(); } catch (e) { console.error('users delete failed'); }

  // (i) auth account
  try { await getAuth().deleteUser(uid); } catch (e) {
    if (!(e && e.code === 'auth/user-not-found')) throw new HttpsError('internal', 'Could not finish deleting your account. Please contact support.');
  }
  console.log('deleteMyAccount done', JSON.stringify(counts));
  return { ok: true };
});
