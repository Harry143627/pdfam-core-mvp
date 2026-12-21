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

import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '/custom_code/actions/soundscape_stop_all.dart';

const Color _gold = Color(0xFFE5C185);
const Color _navy = Color(0xFF0B1030);
const Color _card = Color(0xFF161D45);
const Color _muted = Color(0xFFA0A5C2);

TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

/// Healing Sounds: category pills, glowing circular player, Featured Tribute Track.
class HealingSoundsView extends StatefulWidget {
  const HealingSoundsView({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<HealingSoundsView> createState() => _HealingSoundsViewState();
}

class _HealingSoundsViewState extends State<HealingSoundsView>
    with SingleTickerProviderStateMixin {
  final SoundscapeEngine engine = SoundscapeEngine.instance;
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..repeat();
  // label -> genre stored on the track
  static const List<List<String>> _cats = [
    ['All', ''],
    ['Christian', 'Gospel'],
    ['Islamic', 'Islamic'],
    ['Universal Mindfulness', 'Universal Mindfulness'],
  ];
  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _list = [];
  Map<String, dynamic>? _featured;
  String _cat = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('is_active', isEqualTo: true)
          .get();
      final items = snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      num so(Map<String, dynamic> m) => (m['sort_order'] ?? 0) as num;
      items.sort((a, b) => so(a).compareTo(so(b)));
      _all = items
          .where((m) =>
              (m['kind'] ?? 'track') == 'track' &&
              (m['audio_url'] ?? '').toString().trim().isNotEmpty)
          .toList();
      final yt = items
          .where((m) =>
              m['kind'] == 'youtube' &&
              (m['audio_url'] ?? '').toString().isNotEmpty)
          .toList();
      if (yt.isNotEmpty) {
        final i = yt.indexWhere((m) =>
            (m['title'] ?? '').toString().toLowerCase().contains('heaven'));
        _featured = yt[i >= 0 ? i : 0];
      }
      await _apply('All', first: true);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _apply(String label, {bool first = false}) async {
    final genre = _cats.firstWhere((c) => c[0] == label)[1];
    final list = genre.isEmpty
        ? _all
        : _all
            .where((m) => (m['genre'] ?? '').toString().trim() == genre)
            .toList();
    if (!first && list.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No tracks in this category yet')));
      }
      return;
    }
    final urls = list.map((m) => m['audio_url'].toString()).toList();
    final was = engine.isPlaying.value;
    if (mounted)
      setState(() {
        _cat = label;
        _list = list;
      });
    if (urls.join('|') != engine.urls.join('|')) {
      await engine.loadPlaylist(urls, 0);
      if (!first && was && urls.isNotEmpty) await engine.playPause();
    }
  }

  String _fmt(Duration d) => '${d.inMinutes} mins';

  Future<void> _openFeatured() async {
    final url = (_featured?['audio_url'] ?? '').toString();
    final u = url.isEmpty
        ? 'https://www.youtube.com/results?search_query=Tell+Me+How+Is+Heaven+May+the+Lord+Studio'
        : url;
    try {
      await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _pill(String label) {
    final sel = _cat == label;
    return GestureDetector(
      onTap: () => _apply(label),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? _gold : _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? _gold : _gold.withOpacity(0.3)),
        ),
        child: Text(label,
            style: _t(13, sel ? _navy : Colors.white,
                w: sel ? FontWeight.w800 : FontWeight.w500)),
      ),
    );
  }

  Widget _ctl(IconData i, VoidCallback onTap,
          {double size = 30, bool big = false}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: big ? 58 : 44,
          height: big ? 58 : 44,
          decoration: big
              ? const BoxDecoration(color: _gold, shape: BoxShape.circle)
              : null,
          child: Icon(i, color: big ? _navy : _gold, size: size),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      SizedBox(
        height: 40,
        child: ListView(
            scrollDirection: Axis.horizontal,
            children: [for (final c in _cats) _pill(c[0])]),
      ),
      const SizedBox(height: 20),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withOpacity(0.5)),
        ),
        child: ValueListenableBuilder<int>(
          valueListenable: engine.currentIndex,
          builder: (context, index, _) {
            final has = _list.isNotEmpty && index < _list.length;
            final track = has ? _list[index] : null;
            final title = track != null
                ? (track['title'] ?? '').toString()
                : (_loading ? 'Loading sounds...' : 'Choose a sound');
            return Column(children: [
              ValueListenableBuilder<bool>(
                valueListenable: engine.isPlaying,
                builder: (context, playing, _) => AnimatedBuilder(
                  animation: _anim,
                  builder: (context, __) => SizedBox(
                    width: 170,
                    height: 170,
                    child: CustomPaint(
                        painter: _WavePainter(_anim.value, playing)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(title,
                  textAlign: TextAlign.center,
                  style: _t(18, Colors.white, w: FontWeight.w700)),
              const SizedBox(height: 4),
              ValueListenableBuilder<Duration>(
                valueListenable: engine.duration,
                builder: (context, dur, _) {
                  final cat =
                      track == null ? '' : (track['genre'] ?? '').toString();
                  final len = dur.inSeconds > 0 ? _fmt(dur) : '';
                  return Text(
                      [if (cat.isNotEmpty) cat, if (len.isNotEmpty) len]
                          .join(' \u00b7 '),
                      textAlign: TextAlign.center,
                      style: _t(13, _muted));
                },
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<bool>(
                valueListenable: engine.isPlaying,
                builder: (context, playing, _) =>
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _ctl(Icons.skip_previous, () {
                    if (_list.isNotEmpty)
                      engine.playIndex(engine.currentIndex.value - 1);
                  }),
                  const SizedBox(width: 18),
                  _ctl(playing ? Icons.pause : Icons.play_arrow,
                      () => engine.playPause(),
                      size: 32, big: true),
                  const SizedBox(width: 18),
                  _ctl(Icons.skip_next, () {
                    if (_list.isNotEmpty)
                      engine.playIndex(engine.currentIndex.value + 1);
                  }),
                ]),
              ),
            ]);
          },
        ),
      ),
      if (_featured != null) ...[
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.3))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Featured Tribute Track',
                style: _t(14, _muted, w: FontWeight.w600)),
            const SizedBox(height: 10),
            Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    color: _gold.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.favorite, color: _gold, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          (_featured!['title'] ?? 'Tell Me, How Is Heaven')
                              .toString(),
                          style: _t(15, Colors.white, w: FontWeight.w700)),
                      Text(
                          (_featured!['artist_label'] ?? 'May the Lord Studio')
                              .toString(),
                          style: _t(12.5, _muted)),
                    ]),
              ),
              GestureDetector(
                onTap: _openFeatured,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration:
                      const BoxDecoration(color: _gold, shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow, color: _navy, size: 24),
                ),
              ),
            ]),
          ]),
        ),
      ],
      const SizedBox(height: 20),
    ]);
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.t, this.playing);
  final double t;
  final bool playing;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final glow = Paint()
      ..color = _gold.withOpacity(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(c, size.width * 0.38, glow);
    final ring = Paint()
      ..color = _gold.withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(c, size.width * 0.46, ring);
    final bar = Paint()
      ..color = _gold
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const n = 48;
    final r0 = size.width * 0.28;
    for (int i = 0; i < n; i++) {
      final a = i / n * 2 * math.pi;
      final amp = playing
          ? 0.5 +
              0.5 *
                  math.sin(a * 3 + t * 2 * math.pi * 2) *
                  math.cos(a * 5 - t * 2 * math.pi)
          : 0.25;
      final len = 4 + 14 * amp.abs();
      final p1 = c + Offset(math.cos(a), math.sin(a)) * r0;
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r0 + len);
      canvas.drawLine(p1, p2, bar);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.t != t || old.playing != playing;
}
