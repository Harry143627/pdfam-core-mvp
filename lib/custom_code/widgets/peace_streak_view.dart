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
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

const Map<String, (String, IconData)> _moodInfo = {
  'peaceful': ('Peaceful', Icons.spa_outlined),
  'grateful': ('Grateful', Icons.favorite_border),
  'reflective': ('Reflective', Icons.wb_twilight),
  'heavy': ('Heavy', Icons.cloud_outlined),
};

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _prettyDay(String day) {
  final p = day.split('-');
  if (p.length != 3) return day;
  final d = DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  return '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';
}

Future<Map<String, dynamic>> _fetchStreak({bool history = false}) async {
  final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
      .httpsCallable('getPeaceStreak')
      .call(<String, dynamic>{
    'offsetMin': DateTime.now().timeZoneOffset.inMinutes,
    'history': history,
  });
  return Map<String, dynamic>.from(r.data as Map);
}

/// Peace Streak: gold ring with the current streak, this week's checks, private history.
class PeaceStreakView extends StatefulWidget {
  const PeaceStreakView({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<PeaceStreakView> createState() => _PeaceStreakViewState();
}

class _PeaceStreakViewState extends State<PeaceStreakView> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      _data = await _fetchStreak();
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  Widget _ring(int n) => Container(
        width: 176,
        height: 176,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _card,
          border: Border.all(color: _gold, width: 3),
          boxShadow: [
            BoxShadow(color: _gold.withOpacity(0.25), blurRadius: 28),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.local_fire_department, color: _gold, size: 30),
            Text('$n',
                style: const TextStyle(
                    color: Color(0xFFF5F1E6),
                    fontSize: 52,
                    height: 1.05,
                    fontWeight: FontWeight.w700)),
            const Text('Days',
                style: TextStyle(
                    color: _gold, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _week(List week) {
    const letters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          Column(children: [
            Text(letters[i],
                style: TextStyle(
                    color: (i < week.length && week[i]['today'] == true)
                        ? _gold
                        : _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (i < week.length && week[i]['checked'] == true)
                    ? _gold
                    : Colors.transparent,
                border: Border.all(
                    color: (i < week.length && week[i]['checked'] == true)
                        ? _gold
                        : Color(0xFFF5F1E6).withOpacity(0.18)),
              ),
              child: (i < week.length && week[i]['checked'] == true)
                  ? const Icon(Icons.check, color: _navy, size: 18)
                  : null,
            ),
          ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _gold));
    }
    if (_failed || _data == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Could not load your streak.',
              style: TextStyle(color: _muted, fontSize: 14)),
          TextButton(
              onPressed: _load,
              child: const Text('Try again', style: TextStyle(color: _gold))),
        ]),
      );
    }
    final streak = (_data!['streak'] as num?)?.toInt() ?? 0;
    final week = (_data!['week'] as List?) ?? const [];
    final checked = _data!['checkedToday'] == true;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        children: [
          const SizedBox(height: 18),
          _ring(streak),
          const SizedBox(height: 28),
          _week(week),
          const SizedBox(height: 22),
          const Text('Consistent quiet moments matter.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 14)),
          const SizedBox(height: 32),
          if (!checked) ...[
            SizedBox(
              width: double.infinity,
              height: 52,
              child: Material(
                color: _gold,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.pushReplacementNamed('CheckInPage'),
                  child: const Center(
                      child: Text('Check in for today',
                          style: TextStyle(
                              color: _navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w700))),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => const _HistoryPage())),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _gold, width: 1),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('View Reflection History',
                  style: TextStyle(
                      color: _gold, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryPage extends StatefulWidget {
  const _HistoryPage();
  @override
  State<_HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<_HistoryPage> {
  List<Map<String, dynamic>>? _rows;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _fetchStreak(history: true).then((d) {
      if (!mounted) return;
      setState(() => _rows = [
            for (final e in (d['history'] as List? ?? const []))
              Map<String, dynamic>.from(e as Map)
          ]);
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      appBar: AppBar(
        backgroundColor: _navy,
        elevation: 0,
        iconTheme: const IconThemeData(color: _gold),
        title: const Text('Reflection History',
            style: TextStyle(color: Color(0xFFF5F1E6), fontSize: 18)),
      ),
      body: _failed
          ? const Center(
              child: Text('Could not load your history.',
                  style: TextStyle(color: _muted)))
          : _rows == null
              ? const Center(child: CircularProgressIndicator(color: _gold))
              : _rows!.isEmpty
                  ? const Center(
                      child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'No check-ins yet. Your reflections will appear here, and only you can see them.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 14)),
                    ))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      itemCount: _rows!.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final r = _rows![i];
                        final info = _moodInfo[r['mood']] ??
                            ('Check-in', Icons.circle_outlined);
                        final note = (r['note'] ?? '').toString();
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: Color(0xFFF5F1E6).withOpacity(0.10)),
                              gradient: pdfamCardGradient),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Icon(info.$2, color: _gold, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Text(info.$1,
                                        style: const TextStyle(
                                            color: Color(0xFFF5F1E6),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600))),
                                Text(_prettyDay((r['day'] ?? '').toString()),
                                    style: const TextStyle(
                                        color: _muted, fontSize: 13)),
                              ]),
                              if (note.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(note,
                                    style: const TextStyle(
                                        color: Color(0xB3F5F1E6),
                                        fontSize: 14,
                                        height: 1.4)),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
