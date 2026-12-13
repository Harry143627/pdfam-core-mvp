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
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

/// Profile Studio (owner only): layout toggles + order, bio, interests,
/// Profile Anthem, Pass-It-On cards, Daily Poll, Story Reels, Legacy Circle.
class ProfileStudio extends StatefulWidget {
  const ProfileStudio({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<ProfileStudio> createState() => _ProfileStudioState();
}

const _sGold = Color(0xFFE5C185);
const _sCard = Color(0xFF1B2350);
const _sMuted = Color(0xFFA0A5C2);
const _sNavy = Color(0xFF0B1030);
const _sKeys = ['bio', 'interests', 'anthem', 'cards', 'polls', 'reels'];
const _sLabels = {
  'bio': 'Bio',
  'interests': 'Interests',
  'anthem': 'Profile Anthem',
  'cards': 'Pass-It-On cards',
  'polls': 'Daily Poll',
  'reels': 'Story Reels',
};

TextStyle _st(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

class _F {
  _F(this.label, {this.max = 100, this.lines = 1, String text = ''})
      : c = TextEditingController(text: text);
  final String label;
  final int max;
  final int lines;
  final TextEditingController c;
}

class _ProfileStudioState extends State<ProfileStudio> {
  final _db = FirebaseFirestore.instance;
  final List<StreamSubscription> _subs = [];
  final _bio = TextEditingController();
  final _interestC = TextEditingController();
  bool _bioLoaded = false;
  Map<String, dynamic> _layout = {};
  List<String> _interests = [];
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _circle = [];
  List<Map<String, dynamic>> _followers = [];
  bool _busy = false;

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';
  DocumentReference<Map<String, dynamic>> get _layoutRef =>
      _db.collection('profileLayout').doc(_me);
  DocumentReference<Map<String, dynamic>> get _detailsRef =>
      _db.collection('profileDetails').doc(_me);
  CollectionReference<Map<String, dynamic>> get _itemsRef =>
      _db.collection('profileItems').doc(_me).collection('items');

  @override
  void initState() {
    super.initState();
    if (_me.isEmpty) return;
    _subs.add(_layoutRef
        .snapshots()
        .listen((s) => _set(() => _layout = s.data() ?? {}), onError: (_) {}));
    _subs.add(_detailsRef.snapshots().listen((s) {
      final d = s.data() ?? {};
      _set(() {
        final raw = d['interests'];
        _interests = raw is List ? raw.map((e) => e.toString()).toList() : [];
        if (!_bioLoaded) {
          _bio.text = (d['bio'] ?? '').toString();
          _bioLoaded = true;
        }
      });
    }, onError: (_) {}));
    _subs.add(_itemsRef.snapshots().listen((s) {
      _set(() => _items = s.docs
          .map((d) => <String, dynamic>{...d.data(), '_id': d.id})
          .toList());
    }, onError: (_) {}));
    _subs.add(_db
        .collection('users')
        .doc(_me)
        .collection('legacyCircle')
        .snapshots()
        .listen((s) {
      _set(() => _circle = s.docs
          .map((d) => <String, dynamic>{...d.data(), '_id': d.id})
          .toList());
    }, onError: (_) {}));
    _subs.add(_db
        .collection('users')
        .doc(_me)
        .collection('followers')
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .listen((s) {
      _set(() => _followers = s.docs
          .map((d) => <String, dynamic>{...d.data(), '_id': d.id})
          .toList());
    }, onError: (_) {}));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _bio.dispose();
    _interestC.dispose();
    super.dispose();
  }

  void _set(VoidCallback f) {
    if (mounted) setState(f);
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  // ---------- layout ----------
  List<String> get _order {
    final raw = _layout['order'];
    final out = <String>[];
    if (raw is List) {
      for (final k in raw) {
        if (_sKeys.contains(k) && !out.contains(k)) out.add(k.toString());
      }
    }
    for (final k in _sKeys) {
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  bool _on(String k) => _layout['show_$k'] != false;

  Future<void> _saveLayout(Map<String, bool> shows, List<String> order) async {
    final data = <String, dynamic>{
      for (final k in _sKeys) 'show_$k': shows[k] ?? true,
      'order': order,
    };
    try {
      await _layoutRef.set(data);
    } catch (_) {
      _snack('Could not save. Please try again.');
    }
  }

  Map<String, bool> get _shows => {for (final k in _sKeys) k: _on(k)};

  Future<void> _toggle(String k, bool v) async {
    final s = _shows;
    s[k] = v;
    await _saveLayout(s, _order);
  }

  Future<void> _move(String k, int delta) async {
    final o = _order;
    final i = o.indexOf(k);
    final j = i + delta;
    if (j < 0 || j >= o.length) return;
    o.removeAt(i);
    o.insert(j, k);
    await _saveLayout(_shows, o);
  }

  // ---------- generic UI ----------
  Widget _card(String title, List<Widget> children, {String? hint}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: _sCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: _st(16, Colors.white, w: FontWeight.w700)),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(hint, style: _st(12, _sMuted)),
          ],
          const SizedBox(height: 10),
          ...children,
        ]),
      );

  Widget _btn(String label, VoidCallback? onTap,
          {bool filled = true, IconData? icon}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: filled ? _sGold : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _sGold),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: filled ? _sNavy : _sGold),
              const SizedBox(width: 6),
            ],
            Text(label,
                style: _st(14, filled ? _sNavy : _sGold, w: FontWeight.w700)),
          ]),
        ),
      );

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        labelStyle: _st(13, _sMuted),
        counterStyle: _st(11, _sMuted),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.2))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _sGold)),
      );

  Widget _visChooser(String value, ValueChanged<String> onChanged) =>
      Row(children: [
        for (final v in const [
          ['public', 'Public', Icons.public],
          ['circle', 'Legacy Circle', Icons.lock]
        ])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              selected: value == v[0],
              onSelected: (_) => onChanged(v[0] as String),
              selectedColor: _sGold,
              backgroundColor: _sNavy,
              avatar: Icon(v[2] as IconData,
                  size: 14, color: value == v[0] ? _sNavy : _sGold),
              label: Text(v[1] as String,
                  style: _st(12, value == v[0] ? _sNavy : _sGold,
                      w: FontWeight.w700)),
            ),
          ),
      ]);

  Widget _lockIf(Map<String, dynamic> m) => m['visibility'] == 'circle'
      ? const Padding(
          padding: EdgeInsets.only(right: 6),
          child: Icon(Icons.lock, color: _sGold, size: 14))
      : const SizedBox.shrink();

  /// Form dialog: text fields + Public/Legacy Circle chooser + optional extra.
  Future<String?> _form(
    String title,
    List<_F> fields, {
    String vis = 'public',
    Widget Function(StateSetter set)? extra,
    String? Function()? validate,
    String okLabel = 'Save',
    required void Function(String vis) onSave,
  }) async {
    String v = vis;
    String err = '';
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          backgroundColor: _sCard,
          title: Text(title, style: _st(18, Colors.white, w: FontWeight.w700)),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final f in fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: f.c,
                      maxLength: f.max,
                      maxLines: f.lines,
                      minLines: 1,
                      style: _st(14, Colors.white),
                      decoration: _dec(f.label),
                    ),
                  ),
                if (extra != null) extra(set),
                Align(
                    alignment: Alignment.centerLeft,
                    child: _visChooser(v, (x) => set(() => v = x))),
                if (err.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(err, style: _st(12, Colors.redAccent)),
                  ),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final e = validate?.call();
                if (e != null) {
                  set(() => err = e);
                  return;
                }
                onSave(v);
                Navigator.pop(ctx, 'ok');
              },
              child: Text(okLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteItem(Map<String, dynamic> m, String what) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete this $what?'),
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
    if (ok != true) return;
    try {
      await _itemsRef.doc(m['_id'].toString()).delete();
      for (final f in ['media_url', 'thumb_url', 'image_url']) {
        final u = (m[f] ?? '').toString();
        if (u.isNotEmpty) {
          try {
            await FirebaseStorage.instance.refFromURL(u).delete();
          } catch (_) {}
        }
      }
    } catch (_) {
      _snack('Could not delete. Please try again.');
    }
  }

  Future<String> _upload(XFile f, String folder) async {
    final name = f.name.toLowerCase();
    final dot = name.lastIndexOf('.');
    final ext =
        dot >= 0 && name.length - dot <= 6 ? name.substring(dot + 1) : 'jpg';
    final bytes = await f.readAsBytes();
    final ref = FirebaseStorage.instance.ref(
        'users/$_me/$folder/${DateTime.now().millisecondsSinceEpoch}.$ext');
    final ct = f.mimeType ??
        (const {
              'png': 'image/png',
              'webp': 'image/webp',
              'mp4': 'video/mp4',
              'mov': 'video/quicktime',
              'webm': 'video/webm',
            }[ext] ??
            (folder == 'reels' && ext != 'jpg' && ext != 'jpeg'
                ? 'video/mp4'
                : 'image/jpeg'));
    await ref.putData(bytes, SettableMetadata(contentType: ct));
    return ref.getDownloadURL();
  }

  // ---------- bio / interests ----------
  Future<void> _saveBio() async {
    try {
      await _detailsRef.set(
          <String, dynamic>{'bio': _bio.text.trim()}, SetOptions(merge: true));
      _snack('Bio saved');
    } catch (_) {
      _snack('Could not save your bio.');
    }
  }

  Future<void> _saveInterests(List<String> l) async {
    try {
      await _detailsRef
          .set(<String, dynamic>{'interests': l}, SetOptions(merge: true));
    } catch (_) {
      _snack('Could not save interests.');
    }
  }

  void _addInterest() {
    final t = _interestC.text.trim();
    if (t.isEmpty) return;
    if (t.length > 24) {
      _snack('Interests can be up to 24 characters.');
      return;
    }
    if (_interests.length >= 10) {
      _snack('You can add up to 10 interests.');
      return;
    }
    if (_interests.any((e) => e.toLowerCase() == t.toLowerCase())) return;
    _interestC.clear();
    _saveInterests([..._interests, t]);
  }

  // ---------- anthem ----------
  String? _anthemService(String raw) {
    final u = Uri.tryParse(raw.trim());
    if (u == null || u.scheme != 'https' || u.host.isEmpty) return null;
    final h = u.host.toLowerCase();
    if (h == 'music.apple.com') return 'apple_music';
    if (h == 'open.spotify.com' || h == 'spotify.link') return 'spotify';
    if (h == 'youtube.com' || h.endsWith('.youtube.com') || h == 'youtu.be') {
      return 'youtube';
    }
    return null;
  }

  Future<void> _editAnthem(Map<String, dynamic>? cur) async {
    final title =
        _F('Song title', max: 80, text: (cur?['title'] ?? '').toString());
    final artist =
        _F('Artist', max: 80, text: (cur?['artist'] ?? '').toString());
    final url = _F('Apple Music, Spotify or YouTube link',
        max: 300, text: (cur?['url'] ?? '').toString());
    await _form(
      cur == null ? 'Add Profile Anthem' : 'Change Profile Anthem',
      [title, artist, url],
      vis: (cur?['visibility'] ?? 'public').toString(),
      validate: () {
        if (title.c.text.trim().isEmpty || artist.c.text.trim().isEmpty) {
          return 'Add a title and an artist.';
        }
        if (_anthemService(url.c.text) == null) {
          return 'Use a link from Apple Music, Spotify or YouTube.';
        }
        return null;
      },
      onSave: (vis) async {
        final data = <String, dynamic>{
          'type': 'anthem',
          'visibility': vis,
          'title': title.c.text.trim(),
          'artist': artist.c.text.trim(),
          'url': url.c.text.trim(),
          'service': _anthemService(url.c.text),
          'updated_at': FieldValue.serverTimestamp(),
          if (cur == null) 'created_at': FieldValue.serverTimestamp(),
        };
        try {
          if (cur == null) {
            await _itemsRef.doc('anthem').set(data);
          } else {
            await _itemsRef.doc('anthem').update(data);
          }
        } catch (_) {
          _snack('Could not save your anthem.');
        }
      },
    );
  }

  // ---------- cards ----------
  Future<void> _editCard(Map<String, dynamic>? cur) async {
    final title = _F('Title', max: 60, text: (cur?['title'] ?? '').toString());
    final body = _F('Message',
        max: 600, lines: 5, text: (cur?['body'] ?? '').toString());
    XFile? photo;
    bool removePhoto = false;
    await _form(
      cur == null ? 'New Pass-It-On card' : 'Edit card',
      [title, body],
      vis: (cur?['visibility'] ?? 'public').toString(),
      extra: (set) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          _btn(photo != null ? 'Photo chosen' : 'Add photo', () async {
            final p = await ImagePicker().pickImage(
                source: ImageSource.gallery, maxWidth: 1600, imageQuality: 82);
            if (p != null)
              set(() {
                photo = p;
                removePhoto = false;
              });
          }, filled: false, icon: Icons.image),
          if ((photo != null) ||
              (!removePhoto && (cur?['image_url'] ?? '').toString().isNotEmpty))
            IconButton(
                onPressed: () => set(() {
                      photo = null;
                      removePhoto = true;
                    }),
                icon: const Icon(Icons.close, color: _sMuted)),
        ]),
      ),
      validate: () => title.c.text.trim().isEmpty || body.c.text.trim().isEmpty
          ? 'Add a title and a message.'
          : null,
      onSave: (vis) async {
        setState(() => _busy = true);
        try {
          String img = removePhoto ? '' : (cur?['image_url'] ?? '').toString();
          if (photo != null) img = await _upload(photo!, 'cards');
          final data = <String, dynamic>{
            'type': 'card',
            'visibility': vis,
            'title': title.c.text.trim(),
            'body': body.c.text.trim(),
            if (img.isNotEmpty) 'image_url': img,
            'updated_at': FieldValue.serverTimestamp(),
          };
          if (cur == null) {
            data['created_at'] = FieldValue.serverTimestamp();
            await _itemsRef.add(data);
          } else {
            if (img.isEmpty) data['image_url'] = FieldValue.delete();
            await _itemsRef.doc(cur['_id'].toString()).update(data);
          }
        } catch (_) {
          _snack('Could not save the card.');
        }
        _set(() => _busy = false);
      },
    );
  }

  // ---------- poll ----------
  String get _today {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}-${two(n.month)}-${two(n.day)}';
  }

  Future<void> _newPoll() async {
    if (_items.any((m) => m['type'] == 'poll' && m['date'] == _today)) {
      _snack('You already posted a poll today. Come back tomorrow!');
      return;
    }
    final q = _F('Question', max: 120);
    final opts = [_F('Option 1', max: 40), _F('Option 2', max: 40)];
    await _form(
      'New daily poll',
      [q],
      extra: (set) => Column(children: [
        for (var i = 0; i < opts.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: opts[i].c,
              maxLength: 40,
              style: _st(14, Colors.white),
              decoration: _dec('Option ${i + 1}'),
            ),
          ),
        if (opts.length < 4)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                onPressed: () => set(
                    () => opts.add(_F('Option ${opts.length + 1}', max: 40))),
                icon: const Icon(Icons.add, color: _sGold, size: 16),
                label: Text('Add option', style: _st(13, _sGold))),
          ),
      ]),
      validate: () {
        if (q.c.text.trim().isEmpty) return 'Write a question.';
        final n = opts.where((o) => o.c.text.trim().isNotEmpty).length;
        if (n < 2) return 'Add at least 2 options.';
        return null;
      },
      okLabel: 'Post poll',
      onSave: (vis) async {
        final options = [
          for (final o in opts)
            if (o.c.text.trim().isNotEmpty) o.c.text.trim()
        ];
        try {
          await _itemsRef.doc('poll_$_today').set(<String, dynamic>{
            'type': 'poll',
            'visibility': vis,
            'question': q.c.text.trim(),
            'options': options,
            'counts': [for (final _ in options) 0],
            'total': 0,
            'date': _today,
            'closes_at': Timestamp.fromDate(
                DateTime.now().add(const Duration(hours: 24))),
            'created_at': FieldValue.serverTimestamp(),
            'updated_at': FieldValue.serverTimestamp(),
          });
        } catch (_) {
          _snack('Could not post the poll (one per day).');
        }
      },
    );
  }

  // ---------- reels ----------
  Future<void> _newReel(bool video) async {
    final picker = ImagePicker();
    final XFile? f = video
        ? await picker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: const Duration(seconds: 30))
        : await picker.pickImage(
            source: ImageSource.gallery, maxWidth: 1600, imageQuality: 82);
    if (f == null) return;
    if (await f.length() > 25 * 1024 * 1024) {
      _snack('That file is over 25 MB.');
      return;
    }
    int dur = 0;
    if (video) {
      try {
        final c = VideoPlayerController.networkUrl(Uri.parse(f.path));
        await c.initialize();
        dur = c.value.duration.inSeconds;
        if (c.value.duration.inMilliseconds > 30500) {
          await c.dispose();
          _snack('Videos can be up to 30 seconds.');
          return;
        }
        await c.dispose();
      } catch (_) {}
    }
    final cap = _F('Caption', max: 150);
    await _form(
      video ? 'New video reel' : 'New photo reel',
      [cap],
      okLabel: 'Upload',
      onSave: (vis) async {
        setState(() => _busy = true);
        try {
          final url = await _upload(f, 'reels');
          await _itemsRef.add(<String, dynamic>{
            'type': 'reel',
            'visibility': vis,
            'media_url': url,
            'media_type': video ? 'video' : 'photo',
            'caption': cap.c.text.trim(),
            if (video) 'duration_sec': dur < 1 ? 1 : dur,
            'created_at': FieldValue.serverTimestamp(),
            'updated_at': FieldValue.serverTimestamp(),
          });
          _snack('Reel added');
        } catch (_) {
          _snack('Could not upload the reel.');
        }
        _set(() => _busy = false);
      },
    );
  }

  // ---------- legacy circle ----------
  Future<void> _circleCall(String fn, String uid, String err) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable(fn)
          .call(<String, dynamic>{'memberUid': uid});
    } on FirebaseFunctionsException catch (e) {
      _snack(e.message ?? err);
    } catch (_) {
      _snack(err);
    }
  }

  // ---------- build ----------
  List<Map<String, dynamic>> _ofType(String t) =>
      _items.where((m) => m['type'] == t).toList();

  Widget _row(Widget lead, String title, String sub, List<Widget> actions) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          lead,
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _st(14, Colors.white, w: FontWeight.w600)),
              if (sub.isNotEmpty)
                Text(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _st(12, _sMuted)),
            ]),
          ),
          ...actions,
        ]),
      );

  Widget _iconBtn(IconData i, VoidCallback? f, {String? tip}) => IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: tip,
      onPressed: f,
      icon: Icon(i, color: _sGold, size: 20));

  @override
  Widget build(BuildContext context) {
    if (_me.isEmpty) {
      return Text('Please sign in.', style: _st(14, _sMuted));
    }
    final anthem = _items.where((m) => m['_id'] == 'anthem').toList();
    final cards = _ofType('card');
    final polls = _ofType('poll')
      ..sort((a, b) =>
          (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));
    final reels = _ofType('reel');
    final inCircle = _circle.map((m) => m['_id']).toSet();
    final addable =
        _followers.where((m) => !inCircle.contains(m['_id'])).toList();
    final order = _order;

    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_busy) const LinearProgressIndicator(color: _sGold),
        _card(
            'Sections',
            [
              for (var i = 0; i < order.length; i++)
                Row(children: [
                  _iconBtn(Icons.arrow_upward,
                      i == 0 ? null : () => _move(order[i], -1),
                      tip: 'Move up'),
                  _iconBtn(Icons.arrow_downward,
                      i == order.length - 1 ? null : () => _move(order[i], 1),
                      tip: 'Move down'),
                  Expanded(
                      child: Text(_sLabels[order[i]] ?? order[i],
                          style: _st(14, Colors.white, w: FontWeight.w600))),
                  Switch(
                    value: _on(order[i]),
                    activeColor: _sGold,
                    onChanged: (v) => _toggle(order[i], v),
                  ),
                ]),
            ],
            hint: 'Choose what shows on your profile and in what order.'),
        _card('Bio', [
          TextField(
              controller: _bio,
              maxLength: 300,
              maxLines: 4,
              minLines: 2,
              style: _st(14, Colors.white),
              decoration: _dec('About you')),
          Align(
              alignment: Alignment.centerRight,
              child: _btn('Save bio', _saveBio)),
        ]),
        _card('Interests', [
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final i in _interests)
              Chip(
                label: Text(i, style: _st(13, _sNavy, w: FontWeight.w600)),
                backgroundColor: _sGold,
                deleteIconColor: _sNavy,
                onDeleted: () =>
                    _saveInterests(_interests.where((e) => e != i).toList()),
              ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _interestC,
                maxLength: 24,
                style: _st(14, Colors.white),
                decoration: _dec('Add an interest'),
                onSubmitted: (_) => _addInterest(),
              ),
            ),
            const SizedBox(width: 8),
            _btn('Add', _addInterest),
          ]),
          Text('${_interests.length}/10', style: _st(12, _sMuted)),
        ]),
        _card(
            'Profile Anthem',
            [
              if (anthem.isEmpty)
                _btn('Add anthem', () => _editAnthem(null),
                    icon: Icons.music_note)
              else
                _row(
                    const Padding(
                        padding: EdgeInsets.only(right: 10),
                        child: Icon(Icons.music_note, color: _sGold)),
                    (anthem.first['title'] ?? '').toString(),
                    (anthem.first['artist'] ?? '').toString(),
                    [
                      _lockIf(anthem.first),
                      _iconBtn(Icons.edit, () => _editAnthem(anthem.first),
                          tip: 'Change'),
                      _iconBtn(Icons.delete_outline,
                          () => _deleteItem(anthem.first, 'anthem'),
                          tip: 'Remove'),
                    ]),
            ],
            hint:
                'Paste a link from Apple Music, Spotify or YouTube. Nothing is hosted by PDFAM.'),
        _card('Pass-It-On cards', [
          for (final m in cards)
            _row(
                const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: Icon(Icons.style, color: _sGold)),
                (m['title'] ?? '').toString(),
                (m['body'] ?? '').toString(),
                [
                  _lockIf(m),
                  _iconBtn(Icons.edit, () => _editCard(m)),
                  _iconBtn(Icons.delete_outline, () => _deleteItem(m, 'card')),
                ]),
          const SizedBox(height: 6),
          _btn('New card', () => _editCard(null), icon: Icons.add),
        ]),
        _card(
            'Daily Poll',
            [
              for (final m in polls)
                _row(
                    const Padding(
                        padding: EdgeInsets.only(right: 10),
                        child: Icon(Icons.poll, color: _sGold)),
                    (m['question'] ?? '').toString(),
                    '${m['date'] ?? ''} · ${m['total'] ?? 0} votes',
                    [
                      _lockIf(m),
                      _iconBtn(
                          Icons.delete_outline, () => _deleteItem(m, 'poll')),
                    ]),
              const SizedBox(height: 6),
              _btn('New poll', _newPoll, icon: Icons.add),
            ],
            hint: 'One poll per day. It closes after 24 hours.'),
        _card(
            'Story Reels',
            [
              for (final m in reels)
                _row(
                    Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Icon(
                            m['media_type'] == 'video'
                                ? Icons.videocam
                                : Icons.image,
                            color: _sGold)),
                    (m['caption'] ?? '').toString().isEmpty
                        ? (m['media_type'] == 'video'
                            ? 'Video reel'
                            : 'Photo reel')
                        : (m['caption'] ?? '').toString(),
                    '',
                    [
                      _lockIf(m),
                      _iconBtn(
                          Icons.delete_outline, () => _deleteItem(m, 'reel')),
                    ]),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _btn('Add photo', _busy ? null : () => _newReel(false),
                    icon: Icons.image),
                _btn('Add video', _busy ? null : () => _newReel(true),
                    icon: Icons.videocam, filled: false),
              ]),
            ],
            hint: 'Photos or videos up to 30 seconds and 25 MB.'),
        _card('Legacy Circle', [
          if (_circle.isEmpty)
            Text(
                'No one yet. Add approved followers to share circle-only items.',
                style: _st(13, _sMuted)),
          for (final m in _circle)
            _row(
                const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: Icon(Icons.favorite, color: _sGold, size: 20)),
                '@${m['handle'] ?? ''}',
                (m['name'] ?? '').toString(),
                [
                  _iconBtn(
                      Icons.person_remove,
                      () => _circleCall('removeFromLegacyCircle',
                          m['_id'].toString(), 'Could not remove.'),
                      tip: 'Remove'),
                ]),
          const SizedBox(height: 10),
          Text('Add from your approved followers',
              style: _st(13, Colors.white, w: FontWeight.w700)),
          if (addable.isEmpty)
            Text('No more approved followers to add.', style: _st(12, _sMuted)),
          for (final m in addable)
            _row(
                const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child:
                        Icon(Icons.person_outline, color: _sMuted, size: 20)),
                '@${m['follower_handle'] ?? ''}',
                (m['follower_name'] ?? '').toString(),
                [
                  _iconBtn(
                      Icons.person_add,
                      () => _circleCall('addToLegacyCircle',
                          m['_id'].toString(), 'Could not add.'),
                      tip: 'Add'),
                ]),
        ]),
        const SizedBox(height: 40),
      ]),
    );
  }
}
