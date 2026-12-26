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

import '/custom_code/widgets/live_stream_view.dart';

import '/custom_code/widgets/sample_kit.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '/custom_code/actions/demo_guard.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
    TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

/// Love Tokens wallet: private balance, quick send to Legacy Circle members and
/// the user's own recent activity. No goals, no public totals.
class LoveWalletView extends StatefulWidget {
  const LoveWalletView({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<LoveWalletView> createState() => _LoveWalletViewState();
}

class _LoveWalletViewState extends State<LoveWalletView> {
  final _db = FirebaseFirestore.instance;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  int _available = -1;
  bool _payoutsReady = false;
  String? _msg;
  List<Map<String, dynamic>> _circle = [];
  List<Map<String, dynamic>> _activity = [];

  @override
  void initState() {
    super.initState();
    if (_uid.isEmpty) return;
    _loadBalance();
    _loadCircle();
    _loadActivity();
  }

  Future<void> _loadBalance() async {
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('getMyLoveTokenBalance')
          .call();
      final d = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _available = (d['availableCents'] as num?)?.toInt() ?? 0;
        _payoutsReady = d['payoutsEnabled'] == true;
      });
    } catch (_) {
      if (mounted) setState(() => _available = -2);
    }
  }

  Future<void> _loadCircle() async {
    try {
      final s = await _db
          .collection('users')
          .doc(_uid)
          .collection('legacyCircle')
          .limit(12)
          .get();
      final out = <Map<String, dynamic>>[];
      for (final d in s.docs) {
        String handle = (d.data()['handle'] ?? '').toString();
        String photo = (d.data()['photo_url'] ?? '').toString();
        if (handle.isEmpty || photo.isEmpty) {
          try {
            final p = await _db.collection('publicProfiles').doc(d.id).get();
            handle = handle.isEmpty
                ? (p.data()?['handle'] ?? '').toString()
                : handle;
            photo = photo.isEmpty
                ? (p.data()?['photo_url'] ?? '').toString()
                : photo;
          } catch (_) {}
        }
        out.add({
          'uid': d.id,
          'handle': handle.replaceFirst(RegExp(r'^@+'), ''),
          'photo': photo
        });
      }
      if (mounted) setState(() => _circle = out);
    } catch (_) {}
  }

  Future<void> _loadActivity() async {
    try {
      final s = await _db
          .collection('loveTokens')
          .where('participants', arrayContains: _uid)
          .get();
      final rows = s.docs
          .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
          .where((d) => d['status'] == 'completed')
          .toList();
      int ms(dynamic t) => t is Timestamp ? t.millisecondsSinceEpoch : 0;
      rows.sort((a, b) => ms(b['completed_at'] ?? b['created_at'])
          .compareTo(ms(a['completed_at'] ?? a['created_at'])));
      if (mounted) setState(() => _activity = rows.take(15).toList());
    } catch (_) {}
  }

  Future<void> _payout() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    setState(() => _msg = null);
    try {
      final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('startPayoutSetup')
          .call();
      final url = (res.data is Map ? (res.data['url'] ?? '') : '').toString();
      if (url.isEmpty) throw 'No link was returned.';
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on FirebaseFunctionsException catch (e) {
      if (mounted) setState(() => _msg = e.message ?? 'Something went wrong.');
    } catch (e) {
      if (mounted) setState(() => _msg = 'Payouts are unavailable right now.');
    }
  }

  void _sendTo(Map<String, dynamic> m) {
    final q = <String, String>{};
    if (m.isNotEmpty) {
      q['preselected'] = 'true';
      q['preUid'] = (m['uid'] ?? '').toString();
      q['preHandle'] = (m['handle'] ?? '').toString();
      q['preAvatar'] = (m['photo'] ?? '').toString();
    }
    context.pushNamed('SendLoveTokenPage', queryParameters: q);
  }

  String _money(int c) => '\$${(c / 100).toStringAsFixed(2)}';

  Widget _avatar(String handle, String photo, double size) {
    final init = handle.isEmpty ? '?' : handle[0].toUpperCase();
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
          ? Text(init, style: _t(size * 0.4, _gold, w: FontWeight.w700))
          : null,
    );
  }

  Widget _quick(Widget avatar, String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 10),
          child: SizedBox(
            width: 78,
            child: Column(children: [
              avatar,
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: _t(10.5, _muted)),
            ]),
          ),
        ),
      );

  Widget _activityRow(Map<String, dynamic> a) {
    final sent = a['sender_uid'] == _uid;
    final who = ((sent ? a['recipient_handle'] : a['sender_handle']) ?? '')
        .toString()
        .replaceFirst(RegExp(r'^@+'), '');
    final cents = ((sent
                ? a['amount_cents']
                : (a['net_cents'] ?? a['amount_cents'])) as num?)
            ?.toInt() ??
        0;
    final note = (a['note'] ?? '').toString();
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withOpacity(0.25)),
          gradient: pdfamCardGradient),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: _gold.withOpacity(0.16), shape: BoxShape.circle),
          child: const Icon(Icons.favorite, color: _gold, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                '${sent ? 'To' : 'From'} @$who  \u00b7  ${sent ? '-' : '+'}${_money(cents)}',
                style: _t(14, Color(0xFFF5F1E6), w: FontWeight.w700)),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text('"$note"', style: _t(12.5, _muted)),
            ],
          ]),
        ),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(children: [
        GestureDetector(
          onTap: () => _receipt(
              a,
              '${sent ? 'To' : 'From'} @$who  \u00b7  ${sent ? '-' : '+'}${_money(cents)}',
              note),
          child: card,
        ),
        if (!sent) ...[
          const SizedBox(height: 6),
          _thankButton(a['id'].toString()),
        ],
      ]),
    );
  }

  final Set<String> _thanked = {};

  Future<void> _thank(String tokenId) async {
    try {
      await pdfamCall('requestThankYouCall', {'loveTokenId': tokenId});
      if (!mounted) return;
      setState(() => _thanked.add(tokenId));
      pdfamNote(context, 'Request sent. We will tell you when they accept.');
    } catch (e) {
      if (mounted) pdfamNote(context, pdfamErr(e));
    }
  }

  Widget _thankButton(String tokenId) => SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _gold),
              shape: const StadiumBorder()),
          onPressed: _thanked.contains(tokenId) ? null : () => _thank(tokenId),
          icon: const Icon(Icons.videocam_outlined, color: _gold, size: 18),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
                _thanked.contains(tokenId)
                    ? 'Thank-you request sent'
                    : 'Say Thank You (video call)',
                style: _t(13, _gold, w: FontWeight.w700)),
          ),
        ),
      );

  void _receipt(Map<String, dynamic> a, String title, String note) {
    final at = a['completed_at'] ?? a['created_at'];
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            pdfamTitle('Love Token', 20),
            const SizedBox(height: 10),
            Text(title, style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w700)),
            if (note.isNotEmpty) Text('"$note"', style: _t(13, _muted)),
            if (at is Timestamp)
              Text(DateFormat('MMM d, y \u00b7 h:mm a').format(at.toDate()),
                  style: _t(12, _muted)),
            const SizedBox(height: 14),
            if (a['recipient_uid'] == _uid) _thankButton(a['id'].toString()),
          ]),
        ),
      ),
    );
  }

  Widget _button(String label, VoidCallback onTap, {bool filled = true}) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: filled ? _gold : Colors.transparent,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(color: _gold, width: 1.3)),
            child: Text(label,
                style: _t(13.5, filled ? _navy : _gold, w: FontWeight.w800)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final bal = _available == -1
        ? 'Loading'
        : (_available < 0 ? '\$--' : _money(_available));
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 120),
      child: PdfamSamplesOn(builder: (context, show) {
        PdfamSampleStore.real('wallet_contacts', _circle.isNotEmpty);
        PdfamSampleStore.real('wallet_activity', _activity.isNotEmpty);
        final contacts = _circle.isEmpty && show('wallet_contacts');
        final receipt = _activity.isEmpty && show('wallet_activity');
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: pdfamTitle('Love Tokens', 26)),
            const Icon(Icons.account_balance_wallet_outlined, color: _gold),
          ]),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x59D4AF37))),
            child: Row(children: [
              const Icon(Icons.lock, color: _gold, size: 15),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Confidential \u00b7 No public dollar totals',
                      style: _t(12.5, _muted)),
                ),
              ),
            ]),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: pdfamSampleBox(),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Available Balance', style: _t(13, _muted)),
              const SizedBox(height: 6),
              Text(bal, style: _t(40, Color(0xFFF5F1E6), w: FontWeight.w800)),
              Text('Held securely via Stripe', style: _t(12, _muted)),
              const SizedBox(height: 14),
              Row(children: [
                _button('Send to @Handle', () => _sendTo(const {})),
                const SizedBox(width: 10),
                _button(_payoutsReady ? 'Payout' : 'Set Up Payouts', _payout,
                    filled: false),
              ]),
              if (_msg != null) ...[
                const SizedBox(height: 8),
                Text(_msg!, style: _t(12, const Color(0xFFFF6B6B))),
              ],
            ]),
          ),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(
                child: Text('Quick-Send',
                    style: _t(17, Color(0xFFF5F1E6), w: FontWeight.w600))),
            if (contacts)
              pdfamSampleAction(Icons.delete_outline, 'Delete',
                  () => PdfamSampleStore.dismiss('wallet_contacts')),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              _quick(
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _card,
                        border: Border.all(color: _gold)),
                    child: const Icon(Icons.add, color: _gold, size: 26),
                  ),
                  'Send to (+)',
                  () => _sendTo(const {})),
              for (final m in _circle)
                _quick(
                    _avatar((m['handle'] ?? '').toString(),
                        (m['photo'] ?? '').toString(), 58),
                    '@${m['handle']}',
                    () => _sendTo(m)),
              if (contacts)
                for (final h in const ['auntmay', 'marcus', 'cousinj'])
                  _quick(
                      Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            _avatar(h, '', 58),
                            Positioned(
                                bottom: -4, child: pdfamSamplePill('Sample')),
                          ]),
                      'Sample: @$h',
                      () => pdfamSampleInfo(context, 'Example contact',
                          'This is an example. People in your Legacy Circle appear here so you can send a private Love Token in one tap.')),
            ]),
          ),
          const SizedBox(height: 18),
          Text('Private Activity Preview',
              style: _t(17, Color(0xFFF5F1E6), w: FontWeight.w600)),
          const SizedBox(height: 12),
          if (receipt)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: pdfamSampleBox(),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    pdfamSampleBar('wallet_activity',
                        replace: () => _sendTo(const {})),
                    const SizedBox(height: 10),
                    Text('Sample: Received \$25 Love Token from @marcus',
                        style: _t(13.5, Color(0xFFF5F1E6), w: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text("Private note: 'Thinking of your family today.'",
                        style: _t(12.5, _muted)),
                    const SizedBox(height: 4),
                    Text('Just now', style: _t(11, _muted)),
                  ]),
            )
          else if (_activity.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                  'When you send or receive a Love Token, it appears here, privately.',
                  style: _t(13, _muted)),
            ),
          for (final a in _activity) _activityRow(a),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: _gold.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _gold.withOpacity(0.4))),
            child: Text(
                'Zero public donation scoreboards or visible totals. Every token is private.',
                textAlign: TextAlign.center,
                style: _t(12.5, _gold)),
          ),
        ]);
      }),
    );
  }
}
