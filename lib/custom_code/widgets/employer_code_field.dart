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
import 'package:shared_preferences/shared_preferences.dart';

/// Optional employer code field for Sign Up. The code is redeemed right after
/// the account is created (see PendingEmployerRedeem).
class EmployerCodeField extends StatelessWidget {
  const EmployerCodeField({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      textCapitalization: TextCapitalization.characters,
      style: const TextStyle(color: Color(0xFFF5F1E6), fontFamily: 'Inter'),
      onChanged: (v) async {
        final p = await SharedPreferences.getInstance();
        await p.setString('pending_employer_code', v.trim().toUpperCase());
      },
      decoration: InputDecoration(
        labelText: 'Employer code (optional)',
        labelStyle: const TextStyle(color: Color(0xFFB9C2D6)),
        prefixIcon: const Icon(Icons.business_center_outlined,
            color: Color(0xFFB9C2D6)),
        filled: true,
        fillColor: const Color(0xFF0C224A),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
      ),
    );
  }
}
