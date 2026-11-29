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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Official artist videos, embedded with the YouTube iframe player.
///
/// Reads soundscapeTracks where kind == "youtube" and is_active == true. The
/// video id is parsed from the doc's audio_url. Nothing is downloaded or
/// hosted: playback is YouTube's own embedded player. Renders nothing (zero
/// height) when there are no videos.
class OfficialYouTubeCard extends StatefulWidget {
  const OfficialYouTubeCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<OfficialYouTubeCard> createState() => _OfficialYouTubeCardState();
}

class _OfficialYouTubeCardState extends State<OfficialYouTubeCard> {
  List<Map<String, dynamic>> _videos = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('kind', isEqualTo: 'youtube')
          .where('is_active', isEqualTo: true)
          .get();
      final items = snap.docs
          .map((d) => {...d.data(), 'id': d.id})
          .where((m) =>
              YoutubePlayerController.convertUrlToId(
                  (m['audio_url'] ?? '').toString().trim()) !=
              null)
          .toList();
      items.sort((a, b) => ((a['sort_order'] ?? 0) as num)
          .compareTo((b['sort_order'] ?? 0) as num));
      if (mounted) setState(() => _videos = items);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_videos.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final v in _videos)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _YouTubeItem(
                key: ValueKey(v['id']),
                title: (v['title'] ?? '').toString(),
                artist: (v['artist_label'] ?? '').toString(),
                videoId: YoutubePlayerController.convertUrlToId(
                        (v['audio_url'] ?? '').toString().trim()) ??
                    '',
              ),
            ),
        ],
      ),
    );
  }
}

class _YouTubeItem extends StatefulWidget {
  const _YouTubeItem({
    super.key,
    required this.title,
    required this.artist,
    required this.videoId,
  });

  final String title;
  final String artist;
  final String videoId;

  @override
  State<_YouTubeItem> createState() => _YouTubeItemState();
}

class _YouTubeItemState extends State<_YouTubeItem> {
  late final YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: false,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        strictRelatedVideos: true,
      ),
    );
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.primary.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _t(16, theme.primaryText, w: FontWeight.w600)),
          if (widget.artist.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(widget.artist,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _t(12, theme.secondaryText)),
          ],
          const SizedBox(height: 4),
          Text("Official video from the artist's YouTube channel",
              style: _t(12, theme.secondaryText)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: YoutubePlayer(
              controller: _controller,
              aspectRatio: 16 / 9,
            ),
          ),
        ],
      ),
    );
  }
}
