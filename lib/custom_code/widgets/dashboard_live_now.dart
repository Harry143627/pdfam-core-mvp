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
import 'package:go_router/go_router.dart';

/// Dashboard "Live Sanctuary" strip: real liveSessions (status == "live").
/// Shows title, host @handle and the real viewer_count when present. Shows
/// an empty-state line when nobody is live.
class DashboardLiveNow extends StatelessWidget {
  const DashboardLiveNow({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final stream = FirebaseFirestore.instance
        .collection('liveSessions')
        .where('status', isEqualTo: 'live')
        .orderBy('started_at', descending: true)
        .limit(6)
        .snapshots()
        .asyncMap(
            (s) async => (await _LiveGate.filterLive(s.docs)).take(3).toList());
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: stream,
      builder: (context, snap) {
        final docs =
            snap.data ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
            ),
            child: Text(
              snap.hasError
                  ? 'Live sessions are unavailable right now.'
                  : 'No one is live right now. Tap Live below to start or join a sanctuary room.',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 1.4,
                  color: theme.secondaryText),
            ),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final doc in docs) _card(context, theme, doc),
          ],
        );
      },
    );
  }

  Widget _card(BuildContext context, FlutterFlowTheme theme,
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final title = (d['title'] ?? '').toString();
    final host = (d['host_handle'] ?? '').toString();
    final viewers = d['viewer_count'];
    return PdfamTapEffect(
      onTap: () => context.pushNamed(
        'LiveRoomPage',
        queryParameters: {'sessionId': serializeParam(doc.id, ParamType.String)}
            .withoutNulls,
      ),
      borderRadius: 16.0,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.primary.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.isEmpty ? 'Live session' : title,
                      maxLines: 2,
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryText)),
                  if (host.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(host.startsWith('@') ? host : '@$host',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: theme.secondaryText))),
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
                      color: const Color(0xFFD64545),
                      borderRadius: BorderRadius.circular(8)),
                  child: const Text('LIVE',
                      style: TextStyle(
                          color: Color(0xFFF5F1E6),
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
                if (viewers is num) ...[
                  const SizedBox(height: 6),
                  Text('${viewers.toInt()} watching',
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: theme.secondaryText)),
                ],
              ],
            ),
          ],
        ),
      ),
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
      final host = (d.data()['host_uid'] ?? '').toString();
      cache[host] ??= await _can(host);
      if (cache[host] == true) out.add(d);
    }
    return out;
  }
}
