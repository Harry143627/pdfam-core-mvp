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

/// Home top bar: PDFAM wordmark in gold on the left.
class HomePortrait extends StatelessWidget {
  const HomePortrait({super.key, this.width, this.height});
  final double? width, height;

  @override
  Widget build(BuildContext context) => const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(left: 4),
        child: Text('PDFAM',
            style: TextStyle(
                fontFamily: 'Inter',
                color: Color(0xffE5C185),
                fontSize: 24,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700)),
      ));
}
