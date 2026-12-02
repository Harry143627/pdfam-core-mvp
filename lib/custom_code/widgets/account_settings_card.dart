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

import '/custom_code/actions/demo_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '/custom_code/widgets/partner_offers_section.dart';

/// Profile/Settings extras (Apple requirements): copy/share @handle, privacy
/// policy, terms, and in-app account deletion.
class AccountSettingsCard extends StatefulWidget {
  const AccountSettingsCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<AccountSettingsCard> createState() => _AccountSettingsCardState();
}

class _AccountSettingsCardState extends State<AccountSettingsCard> {
  static const String _privacy = 'https://pdfam-e9erit.web.app/privacy.html';
  static const String _terms = 'https://pdfam-e9erit.web.app/terms.html';
  String _handle = '';
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _loadHandle();
  }

  Future<void> _loadHandle() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final u =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final h = (u.data()?['user_handle'] ?? '').toString().trim();
      if (mounted) setState(() => _handle = h.replaceFirst(RegExp(r'^@+'), ''));
    } catch (_) {}
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  void _snack(String m) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _copy() async {
    if (_handle.isEmpty) {
      _snack('Set your @handle first.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: '@$_handle'));
    _snack('Copied');
  }

  Future<void> _share() async {
    if (_handle.isEmpty) {
      _snack('Set your @handle first.');
      return;
    }
    await Share.share('Support me on PDFAM: @$_handle');
  }

  Future<void> _web(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
  }

  Future<void> _delete() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
            "This permanently deletes your account, photos, vault files and bank links. Love Token records are kept for legal reasons. This can't be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('deleteMyAccount')
          .call();
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
      if (mounted) context.goNamed('LoginPage');
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        setState(() => _deleting = false);
        _snack(e.message ?? 'Could not delete your account. Please try again.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        _snack('Could not delete your account. Please try again.');
      }
    }
  }

  Widget _row(
      FlutterFlowTheme theme, IconData icon, String label, VoidCallback onTap) {
    return PdfamTapEffect(
      onTap: onTap,
      borderRadius: 14.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: theme.primary, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: _t(15, theme.primaryText, w: FontWeight.w500)),
            ),
            Icon(Icons.chevron_right, color: theme.secondaryText, size: 22),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final divider = Divider(height: 1, color: Colors.white.withOpacity(0.06));
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 4),
              child: Text('Privacy & Preferences',
                  style: _t(16, theme.primaryText, w: FontWeight.w700)),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: const AdsPrefSwitch(),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              children: [
                _row(theme, Icons.copy, 'Copy @handle', _copy),
                divider,
                _row(theme, Icons.ios_share, 'Share @handle', _share),
                divider,
                _row(theme, Icons.policy_outlined, 'Privacy Policy',
                    () => _web(_privacy)),
                divider,
                _row(theme, Icons.description_outlined, 'Terms of Service',
                    () => _web(_terms)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PdfamTapEffect(
            onTap: _deleting ? null : _delete,
            borderRadius: 16.0,
            haptic: 'medium',
            child: Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.redAccent, width: 1.5),
              ),
              alignment: Alignment.center,
              child: _deleting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.redAccent))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.delete_forever,
                            color: Colors.redAccent, size: 20),
                        const SizedBox(width: 8),
                        Text('Delete Account',
                            style:
                                _t(15, Colors.redAccent, w: FontWeight.w700)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
