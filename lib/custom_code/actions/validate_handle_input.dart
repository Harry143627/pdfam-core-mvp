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

import '/flutter_flow/nav/nav.dart' show appNavigatorKey;

/// Returns true when [handle] is a valid @handle (3-20 chars: lowercase
/// letters, numbers, underscore, period; no spaces). Otherwise shows a
/// snackbar and returns false.
Future<bool> validateHandleInput(String? handle) async {
  var h = (handle ?? '').trim().toLowerCase();
  if (h.startsWith('@')) h = h.substring(1);
  final ok = RegExp(r'^[a-z0-9_.]{3,20}$').hasMatch(h);
  if (!ok) {
    final ctx = appNavigatorKey.currentContext;
    if (ctx != null) {
      final m = ScaffoldMessenger.of(ctx);
      m.hideCurrentSnackBar();
      m.showSnackBar(const SnackBar(
          content: Text(
              'Handles use 3-20 lowercase letters, numbers, underscores or periods, with no spaces.')));
    }
  }
  return ok;
}
