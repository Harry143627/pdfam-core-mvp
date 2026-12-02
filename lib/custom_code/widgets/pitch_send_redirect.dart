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

import 'package:go_router/go_router.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';

/// Zero-size guard for SendLoveTokenPage. Demo accounts never reach real
/// Stripe checkout: they are sent Home and the Send Love field is focused.
/// Real users: does nothing.
class PitchSendRedirect extends StatefulWidget {
  const PitchSendRedirect({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<PitchSendRedirect> createState() => _PitchSendRedirectState();
}

class _PitchSendRedirectState extends State<PitchSendRedirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    if (!mounted) return;
    final pitch = pitchIsDemoSync() || await pitchIsDemoAccount();
    if (!pitch || !mounted) return;
    pitchFocusSendPending = true;
    pitchGoHome(GoRouter.of(context));
    pitchFocusSendTick.value++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
