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

  Widget _ring(double size, double op) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _gold.withOpacity(op), width: 1.4),
        ),
      );

  Widget _card1(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final category = (d['category'] ?? '').toString();
    final n =
        (d['viewer_count'] is num) ? (d['viewer_count'] as num).toInt() : 0;
    final handle = (d['host_handle'] ?? '').toString();
    final line =
        [if (category.isNotEmpty) category, '$n listening'].join(' \u00b7 ');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold, width: 1.3),
        boxShadow: [BoxShadow(color: _gold.withOpacity(0.18), blurRadius: 22)],
      ),
      child: Column(children: [
        Row(children: [
          Container(
              width: 8,
              height: 8,
              decoration:
                  const BoxDecoration(color: _gold, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          const Text('Live Now',
              style: TextStyle(
                  color: _gold, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: (d['host_uid'] ?? '').toString().isEmpty
              ? null
              : FirebaseFirestore.instance
                  .collection('publicProfiles')
                  .doc(d['host_uid'].toString())
                  .snapshots(),
          builder: (ctx, ps) {
            final photo = (ps.data?.data()?['photo_url'] ?? '').toString();
            return SizedBox(
              width: 190,
              height: 150,
              child: Stack(alignment: Alignment.center, children: [
                _ring(150, 0.18),
                _ring(124, 0.34),
                _ring(100, 0.55),
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _gold, width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: _gold.withOpacity(0.45),
                          blurRadius: 18,
                          spreadRadius: 1)
                    ],
                    color: const Color(0xFF1B2350),
                    image: photo.isEmpty
                        ? null
                        : DecorationImage(
                            image: NetworkImage(photo), fit: BoxFit.cover),
                  ),
                  child: photo.isEmpty
                      ? const Icon(Icons.mic, color: _gold, size: 30)
                      : null,
                ),
              ]),
            );
          },
        ),
        if (handle.isNotEmpty)
          Text(handle, style: const TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text((d['title'] ?? '').toString(),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(line, style: const TextStyle(color: _muted, fontSize: 13)),
        const SizedBox(height: 14),
        PdfamTapEffect(
          onTap: () => _open(doc.id),
          borderRadius: 14.0,
          child: Container(
            width: double.infinity,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: _gold, borderRadius: BorderRadius.circular(14)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.graphic_eq, color: _navy, size: 18),
              SizedBox(width: 8),
              Text('Join Room Quietly',
                  style: TextStyle(
                      color: _navy, fontSize: 15, fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      ]),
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
            const Expanded(child: SizedBox.shrink()),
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
                      if (!_isHost) ...[
                        Icon(Icons.person_add_alt_1, size: 16, color: _gold),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        _isHost ? '+ Go Live' : 'Apply to Host',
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
                child: const Text(
                    'No rooms are live right now. Check back soon.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 14)),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
