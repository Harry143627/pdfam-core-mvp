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

import 'package:google_fonts/google_fonts.dart';
import '/custom_code/widgets/sample_kit.dart';

/// Home top bar: gold fist-bump, PDFAM on one line, tagline under it.
class HomePortrait extends StatelessWidget {
  const HomePortrait({super.key, this.width, this.height});
  final double? width, height;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2, right: 8),
        child: Row(children: [
          Image.asset('assets/images/fist_gold.png',
              width: 40,
              height: 38,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const SizedBox(width: 0, height: 38)),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('PDFAM',
                        maxLines: 1,
                        softWrap: false,
                        style: GoogleFonts.playfairDisplay(
                            color: const Color(0xFFD4AF37),
                            fontSize: 24,
                            height: 1.1,
                            fontWeight: FontWeight.w700)),
                  ),
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text("Please Don't Forget About Me",
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                            color: Color(0xFFB9C2D6), fontSize: 10.5)),
                  ),
                ]),
          ),
        ]),
      );
}
