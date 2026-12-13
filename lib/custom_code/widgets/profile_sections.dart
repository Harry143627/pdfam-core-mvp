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
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

/// Profile Customization Studio output: bio, interests, Profile Anthem,
/// Pass-It-On cards, Daily Poll and Story Reels, ordered and toggled by
/// profileLayout/{uid}. Items the viewer can't read are simply absent.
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
const _kKeys = ['bio', 'interests', 'anthem', 'cards', 'polls', 'reels'];

TextStyle _ts(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

class _ProfileSectionsState extends State<ProfileSections> {
  final _db = FirebaseFirestore.instance;
  final Map<String, Map<String, dynamic>> _pub = {};
  final Map<String, Map<String, dynamic>> _circ = {};
  final List<StreamSubscription> _subs = [];
  Map<String, dynamic> _layout = {};
  Map<String, dynamic> _details = {};
  String _handle = '';

  String get _uid => (widget.uid ?? '').trim();
  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';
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
    _subs.add(_db
        .collection('profileDetails')
        .doc(_uid)
        .snapshots()
        .listen((s) => _set(() => _details = s.data() ?? {}), onError: (_) {}));
    if (_isOwner) {
      _listen(items, _pub);
    } else {
      _listen(items.where('visibility', isEqualTo: 'public'), _pub);
      _listen(items.where('visibility', isEqualTo: 'circle'), _circ);
    }
    if (_handle.isEmpty) {
      _db.collection('publicProfiles').doc(_uid).get().then((p) {
        _set(() => _handle = (p.data()?['handle'] ?? '').toString());
      }).catchError((_) {});
    }
  }

  void _listen(
      Query<Map<String, dynamic>> q, Map<String, Map<String, dynamic>> into) {
    _subs.add(q.snapshots().listen((s) {
      _set(() {
        into.clear();
        for (final d in s.docs) {
          into[d.id] = {...d.data(), '_id': d.id};
        }
      });
    }, onError: (_) {
      _set(() => into.clear());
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

  Widget _card(String title, Widget child, {Color? border, IconData? icon}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(top: 14),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border ?? Colors.white.withOpacity(0.06)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) ...[
              Icon(icon, color: _kGold, size: 18),
              const SizedBox(width: 8),
            ],
            Text(title, style: _ts(16, Colors.white, w: FontWeight.w700)),
          ]),
          const SizedBox(height: 10),
          child,
        ]),
      );

  // ---------- reporting / blocking ----------
  Future<void> _report(String itemId) async {
    String reason = 'Inappropriate';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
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
      await _db.collection('contentReports').add(<String, dynamic>{
        'reporter_uid': _me,
        'owner_uid': _uid,
        'item_path': 'profileItems/$_uid/items/$itemId',
        'reason': reason,
        'created_at': FieldValue.serverTimestamp(),
      });
      _snack("Thanks, we'll review this.");
    } catch (_) {
      _snack('Could not send your report. Please try again.');
    }
  }

  Future<void> _block() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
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
    if (ok != true) return;
    try {
      await _db
          .collection('users')
          .doc(_me)
          .collection('blocked')
          .doc(_uid)
          .set(<String, dynamic>{'created_at': FieldValue.serverTimestamp()});
      final fns = FirebaseFunctions.instanceFor(region: 'us-central1');
      await fns
          .httpsCallable('unfollowOrRemove')
          .call(<String, dynamic>{'otherUid': _uid});
      try {
        await fns
            .httpsCallable('removeFromLegacyCircle')
            .call(<String, dynamic>{'memberUid': _uid});
      } catch (_) {}
      _snack('Blocked');
    } catch (_) {
      _snack('Could not block. Please try again.');
    }
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _menu(String itemId) {
    if (_isOwner || _me.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz, color: _kMuted, size: 20),
      padding: EdgeInsets.zero,
      onSelected: (v) {
        if (v == 'report') _report(itemId);
        if (v == 'block') _block();
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'report', child: Text('Report')),
        PopupMenuItem(value: 'block', child: Text('Block user')),
      ],
    );
  }

  Widget _lock(Map<String, dynamic> m) => m['visibility'] == 'circle'
      ? const Padding(
          padding: EdgeInsets.only(right: 6),
          child: Icon(Icons.lock, color: _kGold, size: 14))
      : const SizedBox.shrink();

  // ---------- sections ----------
  Widget _bio() {
    final bio = (_details['bio'] ?? '').toString();
    return _card(
        'About',
        Text(bio.trim().isEmpty ? 'No bio yet.' : bio,
            style: _ts(14, bio.trim().isEmpty ? _kMuted : Colors.white)));
  }

  Widget _interests() {
    final raw = _details['interests'];
    final list =
        raw is List ? raw.map((e) => e.toString()).toList() : <String>[];
    if (list.isEmpty) return const SizedBox.shrink();
    return _card(
        'Interests',
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final i in list)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _kGold.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _kGold.withOpacity(0.5)),
              ),
              child: Text(i, style: _ts(13, _kGold, w: FontWeight.w600)),
            ),
        ]));
  }

  Widget _anthem() {
    final l = _ofType('anthem');
    if (l.isEmpty) return const SizedBox.shrink();
    final m = l.first;
    final url = (m['url'] ?? '').toString();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF3A2E12), Color(0xFF1B2350)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kGold, width: 1.2),
      ),
      child: Row(children: [
        const Icon(Icons.music_note, color: _kGold, size: 34),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _lock(m),
              Text('Profile Anthem',
                  style: _ts(12, _kGold, w: FontWeight.w700)),
            ]),
            const SizedBox(height: 2),
            Text((m['title'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _ts(16, Colors.white, w: FontWeight.w700)),
            Text((m['artist'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _ts(13, _kMuted)),
          ]),
        ),
        GestureDetector(
          onTap: () async {
            final u = Uri.tryParse(url);
            if (u != null) {
              await launchUrl(u, mode: LaunchMode.externalApplication);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: _kGold, borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.play_arrow, color: _kNavy, size: 18),
              Text('Play', style: _ts(13, _kNavy, w: FontWeight.w700)),
            ]),
          ),
        ),
        _menu('anthem'),
      ]),
    );
  }

  Widget _cards() {
    final l = _ofType('card');
    if (l.isEmpty) return const SizedBox.shrink();
    return _card(
      'Pass-It-On cards',
      SizedBox(
        height: 250,
        child: PageView.builder(
          controller: PageController(viewportFraction: 0.92),
          padEnds: false,
          itemCount: l.length,
          itemBuilder: (c, i) {
            final m = l[i];
            final img = (m['image_url'] ?? '').toString();
            final title = (m['title'] ?? '').toString();
            final body = (m['body'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _kNavy,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _kGold.withOpacity(0.35)),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      _lock(m),
                      Expanded(
                        child: Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(16, _kGold, w: FontWeight.w700)),
                      ),
                      SizedBox(
                          height: 28,
                          width: 28,
                          child: _menu(m['_id'].toString())),
                    ]),
                    const SizedBox(height: 6),
                    if (img.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(img,
                            height: 80,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox(height: 80)),
                      ),
                    if (img.isNotEmpty) const SizedBox(height: 6),
                    Expanded(
                      child: Text(body,
                          maxLines: img.isNotEmpty ? 3 : 7,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(14, Colors.white)),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(
                              text: 'From @$_handle on PDFAM: $title — $body'));
                          _snack('Copied to share');
                        },
                        icon: const Icon(Icons.ios_share,
                            color: _kGold, size: 16),
                        label: Text('Share',
                            style: _ts(13, _kGold, w: FontWeight.w600)),
                      ),
                    ),
                  ]),
            );
          },
        ),
      ),
      icon: Icons.style,
    );
  }

  Widget _polls() {
    final l = _ofType('poll');
    if (l.isEmpty) return const SizedBox.shrink();
    l.sort((a, b) =>
        (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));
    final current = l.first;
    final prev = l.skip(1).toList();
    return _card(
      'Daily Poll',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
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
      icon: Icons.poll,
    );
  }

  Widget _reels() {
    final l = _ofType('reel');
    if (l.isEmpty) return const SizedBox.shrink();
    return _card(
      'Story Reels',
      SizedBox(
        height: 190,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: l.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) {
            final m = l[i];
            final isVideo = m['media_type'] == 'video';
            final thumb = (m['thumb_url'] ?? '').toString();
            final src = isVideo ? thumb : (m['media_url'] ?? '').toString();
            return GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => _ReelViewer(
                      items: l, start: i, ownerUid: _uid, isOwner: _isOwner))),
              child: Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 112,
                    height: 190,
                    color: _kNavy,
                    child: src.isNotEmpty
                        ? Image.network(src,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox())
                        : Icon(isVideo ? Icons.videocam : Icons.image,
                            color: _kMuted),
                  ),
                ),
                if (isVideo)
                  const Positioned.fill(
                      child: Center(
                          child: Icon(Icons.play_circle_fill,
                              color: Colors.white70, size: 34))),
                Positioned(left: 6, top: 6, child: _lock(m)),
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 6,
                  child: Text((m['caption'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(11, Colors.white, w: FontWeight.w600)),
                ),
              ]),
            );
          },
        ),
      ),
      icon: Icons.movie,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final k in _order)
        if (_show(k))
          switch (k) {
            'bio' => _bio(),
            'interests' => _interests(),
            'anthem' => _anthem(),
            'cards' => _cards(),
            'polls' => _polls(),
            'reels' => _reels(),
            _ => const SizedBox.shrink(),
          },
    ]);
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
      if (mounted)
        setState(() {
          _voted = true;
          _myOption = i;
        });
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
    final showResults = widget.isOwner || _voted || _closed;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        widget.lock,
        Expanded(
          child: Text((p['question'] ?? '').toString(),
              style: _ts(15, Colors.white, w: FontWeight.w700)),
        ),
        SizedBox(height: 28, width: 28, child: widget.menu),
      ]),
      const SizedBox(height: 4),
      Text(
          '${p['date'] ?? ''}${_closed ? ' · Closed' : ' · Open for 24 hours'}',
          style: _ts(11, _kMuted)),
      const SizedBox(height: 8),
      for (var i = 0; i < options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: showResults
              ? _bar(options[i], counts[i], total, i == _myOption)
              : GestureDetector(
                  onTap: _busy ? null : () => _vote(i),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _kGold),
                    ),
                    child: Text(options[i],
                        style: _ts(14, _kGold, w: FontWeight.w600)),
                  ),
                ),
        ),
      if (showResults)
        Text('$total vote${total == 1 ? '' : 's'}', style: _ts(12, _kMuted)),
    ]);
  }

  Widget _bar(String label, int n, int total, bool mine) {
    final pct = total == 0 ? 0.0 : n / total;
    return Stack(children: [
      Container(
        height: 40,
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(10)),
      ),
      FractionallySizedBox(
        widthFactor: pct.clamp(0.0, 1.0),
        child: Container(
          height: 40,
          decoration: BoxDecoration(
              color: _kGold.withOpacity(0.35),
              borderRadius: BorderRadius.circular(10)),
        ),
      ),
      SizedBox(
        height: 40,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            if (mine) const Icon(Icons.check_circle, color: _kGold, size: 16),
            if (mine) const SizedBox(width: 6),
            Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(14, Colors.white, w: FontWeight.w600))),
            Text('${(pct * 100).round()}%',
                style: _ts(14, _kGold, w: FontWeight.w700)),
          ]),
        ),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------
class _ReelViewer extends StatefulWidget {
  const _ReelViewer(
      {required this.items,
      required this.start,
      required this.ownerUid,
      required this.isOwner});
  final List<Map<String, dynamic>> items;
  final int start;
  final String ownerUid;
  final bool isOwner;

  @override
  State<_ReelViewer> createState() => _ReelViewerState();
}

class _ReelViewerState extends State<_ReelViewer> {
  late final PageController _pc = PageController(initialPage: widget.start);
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _page = widget.start;
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final m = widget.items[_page];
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
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: _pc,
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (c, i) => _ReelPage(
              key: ValueKey('reel_${widget.items[i]['_id']}'),
              item: widget.items[i],
              active: i == _page),
        ),
        Positioned(
          top: 40,
          left: 12,
          child: IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 28),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        if (widget.isOwner)
          Positioned(
            top: 40,
            right: 12,
            child: IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: Colors.white, size: 26),
              onPressed: _delete,
            ),
          ),
      ]),
    );
  }
}

class _ReelPage extends StatefulWidget {
  const _ReelPage({super.key, required this.item, required this.active});
  final Map<String, dynamic> item;
  final bool active;

  @override
  State<_ReelPage> createState() => _ReelPageState();
}

class _ReelPageState extends State<_ReelPage> {
  VideoPlayerController? _vc;
  bool _muted = true;
  bool _ready = false;

  bool get _isVideo => widget.item['media_type'] == 'video';

  @override
  void initState() {
    super.initState();
    if (_isVideo) {
      final c = VideoPlayerController.networkUrl(
          Uri.parse((widget.item['media_url'] ?? '').toString()));
      _vc = c;
      c.initialize().then((_) {
        c.setLooping(true);
        c.setVolume(0);
        if (widget.active) c.play();
        if (mounted) setState(() => _ready = true);
      }).catchError((_) {});
    }
  }

  @override
  void didUpdateWidget(covariant _ReelPage old) {
    super.didUpdateWidget(old);
    final c = _vc;
    if (c == null || !_ready) return;
    if (widget.active) {
      c.play();
    } else {
      c.pause();
    }
  }

  @override
  void dispose() {
    _vc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caption = (widget.item['caption'] ?? '').toString();
    Widget media;
    if (_isVideo) {
      media = _ready
          ? GestureDetector(
              onTap: () {
                setState(() => _muted = !_muted);
                _vc?.setVolume(_muted ? 0 : 1);
              },
              child: Center(
                child: AspectRatio(
                    aspectRatio: _vc!.value.aspectRatio,
                    child: VideoPlayer(_vc!)),
              ),
            )
          : const Center(child: CircularProgressIndicator(color: _kGold));
    } else {
      media = Center(
        child: Image.network((widget.item['media_url'] ?? '').toString(),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image, color: _kMuted, size: 48)),
      );
    }
    return Stack(children: [
      Positioned.fill(child: media),
      if (_isVideo)
        Positioned(
          right: 16,
          bottom: 90,
          child: Icon(_muted ? Icons.volume_off : Icons.volume_up,
              color: Colors.white70),
        ),
      if (caption.isNotEmpty)
        Positioned(
          left: 16,
          right: 16,
          bottom: 40,
          child:
              Text(caption, style: _ts(15, Colors.white, w: FontWeight.w600)),
        ),
    ]);
  }
}
