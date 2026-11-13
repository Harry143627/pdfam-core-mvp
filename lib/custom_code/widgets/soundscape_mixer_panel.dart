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

import 'package:flutter/material.dart';

import '/custom_code/actions/soundscape_stop_all.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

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

class _LayerInfo {
  const _LayerInfo(this.key, this.name, this.description, this.icon);
  final String key;
  final String name;
  final String description;
  final IconData icon;
}

class _SoundscapeMixerPanelState extends State<SoundscapeMixerPanel> {
  final SoundscapeEngine engine = SoundscapeEngine.instance;
  bool _loading = true;

  static const List<_LayerInfo> _layers = [
    _LayerInfo('gospel', 'Gospel', 'Warm choir and organ', Icons.church),
    _LayerInfo(
        'neosoul', 'Neo-Soul', 'Soft keys and gentle rhythm', Icons.piano),
    _LayerInfo(
        'ambient', 'Ambient', 'Rain, wind and calm tones', Icons.water_drop),
  ];

  @override
  void initState() {
    super.initState();
    _loadLayers();
  }

  Future<void> _loadLayers() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('kind', isEqualTo: 'layer')
          .where('is_active', isEqualTo: true)
          .get();
      for (final d in snap.docs) {
        final m = d.data();
        final key = (m['layer_key'] ?? '').toString();
        final url = (m['audio_url'] ?? '').toString();
        if (key.isNotEmpty && url.isNotEmpty) {
          await engine.setLayer(key, url);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ..._layers.map((l) {
            final available = engine.hasLayer(l.key);
            final enabled = engine.layerEnabled(l.key);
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
                          child: Icon(l.icon, color: theme.primary, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.name,
                                  style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 15,
                                      color: theme.primaryText,
                                      fontWeight: FontWeight.w600)),
                              Text(
                                  available || _loading
                                      ? l.description
                                      : 'Not available yet',
                                  style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
                                      color: theme.secondaryText)),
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
                              _snack('This sound layer is not available yet');
                              return;
                            }
                            setState(() => engine.setLayerEnabled(l.key, v));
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
                                value: engine.layerVolume(l.key),
                                onChanged: enabled && available
                                    ? (v) => setState(
                                        () => engine.setLayerVolume(l.key, v))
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
                  final anyOn = _layers.any((l) => engine.layerEnabled(l.key));
                  if (!playing && !anyOn) {
                    _snack('Turn on at least one sound layer');
                    return;
                  }
                  if (!playing && !_layers.any((l) => engine.hasLayer(l.key))) {
                    _snack('Sound layers are not available yet');
                    return;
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
                          style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              color: theme.primaryBackground,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
