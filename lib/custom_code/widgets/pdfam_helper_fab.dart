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
import '/custom_code/widgets/help_headset_button.dart';

/// Right-aligned top row holding the headset icon. Replaces the old floating
/// helper button: no overlay is created any more.
class PdfamHelperFab extends StatelessWidget {
  const PdfamHelperFab({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      child: Align(
        alignment: Alignment.centerRight,
        child: HelpHeadsetButton(),
      ),
    );
  }
}
