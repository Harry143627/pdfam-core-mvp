// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// "Live now" list for Live Sanctuary plus Go Live / Apply to Host entry point.
class LiveNowSection extends StatefulWidget {
  const LiveNowSection({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<LiveNowSection> createState() => _LiveNowSectionState();
}

class _LiveNowSectionState extends State<LiveNowSection> {
  static const Color _gold = Color(0xFFE5C185);
  static const Color _navy = Color(0xFF0A0E29);
  static const Color _card = Color(0xFF12183D);
  static const Color _muted = Color(0xFFA0A5C2);
  static const Color _red = Color(0xFFE5484D);

  bool _isHost = false;
  bool _loadedMe = false;

  @override
  void initState() {
    super.initState();
    FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('closeStaleLiveSessions')
        .call()
        .then<void>((_) {}, onError: (_) {});
    _loadMe();
  }

  Future<void> _loadMe() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _loadedMe = true);
      return;
    }
    try {
      final s =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final d = s.data() ?? <String, dynamic>{};
      if (mounted) {
        setState(() {
          _isHost = d['is_host'] == true || d['is_admin'] == true;
          _loadedMe = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadedMe = true);
    }
  }

  void _open(String id) {
    context.pushNamed(
      'LiveRoomPage',
      queryParameters:
          {'sessionId': serializeParam(id, ParamType.String)}.withoutNulls,
    );
  }

  Widget _card1(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final video = (d['mode'] ?? 'video') == 'video';
    final category = (d['category'] ?? '').toString();
    return PdfamTapEffect(
      onTap: () => _open(doc.id),
      borderRadius: 16.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x0FFFFFFF)),
        ),
        child: Row(
          children: [
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: (d['host_uid'] ?? '').toString().isEmpty
                  ? null
                  : FirebaseFirestore.instance
                      .collection('publicProfiles')
                      .doc(d['host_uid'].toString())
                      .snapshots(),
              builder: (ctx, ps) {
                final photo = (ps.data?.data()?['photo_url'] ?? '').toString();
                return Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _gold, width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: _gold.withOpacity(0.4),
                          blurRadius: 14,
                          spreadRadius: 1),
                    ],
                  ),
                  child: CircleAvatar(
                    backgroundColor: const Color(0xFF1B2350),
                    foregroundImage: photo.isEmpty ? null : NetworkImage(photo),
                    child: Icon(video ? Icons.videocam : Icons.mic,
                        color: _gold, size: 22),
                  ),
                );
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (d['title'] ?? '').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    (d['host_handle'] ?? '').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  if (category.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _gold, fontSize: 12)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: _red, borderRadius: BorderRadius.circular(8)),
                  child: const Text('LIVE',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('liveSessions')
        .where('status', isEqualTo: 'live')
        .orderBy('started_at', descending: true)
        .snapshots()
        .asyncMap((s) => _LiveGate.filterLive(s.docs));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Live now',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
            ),
            if (_loadedMe)
              PdfamTapEffect(
                onTap: () => context
                    .pushNamed(_isHost ? 'GoLivePage' : 'ApplyToHostPage'),
                borderRadius: 18.0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: _isHost ? _gold : const Color(0xFF1B2350),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _gold),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_isHost ? Icons.videocam : Icons.person_add_alt_1,
                          size: 16, color: _isHost ? _navy : _gold),
                      const SizedBox(width: 6),
                      Text(
                        _isHost ? 'Go Live' : 'Apply to Host',
                        style: TextStyle(
                          color: _isHost ? _navy : _gold,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Live sessions are unavailable right now.',
                    style: TextStyle(color: _muted)),
              );
            }
            if (!snap.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator(color: _gold)),
              );
            }
            final docs = snap.data!;
            if (docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x0FFFFFFF)),
                ),
                child: Text(
                    _isHost
                        ? 'No one is live right now. Tap Go Live to start a sanctuary room.'
                        : 'No one is live right now. Tap Apply to Host to start your own sanctuary room.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted, fontSize: 14)),
              );
            }
            final listening = docs.fold<int>(
                0,
                (n, d) =>
                    n +
                    ((d.data()['viewer_count'] is num)
                        ? (d.data()['viewer_count'] as num).toInt()
                        : 0));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: _red, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('Live now \u00b7 $listening listening',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _red,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
                if (listening > 0) ...[
                  const SizedBox(height: 8),
                  Row(children: [
                    for (int i = 0; i < listening.clamp(0, 5); i++)
                      Container(
                        width: 26,
                        height: 26,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF1B2350),
                            border: Border.all(color: _gold.withOpacity(0.35))),
                        child:
                            const Icon(Icons.person, size: 15, color: _muted),
                      ),
                  ]),
                ],
                const SizedBox(height: 12),
                for (final d in docs) _card1(d),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LiveGate {
  static Future<bool> _can(String owner) async {
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (owner.isEmpty || owner == me) return true;
    try {
      if (me.isNotEmpty) {
        final b = await FirebaseFirestore.instance
            .collection('users')
            .doc(me)
            .collection('blocked')
            .doc(owner)
            .get();
        if (b.exists) return false;
      }
      final s = await FirebaseFirestore.instance
          .collection('profileSettings')
          .doc(owner)
          .get();
      if (!(s.exists && s.data()?['is_private'] == true)) return true;
      if (me.isEmpty) return false;
      final f = await FirebaseFirestore.instance
          .collection('users')
          .doc(owner)
          .collection('followers')
          .doc(me)
          .get();
      return f.exists && f.data()?['status'] == 'approved';
    } catch (_) {
      return true;
    }
  }

  static Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> filterLive(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final cache = <String, bool>{};
    final out = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final d in docs) {
      final hb = d.data()['last_heartbeat'] ?? d.data()['started_at'];
      final ms = (hb is Timestamp) ? hb.millisecondsSinceEpoch : 0;
      if (ms != 0 &&
          DateTime.now().millisecondsSinceEpoch - ms > 10 * 60 * 1000) {
        continue;
      }
      final host = (d.data()['host_uid'] ?? '').toString();
      cache[host] ??= await _can(host);
      if (cache[host] == true) out.add(d);
    }
    return out;
  }
}
