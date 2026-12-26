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

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

/// Swipeable visual tour of the main features, then the step-by-step guide.
class HowItWorksTourView extends StatefulWidget {
  const HowItWorksTourView({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<HowItWorksTourView> createState() => _HowItWorksTourViewState();
}

class _HowItWorksTourViewState extends State<HowItWorksTourView> {
  final _pc = PageController();
  int _i = 0;

  static const List<(IconData, String, String)> _cards = [
    (
      Icons.auto_stories_outlined,
      'Your Page',
      'A private family tribute page for memories, voice notes and favorite songs'
    ),
    (
      Icons.lock_outline,
      'Private Vault',
      'Photos, letters and voice notes only you can see'
    ),
    (
      Icons.favorite_border,
      'Love Tokens',
      'Send private support using only an @handle, no bank info shared'
    ),
    (
      Icons.shield_outlined,
      'Protection',
      'Beneficiaries, trusted people and help when you need it'
    ),
    (
      Icons.people_outline,
      'Personal & Memorial Pages',
      "Your Own Page: open anytime from Home → Preview My Legacy Page (or tap your profile photo). A Loved One's Memorial Page: create via Protect → Create a Memorial Page (or right at signup), verify with a Funeral Home Partner PIN or Death Certificate + ID, and find it anytime in Protect (Memorial: [Name]) or by searching its @handle."
    ),
    (
      Icons.groups_outlined,
      'Group Care Pools',
      'Start a private group chat in Messages to coordinate meals, rides, and support around a friend or family member. Anyone in the pool can send private Love Tokens directly to the recipient with zero public dollar totals, zero donor rankings, and no personal bank details shared.'
    ),
  ];

  static const List<(String, List<String>)> _guide = [
    (
      'Setting Up Your Own Page (Living Member)',
      [
        'Sign up with your name, email, and claim your personal @handle.',
        'Tap Preview My Legacy Page on Home (or tap your profile photo) to upload your photo, bio, Story Reels, and Pass-It-On cards.',
      ]
    ),
    (
      'Setting Up a Page for Someone Who Already Passed (Memorial Page)',
      [
        "Sign up as yourself first using your own real name, email, and password (never create a fake login in the deceased person's name).",
        'Go to Protect → Create a Memorial Page (or tap Honor a Loved One Who Passed right after signup).',
        "Choose their Memorial @handle & upload their photo: Enter your loved one's name and memorial @handle (for example, @lolajames), then tap the camera icon on their profile circle to upload their photo—plus add Story Reels and Pass-It-On memories the exact same way as a regular page.",
        'Complete verification to unlock payouts: Verify via your Funeral Home Partner PIN or upload the Certified Death Certificate + your Photo ID. Friends can send Love Tokens to the memorial @handle right away, and bank payouts unlock as soon as verification is approved.',
        "Where to find it anytime: Open Protect → Memorial: [Loved One's Name] anytime to edit their photo, approve visitor tributes in Pending Tributes, or share their @handle.",
      ]
    ),
  ];

  Widget _guidePage() => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.35)),
            gradient: pdfamCardGradient),
        child: ListView(padding: const EdgeInsets.all(20), children: [
          for (final (heading, steps) in _guide) ...[
            Text(heading,
                style: const TextStyle(
                    color: _gold, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (var n = 0; n < steps.length; n++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('${n + 1}. ${steps[n]}',
                    style: const TextStyle(
                        color: Color(0xFFF5F1E6), fontSize: 14, height: 1.45)),
              ),
            const SizedBox(height: 10),
          ],
        ]),
      );

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _close() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _cards.length; // the step-by-step guide
    return Column(children: [
      Expanded(
        child: PageView.builder(
          controller: _pc,
          itemCount: _cards.length + 1,
          onPageChanged: (v) => setState(() => _i = v),
          itemBuilder: (_, i) {
            if (i == _cards.length) return _guidePage();
            final c = _cards[i];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _gold.withOpacity(0.35)),
                    gradient: pdfamCardGradient),
                child: LayoutBuilder(
                  builder: (_, box) {
                    final small = box.maxHeight < 440;
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: small ? 72 : 120,
                                height: small ? 72 : 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _navy,
                                  border: Border.all(color: _gold, width: 1.5),
                                ),
                                child: Icon(c.$1,
                                    color: _gold, size: small ? 36 : 56),
                              ),
                              SizedBox(height: small ? 14 : 28),
                              Text(c.$2,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Color(0xFFF5F1E6),
                                      fontSize: small ? 20 : 24,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 12),
                              Text(c.$3,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: _muted,
                                      fontSize: small ? 14 : 16,
                                      height: small ? 1.35 : 1.45)),
                            ]),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var k = 0; k <= _cards.length; k++)
          Container(
            width: k == _i ? 22 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: k == _i ? _gold : Color(0x3DF5F1E6),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ]),
      const SizedBox(height: 16),
      SizedBox(
        height: 52,
        width: double.infinity,
        child: last
            ? Material(
                color: _gold,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _close,
                  child: const Center(
                    child: Text('Got it',
                        style: TextStyle(
                            color: _navy,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              )
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: _gold.withOpacity(0.6)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => _pc.nextPage(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut),
                child: const Text('Next', style: TextStyle(color: _gold)),
              ),
      ),
    ]);
  }
}
