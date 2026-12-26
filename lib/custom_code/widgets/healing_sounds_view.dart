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

import '/custom_code/widgets/sample_kit.dart';
import '/custom_code/widgets/soundscape_mixer_panel.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '/custom_code/actions/soundscape_stop_all.dart';
import '/custom_code/widgets/connect_your_music_card.dart';
import '/custom_code/widgets/plan_comparison.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

const List<(String, String)> _genres = [
  ('hiphop', 'Hip-Hop'),
  ('rnb_soul', 'R&B / Soul'),
  ('jazz', 'Jazz'),
  ('gospel', 'Gospel'),
  ('islamic', 'Islamic'),
  ('calm', 'Calm'),
  ('classical', 'Classical & Instrumental'),
];

const Map<String, String> _sheetNames = {
  'gospel': 'Gospel / Christian',
  'calm': 'Universal Calm',
};

/// Kept for the session so reopening a genre is instant.
Map<String, dynamic>? _catalog;

Future<Map<String, dynamic>> _loadCatalog() async {
  final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
      .httpsCallable('listSounds')
      .call();
  return _catalog = Map<String, dynamic>.from(r.data as Map);
}

Future<void> _open(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// Sounds: genre pills and the featured track.
class HealingSoundsView extends StatefulWidget {
  const HealingSoundsView({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<HealingSoundsView> createState() => _HealingSoundsViewState();
}

class _HealingSoundsViewState extends State<HealingSoundsView> {
  Map<String, dynamic>? _featured;
  String _q = '';
  bool _mine = false;

  bool _match(String text) => _q.isEmpty || text.toLowerCase().contains(_q);

  Widget _pill(String id, String label, {bool on = false}) => GestureDetector(
        onTap: on
            ? null
            : () => showModalBottomSheet<void>(
                  context: context,
                  useRootNavigator: true,
                  useSafeArea: true,
                  isScrollControlled: true,
                  backgroundColor: _navy,
                  shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20))),
                  builder: (_) => _GenreSheet(id, _sheetNames[id] ?? label),
                ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: on ? _gold : _card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withOpacity(0.35)),
          ),
          child: Text(label,
              style:
                  _t(13, on ? _navy : Color(0xFFF5F1E6), w: FontWeight.w600)),
        ),
      );

  @override
  void initState() {
    super.initState();
    _loadCatalog().then((c) {
      final f = c['featured'];
      if (mounted && f is Map) {
        setState(() => _featured = Map<String, dynamic>.from(f));
      }
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final f = _featured ?? const <String, dynamic>{};
    final title = (f['title'] ?? 'Tell Me, How Is Heaven').toString();
    final artist = (f['subtitle'] ?? 'May the Lord Studio').toString();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 10),
      Row(children: [
        pdfamTitle('Sounds', 26),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 46,
            child: Material(
              color: Colors.transparent,
              child: TextField(
                onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                style: _t(14, Color(0xFFF5F1E6)),
                decoration: InputDecoration(
                  hintText: 'Search',
                  hintStyle: _t(13, _muted),
                  isDense: true,
                  prefixIcon: const Icon(Icons.search, color: _gold, size: 18),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 34, minHeight: 46),
                  filled: true,
                  fillColor: _card,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(21),
                      borderSide: BorderSide(color: _gold.withOpacity(0.35))),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(21),
                      borderSide: const BorderSide(color: _gold)),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: 'Ambient mixer',
          child: GestureDetector(
            onTap: () => pdfamOpenMixer(context),
            child: const Icon(Icons.settings_outlined, color: _gold, size: 24),
          ),
        ),
        const SizedBox(width: 6),
        const HelpHeadsetButton(),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x59D4AF37))),
        child: Row(children: [
          for (final (mine, label) in const [
            (false, 'PDFAM Sounds'),
            (true, 'My Connected Music')
          ])
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _mine = mine),
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                      color: _mine == mine ? _gold : Colors.transparent,
                      borderRadius: BorderRadius.circular(9)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        maxLines: 1,
                        style: _t(13, _mine == mine ? _navy : _muted,
                            w: FontWeight.w700)),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      if (!_mine)
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (_q.isEmpty) _pill('all', 'All', on: true),
          for (final (id, label) in _genres)
            if (_match(label)) _pill(id, label),
        ]),
      if (!_mine && _match('$title $artist')) ...[
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          decoration: pdfamSampleBox(),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: const BoxDecoration(
                  color: _gold,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(8))),
              child: Text('Featured Tribute Track',
                  style: _t(11.5, _navy, w: FontWeight.w800)),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 44; i++)
                      Container(
                          width: 3,
                          height: 6.0 + (i * 17 % 33),
                          color: _gold.withOpacity(0.75)),
                  ]),
            ),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: _t(16, Color(0xFFF5F1E6), w: FontWeight.w700)),
            Text(artist, style: _t(12.5, _muted)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _open(
                  (f['url'] ?? 'https://www.youtube.com/watch?v=XTK36WhFftM')
                      .toString()),
              child: const CircleAvatar(
                  radius: 22,
                  backgroundColor: _gold,
                  child: Icon(Icons.play_arrow, color: _navy, size: 26)),
            ),
            const SizedBox(height: 6),
            Text('03:59', style: _t(11, _muted)),
          ]),
        ),
      ],
      if (_mine) ConnectYourMusicCard(query: _q),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
            child: Text('May your favorite songs bring you peace today.',
                textAlign: TextAlign.center, style: _t(12.5, _muted))),
      ),
    ]);
  }
}

class _GenreSheet extends StatefulWidget {
  const _GenreSheet(this.id, this.label);
  final String id, label;
  @override
  State<_GenreSheet> createState() => _GenreSheetState();
}

class _GenreSheetState extends State<_GenreSheet> {
  final SoundscapeEngine engine = SoundscapeEngine.instance;
  Map<String, dynamic>? _genre;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = '');
    try {
      final c = _catalog ?? await _loadCatalog();
      final g = (c['genres'] as Map)[widget.id];
      if (g == null) {
        _catalog = null;
        throw StateError('missing');
      }
      if (mounted) setState(() => _genre = Map<String, dynamic>.from(g as Map));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load these sounds. Tap to retry.');
      }
    }
  }

  /// Hosted audio plays here; tapping the playing item pauses it.
  Future<void> _play(List<String> urls, int i) async {
    if (urls.join('|') != engine.urls.join('|')) {
      await engine.loadPlaylist(urls, i);
      await engine.playPause();
    } else if (engine.currentIndex.value == i) {
      await engine.playPause();
    } else {
      await engine.playIndex(i);
    }
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    final picked = await pdfamPickMusicLink(context);
    if (picked == null || !mounted) return;
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('addSavedSong')
          .call({
        'title': picked['title'],
        'url': picked['url'],
        'genre': widget.id
      });
    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      if (e.code == 'resource-exhausted') {
        pdfamPlans(context);
      } else {
        setState(() => _error = e.message ?? 'Could not save that link.');
      }
    }
  }

  Widget _row(IconData icon, String title, String subtitle, IconData trail,
          VoidCallback onTap) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.3)),
              gradient: pdfamCardGradient),
          child: Row(children: [
            Icon(icon, color: _gold, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: _t(14.5, Color(0xFFF5F1E6), w: FontWeight.w600)),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, style: _t(12, _muted)),
                  ]),
            ),
            Icon(trail, color: _gold, size: 20),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final e in (_genre?['items'] as List? ?? const []))
        Map<String, dynamic>.from(e as Map)
    ];
    final audio = [
      for (final m in items)
        if (m['kind'] == 'audio') m['url'].toString()
    ];
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Row(children: [
            Expanded(
                child: Text(widget.label,
                    style: _t(20, Color(0xFFF5F1E6), w: FontWeight.w700))),
            IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: _gold)),
          ]),
          if (_genre != null) ...[
            const SizedBox(height: 4),
            Text((_genre!['reflection'] ?? '').toString(),
                style: _t(14, const Color(0xFFE8C96A))
                    .copyWith(fontStyle: FontStyle.italic, height: 1.4)),
            const SizedBox(height: 20),
          ],
          if (_genre == null && _error.isEmpty)
            const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(color: _gold))),
          if (_error.isNotEmpty)
            TextButton(
                onPressed: _load, child: Text(_error, style: _t(13, _muted))),
          for (final m in items)
            if (m['kind'] == 'audio')
              ValueListenableBuilder<bool>(
                valueListenable: engine.isPlaying,
                builder: (_, playing, __) {
                  final i = audio.indexOf(m['url'].toString());
                  final on = playing &&
                      engine.urls.join('|') == audio.join('|') &&
                      engine.currentIndex.value == i;
                  return _row(
                      Icons.music_note,
                      m['title'].toString(),
                      (m['subtitle'] ?? '').toString(),
                      on ? Icons.pause : Icons.play_arrow,
                      () => _play(audio, i));
                },
              )
            else
              _row(
                  pdfamServiceIcon(pdfamMusicService(m['url'].toString())),
                  m['title'].toString(),
                  (m['subtitle'] ?? '').toString(),
                  Icons.open_in_new,
                  () => _open(m['url'].toString())),
          if (uid != null) ...[
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('savedSongs')
                  .where('genre', isEqualTo: widget.id)
                  .snapshots(),
              builder: (_, s) => Column(children: [
                for (final d in s.data?.docs ?? [])
                  _row(
                      pdfamServiceIcon((d.data()['service'] ?? '').toString()),
                      (d.data()['title'] ?? '').toString(),
                      'Saved by you',
                      Icons.open_in_new,
                      () => _open((d.data()['url'] ?? '').toString())),
              ]),
            ),
            OutlinedButton(
              onPressed: _save,
              style: OutlinedButton.styleFrom(
                  foregroundColor: _gold,
                  minimumSize: const Size.fromHeight(48),
                  side: BorderSide(color: _gold.withOpacity(0.5)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16))),
              child: const Text('+ Save a Song or Playlist here'),
            ),
          ],
        ],
      ),
    );
  }
}
