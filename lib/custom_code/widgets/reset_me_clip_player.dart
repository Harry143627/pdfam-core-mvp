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

import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

/// Reset Me pattern-interrupter.
/// Picks a random 60-second clip (video, motivational speech or spiritual
/// recitation) from Firestore "resetClips", filtered by the user's saved
/// preference list (users.reset_preferences) and faith (users.faith_preference).
class ResetMeClipPlayer extends StatefulWidget {
  const ResetMeClipPlayer({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<ResetMeClipPlayer> createState() => _ResetMeClipPlayerState();
}

class _ResetMeClipPlayerState extends State<ResetMeClipPlayer> {
  static const Map<String, String> _typeLabels = {
    'video': 'Short video',
    'speech': 'Motivational speech',
    'recitation': 'Spiritual recitation',
  };
  static const List<String> _faiths = [
    'Any',
    'Christian',
    'Islamic',
    'Universal Mindfulness',
  ];
  static const int _maxSeconds = 60;

  final Random _rand = Random();
  final AudioPlayer _audio = AudioPlayer();
  VideoPlayerController? _video;
  Timer? _timer;

  Set<String> _prefs = {'video', 'speech', 'recitation'};
  String _faith = 'Any';
  List<Map<String, dynamic>> _clips = [];
  Map<String, dynamic>? _current;

  bool _loading = true;
  bool _preparing = false;
  bool _playing = false;
  bool _finished = false;
  int _limit = _maxSeconds;
  int _left = _maxSeconds;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _video?.dispose();
    _audio.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final uid = _uid;
      if (uid != null) {
        final doc =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final data = doc.data() ?? {};
        final saved = data['reset_preferences'];
        if (saved is List && saved.isNotEmpty) {
          final s = saved
              .map((e) => e.toString())
              .where(_typeLabels.containsKey)
              .toSet();
          if (s.isNotEmpty) _prefs = s;
        }
        final f = (data['faith_preference'] ?? '').toString();
        if (_faiths.contains(f)) _faith = f;
      }
      final snap = await FirebaseFirestore.instance
          .collection('resetClips')
          .where('is_active', isEqualTo: true)
          .get();
      _clips = snap.docs
          .map((d) => {...d.data(), 'id': d.id})
          .where((m) => (m['media_url'] ?? '').toString().trim().isNotEmpty)
          .toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
    await _pickRandom();
  }

  List<Map<String, dynamic>> get _matching => _clips.where((c) {
        final type = (c['type'] ?? '').toString();
        final faith = (c['faith'] ?? 'All').toString();
        final faithOk = _faith == 'Any' ||
            faith == 'All' ||
            faith.isEmpty ||
            faith == _faith;
        return _prefs.contains(type) && faithOk;
      }).toList();

  Future<void> _stopMedia() async {
    _timer?.cancel();
    try {
      await _audio.stop();
    } catch (_) {}
    final v = _video;
    _video = null;
    if (v != null) {
      try {
        await v.pause();
        await v.dispose();
      } catch (_) {}
    }
    _playing = false;
  }

  Future<void> _pickRandom() async {
    final list = _matching;
    await _stopMedia();
    if (list.isEmpty) {
      if (mounted) {
        setState(() {
          _current = null;
          _finished = false;
        });
      }
      return;
    }
    Map<String, dynamic> next = list[_rand.nextInt(list.length)];
    if (list.length > 1 && _current != null) {
      int guard = 0;
      while (next['id'] == _current!['id'] && guard < 10) {
        next = list[_rand.nextInt(list.length)];
        guard++;
      }
    }
    await _prepare(next);
  }

  Future<void> _prepare(Map<String, dynamic> clip) async {
    if (!mounted) return;
    setState(() {
      _current = clip;
      _preparing = true;
      _finished = false;
    });
    final url = (clip['media_url'] ?? '').toString().trim();
    final type = (clip['type'] ?? '').toString();
    final dur = clip['duration_sec'];
    _limit =
        (dur is num && dur > 0) ? min(_maxSeconds, dur.toInt()) : _maxSeconds;
    _left = _limit;
    try {
      if (type == 'video') {
        final c = url.startsWith('assets/')
            ? VideoPlayerController.asset(url)
            : VideoPlayerController.networkUrl(Uri.parse(url));
        await c.initialize();
        _video = c;
      } else {
        if (url.startsWith('assets/')) {
          await _audio.setAsset(url);
        } else {
          await _audio.setUrl(url);
        }
      }
    } catch (_) {
      _video = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('This clip could not be loaded. Try another one.')),
        );
      }
    }
    if (mounted) setState(() => _preparing = false);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left = max(0, _left - 1));
      if (_left <= 0) {
        t.cancel();
        _finish();
      }
    });
  }

  Future<void> _finish() async {
    try {
      await _audio.pause();
      await _video?.pause();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _playing = false;
        _finished = true;
      });
    }
  }

  Future<void> _togglePlay() async {
    if (_current == null || _preparing) return;
    final isVideo = (_current!['type'] ?? '') == 'video';
    if (_playing) {
      _timer?.cancel();
      if (isVideo) {
        await _video?.pause();
      } else {
        await _audio.pause();
      }
      setState(() => _playing = false);
      return;
    }
    if (_finished || _left <= 0) {
      _left = _limit;
      _finished = false;
      if (isVideo) {
        await _video?.seekTo(Duration.zero);
      } else {
        await _audio.seek(Duration.zero);
      }
    }
    if (isVideo) {
      if (_video == null) return;
      await _video!.play();
    } else {
      _audio.play();
    }
    _startTimer();
    setState(() => _playing = true);
  }

  Future<void> _savePrefs() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'reset_preferences': _prefs.toList(),
        'faith_preference': _faith,
      });
    } catch (_) {}
  }

  String _fmt(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  IconData _iconFor(String type) {
    switch (type) {
      case 'video':
        return Icons.play_circle_outline;
      case 'speech':
        return Icons.record_voice_over;
      default:
        return Icons.auto_stories;
    }
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Widget _chip(
      String label, bool selected, VoidCallback onTap, FlutterFlowTheme theme) {
    return PdfamTapEffect(
      onTap: onTap,
      borderRadius: 12.0,
      child: Container(
        margin: const EdgeInsets.only(right: 8, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? theme.primary : theme.tertiary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label,
            style: _t(
                12, selected ? theme.primaryBackground : theme.secondaryText,
                w: FontWeight.w500)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final clip = _current;
    final type = (clip?['type'] ?? '').toString();
    final isVideo = type == 'video';
    final progress = _limit > 0 ? (_limit - _left) / _limit : 0.0;

    Widget media;
    if (_loading || _preparing) {
      media = SizedBox(
        height: 180,
        child: Center(
          child: CircularProgressIndicator(color: theme.primary),
        ),
      );
    } else if (clip == null) {
      media = SizedBox(
        height: 180,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'No clips match your preferences yet. Try selecting more options below.',
              textAlign: TextAlign.center,
              style: _t(14, theme.secondaryText),
            ),
          ),
        ),
      );
    } else if (isVideo && _video != null && _video!.value.isInitialized) {
      media = ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: _video!.value.aspectRatio == 0
              ? 16 / 9
              : _video!.value.aspectRatio,
          child: VideoPlayer(_video!),
        ),
      );
    } else {
      media = SizedBox(
        height: 180,
        child: Center(
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.primary.withOpacity(0.10),
              border: Border.all(color: theme.primary, width: 2),
            ),
            child: Icon(_iconFor(type), size: 56, color: theme.primary),
          ),
        ),
      );
    }

    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.secondaryBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.primary.withOpacity(0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  media,
                  const SizedBox(height: 14),
                  Text(
                    clip == null
                        ? 'Your reset moment'
                        : (clip['title'] ?? 'Your reset moment').toString(),
                    style: _t(18, theme.primaryText, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    clip == null
                        ? 'A short pause, just for you'
                        : '${_typeLabels[type] ?? ''}'
                            '${(clip['faith'] ?? '').toString().isNotEmpty && clip['faith'] != 'All' ? ' · ${clip['faith']}' : ''}',
                    style: _t(12, theme.secondaryText),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 6,
                      color: theme.primary,
                      backgroundColor: theme.tertiary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _finished ? 'Clip complete' : '${_fmt(_left)} left',
                    style: _t(12, theme.secondaryText),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: PdfamTapEffect(
                          onTap: _togglePlay,
                          borderRadius: 16.0,
                          child: Container(
                            height: 54,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: [theme.primary, theme.secondary]),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(_playing ? Icons.pause : Icons.play_arrow,
                                    color: theme.primaryBackground),
                                const SizedBox(width: 8),
                                Text(
                                  _playing
                                      ? 'Pause'
                                      : (_finished ? 'Play again' : 'Play'),
                                  style: _t(16, theme.primaryBackground,
                                      w: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      PdfamTapEffect(
                        onTap: _pickRandom,
                        borderRadius: 16.0,
                        child: Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border:
                                Border.all(color: theme.primary, width: 1.2),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.shuffle,
                                  color: theme.primary, size: 20),
                              const SizedBox(width: 6),
                              Text('Another clip',
                                  style: _t(14, theme.primary,
                                      w: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text('What helps you reset?',
                style: _t(16, theme.primaryText, w: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(
              children: _typeLabels.entries.map((e) {
                final on = _prefs.contains(e.key);
                return _chip(e.value, on, () {
                  if (on && _prefs.length == 1) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Keep at least one option selected')),
                    );
                    return;
                  }
                  setState(() {
                    on ? _prefs.remove(e.key) : _prefs.add(e.key);
                  });
                  _savePrefs();
                  _pickRandom();
                }, theme);
              }).toList(),
            ),
            const SizedBox(height: 8),
            Text('Faith preference',
                style: _t(16, theme.primaryText, w: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(
              children: _faiths.map((f) {
                return _chip(f, f == _faith, () {
                  setState(() => _faith = f);
                  _savePrefs();
                  _pickRandom();
                }, theme);
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
