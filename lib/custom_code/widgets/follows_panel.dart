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
import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';

/// Follow requests / Followers / Following lists with approve, decline,
/// remove, unfollow and block. Blocked members are hidden everywhere.
class FollowsPanel extends StatefulWidget {
  const FollowsPanel({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<FollowsPanel> createState() => _FollowsPanelState();
}

class _FollowsPanelState extends State<FollowsPanel> {
  static const _gold = Color(0xFFD4AF37);
  static const _card = Color(0xFF0C224A);
  static const _muted = Color(0xFFB9C2D6);
  final _db = FirebaseFirestore.instance;
  int _tab = 0;
  Set<String> _blocked = {};
  StreamSubscription? _blockSub;

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';
  CollectionReference<Map<String, dynamic>> get _mine =>
      _db.collection('users').doc(_me).collection('followers');

  @override
  void initState() {
    super.initState();
    _blockSub = _db
        .collection('users')
        .doc(_me)
        .collection('blocked')
        .snapshots()
        .listen((s) {
      if (mounted) setState(() => _blocked = s.docs.map((d) => d.id).toSet());
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _blockSub?.cancel();
    super.dispose();
  }

  TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
      TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _open(String uid) => context.pushNamed('PublicProfilePage',
      queryParameters: <String, String>{'targetUid': uid});

  Future<void> _run(Future<void> Function() f) async {
    try {
      await f();
    } on FirebaseFunctionsException catch (e) {
      _snack(e.message ?? 'Could not update. Please try again.');
    } catch (_) {
      _snack('Could not update. Please try again.');
    }
  }

  Future<void> _fn(String name, Map<String, dynamic> data) async {
    await FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(name)
        .call(data);
  }

  Future<void> _block(String uid) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: const Text('Block this member?'),
        content: const Text(
            'They will be removed from your lists and cannot follow you.'),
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
    await _run(() async {
      await _db
          .collection('users')
          .doc(_me)
          .collection('blocked')
          .doc(uid)
          .set(<String, dynamic>{'created_at': FieldValue.serverTimestamp()});
      await _fn('unfollowOrRemove', {'otherUid': uid});
    });
  }

  Widget _tile(String uid, Map<String, dynamic> d, List<Widget> actions,
      {bool follower = true}) {
    final h = (d['follower_handle'] ?? d['target_handle'] ?? '').toString();
    final n = (d['follower_name'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
          gradient: pdfamCardGradient),
      child: Row(children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _open(uid),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  n.isNotEmpty
                      ? n
                      : (h.isNotEmpty
                          ? '@${h.replaceFirst('@', '')}'
                          : 'Member'),
                  style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w600)),
              if (n.isNotEmpty && h.isNotEmpty)
                Text('@${h.replaceFirst('@', '')}', style: _t(12, _muted)),
            ]),
          ),
        ),
        ...actions,
      ]),
    );
  }

  Widget _chip(String label, VoidCallback onTap, {bool filled = false}) =>
      Padding(
        padding: const EdgeInsets.only(left: 6),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: filled ? _gold : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _gold),
            ),
            child: Text(label,
                style: _t(12, filled ? const Color(0xFF060E1F) : _gold,
                    w: FontWeight.w700)),
          ),
        ),
      );

  Widget _list(Stream<QuerySnapshot<Map<String, dynamic>>> stream, String empty,
      Widget Function(QueryDocumentSnapshot<Map<String, dynamic>>) row) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (c, s) {
        if (s.hasError) {
          return Text('This list is unavailable right now.',
              style: _t(14, _muted));
        }
        if (!s.hasData) {
          return const Center(child: CircularProgressIndicator(color: _gold));
        }
        final docs =
            s.data!.docs.where((d) => !_blocked.contains(d.id)).toList();
        if (docs.isEmpty) return Text(empty, style: _t(14, _muted));
        return Column(children: [for (final d in docs) row(d)]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ['Requests', 'Followers', 'Following'];
    Widget body;
    if (_tab == 0) {
      body = _list(
        _mine.where('status', isEqualTo: 'pending').snapshots(),
        'No follow requests.',
        (d) => _tile(d.id, d.data(), [
          _chip(
              'Approve',
              () => _run(() =>
                  _fn('respondFollow', {'followerUid': d.id, 'approve': true})),
              filled: true),
          _chip(
              'Decline',
              () => _run(() => _fn(
                  'respondFollow', {'followerUid': d.id, 'approve': false}))),
          _chip('Block', () => _block(d.id)),
        ]),
      );
    } else if (_tab == 1) {
      body = _list(
        _mine.where('status', isEqualTo: 'approved').snapshots(),
        'No followers yet.',
        (d) => _tile(d.id, d.data(), [
          _chip('Remove',
              () => _run(() => _fn('unfollowOrRemove', {'otherUid': d.id}))),
          _chip('Block', () => _block(d.id)),
        ]),
      );
    } else {
      body = _list(
        _db.collection('users').doc(_me).collection('following').snapshots(),
        'You are not following anyone yet.',
        (d) => _tile(d.id, d.data(), [
          _chip(
              (d.data()['status'] ?? '') == 'approved'
                  ? 'Unfollow'
                  : 'Cancel request',
              () => _run(() => _fn('unfollowOrRemove', {'otherUid': d.id}))),
        ]),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        for (var i = 0; i < tabs.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: Container(
                height: 40,
                margin: const EdgeInsets.only(right: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _tab == i ? _gold : _card,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(tabs[i],
                    style: _t(13,
                        _tab == i ? const Color(0xFF060E1F) : Color(0xFFF5F1E6),
                        w: FontWeight.w700)),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 14),
      body,
    ]);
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
