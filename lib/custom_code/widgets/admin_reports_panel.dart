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
  static const _gold = Color(0xFFE5C185);
  static const _card = Color(0xFF1B2350);
  static const _muted = Color(0xFFA0A5C2);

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
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (final (i, label) in const [
            (0, 'Reports'),
            (1, 'Verification Queue')
          ])
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: GestureDetector(
                onTap: () => setState(() => _tab = i),
                child: Text(label,
                    style:
                        _t(16, _tab == i ? _gold : _muted, w: FontWeight.w700)),
              ),
            ),
          const Spacer(),
          if (_tab == 0)
            IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh, color: _gold, size: 20)),
        ]),
        if (_tab == 1)
          const _VerificationQueue()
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
              color: const Color(0xFF0B1030),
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13, Colors.white)),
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

class _VerificationQueue extends StatefulWidget {
  const _VerificationQueue();

  @override
  State<_VerificationQueue> createState() => _VerificationQueueState();
}

class _VerificationQueueState extends State<_VerificationQueue> {
  static const _gold = Color(0xFFE5C185);
  static const _muted = Color(0xFFA0A5C2);
  List<Map<String, dynamic>>? _items;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<dynamic> _fn(String name, [Map<String, dynamic>? data]) async =>
      (await FirebaseFunctions.instanceFor(region: 'us-central1')
              .httpsCallable(name)
              .call(data ?? <String, dynamic>{}))
          .data;

  Future<void> _load() async {
    try {
      final d =
          Map<String, dynamic>.from(await _fn('adminListVerifications') as Map);
      if (mounted) {
        setState(() => _items = [
              for (final e in d['requests'] as List)
                Map<String, dynamic>.from(e as Map)
            ]);
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load the queue.');
    }
  }

  Future<void> _review(String id, bool approve) async {
    var note = '';
    if (!approve) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF161D45),
          title: const Text('Why is it rejected?',
              style: TextStyle(color: Colors.white, fontSize: 17)),
          content: TextField(
              maxLength: 300,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              onChanged: (v) => note = v),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Reject', style: TextStyle(color: _gold))),
          ],
        ),
      );
      if (ok != true || note.trim().isEmpty) return;
    }
    try {
      await _fn('adminReviewVerification',
          {'requestId': id, 'approve': approve, 'note': note.trim()});
      await _load();
    } catch (_) {
      if (mounted) setState(() => _error = 'Action failed. Please refresh.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error.isNotEmpty) {
      return Text(_error, style: const TextStyle(color: Colors.redAccent));
    }
    final items = _items;
    if (items == null) {
      return const Center(child: CircularProgressIndicator(color: _gold));
    }
    if (items.isEmpty) {
      return const Text('No documents are waiting for review.',
          style: TextStyle(color: _muted, fontSize: 13));
    }
    return Column(children: [
      for (final r in items)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: const Color(0xFF0B1030),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.35))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r['memorialName']} · @${r['memorialHandle']}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
                '${r['birthDate']} to ${r['passDate']}\nSteward ${r['stewardHandle']} · ${r['relationship']}',
                style: const TextStyle(color: _muted, fontSize: 12.5)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final (label, key) in const [
                ('Death certificate', 'certificateUrl'),
                ('Photo ID', 'idUrl')
              ])
                TextButton.icon(
                  onPressed: () => launchURL(r[key].toString()),
                  icon: const Icon(Icons.open_in_new, color: _gold, size: 16),
                  label: Text(label, style: const TextStyle(color: _gold)),
                ),
            ]),
            Row(children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _review(r['id'].toString(), true),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: const Color(0xFF0B1030)),
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _review(r['id'].toString(), false),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: _gold.withOpacity(0.5))),
                  child: const Text('Reject'),
                ),
              ),
            ]),
          ]),
        ),
    ]);
  }
}
