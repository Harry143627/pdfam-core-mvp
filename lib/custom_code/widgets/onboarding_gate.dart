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
import '/custom_code/widgets/partner_offers_section.dart';
import '/custom_code/actions/demo_guard.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kPdfamOnboardingKey = 'pdfam_onboarding_seen';

/// Shows the full-screen welcome slides. Used on first launch and from
/// "View welcome slides" in the How it works sheet.
Future<void> showPdfamWelcomeSlides(BuildContext context) =>
    showPdfamWelcomeSlidesOn(Navigator.of(context, rootNavigator: true));

Future<void> showPdfamWelcomeSlidesOn(NavigatorState nav) async {
  await nav.push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const _PdfamWelcomeSlides(),
    ),
  );
}

/// Zero-size widget for DashboardPage: on the first run it shows the slides
/// once (shared_preferences key pdfam_onboarding_seen).
class OnboardingGate extends StatefulWidget {
  const OnboardingGate({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  @override
  void initState() {
    super.initState();
    if (!kDemoMode) _check();
  }

  Future<void> _check() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(kPdfamOnboardingKey) == true) return;
      if (await pitchIsDemoAccount()) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await showPdfamWelcomeSlides(context);
      await prefs.setBool(kPdfamOnboardingKey, true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _PdfamWelcomeSlides extends StatefulWidget {
  const _PdfamWelcomeSlides();

  @override
  State<_PdfamWelcomeSlides> createState() => _PdfamWelcomeSlidesState();
}

class _PdfamWelcomeSlidesState extends State<_PdfamWelcomeSlides> {
  final PageController _pc = PageController();
  int _page = 0;

  static const List<List<String>> _slides = [
    [
      'Welcome to PDFAM',
      'A private sanctuary for remembrance, healing and generational safety.',
    ],
    [
      'Support privately',
      'Send Love Tokens to any member by @handle. Their contact and bank details are never shown.',
    ],
    [
      'Protect your legacy',
      'Save cherished moments and documents in your private Vault and keep your beneficiaries ready for when your family needs support.',
    ],
  ];
  static const List<IconData> _icons = [
    Icons.spa,
    Icons.favorite,
    Icons.shield,
  ];

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kPdfamOnboardingKey, true);
    } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final last = _page == _slides.length - 1;
    return Scaffold(
      backgroundColor: theme.primaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text('Skip', style: _t(15, theme.secondaryText)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  return LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: box.maxHeight - 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: theme.primary.withOpacity(0.14),
                                border: Border.all(
                                    color: theme.primary.withOpacity(0.5)),
                              ),
                              child: Icon(_icons[i],
                                  color: theme.primary, size: 52),
                            ),
                            const SizedBox(height: 32),
                            Text(_slides[i][0],
                                textAlign: TextAlign.center,
                                style: _t(26, theme.primaryText,
                                    w: FontWeight.w700)),
                            const SizedBox(height: 14),
                            Text(_slides[i][1],
                                textAlign: TextAlign.center,
                                style: _t(16, theme.secondaryText)
                                    .copyWith(height: 1.5)),
                            if (i == _slides.length - 1) ...[
                              const SizedBox(height: 24),
                              const AdsPrefSwitch(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? theme.primary : theme.tertiary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: PdfamTapEffect(
                onTap: () {
                  if (last) {
                    _finish();
                  } else {
                    _pc.nextPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOut);
                  }
                },
                borderRadius: 16.0,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    color: theme.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(last ? 'Get started' : 'Next',
                      style:
                          _t(16, theme.primaryBackground, w: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
