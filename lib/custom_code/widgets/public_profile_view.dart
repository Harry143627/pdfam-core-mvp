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

import '/custom_code/widgets/chat_center.dart';
import '/custom_code/widgets/memorial_center.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '/custom_code/widgets/profile_sections.dart';

import '/app_constants.dart' show FFAppConstants;

/// Legacy Page (public profile view, also used for "Preview my page").
/// Name, @handle, photo, tier badge and Send Love are always shown. Bio,
/// interests, story reels, anthem, Pass-It-On, polls, Cherished Moments and
/// live rooms only when public, owner or approved follower. The owner always
/// sees it as a visitor would, with a slim "Preview" banner.
class PublicProfileView extends StatefulWidget {
  const PublicProfileView(
      {super.key, this.width, this.height, this.targetUid, this.targetHandle});

  final double? width;
  final double? height;
  final String? targetUid;
  final String? targetHandle;

  @override
  State<PublicProfileView> createState() => _PublicProfileViewState();
}

class _PublicProfileViewState extends State<PublicProfileView> {
  static const _gold = Color(0xFFD4AF37);
  static const _card = Color(0xFF0C224A);
  static const _muted = Color(0xFFB9C2D6);
  static const _navy = Color(0xFF060E1F);

  final _db = FirebaseFirestore.instance;
  String _uid = '';
  String _memorialId = '';
  String _handle = '';
  String _photo = '';
  String _name = '';
  bool _verified = false;
  bool _loading = true;
  String _error = '';
  bool _busy = false;
  bool _iBlocked = false;
  bool _inCircle = false;
  Map<String, dynamic> _details = {};
  Map<String, dynamic> _layout = {};
  final List<StreamSubscription> _subs = [];

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> _blockDoc2(String other) =>
      _db.collection('users').doc(_me).collection('blocked').doc(other);

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    var uid = (widget.targetUid ?? '').trim();
    var handle = (widget.targetHandle ?? '').trim();
    try {
      if (uid.isNotEmpty && handle.isEmpty) {
        final p = await _db.collection('publicProfiles').doc(uid).get();
        handle = (p.data()?['handle'] ?? '').toString();
        _photo = (p.data()?['photo_url'] ?? '').toString();
      }
      if (handle.isNotEmpty) {
        final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
            .httpsCallable('lookupHandle')
            .call(<String, dynamic>{'handle': handle});
        final d = Map<String, dynamic>.from(r.data as Map);
        if (d['found'] == true) {
          uid = (d['uid'] ?? uid).toString();
          handle = (d['handle'] ?? handle).toString();
          final img = (d['profile_image_url'] ?? '').toString();
          if (img.isNotEmpty) _photo = img;
          _verified = d['verified'] == true;
        } else if (d['self'] == true && uid.isEmpty) {
          uid = _me;
        } else if (uid.isEmpty) {
          _error = 'No member found with that handle.';
          final m = await FirebaseFunctions.instanceFor(region: 'us-central1')
              .httpsCallable('getMemorialPage')
              .call(<String, dynamic>{'handle': handle});
          final md = Map<String, dynamic>.from(m.data as Map);
          if (md['found'] == true) _memorialId = md['memorialId'].toString();
        }
      }
      if (uid.isNotEmpty && _photo.isEmpty) {
        final p = await _db.collection('publicProfiles').doc(uid).get();
        _photo = (p.data()?['photo_url'] ?? '').toString();
      }
      if (uid.isNotEmpty) {
        try {
          final u = await _db.collection('users').doc(uid).get();
          _name = (u.data()?['display_name'] ?? '').toString();
        } catch (_) {}
      }
    } catch (_) {
      if (uid.isEmpty) _error = 'Could not load this profile.';
    }
    if (!mounted) return;
    if (uid.isNotEmpty && uid != _me && _me.isNotEmpty) {
      _subs.add(_blockDoc2(uid).snapshots().listen((d) {
        if (mounted) setState(() => _iBlocked = d.exists);
      }, onError: (_) {}));
    }
    if (uid.isNotEmpty) {
      _subs.add(
          _db.collection('profileDetails').doc(uid).snapshots().listen((s) {
        if (mounted) setState(() => _details = s.data() ?? {});
      }, onError: (_) {}));
      _subs
          .add(_db.collection('profileLayout').doc(uid).snapshots().listen((s) {
        if (mounted) setState(() => _layout = s.data() ?? {});
      }, onError: (_) {}));
    }
    setState(() {
      _uid = uid;
      _handle =
          handle.isEmpty ? '' : '@${handle.replaceFirst(RegExp(r'^@+'), '')}';
      _loading = false;
    });
    _checkCircle();
  }

  /// Is the viewer in the owner's Legacy Circle?
  Future<void> _checkCircle() async {
    if (_uid.isEmpty || _me.isEmpty || _uid == _me) return;
    var inCircle = false;
    try {
      final d = await _db
          .collection('users')
          .doc(_uid)
          .collection('legacyCircle')
          .doc(_me)
          .get();
      inCircle = d.exists;
    } catch (_) {
      try {
        final q = await _db
            .collection('profileItems')
            .doc(_uid)
            .collection('items')
            .where('visibility', isEqualTo: 'circle')
            .limit(1)
            .get();
        inCircle = q.docs.isNotEmpty;
      } catch (_) {}
    }
    if (mounted) setState(() => _inCircle = inCircle);
  }

  TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
      TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  DocumentReference<Map<String, dynamic>> get _myFollowDoc =>
      _db.collection('users').doc(_uid).collection('followers').doc(_me);

  Future<void> _callFn(String fn, Map<String, dynamic> data, String err) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable(fn)
          .call(data);
    } on FirebaseFunctionsException catch (e) {
      _snack(e.message ?? err);
    } catch (_) {
      _snack(err);
    }
  }

  Future<void> _follow() async {
    setState(() => _busy = true);
    await _callFn('requestFollow', <String, dynamic>{'targetHandle': _handle},
        'Could not send your follow request.');
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _removeFollow(String confirmText) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: Text(confirmText),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('No')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yes')),
        ],
      ),
    );
    if (ok != true) return;
    await _callFn('unfollowOrRemove', <String, dynamic>{'otherUid': _uid},
        'Could not update. Please try again.');
  }

  DocumentReference<Map<String, dynamic>> get _blockDoc =>
      _db.collection('users').doc(_me).collection('blocked').doc(_uid);

  Future<void> _toggleBlock() async {
    try {
      if (_iBlocked) {
        await _blockDoc.delete();
        _snack('Unblocked');
        pdfamSyncBlock(_uid, false);
      } else {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => _PdfamAlert(
            title: Text('Block $_handle?'),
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
        await _blockDoc
            .set(<String, dynamic>{'created_at': FieldValue.serverTimestamp()});
        await _callFn('unfollowOrRemove', <String, dynamic>{'otherUid': _uid},
            'Blocked, but could not clear follows.');
        try {
          await FirebaseFunctions.instanceFor(region: 'us-central1')
              .httpsCallable('removeFromLegacyCircle')
              .call(<String, dynamic>{'memberUid': _uid});
        } catch (_) {}
        _snack('Blocked');
        pdfamSyncBlock(_uid, true);
      }
    } catch (_) {
      _snack('Could not update. Please try again.');
    }
  }

  Future<void> _respond(bool approve) async {
    await _callFn(
        'respondFollow',
        <String, dynamic>{'followerUid': _uid, 'approve': approve},
        'Could not update. Please try again.');
  }

  void _sendLove() {
    if (_uid == _me) return;
    context.pushNamed('SendLoveTokenPage', queryParameters: <String, String>{
      'preselected': 'true',
      'preUid': _uid,
      'preHandle': _handle,
      'preAvatar': _photo,
      'preVerified': _verified.toString(),
    });
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('DashboardPage');
    }
  }

  void _shieldSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        decoration: const BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: Color(0x3DF5F1E6),
                          borderRadius: BorderRadius.circular(2))),
                ),
                const SizedBox(height: 18),
                Row(children: [
                  const Icon(Icons.shield_outlined, color: _gold, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('This page is private and protected',
                        style: _t(18, Color(0xFFF5F1E6), w: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 16),
                _shieldRow(Icons.public, 'Public page',
                    'Anything marked Public can be seen by anyone who opens this page.'),
                const SizedBox(height: 14),
                _shieldRow(Icons.lock, 'Legacy Circle',
                    'Items marked Legacy Circle are shown only to the few people the owner has chosen to keep close.'),
                const SizedBox(height: 14),
                Text(
                    'There are no likes, comments or reposts here. Report or block anyone from the ⋯ menu.',
                    style: _t(13, _muted).copyWith(height: 1.4)),
              ]),
        ),
      ),
    );
  }

  Widget _shieldRow(IconData icon, String title, String text) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: _gold, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(text, style: _t(13, _muted).copyWith(height: 1.4)),
          ]),
        ),
      ]);

  Widget _appBar(bool isOwner) {
    return SizedBox(
      height: 48,
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: _gold, size: 20),
          onPressed: _back,
        ),
        Expanded(
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_handle,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: _t(17, Color(0xFFF5F1E6), w: FontWeight.w700))),
        ),
        IconButton(
          tooltip: 'Privacy',
          icon: const Icon(Icons.shield_outlined, color: _gold, size: 20),
          onPressed: _shieldSheet,
        ),
        PopupMenuButton<String>(
          icon:
              const Icon(Icons.more_horiz, color: Color(0xFFF5F1E6), size: 24),
          onSelected: (v) async {
            if (v == 'report') {
              await pdfamReportItem(context, _uid, 'page');
            } else if (v == 'block') {
              await _toggleBlock();
            } else if (v == 'edit') {
              context.pushNamed('ProfileStudioPage');
            } else if (v == 'share') {
              try {
                await Share.share(pdfamPageLink(_handle, _uid));
              } catch (_) {
                _snack('Could not open sharing.');
              }
            }
          },
          itemBuilder: (_) => isOwner
              ? const [
                  PopupMenuItem(value: 'edit', child: Text('Edit page')),
                  PopupMenuItem(
                      value: 'share', child: Text('Share my page link')),
                ]
              : [
                  const PopupMenuItem(value: 'report', child: Text('Report')),
                  PopupMenuItem(
                      value: 'block',
                      child: Text(_iBlocked ? 'Unblock' : 'Block')),
                ],
        ),
      ]),
    );
  }

  Widget _previewBanner() => PdfamSamplesOn(
      builder: (context, show) => const ['reels', 'cards', 'tributes'].any(show)
          ? const PdfamSampleBanner(keys: ['reels', 'cards', 'tributes'])
          : _plainBanner());

  Widget _plainBanner() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: _gold.withOpacity(0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _gold.withOpacity(0.5)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('\u{1F441}', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 8),
          Flexible(
            child: Text('Preview: this is how others see your page.',
                textAlign: TextAlign.center,
                style: _t(12, _gold, w: FontWeight.w600)),
          ),
        ]),
      );

  Widget _button(String label, VoidCallback? onTap,
      {bool filled = true, IconData? icon}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? _gold : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: filled ? _navy : _gold),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      softWrap: false,
                      style:
                          _t(14, filled ? _navy : _gold, w: FontWeight.w700))),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(top: 24),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
            gradient: pdfamCardGradient),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: _t(16, Color(0xFFF5F1E6), w: FontWeight.w700)),
          const SizedBox(height: 10),
          child,
        ]),
      );

  Widget _content() {
    return Column(children: [
      ProfileSections(uid: _uid, handle: _handle),
      _section(
        'Cherished Moments',
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _db
              .collection('users')
              .doc(_uid)
              .collection('vaultPhotos')
              .where('source', isEqualTo: 'cherished_moments')
              .limit(18)
              .snapshots(),
          builder: (c, s) {
            if (s.hasError) {
              return Text('No Cherished Moments yet.', style: _t(14, _muted));
            }
            final docs = s.data?.docs ?? const [];
            if (docs.isEmpty) {
              return Text('No Cherished Moments yet.', style: _t(14, _muted));
            }
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final d in docs)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network((d.data()['url'] ?? '').toString(),
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                          width: 96, height: 96, color: Color(0x1AF5F1E6))),
                ),
            ]);
          },
        ),
      ),
      _section(
        'Live rooms',
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _db
              .collection('liveSessions')
              .where('host_uid', isEqualTo: _uid)
              .where('status', isEqualTo: 'live')
              .snapshots(),
          builder: (c, s) {
            final docs = s.data?.docs ?? const [];
            if (docs.isEmpty) {
              return Text('Not live right now.', style: _t(14, _muted));
            }
            return Column(children: [
              for (final d in docs)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.sensors, color: _gold),
                  title: Text((d.data()['title'] ?? 'Live room').toString(),
                      style: _t(14, Color(0xFFF5F1E6), w: FontWeight.w600)),
                  onTap: () => context.pushNamed('LiveRoomPage',
                      queryParameters: <String, String>{'sessionId': d.id}),
                ),
            ]);
          },
        ),
      ),
    ]);
  }

  Widget _header(bool isOwner, bool canSee) {
    final showBio = canSee && _layout['show_bio'] != false;
    final bio = (_details['bio'] ?? '').toString().trim();
    final rawInt = _details['interests'];
    final interests =
        canSee && _layout['show_interests'] != false && rawInt is List
            ? rawInt.map((e) => e.toString()).toList()
            : <String>[];
    final circlePill = isOwner || _inCircle;
    return Column(children: [
      if (isOwner)
        const PdfamMyAvatar(width: 86, height: 86)
      else
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _gold, width: 1)),
          child: CircleAvatar(
            radius: 40,
            backgroundColor: _card,
            backgroundImage: _photo.isNotEmpty ? NetworkImage(_photo) : null,
            child: _photo.isEmpty
                ? const Icon(Icons.person, color: _gold, size: 38)
                : null,
          ),
        ),
      const SizedBox(height: 14),
      Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            Text(_handle, style: _t(22, Color(0xFFF5F1E6), w: FontWeight.w700)),
            TierBadge(uid: _uid),
          ]),
      if (_name.isNotEmpty) ...[
        const SizedBox(height: 2),
        Text(_name, style: _t(14, _muted)),
      ],
      const SizedBox(height: 10),
      if (showBio && bio.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(bio,
              textAlign: TextAlign.center,
              style: _t(14, Color(0xFFF5F1E6).withOpacity(0.9))
                  .copyWith(height: 1.4)),
        ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: circlePill ? _gold.withOpacity(0.14) : Color(0x1AF5F1E6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: circlePill ? _gold.withOpacity(0.6) : Color(0x3DF5F1E6)),
        ),
        child: Text(circlePill ? '\u{1F512} Legacy Circle' : 'Public page',
            style: _t(12, circlePill ? _gold : _muted, w: FontWeight.w700)),
      ),
      if (interests.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in interests)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _gold.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _gold.withOpacity(0.5)),
                  ),
                  child: Text(i, style: _t(13, _gold, w: FontWeight.w600)),
                ),
            ]),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator(color: _gold)));
    }
    if (_memorialId.isNotEmpty) {
      return SizedBox(
          height: MediaQuery.of(context).size.height,
          child: PdfamMemorialScreen(memorialId: _memorialId));
    }
    if (_uid.isEmpty) {
      return Column(children: [
        SizedBox(
          height: 48,
          child: Row(children: [
            IconButton(
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: _gold, size: 20),
                onPressed: _back),
          ]),
        ),
        Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error.isEmpty ? 'Profile not found.' : _error,
                style: _t(15, _muted))),
      ]);
    }
    final isOwner = _uid == _me;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _db.collection('profileSettings').doc(_uid).snapshots(),
      builder: (context, ps) {
        final resolved = ps.hasData && !ps.hasError;
        final isPrivate = ps.data?.data()?['is_private'] == true;
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: isOwner ? null : _myFollowDoc.snapshots(),
          builder: (context, fs) {
            final status = fs.hasError
                ? ''
                : (fs.data?.data()?['status'] ?? '').toString();
            final canSee =
                isOwner || (resolved && (!isPrivate || status == 'approved'));
            final waiting = !isOwner &&
                !ps.hasError &&
                (!resolved || (isPrivate && !fs.hasData && !fs.hasError));
            return Column(children: [
              _appBar(isOwner),
              if (isOwner) _previewBanner(),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(children: [
                    const SizedBox(height: 8),
                    if (canSee && !_iBlocked) ...[
                      _header(isOwner, true),
                      const SizedBox(height: 18),
                      Row(children: [
                        _button('Send Love Token', _sendLove,
                            filled: false, icon: Icons.favorite_border),
                        if (FFAppConstants.kChatEnabled && !isOwner) ...[
                          const SizedBox(width: 12),
                          _button(
                              'Message', () => pdfamOpenDm(context, _handle),
                              filled: false),
                        ],
                      ]),
                    ],
                    if (!isOwner && !_iBlocked && !waiting && !ps.hasError)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(children: [
                          if (status == 'approved')
                            _button('Following',
                                () => _removeFollow('Unfollow $_handle?'),
                                filled: false)
                          else if (status == 'pending')
                            _button(
                                'Requested',
                                () => _removeFollow(
                                    'Cancel your follow request?'),
                                filled: false)
                          else
                            _button(_busy ? 'Saving' : 'Follow',
                                _busy ? null : _follow),
                        ]),
                      ),
                    if (!isOwner && canSee && !_iBlocked)
                      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: _db
                            .collection('users')
                            .doc(_me)
                            .collection('followers')
                            .doc(_uid)
                            .snapshots(),
                        builder: (c, rs) {
                          final pending = !rs.hasError &&
                              rs.data?.data()?['status'] == 'pending';
                          if (!pending) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Row(children: [
                              _button('Approve request', () => _respond(true)),
                              const SizedBox(width: 12),
                              _button('Decline', () => _respond(false),
                                  filled: false),
                            ]),
                          );
                        },
                      ),
                    if (_iBlocked)
                      _section(
                          'Blocked',
                          Text(
                              'You blocked this member. Unblock to follow them again.',
                              style: _t(14, _muted)))
                    else if (waiting)
                      const CircularProgressIndicator(color: _gold)
                    else if (!isOwner && ps.hasError)
                      _section(
                          'Profile unavailable',
                          Text('Please try again later.',
                              style: _t(14, _muted)))
                    else if (canSee)
                      _content()
                    else
                      _section(
                        'Private profile',
                        Row(children: [
                          const Icon(Icons.lock_outline, color: _gold),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(
                                  'This profile is private. Send a follow request to see their moments.',
                                  style: _t(14, Color(0xFFF5F1E6)))),
                        ]),
                      ),
                    const SizedBox(height: 40),
                  ]),
                ),
              ),
            ]);
          },
        );
      },
    );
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
    const gold = Color(0xFFD4AF37);
    return Theme(
      data: Theme.of(context).copyWith(
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: gold)),
      ),
      child: PdfamDialog(
        backgroundColor: backgroundColor ?? const Color(0xFF0C224A),
        surfaceTintColor: Colors.transparent,
        shape: shape ??
            RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: gold.withOpacity(0.5))),
        titleTextStyle: const TextStyle(
            color: Color(0xFFF5F1E6),
            fontSize: 18,
            fontWeight: FontWeight.w700),
        contentTextStyle:
            const TextStyle(color: Color(0xB3F5F1E6), fontSize: 14),
        title: title,
        content: content,
        actions: actions,
      ),
    );
  }
}
