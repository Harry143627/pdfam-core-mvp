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

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SoundscapePlayerCard extends StatefulWidget {
  const SoundscapePlayerCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<SoundscapePlayerCard> createState() => _SoundscapePlayerCardState();
}

class _SoundscapePlayerCardState extends State<SoundscapePlayerCard> {
  final SoundscapeEngine engine = SoundscapeEngine.instance;
  static const List<String> _genres = [
    'All',
    'Classical',
    'Gospel',
    'Neo-Soul',
    'Ambient',
    'Hip-Hop Instrumental',
  ];

  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _list = [];
  String _genre = 'All';
  bool _loading = true;
  bool _favorite = false;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('kind', isEqualTo: 'track')
          .where('is_active', isEqualTo: true)
          .get();
      final items = snap.docs
          .map((d) => d.data())
          .where((m) => (m['audio_url'] ?? '').toString().trim().isNotEmpty)
          .toList();
      items.sort((a, b) => ((a['sort_order'] ?? 0) as num)
          .compareTo((b['sort_order'] ?? 0) as num));
      _all = items;
      await _applyGenre('All');
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _applyGenre(String g, {bool fromUser = false}) async {
    final list =
        g == 'All' ? _all : _all.where((m) => (m['genre'] ?? '') == g).toList();
    if (fromUser && list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No tracks in this genre yet')),
      );
      return;
    }
    final urls = list.map((m) => m['audio_url'].toString()).toList();
    if (mounted) {
      setState(() {
        _genre = g;
        _list = list;
      });
    }
    if (!listEquals(urls, engine.urls)) {
      final wasPlaying = engine.isPlaying.value;
      await engine.loadPlaylist(urls, 0);
      if (fromUser && wasPlaying && urls.isNotEmpty) {
        await engine.playPause();
      }
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.primary.withOpacity(0.35)),
            ),
            child: ValueListenableBuilder<int>(
              valueListenable: engine.currentIndex,
              builder: (context, index, _) {
                final hasTrack = _list.isNotEmpty && index < _list.length;
                final title = hasTrack
                    ? (_list[index]['title'] ?? '').toString()
                    : (_loading ? 'Loading sounds…' : 'Choose a sound');
                final subtitle = hasTrack
                    ? '${_list[index]['artist_label'] ?? ''} · ${_list[index]['genre'] ?? ''}'
                    : 'Healing Sounds';
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [theme.primary, theme.secondary],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.music_note,
                              color: theme.primaryBackground, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 18,
                                      color: theme.primaryText,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
                                      color: theme.secondaryText)),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() => _favorite = !_favorite);
                            if (_favorite) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Added to favorites')),
                              );
                            }
                          },
                          icon: Icon(
                            _favorite ? Icons.favorite : Icons.favorite_border,
                            color:
                                _favorite ? theme.primary : theme.secondaryText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<Duration>(
                      valueListenable: engine.duration,
                      builder: (context, dur, _) {
                        return ValueListenableBuilder<Duration>(
                          valueListenable: engine.position,
                          builder: (context, pos, _) {
                            final total = dur.inMilliseconds;
                            final value = total > 0
                                ? (pos.inMilliseconds / total).clamp(0.0, 1.0)
                                : 0.0;
                            return Column(
                              children: [
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    activeTrackColor: theme.primary,
                                    inactiveTrackColor: theme.tertiary,
                                    thumbColor: theme.primary,
                                    overlayColor:
                                        theme.primary.withOpacity(0.15),
                                  ),
                                  child: Slider(
                                    value: value,
                                    onChanged: total > 0
                                        ? (v) => engine.seekFraction(v)
                                        : null,
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  child: Row(
                                    children: [
                                      Text(_fmt(pos),
                                          style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12,
                                              color: theme.secondaryText)),
                                      const Spacer(),
                                      Text(_fmt(dur),
                                          style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12,
                                              color: theme.secondaryText)),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<bool>(
                      valueListenable: engine.isPlaying,
                      builder: (context, playing, _) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              onPressed: () => setState(
                                  () => engine.shuffle = !engine.shuffle),
                              icon: Icon(Icons.shuffle,
                                  size: 22,
                                  color: engine.shuffle
                                      ? theme.primary
                                      : theme.secondaryText),
                            ),
                            IconButton(
                              onPressed: () => engine.previous(),
                              icon: Icon(Icons.skip_previous,
                                  size: 30, color: theme.primaryText),
                            ),
                            GestureDetector(
                              onTap: () async {
                                if (_list.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('No tracks available yet')),
                                  );
                                  return;
                                }
                                await engine.playPause();
                              },
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [theme.primary, theme.secondary],
                                  ),
                                ),
                                child: Icon(
                                  playing ? Icons.pause : Icons.play_arrow,
                                  size: 34,
                                  color: theme.primaryBackground,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => engine.next(),
                              icon: Icon(Icons.skip_next,
                                  size: 30, color: theme.primaryText),
                            ),
                            IconButton(
                              onPressed: () => setState(
                                  () => engine.repeatOne = !engine.repeatOne),
                              icon: Icon(Icons.repeat,
                                  size: 22,
                                  color: engine.repeatOne
                                      ? theme.primary
                                      : theme.secondaryText),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _genres.map((g) {
                final selected = g == _genre;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => _applyGenre(g, fromUser: true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: selected ? theme.primary : theme.tertiary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        g,
                        style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: selected
                                ? theme.primaryBackground
                                : theme.secondaryText),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
