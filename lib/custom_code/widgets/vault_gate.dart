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

import '/custom_code/widgets/sample_kit.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/custom_code/widgets/vault_photos_grid.dart';

/// Wraps the Vault content. When Biometric Vault Lock is on (set in Account &
/// Privacy) the content stays hidden until Face ID / fingerprint / device
/// passcode succeeds. Skipped on web and on devices that cannot authenticate.
class VaultGate extends StatefulWidget {
  const VaultGate({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<VaultGate> createState() => _VaultGateState();
}

class _VaultGateState extends State<VaultGate> {
  bool _checked = false;
  bool _open = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (kIsWeb) return _unlock();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final p = await SharedPreferences.getInstance();
      if (uid.isEmpty || p.getBool('pdfam_bio_lock_$uid') != true)
        return _unlock();
    } catch (_) {
      return _unlock();
    }
    if (mounted) setState(() => _checked = true);
    await _auth();
  }

  void _unlock() {
    if (mounted)
      setState(() {
        _checked = true;
        _open = true;
      });
  }

  Future<void> _auth() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final la = LocalAuthentication();
      if (!await la.isDeviceSupported()) return _unlock();
      final ok = await la.authenticate(
        localizedReason: 'Unlock your private Vault',
        options:
            const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
      );
      if (ok) _unlock();
    } catch (_) {
      // Unsupported or misconfigured device: never lock people out of their own files.
      _unlock();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) return const SizedBox(height: 120);
    if (_open) return const VaultPhotosGrid();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x55D4AF37)),
          gradient: pdfamCardGradient),
      child: Column(children: [
        const Icon(Icons.lock_outline, color: Color(0xFFD4AF37), size: 38),
        const SizedBox(height: 12),
        const Text('Your Vault is locked',
            style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFFF5F1E6))),
        const SizedBox(height: 6),
        const Text('Use Face ID, your fingerprint or your passcode to open it.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Inter', fontSize: 13, color: Color(0xFFB9C2D6))),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _auth,
          child: Container(
            height: 46,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: const Color(0xFFD4AF37),
                borderRadius: BorderRadius.circular(14)),
            child: const Text('Unlock Vault',
                style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF060E1F))),
          ),
        ),
      ]),
    );
  }
}
