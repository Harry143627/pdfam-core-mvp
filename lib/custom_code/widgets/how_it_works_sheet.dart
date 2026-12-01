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

import '/custom_code/widgets/onboarding_gate.dart';

/// Bottom-sheet content: short how-to for every part of PDFAM.
class HowItWorksSheet extends StatelessWidget {
  const HowItWorksSheet({super.key});

  static const List<List<String>> _items = [
    [
      'How to send a Love Token',
      'Tap Send Love, enter the member\'s @handle, choose an amount, then pay securely with Stripe. You don\'t need Financial Activation to send.',
    ],
    [
      'How to receive Love Tokens',
      'Open Profile and tap Set up payouts. Confirm your details and link your bank with Stripe. Love Tokens then arrive in your bank automatically.',
    ],
    [
      'Cherished Moments and Vault',
      'Save photos to Cherished Moments on the Sanctuary screen and photos or documents in your Private Vault. Only you can see them.',
    ],
    [
      'Healing Sounds and Connect Your Music',
      'Play healing music and mix calming sounds. Use Connect Your Music to open your own Apple Music, Spotify or YouTube.',
    ],
    [
      'Round-Ups with Plaid',
      'Link a bank or card with Plaid and round up everyday purchases into savings. PDFAM never sees your bank login.',
    ],
    [
      'Crisis Intercept',
      'For urgent help from the PDFAM team. In an emergency, call 911 or 988.',
    ],
  ];

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.tertiary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('How PDFAM works',
                style: _t(22, theme.primaryText, w: FontWeight.w700)),
            const SizedBox(height: 14),
            for (final it in _items)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.secondaryBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(it[0],
                        style: _t(15, theme.primary, w: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(it[1],
                        style:
                            _t(13, theme.secondaryText).copyWith(height: 1.45)),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            PdfamTapEffect(
              onTap: () async {
                final nav = Navigator.of(context, rootNavigator: true);
                nav.pop();
                await showPdfamWelcomeSlidesOn(nav);
              },
              borderRadius: 14.0,
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: theme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text('View welcome slides',
                    style: _t(15, theme.primaryBackground, w: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 16),
            const ContactSupportCard(),
          ],
        );
      },
    );
  }
}
