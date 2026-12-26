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
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '/custom_code/widgets/plan_comparison.dart';

/// Account Settings: private profile switch, bio, follows, Legacy+ and employer code.
class PrivacyAccountPanel extends StatefulWidget {
  const PrivacyAccountPanel({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<PrivacyAccountPanel> createState() => _PrivacyAccountPanelState();
}

class _PrivacyAccountPanelState extends State<PrivacyAccountPanel> {
  static const _gold = Color(0xFFD4AF37);
  static const _card = Color(0xFF0C224A);
  static const _muted = Color(0xFFB9C2D6);
  final _db = FirebaseFirestore.instance;
  final _bio = TextEditingController();
  final _code = TextEditingController();
  bool _isAdmin = false;
  bool _bioLoaded = false;
  bool _busyBio = false;

  bool _busyCode = false;
  String _codeMsg = '';
  bool _codeOk = false;

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _bio.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await _db.collection('profileDetails').doc(_me).get();
      _bio.text = (d.data()?['bio'] ?? '').toString();
    } catch (_) {}
    try {
      final u = await _db.collection('users').doc(_me).get();
      _isAdmin = u.data()?['is_admin'] == true;
    } catch (_) {}
    if (mounted) setState(() => _bioLoaded = true);
  }

  TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
      TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _box(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
            gradient: pdfamCardGradient),
        child: child,
      );

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _muted),
        filled: true,
        fillColor: const Color(0xFF060E1F),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
      );

  Future<void> _saveBio() async {
    setState(() => _busyBio = true);
    try {
      await _db.collection('profileDetails').doc(_me).set(
          <String, dynamic>{'bio': _bio.text.trim()}, SetOptions(merge: true));
      _snack('Bio saved');
    } catch (_) {
      _snack('Could not save your bio.');
    }
    if (mounted) setState(() => _busyBio = false);
  }

  Future<void> _redeem() async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _busyCode = true;
      _codeMsg = '';
    });
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('redeemEmployerCode')
          .call(<String, dynamic>{'code': code});
      _codeOk = true;
      _codeMsg = 'Employer code applied.';
      _code.clear();
    } on FirebaseFunctionsException catch (e) {
      _codeOk = false;
      _codeMsg = e.message ?? 'Invalid or expired code';
    } catch (_) {
      _codeOk = false;
      _codeMsg = 'Invalid or expired code';
    }
    if (mounted) setState(() => _busyCode = false);
  }

  Widget _link(IconData icon, String label, String route) => GestureDetector(
        onTap: () => context.pushNamed(route),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Icon(icon, color: _gold, size: 22),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w500))),
            const Icon(Icons.chevron_right, color: _muted),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Bio
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Bio', style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w600)),
        const SizedBox(height: 10),
        TextField(
          controller: _bio,
          enabled: _bioLoaded,
          maxLines: 4,
          maxLength: 300,
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          decoration: _dec('Tell people about you'),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: _goldBtn(
              _busyBio ? 'Saving...' : 'Save bio', _busyBio ? null : _saveBio),
        ),
      ])),
      // Follows
      _box(Column(children: [
        _link(Icons.person_add_alt_1, 'Follow requests, Followers & Following',
            'FollowsPage'),
        if (_isAdmin)
          _link(Icons.admin_panel_settings_outlined,
              'Admin: tiers, codes & memorial mode', 'AdminTierPage'),
      ])),
      // Employer code
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Enter employer code',
            style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w600)),
        const SizedBox(height: 10),
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          decoration: _dec('Employer code'),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: Text(_codeMsg,
                  style:
                      _t(13, _codeOk ? Colors.greenAccent : Colors.redAccent))),
          _goldBtn(_busyCode ? '...' : 'Redeem', _busyCode ? null : _redeem),
        ]),
      ])),
    ]);
  }

  Widget _goldBtn(String label, VoidCallback? onTap, {bool wide = false}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: _gold, borderRadius: BorderRadius.circular(14)),
          child: Text(label,
              style: _t(14, const Color(0xFF060E1F), w: FontWeight.w800)),
        ),
      );
}
