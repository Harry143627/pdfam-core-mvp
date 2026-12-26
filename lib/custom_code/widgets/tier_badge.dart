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

/// Privacy helpers shared by profile, follow and live widgets.
class PrivacyGate {
  static String get me => FirebaseAuth.instance.currentUser?.uid ?? '';

  static Future<bool> isPrivate(String uid) async {
    try {
      final s = await FirebaseFirestore.instance
          .collection('profileSettings')
          .doc(uid)
          .get();
      return s.exists && s.data()?['is_private'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isApprovedFollower(String owner) async {
    if (me.isEmpty) return false;
    try {
      final s = await FirebaseFirestore.instance
          .collection('users')
          .doc(owner)
          .collection('followers')
          .doc(me)
          .get();
      return s.exists && s.data()?['status'] == 'approved';
    } catch (_) {
      return false;
    }
  }

  static Future<bool> canSee(String owner) async {
    if (owner.isEmpty || owner == me) return true;
    if (!await isPrivate(owner)) return true;
    return isApprovedFollower(owner);
  }

  /// Hides live rooms of private hosts from people who are not approved followers.
  static Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> filterLive(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final cache = <String, bool>{};
    final out = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final d in docs) {
      final host = (d.data()['host_uid'] ?? '').toString();
      cache[host] ??= await canSee(host);
      if (cache[host] == true) out.add(d);
    }
    return out;
  }
}

/// Account tier badge: Free (subtle), Legacy+ (gold), Employer-Sponsored (navy/gold).
class TierBadge extends StatelessWidget {
  const TierBadge({super.key, this.width, this.height, this.uid});

  final double? width;
  final double? height;
  final String? uid;

  @override
  Widget build(BuildContext context) {
    final id = (uid ?? '').isNotEmpty ? uid! : PrivacyGate.me;
    if (id.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('accountTiers')
          .doc(id)
          .snapshots(),
      builder: (context, snap) {
        final d = snap.hasError ? null : snap.data?.data();
        final tier = (d?['tier'] ?? 'free').toString();
        final employer = (d?['employer_name'] ?? '').toString();
        String label = 'Free';
        Color bg = Color(0xFFF5F1E6).withOpacity(0.06);
        Color fg = const Color(0xFFB9C2D6);
        Color border = Color(0xFFF5F1E6).withOpacity(0.10);
        if (tier == 'legacy_plus') {
          label = 'Legacy+';
          bg = const Color(0xFFD4AF37);
          fg = const Color(0xFF060E1F);
          border = const Color(0xFFD4AF37);
        } else if (tier == 'employer' || tier == 'employer_sponsored') {
          label = employer.isEmpty
              ? 'Employer-Sponsored'
              : 'Employer-Sponsored · $employer';
          bg = const Color(0xFF14204F);
          fg = const Color(0xFFD4AF37);
          border = const Color(0xFFD4AF37);
        }
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: fg))),
        );
      },
    );
  }
}
