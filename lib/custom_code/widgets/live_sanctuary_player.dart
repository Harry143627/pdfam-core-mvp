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
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:video_player/video_player.dart';
import '/custom_code/actions/soundscape_stop_all.dart';

/// Live Sanctuary stream area.
/// Video: Firestore "resetClips" (is_active, type == video), muted and looped.
/// Audio: Firestore "soundscapeTracks" (kind == layer, category == faith),
/// played through the shared SoundscapeEngine with 1.5s fades.
class LiveSanctuaryPlayer extends StatefulWidget {
  const LiveSanctuaryPlayer({
    super.key,
    this.width,
    this.height,
    this.faith,
    this.isMuted,
    this.isSoundOn,
  });

  final double? width;
  final double? height;
  final String? faith;
  final bool? isMuted;
  final bool? isSoundOn;

  @override
  State<LiveSanctuaryPlayer> createState() => _LiveSanctuaryPlayerState();
}

class _LiveSanctuaryPlayerState extends State<LiveSanctuaryPlayer>
    with SingleTickerProviderStateMixin {
  static const Color _gold = Color(0xFFE5C185);
  static const Color _navy = Color(0xFF0A0E29);
  static const Color _card = Color(0xFF12183D);

  final SoundscapeEngine _engine = SoundscapeEngine.instance;
  late final AnimationController _glow;

  List<Map<String, dynamic>> _videos = [];
  VideoPlayerController? _video;
  String? _videoId;
  String? _layerKey;
  Map<String, dynamic>? _track;
  int _gen = 0;
  bool _disposed = false;

  String get _faith {
    final f = (widget.faith ?? '').trim();
    return f.isEmpty ? 'Universal Mindfulness' : f;
  }

  double get _targetVolume =>
      (widget.isMuted == true || widget.isSoundOn == false) ? 0.0 : 0.8;

  @override
  void initState() {
    super.initState();
    _glow =
        AnimationController(vsync: this, duration: const Duration(seconds: 5))
          ..repeat(reverse: true);
    _init();
  }

  Future<void> _init() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('resetClips')
          .where('is_active', isEqualTo: true)
          .where('type', isEqualTo: 'video')
          .get();
      _videos = snap.docs
          .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
          .where((m) => (m['media_url'] ?? '').toString().trim().isNotEmpty)
          .toList();
    } catch (_) {}
    if (_disposed) return;
    await _applyFaith();
  }

  @override
  void didUpdateWidget(covariant LiveSanctuaryPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.faith ?? '') != (widget.faith ?? '')) {
      _applyFaith();
    } else if (oldWidget.isMuted != widget.isMuted ||
        oldWidget.isSoundOn != widget.isSoundOn) {
      if (_layerKey != null) {
        _engine.liveFadeTo(_layerKey!, _targetVolume, 500);
      }
    }
  }

  Map<String, dynamic>? _pickVideo(String faith) {
    for (final v in _videos) {
      if ((v['faith'] ?? '').toString() == faith) return v;
    }
    for (final v in _videos) {
      final f = (v['faith'] ?? '').toString();
      if (f == 'All' || f == 'Any' || f.isEmpty) return v;
    }
    return null;
  }

  Future<void> _applyFaith() async {
    final gen = ++_gen;
    final faith = _faith;

    // ----- video -----
    final pick = _pickVideo(faith);
    final pickId = pick == null ? null : pick['id'].toString();
    if (pickId != _videoId) {
      final old = _video;
      _video = null;
      _videoId = pickId;
      if (mounted) setState(() {});
      try {
        await old?.dispose();
      } catch (_) {}
      if (pick != null) {
        try {
          final c = VideoPlayerController.networkUrl(
              Uri.parse((pick['media_url'] ?? '').toString().trim()));
          await c.initialize();
          if (_disposed || gen != _gen) {
            await c.dispose();
          } else {
            await c.setLooping(true);
            await c.setVolume(0);
            await c.play();
            _video = c;
            if (mounted) setState(() {});
          }
        } catch (_) {
          _video = null;
        }
      }
    }
    if (_disposed || gen != _gen) return;

    // ----- audio layer -----
    final oldKey = _layerKey;
    if (oldKey != null) _engine.liveFadeTo(oldKey, 0, 1500);
    _layerKey = null;
    _track = null;
    if (mounted) setState(() {});
    try {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('kind', isEqualTo: 'layer')
          .where('is_active', isEqualTo: true)
          .where('category', isEqualTo: faith)
          .get();
      final items = snap.docs
          .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
          .where((m) => (m['audio_url'] ?? '').toString().trim().isNotEmpty)
          .toList();
      items.sort((a, b) => ((a['sort_order'] ?? 0) as num)
          .compareTo((b['sort_order'] ?? 0) as num));
      if (items.isEmpty || _disposed || gen != _gen) return;
      final t = items.first;
      final key = t['id'].toString();
      await _engine.setLayer(key, (t['audio_url']).toString());
      if (_disposed || gen != _gen) return;
      _layerKey = key;
      _track = t;
      _engine.liveFadeTo(key, _targetVolume, 1500);
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _glow.dispose();
    final k = _layerKey;
    if (k != null) _engine.liveStopLayer(k);
    final v = _video;
    _video = null;
    v?.dispose();
    super.dispose();
  }

  Widget _background() {
    final v = _video;
    if (v != null && v.value.isInitialized) {
      return Container(
        color: _navy,
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.contain,
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: v.value.size.width,
            height: v.value.size.height,
            child: VideoPlayer(v),
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _glow,
      builder: (context, _) {
        final t = _glow.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_navy, _card],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.2 + 0.2 * t),
                  radius: 0.55 + 0.25 * t,
                  colors: [
                    _gold.withOpacity(0.10 + 0.14 * t),
                    _gold.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = (_track?['title'] ?? '').toString();
    final artist = (_track?['artist_label'] ?? '').toString();
    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height ?? 260,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _background(),
            // bottom dark gradient with track info
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 14),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xCC000000)],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? 'Live Sanctuary' : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600),
                    ),
                    if (artist.isNotEmpty)
                      Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ),
            // top-left LIVE pill
            Positioned(
              left: 12,
              top: 12,
              right: 12,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0x99000000),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE5C185),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Ambient · ' + _faith,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
