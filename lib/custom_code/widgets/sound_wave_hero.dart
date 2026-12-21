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
import '/custom_code/actions/soundscape_stop_all.dart';

/// Glowing circular gold waveform: soft pulsing glow ring, bars move while a track plays.
class SoundWaveHero extends StatefulWidget {
  const SoundWaveHero({super.key, this.width, this.height});
  final double? width, height;
  static final ValueNotifier<String> mood =
      ValueNotifier<String>('Evening Calm');
  @override
  State<SoundWaveHero> createState() => _SoundWaveHeroState();
}

class _SoundWaveHeroState extends State<SoundWaveHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xffe5c185);
    final engine = SoundscapeEngine.instance;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 200,
        width: double.infinity,
        child: ValueListenableBuilder<bool>(
          valueListenable: engine.mixPlaying,
          builder: (context, playing, _) => AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);
              final glow = playing ? 0.25 + 0.35 * pulse : 0.12 + 0.06 * pulse;
              return Stack(alignment: Alignment.center, children: [
                for (int i = 0; i < 2; i++)
                  Container(
                    width: 150 + 22.0 * (i + 1) + (playing ? 8 * pulse : 0),
                    height: 150 + 22.0 * (i + 1) + (playing ? 8 * pulse : 0),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: gold.withOpacity(glow / (i + 1.6)),
                            width: 1.2)),
                  ),
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xff10163a),
                    border: Border.all(color: gold, width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: gold.withOpacity(glow),
                          blurRadius: 34,
                          spreadRadius: 4),
                    ],
                  ),
                  child: CustomPaint(painter: _BarsPainter(t, playing, gold)),
                ),
              ]);
            },
          ),
        ),
      ),
      const SizedBox(height: 6),
      ValueListenableBuilder<String>(
        valueListenable: SoundWaveHero.mood,
        builder: (context, m, _) => Text(m,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.t, this.playing, this.color);
  final double t;
  final bool playing;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    const n = 21;
    final p = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2;
    final cx = size.width / 2, cy = size.height / 2;
    final step = (size.width * 0.66) / (n - 1);
    for (int i = 0; i < n; i++) {
      final x = cx - (size.width * 0.33) + i * step;
      final env = math.sin(math.pi * i / (n - 1));
      final wave = playing
          ? 0.35 + 0.65 * ((math.sin(t * 2 * math.pi * 2 + i * 0.9) + 1) / 2)
          : 0.3 + 0.1 * math.sin(i * 1.7);
      final h = (size.height * 0.5) * env * wave + 4;
      canvas.drawLine(Offset(x, cy - h / 2), Offset(x, cy + h / 2), p);
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter o) => true;
}
