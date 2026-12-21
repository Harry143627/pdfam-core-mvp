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
          Expanded(
              child: Text('Reports',
                  style: _t(18, Colors.white, w: FontWeight.w700))),
          IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh, color: _gold, size: 20)),
        ]),
        if (_loading)
          const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator(color: _gold)))
        else if (_error.isNotEmpty)
          Text(_error, style: _t(13, Colors.redAccent))
        else if (_reports.isEmpty)
          Text('No reports. All clear.', style: _t(13, _muted)),
        for (final r in _reports)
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
