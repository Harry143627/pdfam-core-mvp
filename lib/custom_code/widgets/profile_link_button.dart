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
import 'package:go_router/go_router.dart';

/// "View profile" button shown under a found @handle on Send Love.
class ProfileLinkButton extends StatelessWidget {
  const ProfileLinkButton(
      {super.key, this.width, this.height, this.uid, this.handle});

  final double? width;
  final double? height;
  final String? uid;
  final String? handle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context
          .pushNamed('PublicProfilePage', queryParameters: <String, String>{
        'targetUid': uid ?? '',
        'targetHandle': handle ?? '',
      }),
      child: Container(
        height: 44,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD4AF37)),
        ),
        child: const Text('View profile',
            style: TextStyle(
                fontFamily: 'Inter',
                color: Color(0xFFD4AF37),
                fontWeight: FontWeight.w700,
                fontSize: 14)),
      ),
    );
  }
}
