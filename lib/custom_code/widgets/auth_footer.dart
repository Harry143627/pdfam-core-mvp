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

import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _soft = Color(0xFFD9BE8F);

const String _kTerms = 'https://pdfam-e9erit.web.app/terms.html';
const String _kPrivacy = 'https://pdfam-e9erit.web.app/privacy.html';
const String _kSponsors = 'https://pdfam-e9erit.web.app/sponsors.html';

/// Sign-in / create-account footer: agreement line, footer links, copyright.
class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key, this.width, this.height});
  final double? width, height;

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _link(String t, VoidCallback onTap, {double size = 12}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(t,
              style: TextStyle(
                  color: _soft,
                  fontSize: size,
                  decoration: TextDecoration.underline,
                  decorationColor: _soft.withOpacity(0.6))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final plain = TextStyle(color: _soft.withOpacity(0.85), fontSize: 12);
    return SizedBox(
        width: double.infinity,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              runAlignment: WrapAlignment.center,
              children: [
                Text('By continuing, you agree to our ', style: plain),
                _link('Terms of Service', () => _open(_kTerms)),
                Text(' and ', style: plain),
                _link('Privacy Policy', () => _open(_kPrivacy)),
                Text('.', style: plain),
              ]),
          const SizedBox(height: 8),
          Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                _link('Advertise', () => _open(_kSponsors)),
                Text('·', style: plain),
                _link(
                    'Help Center',
                    () => _open(
                        'mailto:pdfaminc@gmail.com?subject=PDFAM%20help')),
                Text('·', style: plain),
                _link('How PDFAM Works',
                    () => context.pushNamed('HowItWorksPage')),
              ]),
          const SizedBox(height: 6),
          Text('© 2026 PDFAM Inc. · Philadelphia, PA',
              textAlign: TextAlign.center,
              style: TextStyle(color: _soft.withOpacity(0.7), fontSize: 11)),
          const SizedBox(height: 12),
        ]));
  }
}
