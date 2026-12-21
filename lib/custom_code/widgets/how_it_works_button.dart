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

import 'package:go_router/go_router.dart';

/// Small "?" button for the top-right of DashboardPage. Opens HowItWorksSheet.
class HowItWorksButton extends StatelessWidget {
  const HowItWorksButton({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: PdfamTapEffect(
        onTap: () {
          GoRouter.of(context).pushNamed('HowItWorksPage');
        },
        borderRadius: 999.0,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: theme.tertiary,
            border: Border.all(color: theme.primary.withOpacity(0.6)),
          ),
          alignment: Alignment.center,
          child: Text('?',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: theme.primary)),
        ),
      ),
    );
  }
}
