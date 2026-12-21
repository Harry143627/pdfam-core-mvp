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
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';
import 'package:url_launcher/url_launcher.dart';

/// Love Token balance: total received, available / on the way to the bank,
/// and a payout setup prompt when payouts aren't active yet.
class LoveTokenBalanceCard extends StatefulWidget {
  const LoveTokenBalanceCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<LoveTokenBalanceCard> createState() => _LoveTokenBalanceCardState();
}

class _LoveTokenBalanceCardState extends State<LoveTokenBalanceCard>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _d;
  bool _loading = true;
  bool _error = false;
  bool _launched = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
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
      _load();
    }
  }

  Future<void> _load() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    if (pitchIsDemoSync()) return;
    if (mounted) setState(() => _loading = true);
    try {
      final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('getMyLoveTokenBalance')
          .call();
      final v = res.data;
      if (!mounted) return;
      setState(() {
        _d = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
        _error = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  Future<void> _setUp() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    setState(() => _message = null);
    try {
      final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('startPayoutSetup')
          .call();
      final url = (res.data is Map ? (res.data['url'] ?? '') : '').toString();
      if (url.isEmpty) throw 'No setup link was returned.';
      final ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) throw 'Could not open the setup page.';
      _launched = true;
    } on FirebaseFunctionsException catch (e) {
      if (mounted)
        setState(() => _message = e.message ?? 'Something went wrong.');
    } catch (e) {
      if (mounted) setState(() => _message = e.toString());
    }
  }

  int _n(String k) {
    final v = _d?[k];
    return v is num ? v.toInt() : 0;
  }

  String _money(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    if (FirebaseAuth.instance.currentUser == null || pitchIsDemoSync())
      return const SizedBox.shrink();
    final received = _n('receivedCents');
    final verified = _d?['verified'] == true;
    final hasAccount = _d?['hasAccount'] == true;
    Widget body;
    if (_loading && _d == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5)),
        ),
      );
    } else if (_error && _d == null) {
      body = Text('Couldn’t load your balance. Tap refresh to try again.',
          style: _t(13, theme.secondaryText));
    } else if (received == 0 && !hasAccount) {
      body = Text('No Love Tokens received yet.',
          style: _t(14, theme.secondaryText));
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Love Tokens received', style: _t(12, theme.secondaryText)),
          const SizedBox(height: 2),
          Text(_money(received),
              style: _t(28, theme.primary, w: FontWeight.w800)),
          const SizedBox(height: 8),
          if (verified) ...[
            Text(
                'Available ${_money(_n('availableCents'))} · On the way to your bank ${_money(_n('pendingCents'))}',
                style: _t(13, theme.primaryText)),
            const SizedBox(height: 4),
            Text('Payouts to your bank are automatic.',
                style: _t(12, theme.secondaryText)),
          ] else if (received > 0) ...[
            Text(
                'You’ve received ${_money(received)}. Set up payouts to receive it.',
                style: _t(13, theme.primaryText).copyWith(height: 1.4)),
            const SizedBox(height: 10),
            PdfamTapEffect(
              onTap: _setUp,
              borderRadius: 14.0,
              child: Container(
                width: double.infinity,
                height: 46,
                decoration: BoxDecoration(
                  color: theme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text('Set up payouts',
                    style: _t(15, theme.primaryBackground, w: FontWeight.w700)),
              ),
            ),
          ] else ...[
            Text('Finish setting up payouts to receive Love Tokens.',
                style: _t(13, theme.secondaryText)),
          ],
          if (_message != null) ...[
            const SizedBox(height: 8),
            Text(_message!, style: _t(12, const Color(0xFFFF6B6B))),
          ],
        ],
      );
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
          Row(
            children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Love Tokens',
                          style: _t(16, theme.primaryText, w: FontWeight.w700)),
                      Text(
                          'Send private financial support using only an @handle \u2014 no bank info shared',
                          style: _t(12, theme.secondaryText)),
                    ]),
              ),
              InkWell(
                onTap: _loading ? null : _load,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(Icons.refresh,
                          size: 20, color: theme.secondaryText),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          body,
        ],
      ),
    );
  }
}
