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
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';

/// Public profile: name, @handle, photo, tier badge and Send Love are always
/// shown. Bio, Cherished Moments and live rooms only when public, owner or
/// approved follower.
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
  static const _gold = Color(0xFFE5C185);
  static const _card = Color(0xFF1B2350);
  static const _muted = Color(0xFFA0A5C2);

  final _db = FirebaseFirestore.instance;
  String _uid = '';
  String _handle = '';
  String _photo = '';
  String _name = '';
  bool _verified = false;
  bool _loading = true;
  String _error = '';
  bool _busy = false;
  bool _iBlocked = false;
  StreamSubscription? _blockSub;

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> _blockDoc2(String other) =>
      _db.collection('users').doc(_me).collection('blocked').doc(other);

  @override
  void dispose() {
    _blockSub?.cancel();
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
        } else if (uid.isEmpty) {
          _error = 'No member found with that handle.';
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
    if (uid.isNotEmpty && uid != _me) {
      _blockSub = _blockDoc2(uid).snapshots().listen((d) {
        if (mounted) setState(() => _iBlocked = d.exists);
      }, onError: (_) {});
    }
    setState(() {
      _uid = uid;
      _handle =
          handle.isEmpty ? '' : '@${handle.replaceFirst(RegExp(r'^@+'), '')}';
      _loading = false;
    });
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
      builder: (ctx) => AlertDialog(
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
      } else {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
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
    context.pushNamed('SendLoveTokenPage', queryParameters: <String, String>{
      'preselected': 'true',
      'preUid': _uid,
      'preHandle': _handle,
      'preAvatar': _photo,
      'preVerified': _verified.toString(),
    });
  }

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
              Icon(icon,
                  size: 18, color: filled ? const Color(0xFF0B1030) : _gold),
              const SizedBox(width: 6),
            ],
            Text(label,
                style: _t(14, filled ? const Color(0xFF0B1030) : _gold,
                    w: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(top: 14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: _t(16, Colors.white, w: FontWeight.w700)),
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
              return Text('Moments are unavailable right now.',
                  style: _t(14, _muted));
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
                          width: 96, height: 96, color: Colors.white10)),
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
                      style: _t(14, Colors.white, w: FontWeight.w600)),
                  onTap: () => context.pushNamed('LiveRoomPage',
                      queryParameters: <String, String>{'sessionId': d.id}),
                ),
            ]);
          },
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator(color: _gold)));
    }
    if (_uid.isEmpty) {
      return Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error.isEmpty ? 'Profile not found.' : _error,
              style: _t(15, _muted)));
    }
    final isOwner = _uid == _me;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _db.collection('profileSettings').doc(_uid).snapshots(),
      builder: (context, ps) {
        final isPrivate =
            !ps.hasError && ps.data?.data()?['is_private'] == true;
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: isOwner ? null : _myFollowDoc.snapshots(),
          builder: (context, fs) {
            final status = fs.hasError
                ? ''
                : (fs.data?.data()?['status'] ?? '').toString();
            final canSee = isOwner || !isPrivate || status == 'approved';
            return SingleChildScrollView(
              child: Column(children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: _card,
                  backgroundImage:
                      _photo.isNotEmpty ? NetworkImage(_photo) : null,
                  child: _photo.isEmpty
                      ? const Icon(Icons.person, color: _gold, size: 44)
                      : null,
                ),
                const SizedBox(height: 12),
                Text(_name.isNotEmpty ? _name : _handle,
                    style: _t(22, Colors.white, w: FontWeight.w700)),
                if (_name.isNotEmpty) Text(_handle, style: _t(14, _muted)),
                const SizedBox(height: 8),
                TierBadge(uid: _uid),
                const SizedBox(height: 16),
                Row(children: [
                  _button('Send Love', _sendLove, icon: Icons.favorite),
                  if (!isOwner && !_iBlocked) ...[
                    const SizedBox(width: 12),
                    if (status == 'approved')
                      _button('Following',
                          () => _removeFollow('Unfollow $_handle?'),
                          filled: false)
                    else if (status == 'pending')
                      _button('Requested',
                          () => _removeFollow('Cancel your follow request?'),
                          filled: false)
                    else
                      _button(_busy ? '...' : 'Follow', _busy ? null : _follow,
                          filled: false),
                  ],
                ]),
                if (isOwner)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(children: [
                      _button('Edit page',
                          () => context.pushNamed('ProfileStudioPage'),
                          filled: false, icon: Icons.edit),
                    ]),
                  ),
                if (!isOwner)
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
                if (!isOwner)
                  TextButton(
                    onPressed: _toggleBlock,
                    child: Text(_iBlocked ? 'Unblock' : 'Block',
                        style: _t(13, Colors.redAccent, w: FontWeight.w600)),
                  ),
                if (_iBlocked)
                  _section(
                      'Blocked',
                      Text(
                          'You blocked this member. Unblock to follow them again.',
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
                              style: _t(14, Colors.white))),
                    ]),
                  ),
                const SizedBox(height: 40),
              ]),
            );
          },
        );
      },
    );
  }
}
