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
import 'package:url_launcher/url_launcher.dart';

/// Official artist videos. The channel blocks embedding, so nothing is
/// embedded: the card shows YouTube's public thumbnail and opens the video
/// in the YouTube app. Nothing is downloaded or hosted.
///
/// Reads soundscapeTracks where kind == "youtube" and is_active == true. The
/// video id is parsed from the doc's audio_url. Renders nothing when there
/// are no videos.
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

String? _pdfamYoutubeId(String url) {
  final u = url.trim();
  if (u.isEmpty) return null;
  final m = RegExp(
          r'(?:youtu\.be/|youtube\.com/(?:watch\?(?:.*&)?v=|embed/|shorts/|live/|v/))([A-Za-z0-9_-]{11})')
      .firstMatch(u);
  if (m != null) return m.group(1);
  if (RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(u)) return u;
  return null;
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
          .where(
              (m) => _pdfamYoutubeId((m['audio_url'] ?? '').toString()) != null)
          .toList();
      items.sort((a, b) => ((a['sort_order'] ?? 0) as num)
          .compareTo((b['sort_order'] ?? 0) as num));
      final featured = items.indexWhere((m) => (m['title'] ?? '')
          .toString()
          .toLowerCase()
          .replaceAll(',', '')
          .contains('tell me how is heaven'));
      if (featured > 0) items.insert(0, items.removeAt(featured));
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
                url: (v['audio_url'] ?? '').toString().trim(),
                videoId:
                    _pdfamYoutubeId((v['audio_url'] ?? '').toString()) ?? '',
              ),
            ),
        ],
      ),
    );
  }
}

class _YouTubeItem extends StatelessWidget {
  const _YouTubeItem({
    super.key,
    required this.title,
    required this.artist,
    required this.url,
    required this.videoId,
  });

  final String title;
  final String artist;
  final String url;
  final String videoId;

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(url.startsWith('http')
        ? url
        : 'https://www.youtube.com/watch?v=$videoId');
    var ok = false;
    if (uri != null) {
      try {
        ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open YouTube.')));
    }
  }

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
          Text('Featured song',
              style: _t(12, theme.primary, w: FontWeight.w700)),
          const SizedBox(height: 10),
          PdfamTapEffect(
            onTap: () => _open(context),
            borderRadius: 12.0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      'https://img.youtube.com/vi/$videoId/hqdefault.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: theme.primaryBackground),
                    ),
                    Container(color: Colors.black.withOpacity(0.25)),
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.primary, width: 2),
                        ),
                        child: Icon(Icons.play_arrow_rounded,
                            color: theme.primary, size: 36),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(title,
              softWrap: true,
              style: _t(16, theme.primaryText, w: FontWeight.w600)),
          if (artist.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(artist, softWrap: true, style: _t(12, theme.secondaryText)),
          ],
          const SizedBox(height: 4),
          Text("Official video on May the Lord Studio's YouTube channel",
              style: _t(12, theme.secondaryText)),
          const SizedBox(height: 12),
          PdfamTapEffect(
            onTap: () => _open(context),
            borderRadius: 14.0,
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                color: theme.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text('Watch on YouTube',
                  style: _t(15, theme.primaryBackground, w: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
