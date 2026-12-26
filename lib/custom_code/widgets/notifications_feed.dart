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

import '/custom_code/widgets/live_stream_view.dart';
import '/custom_code/widgets/sample_kit.dart';

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

/// Notification inbox: navy rows with a round gold icon, message, time ago.
/// Tap marks the row read and opens the related screen.
class NotificationsFeed extends StatefulWidget {
  const NotificationsFeed({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<NotificationsFeed> createState() => _NotificationsFeedState();
}

class _NotificationsFeedState extends State<NotificationsFeed> {
  static const _gold = Color(0xFFD4AF37);
  static const _card = Color(0xFF0C224A);
  static const _muted = Color(0xFFB9C2D6);
  Set<String> _blocked = {};
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (me.isNotEmpty) {
      _sub = FirebaseFirestore.instance
          .collection('users')
          .doc(me)
          .collection('blocked')
          .snapshots()
          .listen((s) {
        if (mounted) setState(() => _blocked = s.docs.map((d) => d.id).toSet());
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  IconData _icon(String type, String title) {
    final t = '$type $title'.toLowerCase();
    if (t.contains('love') || t.contains('token')) return Icons.favorite;
    if (t.contains('follow') || t.contains('circle') || t.contains('legacy'))
      return Icons.group_outlined;
    if (t.contains('peace') || t.contains('check'))
      return Icons.local_fire_department_outlined;
    if (t.contains('live') || t.contains('room')) return Icons.graphic_eq;
    if (t.contains('comment') || t.contains('message'))
      return Icons.chat_bubble_outline;
    return Icons.notifications_none;
  }

  String _ago(dynamic ts) {
    if (ts is! Timestamp) return '';
    final d = DateTime.now().difference(ts.toDate());
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60)
      return '${d.inMinutes} minute${d.inMinutes == 1 ? '' : 's'} ago';
    if (d.inHours < 24)
      return '${d.inHours} hour${d.inHours == 1 ? '' : 's'} ago';
    if (d.inDays < 7) return '${d.inDays} day${d.inDays == 1 ? '' : 's'} ago';
    return '${(d.inDays / 7).floor()} week${d.inDays < 14 ? '' : 's'} ago';
  }

  void _open(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString();
    final link = (data['link_uid'] ?? '').toString();
    final text = '$type ${data['title'] ?? ''}'.toLowerCase();
    if (type.startsWith('thankyou_') && link.isNotEmpty) {
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        backgroundColor: _card,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text((data['body'] ?? '').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFF5F1E6))),
              const SizedBox(height: 12),
              PdfamThankYouActions(callId: link),
            ]),
          ),
        ),
      );
    } else if (type == 'room_reminder') {
      context.pushNamed('LiveSanctuaryPage');
    } else if (type == 'follow_request') {
      context.pushNamed('FollowsPage');
    } else if (text.contains('love') || text.contains('token')) {
      context.pushNamed('LoveWalletPage');
    } else if (text.contains('peace') || text.contains('check')) {
      context.pushNamed('CheckInPage');
    } else if (link.isNotEmpty) {
      context.pushNamed('PublicProfilePage',
          queryParameters: <String, String>{'targetUid': link});
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (me.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me)
          .collection('notifications')
          .orderBy('created_at', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Text('Notifications are unavailable right now.',
              style: TextStyle(color: _muted, fontFamily: 'Inter'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: _gold));
        }
        final docs = snap.data!.docs
            .where((d) =>
                !_blocked.contains((d.data()['from_uid'] ?? '').toString()) &&
                !pdfamNotYet(d.data()))
            .toList();
        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _gold.withOpacity(0.25)),
                gradient: pdfamCardGradient),
            child: const Text(
                'You are all caught up. New notifications will appear here.',
                style: TextStyle(
                    color: _muted, fontFamily: 'Inter', fontSize: 14)),
          );
        }
        return Column(children: [
          for (final d in docs)
            GestureDetector(
              onTap: () async {
                final data = d.data();
                try {
                  if (data['read'] != true)
                    await d.reference.update({'read': true});
                } catch (_) {}
                if (context.mounted) _open(data);
              },
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: d.data()['read'] == true
                            ? _gold.withOpacity(0.18)
                            : _gold.withOpacity(0.6)),
                    gradient: pdfamCardGradient),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                            color: _gold.withOpacity(0.18),
                            shape: BoxShape.circle),
                        child: Icon(
                            _icon((d.data()['type'] ?? '').toString(),
                                (d.data()['title'] ?? '').toString()),
                            color: _gold,
                            size: 19),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  (d.data()['body'] ?? '').toString().isEmpty
                                      ? (d.data()['title'] ?? '').toString()
                                      : (d.data()['body']).toString(),
                                  style: const TextStyle(
                                      fontFamily: 'Inter',
                                      color: Color(0xFFF5F1E6),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(_ago(d.data()['created_at']),
                                  style: const TextStyle(
                                      fontFamily: 'Inter',
                                      color: _muted,
                                      fontSize: 12)),
                            ]),
                      ),
                      if (d.data()['read'] != true)
                        Container(
                          margin: const EdgeInsets.only(top: 4, left: 6),
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                              shape: BoxShape.circle, color: _gold),
                        ),
                    ]),
              ),
            ),
        ]);
      },
    );
  }
}
