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

/// Compile-time demo flag: flutter build web --dart-define=PDFAM_DEMO=true
const bool kDemoMode = bool.fromEnvironment('PDFAM_DEMO');

/// Demo sign-in password, passed with --dart-define=PDFAM_DEMO_PW=... (never in code).
const String kDemoPassword = String.fromEnvironment('PDFAM_DEMO_PW');
const String kDemoEmail = 'demo@pdfam.app';

void pdfamDemoSnack() {
  final ctx = appNavigatorKey.currentContext;
  if (ctx == null) return;
  final m = ScaffoldMessenger.of(ctx);
  m.hideCurrentSnackBar();
  m.showSnackBar(const SnackBar(
    content: Text('Disabled in the demo preview. Download the app to try it.'),
    duration: Duration(milliseconds: 2500),
  ));
}

/// Action: returns true (and shows the demo snackbar) when running the demo
/// preview, so the caller can stop. Always false in normal builds.
Future<bool> demoGuard() async {
  if (!kDemoMode) return false;
  pdfamDemoSnack();
  return true;
}
