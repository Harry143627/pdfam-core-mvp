// Milestone 5: audio rooms, weekly room schedules, Thank-You video calls.
// roomSchedules and thankYouCalls are server-only: clients use these callables.
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { Timestamp } = require('firebase-admin/firestore');
const { StreamChat } = require('stream-chat');
const crypto = require('crypto');

module.exports = (d) => {
  const { db, FieldValue, REGION, requireAuth, requireAdmin, isAdmin, isHost, findUserByHandle, memberHandle,
    isBlocked, userRef, notify, strArg, buildAgoraToken, agoraUidFor, endSessionRef, liveMessage, loadSession,
    requireHostOrAdmin, AGORA_APP_CERTIFICATE, hooks } = d;
  const out = {};
  const bad = (m) => { throw new HttpsError('invalid-argument', m); };
  const nope = (m) => { throw new HttpsError('failed-precondition', m); };
  const call = (fn, opts) => onCall({ region: REGION, ...(opts || {}) }, async (r) => fn(requireAuth(r), r.data || {}, r));
  const AGORA = { secrets: [AGORA_APP_CERTIFICATE] };
  const ms = (t) => (t && t.toMillis ? t.toMillis() : 0);
  const CATEGORIES = ['Family Reflection', 'Community', 'Faith & Calm', 'Grief Support', 'Everyday'];
  const text = (v, min, max, name) => {
    const s = v == null ? '' : String(v).trim();
    if (s.length < min || s.length > max) bad('Please check the ' + name + '.');
    return s;
  };
  async function person(uid) {
    const [h, p] = await Promise.all([memberHandle(uid), db.collection('publicProfiles').doc(uid).get()]);
    return { h, p: (p.exists && p.get('photo_url')) || '' };
  }

  // Who is in an audio room, kept on the session doc so the room updates live.
  hooks.roomJoin = async (ref, snap, uid) => {
    if (snap.get('type') !== 'audio_room') return;
    await ref.update({ ['people.' + uid]: await person(uid) });
  };
  hooks.roomLeave = async (ref, uid) => {
    const s = await ref.get();
    if (!s.exists || s.get('type') !== 'audio_room' || s.get('host_uid') === uid) return;
    await ref.update({
      ['people.' + uid]: FieldValue.delete(), raised_hand_uids: FieldValue.arrayRemove(uid),
      speaker_uids: FieldValue.arrayRemove(uid), host_muted_uids: FieldValue.arrayRemove(uid),
    });
  };

  // ---------- Audio / video rooms ----------
  out.startAudioRoom = call(async (uid, data) => {
    if (!(await isHost(uid))) throw new HttpsError('permission-denied', 'Only approved hosts can start a room.');
    const title = text(data.title, 3, 80, 'title (3 to 80 characters)');
    const category = CATEGORIES.includes(data.category) ? data.category : bad('Choose a category.');
    const video = data.video === true;
    let scheduleId = '';
    if (data.scheduleId) {
      const s = await db.collection('roomSchedules').doc(strArg(data.scheduleId, 'schedule')).get();
      if (!s.exists) throw new HttpsError('not-found', 'That weekly room no longer exists.');
      if (s.get('host_uid') !== uid && !(await isAdmin(uid))) throw new HttpsError('permission-denied', 'Only the scheduled host can start this room.');
      scheduleId = s.id;
    }
    const existing = await db.collection('liveSessions').where('host_uid', '==', uid).where('status', '==', 'live').get();
    for (const doc of existing.docs) await endSessionRef(doc.ref);
    const me = await person(uid);
    const ref = db.collection('liveSessions').doc();
    const channelName = 'pdfam_' + ref.id;
    await ref.set({
      type: video ? 'video_room' : 'audio_room', host_uid: uid, host_handle: me.h, title, description: '',
      mode: video ? 'video' : 'audio', category, status: 'live', channel_name: channelName, featured_handle: '',
      schedule_id: scheduleId, viewer_count: 0, heart_count: 0, speaker_uids: video ? [] : [uid],
      raised_hand_uids: [], muted_uids: [], host_muted_uids: [], removed_uids: [],
      people: video ? {} : { [uid]: me },
      started_at: FieldValue.serverTimestamp(), last_heartbeat: FieldValue.serverTimestamp(), ended_at: null,
    });
    await liveMessage(ref.id, 'system', 'Room started');
    const { appId, token } = buildAgoraToken(channelName, uid, true);
    return { sessionId: ref.id, channelName, appId, token, agoraUid: agoraUidFor(uid), role: 'host' };
  }, AGORA);

  // Invite to speak, move back to listener, or mute/unmute a speaker.
  out.setSpeaker = call(async (uid, data) => {
    const target = strArg(data.targetUid, 'member');
    const { ref, snap } = await loadSession(data.sessionId);
    await requireHostOrAdmin(uid, snap);
    if (target === snap.get('host_uid')) nope("You can't change the host.");
    if ((snap.get('removed_uids') || []).includes(target)) nope('That member was removed from this room.');
    const up = {};
    if (data.speaker === true) {
      // Only the host decides who goes on stage (admins can still mute or remove).
      if (snap.get('host_uid') !== uid) throw new HttpsError('permission-denied', 'Only the host can invite someone to the stage.');
      up.speaker_uids = FieldValue.arrayUnion(target);
      up.raised_hand_uids = FieldValue.arrayRemove(target);
      up.muted_uids = FieldValue.arrayRemove(target);
      up.host_muted_uids = FieldValue.arrayRemove(target);
    } else if (data.speaker === false) {
      up.speaker_uids = FieldValue.arrayRemove(target);
      up.host_muted_uids = FieldValue.arrayRemove(target);
    } else if (typeof data.hostMuted === 'boolean') {
      up.host_muted_uids = data.hostMuted ? FieldValue.arrayUnion(target) : FieldValue.arrayRemove(target);
    } else bad('Unknown change.');
    await ref.update(up);
    return { ok: true };
  });

  // ---------- Weekly Rooms ----------
  const TZ = 'America/New_York';
  const fmt = new Intl.DateTimeFormat('en-US', { timeZone: TZ, hourCycle: 'h23', year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric' });
  const wall = (t) => Object.fromEntries(fmt.formatToParts(new Date(t)).filter((p) => p.type !== 'literal').map((p) => [p.type, Number(p.value)]));
  const offset = (t) => { const w = wall(t); return Date.UTC(w.year, w.month - 1, w.day, w.hour, w.minute) - Math.floor(t / 60000) * 60000; };
  function nextStart(weekday, time, now) {
    const [h, m] = time.split(':').map(Number);
    const today = wall(now);
    for (let i = 0; i <= 8; i++) {
      const day = new Date(Date.UTC(today.year, today.month - 1, today.day + i));
      if (day.getUTCDay() !== weekday) continue;
      const guess = Date.UTC(day.getUTCFullYear(), day.getUTCMonth(), day.getUTCDate(), h, m);
      const t = guess - offset(guess - offset(guess));
      if (t > now - 3600e3) return t; // still shown for an hour after it begins
    }
    return 0;
  }
  const schedules = () => db.collection('roomSchedules');

  out.adminSaveRoomSchedule = call(async (uid, data, r) => {
    await requireAdmin(r);
    const weekday = Number(data.weekday);
    if (!Number.isInteger(weekday) || weekday < 0 || weekday > 6) bad('Choose a day.');
    const time = String(data.time || '');
    if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(time)) bad('Use a time like 19:00.');
    const host = await findUserByHandle(String(data.hostHandle || ''));
    if (!host) throw new HttpsError('not-found', 'No member found with that host handle.');
    if (!(await isHost(host.uid))) nope('That member is not an approved host.');
    const ref = data.id ? schedules().doc(strArg(data.id, 'schedule')) : schedules().doc();
    await ref.set({
      title: text(data.title, 3, 80, 'title'), category: CATEGORIES.includes(data.category) ? data.category : bad('Choose a category.'),
      weekday, time, host_uid: host.uid, host_handle: await memberHandle(host.uid),
      description: text(data.description, 0, 200, 'description'), updated_at: FieldValue.serverTimestamp(),
    });
    return { id: ref.id };
  });
  out.adminDeleteRoomSchedule = call(async (uid, data, r) => {
    await requireAdmin(r);
    await schedules().doc(strArg(data.id, 'schedule')).delete();
    return { ok: true };
  });
  out.listRoomSchedules = call(async (uid) => {
    const now = Date.now();
    const [snap, admin] = await Promise.all([schedules().limit(50).get(), isAdmin(uid)]);
    const items = [];
    for (const s of snap.docs) {
      const v = s.data();
      if (await isBlocked(uid, v.host_uid)) continue;
      items.push({
        id: s.id, title: v.title, category: v.category, weekday: v.weekday, time: v.time, hostHandle: v.host_handle,
        description: v.description || '', nextStartMs: nextStart(v.weekday, v.time, now),
        canStart: v.host_uid === uid || admin,
      });
    }
    items.sort((a, b) => a.nextStartMs - b.nextStartMs);
    return { items };
  });
  // In-app notification dated at the start time; the app shows it from then on.
  out.remindRoom = call(async (uid, data) => {
    const s = await schedules().doc(strArg(data.scheduleId, 'schedule')).get();
    if (!s.exists) throw new HttpsError('not-found', 'That weekly room no longer exists.');
    const start = nextStart(s.get('weekday'), s.get('time'), Date.now());
    const at = Timestamp.fromMillis(start);
    await userRef(uid).collection('notifications').doc('room_' + s.id + '_' + start).set({
      type: 'room_reminder', title: s.get('title'), body: 'This weekly room is starting now in Live Sanctuary.',
      from_uid: '', link_uid: '', created_at: at, show_at: at, read: false,
    });
    return { startMs: start };
  });

  // Admin: dated in-app reminder for every member (shown from the start time).
  out.adminRemindRoom = call(async (uid, data, r) => {
    await requireAdmin(r);
    const s = await schedules().doc(strArg(data.scheduleId, 'schedule')).get();
    if (!s.exists) throw new HttpsError('not-found', 'That weekly room no longer exists.');
    const start = nextStart(s.get('weekday'), s.get('time'), Date.now());
    const at = Timestamp.fromMillis(start);
    const users = await db.collection('users').select().limit(2000).get();
    for (let i = 0; i < users.docs.length; i += 400) {
      const batch = db.batch();
      for (const u of users.docs.slice(i, i + 400)) {
        batch.set(userRef(u.id).collection('notifications').doc('room_' + s.id + '_' + start), {
          type: 'room_reminder', title: s.get('title'), body: 'This weekly room is starting now in Live Sanctuary.',
          from_uid: '', link_uid: '', created_at: at, show_at: at, read: false,
        });
      }
      await batch.commit();
    }
    return { startMs: start };
  });

  // ---------- Thank-You video calls ----------
  const calls = () => db.collection('thankYouCalls');
  const REQUEST_TTL = 48 * 3600e3, JOIN_WINDOW = 24 * 3600e3, MAX_SECONDS = 15 * 60;
  const expired = (c) => (c.status === 'requested' && Date.now() - ms(c.created_at) > REQUEST_TTL) ||
    (c.status === 'accepted' && Date.now() - ms(c.accepted_at) > JOIN_WINDOW) ||
    (c.status === 'accepted' && !!c.started_at && Date.now() - ms(c.started_at) > MAX_SECONDS * 1000);
  const open = (c) => (c.status === 'requested' || c.status === 'accepted') && !expired(c);
  const allows = async (uid) => {
    const p = await db.collection('profileSettings').doc(uid).get();
    return !(p.exists && p.get('allow_thank_you') === false);
  };
  const blockedEither = async (a, b) => (await isBlocked(a, b)) || (await isBlocked(b, a));
  async function participant(uid, callId) {
    const snap = await calls().doc(strArg(callId, 'call')).get();
    const c = snap.exists ? snap.data() : null;
    if (!c || (c.requester_uid !== uid && c.sender_uid !== uid)) throw new HttpsError('permission-denied', 'This call is not yours.');
    return { ref: snap.ref, c, id: snap.id };
  }

  async function dmCard(fromUid, toUid, callId, messageText) {
    const key = process.env.STREAM_API_KEY, secret = process.env.STREAM_API_SECRET;
    if (!key || !secret) return;
    try {
      const s = new StreamChat(key, secret, { timeout: 15000 });
      const users = await Promise.all([fromUid, toUid].map(async (id) => { const p = await person(id); return { id, name: p.h, image: p.p }; }));
      await s.upsertUsers(users);
      const id = 'dm_' + crypto.createHash('sha256').update([fromUid, toUid].sort().join('|')).digest('hex').slice(0, 40);
      const ch = s.channel('messaging', id, { members: [fromUid, toUid], created_by_id: fromUid });
      await ch.create();
      await ch.addMembers([fromUid, toUid]);
      await ch.sendMessage({ id: 'ty_' + callId, text: messageText, user_id: fromUid, thank_you_call_id: callId });
    } catch (e) { console.warn('thank-you message failed', e.code || ''); }
  }

  out.requestThankYouCall = call(async (uid, data) => {
    const tokenId = strArg(data.loveTokenId, 'Love Token');
    const t = await db.collection('loveTokens').doc(tokenId).get();
    if (!t.exists || t.get('recipient_uid') !== uid || t.get('status') !== 'completed') {
      throw new HttpsError('permission-denied', 'You can only say thank you for a Love Token you received.');
    }
    const sender = t.get('sender_uid');
    if (!sender || sender === uid || !(await userRef(sender).get()).exists) nope('That member is no longer on PDFAM.');
    if (await blockedEither(uid, sender)) nope("You can't call this member.");
    if (!(await allows(sender))) nope('This member is not taking thank-you calls.');
    const ref = calls().doc();
    await db.runTransaction(async (tx) => {
      const mine = (await tx.get(calls().where('requester_uid', '==', uid))).docs.map((x) => x.data());
      if (mine.some((c) => c.love_token_id === tokenId && open(c))) nope('You already have a request waiting for this Love Token.');
      if (mine.filter((c) => Date.now() - ms(c.created_at) < 86400e3).length >= 5) {
        throw new HttpsError('resource-exhausted', 'You can send up to 5 thank-you requests a day.');
      }
      tx.set(ref, {
        love_token_id: tokenId, requester_uid: uid, sender_uid: sender, status: 'requested',
        created_at: FieldValue.serverTimestamp(), accepted_at: null, started_at: null, ended_at: null,
      });
    });
    const h = await memberHandle(uid);
    const msg = h + ' would like to say thank you on a short video call';
    await notify(sender, { id: 'ty_req_' + ref.id, type: 'thankyou_request', title: 'Thank-you video call', body: msg, fromUid: uid, linkUid: ref.id });
    await dmCard(uid, sender, ref.id, msg);
    return { callId: ref.id };
  });

  out.acceptThankYouCall = call(async (uid, data) => {
    const { ref, c, id } = await participant(uid, data.callId);
    if (c.sender_uid !== uid) throw new HttpsError('permission-denied', 'Only the invited member can accept.');
    if (c.status !== 'requested' || expired(c)) nope('This request is no longer open.');
    if (await blockedEither(uid, c.requester_uid)) nope("You can't call this member.");
    if (!(await allows(uid))) nope('Turn on Thank-You video calls in Account & Privacy first.');
    await ref.update({ status: 'accepted', accepted_at: FieldValue.serverTimestamp() });
    for (const [to, from] of [[c.requester_uid, uid], [uid, c.requester_uid]]) {
      await notify(to, { id: 'ty_join_' + id + '_' + to, type: 'thankyou_join', title: 'Join your thank-you call', body: 'Your video call with ' + (await memberHandle(from)) + ' is ready. Tap Join call.', fromUid: from, linkUid: id });
    }
    return { ok: true };
  });

  out.endThankYouCall = call(async (uid, data) => {
    const { ref, c } = await participant(uid, data.callId);
    if (c.status === 'requested' || c.status === 'accepted') {
      const status = c.status === 'accepted' && c.started_at ? 'ended'
        : data.action === 'decline' && c.sender_uid === uid ? 'declined' : 'cancelled';
      await ref.update({ status, ended_at: FieldValue.serverTimestamp() });
    }
    return { ok: true };
  });

  out.listThankYouCalls = call(async (uid) => {
    const [a, b, allow] = await Promise.all([
      calls().where('requester_uid', '==', uid).get(), calls().where('sender_uid', '==', uid).get(), allows(uid)]);
    const items = [];
    for (const s of [...a.docs, ...b.docs]) {
      const c = s.data();
      let status = c.status;
      if ((status === 'requested' || status === 'accepted') && expired(c)) {
        status = status === 'accepted' && c.started_at ? 'ended' : 'expired';
        await s.ref.update({ status });
      }
      if (Date.now() - ms(c.created_at) > 7 * 86400e3) continue;
      const role = c.requester_uid === uid ? 'requester' : 'sender';
      const other = role === 'requester' ? c.sender_uid : c.requester_uid;
      items.push({ id: s.id, status, role, loveTokenId: c.love_token_id, otherUid: other, otherHandle: await memberHandle(other), createdMs: ms(c.created_at) });
    }
    items.sort((x, y) => y.createdMs - x.createdMs);
    return { allow, items };
  });

  out.setThankYouAllowed = call(async (uid, data) => {
    await db.collection('profileSettings').doc(uid).set({ allow_thank_you: data.allow === true }, { merge: true });
    return { allow: data.allow === true };
  });

  out.getThankYouCallToken = call(async (uid, data) => {
    const { ref, c, id } = await participant(uid, data.callId);
    if (c.status !== 'accepted' || expired(c)) nope('This call is not open.');
    const other = c.requester_uid === uid ? c.sender_uid : c.requester_uid;
    if (await blockedEither(uid, other)) nope("You can't call this member.");
    const startMs = c.started_at ? ms(c.started_at) : Date.now();
    if (!c.started_at) await ref.update({ started_at: FieldValue.serverTimestamp() });
    const secondsLeft = Math.max(30, Math.round(MAX_SECONDS - (Date.now() - startMs) / 1000));
    const channelName = 'ty_' + id;
    const { appId, token } = buildAgoraToken(channelName, uid, true, secondsLeft + 30);
    return { channelName, appId, token, agoraUid: agoraUidFor(uid), peerAgoraUid: agoraUidFor(other), peerUid: other, peerHandle: await memberHandle(other), secondsLeft };
  }, AGORA);

  const removeBefore = hooks.removeAccountData;
  hooks.removeAccountData = async (uid) => {
    for (const q of [calls().where('requester_uid', '==', uid), calls().where('sender_uid', '==', uid), schedules().where('host_uid', '==', uid)]) {
      for (const s of (await q.get()).docs) await s.ref.delete();
    }
    if (removeBefore) await removeBefore(uid);
  };

  return out;
};
