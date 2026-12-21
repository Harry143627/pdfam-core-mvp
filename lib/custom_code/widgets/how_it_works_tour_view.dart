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

const Color _gold = Color(0xFFE5C185);
const Color _navy = Color(0xFF0B1030);
const Color _card = Color(0xFF161D45);
const Color _muted = Color(0xFFA0A5C2);

/// Swipeable 4-card visual tour: Your Page, Private Vault, Love Tokens, Protection.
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
  ];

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
    final last = _i == _cards.length - 1;
    return Column(children: [
      Expanded(
        child: PageView.builder(
          controller: _pc,
          itemCount: _cards.length,
          onPageChanged: (v) => setState(() => _i = v),
          itemBuilder: (_, i) {
            final c = _cards[i];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold.withOpacity(0.35)),
                ),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _navy,
                          border: Border.all(color: _gold, width: 1.5),
                        ),
                        child: Icon(c.$1, color: _gold, size: 56),
                      ),
                      const SizedBox(height: 28),
                      Text(c.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      Text(c.$3,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: _muted, fontSize: 16, height: 1.45)),
                    ]),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var k = 0; k < _cards.length; k++)
          Container(
            width: k == _i ? 22 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: k == _i ? _gold : Colors.white24,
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
