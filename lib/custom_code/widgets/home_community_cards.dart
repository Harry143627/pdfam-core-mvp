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
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

const List<(String, String)> _pills = [
  ('family_stories', 'Family Stories'),
  ('grief_healing', 'Grief & Healing'),
  ('legacy_planning', 'Legacy Planning'),
  ('faith_calm', 'Faith & Calm'),
];

/// Home: Daily Peace Check-In card and Community Topics card.
class HomeCommunityCards extends StatefulWidget {
  const HomeCommunityCards({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<HomeCommunityCards> createState() => _HomeCommunityCardsState();
}

class _HomeCommunityCardsState extends State<HomeCommunityCards> {
  bool _done = false;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('getPeaceStreak')
          .call(<String, dynamic>{
        'offsetMin': DateTime.now().timeZoneOffset.inMinutes
      });
      final d = Map<String, dynamic>.from(r.data as Map);
      if (mounted) {
        setState(() {
          _done = d['checkedToday'] == true;
          _streak = (d['streak'] as num?)?.toInt() ?? 0;
        });
      }
    } catch (_) {}
  }

  BoxDecoration get _box => BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _gold.withOpacity(0.7), width: 1),
      gradient: pdfamCardGradient);

  @override
  Widget build(BuildContext context) {
    final sub =
        _done ? 'Checked in · $_streak-day streak' : 'Check in for today';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(children: [
        Semantics(
          button: true,
          label: 'Daily Peace Check-In. $sub',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              await context.pushNamed('CheckInPage');
              if (mounted) _load();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: _box,
              child: Row(children: [
                Icon(_done ? Icons.check_circle_outline : Icons.spa_outlined,
                    color: _gold, size: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Daily Peace Check-In',
                            style: TextStyle(
                                color: Color(0xFFF5F1E6),
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(sub,
                            style:
                                const TextStyle(color: _muted, fontSize: 13)),
                      ]),
                ),
                const Icon(Icons.chevron_right, color: _gold),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _box,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            InkWell(
              onTap: () => context.pushNamed('CommunityTopicsPage'),
              child: Row(children: [
                const Icon(Icons.forum_outlined, color: _gold, size: 24),
                const SizedBox(width: 14),
                const Expanded(
                    child: Text('Community Topics',
                        style: TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontSize: 16,
                            fontWeight: FontWeight.w700))),
                const Icon(Icons.chevron_right, color: _gold),
              ]),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in _pills)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.pushNamed('CommunityTopicsPage',
                      queryParameters: {'topic': t.$1}),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _gold.withOpacity(0.45)),
                    ),
                    child: Text(t.$2,
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
            ]),
          ]),
        ),
      ]),
    );
  }
}
