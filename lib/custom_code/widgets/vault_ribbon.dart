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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/custom_code/widgets/plan_comparison.dart';

/// Gold ribbon next to the Vault title: "25 GB Legacy+" or "1 GB Free".
class VaultRibbon extends StatelessWidget {
  const VaultRibbon({super.key, this.width, this.height});
  final double? width, height;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('accountTiers')
          .doc(uid)
          .snapshots(),
      builder: (context, snap) {
        final plus =
            pdfamHasPlus((snap.data?.data()?['tier'] ?? 'free').toString());
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: plus ? const Color(0xFFE5C185) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5C185)),
          ),
          child: Text(plus ? '25 GB Legacy+' : '1 GB Free',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: plus
                      ? const Color(0xFF0B1030)
                      : const Color(0xFFE5C185))),
        );
      },
    );
  }
}
