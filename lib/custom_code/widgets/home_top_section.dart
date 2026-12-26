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
import '/custom_code/widgets/live_stream_view.dart';

import '/custom_code/widgets/sample_kit.dart';

import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/custom_code/widgets/profile_sections.dart';
import '/custom_code/widgets/topic_feed_view.dart';
import '/custom_code/widgets/pdfam_my_avatar.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

/// Home, top to bottom: story circles, Finish Your Sanctuary (new accounts),
/// Preview My Legacy Page bar, quick-post bar, and four quick tiles.
class HomeTopSection extends StatefulWidget {
  const HomeTopSection({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<HomeTopSection> createState() => _HomeTopSectionState();
}

class _HomeTopSectionState extends State<HomeTopSection> {
  final _db = FirebaseFirestore.instance;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  String _handle = '';
  String _photo = '';
  bool _hasPhoto = false;
  bool _hasCircle = false;
  bool _previewed = false;
  bool _dismissed = false;
  bool _prefsReady = false;
  int _balanceCents = -1;
  List<Map<String, dynamic>> _stories = [];
  final List<dynamic> _subs = [];

  String get _kPrev => 'pdfam_sanctuary_preview_$_uid';
  String get _kDone => 'pdfam_sanctuary_done_$_uid';

  @override
  void initState() {
    super.initState();
    PdfamCallBanner.start();
    if (_uid.isEmpty) return;
    _loadPrefs();
    _subs.add(_db.collection('users').doc(_uid).snapshots().listen((s) {
      final d = s.data() ?? {};
      if (!mounted) return;
      setState(() {
        _handle = (d['user_handle'] ?? '')
            .toString()
            .replaceFirst(RegExp(r'^@+'), '');
        _photo = (d['photo_url'] ?? '').toString();
        _hasPhoto = _photo.isNotEmpty;
      });
    }, onError: (_) {}));
    _subs.add(_db
        .collection('users')
        .doc(_uid)
        .collection('legacyCircle')
        .limit(1)
        .snapshots()
        .listen((s) {
      if (mounted) setState(() => _hasCircle = s.docs.isNotEmpty);
    }, onError: (_) {}));
    _loadStories();
    _loadBalance();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _previewed = p.getBool(_kPrev) == true;
        _dismissed = p.getBool(_kDone) == true;
        _prefsReady = true;
      });
    } catch (_) {
      if (mounted) setState(() => _prefsReady = true);
    }
  }

  Future<void> _setPref(String key, bool v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(key, v);
    } catch (_) {}
  }

  Future<void> _loadStories() async {
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('listStories')
          .call();
      final l =
          (Map<String, dynamic>.from(r.data as Map)['stories'] as List?) ??
              const [];
      if (mounted) {
        setState(() => _stories = [
              for (final e in l) Map<String, dynamic>.from(e as Map)
            ]);
      }
    } catch (_) {}
  }

  Future<void> _loadBalance() async {
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('getMyLoveTokenBalance')
          .call();
      final m = Map<String, dynamic>.from(r.data as Map);
      if (mounted) {
        setState(
            () => _balanceCents = (m['availableCents'] as num?)?.toInt() ?? 0);
      }
    } catch (_) {}
  }

  void _openLegacyPage() {
    _setPref(_kPrev, true);
    if (mounted) setState(() => _previewed = true);
    context.pushNamed('PublicProfilePage', queryParameters: <String, String>{
      'targetUid': _uid,
      'targetHandle': _handle,
    });
  }

  // ---------- Stories ----------
  void _openStory(Map<String, dynamic> s) {
    final items = [
      for (final e in (s['items'] as List? ?? const []))
        Map<String, dynamic>.from(e as Map)
    ];
    if (items.isEmpty) return;
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PdfamReelViewer(
            items: items,
            start: 0,
            ownerUid: (s['uid'] ?? '').toString(),
            ownerHandle: (s['handle'] ?? '').toString(),
            ownerPhoto: (s['photo_url'] ?? '').toString(),
            isOwner: false)));
  }

  Future<void> _addStory() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: _navy,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Add Story Reel',
                style: TextStyle(
                    color: Color(0xFFF5F1E6),
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Short photo or video moments up to 30 seconds',
                style: TextStyle(color: _muted, fontSize: 13)),
            const SizedBox(height: 16),
            _sheetRow(ctx, Icons.photo_outlined, 'Add a photo', 'photo'),
            const SizedBox(height: 10),
            _sheetRow(ctx, Icons.videocam_outlined,
                'Add a video or manage my reels', 'studio'),
          ]),
        ),
      ),
    );
    if (choice == 'studio' && mounted) {
      context.pushNamed('ProfileStudioPage');
    } else if (choice == 'photo') {
      await _addPhotoStory();
    }
  }

  Widget _sheetRow(BuildContext ctx, IconData icon, String label, String v) =>
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pop(ctx, v),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.35)),
          ),
          child: Row(children: [
            Icon(icon, color: _gold, size: 22),
            const SizedBox(width: 12),
            Text(label,
                style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 15)),
          ]),
        ),
      );

  Future<void> _addPhotoStory() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final p = await ImagePicker().pickImage(
          source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
      if (p == null || !mounted) return;
      bool circleOnly = false;
      try {
        final ps = await _db.collection('profileSettings').doc(_uid).get();
        circleOnly = ps.data()?['legacy_circle_only'] == true;
      } catch (_) {}
      final vis = circleOnly
          ? 'circle'
          : await showDialog<String>(
              context: context,
              builder: (ctx) => PdfamDialog(
                backgroundColor: _card,
                title: const Text('Who can see this reel?',
                    style: TextStyle(color: Color(0xFFF5F1E6), fontSize: 17)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, 'circle'),
                      child: const Text('Legacy Circle',
                          style: TextStyle(color: _gold))),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, 'public'),
                      child:
                          const Text('Public', style: TextStyle(color: _gold))),
                ],
              ),
            );
      if (vis == null) return;
      messenger
          .showSnackBar(const SnackBar(content: Text('Uploading your reel')));
      final Uint8List bytes = await p.readAsBytes();
      final ref = FirebaseStorage.instance.ref(
          'users/$_uid/reels/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('createProfileItem')
          .call(<String, dynamic>{
        'type': 'reel',
        'payload': <String, dynamic>{
          'media_type': 'photo',
          'media_url': url,
          'caption': '',
          'visibility': vis,
        },
      });
      messenger.showSnackBar(const SnackBar(content: Text('Reel added')));
    } on FirebaseFunctionsException catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(e.code == 'resource-exhausted'
              ? 'Free includes one Story Reel. Choose Legacy+ to add more.'
              : 'Could not add the reel. Please try again.')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not add the reel. Please try again.')));
    }
  }

  Widget _circleAvatar(String photo, String handle, double size,
      {Color border = _gold}) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF1C3A70),
        border: Border.all(color: border, width: 2),
        image: photo.isEmpty
            ? null
            : DecorationImage(image: NetworkImage(photo), fit: BoxFit.cover),
      ),
      child: photo.isNotEmpty
          ? null
          : Text(handle.isEmpty ? '?' : handle[0].toUpperCase(),
              style: TextStyle(
                  color: _gold,
                  fontSize: size * 0.38,
                  fontWeight: FontWeight.w700)),
    );
  }

  Widget _storyItem(Widget avatar, String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 68,
          child: Column(children: [
            avatar,
            const SizedBox(height: 6),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                        color: Color(0xFFF5F1E6), fontSize: 12))),
          ]),
        ),
      );

  Widget _storiesRow() {
    return SizedBox(
      height: 92,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        _storyItem(
          SizedBox(
            width: 62,
            height: 62,
            child: Stack(clipBehavior: Clip.none, children: [
              if (_photo.isEmpty)
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _card,
                      border: Border.all(color: _gold.withOpacity(0.6))),
                  child: const Icon(Icons.add, color: _gold, size: 28),
                )
              else
                _circleAvatar(_photo, _handle, 62,
                    border: _gold.withOpacity(0.5)),
              if (_photo.isNotEmpty)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _gold,
                        border: Border.all(color: _navy, width: 2)),
                    child: const Icon(Icons.add, size: 15, color: _navy),
                  ),
                ),
            ]),
          ),
          'My Story (+)',
          _addStory,
        ),
        PdfamSamplesOn(builder: (context, show) {
          PdfamSampleStore.real(
              'home_story', _stories.any((s) => s['uid'] == _uid));
          if (!show('home_story')) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(left: 12),
            child: GestureDetector(
              onTap: () => pdfamSampleViewer(
                  context, 'sample_reel_1.jpg', 'home_story', _addStory),
              child: SizedBox(
                width: 86,
                child: Column(children: [
                  SizedBox(
                    width: 62,
                    height: 62,
                    child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: _gold, width: 2)),
                            child: CircleAvatar(
                                radius: 28,
                                backgroundImage: NetworkImage(
                                    pdfamSampleUrl('sample_reel_1.jpg'))),
                          ),
                          Positioned(
                              bottom: -5, child: pdfamSamplePill('Sample')),
                        ]),
                  ),
                  const SizedBox(height: 6),
                  const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Sample: Sunday',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                              color: Color(0xFFF5F1E6), fontSize: 12))),
                ]),
              ),
            ),
          );
        }),
        for (final s in _stories)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: _storyItem(
              _circleAvatar((s['photo_url'] ?? '').toString(),
                  (s['handle'] ?? '').toString(), 62),
              '@${s['handle']}',
              () => _openStory(s),
            ),
          ),
      ]),
    );
  }

  // ---------- Finish Your Sanctuary ----------
  Widget _step(int n, String label, bool done, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: done ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: done ? _gold : _muted),
              color: done ? _gold : Colors.transparent,
            ),
            child: done
                ? const Icon(Icons.check, size: 17, color: _navy)
                : Text('$n',
                    style: const TextStyle(color: _muted, fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: TextStyle(
                    color: done ? _muted : Color(0xFFF5F1E6),
                    fontSize: 14,
                    decoration: done
                        ? TextDecoration.lineThrough
                        : TextDecoration.none)),
          ),
          if (!done) const Icon(Icons.chevron_right, color: _muted, size: 20),
        ]),
      ),
    );
  }

  Future<void> _pickPhotoStep() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery, imageQuality: 85, maxWidth: 1024);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final ref = FirebaseStorage.instance.ref(
          'users/$_uid/profile/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      await _db.collection('users').doc(_uid).update({'photo_url': url});
      try {
        await _db
            .collection('publicProfiles')
            .doc(_uid)
            .set({'photo_url': url}, SetOptions(merge: true));
      } catch (_) {}
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not update your photo. Please try again.')));
    }
  }

  bool _open = false;

  /// The checklist is only for accounts created in the last week.
  bool get _isNew {
    final t = FirebaseAuth.instance.currentUser?.metadata.creationTime;
    return t != null && DateTime.now().difference(t).inDays < 7;
  }

  Widget _finishCard() {
    final done = [_hasPhoto, _previewed, _hasCircle].where((v) => v).length;
    if (!_prefsReady || _dismissed || _uid.isEmpty || !_isNew) {
      return const SizedBox.shrink();
    }
    if (done == 3) {
      _setPref(_kDone, true);
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold.withOpacity(0.35)),
            gradient: pdfamCardGradient),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Flexible(
                      child: Text('Finish Your Sanctuary \u00b7 $done/3',
                          style: const TextStyle(
                              color: Color(0xFFF5F1E6),
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ),
                    Icon(_open ? Icons.expand_less : Icons.expand_more,
                        color: _gold, size: 20),
                  ]),
                ),
              ),
            ),
            InkWell(
              onTap: () {
                _setPref(_kDone, true);
                setState(() => _dismissed = true);
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close, color: _muted, size: 18),
              ),
            ),
          ]),
          if (_open) ...[
            _step(1, 'Add your profile photo', _hasPhoto, _pickPhotoStep),
            _step(2, 'Preview your Legacy Page', _previewed, _openLegacyPage),
            _step(3, 'Add 1 person you trust to your Legacy Circle', _hasCircle,
                () => context.pushNamed('ProfileStudioPage')),
          ],
        ]),
      ),
    );
  }

  // ---------- Quick post and shortcuts ----------
  Future<void> _photoPost() async {
    final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1600, imageQuality: 82);
    if (photo != null && mounted) {
      await pdfamOpenShareThought(context, photo: photo);
    }
  }

  Widget _quickPost() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Expanded(
            child: Container(
              height: 46,
              padding: const EdgeInsets.only(left: 14),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _gold.withOpacity(0.35)),
                  gradient: pdfamCardGradient),
              child: Row(children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => pdfamOpenShareThought(context),
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: const Text("Share a photo",
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(color: _muted, fontSize: 13))),
                  ),
                ),
                IconButton(
                  tooltip: 'Share a photo',
                  icon: const Icon(Icons.photo_camera_outlined,
                      color: _gold, size: 20),
                  onPressed: _photoPost,
                ),
              ]),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: _gold,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => pdfamOpenShareThought(context),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Text('Post',
                    style: TextStyle(
                        color: _navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
      );

  Widget _shortcut(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Column(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _card,
                  border: Border.all(color: _gold.withOpacity(0.45))),
              child: Icon(icon, color: _gold, size: 19),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                      color: Color(0xFFF5F1E6), fontSize: 10.5)),
            ),
          ]),
        ),
      );

  Widget _tiles() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          _shortcut(Icons.favorite_border, 'Send Love',
              () => context.pushNamed('SendLoveTokenPage')),
          _shortcut(Icons.account_balance_wallet_outlined, 'Wallet',
              () => context.pushNamed('LoveWalletPage')),
          _shortcut(Icons.spa_outlined, 'Reset Me',
              () => context.pushNamed('ResetMePage')),
          _shortcut(Icons.wb_twilight, 'Check-In',
              () => context.pushNamed('CheckInPage')),
          _shortcut(Icons.account_circle_outlined, 'My Page', _openLegacyPage),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) return const SizedBox.shrink();
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
              padding: const EdgeInsets.only(bottom: 14), child: _storiesRow()),
          _finishCard(),
          _quickPost(),
          _tiles(),
        ]);
  }
}
