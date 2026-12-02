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

import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import '/flutter_flow/nav/nav.dart' show appNavigatorKey;
import '/custom_code/actions/demo_guard.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';

/// Zero-size host that floats a round gold "PDFAM Helper" button above the
/// bottom nav bar (via the root overlay) for as long as its page is the
/// visible route. Place ONLY on Home, Sounds, Vault, Protection and Profile.
class PdfamHelperFab extends StatefulWidget {
  const PdfamHelperFab({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<PdfamHelperFab> createState() => _PdfamHelperFabState();
}

OverlayEntry? _pdfamFabEntry;

class _PdfamHelperFabState extends State<PdfamHelperFab> {
  OverlayEntry? _mine;
  ModalRoute<dynamic>? _route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _attach());
  }

  void _attach() {
    if (!mounted) return;
    final overlay = appNavigatorKey.currentState?.overlay;
    if (overlay == null) return;
    _route = ModalRoute.of(context);
    try {
      _pdfamFabEntry?.remove();
    } catch (_) {}
    final route = _route;
    final entry = OverlayEntry(
      builder: (ctx) {
        final mq = MediaQuery.of(ctx);
        const btn = _HelperButton();
        return Positioned(
          right: 16,
          bottom: mq.padding.bottom + 56 + 16,
          // Hide while another route (page, dialog, sheet) is on top.
          child: route == null ? btn : _FabGate(route: route, child: btn),
        );
      },
    );
    _mine = entry;
    _pdfamFabEntry = entry;
    overlay.insert(entry);
  }

  @override
  void dispose() {
    try {
      _mine?.remove();
    } catch (_) {}
    if (identical(_pdfamFabEntry, _mine)) _pdfamFabEntry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _FabGate extends StatefulWidget {
  const _FabGate({required this.route, required this.child});
  final ModalRoute<dynamic> route;
  final Widget child;

  @override
  State<_FabGate> createState() => _FabGateState();
}

class _FabGateState extends State<_FabGate> {
  Timer? _t;
  bool _show = true;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 120), (_) {
      final v = widget.route.isCurrent;
      if (v != _show && mounted) setState(() => _show = v);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _show ? widget.child : const SizedBox.shrink();
}

class _HelperButton extends StatelessWidget {
  const _HelperButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: PdfamTapEffect(
        borderRadius: 28.0,
        haptic: 'light',
        onTap: () {
          final ctx = appNavigatorKey.currentContext;
          if (ctx == null) return;
          showModalBottomSheet<void>(
            context: ctx,
            isScrollControlled: true,
            useRootNavigator: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const _HelperSheet(),
          );
        },
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFF3D9A4), Color(0xFFE5C185)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4)),
            ],
          ),
          child: const Icon(Icons.support_agent,
              color: Color(0xFF0A0E29), size: 28),
        ),
      ),
    );
  }
}

class _HelpItem {
  const _HelpItem(this.q, this.a, this.route, {this.tab = false});
  final String q;
  final String a;
  final String route;
  final bool tab; // true: bottom-nav tab (goNamed); false: pushed page
}

const List<_HelpItem> _kHelp = [
  _HelpItem(
      'How do I send a Love Token?',
      "Tap Send Love on Home, type the person's @handle and tap Find. Pick an amount and tap Send Love. That's it, no setup needed.",
      'DashboardPage',
      tab: true),
  _HelpItem(
      'How do I add my beneficiaries?',
      'Open Profile and find My Beneficiaries. Tap Add, search their @handle or enter their name and relationship. Only you can see this list.',
      'ProfilePage'),
  _HelpItem(
      'How does a family receive a payout?',
      'Open Profile and tap Set up payouts on the Get paid card. Confirm your details and link your bank securely with Stripe. Love Tokens then go to your bank automatically.',
      'ProfilePage'),
  _HelpItem(
      'Where do I see my balance?',
      "Your Love Token balance is on Home under Send Love and on your Profile. It shows what you've received, what's available and what's on the way to your bank.",
      'DashboardPage',
      tab: true),
  _HelpItem(
      'How do I save Cherished Moments and files?',
      'Tap + under Cherished Moments on Home to add a photo, or open Vault to add photos and documents. Everything is private and backed up to your account.',
      'VaultPage',
      tab: true),
  _HelpItem(
      'How do Round-Ups work?',
      'Link a bank or card in Round-Ups, then tap Sync. We round each purchase up to the next dollar and add the change to your savings.',
      'RoundUpPage'),
  _HelpItem(
      'I need urgent help',
      'If you are in danger call 911. For emotional crisis call or text 988. For other help use Request help in Protection.',
      'ProtectionHubPage',
      tab: true),
];

class _HelperSheet extends StatelessWidget {
  const _HelperSheet();

  void _go(BuildContext context, _HelpItem it) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    if (it.route == 'DashboardPage') {
      pitchGoHome(router);
    } else if (it.tab) {
      router.goNamed(it.route);
    } else {
      router.pushNamed(it.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    const gold = Color(0xFFE5C185);
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: const BoxDecoration(
        color: Color(0xFF1A1F42),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('PDFAM Helper',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    const SizedBox(height: 2),
                    Text('Quick answers to get you where you need to go',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            color: theme.secondaryText)),
                  ],
                ),
              ),
            ),
            Flexible(
              child: Theme(
                data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                    splashColor: Colors.transparent),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  children: [
                    for (final it in _kHelp)
                      ExpansionTile(
                        iconColor: gold,
                        collapsedIconColor: gold,
                        tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                        title: Text(it.q,
                            style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(it.a,
                              style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  height: 1.45,
                                  color: theme.secondaryText)),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => _go(context, it),
                            child: Container(
                              height: 44,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 22),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [
                                  Color(0xFFF3D9A4),
                                  Color(0xFFE5C185)
                                ]),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: const Text('Take me there',
                                  style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0A0E29))),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Still need help?',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            color: theme.secondaryText)),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (kDemoMode) {
                        pdfamDemoSnack();
                        return;
                      }
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      router.pushNamed('ProfilePage');
                    },
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: gold, width: 1.4),
                      ),
                      alignment: Alignment.center,
                      child: const Text('Contact Support',
                          style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: gold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
