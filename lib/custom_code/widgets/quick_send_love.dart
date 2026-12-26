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

import '/custom_code/widgets/memorial_center.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';

/// Sanctuary home "Send Love" card: @handle search -> match -> opens
/// SendLoveTokenPage with the recipient pre-selected (amount -> pay next).
class QuickSendLove extends StatefulWidget {
  const QuickSendLove({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<QuickSendLove> createState() => _QuickSendLoveState();
}

class _QuickSendLoveState extends State<QuickSendLove> {
  final TextEditingController _ctrl = TextEditingController();
  bool _busy = false;
  String _message = '';
  Map<String, dynamic>? _match;
  PitchLegacy? _pitchLegacy;
  final FocusNode _focus = FocusNode();
  int _pitchCents = 5000;

  @override
  void initState() {
    super.initState();
    pitchFocusSendTick.addListener(_focusNow);
    if (pitchFocusSendPending) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusNow());
    }
  }

  void _focusNow() {
    if (!mounted || !pitchFocusSendPending) return;
    pitchFocusSendPending = false;
    Scrollable.ensureVisible(context,
        alignment: 0.1, duration: const Duration(milliseconds: 250));
    _focus.requestFocus();
  }

  @override
  void dispose() {
    pitchFocusSendTick.removeListener(_focusNow);
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  String get _clean =>
      _ctrl.text.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();

  Future<void> _find() async {
    final h = _clean;
    if (h.isEmpty) {
      setState(() {
        _match = null;
        _message = 'Type a member\'s @handle first.';
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _message = '';
      _match = null;
      _pitchLegacy = null;
    });
    if (await pitchIsDemoAccount()) {
      final l = kPitchLegacy[h];
      if (!mounted) return;
      setState(() {
        _busy = false;
        _pitchCents = 5000;
        if (l != null) {
          _pitchLegacy = l;
        } else {
          _message = 'No member with that @handle';
        }
      });
      return;
    }
    try {
      final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('lookupHandle')
          .call(<String, dynamic>{'handle': h});
      final data = Map<String, dynamic>.from((res.data as Map?) ?? {});
      if (!mounted) return;
      if (data['self'] == true) {
        // Own @handle: open the Legacy Page preview (never Profile Studio).
        final me = FirebaseAuth.instance.currentUser?.uid ?? '';
        context
            .pushNamed('PublicProfilePage', queryParameters: <String, String>{
          'targetUid': me,
          'targetHandle': (data['handle'] ?? h).toString(),
        });
      } else if (data['found'] == true) {
        if (_clean == h) setState(() => _match = data);
      } else {
        setState(() => _message = 'No member with that @handle');
        pdfamOpenMemorialByHandle(context, h).then((found) {
          if (found && mounted) setState(() => _message = '');
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => _message = 'Could not search right now. Please try again.');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  void _send() {
    final m = _match;
    if (m == null) return;
    context.pushNamed(
      'SendLoveTokenPage',
      queryParameters: <String, String>{
        'preselected': 'true',
        'preUid': (m['uid'] ?? '').toString(),
        'preHandle': (m['handle'] ?? '').toString(),
        'preAvatar': (m['profile_image_url'] ?? '').toString(),
        'preVerified': (m['verified'] == true).toString(),
      },
    );
  }

  Future<void> _pitchConfirm() async {
    final l = _pitchLegacy;
    if (l == null) return;
    final cents = _pitchCents;
    final theme = FlutterFlowTheme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        bool sending = false;
        return StatefulBuilder(builder: (ctx, setSheet) {
          Widget row(String a, String b, {bool bold = false}) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(a,
                          style: _t(bold ? 15 : 14,
                              bold ? Color(0xFFF5F1E6) : theme.secondaryText,
                              w: bold ? FontWeight.w700 : FontWeight.w400)),
                    ),
                    Text(b,
                        style: _t(bold ? 16 : 14,
                            bold ? kPitchGold : Color(0xFFF5F1E6),
                            w: FontWeight.w700)),
                  ],
                ),
              );
          return Container(
            padding: EdgeInsets.fromLTRB(
                20, 18, 20, 20 + MediaQuery.of(ctx).viewPadding.bottom),
            decoration: const BoxDecoration(
              color: Color(0xFF0C224A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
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
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Confirm Love Token',
                    style: _t(18, Color(0xFFF5F1E6), w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('In memory of ${l.name} ${l.handle}',
                    style: _t(13, theme.secondaryText)),
                const SizedBox(height: 12),
                row('Love Token', pitchMoney(cents)),
                row('PDFAM fee', '\$0.00'),
                const Divider(color: Color(0x3DF5F1E6), height: 18),
                row('${l.beneficiaryName} receives', pitchMoney(cents),
                    bold: true),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: sending
                      ? null
                      : () async {
                          setSheet(() => sending = true);
                          final ok = await _pitchSend(l, cents);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (ok) await _pitchSuccess(l, cents);
                        },
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xFFE8C96A), Color(0xFFD4AF37)]),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: sending
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: kPitchNavy))
                        : Text('Send Love',
                            style: _t(16, kPitchNavy, w: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Future<bool> _pitchSend(PitchLegacy l, int cents) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('pitchDemoSend')
          .call(<String, dynamic>{'handle': l.handle, 'amount_cents': cents});
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
            content: Text('Could not send right now. Please try again.')));
      }
      return false;
    }
  }

  Future<void> _pitchSuccess(PitchLegacy l, int cents) async {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final nav = Navigator.of(context, rootNavigator: true);
    bool open = true;
    Timer(const Duration(milliseconds: 2800), () {
      if (open && nav.canPop()) nav.pop();
    });
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Delivered',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (ctx, a1, a2) => Center(
        child: Material(
          color: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.elasticOut,
            builder: (ctx, v, _) => Opacity(
              opacity: v.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 0.6 + 0.4 * v,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                            colors: [Color(0xFFE8C96A), Color(0xFFD4AF37)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight),
                        boxShadow: [
                          BoxShadow(
                              color: kPitchGold.withOpacity(0.7),
                              blurRadius: 50 * v,
                              spreadRadius: 10 * v),
                        ],
                      ),
                      child: const Icon(Icons.favorite,
                          color: kPitchNavy, size: 58),
                    ),
                    const SizedBox(height: 24),
                    Text('Delivered instantly to ${l.beneficiaryName}',
                        textAlign: TextAlign.center,
                        style: _t(22, kPitchGold, w: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(
                        '${pitchMoney(cents)} Love Token \u00B7 PDFAM fee \$0.00',
                        textAlign: TextAlign.center,
                        style: _t(14, Color(0xB3F5F1E6))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    open = false;
  }

  Widget _pitchCard(PitchLegacy l, Color navy, Object? _unused) {
    final theme = FlutterFlowTheme.of(context);
    Widget chip(int cents) {
      final sel = _pitchCents == cents;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _pitchCents = cents),
          child: Container(
            height: 38,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: sel ? kPitchGold : Color(0x1AF5F1E6),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(pitchMoney(cents).replaceAll('.00', ''),
                style: _t(14, sel ? kPitchNavy : Color(0xFFF5F1E6),
                    w: FontWeight.w700)),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kPitchGold.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: kPitchGold, width: 2),
                  image: DecorationImage(
                      image: NetworkImage(l.photo), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.name,
                        style: _t(17, Color(0xFFF5F1E6), w: FontWeight.w700)),
                    Text(l.handle,
                        style: _t(14, kPitchGold, w: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(l.bio, style: _t(12.5, theme.secondaryText)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.verified, color: kPitchGold, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Verified Beneficiary: ${l.beneficiaryName}',
                    style: _t(13, Color(0xFFF5F1E6), w: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [chip(2500), chip(5000), chip(10000), chip(25000)]),
          const SizedBox(height: 12),
          PdfamTapEffect(
            onTap: _pitchConfirm,
            borderRadius: 12.0,
            haptic: 'medium',
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFE8C96A), Color(0xFFD4AF37)]),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text('Send Love ${pitchMoney(_pitchCents)}',
                  style: _t(15, kPitchNavy, w: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final navy = theme.primaryBackground;
    final m = _match;
    final verified = m != null && m['verified'] == true;
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.primary.withOpacity(0.35)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.favorite, color: Color(0xFFE5675F), size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Send Love',
                      style: _t(18, Color(0xFFF5F1E6), w: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Only registered @handles can receive tokens privately',
                style: _t(13, theme.secondaryText)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: theme.primary.withOpacity(0.25)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _find(),
                      onChanged: (_) {
                        if (_match != null ||
                            _pitchLegacy != null ||
                            _message.isNotEmpty) {
                          setState(() {
                            _pitchLegacy = null;
                            _match = null;
                            _message = '';
                          });
                        }
                      },
                      style: _t(15, Color(0xFFF5F1E6)),
                      cursorColor: theme.primary,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: '@handle',
                        hintStyle: _t(15, theme.secondaryText),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PdfamTapEffect(
                  onTap: _busy ? null : _find,
                  borderRadius: 12.0,
                  child: Container(
                    width: 116,
                    height: 48,
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.primary.withOpacity(0.5)),
                    ),
                    alignment: Alignment.center,
                    child: _busy
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: theme.primary))
                        : Text('Find Member',
                            style: _t(15, theme.primary, w: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            if (_message.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(_message,
                  style: _t(13, Color(0xFFF5F1E6), w: FontWeight.w600)),
            ],
            if (_pitchLegacy != null) ...[
              const SizedBox(height: 12),
              _pitchCard(_pitchLegacy!, navy, null),
            ],
            if (m != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: navy,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PdfamMemberCard(
                        uid: m['uid'].toString(),
                        handle: m['handle'].toString(),
                        photo: (m['profile_image_url'] ?? '').toString()),
                    if (!verified) ...[
                      const SizedBox(height: 6),
                      Text(
                          "This member hasn't finished setting up payouts yet.",
                          style: _t(12, theme.error)),
                    ],
                    const SizedBox(height: 10),
                    PdfamTapEffect(
                      onTap: verified ? _send : null,
                      borderRadius: 12.0,
                      haptic: 'medium',
                      child: Container(
                        width: double.infinity,
                        height: 46,
                        decoration: BoxDecoration(
                          color: verified
                              ? theme.primary
                              : theme.primary.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text('Send Love Token',
                            style: _t(15, navy, w: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PdfamMemberCard extends StatelessWidget {
  const PdfamMemberCard(
      {super.key,
      required this.uid,
      required this.handle,
      required this.photo});
  final String uid, handle, photo;
  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('publicProfiles')
              .doc(uid)
              .snapshots(),
          builder: (ctx, s) {
            final data = s.data?.data();
            final since = data?['member_since'];
            final url =
                photo.isEmpty ? (data?['photo_url'] ?? '').toString() : photo;
            return Row(children: [
              CircleAvatar(
                  radius: 25,
                  foregroundImage: url.isEmpty ? null : NetworkImage(url),
                  backgroundColor: const Color(0xFF1C3A70),
                  child: const Icon(Icons.person, color: Color(0xFFD4AF37))),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('@${handle.replaceFirst('@', '')}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFF5F1E6),
                            fontSize: 17)),
                    Text(
                        since is Timestamp
                            ? 'Member since ${since.toDate().year}'
                            : 'PDFAM member',
                        style: const TextStyle(
                            color: Color(0xB3F5F1E6), fontSize: 12))
                  ]))
            ]);
          });
}
