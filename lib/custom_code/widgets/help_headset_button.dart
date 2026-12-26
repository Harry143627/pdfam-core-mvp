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
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import '/flutter_flow/nav/nav.dart' show appNavigatorKey;
import '/custom_code/actions/demo_guard.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';

/// Opens the PDFAM Helper sheet (same sheet as before).
void _openPdfamHelper() {
  final ctx = appNavigatorKey.currentContext;
  if (ctx == null) return;
  showModalBottomSheet<void>(
    context: ctx,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _HelperSheet(),
  );
}

/// Headset icon for the top app bar of the five tabs. Opens the PDFAM Helper
/// sheet. 40x40 tap target, gold icon.
class HelpHeadsetButton extends StatelessWidget {
  const HelpHeadsetButton({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'PDFAM Helper',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          _openPdfamHelper();
        },
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.headset_mic_outlined,
              color: Color(0xFFD4AF37), size: 24),
        ),
      ),
    );
  }
}

class _HelperSheet extends StatelessWidget {
  const _HelperSheet();

  static const _gold = Color(0xFFD4AF37);

  Widget _row(
      BuildContext context, IconData icon, String label, VoidCallback onTap,
      {bool gold = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: gold ? _gold : _gold.withOpacity(0.25),
                width: gold ? 1.4 : 1),
            gradient: pdfamCardGradient),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: _gold.withOpacity(0.16), shape: BoxShape.circle),
            child: Icon(icon, color: _gold, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF5F1E6)))),
          const Icon(Icons.chevron_right, color: Color(0xFFB9C2D6), size: 20),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF060E1F),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Color(0x55D4AF37))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Expanded(
                    child: Text('Help & Support',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF5F1E6)))),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                        color: const Color(0xFF0C224A), shape: BoxShape.circle),
                    child: const Icon(Icons.close,
                        color: Color(0xB3F5F1E6), size: 18),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              const Text("We're here whenever you need a hand.",
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: Color(0xFFB9C2D6))),
              const SizedBox(height: 20),
              _row(context, Icons.menu_book_outlined, 'Quick App Guide', () {
                Navigator.of(context).pop();
                router.pushNamed('HowItWorksPage');
              }),
              _row(context, Icons.chat_bubble_outline, 'Message Support Team',
                  () async {
                Navigator.of(context).pop();
                try {
                  await launchUrl(
                      Uri.parse(
                          'mailto:pdfaminc@gmail.com?subject=PDFAM%20support'),
                      mode: LaunchMode.externalApplication);
                } catch (_) {}
              }),
              _row(context, Icons.phone_in_talk_outlined,
                  '24/7 Crisis & 988 Resources', () {
                Navigator.of(context).pop();
                final ctx = appNavigatorKey.currentContext;
                if (ctx == null) return;
                showModalBottomSheet<void>(
                  context: ctx,
                  useRootNavigator: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const _CrisisSheet(),
                );
              }, gold: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _CrisisSheet extends StatelessWidget {
  const _CrisisSheet();

  Widget _line(String title, String sub, String uri, String action) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x55D4AF37)),
          gradient: pdfamCardGradient),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFF5F1E6))),
          const SizedBox(height: 3),
          Text(sub,
              style: const TextStyle(
                  fontFamily: 'Inter', fontSize: 13, color: Color(0xFFB9C2D6))),
        ])),
        GestureDetector(
          onTap: () async {
            try {
              await launchUrl(Uri.parse(uri),
                  mode: LaunchMode.externalApplication);
            } catch (_) {}
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
                color: const Color(0xFFD4AF37),
                borderRadius: BorderRadius.circular(12)),
            child: Text(action,
                style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF060E1F))),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF060E1F),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Color(0x55D4AF37))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('24/7 Crisis & 988 Resources',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF5F1E6))),
              const SizedBox(height: 6),
              const Text(
                  'You are not alone. Free, confidential and always open.',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: Color(0xFFB9C2D6))),
              const SizedBox(height: 18),
              _line('988 Suicide & Crisis Lifeline',
                  'Call or text 988, any time', 'tel:988', 'Call 988'),
              _line('Crisis Text Line', 'Text HOME to 741741',
                  'sms:741741?body=HOME', 'Text'),
              _line('Emergency', 'If you are in danger, call 911', 'tel:911',
                  'Call 911'),
            ],
          ),
        ),
      ),
    );
  }
}
