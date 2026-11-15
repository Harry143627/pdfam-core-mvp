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

import '/custom_code/actions/soundscape_stop_all.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Soundscape mixer with category tabs.
///
/// Layers come from Firestore "soundscapeTracks" where kind == "layer". Each
/// layer's "category" field puts it under a tab. Layers without a category go
/// to "Calming & Soulful".
class SoundscapeMixerPanel extends StatefulWidget {
  const SoundscapeMixerPanel({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<SoundscapeMixerPanel> createState() => _SoundscapeMixerPanelState();
}

class _SoundscapeMixerPanelState extends State<SoundscapeMixerPanel> {
  final SoundscapeEngine engine = SoundscapeEngine.instance;

  static const List<String> _categories = [
    'Christian',
    'Islamic',
    'Universal Mindfulness',
    'Calming & Soulful',
  ];
  static const Map<String, List<String>> _reflections = {
    'Christian': ['Peace I leave with you.', 'John 14:27'],
    'Islamic': ['Verily, with hardship comes ease.', 'Quran 94:6'],
    'Universal Mindfulness': ['This moment is enough.', 'Daily reflection'],
    'Calming & Soulful': [
      'Breathe in. Let the music hold you.',
      'Daily reflection'
    ],
  };

  final Map<String, List<Map<String, dynamic>>> _byCategory = {
    for (final c in _categories) c: <Map<String, dynamic>>[],
  };
  String _category = 'Calming & Soulful';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('kind', isEqualTo: 'layer')
          .where('is_active', isEqualTo: true)
          .get();
      final items = snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      items.sort((a, b) => ((a['sort_order'] ?? 0) as num)
          .compareTo((b['sort_order'] ?? 0) as num));
      for (final m in items) {
        final url = (m['audio_url'] ?? '').toString();
        if (url.trim().isEmpty) continue;
        var cat = (m['category'] ?? '').toString();
        if (!_categories.contains(cat)) cat = 'Calming & Soulful';
        _byCategory[cat]!.add(m);
        await engine.setLayer(m['id'].toString(), url);
      }
      // Start on the first category that has layers.
      for (final c in _categories) {
        if (_byCategory[c]!.isNotEmpty) {
          _category = c;
          break;
        }
      }
      _ensureOneEnabled(_category);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _ensureOneEnabled(String cat) {
    final layers = _byCategory[cat]!;
    if (layers.isEmpty) return;
    final anyOn = layers.any((l) => engine.layerEnabled(l['id'].toString()));
    if (!anyOn) engine.setLayerEnabled(layers.first['id'].toString(), true);
  }

  void _switchCategory(String cat) {
    if (cat == _category) return;
    // Fade out the current category's layers so categories never mix.
    for (final l in _byCategory[_category]!) {
      engine.setLayerEnabled(l['id'].toString(), false);
    }
    if (engine.mixPlaying.value) engine.mixPlayPause();
    setState(() => _category = cat);
    _ensureOneEnabled(cat);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  IconData _iconFor(String cat) {
    switch (cat) {
      case 'Christian':
        return Icons.church;
      case 'Islamic':
        return Icons.nightlight_round;
      case 'Universal Mindfulness':
        return Icons.self_improvement;
      default:
        return Icons.music_note;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final layers = _byCategory[_category]!;
    final reflection = _reflections[_category]!;

    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((c) {
                  final selected = c == _category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => _switchCategory(c),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: selected ? theme.primary : theme.tertiary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(c,
                            style: _t(
                                12,
                                selected
                                    ? theme.primaryBackground
                                    : theme.secondaryText,
                                w: FontWeight.w500)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),
            if (_loading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                    child: CircularProgressIndicator(color: theme.primary)),
              )
            else if (layers.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.secondaryBackground,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text('Sound layers for $_category are coming soon.',
                    style: _t(14, theme.secondaryText)),
              )
            else
              ...layers.map((l) {
                final key = l['id'].toString();
                final available = engine.hasLayer(key);
                final enabled = engine.layerEnabled(key);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: theme.secondaryBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: theme.primaryText.withOpacity(0.06)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: theme.primary.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(_iconFor(_category),
                                  color: theme.primary, size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((l['title'] ?? 'Sound layer').toString(),
                                      style: _t(15, theme.primaryText,
                                          w: FontWeight.w600)),
                                  Text(
                                      available
                                          ? (l['artist_label'] ?? '').toString()
                                          : 'Not available yet',
                                      style: _t(12, theme.secondaryText)),
                                ],
                              ),
                            ),
                            Switch(
                              value: enabled,
                              activeColor: Colors.white,
                              activeTrackColor: theme.primary,
                              inactiveThumbColor: theme.secondaryText,
                              inactiveTrackColor: theme.tertiary,
                              onChanged: (v) {
                                if (!available) {
                                  _snack(
                                      'This sound layer is not available yet');
                                  return;
                                }
                                setState(() => engine.setLayerEnabled(key, v));
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Opacity(
                          opacity: enabled ? 1.0 : 0.4,
                          child: Row(
                            children: [
                              Icon(Icons.volume_down,
                                  size: 18, color: theme.secondaryText),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: theme.primary,
                                    inactiveTrackColor: theme.tertiary,
                                    thumbColor: theme.primary,
                                  ),
                                  child: Slider(
                                    value: engine.layerVolume(key),
                                    onChanged: enabled && available
                                        ? (v) => setState(
                                            () => engine.setLayerVolume(key, v))
                                        : null,
                                  ),
                                ),
                              ),
                              Icon(Icons.volume_up,
                                  size: 18, color: theme.secondaryText),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 8),
            ValueListenableBuilder<bool>(
              valueListenable: engine.mixPlaying,
              builder: (context, playing, _) {
                return GestureDetector(
                  onTap: () {
                    if (!playing) {
                      if (layers.isEmpty) {
                        _snack('Sound layers for $_category are coming soon');
                        return;
                      }
                      final anyOn = layers
                          .any((l) => engine.layerEnabled(l['id'].toString()));
                      if (!anyOn) {
                        _snack('Turn on at least one sound layer');
                        return;
                      }
                    }
                    engine.mixPlayPause();
                  },
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [theme.primary, theme.secondary]),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: theme.primary.withOpacity(0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(playing ? Icons.pause : Icons.play_arrow,
                            color: theme.primaryBackground, size: 22),
                        const SizedBox(width: 8),
                        Text(playing ? 'Pause Mix' : 'Play Mix',
                            style: _t(16, theme.primaryBackground,
                                w: FontWeight.w600)),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.secondaryBackground,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.format_quote, color: theme.primary, size: 28),
                  const SizedBox(height: 6),
                  Text(reflection[0],
                      style: _t(17, theme.primaryText, w: FontWeight.w600)
                          .copyWith(fontStyle: FontStyle.italic)),
                  const SizedBox(height: 4),
                  Text(reflection[1], style: _t(12, theme.secondaryText)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
