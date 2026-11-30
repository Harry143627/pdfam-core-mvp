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

import 'package:url_launcher/url_launcher.dart';

/// Opens the member's own music app. PDFAM hosts none of these songs.
class ConnectYourMusicCard extends StatelessWidget {
  const ConnectYourMusicCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  Future<void> _open(BuildContext context, String url) async {
    final ok =
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that app right now.')),
      );
    }
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Widget _btn(BuildContext context, FlutterFlowTheme theme, IconData icon,
      String label, String url) {
    return Expanded(
      child: PdfamTapEffect(
        onTap: () => _open(context, url),
        borderRadius: 14.0,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: theme.tertiary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.primary.withOpacity(0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: theme.primary, size: 24),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    style: _t(13, theme.primaryText, w: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SizedBox(
      width: width ?? double.infinity,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.primary.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Connect Your Music / Tribute Songs',
                maxLines: 2,
                style: _t(17, theme.primaryText, w: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
                'Play full gospel and tribute songs from your own subscription.',
                style: _t(13, theme.secondaryText)),
            const SizedBox(height: 14),
            Row(
              children: [
                _btn(context, theme, Icons.library_music, 'Apple Music',
                    'https://music.apple.com/us/search?term=gospel'),
                const SizedBox(width: 10),
                _btn(context, theme, Icons.queue_music, 'Spotify',
                    'https://open.spotify.com/search/gospel'),
                const SizedBox(width: 10),
                _btn(context, theme, Icons.play_circle_outline, 'YouTube',
                    'https://www.youtube.com/results?search_query=gospel+tribute+songs'),
              ],
            ),
            const SizedBox(height: 12),
            Text("Opens your own app. PDFAM doesn't host these songs.",
                style: _t(12, theme.secondaryText)),
          ],
        ),
      ),
    );
  }
}
