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
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Invisible: redeems an employer code typed at Sign Up once the user is signed in.
class PendingEmployerRedeem extends StatefulWidget {
  const PendingEmployerRedeem({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<PendingEmployerRedeem> createState() => _PendingEmployerRedeemState();
}

class _PendingEmployerRedeemState extends State<PendingEmployerRedeem> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _go());
  }

  Future<void> _go() async {
    final prefs = await SharedPreferences.getInstance();
    final code = (prefs.getString('pending_employer_code') ?? '').trim();
    if (code.isEmpty || FirebaseAuth.instance.currentUser == null) return;
    await prefs.remove('pending_employer_code');
    String msg;
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('redeemEmployerCode')
          .call(<String, dynamic>{'code': code});
      msg = 'Employer code applied.';
    } on FirebaseFunctionsException catch (e) {
      msg = e.message ?? 'Invalid or expired code';
    } catch (_) {
      msg = 'Invalid or expired code';
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
