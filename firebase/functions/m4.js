// Milestone 4: Stream chat + Care Pools, post-need Memorial Pages.
// All new Firestore collections (carePools, memorialPages, verificationRequests, pendingTributes)
// are read and written only here (Admin SDK).
const { onCall, onRequest, HttpsError } = require('firebase-functions/v2/https');
const { getStorage } = require('firebase-admin/storage');
const crypto = require('crypto');
const { StreamChat } = require('stream-chat');

module.exports = (d) => {
  const {
    db, FieldValue, REGION, requireAuth, requireAdmin, normalizeHandle, findUserByHandle,
    memberHandle, isBlocked, userRef, notify, strArg, stripeClient, v2Verified, V2_INCLUDE,
  } = d;
  const out = {};
  const BUCKET = 'pdfam-e9erit.firebasestorage.app';
  const bucket = () => getStorage().bucket(BUCKET);
  const bad = (m) => { throw new HttpsError('invalid-argument', m); };
  const call = (fn) => onCall({ region: REGION }, async (request) => fn(requireAuth(request), request.data || {}, request));
  const text = (v, max, name, optional = false) => {
    const s = v == null ? '' : String(v).trim();
    if ((!optional && !s) || s.length > max) bad('Please check the ' + name + '.');
    return s;
  };
  const ms = (t) => (t && t.toMillis ? t.toMillis() : 0);

  // ---------- Stream ----------
  let _stream;
  const stream = () => {
    const key = process.env.STREAM_API_KEY, secret = process.env.STREAM_API_SECRET;
    if (!key || !secret) throw new HttpsError('unavailable', 'Messages are not available right now.');
    return (_stream = _stream || new StreamChat(key, secret, { timeout: 15000 }));
  };
  async function profileOf(uid) {
    const [handle, p] = await Promise.all([memberHandle(uid), db.collection('publicProfiles').doc(uid).get()]);
    return { id: uid, name: handle, image: (p.exists && p.get('photo_url')) || '' };
  }
  async function upsert(uids) {
    const users = await Promise.all(uids.map(profileOf));
    await stream().upsertUsers(users);
    return users;
  }
  const dmId = (a, b) => 'dm_' + crypto.createHash('sha256').update([a, b].sort().join('|')).digest('hex').slice(0, 40);

  async function targetByHandle(h) {
    const u = await findUserByHandle(h);
    if (!u) throw new HttpsError('not-found', 'No member found with that handle.');
    return u.uid;
  }
  // May `me` start a conversation with `other`?
  async function canReach(me, other) {
    if (me === other) bad('Choose someone other than yourself.');
    if ((await isBlocked(me, other)) || (await isBlocked(other, me))) {
      throw new HttpsError('permission-denied', "You can't message this member.");
    }
    const ps = await db.collection('profileSettings').doc(other).get();
    if (!ps.exists || ps.get('is_private') !== true) return;
    const [f, c] = await Promise.all([
      userRef(other).collection('followers').doc(me).get(),
      userRef(other).collection('legacyCircle').doc(me).get(),
    ]);
    if ((f.exists && f.get('status') === 'approved') || c.exists) return;
    throw new HttpsError('permission-denied', 'This page is private. Follow them first to send a message.');
  }

  out.getStreamToken = call(async (uid) => {
    const [me] = await upsert([uid]);
    const exp = Math.floor(Date.now() / 1000) + 24 * 60 * 60;
    return { token: stream().createToken(uid, exp), apiKey: process.env.STREAM_API_KEY, uid, name: me.name, image: me.image };
  });

  out.createDmChannel = call(async (uid, data) => {
    const other = await targetByHandle(strArg(data.otherHandle, 'handle'));
    await canReach(uid, other);
    await upsert([uid, other]);
    const id = dmId(uid, other);
    const ch = stream().channel('messaging', id, { members: [uid, other], created_by_id: uid });
    await ch.create();
    await ch.addMembers([uid, other]);
    return { channelId: id };
  });

  out.createGroupChannel = call(async (uid, data) => {
    const name = text(data.name, 60, 'group name');
    const handles = Array.isArray(data.handles) ? data.handles.slice(0, 60) : [];
    const uids = [...new Set(await Promise.all(handles.map((h) => targetByHandle(String(h)))))].filter((u) => u !== uid);
    if (!uids.length) bad('Choose at least one person.');
    if (uids.length > 49) bad('A group can have up to 50 people.');
    for (const o of uids) await canReach(uid, o);
    await upsert([uid, ...uids]);
    const id = 'grp_' + crypto.randomBytes(12).toString('hex');
    await stream().channel('messaging', id, { name, members: [uid, ...uids], created_by_id: uid }).create();
    return { channelId: id };
  });

  async function setDmFrozen(a, b, frozen) {
    try {
      await stream().channel('messaging', dmId(a, b)).updatePartial({ set: { frozen } });
    } catch (e) { if (e.code !== 16) console.warn('dm freeze failed', e.code || ''); }
  }

  out.blockUserChat = call(async (uid, data) => {
    const other = data.otherUid ? strArg(data.otherUid, 'member') : await targetByHandle(strArg(data.otherHandle, 'handle'));
    if (other === uid) bad('Choose someone other than yourself.');
    await userRef(uid).collection('blocked').doc(other).set({ created_at: FieldValue.serverTimestamp() });
    // Same clean-up the profile Block button does.
    await Promise.all([
      userRef(uid).collection('followers').doc(other).delete(), userRef(other).collection('following').doc(uid).delete(),
      userRef(uid).collection('following').doc(other).delete(), userRef(other).collection('followers').doc(uid).delete(),
      userRef(uid).collection('legacyCircle').doc(other).delete(),
    ]);
    await setDmFrozen(uid, other, true);
    return { ok: true };
  });

  out.unblockUserChat = call(async (uid, data) => {
    const other = data.otherUid ? strArg(data.otherUid, 'member') : await targetByHandle(strArg(data.otherHandle, 'handle'));
    await userRef(uid).collection('blocked').doc(other).delete();
    if (!(await isBlocked(other, uid))) await setDmFrozen(uid, other, false);
    return { ok: true };
  });

  async function channelFor(channelId, uid) {
    const found = await stream().queryChannels({ type: 'messaging', id: { $eq: channelId }, members: { $in: [uid] } }, {}, { limit: 1, state: true });
    if (!found.length) throw new HttpsError('permission-denied', 'You are not in this conversation.');
    return found[0];
  }
  const memberIds = (ch) => Object.keys(ch.state.members);

  out.leaveGroupChannel = call(async (uid, data) => {
    const id = strArg(data.channelId, 'conversation');
    if (!id.startsWith('grp_')) bad('Only group chats can be left.');
    await (await channelFor(id, uid)).removeMembers([uid]);
    return { ok: true };
  });

  // ---------- Reports (chat messages and tributes) ----------
  out.reportContent = call(async (uid, data) => {
    const id = strArg(data.id, 'item');
    const reason = text(data.reason, 200, 'reason', true) || 'Inappropriate';
    let owner, path, preview;
    if (data.kind === 'chat') {
      let msg;
      try { msg = (await stream().getMessage(id)).message; } catch (_) { throw new HttpsError('not-found', 'Message not found.'); }
      const cid = String(msg.cid || '').split(':')[1];
      await channelFor(cid, uid);
      owner = msg.user && msg.user.id;
      path = 'chatMessages/' + id;
      preview = String(msg.text || '(photo)').slice(0, 120);
      try { await stream().flagMessage(id, { user_id: uid }); } catch (e) { console.warn('flag failed', e.code || ''); }
    } else if (data.kind === 'tribute') {
      const t = await db.collection('pendingTributes').doc(id).get();
      if (!t.exists) throw new HttpsError('not-found', 'Tribute not found.');
      owner = t.get('author_uid');
      path = 'pendingTributes/' + id;
      preview = String(t.get('message') || '').slice(0, 120);
    } else bad('Unknown report.');
    await db.collection('contentReports').doc(uid + '_' + path.replace(/\//g, '_')).set({
      reporter_uid: uid, owner_uid: owner || '', item_path: path, reason, preview, created_at: FieldValue.serverTimestamp(),
    });
    return { ok: true };
  });

  // ---------- Care Pools ----------
  const pools = () => db.collection('carePools');
  async function payoutsReady(uid) {
    const p = await db.collection('stripePrivate').doc(uid).get();
    const acct = p.exists ? p.get('stripe_account_id') : null;
    if (!acct) return false;
    try {
      return v2Verified(await stripeClient().v2.core.accounts.retrieve(acct, { include: V2_INCLUDE })).verified;
    } catch (e) { console.warn('payout check failed', e.code || ''); return false; }
  }
  const poolOpen = (p) => p.status === 'open' && (!p.end_date || p.end_date >= new Date(Date.now() - 12 * 3600e3).toISOString().slice(0, 10));

  out.getThreadMembers = call(async (uid, data) => {
    const ch = await channelFor(strArg(data.channelId, 'conversation'), uid);
    const members = await Promise.all(memberIds(ch).map(async (m) => ({
      uid: m, handle: await memberHandle(m), payoutsReady: await payoutsReady(m),
    })));
    return { members };
  });

  out.createCarePool = call(async (uid, data) => {
    const channelId = strArg(data.channelId, 'conversation');
    const ch = await channelFor(channelId, uid);
    const recipient = strArg(data.recipientUid, 'recipient');
    if (!memberIds(ch).includes(recipient)) bad('The recipient must be in this conversation.');
    const purpose = text(data.purpose, 140, 'purpose');
    const end = text(data.endDate, 10, 'end date', true);
    if (end && !/^\d{4}-\d{2}-\d{2}$/.test(end)) bad('Please check the end date.');
    if (!(await payoutsReady(recipient))) {
      throw new HttpsError('failed-precondition', "This member hasn't finished setting up payouts yet.");
    }
    const ref = pools().doc();
    const handle = await memberHandle(recipient);
    await ref.set({
      channel_id: channelId, organizer_uid: uid, recipient_uid: recipient, recipient_handle: handle,
      purpose, end_date: end, status: 'open', created_at: FieldValue.serverTimestamp(),
    });
    await ch.sendMessage({ id: 'pool_' + ref.id, text: `Care Pool for ${handle}: ${purpose}`, user_id: uid, care_pool_id: ref.id });
    return { poolId: ref.id };
  });

  // Card details for any thread member; the running total only for the organizer and recipient.
  out.getCarePoolSummary = call(async (uid, data) => {
    const snap = await pools().doc(strArg(data.poolId, 'pool')).get();
    if (!snap.exists) throw new HttpsError('not-found', 'Care Pool not found.');
    const p = snap.data();
    await channelFor(p.channel_id, uid);
    const res = {
      poolId: snap.id, channelId: p.channel_id, purpose: p.purpose, endDate: p.end_date || '',
      recipientHandle: p.recipient_handle, recipientUid: p.recipient_uid,
      open: poolOpen(p), isOrganizer: p.organizer_uid === uid, isRecipient: p.recipient_uid === uid,
    };
    if (res.isOrganizer || res.isRecipient) {
      const q = await db.collection('loveTokens').where('pool_id', '==', snap.id).get();
      res.totalCents = q.docs.filter((t) => t.get('status') === 'completed').reduce((s, t) => s + (t.get('gift_cents') || 0), 0);
    }
    return res;
  });

  out.closeCarePool = call(async (uid, data) => {
    const ref = pools().doc(strArg(data.poolId, 'pool'));
    const snap = await ref.get();
    if (!snap.exists || snap.get('organizer_uid') !== uid) throw new HttpsError('permission-denied', 'Only the organizer can close this pool.');
    await ref.update({ status: 'closed', closed_at: FieldValue.serverTimestamp() });
    try { await stream().partialUpdateMessage('pool_' + ref.id, { set: { care_pool_closed: true } }, uid); } catch (e) { console.warn('pool card update failed', e.code || ''); }
    return { ok: true };
  });

  // ---------- Care Pool task checklist (server-only subcollection) ----------
  async function poolAccess(uid, poolId) {
    const ref = pools().doc(strArg(poolId, 'pool'));
    const snap = await ref.get();
    if (!snap.exists) throw new HttpsError('not-found', 'Care Pool not found.');
    await channelFor(snap.get('channel_id'), uid); // throws unless a member of the conversation
    const owner = snap.get('organizer_uid') === uid;
    let admin = false;
    if (!owner) {
      const u = await userRef(uid).get();
      admin = u.exists && u.get('is_admin') === true;
    }
    return { ref, snap, owner, admin };
  }
  const taskRef = (a, data) => a.ref.collection('tasks').doc(strArg(data.taskId, 'task'));

  out.listPoolTasks = call(async (uid, data) => {
    const a = await poolAccess(uid, data.poolId);
    const q = await a.ref.collection('tasks').orderBy('created_at').limit(50).get();
    return {
      canManage: a.owner || a.admin,
      tasks: q.docs.map((t) => {
        const v = t.data();
        return {
          id: t.id, title: v.title, status: v.status, assigneeHandle: v.assignee_handle || '',
          canComplete: v.status !== 'done' && (v.assignee_uid === uid || a.owner),
        };
      }),
    };
  });

  out.addPoolTask = call(async (uid, data) => {
    const a = await poolAccess(uid, data.poolId);
    if (!a.owner && !a.admin) throw new HttpsError('permission-denied', 'Only the organizer can add tasks.');
    const title = text(data.title, 100, 'task');
    if ((await a.ref.collection('tasks').limit(50).get()).size >= 50) bad('This pool already has 50 tasks.');
    const ref = a.ref.collection('tasks').doc();
    await ref.set({ title, status: 'open', assignee_uid: '', assignee_handle: '', created_by: uid, created_at: FieldValue.serverTimestamp() });
    return { taskId: ref.id };
  });

  out.claimPoolTask = call(async (uid, data) => {
    const a = await poolAccess(uid, data.poolId);
    const ref = taskRef(a, data);
    const handle = await memberHandle(uid);
    await db.runTransaction(async (tx) => {
      const t = await tx.get(ref);
      if (!t.exists) throw new HttpsError('not-found', 'That task no longer exists.');
      if (t.get('status') !== 'open') throw new HttpsError('failed-precondition', 'Someone already took this task.');
      tx.update(ref, { status: 'assigned', assignee_uid: uid, assignee_handle: handle });
    });
    return { ok: true };
  });

  out.completePoolTask = call(async (uid, data) => {
    const a = await poolAccess(uid, data.poolId);
    const ref = taskRef(a, data);
    const t = await ref.get();
    if (!t.exists) throw new HttpsError('not-found', 'That task no longer exists.');
    if (t.get('assignee_uid') !== uid && !a.owner) throw new HttpsError('permission-denied', 'Only the volunteer or the organizer can finish this task.');
    await ref.update({ status: 'done' });
    return { ok: true };
  });

  out.deletePoolTask = call(async (uid, data) => {
    const a = await poolAccess(uid, data.poolId);
    if (!a.owner && !a.admin) throw new HttpsError('permission-denied', 'Only the organizer can delete tasks.');
    await taskRef(a, data).delete();
    return { ok: true };
  });

  // ---------- Memorial pages ----------
  const memorials = () => db.collection('memorialPages');
  const tributes = () => db.collection('pendingTributes');
  const requests = () => db.collection('verificationRequests');

  function ownPath(uid, path, folder) {
    const base = `users/${uid}/${folder}/`;
    const s = String(path || '');
    if (!s.startsWith(base) || !/^[A-Za-z0-9_.-]+$/.test(s.slice(base.length))) bad('Please upload the file again.');
    return s;
  }
  function ownUrl(uid, raw, folder, optional = false) {
    if (!raw && optional) return '';
    let u;
    try { u = new URL(String(raw)); } catch (_) { bad('Please upload the photo again.'); }
    const prefix = `/v0/b/${BUCKET}/o/`;
    if (u.protocol !== 'https:' || u.hostname !== 'firebasestorage.googleapis.com' || !u.pathname.startsWith(prefix)) bad('Please upload the photo again.');
    ownPath(uid, decodeURIComponent(u.pathname.slice(prefix.length)), folder);
    return u.href;
  }
  const date = (v, name) => {
    const s = String(v || '');
    if (!/^\d{4}-\d{2}-\d{2}$/.test(s) || Number.isNaN(Date.parse(s)) || Date.parse(s) > Date.now() + 86400e3) bad('Please check the ' + name + '.');
    return s;
  };
  function memorialFields(uid, p) {
    const birth = date(p.birthDate, 'birth date'), passed = date(p.passDate, 'passing date');
    if (birth > passed) bad('The passing date must be after the birth date.');
    return {
      name: text(p.name, 80, 'name'),
      photo_url: ownUrl(uid, p.photoUrl, 'memorial', true),
      birth_date: birth, pass_date: passed,
      story: text(p.story, 2000, 'life story', true),
      relationship: text(p.relationship, 60, 'relationship'),
    };
  }
  async function stewardPage(uid, memorialId) {
    const snap = await memorials().doc(strArg(memorialId, 'memorial')).get();
    if (!snap.exists || snap.get('steward_uid') !== uid) throw new HttpsError('permission-denied', 'Only the family steward can change this page.');
    return snap;
  }

  // Manual bank payouts while the steward has any unverified memorial; daily otherwise.
  async function applyPayoutHold(uid) {
    const p = await db.collection('stripePrivate').doc(uid).get();
    const acct = p.exists ? p.get('stripe_account_id') : null;
    const q = await memorials().where('steward_uid', '==', uid).get();
    const hold = q.docs.some((m) => m.get('verified') !== true);
    if (acct) {
      try {
        await stripeClient().balanceSettings.update(
          { payments: { payouts: { schedule: { interval: hold ? 'manual' : 'daily' } } } }, { stripeAccount: acct });
      } catch (e) { console.warn('payout schedule not set', e.code || ''); }
    }
    return { hold, anyVerified: q.docs.some((m) => m.get('verified') === true) };
  }
  d.hooks.payoutHold = applyPayoutHold;

  out.createMemorialPage = call(async (uid, data) => {
    const fields = memorialFields(uid, data);
    const handle = normalizeHandle(data.handle);
    if (!/^[a-z0-9_.]{3,20}$/.test(handle)) bad('Handles are 3 to 20 letters, numbers, dots or underscores.');
    const mine = await memorials().where('steward_uid', '==', uid).get();
    if (mine.size >= 5) throw new HttpsError('resource-exhausted', 'You can look after up to 5 memorial pages.');
    const taken = () => { throw new HttpsError('already-exists', 'That handle is taken. Please choose another.'); };
    if (await findUserByHandle(handle)) taken();
    const ref = memorials().doc();
    const nameRef = db.collection('usernames').doc(handle);
    await db.runTransaction(async (tx) => {
      if ((await tx.get(nameRef)).exists) taken();
      // No uid field on purpose: this handle never resolves to a member account.
      tx.create(nameRef, { type: 'memorial', memorial_id: ref.id, handle, created_at: FieldValue.serverTimestamp() });
      tx.create(ref, {
        ...fields, handle, steward_uid: uid, verified: false, verification_status: 'none', review_note: '',
        created_at: FieldValue.serverTimestamp(),
      });
    });
    await applyPayoutHold(uid);
    return { memorialId: ref.id, handle };
  });

  out.updateMemorialPage = call(async (uid, data) => {
    await stewardPage(uid, data.memorialId);
    await memorials().doc(data.memorialId).update(memorialFields(uid, data));
    return { ok: true };
  });

  out.listMyMemorials = call(async (uid) => {
    const q = await memorials().where('steward_uid', '==', uid).get();
    return { memorials: q.docs.map((m) => ({ memorialId: m.id, name: m.get('name'), handle: m.get('handle'), photoUrl: m.get('photo_url') || '', verified: m.get('verified') === true })) };
  });

  out.getMemorialPage = call(async (uid, data) => {
    let id = data.memorialId ? String(data.memorialId) : '';
    if (!id) {
      const h = normalizeHandle(data.handle);
      if (!/^[a-z0-9_.]{3,20}$/.test(h)) return { found: false };
      const n = await db.collection('usernames').doc(h).get();
      id = n.exists && n.get('type') === 'memorial' ? n.get('memorial_id') : '';
    }
    if (!id) return { found: false };
    const snap = await memorials().doc(strArg(id, 'memorial')).get();
    if (!snap.exists) return { found: false };
    const m = snap.data();
    const steward = m.steward_uid;
    const isSteward = steward === uid;
    if (!isSteward && ((await isBlocked(steward, uid)) || (await isBlocked(uid, steward)))) return { found: false };
    const inCircle = isSteward || (await userRef(steward).collection('legacyCircle').doc(uid).get()).exists;
    const items = (await snap.ref.collection('items').get()).docs
      .filter((i) => inCircle || i.get('visibility') === 'public')
      .sort((a, b) => ms(b.get('created_at')) - ms(a.get('created_at')))
      .map((i) => {
        const x = i.data();
        return { id: i.id, type: x.type, title: x.title || '', body: x.body || '', caption: x.caption || '', artist: x.artist || '', url: x.url || '', mediaType: x.media_type || '', mediaUrl: x.media_url || '', imageUrl: x.image_url || '' };
      });
    const t = await tributes().where('memorial_id', '==', id).get();
    const approved = [], pending = [];
    for (const doc of t.docs.sort((a, b) => ms(b.get('created_at')) - ms(a.get('created_at')))) {
      const x = doc.data();
      if (x.status === 'declined') continue;
      if (x.status !== 'approved' && !isSteward) continue;
      if (x.author_uid !== uid && ((await isBlocked(uid, x.author_uid)) || (await isBlocked(steward, x.author_uid)))) continue;
      (x.status === 'approved' ? approved : pending).push({ id: doc.id, message: x.message, photoUrl: x.photo_url || '', handle: x.author_handle, authorUid: x.author_uid });
    }
    const pay = await db.collection('stripePrivate').doc(steward).get();
    // The family care pool linked to this page: an open pool for the steward, only for members of its chat.
    let carePool = null;
    const linked = (await pools().where('recipient_uid', '==', steward).get()).docs
      .filter((x) => poolOpen(x.data()))
      .sort((x, y) => ms(y.get('created_at')) - ms(x.get('created_at')));
    for (const x of linked) {
      try { await channelFor(x.get('channel_id'), uid); } catch (_) { continue; }
      carePool = { poolId: x.id, channelId: x.get('channel_id'), purpose: x.get('purpose') };
      break;
    }
    return {
      found: true, carePool, memorialId: id, name: m.name, handle: m.handle, photoUrl: m.photo_url || '',
      birthDate: m.birth_date, passDate: m.pass_date, story: m.story || '', verified: m.verified === true,
      isSteward, items, tributes: approved, frozen: m.frozen === true,
      payoutsReady: !!(pay.exists && pay.get('stripe_account_id')) && (await payoutsReady(steward)),
      ...(isSteward ? { pendingTributes: pending, relationship: m.relationship || '', verificationStatus: m.verification_status, reviewNote: m.review_note || '' } : {}),
    };
  });

  out.deleteMemorialItem = call(async (uid, data) => {
    const snap = await stewardPage(uid, data.memorialId);
    await snap.ref.collection('items').doc(strArg(data.itemId, 'item')).delete();
    return { ok: true };
  });

  async function removeMemorial(snap) {
    const id = snap.id, steward = snap.get('steward_uid');
    for (const t of (await tributes().where('memorial_id', '==', id).get()).docs) await t.ref.delete();
    for (const r of (await requests().where('memorial_id', '==', id).get()).docs) {
      await dropDocs(r.id);
      await r.ref.delete();
    }
    if (snap.get('handle')) await db.collection('usernames').doc(snap.get('handle')).delete();
    await db.recursiveDelete(snap.ref);
    // A frozen page keeps the steward's payouts held even after it is removed.
    if (snap.get('frozen') === true) return;
    await syncSteward(steward);
  }
  d.hooks.deleteChatMessage = async (id) => {
    try { await stream().deleteMessage(id, true); } catch (e) { if (e.code !== 16) throw e; }
  };
  d.hooks.removeAccountData = async (uid) => {
    for (const m of (await memorials().where('steward_uid', '==', uid).get()).docs) await removeMemorial(m);
    for (const t of (await tributes().where('author_uid', '==', uid).get()).docs) await t.ref.delete();
    if (process.env.STREAM_API_KEY) {
      try { await stream().deleteUser(uid, { hard_delete: false, mark_messages_deleted: true }); } catch (e) { if (e.code !== 16) console.error('stream user delete failed', e.code || ''); }
    }
  };

  out.deleteMemorialPage = call(async (uid, data) => {
    const snap = await memorials().doc(strArg(data.memorialId, 'memorial')).get();
    if (!snap.exists) return { ok: true };
    if (snap.get('steward_uid') !== uid) await requireAdmin({ auth: { uid } });
    else if (snap.get('verified') !== true) {
      const gifts = await db.collection('loveTokens').where('memorial_id', '==', snap.id).get();
      if (snap.get('frozen') === true || gifts.docs.some((g) => g.get('status') === 'completed')) {
        throw new HttpsError('failed-precondition', 'This page needs a review by PDFAM before it can be removed.');
      }
    }
    await removeMemorial(snap);
    return { ok: true };
  });

  // ---------- Verification (documents upload, or funeral home fast-track) ----------
  const partners = () => db.collection('funeralHomePartners');
  const docsPrefix = (id) => `verification/${id}/`;
  const dropDocs = (id) => bucket().deleteFiles({ prefix: docsPrefix(id), force: true }).catch((e) => console.warn('doc delete failed', e.code || ''));
  const sha = (v) => crypto.createHash('sha256').update(v).digest('hex');
  const pinHash = (pin, salt) => crypto.scryptSync(String(pin), salt, 32).toString('hex');
  const TOKEN_DAYS = 14;

  // Payout schedule and the steward's verified flag follow their memorials.
  async function syncSteward(uid) {
    const { anyVerified } = await applyPayoutHold(uid);
    if (anyVerified) await userRef(uid).set({ verified_beneficiary: true }, { merge: true });
    else if ((await userRef(uid).get()).exists) {
      await userRef(uid).set({ verified_beneficiary: await payoutsReady(uid) }, { merge: true });
    }
  }
  async function dailyLimit(uid, name, max, message) {
    const ref = userRef(uid).collection('meta').doc(name);
    const day = new Date().toISOString().slice(0, 10);
    await db.runTransaction(async (tx) => {
      const r = await tx.get(ref);
      const n = r.exists && r.get('day') === day ? Number(r.get('count') || 0) : 0;
      if (n >= max) throw new HttpsError('resource-exhausted', message);
      tx.set(ref, { day, count: n + 1 });
    });
  }
  async function openMemorial(uid, memorialId) {
    const snap = await stewardPage(uid, memorialId);
    if (snap.get('frozen') === true) throw new HttpsError('failed-precondition', 'This page is on hold. Please contact PDFAM support.');
    return snap;
  }

  out.submitMemorialVerification = call(async (uid, data) => {
    const snap = await openMemorial(uid, data.memorialId);
    if (snap.get('verified') === true) return { status: 'approved' };
    const files = [['certificate', ownPath(uid, data.certificatePath, 'verification')], ['photo_id', ownPath(uid, data.idPath, 'verification')]];
    const present = await Promise.all(files.map(async ([, p]) => (await bucket().file(p).exists())[0]));
    if (!present.every(Boolean)) {
      // A repeat submit after a successful one: the files have already been moved.
      const prev = await requests().doc(snap.id).get();
      if (prev.exists && prev.get('path') === 'documents' && prev.get('status') === 'pending' && !present.some(Boolean)) return { status: 'pending' };
      bad('Please upload both documents again.');
    }
    // Move out of the member's folder into a server-only path, and remove the member's copy.
    await dropDocs(snap.id);
    const moved = [];
    for (const [name, p] of files) {
      const ext = (/\.([A-Za-z0-9]{1,5})$/.exec(p) || [])[1] || 'bin';
      const to = `${docsPrefix(snap.id)}${name}.${ext.toLowerCase()}`;
      await bucket().file(p).copy(bucket().file(to));
      // A copy keeps the download token: clear it so the old link scheme cannot reach the file.
      await bucket().file(to).setMetadata({ metadata: { firebaseStorageDownloadTokens: null } });
      moved.push(to);
    }
    await requests().doc(snap.id).set({
      memorial_id: snap.id, steward_uid: uid, path: 'documents', certificate_path: moved[0], id_path: moved[1],
      status: 'pending', note: '', created_at: FieldValue.serverTimestamp(),
    });
    await snap.ref.update({ verification_status: 'pending', review_note: '' });
    // The member's own copies go only after the request is safely recorded.
    for (const [, p] of files) await bucket().file(p).delete({ ignoreNotFound: true });
    return { status: 'pending' };
  });

  out.startFuneralHomeVerification = call(async (uid, data) => {
    const snap = await openMemorial(uid, data.memorialId);
    if (snap.get('verified') === true) return { status: 'approved' };
    await dailyLimit(uid, 'funeralCodeRate', 10, 'Too many tries today. Please try again tomorrow or upload the documents.');
    const code = String(data.code || '').trim().toUpperCase();
    if (!/^[A-Z0-9-]{4,20}$/.test(code)) bad('Please check the partner code.');
    const q = await partners().where('code', '==', code).limit(1).get();
    if (q.empty || q.docs[0].get('active') !== true) throw new HttpsError('not-found', 'We could not find that partner code. Please check it with your funeral home.');
    const token = crypto.randomBytes(32).toString('base64url');
    await dropDocs(snap.id);
    await requests().doc(snap.id).set({
      memorial_id: snap.id, steward_uid: uid, path: 'funeral_home', partner_id: q.docs[0].id, partner_name: q.docs[0].get('name'),
      token_hash: sha(token), token_expires: Date.now() + TOKEN_DAYS * 86400e3, token_used: false, attempts: 0,
      status: 'waiting', note: '', created_at: FieldValue.serverTimestamp(),
    });
    await snap.ref.update({ verification_status: 'waiting_funeral', review_note: '' });
    return { status: 'waiting', link: `https://pdfam-e9erit.web.app/fast-track.html?t=${token}`, partnerName: q.docs[0].get('name') };
  });

  // Public page fast-track.html. The single-use token opens the request; the director's PIN confirms it.
  out.confirmFuneralHome = onRequest({ region: REGION, cors: true, maxInstances: 5 }, async (req, res) => {
    const fail = (code, message) => res.status(code).json({ ok: false, message });
    try {
      if (req.method !== 'POST') return fail(405, 'Method not allowed.');
      const { token, pin, action } = req.body || {};
      const gone = 'This link has expired or was already used. Please ask the family to send a new one.';
      if (typeof token !== 'string' || !/^[A-Za-z0-9_-]{40,60}$/.test(token)) return fail(404, gone);
      const q = await requests().where('token_hash', '==', sha(token)).limit(1).get();
      if (q.empty) return fail(404, gone);
      const ref = q.docs[0].ref, r = q.docs[0].data();
      if (r.token_used || r.status !== 'waiting' || !(r.token_expires > Date.now())) return fail(410, gone);
      const m = await memorials().doc(r.memorial_id).get();
      const p = await partners().doc(r.partner_id).get();
      if (!m.exists || m.get('frozen') === true || !p.exists || p.get('active') !== true) return fail(410, gone);
      if (action === 'view') {
        const u = await userRef(r.steward_uid).get();
        return res.json({
          ok: true, name: m.get('name'), birthDate: m.get('birth_date'), passDate: m.get('pass_date'),
          relationship: m.get('relationship'), steward: String((u.exists && u.get('display_name')) || '') || (await memberHandle(r.steward_uid)),
          funeralHome: p.get('name'),
        });
      }
      if (action !== 'confirm' && action !== 'not_correct') return fail(400, 'Unknown request.');
      if (!/^\d{6}$/.test(String(pin || ''))) return fail(400, 'Please enter the 6-digit PIN.');
      // Rate limit: 5 tries per link and 15 wrong PINs per funeral home per day, counted before checking.
      const day = new Date().toISOString().slice(0, 10);
      const allowed = await db.runTransaction(async (tx) => {
        const [rs, ps] = [await tx.get(ref), await tx.get(p.ref)];
        const wrong = ps.get('fail_day') === day ? Number(ps.get('fail_count') || 0) : 0;
        if (Number(rs.get('attempts') || 0) >= 5 || wrong >= 15) return false;
        tx.update(ref, { attempts: Number(rs.get('attempts') || 0) + 1 });
        tx.update(p.ref, { fail_day: day, fail_count: wrong + 1 });
        return true;
      });
      if (!allowed) return fail(429, 'Too many tries. Please contact PDFAM.');
      const good = crypto.timingSafeEqual(Buffer.from(pinHash(pin, p.get('pin_salt'))), Buffer.from(String(p.get('pin_hash'))));
      if (!good) return fail(403, 'That PIN is not correct.');
      await p.ref.update({ fail_count: FieldValue.increment(-1) });
      const confirm = action === 'confirm';
      const claimed = await db.runTransaction(async (tx) => {
        const rs = await tx.get(ref);
        if (rs.get('token_used') || rs.get('status') !== 'waiting' || rs.get('token_hash') !== sha(token)) return false;
        tx.update(ref, {
          token_used: true, status: confirm ? 'confirmed' : 'flagged', director_name: p.get('director_name'),
          responded_at: FieldValue.serverTimestamp(),
        });
        tx.update(m.ref, { verification_status: confirm ? 'approved' : 'flagged', verified: confirm, review_note: '' });
        return true;
      });
      if (!claimed) return fail(410, gone);
      await syncSteward(r.steward_uid);
      await notify(r.steward_uid, {
        type: 'memorial', title: confirm ? 'Memorial page verified' : 'Your request needs a review',
        body: confirm ? `${p.get('name')} confirmed the memorial page for ${m.get('name')}.`
          : `${p.get('name')} could not confirm the details for ${m.get('name')}. PDFAM will take a look.`,
      });
      return res.json({ ok: true, confirmed: confirm });
    } catch (e) {
      console.error('confirmFuneralHome failed', e.code || e.message);
      return fail(500, 'Something went wrong. Please try again.');
    }
  });

  // ---------- Funeral home partners (admin) ----------
  const partnerRow = (d) => ({ id: d.id, name: d.get('name'), code: d.get('code'), directorName: d.get('director_name'), directorEmail: d.get('director_email'), active: d.get('active') === true });
  out.adminListPartners = onCall({ region: REGION }, async (request) => {
    await requireAdmin(request);
    return { partners: (await partners().orderBy('name').get()).docs.map(partnerRow) };
  });
  out.adminSavePartner = onCall({ region: REGION }, async (request) => {
    await requireAdmin(request);
    const data = request.data || {};
    const name = text(data.name, 100, 'funeral home name');
    const directorName = text(data.directorName, 80, 'director name');
    const directorEmail = text(data.directorEmail, 120, 'director email').toLowerCase();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(directorEmail)) bad('Please check the director email.');
    let code = text(data.code, 20, 'partner code', true).toUpperCase();
    if (!code) code = 'FH-' + crypto.randomBytes(4).toString('hex').toUpperCase();
    if (!/^[A-Z0-9-]{4,20}$/.test(code)) bad('Codes are 4 to 20 letters, numbers or dashes.');
    const ref = data.partnerId ? partners().doc(strArg(data.partnerId, 'partner')) : partners().doc();
    const same = await partners().where('code', '==', code).limit(1).get();
    if (!same.empty && same.docs[0].id !== ref.id) throw new HttpsError('already-exists', 'That partner code is already in use.');
    const fields = { name, code, director_name: directorName, director_email: directorEmail, active: data.active !== false };
    if (data.partnerId) {
      if (!(await ref.get()).exists) throw new HttpsError('not-found', 'Partner not found.');
      await ref.update(fields);
      return { partnerId: ref.id };
    }
    const pin = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
    const salt = crypto.randomBytes(16).toString('hex');
    await ref.create({ ...fields, pin_salt: salt, pin_hash: pinHash(pin, salt), created_at: FieldValue.serverTimestamp() });
    return { partnerId: ref.id, code, pin };
  });
  out.adminDeletePartner = onCall({ region: REGION }, async (request) => {
    await requireAdmin(request);
    await partners().doc(strArg(request.data && request.data.partnerId, 'partner')).delete();
    return { ok: true };
  });

  // Short-lived signed links, served by verificationDoc below (no IAM signing role needed).
  const sign = (p, exp) => crypto.createHmac('sha256', 'verification-doc|' + process.env.STREAM_API_SECRET).update(p + '|' + exp).digest('hex');
  const docLink = (p) => {
    const exp = Date.now() + 10 * 60 * 1000;
    return `https://${REGION}-pdfam-e9erit.cloudfunctions.net/verificationDoc?p=${encodeURIComponent(p)}&e=${exp}&s=${sign(p, exp)}`;
  };
  out.verificationDoc = onRequest({ region: REGION }, async (req, res) => {
    const p = String(req.query.p || ''), exp = Number(req.query.e), s = Buffer.from(String(req.query.s || ''));
    const want = Buffer.from(sign(p, exp));
    if (!process.env.STREAM_API_SECRET || !(exp > Date.now()) || s.length !== want.length || !crypto.timingSafeEqual(s, want) ||
        !/^verification\/[A-Za-z0-9_-]+\/[A-Za-z0-9_.-]+$/.test(p)) {
      res.status(403).send('This link has expired.');
      return;
    }
    const file = bucket().file(p);
    if (!(await file.exists())[0]) { res.status(404).send('Not found.'); return; }
    const [meta] = await file.getMetadata();
    const type = /^(image\/(jpeg|png|webp|heic)|application\/pdf)$/.test(meta.contentType) ? meta.contentType : 'application/octet-stream';
    res.set('Cache-Control', 'private, no-store').set('X-Content-Type-Options', 'nosniff').type(type);
    file.createReadStream().on('error', () => res.end()).pipe(res);
  });

  out.adminListVerifications = onCall({ region: REGION }, async (request) => {
    await requireAdmin(request);
    const q = await requests().orderBy('created_at', 'desc').limit(100).get();
    const list = [];
    for (const r of q.docs) {
      const x = r.data();
      const hasDocs = !!x.certificate_path && !x.documents_deleted;
      const m = await memorials().doc(x.memorial_id).get();
      if (!m.exists) continue;
      list.push({
        id: r.id, path: x.path || 'documents', status: x.status, partnerName: x.partner_name || '', directorName: x.director_name || '',
        respondedAt: ms(x.responded_at), submittedAt: ms(x.created_at), note: x.note || '', hasDocs,
        memorialName: m.get('name'), memorialHandle: m.get('handle'), birthDate: m.get('birth_date'), passDate: m.get('pass_date'),
        relationship: m.get('relationship'), stewardHandle: await memberHandle(x.steward_uid),
        certificateUrl: hasDocs ? docLink(x.certificate_path) : '', idUrl: hasDocs ? docLink(x.id_path) : '',
      });
    }
    return { requests: list };
  });

  out.adminReviewVerification = onCall({ region: REGION }, async (request) => {
    const admin = await requireAdmin(request);
    const data = request.data || {};
    const ref = requests().doc(strArg(data.requestId, 'request'));
    const r = await ref.get();
    if (!r.exists) throw new HttpsError('not-found', 'Request not found.');
    const decision = String(data.decision || '');
    if (!['approve', 'more_info', 'decline'].includes(decision)) bad('Choose what to do with this request.');
    const approve = decision === 'approve';
    const note = text(data.note, 300, 'note', approve);
    const uid = r.get('steward_uid');
    const mref = memorials().doc(r.get('memorial_id'));
    const m = await mref.get();
    if (!m.exists) throw new HttpsError('not-found', 'Memorial page not found.');
    const name = m.get('name') || 'your loved one';
    const status = approve ? 'approved' : decision === 'decline' ? 'declined' : 'more_info';
    await ref.update({ status, note, token_used: true, reviewed_by: admin, reviewed_at: FieldValue.serverTimestamp() });
    await mref.update({ verified: approve, frozen: decision === 'decline', verification_status: status, review_note: note });
    await syncSteward(uid);
    await notify(uid, {
      type: 'memorial',
      title: approve ? 'Memorial page verified' : status === 'declined' ? 'Memorial page on hold' : 'We need a little more information',
      body: approve ? `The memorial page for ${name} is now verified.` : `${name}: ${note}`,
    });
    return { ok: true, status };
  });

  out.adminDeleteVerificationDocs = onCall({ region: REGION }, async (request) => {
    await requireAdmin(request);
    const ref = requests().doc(strArg(request.data && request.data.requestId, 'request'));
    const r = await ref.get();
    if (!r.exists || !['approved', 'declined', 'more_info'].includes(r.get('status'))) {
      throw new HttpsError('failed-precondition', 'Make a decision first.');
    }
    await dropDocs(ref.id);
    await ref.update({ documents_deleted: true });
    return { ok: true };
  });

  // ---------- Tributes ----------
  out.submitTribute = call(async (uid, data) => {
    const snap = await memorials().doc(strArg(data.memorialId, 'memorial')).get();
    if (!snap.exists) throw new HttpsError('not-found', 'Memorial page not found.');
    const steward = snap.get('steward_uid');
    if ((await isBlocked(steward, uid)) || (await isBlocked(uid, steward))) throw new HttpsError('permission-denied', "You can't post here.");
    const message = text(data.message, 300, 'message');
    const photo = ownUrl(uid, data.photoUrl, 'tributes', true);
    const waiting = await tributes().where('author_uid', '==', uid).get();
    if (waiting.docs.filter((t) => t.get('status') === 'pending').length >= 10) throw new HttpsError('resource-exhausted', 'Please wait for the family to review your earlier tributes.');
    const ref = tributes().doc();
    await ref.set({
      memorial_id: snap.id, author_uid: uid, author_handle: await memberHandle(uid), message, photo_url: photo,
      status: steward === uid ? 'approved' : 'pending', created_at: FieldValue.serverTimestamp(),
    });
    if (steward !== uid) await notify(steward, { type: 'tribute', title: 'A tribute is waiting', body: `Review it on the memorial page for ${snap.get('name')}.`, fromUid: uid });
    return { tributeId: ref.id };
  });

  out.reviewTribute = call(async (uid, data) => {
    const ref = tributes().doc(strArg(data.tributeId, 'tribute'));
    const t = await ref.get();
    if (!t.exists) throw new HttpsError('not-found', 'Tribute not found.');
    await stewardPage(uid, t.get('memorial_id'));
    await ref.update({ status: data.approve === true ? 'approved' : 'declined' });
    return { ok: true };
  });

  return out;
};
