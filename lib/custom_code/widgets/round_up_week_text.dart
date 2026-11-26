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

/// Small text showing this week's round-ups for the savings page card.
class RoundUpWeekText extends StatelessWidget {
  const RoundUpWeekText({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    const gold = Color(0xFFE5C185);
    const muted = Color(0xFFA0A5C2);
    if (uid == null) {
      return const Text('Sign in to see your round-ups.',
          style: TextStyle(color: muted, fontSize: 13));
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snap) {
        final c =
            ((snap.data?.data()?['roundup_week_cents']) as num?)?.round() ?? 0;
        final t = '\$${c ~/ 100}.${(c % 100).toString().padLeft(2, '0')}';
        return Row(
          children: [
            const Text('This week: ',
                style: TextStyle(color: muted, fontSize: 13)),
            Text(t,
                style: const TextStyle(
                    color: gold, fontSize: 15, fontWeight: FontWeight.w700)),
          ],
        );
      },
    );
  }
}
