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

import '/custom_code/widgets/live_now_section.dart' show pdfamEtWhen;
import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import '/custom_code/widgets/live_stream_view.dart';

import '/custom_code/widgets/sample_kit.dart';

import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// Admin: reported profile content (callable-backed; contentReports isn't readable).
class AdminReportsPanel extends StatefulWidget {
  const AdminReportsPanel({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<AdminReportsPanel> createState() => _AdminReportsPanelState();
}

class _AdminReportsPanelState extends State<AdminReportsPanel> {
  static const _gold = Color(0xFFD4AF37);
  static const _card = Color(0xFF0C224A);
  static const _muted = Color(0xFFB9C2D6);

  List<Map<String, dynamic>> _reports = [];
  bool _loading = true;
  String _error = '';

  FirebaseFunctions get _fns =>
      FirebaseFunctions.instanceFor(region: 'us-central1');

  TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
      TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final r = await _fns.httpsCallable('adminListReports').call();
      final list =
          (Map<String, dynamic>.from(r.data as Map)['reports'] as List?) ?? [];
      _reports = [for (final e in list) Map<String, dynamic>.from(e as Map)];
    } on FirebaseFunctionsException catch (e) {
      _error = e.message ?? 'Could not load reports.';
    } catch (_) {
      _error = 'Could not load reports.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _act(String fn, Map<String, dynamic> data, String done) async {
    try {
      await _fns.httpsCallable(fn).call(data);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(done)));
      }
      await _load();
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message ?? 'Action failed.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Action failed.')));
      }
    }
  }

  int _tab = 0;

  bool isPost(Map<String, dynamic> r) =>
      r['item_path'].toString().startsWith('topicPosts/');

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
          gradient: pdfamCardGradient),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 16, runSpacing: 8, children: [
          for (final (i, label) in const [
            (0, 'Reports'),
            (1, 'Verification Queue'),
            (2, 'Funeral Home Partners'),
            (3, 'Weekly Rooms')
          ])
            GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: Text(label,
                  style:
                      _t(15, _tab == i ? _gold : _muted, w: FontWeight.w700)),
            ),
        ]),
        if (_tab == 0)
          Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh, color: _gold, size: 20))),
        if (_tab == 1)
          const _VerificationQueue()
        else if (_tab == 2)
          const _PartnersTab()
        else if (_tab == 3)
          const _WeeklyRoomsTab()
        else if (_loading)
          const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator(color: _gold)))
        else if (_error.isNotEmpty)
          Text(_error, style: _t(13, Colors.redAccent))
        else if (_reports.isEmpty)
          Text('No reports. All clear.', style: _t(13, _muted)),
        for (final r in _tab == 0 ? _reports : const <Map<String, dynamic>>[])
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF060E1F),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${r['reason']} · ${r['type'] == '' ? 'item' : r['type']}',
                  style: _t(14, _gold, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                  r['exists'] == true
                      ? (r['preview'] ?? '').toString()
                      : 'Content no longer exists',
                  style: _t(13, Color(0xFFF5F1E6))),
              const SizedBox(height: 2),
              Text(
                  'Owner ${r['owner_handle']} · reported by ${r['reporter_handle']}',
                  style: _t(12, _muted)),
              const SizedBox(height: 8),
              Row(children: [
                if (r['exists'] == true)
                  TextButton(
                    onPressed: () => _act(
                        isPost(r) ? 'deleteTopicPost' : 'adminDeleteItem',
                        isPost(r)
                            ? <String, dynamic>{
                                'postId':
                                    r['item_path'].toString().split('/').last
                              }
                            : <String, dynamic>{'path': r['item_path']},
                        isPost(r) ? 'Post removed' : 'Content deleted'),
                    child: Text(isPost(r) ? 'Remove' : 'Delete content',
                        style: _t(13, Colors.redAccent, w: FontWeight.w700)),
                  ),
                TextButton(
                  onPressed: () => _act(
                      'adminDismissReport',
                      <String, dynamic>{'reportId': r['id']},
                      'Report dismissed'),
                  child: Text(isPost(r) ? 'Keep' : 'Dismiss',
                      style: _t(13, _gold, w: FontWeight.w700)),
                ),
              ]),
            ]),
          ),
      ]),
    );
  }
}

const _vGold = Color(0xFFD4AF37);
const _vMuted = Color(0xFFB9C2D6);
const _vNavy = Color(0xFF060E1F);

Future<Map<String, dynamic>> _adminCall(String name,
        [Map<String, dynamic>? data]) async =>
    Map<String, dynamic>.from(
        (await FirebaseFunctions.instanceFor(region: 'us-central1')
                .httpsCallable(name)
                .call(data ?? <String, dynamic>{}))
            .data as Map);

BoxDecoration _vBox() => BoxDecoration(
    color: _vNavy,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _vGold.withOpacity(0.35)));

ButtonStyle _vOutline() => OutlinedButton.styleFrom(
    foregroundColor: Color(0xFFF5F1E6),
    side: BorderSide(color: _vGold.withOpacity(0.5)));

Widget _vButton(String label, VoidCallback onTap, {bool gold = false}) =>
    Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SizedBox(
        width: double.infinity,
        child: gold
            ? ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                    backgroundColor: _vGold, foregroundColor: _vNavy),
                child: Text(label))
            : OutlinedButton(
                onPressed: onTap, style: _vOutline(), child: Text(label)),
      ),
    );

class _VerificationQueue extends StatefulWidget {
  const _VerificationQueue();

  @override
  State<_VerificationQueue> createState() => _VerificationQueueState();
}

class _VerificationQueueState extends State<_VerificationQueue> {
  List<Map<String, dynamic>>? _items;
  String _error = '';

  static const _status = {
    'pending': 'Waiting for review',
    'waiting': 'Waiting for funeral home',
    'confirmed': 'Confirmed by funeral home',
    'flagged': 'Funeral home said: not correct',
    'more_info': 'More info requested',
    'approved': 'Approved',
    'declined': 'Declined and frozen',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await _adminCall('adminListVerifications');
      if (mounted) {
        setState(() {
          _error = '';
          _items = [
            for (final e in d['requests'] as List)
              Map<String, dynamic>.from(e as Map)
          ];
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load the queue.');
    }
  }

  Future<void> _act(String fn, Map<String, dynamic> data) async {
    try {
      await _adminCall(fn, data);
      await _load();
    } on FirebaseFunctionsException catch (e) {
      if (mounted) setState(() => _error = e.message ?? 'Action failed.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Action failed. Please refresh.');
    }
  }

  Future<void> _review(String id, String decision) async {
    var note = '';
    if (decision != 'approve') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => PdfamDialog(
          backgroundColor: const Color(0xFF0C224A),
          title: Text(
              decision == 'decline'
                  ? 'Why is it declined?'
                  : 'What is still needed?',
              style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 17)),
          content: TextField(
              maxLength: 300,
              maxLines: 3,
              style: const TextStyle(color: Color(0xFFF5F1E6)),
              onChanged: (v) => note = v),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Send', style: TextStyle(color: _vGold))),
          ],
        ),
      );
      if (ok != true || note.trim().isEmpty) return;
    }
    await _act('adminReviewVerification',
        {'requestId': id, 'decision': decision, 'note': note.trim()});
  }

  String _when(dynamic ms) {
    final d = DateTime.fromMillisecondsSinceEpoch((ms as num? ?? 0).toInt());
    return '${d.month}/${d.day}/${d.year}';
  }

  int _view = 0;

  static const _groups = [
    ['pending', 'waiting', 'confirmed', 'more_info'],
    ['approved'],
    ['flagged', 'declined'],
  ];

  Widget _chip(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: color.withOpacity(0.14),
            border: Border.all(color: color)),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
      );

  Widget _doc(String label, VoidCallback? open) => Expanded(
        child: GestureDetector(
          onTap: open,
          child: Container(
            height: 84,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
                color: const Color(0xFF060E1F),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _vGold.withOpacity(0.4))),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.lock_outline, color: _vGold),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFFF5F1E6), fontSize: 11.5)),
            ]),
          ),
        ),
      );

  Widget _layer(String number, String title, List<String> lines,
          {required bool done}) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFF060E1F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x59D4AF37))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$number:',
                  style: const TextStyle(
                      color: Color(0xFFD4AF37),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700)),
              Text(title,
                  style: const TextStyle(
                      color: Color(0xFFF5F1E6), fontWeight: FontWeight.w700)),
              for (final l in lines)
                Text(l,
                    style: const TextStyle(
                        color: Color(0xFFB9C2D6), fontSize: 12.5)),
            ]),
          ),
          Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
              color: const Color(0xFFD4AF37), size: 20),
        ]),
      );

  Widget _card(Map<String, dynamic> r, {bool sample = false}) {
    final id = r['id'].toString();
    final funeral = r['path'] == 'funeral_home';
    final status = r['status'].toString();
    final verified = funeral &&
        (status == 'confirmed' ||
            (status == 'approved' && (r['directorName'] ?? '') != ''));
    final steward = (r['stewardHandle'] ?? '').toString();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _vGold.withOpacity(0.6)),
          gradient: pdfamCardGradient),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (sample) ...[
          pdfamSamplePill(),
          const SizedBox(height: 8),
        ],
        Wrap(spacing: 8, runSpacing: 6, children: [
          _chip(
              funeral
                  ? 'Funeral Home Fast-Track'
                  : 'Death Certificate + ID Upload',
              _vGold),
          if (verified) _chip('\u2714 PIN Verified', const Color(0xFF5BD08A)),
        ]),
        const SizedBox(height: 10),
        Text('Memorial: ${r['memorialName']} (@${r['memorialHandle']})',
            style: const TextStyle(
                color: Color(0xFFF5F1E6), fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
            funeral
                ? '${verified ? 'Verified by' : 'Funeral home:'} ${r['partnerName']} \u00b7 Steward: $steward'
                : 'Steward: $steward',
            style: const TextStyle(color: _vMuted, fontSize: 12.5)),
        Text(
            sample
                ? 'Submitted 2 hours ago'
                : 'Submitted ${_when(r['submittedAt'])}',
            style: const TextStyle(color: _vMuted, fontSize: 12.5)),
        if (!sample)
          Text(_status[status] ?? status,
              style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 12.5)),
        if ((r['note'] ?? '') != '')
          Text('Note: ${r['note']}',
              style: const TextStyle(color: _vMuted, fontSize: 12.5)),
        _layer(
            'Layer 1',
            'Trusted Steward Submission',
            [
              'Submitted by $steward',
              if (r['hasDocs'] == true || sample)
                'Certificate and photo ID uploaded',
            ],
            done: steward.isNotEmpty),
        _layer(
            'Layer 2',
            'Funeral Home Partner PIN',
            [
              verified
                  ? 'PIN confirmed by ${r['partnerName']}'
                  : (funeral
                      ? 'Waiting for ${r['partnerName']}'
                      : 'Not used: documents reviewed by a person'),
            ],
            done: verified),
        if (!funeral || r['hasDocs'] == true) ...[
          const SizedBox(height: 10),
          Row(children: [
            _doc(
                'Death Cert (Encrypted)',
                sample || r['hasDocs'] != true
                    ? null
                    : () => launchURL(r['certificateUrl'].toString())),
            _doc(
                'Photo ID (Encrypted)',
                sample || r['hasDocs'] != true
                    ? null
                    : () => launchURL(r['idUrl'].toString())),
          ]),
        ],
        IgnorePointer(
          ignoring: sample,
          child: Opacity(
            opacity: sample ? 0.6 : 1,
            child: Column(children: [
              _vButton('Approve & Unlock Payouts', () => _review(id, 'approve'),
                  gold: true),
              _vButton('Request More Info', () => _review(id, 'more_info')),
              _vButton('Decline & Freeze', () => _review(id, 'decline')),
            ]),
          ),
        ),
        if (r['hasDocs'] == true &&
            const ['approved', 'declined', 'more_info'].contains(status))
          _vButton('Delete documents',
              () => _act('adminDeleteVerificationDocs', {'requestId': id})),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final all = items ?? const <Map<String, dynamic>>[];
    final samples = items != null && items.isEmpty;
    final pending =
        samples ? 2 : all.where((r) => _groups[0].contains(r['status'])).length;
    final shown =
        all.where((r) => _groups[_view].contains(r['status'])).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: pdfamTitle('Admin Queue')),
        _chip('$pending Pending', _vGold),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        for (final (i, label) in [
          (0, 'Pending ($pending)'),
          (1, 'Approved'),
          (2, 'Flagged')
        ])
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _view = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    border: Border(
                        bottom: BorderSide(
                            color: _view == i ? _vGold : Color(0x1FF5F1E6),
                            width: 2))),
                child: Text(label,
                    style: TextStyle(
                        color: _view == i ? _vGold : _vMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ),
      ]),
      if (_error.isNotEmpty)
        Text(_error, style: const TextStyle(color: Colors.redAccent)),
      if (items == null && _error.isEmpty)
        const Center(child: CircularProgressIndicator(color: _vGold))
      else if (samples && _view == 0) ...[
        _card(const {
          'id': '',
          'path': 'funeral_home',
          'status': 'confirmed',
          'memorialName': 'Lola G. James',
          'memorialHandle': 'lolajames',
          'partnerName': 'Francis Funeral Home',
          'stewardHandle': 'James Family',
        }, sample: true),
        _card(const {
          'id': '',
          'path': 'documents',
          'status': 'pending',
          'memorialName': 'Robert Taylor',
          'memorialHandle': 'roberttaylor',
          'stewardHandle': 'Taylor Family',
        }, sample: true),
      ] else if (shown.isEmpty)
        const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Nothing here.',
                style: TextStyle(color: _vMuted, fontSize: 13)))
      else
        for (final r in shown) _card(r),
    ]);
  }
}

class _PartnersTab extends StatefulWidget {
  const _PartnersTab();

  @override
  State<_PartnersTab> createState() => _PartnersTabState();
}

class _PartnersTabState extends State<_PartnersTab> {
  List<Map<String, dynamic>>? _items;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await _adminCall('adminListPartners');
      if (mounted) {
        setState(() => _items = [
              for (final e in d['partners'] as List)
                Map<String, dynamic>.from(e as Map)
            ]);
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load partners.');
    }
  }

  Future<void> _save(Map<String, dynamic> data) async {
    try {
      final r = await _adminCall('adminSavePartner', data);
      if (mounted) setState(() => _error = '');
      await _load();
      if (r['pin'] != null && mounted) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => PdfamDialog(
            backgroundColor: const Color(0xFF0C224A),
            title: const Text('Partner added',
                style: TextStyle(color: Color(0xFFF5F1E6), fontSize: 17)),
            content: SelectableText(
                'Partner code: ${r['code']}\nDirector PIN: ${r['pin']}\n\nThe PIN is shown only once. Give it to the director privately.',
                style: const TextStyle(color: Color(0xFFF5F1E6))),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('I saved it',
                      style: TextStyle(color: _vGold))),
            ],
          ),
        );
      }
    } on FirebaseFunctionsException catch (e) {
      if (mounted) setState(() => _error = e.message ?? 'Could not save.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save.');
    }
  }

  Future<void> _edit([Map<String, dynamic>? p]) async {
    final values = <String, String>{
      for (final k in const ['name', 'code', 'directorName', 'directorEmail'])
        k: (p?[k] ?? '').toString()
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => PdfamDialog(
        backgroundColor: const Color(0xFF0C224A),
        title: Text(p == null ? 'Add partner' : 'Edit partner',
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 17)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (k, label) in const [
              ('name', 'Funeral home name'),
              ('code', 'Partner code (blank creates one)'),
              ('directorName', 'Director name'),
              ('directorEmail', 'Director email'),
            ])
              TextFormField(
                  initialValue: values[k],
                  onChanged: (v) => values[k] = v,
                  style: const TextStyle(color: Color(0xFFF5F1E6)),
                  decoration: InputDecoration(
                      labelText: label,
                      labelStyle: const TextStyle(color: _vMuted))),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save', style: TextStyle(color: _vGold))),
        ],
      ),
    );
    if (ok != true) return;
    await _save({
      ...values,
      if (p != null) 'partnerId': p['id'],
      'active': p == null ? true : p['active'],
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_error.isNotEmpty)
        Text(_error, style: const TextStyle(color: Colors.redAccent)),
      _vButton('Add partner', _edit, gold: true),
      if (items == null && _error.isEmpty)
        const Center(child: CircularProgressIndicator(color: _vGold)),
      for (final p in items ?? const <Map<String, dynamic>>[])
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: _vBox(),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p['name']}${p['active'] == true ? '' : ' (inactive)'}',
                style: const TextStyle(
                    color: Color(0xFFF5F1E6), fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
                'Code ${p['code']}\n${p['directorName']} · ${p['directorEmail']}',
                style: const TextStyle(color: _vMuted, fontSize: 12.5)),
            _vButton('Edit', () => _edit(p)),
            _vButton(
                p['active'] == true ? 'Deactivate' : 'Activate',
                () => _save({
                      ...p,
                      'partnerId': p['id'],
                      'active': p['active'] != true
                    })),
          ]),
        ),
    ]);
  }
}

class _WeeklyRoomsTab extends StatefulWidget {
  const _WeeklyRoomsTab();
  @override
  State<_WeeklyRoomsTab> createState() => _WeeklyRoomsTabState();
}

class _WeeklyRoomsTabState extends State<_WeeklyRoomsTab> {
  static const _g = Color(0xFFD4AF37);
  static const _m = Color(0xFFB9C2D6);
  static const _days = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday'
  ];
  final _title = TextEditingController();
  final _host = TextEditingController();
  final _desc = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  String? _id;
  String _cat = 'Family Reflection';
  int _day = 0;
  int _hour = 19;
  int _minute = 0;
  String? _found;
  String? _msg;

  String get _hhmm =>
      '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await pdfamCall('listRoomSchedules');
      if (mounted) {
        setState(() => _items = [
              for (final e in (r['items'] as List? ?? const []))
                Map<String, dynamic>.from(e as Map)
            ]);
      }
    } catch (e) {
      if (mounted) setState(() => _msg = pdfamErr(e));
    }
  }

  Future<void> _run(String name, Map<String, dynamic> data) async {
    setState(() => _msg = null);
    try {
      await pdfamCall(name, data);
      _id = null;
      _title.clear();
      _desc.clear();
      await _load();
    } catch (e) {
      if (mounted) setState(() => _msg = pdfamErr(e));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _host.dispose();
    _desc.dispose();
    super.dispose();
  }

  Widget _field(TextEditingController c, String label) => TextField(
        controller: c,
        style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14),
        decoration: InputDecoration(
            labelText: label, labelStyle: const TextStyle(color: _m)),
      );

  Widget _action(String label, VoidCallback onTap) => TextButton(
        style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 36)),
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(color: _g, fontWeight: FontWeight.w700)),
      );

  Widget _drop<T>(T value, List<T> items, String Function(T) label,
          void Function(T) pick) =>
      DropdownButton<T>(
        value: value,
        isExpanded: true,
        dropdownColor: const Color(0xFF0C224A),
        style: const TextStyle(color: Color(0xFFF5F1E6)),
        iconEnabledColor: _g,
        underline: Container(height: 1, color: const Color(0x59D4AF37)),
        items: [
          for (final v in items)
            DropdownMenuItem<T>(value: v, child: Text(label(v)))
        ],
        onChanged: (v) {
          if (v != null) setState(() => pick(v));
        },
      );

  void _edit(Map<String, dynamic> r) => setState(() {
        _id = r['id'].toString();
        _title.text = r['title'].toString();
        _host.text = r['hostHandle'].toString();
        _desc.text = (r['description'] ?? '').toString();
        _cat = r['category'].toString();
        _day = (r['weekday'] as num).toInt();
        final p = r['time'].toString().split(':');
        _hour = int.parse(p[0]);
        _minute = int.parse(p[1]);
        _found = null;
        _msg = 'Editing "${r['title']}" below.';
      });

  Future<void> _findHost() async {
    final h = _host.text.trim();
    if (h.isEmpty) return;
    try {
      final r = await pdfamCall('lookupHandle', {'handle': h});
      if (!mounted) return;
      setState(() {
        if (r['found'] == true) {
          final name = r['handle'].toString().replaceAll('@', '');
          _host.text = '@$name';
          _found = 'Found @$name';
        } else {
          _found = r['self'] == true
              ? 'That is your own handle.'
              : 'No member found with that handle.';
        }
      });
    } catch (e) {
      if (mounted) setState(() => _found = pdfamErr(e));
    }
  }

  Future<void> _startNow(Map<String, dynamic> r) async {
    try {
      final j = await pdfamCall('startAudioRoom', {
        'title': r['title'],
        'category': r['category'],
        'video': false,
        'scheduleId': r['id'],
      });
      if (mounted) await pdfamOpenRoom(context, j['sessionId'].toString());
    } catch (e) {
      if (mounted) setState(() => _msg = pdfamErr(e));
    }
  }

  Future<void> _remind(Map<String, dynamic> r) async {
    if (!await pdfamConfirm(context,
        title: 'Remind members?',
        message:
            'Members get an in-app reminder for "${r['title']}" at its next start time.',
        confirmLabel: 'Remind')) return;
    try {
      await pdfamCall('adminRemindRoom', {'scheduleId': r['id']});
      if (mounted) setState(() => _msg = 'Reminders are set.');
    } catch (e) {
      if (mounted) setState(() => _msg = pdfamErr(e));
    }
  }

  Future<void> _delete(Map<String, dynamic> r) async {
    if (await pdfamConfirm(context,
        title: 'Delete this room?',
        message: '"${r['title']}" will no longer repeat each week.',
        confirmLabel: 'Delete',
        isDestructive: true)) {
      await _run('adminDeleteRoomSchedule', {'id': r['id']});
    }
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 12),
        for (final r in _items)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x59D4AF37)),
                gradient: pdfamCardGradient),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r['title'].toString(),
                  style: const TextStyle(
                      color: Color(0xFFF5F1E6),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700)),
              if ((r['description'] ?? '').toString().isNotEmpty)
                Text(r['description'].toString(),
                    style: const TextStyle(color: _m, fontSize: 12.5)),
              Text('${pdfamEtWhen(r)} \u00b7 ${r['hostHandle']}',
                  style: const TextStyle(color: _g, fontSize: 12.5)),
              Wrap(spacing: 4, children: [
                _action('Edit', () => _edit(r)),
                if (r['canStart'] == true)
                  _action('Start now', () => _startNow(r)),
                _action('Remind members', () => _remind(r)),
                _action('Delete', () => _delete(r)),
              ]),
            ]),
          ),
        const Divider(color: Color(0x1FF5F1E6)),
        Text(_id == null ? 'Add a weekly room' : 'Edit weekly room',
            style: const TextStyle(color: _g, fontWeight: FontWeight.w700)),
        _field(_title, 'Title'),
        _field(_desc, 'Subtitle'),
        Row(children: [
          Expanded(child: _field(_host, 'Host @handle')),
          _action('Find host', _findHost),
        ]),
        if (_found != null)
          Text(_found!, style: const TextStyle(color: _g, fontSize: 12.5)),
        DropdownButton<String>(
          value: _cat,
          isExpanded: true,
          dropdownColor: const Color(0xFF0C224A),
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          items: [
            for (final c in const [
              'Family Reflection',
              'Community',
              'Faith & Calm',
              'Grief Support',
              'Everyday'
            ])
              DropdownMenuItem(value: c, child: Text(c))
          ],
          onChanged: (v) => setState(() => _cat = v ?? _cat),
        ),
        Row(children: [
          Expanded(
            child: DropdownButton<int>(
              value: _day,
              isExpanded: true,
              dropdownColor: const Color(0xFF0C224A),
              style: const TextStyle(color: Color(0xFFF5F1E6)),
              items: [
                for (var i = 0; i < 7; i++)
                  DropdownMenuItem(value: i, child: Text(_days[i]))
              ],
              onChanged: (v) => setState(() => _day = v ?? _day),
            ),
          ),
        ]),
        Row(children: [
          Expanded(
              child: _drop<int>(
                  _hour % 12 == 0 ? 12 : _hour % 12,
                  [for (var h = 1; h <= 12; h++) h],
                  (h) => '$h',
                  (h) => _hour = (h % 12) + (_hour >= 12 ? 12 : 0))),
          const SizedBox(width: 8),
          Expanded(
              child: _drop<int>(
                  _minute,
                  {for (var m = 0; m < 60; m += 5) m, _minute}.toList()..sort(),
                  (m) => m.toString().padLeft(2, '0'),
                  (m) => _minute = m)),
          const SizedBox(width: 8),
          Expanded(
              child: _drop<String>(
                  _hour < 12 ? 'AM' : 'PM',
                  const ['AM', 'PM'],
                  (v) => v,
                  (v) => _hour = (_hour % 12) + (v == 'PM' ? 12 : 0))),
          const SizedBox(width: 8),
          const Text('ET',
              style: TextStyle(color: _g, fontWeight: FontWeight.w700)),
        ]),
        if (_msg != null)
          Text(_msg!,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
        TextButton(
          onPressed: () => _run('adminSaveRoomSchedule', {
            if (_id != null) 'id': _id,
            'title': _title.text.trim(),
            'category': _cat,
            'weekday': _day,
            'time': _hhmm,
            'hostHandle': _host.text.trim(),
            'description': _desc.text.trim(),
          }),
          child: const Text('Save weekly room',
              style: TextStyle(color: _g, fontWeight: FontWeight.w800)),
        ),
      ]);
}
