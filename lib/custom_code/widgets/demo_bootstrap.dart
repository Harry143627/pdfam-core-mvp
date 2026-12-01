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

import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '/custom_code/actions/demo_guard.dart';

/// Demo preview only (PDFAM_DEMO): shows the gold "Demo preview" banner on every
/// page (via the app's ScaffoldMessenger), signs in as the demo account and opens
/// Home. In normal builds it renders nothing and does nothing.
class DemoBootstrap extends StatefulWidget {
  const DemoBootstrap({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<DemoBootstrap> createState() => _DemoBootstrapState();
}

class _DemoBootstrapState extends State<DemoBootstrap> {
  static bool _bannerShown = false;

  @override
  void initState() {
    super.initState();
    if (kDemoMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  void _showBanner() {
    if (_bannerShown || !mounted) return;
    _bannerShown = true;
    ScaffoldMessenger.of(context).showMaterialBanner(
      MaterialBanner(
        backgroundColor: const Color(0xFFE5C185),
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        content: const Text(
          'Demo preview · Sign-ups and payments are disabled',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A0E29)),
        ),
        actions: const [SizedBox.shrink()],
      ),
    );
  }

  Future<void> _run() async {
    _showBanner();
    try {
      if (FirebaseAuth.instance.currentUser == null &&
          kDemoPassword.isNotEmpty) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: kDemoEmail, password: kDemoPassword);
      }
    } catch (_) {}
    if (!mounted) return;
    if (FirebaseAuth.instance.currentUser != null) {
      final path = GoRouter.of(context)
          .routeInformationProvider
          .value
          .uri
          .path
          .toLowerCase();
      if (path == '/' ||
          path.contains('login') ||
          path.contains('splash') ||
          path.contains('signup')) {
        context.goNamed('DashboardPage');
      }
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
