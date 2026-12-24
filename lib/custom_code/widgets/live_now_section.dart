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

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// "Live now" list for Live Sanctuary plus Go Live / Apply to Host entry point.
class LiveNowSection extends StatefulWidget {
  const LiveNowSection({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<LiveNowSection> createState() => _LiveNowSectionState();
}

class _LiveNowSectionState extends State<LiveNowSection> {
  static const Color _gold = Color(0xFFE5C185);
  static const Color _navy = Color(0xFF0A0E29);
  static const Color _card = Color(0xFF12183D);
  static const Color _muted = Color(0xFFA0A5C2);
  static const Color _red = Color(0xFFE5484D);

  bool _isHost = false;
  bool _loadedMe = false;

  @override
  void initState() {
    super.initState();
    FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('closeStaleLiveSessions')
        .call()
        .then<void>((_) {}, onError: (_) {});
    _loadMe();
  }

  Future<void> _loadMe() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _loadedMe = true);
      return;
    }
    try {
      final s =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final d = s.data() ?? <String, dynamic>{};
      if (mounted) {
        setState(() {
          _isHost = d['is_host'] == true || d['is_admin'] == true;
          _loadedMe = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadedMe = true);
    }
  }

  String _room = 'All Rooms';

  void _startRoom() =>
      context.pushNamed(_isHost ? 'GoLivePage' : 'ApplyToHostPage');

  void _sampleRoom() => pdfamSampleInfo(context, 'Sample room',
      'This is a sample room. Real rooms appear here when a host goes live.');

  Widget _button(String label, VoidCallback onTap, {bool filled = true}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              color: filled ? _gold : Colors.transparent,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: _gold)),
          child: Text(label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                  color: filled ? _navy : _gold,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800)),
        ),
      );

  Widget _samples(bool Function(String) show) => Column(children: [
        if (show('live_room') &&
            (_room == 'All Rooms' || _room == 'Family Reflection'))
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: pdfamSampleBox(),
            child: Column(children: [
              pdfamSampleBar('live_room', replace: _startRoom),
              SizedBox(
                height: 170,
                child: Stack(alignment: Alignment.center, children: [
                  _ring(166, 0.2),
                  _ring(142, 0.4),
                  _ring(118, 0.65),
                  CircleAvatar(
                      radius: 48,
                      backgroundImage:
                          NetworkImage(pdfamSampleUrl('sample_live_host.jpg'))),
                ]),
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: 'Sample: Sunday Evening Peace & Reflection  '),
                      TextSpan(
                          text: ' 25 min ',
                          style: TextStyle(
                              color: _muted,
                              fontSize: 11.5,
                              backgroundColor: _navy)),
                    ]),
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Hosted by Community Guide \u00b7 Audio & Video Room',
                    style: TextStyle(color: _muted, fontSize: 12.5)),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _button('Join Room Quietly', _sampleRoom)),
                const SizedBox(width: 10),
                Expanded(
                    child: _button('Raise Hand', _sampleRoom, filled: false)),
              ]),
              const SizedBox(height: 10),
              const Divider(height: 1, color: Colors.white12),
              const SizedBox(height: 8),
              Row(children: [
                SizedBox(
                  width: 108,
                  height: 26,
                  child: Stack(children: [
                    for (final (i, initial)
                        in const ['A', 'M', 'J', 'R', 'S'].indexed)
                      Positioned(
                        left: i * 20.0,
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: _gold,
                          child: CircleAvatar(
                              radius: 12,
                              backgroundColor: const Color(0xFF253062),
                              child: Text(initial,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700))),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(width: 10),
                const Text('+14 listening',
                    style: TextStyle(color: _muted, fontSize: 12)),
              ]),
            ]),
          ),
        if (show('live_upcoming') &&
            (_room == 'All Rooms' || _room == 'Community')) ...[
          Align(
              alignment: Alignment.centerLeft,
              child: pdfamSampleHeading('Upcoming Weekly Rooms')),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: pdfamSampleBox(),
            child: Column(children: [
              pdfamSampleBar('live_upcoming'),
              const SizedBox(height: 10),
              Row(children: [
                const Expanded(
                    child: Text('Wednesday Plan Ahead Q&A \u00b7 12:30 PM',
                        style: TextStyle(color: Colors.white, fontSize: 13.5))),
                const SizedBox(width: 8),
                _button(
                    'Remind Me',
                    () => pdfamSampleInfo(context, 'Sample reminder',
                        'This is a sample room. Real rooms appear here when a host goes live.')),
              ]),
            ]),
          ),
        ],
        if (show('live_room'))
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Text('Sample room preview \u2014 tap Start Room to go live',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 12)),
          ),
      ]);

  void _sounds() {
    var faith = 'Universal Mindfulness';
    var muted = false;
    var soundOn = true;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B1030),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(child: pdfamTitle('Sanctuary sounds', 19)),
                IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close, color: _gold)),
              ]),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final f in const [
                  'Christian',
                  'Islamic',
                  'Universal Mindfulness'
                ])
                  ChoiceChip(
                    label: Text(f),
                    selected: faith == f,
                    showCheckmark: false,
                    selectedColor: _gold,
                    backgroundColor: const Color(0xFF1B2350),
                    labelStyle: TextStyle(
                        color: faith == f ? _navy : Colors.white,
                        fontSize: 12.5),
                    onSelected: (_) => set(() => faith = f),
                  ),
              ]),
              const SizedBox(height: 14),
              LiveSanctuaryPlayer(
                  faith: faith, isMuted: muted, isSoundOn: soundOn),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (final (icon, label, tap) in [
                  (
                    muted ? Icons.mic_off : Icons.mic,
                    muted ? 'Unmute' : 'Mute',
                    () => set(() => muted = !muted)
                  ),
                  (
                    soundOn ? Icons.volume_up : Icons.volume_off,
                    soundOn ? 'Sound' : 'Muted',
                    () => set(() => soundOn = !soundOn)
                  ),
                  (
                    Icons.favorite_border,
                    'Send love',
                    () {
                      Navigator.pop(ctx);
                      context.pushNamed('SendLoveTokenPage');
                    }
                  ),
                ])
                  Column(children: [
                    IconButton(onPressed: tap, icon: Icon(icon, color: _gold)),
                    Text(label,
                        style: const TextStyle(color: _muted, fontSize: 12)),
                  ]),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  void _open(String id) {
    context.pushNamed(
      'LiveRoomPage',
      queryParameters:
          {'sessionId': serializeParam(id, ParamType.String)}.withoutNulls,
    );
  }

  Widget _ring(double size, double op) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _gold.withOpacity(op), width: 1.4),
        ),
      );

  Widget _card1(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final category = (d['category'] ?? '').toString();
    final n =
        (d['viewer_count'] is num) ? (d['viewer_count'] as num).toInt() : 0;
    final handle = (d['host_handle'] ?? '').toString();
    final line =
        [if (category.isNotEmpty) category, '$n listening'].join(' \u00b7 ');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold, width: 1.3),
        boxShadow: [BoxShadow(color: _gold.withOpacity(0.18), blurRadius: 22)],
      ),
      child: Column(children: [
        Row(children: [
          Container(
              width: 8,
              height: 8,
              decoration:
                  const BoxDecoration(color: _gold, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          const Text('Live Now',
              style: TextStyle(
                  color: _gold, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: (d['host_uid'] ?? '').toString().isEmpty
              ? null
              : FirebaseFirestore.instance
                  .collection('publicProfiles')
                  .doc(d['host_uid'].toString())
                  .snapshots(),
          builder: (ctx, ps) {
            final photo = (ps.data?.data()?['photo_url'] ?? '').toString();
            return SizedBox(
              width: 190,
              height: 150,
              child: Stack(alignment: Alignment.center, children: [
                _ring(150, 0.18),
                _ring(124, 0.34),
                _ring(100, 0.55),
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _gold, width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: _gold.withOpacity(0.45),
                          blurRadius: 18,
                          spreadRadius: 1)
                    ],
                    color: const Color(0xFF1B2350),
                    image: photo.isEmpty
                        ? null
                        : DecorationImage(
                            image: NetworkImage(photo), fit: BoxFit.cover),
                  ),
                  child: photo.isEmpty
                      ? const Icon(Icons.mic, color: _gold, size: 30)
                      : null,
                ),
              ]),
            );
          },
        ),
        if (handle.isNotEmpty)
          Text(handle, style: const TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text((d['title'] ?? '').toString(),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(line, style: const TextStyle(color: _muted, fontSize: 13)),
        const SizedBox(height: 14),
        PdfamTapEffect(
          onTap: () => _open(doc.id),
          borderRadius: 14.0,
          child: Container(
            width: double.infinity,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: _gold, borderRadius: BorderRadius.circular(14)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.graphic_eq, color: _navy, size: 18),
              SizedBox(width: 8),
              Text('Join Room Quietly',
                  style: TextStyle(
                      color: _navy, fontSize: 15, fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('liveSessions')
        .where('status', isEqualTo: 'live')
        .orderBy('started_at', descending: true)
        .snapshots()
        .asyncMap((s) => _LiveGate.filterLive(s.docs));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: pdfamTitle('Live Sanctuary', 24))),
          const HelpHeadsetButton(),
          const SizedBox(width: 6),
          if (_loadedMe) _button('Start Room  +', _startRoom),
        ]),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final r in const [
              'All Rooms',
              'Family Reflection',
              'Community'
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _room = r),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: _room == r ? _gold : _card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _gold.withOpacity(0.35))),
                    child: Text(r,
                        style: TextStyle(
                            color: _room == r ? _navy : Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Live sessions are unavailable right now.',
                    style: TextStyle(color: _muted)),
              );
            }
            if (!snap.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator(color: _gold)),
              );
            }
            final all = snap.data!;
            final me = FirebaseAuth.instance.currentUser?.uid;
            PdfamSampleStore.real(
                'live_room', all.any((d) => d.data()['host_uid'] == me));
            if (all.isEmpty) {
              return PdfamSamplesOn(
                  builder: (context, show) => show('live_room') ||
                          show('live_upcoming')
                      ? _samples(show)
                      : const Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                              'No rooms are live right now. Check back soon.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _muted))));
            }
            final docs = _room == 'All Rooms'
                ? all
                : all
                    .where((d) => (d.data()['category'] ?? '')
                        .toString()
                        .toLowerCase()
                        .contains(_room.split(' ').first.toLowerCase()))
                    .toList();
            if (docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x0FFFFFFF)),
                ),
                child: const Text(
                    'No rooms are live right now. Check back soon.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 14)),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final d in docs) _card1(d),
              ],
            );
          },
        ),
        Center(
          child: TextButton.icon(
            onPressed: _sounds,
            icon: const Icon(Icons.music_note, color: _gold, size: 16),
            label: const Text('Sanctuary sounds',
                style: TextStyle(color: _gold, fontSize: 13)),
          ),
        ),
      ],
    );
  }
}

class _LiveGate {
  static Future<bool> _can(String owner) async {
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (owner.isEmpty || owner == me) return true;
    try {
      if (me.isNotEmpty) {
        final b = await FirebaseFirestore.instance
            .collection('users')
            .doc(me)
            .collection('blocked')
            .doc(owner)
            .get();
        if (b.exists) return false;
      }
      final s = await FirebaseFirestore.instance
          .collection('profileSettings')
          .doc(owner)
          .get();
      if (!(s.exists && s.data()?['is_private'] == true)) return true;
      if (me.isEmpty) return false;
      final f = await FirebaseFirestore.instance
          .collection('users')
          .doc(owner)
          .collection('followers')
          .doc(me)
          .get();
      return f.exists && f.data()?['status'] == 'approved';
    } catch (_) {
      return true;
    }
  }

  static Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> filterLive(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final cache = <String, bool>{};
    final out = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final d in docs) {
      final hb = d.data()['last_heartbeat'] ?? d.data()['started_at'];
      final ms = (hb is Timestamp) ? hb.millisecondsSinceEpoch : 0;
      if (ms != 0 &&
          DateTime.now().millisecondsSinceEpoch - ms > 10 * 60 * 1000) {
        continue;
      }
      final host = (d.data()['host_uid'] ?? '').toString();
      cache[host] ??= await _can(host);
      if (cache[host] == true) out.add(d);
    }
    return out;
  }
}
