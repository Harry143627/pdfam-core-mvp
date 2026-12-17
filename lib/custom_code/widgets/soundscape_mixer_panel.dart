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
///
/// Layers are loaded lazily per category: switching a category fades out the
/// previous category's layers, awaits the new layers' load, enables one and,
/// if the mix is playing, starts it. A layer that fails to load shows an
/// inline message instead of failing silently.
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
  final Set<String> _failed = <String>{};
  String _category = 'Calming & Soulful';
  bool _loading = true;
  bool _switching = false;
  int _switchGen = 0;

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
      }
      // Start on the first category that has layers.
      for (final c in _categories) {
        if (_byCategory[c]!.isNotEmpty) {
          _category = c;
          break;
        }
      }
      await _ensureLoaded(_category);
      _ensureOneEnabled(_category);
    } catch (e) {
      debugPrint('SoundscapeMixerPanel: load failed: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  /// Awaits the audio load of every layer in [cat]. A layer the engine could
  /// not load is remembered in [_failed] and its URL is logged.
  Future<void> _ensureLoaded(String cat) async {
    for (final l in _byCategory[cat]!) {
      final id = l['id'].toString();
      final url = (l['audio_url'] ?? '').toString();
      if (engine.hasLayer(id)) {
        _failed.remove(id);
        continue;
      }
      try {
        await engine.setLayer(id, url);
      } catch (e) {
        debugPrint('SoundscapeMixerPanel: setLayer threw for $url: $e');
      }
      if (engine.hasLayer(id)) {
        _failed.remove(id);
      } else {
        _failed.add(id);
        debugPrint('SoundscapeMixerPanel: layer failed to load: $url');
      }
    }
  }

  void _ensureOneEnabled(String cat) {
    final layers = _byCategory[cat]!
        .where((l) => engine.hasLayer(l['id'].toString()))
        .toList();
    if (layers.isEmpty) return;
    final anyOn = layers.any((l) => engine.layerEnabled(l['id'].toString()));
    if (!anyOn) engine.setLayerEnabled(layers.first['id'].toString(), true);
  }

  Future<void> _switchCategory(String cat) async {
    if (cat == _category) return;
    final gen = ++_switchGen;
    // Fade out (and pause) the previous category's layers so categories never
    // mix. The mix keeps its play state so the new category continues it.
    for (final l in _byCategory[_category]!) {
      engine.setLayerEnabled(l['id'].toString(), false);
    }
    setState(() {
      _category = cat;
      _switching = true;
    });
    await _ensureLoaded(cat);
    if (!mounted || gen != _switchGen) return;
    // If the mix is playing, enabling the layer starts it with a fade-in.
    _ensureOneEnabled(cat);
    setState(() => _switching = false);
  }

  Future<void> _togglePlayMix(bool playing) async {
    if (playing) {
      engine.mixPlayPause();
      return;
    }
    final layers = _byCategory[_category]!;
    if (layers.isEmpty) {
      _snack('Sound layers for $_category are coming soon');
      return;
    }
    await _ensureLoaded(_category);
    if (!mounted) return;
    _ensureOneEnabled(_category);
    final anyOn = layers.any((l) =>
        engine.hasLayer(l['id'].toString()) &&
        engine.layerEnabled(l['id'].toString()));
    if (!anyOn) {
      setState(() {});
      _snack("This sound couldn't load");
      return;
    }
    engine.mixPlayPause();
    setState(() {});
  }

  Future<void> _toggleLayerPlay(String key, bool playing) async {
    if (playing && engine.layerEnabled(key)) {
      engine.mixPlayPause();
      return;
    }
    if (!engine.hasLayer(key)) {
      await _ensureLoaded(_category);
      if (!mounted) return;
      if (!engine.hasLayer(key)) {
        setState(() {});
        _snack("This sound couldn't load");
        return;
      }
    }
    engine.setLayerEnabled(key, true);
    if (!engine.mixPlaying.value) engine.mixPlayPause();
    setState(() {});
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

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.only(left: 0, right: 48),
            child: Row(
              children: _categories.map((c) {
                final selected = c == _category;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: PdfamTapEffect(
                    onTap: () => _switchCategory(c),
                    borderRadius: 12.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        color: selected ? theme.primary : theme.tertiary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(c,
                          maxLines: 1,
                          softWrap: false,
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
        ),
        const SizedBox(height: 14),
        ValueListenableBuilder<bool>(
          valueListenable: engine.mixPlaying,
          builder: (context, playing, _) {
            return PdfamTapEffect(
              onTap: () => _togglePlayMix(playing),
              borderRadius: 22.0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  color: theme.primary,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(playing ? Icons.pause : Icons.play_arrow,
                        color: theme.primaryBackground, size: 22),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(playing ? 'Pause' : 'Play ' + _category,
                          softWrap: true,
                          style: _t(14, theme.primaryBackground,
                              w: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        if (_loading || _switching)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child:
                Center(child: CircularProgressIndicator(color: theme.primary)),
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
            final failed = _failed.contains(key);
            final enabled = engine.layerEnabled(key);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.secondaryBackground,
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: theme.primaryText.withOpacity(0.06)),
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
                                  softWrap: true,
                                  style: _t(15, theme.primaryText,
                                      w: FontWeight.w600)),
                              Text(
                                  failed
                                      ? "This sound couldn't load"
                                      : (available
                                          ? (l['artist_label'] ?? '').toString()
                                          : 'Not available yet'),
                                  softWrap: true,
                                  style: _t(
                                      12,
                                      failed
                                          ? theme.error
                                          : theme.secondaryText)),
                            ],
                          ),
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: engine.mixPlaying,
                          builder: (context, playing, _) {
                            final on = playing && enabled && available;
                            return PdfamTapEffect(
                              onTap: () => _toggleLayerPlay(key, playing),
                              borderRadius: 999.0,
                              child: Container(
                                width: 38,
                                height: 38,
                                margin: const EdgeInsets.only(right: 4),
                                decoration: BoxDecoration(
                                  color: theme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(on ? Icons.pause : Icons.play_arrow,
                                    color: theme.primaryBackground, size: 22),
                              ),
                            );
                          },
                        ),
                        Switch(
                          value: enabled && available,
                          activeColor: Colors.white,
                          activeTrackColor: theme.primary,
                          inactiveThumbColor: theme.secondaryText,
                          inactiveTrackColor: theme.tertiary,
                          onChanged: (v) async {
                            if (!available) {
                              // Retry the load once on tap.
                              await _ensureLoaded(_category);
                              if (!mounted) return;
                              if (!engine.hasLayer(key)) {
                                setState(() {});
                                _snack("This sound couldn't load");
                                return;
                              }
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
            return PdfamTapEffect(
              onTap: () => _togglePlayMix(playing),
              borderRadius: 16.0,
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient:
                      LinearGradient(colors: [theme.primary, theme.secondary]),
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
                  style: _t(17, theme.primaryText, w: FontWeight.w600).copyWith(
                      fontStyle: FontStyle.italic,
                      color: _category == 'Christian'
                          ? const Color(0xFFFFE3AB)
                          : theme.primaryText,
                      shadows: _category == 'Christian'
                          ? const [
                              Shadow(color: Color(0x88FFBD60), blurRadius: 14)
                            ]
                          : null)),
              const SizedBox(height: 4),
              Text('(${reflection[1]})',
                  style: _t(
                      13,
                      _category == 'Christian'
                          ? theme.primary
                          : theme.secondaryText)),
            ],
          ),
        ),
      ],
    );
    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height,
      child: widget.height == null
          ? content
          : SingleChildScrollView(child: content),
    );
  }
}
