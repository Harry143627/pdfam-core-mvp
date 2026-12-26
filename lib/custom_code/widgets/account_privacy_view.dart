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
import '/custom_code/widgets/live_stream_view.dart';

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '/custom_code/actions/demo_guard.dart';
import '/custom_code/widgets/plan_comparison.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

/// Top of Account & Privacy: three switches, Manage Subscription, Export My Data.
class AccountPrivacyView extends StatefulWidget {
  const AccountPrivacyView({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<AccountPrivacyView> createState() => _AccountPrivacyViewState();
}

class _AccountPrivacyViewState extends State<AccountPrivacyView> {
  final _db = FirebaseFirestore.instance;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  bool _bio = false;
  bool _bioAvailable = !kIsWeb;
  bool _busy = false;
  StreamSubscription? _tierSub;
  String _tier = 'free';

  @override
  void initState() {
    super.initState();
    _loadBio();
    if (_uid.isNotEmpty) {
      _tierSub =
          _db.collection('accountTiers').doc(_uid).snapshots().listen((s) {
        if (mounted)
          setState(() => _tier = (s.data()?['tier'] ?? 'free').toString());
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _tierSub?.cancel();
    super.dispose();
  }

  Future<void> _loadBio() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (mounted)
        setState(() => _bio = p.getBool('pdfam_bio_lock_$_uid') == true);
    } catch (_) {}
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _setBio(bool on) async {
    if (kIsWeb) return;
    try {
      if (on) {
        final la = LocalAuthentication();
        if (!await la.isDeviceSupported()) {
          _snack('This device has no Face ID, fingerprint or passcode set up.');
          return;
        }
        final ok = await la.authenticate(
          localizedReason: 'Turn on Vault lock',
          options: const AuthenticationOptions(
              biometricOnly: false, stickyAuth: true),
        );
        if (!ok) return;
      }
      final p = await SharedPreferences.getInstance();
      await p.setBool('pdfam_bio_lock_$_uid', on);
      if (mounted) setState(() => _bio = on);
    } catch (_) {
      _snack('Vault lock is not available on this device.');
    }
  }

  Future<void> _manage() async {
    if (!pdfamHasPlus(_tier)) {
      context.pushNamed('ChooseYourPlanPage');
      return;
    }
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('createBillingPortalSession')
          .call();
      final url = (r.data is Map ? (r.data['url'] ?? '') : '').toString();
      if (url.isEmpty) throw 'none';
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on FirebaseFunctionsException catch (e) {
      _snack(e.message ?? 'Plan management is unavailable right now.');
    } catch (_) {
      _snack('Plan management is unavailable right now.');
    }
  }

  Future<void> _export() async {
    if (_busy) return;
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('exportMyData')
          .call();
      final url = (r.data is Map ? (r.data['url'] ?? '') : '').toString();
      if (url.isEmpty) throw 'none';
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on FirebaseFunctionsException catch (e) {
      _snack(e.message ?? 'Could not prepare your export.');
    } catch (_) {
      _snack('Could not prepare your export.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _switchRow(
      String label, String sub, bool value, ValueChanged<bool> onChanged,
      {bool enabled = true}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withOpacity(0.25)),
          gradient: pdfamCardGradient),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(sub, style: _t(12, _muted)),
          ]),
        ),
        Switch(
          value: value,
          activeColor: Color(0xFFF5F1E6),
          activeTrackColor: _gold,
          onChanged: enabled ? onChanged : null,
        ),
      ]),
    );
  }

  Widget _navRow(String label, String? trailing, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.25)),
            gradient: pdfamCardGradient),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w600))),
          if (trailing != null) Text(trailing, style: _t(12, _gold)),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, color: _muted, size: 20),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) return const SizedBox.shrink();
    final plus = pdfamHasPlus(_tier);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _db.collection('profileSettings').doc(_uid).snapshots(),
      builder: (context, s) {
        final d = s.data?.data() ?? {};
        Future<void> setFlag(String k, bool v) async {
          try {
            await _db
                .collection('profileSettings')
                .doc(_uid)
                .set({k: v}, SetOptions(merge: true));
          } catch (_) {
            _snack('Could not update this setting.');
          }
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _switchRow('Private Profile', 'Only approved followers see your page',
              d['is_private'] == true, (v) => setFlag('is_private', v)),
          _switchRow(
              'Legacy Circle Only View',
              'New reels and cards default to Legacy Circle',
              d['legacy_circle_only'] == true,
              (v) => setFlag('legacy_circle_only', v)),
          if (_bioAvailable)
            _switchRow(
                'Biometric Vault Lock',
                'Face ID, fingerprint or passcode to open your Vault',
                _bio,
                _setBio),
          _switchRow(
              'Allow Thank-You video calls',
              'People you sent a Love Token can ask to say thank you',
              d['allow_thank_you'] != false, (v) async {
            try {
              await pdfamCall('setThankYouAllowed', {'allow': v});
            } catch (e) {
              _snack(pdfamErr(e));
            }
          }),
          _navRow('Manage Subscription', plus ? 'Legacy+' : 'Free', _manage),
          _navRow(
              _busy ? 'Preparing your data' : 'Export My Data', null, _export),
        ]);
      },
    );
  }
}
