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

import '/custom_code/widgets/chat_center.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

/// Profile Customization Studio output on the Legacy Page: Profile Anthem,
/// Pass-It-On cards, Daily Poll and Story Reels, ordered and toggled by
/// profileLayout/{uid}. Bio and interests are drawn by the page header.
/// Items the viewer can't read are simply absent. No like / comment / repost
/// counters anywhere.
class ProfileSections extends StatefulWidget {
  const ProfileSections(
      {super.key, this.width, this.height, this.uid, this.handle});

  final double? width;
  final double? height;
  final String? uid;
  final String? handle;

  @override
  State<ProfileSections> createState() => _ProfileSectionsState();
}

const _kGold = Color(0xFFE5C185);
const _kCard = Color(0xFF1B2350);
const _kMuted = Color(0xFFA0A5C2);
const _kNavy = Color(0xFF0B1030);
const _kKeys = ['bio', 'interests', 'reels', 'anthem', 'cards', 'polls'];

/// Public page link used by every Share action (never a raw file URL).
String pdfamPageLink(String handle, [String uid = '']) {
  final name = handle.trim().replaceFirst(RegExp(r'^@+'), '');
  return Uri(
          scheme: 'pdfam',
          host: 'pdfam.com',
          path: '/public-profile',
          queryParameters:
              name.isEmpty ? {'targetUid': uid} : {'targetHandle': name})
      .toString();
}

const Map<String, String> _kSectionSubs = {
  'Pass-It-On':
      'Photo keepsake notes and advice your loved ones can keep and share',
  'Story Reels': 'Short photo or video moments up to 30 seconds',
};

TextStyle _ts(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

String pdfamFmtDur(int secs) {
  final s = secs < 0 ? 0 : secs;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

Future<void> pdfamShareText(BuildContext context, String text) async {
  try {
    await Share.share(text);
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Copied to share')));
    }
  }
}

Future<void> pdfamReportItem(
    BuildContext context, String ownerUid, String itemId) async {
  final me = FirebaseAuth.instance.currentUser?.uid ?? '';
  String reason = 'Inappropriate';
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => _PdfamAlert(
        title: const Text('Report this content'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final r in const [
            'Inappropriate',
            'Spam',
            'Harassment',
            'Other'
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                  reason == r
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _kGold),
              title: Text(r),
              onTap: () => set(() => reason = r),
            ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Report')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  try {
    await FirebaseFirestore.instance
        .collection('contentReports')
        .add(<String, dynamic>{
      'reporter_uid': me,
      'owner_uid': ownerUid,
      'item_path': 'profileItems/$ownerUid/items/$itemId',
      'reason': reason,
      'created_at': FieldValue.serverTimestamp(),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Thanks, we'll review this.")));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not send your report. Please try again.')));
    }
  }
}

Future<bool> pdfamBlockMember(BuildContext context, String ownerUid) async {
  final me = FirebaseAuth.instance.currentUser?.uid ?? '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => _PdfamAlert(
      title: const Text('Block this member?'),
      content: const Text(
          'They will be removed from your followers and cannot follow you.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Block')),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(me)
        .collection('blocked')
        .doc(ownerUid)
        .set(<String, dynamic>{'created_at': FieldValue.serverTimestamp()});
    final fns = FirebaseFunctions.instanceFor(region: 'us-central1');
    await fns
        .httpsCallable('unfollowOrRemove')
        .call(<String, dynamic>{'otherUid': ownerUid});
    try {
      await fns
          .httpsCallable('removeFromLegacyCircle')
          .call(<String, dynamic>{'memberUid': ownerUid});
    } catch (_) {}
    pdfamSyncBlock(ownerUid, true);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Blocked')));
    }
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not block. Please try again.')));
    }
    return false;
  }
}

class _ProfileSectionsState extends State<ProfileSections> {
  final _db = FirebaseFirestore.instance;
  final Map<String, Map<String, dynamic>> _pub = {};
  final Map<String, Map<String, dynamic>> _circ = {};
  final List<StreamSubscription> _subs = [];
  Map<String, dynamic> _layout = {};
  String _handle = '';
  String _photo = '';

  String get _uid => (widget.uid ?? '').trim();
  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';
  bool _sampleDataReady = false;
  Widget _sample(String section) {
    if (!_isOwner || !_sampleDataReady) return const SizedBox.shrink();
    return PdfamSamples(
        uid: _uid,
        section: section,
        preview: true,
        replace: () {
          Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (ctx) => Scaffold(
                  backgroundColor: _kNavy,
                  appBar: AppBar(
                      backgroundColor: _kNavy,
                      foregroundColor: Colors.white,
                      title: const Text('Profile Studio')),
                  body: SafeArea(
                      child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: ProfileStudio(replaceSection: section))))));
        });
  }

  bool get _isOwner => _uid.isNotEmpty && _uid == _me;

  @override
  void initState() {
    super.initState();
    _handle = (widget.handle ?? '').replaceFirst(RegExp(r'^@+'), '');
    if (_uid.isEmpty) return;
    final items = _db.collection('profileItems').doc(_uid).collection('items');
    _subs.add(_db
        .collection('profileLayout')
        .doc(_uid)
        .snapshots()
        .listen((s) => _set(() => _layout = s.data() ?? {}), onError: (_) {}));
    if (_isOwner) {
      _listen(items, _pub);
    } else {
      _listen(items.where('visibility', isEqualTo: 'public'), _pub);
      _listen(items.where('visibility', isEqualTo: 'circle'), _circ);
    }
    _db.collection('publicProfiles').doc(_uid).get().then((p) {
      _set(() {
        if (_handle.isEmpty) _handle = (p.data()?['handle'] ?? '').toString();
        _photo = (p.data()?['photo_url'] ?? '').toString();
      });
    }).catchError((_) {});
  }

  void _listen(
      Query<Map<String, dynamic>> q, Map<String, Map<String, dynamic>> into) {
    _subs.add(q.snapshots().listen((s) {
      _set(() {
        if (_isOwner) _sampleDataReady = true;
        into.clear();
        for (final d in s.docs) {
          into[d.id] = {...d.data(), '_id': d.id};
        }
      });
    }, onError: (_) {
      _set(() {
        into.clear();
        _sampleDataReady = false;
      });
    }));
  }

  void _set(VoidCallback f) {
    if (mounted) setState(f);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  bool _show(String key) => _layout['show_$key'] != false;

  List<String> get _order {
    final raw = _layout['order'];
    final out = <String>[];
    if (raw is List) {
      for (final k in raw) {
        if (_kKeys.contains(k) && !out.contains(k)) out.add(k.toString());
      }
    }
    for (final k in _kKeys) {
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  List<Map<String, dynamic>> _ofType(String type) {
    final l = [..._pub.values, ..._circ.values]
        .where((m) => m['type'] == type)
        .toList();
    int ms(Map<String, dynamic> m) {
      final t = m['created_at'];
      return t is Timestamp ? t.millisecondsSinceEpoch : 1 << 50;
    }

    l.sort((a, b) => ms(b).compareTo(ms(a)));
    return l;
  }

  Widget _heading(String title, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title, style: _ts(17, Colors.white, w: FontWeight.w700)),
                if (_kSectionSubs[title] != null)
                  Text(_kSectionSubs[title]!, style: _ts(12, _kMuted)),
              ])),
          if (trailing != null) trailing,
        ]),
      );

  Widget _block(String title, Widget child, {Widget? trailing}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _heading(title, trailing: trailing),
          child,
        ]),
      );

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _menu(String itemId) {
    if (_isOwner || _me.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: 28,
      height: 28,
      child: PopupMenuButton<String>(
        icon: const Icon(Icons.more_horiz, color: _kMuted, size: 20),
        padding: EdgeInsets.zero,
        onSelected: (v) {
          if (v == 'report') pdfamReportItem(context, _uid, itemId);
          if (v == 'block') pdfamBlockMember(context, _uid);
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'report', child: Text('Report')),
          PopupMenuItem(value: 'block', child: Text('Block user')),
        ],
      ),
    );
  }

  Widget _lock(Map<String, dynamic> m) => m['visibility'] == 'circle'
      ? const Padding(
          padding: EdgeInsets.only(right: 6),
          child: Icon(Icons.lock, color: _kGold, size: 14))
      : const SizedBox.shrink();

  // ---------- Profile Anthem ----------
  Future<void> _openAnthem(String url) async {
    var u = Uri.tryParse(url.trim());
    if (u != null && !u.hasScheme) u = Uri.tryParse('https://${url.trim()}');
    if (u == null || !['https', 'http'].contains(u.scheme) || u.host.isEmpty) {
      _snack('This link could not be opened.');
      return;
    }
    try {
      final ok = await launchUrl(u, mode: LaunchMode.externalApplication);
      if (!ok) _snack('This link could not be opened.');
    } catch (_) {
      _snack('This link could not be opened.');
    }
  }

  Widget _anthem() {
    final l = _ofType('anthem');
    if (l.isEmpty) return const SizedBox.shrink();
    final m = l.first;
    final url = (m['url'] ?? '').toString();
    final title = (m['title'] ?? '').toString();
    final artist = (m['artist'] ?? '').toString();
    return _block(
      'Profile Anthem',
      GestureDetector(
        onTap: () => _openAnthem(url),
        child: Container(
          height: 52,
          padding: const EdgeInsets.only(left: 14, right: 6),
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kGold.withOpacity(0.45)),
          ),
          child: Row(children: [
            _lock(m),
            Expanded(
              child: Text(
                  '\u{1F3B5} $title${artist.isEmpty ? '' : ' — $artist'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(14, Colors.white, w: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration:
                  const BoxDecoration(color: _kGold, shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow, color: _kNavy, size: 20),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.north_east, color: _kGold, size: 18),
            const SizedBox(width: 6),
            _menu('anthem'),
          ]),
        ),
      ),
    );
  }

  // ---------- Pass-It-On ----------
  Widget _cards() {
    final l = _ofType('card');
    if (l.isEmpty) return _sample('cards');
    return _block(
      'Pass-It-On',
      Column(children: [
        for (final m in l)
          Builder(builder: (context) {
            final img = (m['image_url'] ?? '').toString();
            final title = (m['title'] ?? '').toString();
            final body = (m['body'] ?? '').toString();
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              clipBehavior: Clip.antiAlias,
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kGold),
              ),
              decoration: BoxDecoration(
                color: _kCard,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (img.isNotEmpty)
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.network(img,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                Container(color: _kNavy)),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                      child: Row(children: [
                        _lock(m),
                        Expanded(
                          child: Text(title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _ts(17, _kGold, w: FontWeight.w700)),
                        ),
                        _menu(m['_id'].toString()),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: Text(body,
                          style: _ts(14, Colors.white.withOpacity(0.9))
                              .copyWith(height: 1.4)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => pdfamShareText(context,
                              '$title\n$body\n${pdfamPageLink(_handle, _uid)}'),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: _kGold.withOpacity(0.7)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('Share',
                              style: _ts(14, _kGold, w: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ]),
            );
          }),
      ]),
    );
  }

  // ---------- Daily Poll ----------
  Widget _polls() {
    final l = _ofType('poll');
    if (l.isEmpty) return const SizedBox.shrink();
    l.sort((a, b) =>
        (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));
    final current = l.first;
    final prev = l.skip(1).toList();
    return _block(
      'Daily Poll',
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _PollTile(
              key: ValueKey('poll_${current['_id']}'),
              ownerUid: _uid,
              poll: current,
              isOwner: _isOwner,
              menu: _menu(current['_id'].toString()),
              lock: _lock(current)),
          if (prev.isNotEmpty) ...[
            const SizedBox(height: 8),
            Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                iconColor: _kGold,
                collapsedIconColor: _kGold,
                title: Text('Previous polls',
                    style: _ts(14, _kGold, w: FontWeight.w600)),
                children: [
                  for (final p in prev)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _PollTile(
                          key: ValueKey('poll_${p['_id']}'),
                          ownerUid: _uid,
                          poll: p,
                          isOwner: _isOwner,
                          menu: _menu(p['_id'].toString()),
                          lock: _lock(p)),
                    ),
                ],
              ),
            ),
          ],
        ]),
      ),
    );
  }

  // ---------- Story Reels ----------
  void _openViewer(List<Map<String, dynamic>> l, int i) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PdfamReelViewer(
            items: l,
            start: i,
            ownerUid: _uid,
            ownerHandle: _handle,
            ownerPhoto: _photo,
            isOwner: _isOwner)));
  }

  Widget _reels() {
    final l = _ofType('reel');
    if (l.isEmpty) return _sample('reels');
    return _block(
      'Story Reels',
      SizedBox(
        height: 150,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: l.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) => GestureDetector(
            onTap: () => _openViewer(l, i),
            child: PdfamReelThumb(item: l[i], width: 110, height: 150),
          ),
        ),
      ),
      trailing: GestureDetector(
        onTap: () => _openViewer(l, 0),
        child: Text('View All (${l.length})',
            style: _ts(13, _kGold, w: FontWeight.w700)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final k in _order)
        if (_show(k))
          switch (k) {
            'anthem' => _anthem(),
            'cards' => _cards(),
            'polls' => _polls(),
            'reels' => _reels(),
            _ => const SizedBox.shrink(),
          },
    ]);
  }
}

// Reels uploaded without a poster still have a usable first frame.
class _VideoPoster extends StatefulWidget {
  const _VideoPoster(this.url, {super.key});
  final String url;
  @override
  State<_VideoPoster> createState() => _VideoPosterState();
}

class _VideoPosterState extends State<_VideoPoster> {
  VideoPlayerController? _player;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      final player = VideoPlayerController.networkUrl(Uri.parse(widget.url),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
      _player = player;
      await player.initialize();
      if (!mounted) return;
      await player.seekTo(const Duration(milliseconds: 100));
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      // The play control remains available if the poster cannot be decoded.
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    if (!_ready || player == null) return const SizedBox.shrink();
    return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox.fromSize(
            size: player.value.size, child: VideoPlayer(player)));
  }
}

/// Rounded vertical reel thumbnail: centered play icon and duration
/// (bottom-right) for videos, nothing extra for photos.
class PdfamReelThumb extends StatelessWidget {
  const PdfamReelThumb(
      {super.key,
      required this.item,
      required this.width,
      required this.height});
  final Map<String, dynamic> item;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isVideo = item['media_type'] == 'video';
    final thumb = (item['thumb_url'] ?? '').toString();
    final src = isVideo ? thumb : (item['media_url'] ?? '').toString();
    final videoUrl = (item['media_url'] ?? '').toString();
    final dur = (item['duration_sec'] as num?)?.toInt() ?? 0;
    final small = width < 80;
    return ClipRRect(
      borderRadius: BorderRadius.circular(small ? 10 : 14),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          Container(
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2A3470), Color(0xFF0B1030)])),
          ),
          if (src.isNotEmpty)
            Image.network(src,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          if (isVideo && src.isEmpty && videoUrl.isNotEmpty)
            _VideoPoster(videoUrl, key: ValueKey(videoUrl)),
          Center(
            child: Container(
              width: small ? 22 : 36,
              height: small ? 22 : 36,
              decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  shape: BoxShape.circle),
              child: Icon(Icons.play_arrow,
                  color: Colors.white, size: small ? 16 : 24),
            ),
          ),
          if (item['visibility'] == 'circle')
            const Positioned(
                left: 6,
                top: 6,
                child: Icon(Icons.lock, color: _kGold, size: 14)),
          if (isVideo && dur > 0 && !small)
            Positioned(
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(pdfamFmtDur(dur),
                    style: _ts(11, Colors.white, w: FontWeight.w600)),
              ),
            ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------
class _PollTile extends StatefulWidget {
  const _PollTile(
      {super.key,
      required this.ownerUid,
      required this.poll,
      required this.isOwner,
      required this.menu,
      required this.lock});
  final String ownerUid;
  final Map<String, dynamic> poll;
  final bool isOwner;
  final Widget menu;
  final Widget lock;

  @override
  State<_PollTile> createState() => _PollTileState();
}

class _PollTileState extends State<_PollTile> {
  bool _voted = false;
  int? _myOption;
  bool _busy = false;
  List<int>? _liveCounts;

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';
  String get _id => widget.poll['_id'].toString();

  @override
  void initState() {
    super.initState();
    if (!widget.isOwner && _me.isNotEmpty) {
      FirebaseFirestore.instance
          .collection('profileItems')
          .doc(widget.ownerUid)
          .collection('items')
          .doc(_id)
          .collection('votes')
          .doc(_me)
          .get()
          .then((d) {
        if (d.exists && mounted) {
          setState(() {
            _voted = true;
            _myOption = (d.data()?['option'] as num?)?.toInt();
          });
        }
      }).catchError((_) {});
    }
  }

  bool get _closed {
    final c = widget.poll['closes_at'];
    return c is Timestamp && DateTime.now().isAfter(c.toDate());
  }

  Future<void> _vote(int i) async {
    setState(() => _busy = true);
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('votePoll')
          .call(<String, dynamic>{
        'ownerUid': widget.ownerUid,
        'pollId': _id,
        'option': i
      });
      final d = Map<String, dynamic>.from(r.data as Map);
      _liveCounts =
          (d['counts'] as List?)?.map((e) => (e as num).toInt()).toList();
      if (mounted) {
        setState(() {
          _voted = true;
          _myOption = i;
        });
      }
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'already-exists' && mounted) setState(() => _voted = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message ?? 'Could not vote.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Could not vote.')));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.poll;
    final options =
        ((p['options'] as List?) ?? []).map((e) => e.toString()).toList();
    var counts =
        ((p['counts'] as List?) ?? []).map((e) => (e as num).toInt()).toList();
    if (_liveCounts != null && _liveCounts!.length == options.length) {
      counts = _liveCounts!;
    }
    while (counts.length < options.length) {
      counts.add(0);
    }
    final total = counts.fold<int>(0, (a, b) => a + b);
    final canVote = !widget.isOwner && !_voted && !_closed && _me.isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        widget.lock,
        Expanded(
          child: Text((p['question'] ?? '').toString(),
              style: _ts(16, Colors.white, w: FontWeight.w700)),
        ),
        widget.menu,
      ]),
      const SizedBox(height: 4),
      Text(
          '${p['date'] ?? ''}${_closed ? ' · Closed' : ' · Open for 24 hours'}',
          style: _ts(11, _kMuted)),
      const SizedBox(height: 12),
      for (var i = 0; i < options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canVote && !_busy ? () => _vote(i) : null,
            child: _optionRow(
                options[i], counts[i], total, i == _myOption, canVote),
          ),
        ),
      Text(
          canVote
              ? 'Tap an option to vote'
              : '$total vote${total == 1 ? '' : 's'}',
          style: _ts(12, _kMuted)),
    ]);
  }

  Widget _optionRow(String label, int n, int total, bool mine, bool tappable) {
    final pct = total == 0 ? 0.0 : n / total;
    return Container(
      padding: tappable
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
          : EdgeInsets.zero,
      decoration: tappable
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kGold.withOpacity(0.5)))
          : null,
      child: Column(children: [
        Row(children: [
          if (mine) ...[
            const Icon(Icons.check_circle, color: _kGold, size: 16),
            const SizedBox(width: 6),
          ],
          Expanded(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(14, Colors.white, w: FontWeight.w600))),
          Text('${(pct * 100).round()}%',
              style: _ts(14, _kGold, w: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(children: [
            Container(height: 7, color: Colors.white.withOpacity(0.10)),
            FractionallySizedBox(
              widthFactor: pct.clamp(0.0, 1.0),
              child: Container(height: 7, color: _kGold),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------
/// Full-screen story viewer. Tap right/left = next/previous, swipe down
/// closes, press and hold pauses. Photos last 5 seconds.
class PdfamReelViewer extends StatefulWidget {
  const PdfamReelViewer(
      {super.key,
      required this.items,
      required this.start,
      required this.ownerUid,
      required this.ownerHandle,
      required this.ownerPhoto,
      required this.isOwner});
  final List<Map<String, dynamic>> items;
  final int start;
  final String ownerUid;
  final String ownerHandle;
  final String ownerPhoto;
  final bool isOwner;

  @override
  State<PdfamReelViewer> createState() => _PdfamReelViewerState();
}

class _PdfamReelViewerState extends State<PdfamReelViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _prog =
      AnimationController(vsync: this, duration: const Duration(seconds: 5));
  late int _i = widget.start.clamp(0, widget.items.length - 1);
  VideoPlayerController? _vc;
  bool _muted = false;
  bool _held = false;
  bool _ready = false;
  bool _failed = false;
  bool _advancing = false;
  double _dragDistance = 0;
  int _gen = 0;
  final ValueNotifier<int> _elapsed = ValueNotifier<int>(0);
  int _total = 5;

  Map<String, dynamic> get _item => widget.items[_i];
  bool get _isVideo => _item['media_type'] == 'video';

  @override
  void initState() {
    super.initState();
    _prog.addListener(_onProg);
    _prog.addStatusListener((s) {
      if (s == AnimationStatus.completed && !_isVideo) _next();
    });
    _load();
  }

  @override
  void dispose() {
    _gen++;
    _prog.dispose();
    _vc?.removeListener(_onVideo);
    _vc?.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  void _onProg() {
    if (!_isVideo) _elapsed.value = (_prog.value * 5).floor();
  }

  void _onVideo() {
    final c = _vc;
    if (c == null || !c.value.isInitialized) return;
    final d = c.value.duration.inMilliseconds;
    final p = c.value.position.inMilliseconds;
    if (d > 0) _prog.value = (p / d).clamp(0.0, 1.0);
    _elapsed.value = c.value.position.inSeconds;
    if (!_held && !_advancing && c.value.isCompleted) {
      _next();
    }
  }

  Future<void> _load() async {
    final gen = ++_gen;
    _advancing = false;
    _ready = false;
    _failed = false;
    _prog.stop();
    _prog.value = 0;
    _elapsed.value = 0;
    final old = _vc;
    _vc = null;
    old?.removeListener(_onVideo);
    await old?.dispose();
    if (!mounted || gen != _gen) return;
    final m = _item;
    if (_isVideo) {
      _total = (m['duration_sec'] as num?)?.toInt() ?? 0;
      setState(() {});
      try {
        final c = VideoPlayerController.networkUrl(
            Uri.parse((m['media_url'] ?? '').toString()));
        await c.initialize();
        if (!mounted || gen != _gen) {
          await c.dispose();
          return;
        }
        await c.setVolume(_muted ? 0 : 1);
        if (!mounted || gen != _gen) {
          await c.dispose();
          return;
        }
        _vc = c;
        _total = c.value.duration.inSeconds;
        c.addListener(_onVideo);
        if (!_held) await c.play();
        if (mounted && gen == _gen) setState(() => _ready = true);
      } catch (_) {
        if (mounted && gen == _gen) setState(() => _failed = true);
      }
    } else {
      _total = 5;
      var failed = false;
      await precacheImage(
          NetworkImage((m['media_url'] ?? '').toString()), context,
          onError: (_, __) => failed = true);
      if (!mounted || gen != _gen) return;
      _failed = failed;
      setState(() => _ready = true);
      if (!_held) _prog.forward(from: 0);
    }
  }

  void _next() {
    if (_advancing) return;
    _advancing = true;
    if (_i < widget.items.length - 1) {
      setState(() => _i++);
      _load();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _prev() {
    if (_i > 0) {
      setState(() => _i--);
    }
    _load();
  }

  void _hold() {
    _held = true;
    _prog.stop();
    _vc?.pause();
  }

  void _release() {
    _held = false;
    if (!_ready) return;
    if (_isVideo) {
      _vc?.play();
    } else {
      _prog.forward();
    }
  }

  void _toggleSound() {
    setState(() => _muted = !_muted);
    _vc?.setVolume(_muted ? 0 : 1);
  }

  Future<void> _share() async {
    final cap = (_item['caption'] ?? '').toString().trim();
    final link = pdfamPageLink(widget.ownerHandle, widget.ownerUid);
    _hold();
    await pdfamShareText(context, cap.isEmpty ? link : '$cap\n$link');
    if (mounted) _release();
  }

  Future<void> _delete() async {
    _hold();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: const Text('Delete this reel?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) {
      if (mounted) _release();
      return;
    }
    final m = _item;
    try {
      await FirebaseFirestore.instance
          .collection('profileItems')
          .doc(widget.ownerUid)
          .collection('items')
          .doc(m['_id'].toString())
          .delete();
      for (final f in ['media_url', 'thumb_url']) {
        final u = (m[f] ?? '').toString();
        if (u.isNotEmpty) {
          try {
            await FirebaseStorage.instance.refFromURL(u).delete();
          } catch (_) {}
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        _release();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not delete. Please try again.')));
      }
    }
  }

  Future<void> _menuPick(String v) async {
    if (v == 'delete') return _delete();
    if (v == 'report') {
      await pdfamReportItem(context, widget.ownerUid, _item['_id'].toString());
    }
    if (v == 'block') {
      final done = await pdfamBlockMember(context, widget.ownerUid);
      if (done && mounted) {
        Navigator.of(context).pop();
        return;
      }
    }
    if (mounted) _release();
  }

  Widget _media() {
    if (_failed) {
      return const Center(
          child: Icon(Icons.broken_image, color: _kMuted, size: 48));
    }
    if (!_ready) {
      return const Center(child: CircularProgressIndicator(color: _kGold));
    }
    if (_isVideo) {
      final c = _vc;
      if (c == null) return const SizedBox.shrink();
      return Center(
        child: AspectRatio(
            aspectRatio:
                c.value.aspectRatio == 0 ? 9 / 16 : c.value.aspectRatio,
            child: VideoPlayer(c)),
      );
    }
    return Center(
      child: Image.network((_item['media_url'] ?? '').toString(),
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.broken_image, color: _kMuted, size: 48)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = _item;
    final caption = (m['caption'] ?? '').toString();
    final circle = m['visibility'] == 'circle';
    final handle = widget.ownerHandle.replaceFirst(RegExp(r'^@+'), '');
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final w = MediaQuery.of(context).size.width;
              if (d.globalPosition.dx < w / 2) {
                _prev();
              } else {
                _next();
              }
            },
            onLongPressStart: (_) => _hold(),
            onLongPressEnd: (_) => _release(),
            onVerticalDragStart: (_) => _dragDistance = 0,
            onVerticalDragUpdate: (d) => _dragDistance += d.delta.dy,
            onVerticalDragEnd: (d) {
              if (_dragDistance > 80 || (d.primaryVelocity ?? 0) > 300) {
                Navigator.of(context).maybePop();
              }
            },
            child: _media(),
          ),
        ),
        // bottom gradient + caption + actions
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            ignoring: true,
            child: Container(
              height: 220,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xDD000000)],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (caption.isNotEmpty)
                      IgnorePointer(
                        child: Text(caption,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(15, Colors.white, w: FontWeight.w600)
                                .copyWith(height: 1.35)),
                      ),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      if (_isVideo)
                        GestureDetector(
                          onTap: _toggleSound,
                          child: Container(
                            width: 40,
                            height: 40,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.4),
                                shape: BoxShape.circle),
                            child: Icon(
                                _muted ? Icons.volume_off : Icons.volume_up,
                                color: Colors.white,
                                size: 22),
                          ),
                        ),
                      GestureDetector(
                        onTap: _share,
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _kGold),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.ios_share,
                                color: _kGold, size: 16),
                            const SizedBox(width: 6),
                            Text('Share',
                                style: _ts(14, _kGold, w: FontWeight.w700)),
                          ]),
                        ),
                      ),
                    ]),
                  ]),
            ),
          ),
        ),
        // top: progress segments + header
        Positioned(
          left: 12,
          right: 4,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 8),
                child: AnimatedBuilder(
                  animation: _prog,
                  builder: (_, __) => Row(children: [
                    for (var k = 0; k < widget.items.length; k++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: k == widget.items.length - 1 ? 0 : 4),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              minHeight: 3,
                              value: k < _i ? 1 : (k == _i ? _prog.value : 0),
                              color: _kGold,
                              backgroundColor: Colors.white.withOpacity(0.28),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.all(1.5),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _kGold, width: 1)),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: _kCard,
                    backgroundImage: widget.ownerPhoto.isNotEmpty
                        ? NetworkImage(widget.ownerPhoto)
                        : null,
                    child: widget.ownerPhoto.isEmpty
                        ? const Icon(Icons.person, color: _kGold, size: 18)
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(handle.isEmpty ? '' : '@$handle',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    _ts(15, Colors.white, w: FontWeight.w700)),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: _kGold.withOpacity(0.7)),
                            ),
                            child: Text(
                                circle ? 'Legacy Circle \u{1F512}' : 'Public',
                                style: _ts(10, _kGold, w: FontWeight.w700)),
                          ),
                        ]),
                        ValueListenableBuilder<int>(
                          valueListenable: _elapsed,
                          builder: (_, e, __) => Text(
                              '${pdfamFmtDur(e)} / ${pdfamFmtDur(_total)}',
                              style: _ts(12, Colors.white70)),
                        ),
                      ]),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 26),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz,
                      color: Colors.white, size: 26),
                  onOpened: _hold,
                  onCanceled: _release,
                  onSelected: _menuPick,
                  itemBuilder: (_) => widget.isOwner
                      ? const [
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ]
                      : const [
                          PopupMenuItem(value: 'report', child: Text('Report')),
                          PopupMenuItem(value: 'block', child: Text('Block')),
                        ],
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

// Display-only placeholders. Never insert them into the owner's item data.
class PdfamSamples extends StatelessWidget {
  const PdfamSamples(
      {super.key,
      required this.uid,
      required this.section,
      required this.replace,
      this.preview = false});
  final String uid, section;
  final bool preview;
  final VoidCallback replace;
  static const gold = Color(0xffe5c185), navy = Color(0xff101838);
  static const photos = [
    'sample_porch_family',
    'sample_kitchen_table',
    'sample_grandma_closeup',
    'welcome_1',
    'welcome_2',
    'welcome_3'
  ];
  static const reels = ['sample_porch_family', 'welcome_2', 'welcome_3'];
  Future<void> hide(BuildContext context) async {
    if (uid != FirebaseAuth.instance.currentUser?.uid) return;
    try {
      await FirebaseFirestore.instance
          .collection('profileSettings')
          .doc(uid)
          .set({
        'hideSamples': {section: true}
      }, SetOptions(merge: true));
    } catch (_) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not hide the samples. Please try again.')));
    }
  }

  Widget tile(BuildContext context, String file) {
    final card = section == 'cards';
    final small = section == 'photos';
    final iconOnly = small || section == 'reels';
    return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: navy,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: gold.withOpacity(.45))),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                  aspectRatio: card
                      ? 16 / 9
                      : small
                          ? 1
                          : .74,
                  child: Stack(fit: StackFit.expand, children: [
                    CachedNetworkImage(
                        imageUrl:
                            'https://pdfam-e9erit.web.app/samples/$file.jpg',
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const ColoredBox(color: navy),
                        errorWidget: (_, __, ___) => const ColoredBox(
                            color: navy,
                            child: Icon(Icons.image_outlined, color: gold))),
                    Positioned(
                        top: 6,
                        left: 5,
                        right: 5,
                        child: Align(
                            alignment: Alignment.topLeft,
                            child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                                decoration: BoxDecoration(
                                    color: navy.withOpacity(.92),
                                    borderRadius: BorderRadius.circular(12)),
                                child: Text(
                                    preview
                                        ? 'Sample · only you see this'
                                        : 'Sample',
                                    style: const TextStyle(
                                        color: gold,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700))))),
                    if (section == 'reels')
                      const Center(
                          child: Icon(Icons.play_circle_outline,
                              size: 28, color: Colors.white))
                  ])),
              if (card)
                const Padding(
                    padding: EdgeInsets.fromLTRB(14, 12, 14, 4),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Don't Quit",
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: gold)),
                          SizedBox(height: 6),
                          Text(
                              'Love you Mom — always keeping your wisdom close. Pass this to someone who needs the strength today.',
                              style:
                                  TextStyle(color: Colors.white, height: 1.35))
                        ])),
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final label in ['Replace', 'Delete'])
                          Flexible(
                              child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () {
                                        if (uid !=
                                            FirebaseAuth.instance.currentUser
                                                ?.uid) return;
                                        if (label == 'Replace') {
                                          replace();
                                        } else {
                                          hide(context);
                                        }
                                      },
                                      child: Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: iconOnly ? 9 : 8,
                                              vertical: 5),
                                          decoration: BoxDecoration(
                                              color: gold.withOpacity(.12),
                                              border: Border.all(
                                                  color: gold.withOpacity(.5)),
                                              borderRadius:
                                                  BorderRadius.circular(20)),
                                          child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                    label == 'Replace'
                                                        ? Icons.swap_horiz
                                                        : Icons.delete_outline,
                                                    size: 13,
                                                    semanticLabel: label,
                                                    color: gold),
                                                if (!iconOnly)
                                                  const SizedBox(width: 3),
                                                if (!iconOnly)
                                                  Flexible(
                                                      child: Text(label,
                                                          maxLines: 1,
                                                          softWrap: false,
                                                          overflow:
                                                              TextOverflow.clip,
                                                          style: TextStyle(
                                                              color: gold,
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600)))
                                              ]))))),
                      ])),
            ]));
  }

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty || uid != FirebaseAuth.instance.currentUser?.uid)
      return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('profileSettings')
            .doc(uid)
            .snapshots(),
        builder: (ctx, s) {
          if (!s.hasData ||
              s.hasError ||
              uid != FirebaseAuth.instance.currentUser?.uid)
            return const SizedBox.shrink();
          final flags = s.data?.data()?['hideSamples'];
          if (flags is Map && flags[section] == true)
            return const SizedBox.shrink();
          return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (preview)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                              section == 'reels' ? 'Story Reels' : 'Pass-It-On',
                              style: const TextStyle(
                                  fontSize: 17,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold))),
                    if (section == 'cards')
                      tile(ctx, 'sample_kitchen_table')
                    else if (section == 'reels')
                      SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(children: [
                            for (final file in reels)
                              Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: SizedBox(
                                      width: 110, child: tile(ctx, file)))
                          ]))
                    else
                      LayoutBuilder(
                          builder: (_, box) =>
                              Wrap(spacing: 8, runSpacing: 8, children: [
                                for (final file in photos)
                                  SizedBox(
                                      width: (box.maxWidth - 16.1) / 3,
                                      child: tile(ctx, file))
                              ]))
                  ]));
        });
  }
}

/// Navy dialog with a thin gold border, matching the rest of the app.
class _PdfamAlert extends StatelessWidget {
  const _PdfamAlert(
      {this.title,
      this.content,
      this.actions,
      this.backgroundColor,
      this.shape});
  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final ShapeBorder? shape;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFE5C185);
    return Theme(
      data: Theme.of(context).copyWith(
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: gold)),
      ),
      child: AlertDialog(
        backgroundColor: backgroundColor ?? const Color(0xFF161D45),
        surfaceTintColor: Colors.transparent,
        shape: shape ??
            RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: gold.withOpacity(0.5))),
        titleTextStyle: const TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
        contentTextStyle: const TextStyle(color: Colors.white70, fontSize: 14),
        title: title,
        content: content,
        actions: actions,
      ),
    );
  }
}
