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

import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import '/custom_code/widgets/sample_kit.dart';

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '/custom_code/actions/demo_guard.dart';
import '/custom_code/widgets/plan_comparison.dart';

// ---------- shared music-link helpers (same rules as the Profile Anthem picker) ----------

String pdfamNormUrl(String raw) {
  var t = raw.trim();
  if (t.isEmpty) return t;
  if (RegExp(r'^http://', caseSensitive: false).hasMatch(t)) {
    return 'https://${t.substring(7)}';
  }
  if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*://').hasMatch(t)) t = 'https://$t';
  return t;
}

/// 'apple_music' | 'spotify' | 'youtube', or null when the link is not allowed.
String? pdfamMusicService(String raw) {
  final u = Uri.tryParse(pdfamNormUrl(raw));
  if (u == null || u.scheme != 'https' || u.host.isEmpty) return null;
  final h = u.host.toLowerCase();
  if (h == 'music.apple.com') return 'apple_music';
  if (h == 'open.spotify.com' || h == 'spotify.link') return 'spotify';
  if (h == 'youtube.com' || h.endsWith('.youtube.com') || h == 'youtu.be') {
    return 'youtube';
  }
  return null;
}

IconData pdfamServiceIcon(String? service) {
  switch (service) {
    case 'apple_music':
      return Icons.library_music;
    case 'spotify':
      return Icons.queue_music;
    case 'youtube':
      return Icons.play_circle_outline;
  }
  return Icons.music_note;
}

String pdfamServiceName(String? service) {
  switch (service) {
    case 'apple_music':
      return 'Apple Music';
    case 'spotify':
      return 'Spotify';
    case 'youtube':
      return 'YouTube';
  }
  return 'Link';
}

/// Opens the exact link in the member's own app.
Future<void> pdfamOpenMusicLink(BuildContext context, String raw) async {
  final messenger = ScaffoldMessenger.of(context);
  final u = Uri.tryParse(pdfamNormUrl(raw));
  try {
    if (u == null ||
        !await launchUrl(u, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(
          const SnackBar(content: Text('This link could not be opened.')));
    }
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('This link could not be opened.')));
  }
}

/// Title + link picker dialog (Profile Anthem rules). Returns {title, url} or null.
Future<Map<String, String>?> pdfamPickMusicLink(
  BuildContext context, {
  String heading = 'Save a song or playlist',
  String okLabel = 'Save',
}) async {
  final title = TextEditingController();
  final url = TextEditingController();
  String err = '';
  InputDecoration dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: const Color(0xFFB9C2D6).withOpacity(0.7)),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
        labelStyle: const TextStyle(
            fontFamily: 'Inter', fontSize: 13, color: Color(0xFFB9C2D6)),
        counterStyle: const TextStyle(
            fontFamily: 'Inter', fontSize: 11, color: Color(0xFFB9C2D6)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Color(0xFFF5F1E6).withOpacity(0.2))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD4AF37))),
      );
  const white =
      TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFFF5F1E6));
  final res = await showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => PdfamDialog(
        backgroundColor: const Color(0xFF0C224A),
        title: Text(heading,
            style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                color: Color(0xFFF5F1E6),
                fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 340,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
                top: 12, bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                    controller: title,
                    maxLength: 80,
                    style: white,
                    decoration: dec('Title'),
                    onChanged: (_) {
                      if (err.isNotEmpty) set(() => err = '');
                    }),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                    controller: url,
                    maxLength: 300,
                    style: white,
                    decoration: dec('Link',
                        hint: 'Paste a YouTube, Spotify or Apple Music link'),
                    onChanged: (_) {
                      if (err.isNotEmpty) set(() => err = '');
                    }),
              ),
              if (err.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(err,
                      style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: Colors.redAccent)),
                ),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              if (title.text.trim().isEmpty) {
                set(() => err = 'Add a title.');
              } else if (pdfamMusicService(url.text) == null) {
                set(() =>
                    err = 'Use a link from YouTube, Spotify or Apple Music.');
              } else {
                Navigator.pop(ctx, {
                  'title': title.text.trim(),
                  'url': pdfamNormUrl(url.text),
                });
              }
            },
            child:
                Text(okLabel, style: const TextStyle(color: Color(0xFFD4AF37))),
          ),
        ],
      ),
    ),
  );
  title.dispose();
  url.dispose();
  return res;
}

/// Opens the member's own music app. PDFAM hosts none of these songs.
/// Also lists the member's own saved songs/playlists (users/{uid}/savedSongs).
class ConnectYourMusicCard extends StatefulWidget {
  const ConnectYourMusicCard({
    super.key,
    this.width,
    this.height,
    this.query = '',
  });

  final double? width;
  final double? height;
  final String query;

  @override
  State<ConnectYourMusicCard> createState() => _ConnectYourMusicCardState();
}

class _ConnectYourMusicCardState extends State<ConnectYourMusicCard> {
  bool _plus = false;
  bool _busy = false;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _songs = [];
  final List<StreamSubscription> _subs = [];

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    final uid = _uid;
    if (uid == null) return;
    final db = FirebaseFirestore.instance;
    _subs.add(db.collection('accountTiers').doc(uid).snapshots().listen((s) {
      if (mounted) {
        setState(() =>
            _plus = pdfamHasPlus((s.data()?['tier'] ?? 'free').toString()));
      }
    }, onError: (_) {}));
    _subs.add(db
        .collection('users')
        .doc(uid)
        .collection('savedSongs')
        .snapshots()
        .listen((s) {
      final docs = [...s.docs];
      int ms(QueryDocumentSnapshot<Map<String, dynamic>> d) {
        final t = d.data()['created_at'];
        return t is Timestamp ? t.millisecondsSinceEpoch : 1 << 50;
      }

      docs.sort((a, b) => ms(a).compareTo(ms(b)));
      if (mounted) setState(() => _songs = docs);
    }, onError: (_) {}));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _addSong() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    if (_uid == null || _busy) return;
    if (!_plus && _songs.isNotEmpty) {
      pdfamPlans(context);
      return;
    }
    final picked = await pdfamPickMusicLink(context);
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('addSavedSong')
          .call({'title': picked['title'], 'url': picked['url']});
      _snack('Song saved');
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'resource-exhausted' && mounted) {
        pdfamPlans(context);
      } else {
        _snack(e.message ?? 'Could not save that song.');
      }
    } catch (_) {
      _snack('Could not save that song.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _deleteSong(String id) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('deleteSavedSong')
          .call({'id': id});
    } catch (_) {
      _snack('Could not remove that song.');
    }
  }

  Widget _btn(BuildContext context, FlutterFlowTheme theme, IconData icon,
      String label, String url) {
    return Expanded(
      child: GestureDetector(
        onTap: () => pdfamOpenMusicLink(context, url),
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

  Widget _songRow(
      FlutterFlowTheme theme, QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final service = (m['service'] ?? '').toString();
    final title = (m['title'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        decoration: BoxDecoration(
          color: theme.tertiary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () =>
                  pdfamOpenMusicLink(context, (m['url'] ?? '').toString()),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Row(children: [
                  Icon(pdfamServiceIcon(service),
                      color: theme.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title,
                        maxLines: 2,
                        style: _t(14, theme.primaryText, w: FontWeight.w600)),
                  ),
                ]),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline,
                size: 20, color: theme.secondaryText),
            onPressed: () => _deleteSong(d.id),
          ),
        ]),
      ),
    );
  }

  Widget _sample(String key, String title) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
        decoration: pdfamSampleBox(),
        child: Row(children: [
          pdfamSamplePill('Sample'),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () => pdfamSampleInfo(
                  context,
                  'Sample link \u00b7 Only visible to you',
                  'Save your own Apple Music, Spotify or YouTube link and it opens here in your own app.'),
              child:
                  Text(title, maxLines: 2, style: _t(12.5, Color(0xFFF5F1E6))),
            ),
          ),
          pdfamSampleAction(Icons.swap_horiz, 'Replace', _addSong,
              iconOnly: true),
          pdfamSampleAction(Icons.delete_outline, 'Delete',
              () => PdfamSampleStore.dismiss(key),
              iconOnly: true),
        ]),
      );

  bool _match(String text) =>
      widget.query.isEmpty || text.toLowerCase().contains(widget.query);

  Widget _samples() => PdfamSamplesOn(builder: (context, show) {
        PdfamSampleStore.real('music_soul', _songs.isNotEmpty);
        PdfamSampleStore.real('music_jazz', _songs.isNotEmpty);
        const soul = 'Sunday Soul & Family Classics \u2014 Apple Music';
        const jazz = 'Smooth Evening Jazz Mix \u2014 Spotify';
        return Column(children: [
          if (show('music_soul') && _match(soul)) _sample('music_soul', soul),
          if (show('music_jazz') && _match(jazz)) _sample('music_jazz', jazz),
        ]);
      });

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(14),
          decoration: pdfamSampleBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Bring Your Own Music',
                  style: _t(15, theme.primaryText, w: FontWeight.w700)),
              Text('(Apple Music, Spotify & YouTube)',
                  style: _t(12.5, theme.secondaryText)),
              if (_uid != null) ...[
                for (final d in _songs)
                  if (_match((d.data()['title'] ?? '').toString()))
                    _songRow(theme, d),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _busy ? null : _addSong,
                  child: Container(
                    height: 42,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: const Color(0xFFD4AF37),
                        borderRadius: BorderRadius.circular(10)),
                    child: Text('+  Save a Song or Playlist',
                        style: _t(13.5, const Color(0xFF060E1F),
                            w: FontWeight.w800)),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text("Opens your own app. PDFAM doesn't host these songs.",
                  style: _t(11, theme.secondaryText)),
            ],
          ),
        ),
        _samples(),
      ]),
    );
  }
}
