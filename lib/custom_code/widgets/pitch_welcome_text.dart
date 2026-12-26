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

import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';

/// "Welcome back," greeting. Looks identical for everyone; for demo accounts
/// a 2-second long-press opens the hidden "Reset demo?" dialog.
class PitchWelcomeText extends StatefulWidget {
  const PitchWelcomeText({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<PitchWelcomeText> createState() => _PitchWelcomeTextState();
}

class _PitchWelcomeTextState extends State<PitchWelcomeText> {
  Timer? _t;

  void _begin() {
    _t?.cancel();
    if (!pitchIsDemoSync()) return;
    _t = Timer(const Duration(seconds: 2), _ask);
  }

  void _cancel() {
    _t?.cancel();
    _t = null;
  }

  Future<void> _ask() async {
    if (!mounted) return;
    if (!await pitchIsDemoAccount()) return;
    if (!mounted) return;
    final nav = Navigator.of(context, rootNavigator: true);
    final go = GoRouter.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => PdfamDialog(
        backgroundColor: const Color(0xFF0C224A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reset demo?',
            style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFFF5F1E6))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFFB9C2D6))),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset',
                style:
                    TextStyle(color: kPitchGold, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final ok = await pitchReset();
    if (!ok) {
      final m = ScaffoldMessenger.maybeOf(nav.context);
      m?.showSnackBar(
          const SnackBar(content: Text('Reset failed. Try again.')));
      return;
    }
    go.goNamed('DashboardPage');
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => _begin(),
      onLongPressEnd: (_) => _cancel(),
      onLongPressCancel: _cancel,
      child: Text(
        'Welcome back,',
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          color: Color(0xFFB9C2D6),
        ),
      ),
    );
  }
}
