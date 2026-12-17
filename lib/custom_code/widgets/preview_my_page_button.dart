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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

/// Big gold full-width "Preview my page" button. Opens the Legacy Page exactly
/// as visitors see it (with the slim Preview banner).
class PreviewMyPageButton extends StatelessWidget {
  const PreviewMyPageButton({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        final me = FirebaseAuth.instance.currentUser?.uid ?? '';
        if (me.isEmpty) return;
        context
            .pushNamed('PublicProfilePage', queryParameters: <String, String>{
          'targetUid': me,
          'targetHandle': '',
        });
      },
      child: Container(
        width: double.infinity,
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFE5C185),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text('\u{1F441} Preview my page',
            style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0B1030))),
      ),
    );
  }
}
