// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:firebase_auth/firebase_auth.dart';

Future<String> sendPasswordReset(String? email) async {
  final e = (email ?? '').trim();
  if (e.isEmpty) return 'Enter your email first.';
  try {
    await FirebaseAuth.instance.sendPasswordResetEmail(email: e);
    return '';
  } on FirebaseAuthException catch (err) {
    if (err.code == 'invalid-email') return 'That email address looks invalid.';
    return 'Could not send the reset link. Please try again.';
  } catch (_) {
    return 'Could not send the reset link. Please try again.';
  }
}
