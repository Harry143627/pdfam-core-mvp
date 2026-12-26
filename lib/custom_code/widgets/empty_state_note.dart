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

/// Shows [message] only when the signed-in member has no documents in
/// [collection] (matched on [field] == uid, or array-contains uid).
class EmptyStateNote extends StatelessWidget {
  const EmptyStateNote({
    super.key,
    this.width,
    this.height,
    required this.message,
    required this.collection,
    required this.field,
    required this.arrayContains,
  });

  final double? width;
  final double? height;
  final String message;
  final String collection;
  final String field;
  final bool arrayContains;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    final theme = FlutterFlowTheme.of(context);
    Query<Map<String, dynamic>> q =
        FirebaseFirestore.instance.collection(collection);
    q = arrayContains
        ? q.where(field, arrayContains: uid)
        : q.where(field, isEqualTo: uid);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: q.limit(1).snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.docs.isNotEmpty) {
          return const SizedBox.shrink();
        }
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.secondaryBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
          ),
          child: Text(message,
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 1.4,
                  color: theme.secondaryText)),
        );
      },
    );
  }
}
