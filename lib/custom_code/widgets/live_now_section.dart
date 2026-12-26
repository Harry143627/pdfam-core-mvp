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
import 'package:add_2_calendar/add_2_calendar.dart' as cal;
import '/custom_code/widgets/live_stream_view.dart';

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
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _navy = Color(0xFF060E1F);
  static const Color _card = Color(0xFF0C224A);
  static const Color _muted = Color(0xFFB9C2D6);
  static const Color _red = Color(0xFFE5484D);

  bool _isHost = false;
  bool _loadedMe = false;
  List<Map<String, dynamic>> _weekly = [];
  bool _weeklyLoaded = false;

  @override
  void initState() {
    super.initState();
    FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('closeStaleLiveSessions')
        .call()
        .then<void>((_) {}, onError: (_) {});
    _loadMe();
    _loadWeekly();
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

  Future<void> _loadWeekly() async {
    try {
      final r = await pdfamCall('listRoomSchedules');
      if (!mounted) return;
      setState(() => _weekly = [
            for (final e in (r['items'] as List? ?? const []))
              Map<String, dynamic>.from(e as Map)
          ]);
    } catch (_) {}
    if (mounted) setState(() => _weeklyLoaded = true);
  }

  static const _categories = [
    'Family Reflection',
    'Community',
    'Faith & Calm',
    'Grief Support',
    'Everyday'
  ];

  Future<void> _startRoom([Map<String, dynamic>? schedule]) async {
    if (!_isHost) {
      context.pushNamed('ApplyToHostPage');
      return;
    }
    final title =
        TextEditingController(text: (schedule?['title'] ?? '').toString());
    var category = (schedule?['category'] ?? 'Family Reflection').toString();
    var video = false;
    var busy = false;
    String? error;
    final id = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  pdfamTitle('Start Room', 21),
                  const SizedBox(height: 12),
                  TextField(
                    controller: title,
                    maxLength: 80,
                    style: const TextStyle(color: Color(0xFFF5F1E6)),
                    decoration: const InputDecoration(
                        labelText: 'Room title',
                        labelStyle: TextStyle(color: _muted),
                        counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in _categories)
                      ChoiceChip(
                        label: Text(c),
                        selected: category == c,
                        showCheckmark: false,
                        selectedColor: _gold,
                        backgroundColor: _navy,
                        labelStyle: TextStyle(
                            color: category == c ? _navy : Color(0xFFF5F1E6),
                            fontSize: 12.5),
                        onSelected: (_) => set(() => category = c),
                      ),
                  ]),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: video,
                    activeColor: _gold,
                    title: const Text('Video room',
                        style:
                            TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
                    onChanged: (v) => set(() => video = v),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(error!,
                          style: const TextStyle(color: _red, fontSize: 13)),
                    ),
                  _button(busy ? 'Starting' : 'Start Room', () async {
                    if (busy) return;
                    set(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      final r = await pdfamCall('startAudioRoom', {
                        'title': title.text.trim(),
                        'category': category,
                        'video': video,
                        if (schedule != null) 'scheduleId': schedule['id'],
                      });
                      if (ctx.mounted) {
                        Navigator.pop(ctx, r['sessionId'].toString());
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        set(() {
                          busy = false;
                          error = pdfamErr(e);
                        });
                      }
                    }
                  }),
                ]),
          ),
        ),
      ),
    );
    if (id != null && mounted) await pdfamOpenRoom(context, id);
  }

  Future<void> _remind(Map<String, dynamic> r) async {
    try {
      final res = await pdfamCall('remindRoom', {'scheduleId': r['id']});
      final start =
          DateTime.fromMillisecondsSinceEpoch((res['startMs'] as num).toInt());
      var added = false;
      try {
        added = await cal.Add2Calendar.addEvent2Cal(cal.Event(
          title: 'PDFAM: ${r['title']}',
          description: (r['description'] ?? '').toString(),
          startDate: start,
          endDate: start.add(const Duration(minutes: 45)),
          iosParams: const cal.IOSParams(reminder: Duration(minutes: 10)),
        ));
      } catch (_) {}
      if (mounted) {
        pdfamNote(
            context,
            added
                ? 'Added to your calendar. We will also remind you in PDFAM.'
                : 'We will remind you in PDFAM when it starts.');
      }
    } catch (e) {
      if (mounted) pdfamNote(context, pdfamErr(e));
    }
  }

  Widget _weeklyRooms() {
    final items = _weekly
        .where((r) => _room == 'All Rooms' || r['category'] == _room)
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 10),
          child: pdfamTitle('Upcoming Weekly Rooms', 18)),
      for (final r in items)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.45)),
              gradient: pdfamCardGradient),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((r['title'] ?? '').toString(),
                style: const TextStyle(
                    color: Color(0xFFF5F1E6),
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${pdfamEtWhen(r)} \u00b7 Hosted by ${r['hostHandle']}',
                style: const TextStyle(color: _gold, fontSize: 12.5)),
            if ((r['description'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(r['description'].toString(),
                  style: const TextStyle(color: _muted, fontSize: 12.5)),
            ],
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              SizedBox(
                  width: 130,
                  child: _button('Remind Me', () => _remind(r),
                      filled: r['canStart'] != true)),
              if (r['canStart'] == true)
                SizedBox(
                    width: 150,
                    child: _button('Start this room', () => _startRoom(r))),
            ]),
          ]),
        ),
    ]);
  }

  void _sampleRoom() => pdfamSampleInfo(context, 'Sample room',
      'This is a sample room. Real rooms appear here when a host goes live.');

  Widget _button(String label, VoidCallback onTap, {bool filled = true}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
              color: filled ? _gold : Colors.transparent,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: _gold)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                    color: filled ? _navy : _gold,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800)),
          ),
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
              pdfamSampleBar('live_room', replace: () => _startRoom()),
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
                        color: Color(0xFFF5F1E6),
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
              const Divider(height: 1, color: Color(0x1FF5F1E6)),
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
                              backgroundColor: const Color(0xFF1C3A70),
                              child: Text(initial,
                                  style: const TextStyle(
                                      color: Color(0xFFF5F1E6),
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
        if (_weeklyLoaded &&
            _weekly.isEmpty &&
            show('live_upcoming') &&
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
                        style: TextStyle(
                            color: Color(0xFFF5F1E6), fontSize: 13.5))),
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
            child: Text('Sample room preview \u2014 real rooms appear here',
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
      backgroundColor: const Color(0xFF060E1F),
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
                    backgroundColor: const Color(0xFF0C224A),
                    labelStyle: TextStyle(
                        color: faith == f ? _navy : Color(0xFFF5F1E6),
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
    final audio = d['type'] == 'audio_room';
    final people = d['people'] is Map
        ? Map<String, dynamic>.from(d['people'] as Map)
        : <String, dynamic>{};
    final speakers = [
      for (final u in (d['speaker_uids'] as List? ?? const [])) u.toString()
    ];
    final listeners = [
      for (final e in people.entries)
        if (!speakers.contains(e.key)) e.value as Map
    ];
    final n = audio
        ? listeners.length
        : (d['viewer_count'] is num ? (d['viewer_count'] as num).toInt() : 0);
    final started = d['started_at'] is Timestamp
        ? DateTime.now()
            .difference((d['started_at'] as Timestamp).toDate())
            .inMinutes
        : 0;
    final handle = (d['host_handle'] ?? '').toString();
    final host = (d['host_uid'] ?? '').toString();
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold, width: 1.3),
          boxShadow: [
            BoxShadow(color: _gold.withOpacity(0.18), blurRadius: 22)
          ],
          gradient: pdfamCardGradient),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: host.isEmpty
              ? null
              : FirebaseFirestore.instance
                  .collection('publicProfiles')
                  .doc(host)
                  .snapshots(),
          builder: (ctx, ps) {
            final photo = (ps.data?.data()?['photo_url'] ?? '').toString();
            return SizedBox(
              height: 170,
              child: Stack(alignment: Alignment.center, children: [
                _ring(166, 0.2),
                _ring(142, 0.4),
                _ring(118, 0.65),
                pdfamAvatar(handle, photo, 48),
              ]),
            );
          },
        ),
        Text.rich(
            TextSpan(children: [
              TextSpan(text: '${d['title'] ?? ''}  '),
              TextSpan(
                  text: ' ${started < 1 ? 'Just started' : '$started min'} ',
                  style: const TextStyle(
                      color: _muted, fontSize: 11.5, backgroundColor: _navy)),
            ]),
            style: const TextStyle(
                color: Color(0xFFF5F1E6),
                fontSize: 17,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Hosted by $handle \u00b7 ${audio ? 'Audio' : 'Video'} Room',
            style: const TextStyle(color: _muted, fontSize: 12.5)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _button(
                  'Join Room Quietly', () => pdfamOpenRoom(context, doc.id))),
          if (!speakers.contains(me) && host != me) ...[
            const SizedBox(width: 10),
            Expanded(
                child: _button('Raise Hand', () async {
              try {
                await pdfamCall(
                    'raiseHand', {'sessionId': doc.id, 'raised': true});
                if (mounted) await pdfamOpenRoom(context, doc.id);
              } catch (e) {
                if (mounted) pdfamNote(context, pdfamErr(e));
              }
            }, filled: false)),
          ],
        ]),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Color(0x1FF5F1E6)),
        const SizedBox(height: 8),
        Row(children: [
          if (listeners.isNotEmpty) ...[
            SizedBox(
              width: 28.0 +
                  20.0 * ((listeners.length > 5 ? 5 : listeners.length) - 1),
              height: 26,
              child: Stack(children: [
                for (final (i, l) in listeners.take(5).indexed)
                  Positioned(
                    left: i * 20.0,
                    child: CircleAvatar(
                        radius: 13,
                        backgroundColor: _gold,
                        child: pdfamAvatar((l['h'] ?? '').toString(),
                            (l['p'] ?? '').toString(), 12)),
                  ),
              ]),
            ),
            const SizedBox(width: 10),
          ],
          Text('$n listening',
              style: const TextStyle(color: _muted, fontSize: 12)),
        ]),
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
          if (_loadedMe && _isHost)
            _button('Start Room  +', () => _startRoom()),
        ]),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final r in const [
              'All Rooms',
              'Family Reflection',
              'Community',
              'Faith & Calm',
              'Grief Support'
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
                            color: _room == r ? _navy : Color(0xFFF5F1E6),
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
                : all.where((d) => d.data()['category'] == _room).toList();
            if (docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x0FF5F1E6)),
                    gradient: pdfamCardGradient),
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
        _weeklyRooms(),
        if (_loadedMe && !_isHost)
          Center(
            child: TextButton(
              onPressed: () => context.pushNamed('ApplyToHostPage'),
              child: const Text('Apply to Host',
                  style: TextStyle(color: _muted, fontSize: 12.5)),
            ),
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

/// "Sundays · 7:00 PM ET" from a weekly room's weekday and 24h Eastern time.
String pdfamEtWhen(Map<String, dynamic> r) {
  const days = [
    'Sundays',
    'Mondays',
    'Tuesdays',
    'Wednesdays',
    'Thursdays',
    'Fridays',
    'Saturdays'
  ];
  final p = (r['time'] ?? '0:00').toString().split(':');
  final h = int.tryParse(p[0]) ?? 0;
  final m = p.length > 1 ? p[1] : '00';
  final d = (r['weekday'] as num?)?.toInt() ?? 0;
  return '${days[d % 7]} \u00b7 ${h % 12 == 0 ? 12 : h % 12}:$m ${h < 12 ? 'AM' : 'PM'} ET';
}
