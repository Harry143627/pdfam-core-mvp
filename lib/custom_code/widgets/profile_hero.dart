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
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '/custom_code/widgets/pdfam_my_avatar.dart';
import '/custom_code/widgets/profile_sections.dart';
import '/custom_code/widgets/tier_badge.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

/// Profile top: @handle + tier pill + settings gear, avatar, name, bio, Preview
/// and Edit buttons, All/Reels/Pass-It-On/Friends filter, Legacy Circle row and
/// the owner's content for the selected filter.
class ProfileHero extends StatefulWidget {
  const ProfileHero({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<ProfileHero> createState() => _ProfileHeroState();
}

class _ProfileHeroState extends State<ProfileHero> {
  final _db = FirebaseFirestore.instance;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  String _handle = '', _name = '', _photo = '', _bio = '';
  String _filter = 'All';
  List<Map<String, dynamic>> _circle = [];
  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _reels = [];
  List<Map<String, dynamic>> _cards = [];
  final List<StreamSubscription> _subs = [];

  @override
  void initState() {
    super.initState();
    if (_uid.isEmpty) return;
    _subs.add(_db.collection('users').doc(_uid).snapshots().listen((s) {
      final d = s.data() ?? {};
      if (!mounted) return;
      setState(() {
        _handle = (d['user_handle'] ?? '')
            .toString()
            .replaceFirst(RegExp(r'^@+'), '');
        _name = (d['display_name'] ?? '').toString();
        _photo = (d['photo_url'] ?? '').toString();
      });
    }, onError: (_) {}));
    _subs
        .add(_db.collection('profileDetails').doc(_uid).snapshots().listen((s) {
      if (mounted)
        setState(() => _bio = (s.data()?['bio'] ?? '').toString().trim());
    }, onError: (_) {}));
    _subs.add(_db
        .collection('profileItems')
        .doc(_uid)
        .collection('items')
        .snapshots()
        .listen((s) {
      int ms(dynamic t) => t is Timestamp ? t.millisecondsSinceEpoch : 0;
      final all = s.docs.map((d) => {...d.data(), '_id': d.id}).toList()
        ..sort((a, b) => ms(b['created_at']).compareTo(ms(a['created_at'])));
      if (!mounted) return;
      setState(() {
        _reels = all.where((m) => m['type'] == 'reel').toList();
        _cards = all.where((m) => m['type'] == 'card').toList();
      });
    }, onError: (_) {}));
    _subs.add(_db
        .collection('users')
        .doc(_uid)
        .collection('legacyCircle')
        .snapshots()
        .listen((s) async {
      _circle = await _people(s.docs.map((d) => d.id).toList(), s.docs);
      await _loadFriends();
      if (mounted) setState(() {});
    }, onError: (_) {}));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _people(List<String> uids,
      [List<QueryDocumentSnapshot<Map<String, dynamic>>>? docs]) async {
    final out = <Map<String, dynamic>>[];
    for (final u in uids.take(20)) {
      String handle = '', photo = '';
      try {
        final p = await _db.collection('publicProfiles').doc(u).get();
        handle = (p.data()?['handle'] ?? '').toString();
        photo = (p.data()?['photo_url'] ?? '').toString();
      } catch (_) {}
      out.add({
        'uid': u,
        'handle': handle.replaceFirst(RegExp(r'^@+'), ''),
        'photo': photo
      });
    }
    return out;
  }

  Future<void> _loadFriends() async {
    try {
      final f =
          await _db.collection('users').doc(_uid).collection('following').get();
      final ids = f.docs
          .where((d) => (d.data()['status'] ?? '') == 'approved')
          .map((d) => d.id)
          .where((id) => !_circle.any((c) => c['uid'] == id))
          .toList();
      final more = await _people(ids);
      _friends = [..._circle, ...more];
    } catch (_) {
      _friends = [..._circle];
    }
  }

  Widget _pill(String label) {
    final sel = _filter == label;
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? _gold : _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? _gold : _gold.withOpacity(0.3)),
        ),
        child: Text(label,
            style: _t(13, sel ? _navy : Color(0xFFF5F1E6),
                w: sel ? FontWeight.w800 : FontWeight.w500)),
      ),
    );
  }

  Widget _circ(String handle, String photo, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _card,
        border: Border.all(color: _gold, width: 1.5),
        image: photo.isNotEmpty
            ? DecorationImage(image: NetworkImage(photo), fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: photo.isEmpty
          ? Text(handle.isEmpty ? '?' : handle[0].toUpperCase(),
              style: _t(size * 0.4, _gold, w: FontWeight.w700))
          : null,
    );
  }

  void _openReel(int i) {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PdfamReelViewer(
          items: _reels,
          start: i,
          ownerUid: _uid,
          ownerHandle: _handle,
          ownerPhoto: _photo,
          isOwner: true),
    ));
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(t, style: _t(17, Color(0xFFF5F1E6), w: FontWeight.w600)),
      );

  Widget _empty(String t) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.25)),
            gradient: pdfamCardGradient),
        child: Text(t, style: _t(13, _muted)),
      );

  Widget _reelsRow() {
    if (_reels.isEmpty)
      return _empty('No reels yet. Add one from Edit Profile.');
    return SizedBox(
      height: 150,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _reels.length,
        itemBuilder: (c, i) => Padding(
          padding: const EdgeInsets.only(right: 10),
          child: GestureDetector(
              onTap: () => _openReel(i),
              child: PdfamReelThumb(item: _reels[i], width: 110, height: 150)),
        ),
      ),
    );
  }

  Widget _cardTile(Map<String, dynamic> m) {
    final img = (m['image_url'] ?? '').toString();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withOpacity(0.3)),
          gradient: pdfamCardGradient),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (img.isNotEmpty)
          Image.network(img,
              width: double.infinity,
              height: 170,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (m['visibility'] == 'circle')
                const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.lock, color: _gold, size: 14)),
              Expanded(
                  child: Text((m['title'] ?? '').toString(),
                      style: _t(16, Color(0xFFF5F1E6), w: FontWeight.w700))),
            ]),
            const SizedBox(height: 6),
            Text((m['body'] ?? '').toString(), style: _t(13.5, _muted)),
          ]),
        ),
      ]),
    );
  }

  Widget _friendsGrid() {
    if (_friends.isEmpty)
      return _empty(
          'Your Legacy Circle and approved follows will appear here.');
    return Wrap(spacing: 14, runSpacing: 14, children: [
      for (final f in _friends)
        GestureDetector(
          onTap: () => context.pushNamed('PublicProfilePage', queryParameters: {
            'targetUid': (f['uid'] ?? '').toString(),
            'targetHandle': (f['handle'] ?? '').toString()
          }),
          child: SizedBox(
            width: 70,
            child: Column(children: [
              _circ((f['handle'] ?? '').toString(),
                  (f['photo'] ?? '').toString(), 62),
              const SizedBox(height: 6),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('@${f['handle']}',
                      maxLines: 1, softWrap: false, style: _t(11, _muted))),
            ]),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        GestureDetector(
          onTap: () => context.pop(),
          child: const SizedBox(
              width: 34,
              height: 40,
              child: Icon(Icons.arrow_back_ios_new, color: _gold, size: 18)),
        ),
        Expanded(
          child: Row(children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(_handle.isEmpty ? 'Profile' : '@$_handle',
                    maxLines: 1, style: _t(22, _gold, w: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 8),
            TierBadge(uid: _uid),
          ]),
        ),
        GestureDetector(
          onTap: () => context.pushNamed('AccountPrivacyPage'),
          child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(Icons.settings_outlined, color: _gold, size: 24)),
        ),
      ]),
      const SizedBox(height: 16),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.3)),
            gradient: pdfamCardGradient),
        child: Column(children: [
          const PdfamMyAvatar(width: 104, height: 104),
          const SizedBox(height: 12),
          Text(
              _name.isEmpty
                  ? (_handle.isEmpty ? 'Your name' : '@$_handle')
                  : _name,
              textAlign: TextAlign.center,
              style: _t(20, Color(0xFFF5F1E6), w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(_bio.isEmpty ? 'Add a one-line bio in Edit Profile' : _bio,
              textAlign: TextAlign.center, style: _t(13, _muted)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => context.pushNamed('PublicProfilePage',
                    queryParameters: {
                      'targetUid': _uid,
                      'targetHandle': _handle
                    }),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _gold, borderRadius: BorderRadius.circular(12)),
                  child: Text('Preview My Page',
                      style: _t(13.5, _navy, w: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () => context.pushNamed('ProfileStudioPage'),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _gold, width: 1.3)),
                  child: Text('Edit Profile',
                      style: _t(13.5, _gold, w: FontWeight.w700)),
                ),
              ),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 20),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final f in const ['All', 'Reels', 'Pass-It-On', 'Friends'])
            _pill(f),
        ]),
      ),
      const SizedBox(height: 20),
      if (_filter == 'All' || _filter == 'Friends') ...[
        _title('Legacy Circle & Friends'),
        SizedBox(
          height: 96,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final m in (_filter == 'Friends' ? _friends : _circle))
              GestureDetector(
                onTap: () =>
                    context.pushNamed('PublicProfilePage', queryParameters: {
                  'targetUid': (m['uid'] ?? '').toString(),
                  'targetHandle': (m['handle'] ?? '').toString()
                }),
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Column(children: [
                    _circ((m['handle'] ?? '').toString(),
                        (m['photo'] ?? '').toString(), 62),
                    const SizedBox(height: 6),
                    SizedBox(
                        width: 66,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('@${m['handle']}',
                                maxLines: 1,
                                softWrap: false,
                                textAlign: TextAlign.center,
                                style: _t(11, _muted)))),
                  ]),
                ),
              ),
            GestureDetector(
              onTap: () => context.pushNamed('ProfileStudioPage'),
              child: Column(children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _card,
                      border: Border.all(color: _gold.withOpacity(0.5))),
                  child: const Icon(Icons.add, color: _gold, size: 26),
                ),
                const SizedBox(height: 6),
                Text('+ Add', style: _t(12, _gold)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 20),
      ],
      if (_filter == 'All' || _filter == 'Reels') ...[
        _title('Story Reels'),
        _reelsRow(),
        const SizedBox(height: 20),
      ],
      if (_filter == 'All' || _filter == 'Pass-It-On') ...[
        _title('Pass-It-On'),
        if (_cards.isEmpty)
          _empty('No Pass-It-On cards yet. Add one from Edit Profile.'),
        for (final c in _cards) _cardTile(c),
      ],
    ]);
  }
}
