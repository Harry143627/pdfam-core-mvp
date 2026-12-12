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

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

/// Newest-first notifications with unread dots. Tap marks read and opens the
/// linked member's profile.
class NotificationsFeed extends StatefulWidget {
  const NotificationsFeed({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<NotificationsFeed> createState() => _NotificationsFeedState();
}

class _NotificationsFeedState extends State<NotificationsFeed> {
  static const _gold = Color(0xFFE5C185);
  static const _card = Color(0xFF1B2350);
  static const _muted = Color(0xFFA0A5C2);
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
                !_blocked.contains((d.data()['from_uid'] ?? '').toString()))
            .toList();
        if (docs.isEmpty) {
          return const Text(
              'No notifications yet. Follow requests and updates will appear here.',
              style:
                  TextStyle(color: _muted, fontFamily: 'Inter', fontSize: 14));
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
                final link = (data['link_uid'] ?? '').toString();
                if (link.isNotEmpty && context.mounted) {
                  context.pushNamed('PublicProfilePage',
                      queryParameters: <String, String>{'targetUid': link});
                }
              },
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5, right: 10),
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: d.data()['read'] == true
                                ? Colors.transparent
                                : _gold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text((d.data()['title'] ?? '').toString(),
                                  style: const TextStyle(
                                      fontFamily: 'Inter',
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text((d.data()['body'] ?? '').toString(),
                                  style: const TextStyle(
                                      fontFamily: 'Inter',
                                      color: _muted,
                                      fontSize: 13)),
                            ]),
                      ),
                    ]),
              ),
            ),
        ]);
      },
    );
  }
}
