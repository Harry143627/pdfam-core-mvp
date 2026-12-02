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

import '/custom_code/widgets/pitch_demo_listener.dart';
import '/custom_code/actions/demo_guard.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Get paid for Love Tokens": one simple payout setup flow (Stripe Connect).
/// Not set up -> 3 plain steps + "Set up payouts". In progress -> "Finish
/// setting up payouts". Ready -> "Payouts active · Bank linked" + "Update bank
/// details". All three buttons call the single callable startPayoutSetup.
class GetPaidCard extends StatefulWidget {
  const GetPaidCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<GetPaidCard> createState() => _GetPaidCardState();
}

class _GetPaidCardState extends State<GetPaidCard> with WidgetsBindingObserver {
  // loading | none | in_progress | ready | error
  String _state = 'loading';
  String? _message;
  bool _launched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed && _launched) {
      _launched = false;
      _refresh();
    }
  }

  Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  Future<void> _refresh() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('refreshPayoutStatus')
          .call();
      final d = _map(res.data);
      final has = d['has_account'] == true;
      final verified = d['verified'] == true;
      if (!mounted) return;
      setState(() {
        _state = !has ? 'none' : (verified ? 'ready' : 'in_progress');
        _message = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _state == 'loading' ? 'none' : _state;
      });
    }
  }

  Future<void> _start() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    setState(() => _message = null);
    try {
      final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('startPayoutSetup')
          .call();
      final d = _map(res.data);
      final url = (d['url'] ?? '').toString();
      if (url.isEmpty) throw 'No setup link was returned.';
      final ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) throw 'Could not open the setup page.';
      _launched = true;
      if (mounted) {
        setState(() {
          if (_state == 'none') _state = 'in_progress';
        });
      }
    } on FirebaseFunctionsException catch (e) {
      if (mounted)
        setState(() => _message = e.message ?? 'Something went wrong.');
    } catch (e) {
      if (mounted) setState(() => _message = e.toString());
    }
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Widget _gold(FlutterFlowTheme theme, String label, Future<void> Function() fn,
      {bool outlined = false}) {
    return PdfamTapEffect(
      onTap: fn,
      borderRadius: 14.0,
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : theme.primary,
          borderRadius: BorderRadius.circular(14),
          border:
              outlined ? Border.all(color: theme.primary, width: 1.5) : null,
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: _t(15, outlined ? theme.primary : theme.primaryBackground,
                w: FontWeight.w700)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    if (FirebaseAuth.instance.currentUser == null || pitchIsDemoSync())
      return const SizedBox.shrink();
    final children = <Widget>[];
    const green = Color(0xFF3DDC84);
    if (_state == 'ready') {
      children.addAll([
        Row(children: [
          const Icon(Icons.check_circle, color: green, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Payouts active · Bank linked',
                style: _t(16, green, w: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 6),
        Text('Love Tokens you receive are sent to your bank automatically.',
            style: _t(13, theme.secondaryText)),
        const SizedBox(height: 12),
        _gold(theme, 'Update bank details', _start, outlined: true),
      ]);
    } else if (_state == 'in_progress') {
      children.addAll([
        Text('Finish setting up payouts',
            style: _t(16, theme.primaryText, w: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
            'Your setup isn’t complete yet. Pick up where you left off to start receiving Love Tokens.',
            style: _t(13, theme.secondaryText).copyWith(height: 1.4)),
        const SizedBox(height: 12),
        _gold(theme, 'Finish setting up payouts', _start),
      ]);
    } else if (_state == 'loading') {
      children.add(const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5)),
        ),
      ));
    } else {
      children.addAll([
        Text(
            '1.  Tap Set up payouts\n2.  Confirm your details and link your bank with Stripe\n3.  Love Tokens arrive in your bank automatically',
            style: _t(13, theme.secondaryText).copyWith(height: 1.6)),
        const SizedBox(height: 12),
        _gold(theme, 'Set up payouts', _start),
      ]);
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.primary.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Get paid for Love Tokens',
              style: _t(17, theme.primaryText, w: FontWeight.w700)),
          const SizedBox(height: 10),
          ...children,
          if (_message != null) ...[
            const SizedBox(height: 10),
            Text(_message!, style: _t(12, const Color(0xFFFF6B6B))),
          ],
          const SizedBox(height: 10),
          Text(
              'Payments are processed by Stripe. PDFAM never sees your bank login.',
              style: _t(11, theme.secondaryText)),
        ],
      ),
    );
  }
}
