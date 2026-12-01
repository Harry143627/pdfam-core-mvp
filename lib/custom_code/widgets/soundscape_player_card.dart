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

import '/custom_code/actions/demo_guard.dart';
import '/custom_code/actions/soundscape_stop_all.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Dashboard "Healing Sounds" player.
///
/// - Tracks: Firestore soundscapeTracks where kind == "track", is_active ==
/// true. - Genre chips are built from the tracks' "genre" values (new genres
/// appear automatically), in a preferred order. - The heart saves the current
/// genre + track as the loved one's favorite (users.loved_one_genre,
/// users.loved_one_track_id). The player opens on it.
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

  static const List<String> _preferredOrder = [
    'Classical / Piano',
    'Hip-Hop & Soul Beats',
    'R&B / Neo-Soul',
    'Jazz',
    'Rock & Americana',
    'Nature Ambience',
    'Gospel',
    'Islamic',
    'Universal Mindfulness',
  ];

  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _list = [];
  List<String> _genres = ['All'];
  String _genre = 'All';
  bool _loading = true;

  String _favGenre = '';
  String _favTrackId = '';

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    try {
      final uid = _uid;
      if (uid != null) {
        final u =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final d = u.data() ?? {};
        _favGenre = (d['loved_one_genre'] ?? '').toString();
        _favTrackId = (d['loved_one_track_id'] ?? '').toString();
      }

      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('kind', isEqualTo: 'track')
          .where('is_active', isEqualTo: true)
          .get();
      // Playable audio tracks only: never "youtube" docs.
      final items = snap.docs
          .map((d) => {...d.data(), 'id': d.id})
          .where((m) => (m['kind'] ?? 'track').toString() == 'track')
          .where((m) => (m['audio_url'] ?? '').toString().trim().isNotEmpty)
          .toList();
      items.sort((a, b) => ((a['sort_order'] ?? 0) as num)
          .compareTo((b['sort_order'] ?? 0) as num));
      _all = items;

      final found = <String>{
        for (final m in items)
          if ((m['genre'] ?? '').toString().trim().isNotEmpty)
            (m['genre']).toString().trim(),
        // The Gospel pill is always offered, even before tracks exist.
        'Gospel',
      };
      final ordered = <String>[
        ..._preferredOrder.where(found.contains),
        ...(found.where((g) => !_preferredOrder.contains(g)).toList()..sort()),
      ];
      _genres = ['All', ...ordered];

      final startGenre = _genres.contains(_favGenre) ? _favGenre : 'All';
      await _applyGenre(startGenre);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  /// Gospel playlist: genre == "Gospel", kind == "track", is_active == true,
  /// ordered by sort_order. Never falls back to the "All" playlist.
  Future<List<Map<String, dynamic>>> _loadGospel() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('genre', isEqualTo: 'Gospel')
          .where('kind', isEqualTo: 'track')
          .where('is_active', isEqualTo: true)
          .get();
      final items = snap.docs
          .map((d) => {...d.data(), 'id': d.id})
          .where((m) => (m['audio_url'] ?? '').toString().trim().isNotEmpty)
          .toList();
      items.sort((a, b) => ((a['sort_order'] ?? 0) as num)
          .compareTo((b['sort_order'] ?? 0) as num));
      return items;
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  Future<void> _applyGenre(String g, {bool fromUser = false}) async {
    final isGospel = g == 'Gospel';
    final list = isGospel
        ? await _loadGospel()
        : g == 'All'
            ? _all
            : _all
                .where((m) => (m['genre'] ?? '').toString().trim() == g)
                .toList();
    if (fromUser && list.isEmpty && !isGospel) {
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
      var start = 0;
      if (!fromUser && _favTrackId.isNotEmpty) {
        final i = list.indexWhere((m) => m['id'] == _favTrackId);
        if (i >= 0) start = i;
      }
      await engine.loadPlaylist(urls, start);
      if (fromUser && wasPlaying && urls.isNotEmpty) {
        await engine.playPause();
      }
    }
  }

  Future<void> _toggleFavorite(Map<String, dynamic>? track) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final uid = _uid;
    if (uid == null || track == null) return;
    final id = track['id'].toString();
    final isFav = id == _favTrackId;
    final newGenre = isFav ? '' : (track['genre'] ?? '').toString();
    final newId = isFav ? '' : id;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'loved_one_genre': newGenre,
        'loved_one_track_id': newId,
      });
      setState(() {
        _favGenre = newGenre;
        _favTrackId = newId;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isFav
              ? 'Removed from your loved one\'s favorites'
              : 'Saved as your loved one\'s favorite'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not save right now. Please try again.')),
        );
      }
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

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
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.primary.withOpacity(0.35)),
            ),
            child: ValueListenableBuilder<int>(
              valueListenable: engine.currentIndex,
              builder: (context, index, _) {
                final hasTrack = _list.isNotEmpty && index < _list.length;
                final track = hasTrack ? _list[index] : null;
                final isFav =
                    track != null && track['id'].toString() == _favTrackId;
                final gospelEmpty =
                    !_loading && _genre == 'Gospel' && _list.isEmpty;
                final title = track != null
                    ? (track['title'] ?? '').toString()
                    : (_loading
                        ? 'Loading sounds…'
                        : (gospelEmpty
                            ? 'Gospel tracks coming soon'
                            : 'Choose a sound'));
                final subtitle = track != null
                    ? '${track['artist_label'] ?? ''} · ${track['genre'] ?? ''}'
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
                                colors: [theme.primary, theme.secondary]),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.music_note,
                              color: theme.primaryBackground, size: 28),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(16, theme.primaryText,
                                      w: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(12, theme.secondaryText)),
                              if (isFav) ...[
                                const SizedBox(height: 4),
                                Text('Your loved one\'s favorite',
                                    style: _t(11, theme.primary,
                                        w: FontWeight.w600)),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Save as your loved one\'s favorite',
                          onPressed: () => _toggleFavorite(track),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          constraints:
                              const BoxConstraints(minWidth: 36, minHeight: 36),
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            size: 22,
                            color: isFav ? theme.primary : theme.secondaryText,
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
                                          style: _t(12, theme.secondaryText)),
                                      const Spacer(),
                                      Text(_fmt(dur),
                                          style: _t(12, theme.secondaryText)),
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
                        Widget side(IconData ic, double sz, Color c,
                                VoidCallback onTap) =>
                            Expanded(
                              child: IconButton(
                                onPressed: onTap,
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                    minWidth: 36, minHeight: 44),
                                icon: Icon(ic, size: sz, color: c),
                              ),
                            );
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            side(
                                Icons.shuffle,
                                22,
                                engine.shuffle
                                    ? theme.primary
                                    : theme.secondaryText,
                                () => setState(
                                    () => engine.shuffle = !engine.shuffle)),
                            side(Icons.skip_previous, 26, theme.primaryText,
                                () => engine.previous()),
                            PdfamTapEffect(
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
                              borderRadius: 999.0,
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                      colors: [theme.primary, theme.secondary]),
                                ),
                                child: Icon(
                                  playing ? Icons.pause : Icons.play_arrow,
                                  size: 34,
                                  color: theme.primaryBackground,
                                ),
                              ),
                            ),
                            side(Icons.skip_next, 26, theme.primaryText,
                                () => engine.next()),
                            side(
                                Icons.repeat,
                                22,
                                engine.repeatOne
                                    ? theme.primary
                                    : theme.secondaryText,
                                () => setState(() =>
                                    engine.repeatOne = !engine.repeatOne)),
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
          _EdgeToEdge(
            height: 40,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.only(right: 48),
                child: Row(
                  children: _genres.map((g) {
                    final selected = g == _genre;
                    final isFavGenre = g == _favGenre && g != 'All';
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: PdfamTapEffect(
                        onTap: () => _applyGenre(g, fromUser: true),
                        borderRadius: 12.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 9),
                          decoration: BoxDecoration(
                            color: selected ? theme.primary : theme.tertiary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isFavGenre) ...[
                                Icon(Icons.favorite,
                                    size: 12,
                                    color: selected
                                        ? theme.primaryBackground
                                        : theme.primary),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                g,
                                maxLines: 1,
                                softWrap: false,
                                style: _t(
                                    12,
                                    selected
                                        ? theme.primaryBackground
                                        : theme.secondaryText,
                                    w: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          // Gospel section: official artist video(s), below the player card.
          if (_genre == 'Gospel') ...[
            const SizedBox(height: 14),
            const OfficialYouTubeCard(),
          ],
        ],
      ),
    );
  }
}

/// Lets its child extend from the card's left edge to the right edge of the
/// screen (past the page padding) so the pill row scrolls edge to edge.
class _EdgeToEdge extends StatefulWidget {
  const _EdgeToEdge({required this.child, required this.height});
  final Widget child;
  final double height;

  @override
  State<_EdgeToEdge> createState() => _EdgeToEdgeState();
}

class _EdgeToEdgeState extends State<_EdgeToEdge> {
  final GlobalKey _key = GlobalKey();
  double _extra = 0;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _key.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize && mounted) {
        final sw = MediaQuery.of(context).size.width;
        final right = box.localToGlobal(Offset.zero).dx + box.size.width;
        final extra = (sw - right).clamp(0.0, 64.0);
        if ((extra - _extra).abs() > 0.5) setState(() => _extra = extra);
      }
    });
    return LayoutBuilder(builder: (context, c) {
      return SizedBox(
        key: _key,
        width: double.infinity,
        height: widget.height,
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: 0,
          maxWidth: double.infinity,
          child: SizedBox(
            width: c.maxWidth + _extra,
            height: widget.height,
            child: widget.child,
          ),
        ),
      );
    });
  }
}
