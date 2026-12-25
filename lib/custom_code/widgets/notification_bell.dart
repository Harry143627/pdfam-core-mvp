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

import '/custom_code/widgets/sample_kit.dart';

import '/custom_code/widgets/chat_center.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

/// Bell icon with an unread-count badge.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    final icon = Icon(Icons.notifications_none,
        size: 22, color: const Color(0xFFE5C185));
    if (me.isEmpty) return icon;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me)
          .collection('notifications')
          .where('read', isEqualTo: false)
          .limit(20)
          .snapshots(),
      builder: (context, snap) {
        final n = snap.hasError
            ? 0
            : (snap.data?.docs.where((d) => !pdfamNotYet(d.data())).length ??
                0);
        final bell = Stack(clipBehavior: Clip.none, children: [
          icon,
          if (n > 0)
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                    color: const Color(0xFFE5C185),
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFF0B0F2B), width: 1.5)),
              ),
            ),
        ]);
        return Row(mainAxisSize: MainAxisSize.min, children: [
          const ChatCenter(),
          const SizedBox(width: 18),
          bell,
        ]);
      },
    );
  }
}
