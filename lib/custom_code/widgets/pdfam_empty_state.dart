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

/// Reusable friendly empty state with a next step. When [ownerCollection] and
/// [ownerField] are set it only shows while the signed-in user has no documents
/// there (so it can sit above a list that has its own query).
class PdfamEmptyState extends StatelessWidget {
  const PdfamEmptyState({
    super.key,
    this.width,
    this.height,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.buttonRoute,
    this.ownerCollection,
    this.ownerField,
  });

  final double? width;
  final double? height;
  final String title;
  final String message;
  final String? buttonLabel;
  final String? buttonRoute;
  final String? ownerCollection;
  final String? ownerField;

  Widget _card(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final hasBtn =
        (buttonLabel ?? '').isNotEmpty && (buttonRoute ?? '').isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.primary.withOpacity(0.35)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite_border, color: theme.primary, size: 34),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.primaryText)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 1.45,
                  color: theme.secondaryText)),
          if (hasBtn) ...[
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => context.goNamed(buttonRoute!),
              child: Container(
                height: 46,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(buttonLabel!,
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.primaryBackground)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coll = ownerCollection ?? '';
    final field = ownerField ?? '';
    if (coll.isEmpty || field.isEmpty) return _card(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection(coll)
          .where(field, isEqualTo: uid)
          .limit(1)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.docs.isNotEmpty) {
          return const SizedBox.shrink();
        }
        return _card(context);
      },
    );
  }
}
