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
import '/custom_code/actions/demo_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Admin only: review host applications and live reports.
class HostAdminPanel extends StatefulWidget {
  const HostAdminPanel({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<HostAdminPanel> createState() => _HostAdminPanelState();
}

class _HostAdminPanelState extends State<HostAdminPanel> {
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _navy = Color(0xFF060E1F);
  static const Color _card = Color(0xFF0C224A);
  static const Color _card2 = Color(0xFF0C224A);
  static const Color _muted = Color(0xFFB9C2D6);
  static const Color _red = Color(0xFFE5484D);

  bool _loaded = false;
  bool _admin = false;
  int _tab = 0; // 0 applications, 1 reports
  String _status = 'Pending';
  String? _openId;
  final TextEditingController _note = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    bool ok = false;
    if (uid != null) {
      try {
        final s =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        ok = s.data()?['is_admin'] == true;
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _admin = ok;
        _loaded = true;
      });
    }
  }

  void _toast(String m) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _review(String id, bool approve) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    final raw = await reviewHostApplication(id, approve, _note.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (raw.contains('"error"')) {
      _toast('Could not save the review. Please try again.');
      return;
    }
    _note.clear();
    setState(() => _openId = null);
    _toast(approve ? 'Application approved' : 'Application rejected');
  }

  Future<void> _markReviewed(String id) async {
    try {
      await FirebaseFirestore.instance
          .collection('liveReports')
          .doc(id)
          .update({'status': 'Reviewed'});
    } catch (e) {
      _toast('Could not update this report.');
    }
  }

  Widget _tabBtn(String label, int i) {
    final sel = _tab == i;
    return Expanded(
      child: PdfamTapEffect(
        onTap: () => setState(() => _tab = i),
        borderRadius: 12.0,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: sel ? _gold : _card2,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                color: sel ? _navy : Color(0xFFF5F1E6),
                fontWeight: FontWeight.w700,
                fontSize: 14,
              )),
        ),
      ),
    );
  }

  Widget _statusChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in ['Pending', 'Approved', 'Rejected'])
          PdfamTapEffect(
            onTap: () => setState(() {
              _status = s;
              _openId = null;
            }),
            borderRadius: 20.0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _status == s ? _gold : _card2,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(s,
                  style: TextStyle(
                    color: _status == s ? _navy : Color(0xFFF5F1E6),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  )),
            ),
          ),
      ],
    );
  }

  String _when(dynamic t) {
    if (t is Timestamp) {
      final d = t.toDate();
      return d.year.toString() +
          '-' +
          d.month.toString().padLeft(2, '0') +
          '-' +
          d.day.toString().padLeft(2, '0');
    }
    return '';
  }

  Widget _appCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final open = _openId == doc.id;
    final pending = (d['status'] ?? '') == 'Pending';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: open ? _gold : const Color(0x0FF5F1E6)),
          gradient: pdfamCardGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PdfamTapEffect(
            onTap: () => setState(() {
              _openId = open ? null : doc.id;
              _note.clear();
            }),
            borderRadius: 14.0,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((d['applicant_handle'] ?? 'Member').toString(),
                          style: const TextStyle(
                              color: Color(0xFFF5F1E6),
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        (d['preferred_mode'] ?? '').toString() +
                            '  •  ' +
                            _when(d['created_at']),
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(open ? Icons.expand_less : Icons.expand_more,
                    color: _muted),
              ],
            ),
          ),
          if (open) ...[
            const SizedBox(height: 10),
            const Text('Reason', style: TextStyle(color: _gold, fontSize: 12)),
            Text((d['reason'] ?? '').toString(),
                style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
            if ((d['experience'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Experience',
                  style: TextStyle(color: _gold, fontSize: 12)),
              Text((d['experience'] ?? '').toString(),
                  style:
                      const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
            ],
            if ((d['admin_note'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Admin note',
                  style: TextStyle(color: _gold, fontSize: 12)),
              Text((d['admin_note'] ?? '').toString(),
                  style:
                      const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
            ],
            if (pending) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _note,
                maxLines: 2,
                style: const TextStyle(color: Color(0xFFF5F1E6)),
                decoration: InputDecoration(
                  hintText: 'Note (optional)',
                  hintStyle: const TextStyle(color: _muted),
                  filled: true,
                  fillColor: _card2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _red,
                        side: const BorderSide(color: _red),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _busy ? null : () => _review(doc.id, false),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: _navy,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _busy ? null : () => _review(doc.id, true),
                      child: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _applications() {
    final stream = FirebaseFirestore.instance
        .collection('hostApplications')
        .where('status', isEqualTo: _status)
        .orderBy('created_at', descending: true)
        .snapshots();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _statusChips(),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return const Text('Could not load applications.',
                  style: TextStyle(color: _muted));
            }
            if (!snap.hasData) {
              return const Center(
                  child: CircularProgressIndicator(color: _gold));
            }
            final docs = snap.data!.docs;
            if (docs.isEmpty) {
              return Text('No ' + _status.toLowerCase() + ' applications.',
                  style: const TextStyle(color: _muted));
            }
            return Column(children: [for (final d in docs) _appCard(d)]);
          },
        ),
      ],
    );
  }

  Widget _reports() {
    final stream = FirebaseFirestore.instance
        .collection('liveReports')
        .where('status', isEqualTo: 'Open')
        .orderBy('created_at', descending: true)
        .snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return const Text('Could not load reports.',
              style: TextStyle(color: _muted));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: _gold));
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Text('No open reports.',
              style: TextStyle(color: _muted));
        }
        return Column(
          children: [
            for (final doc in docs)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x0FF5F1E6)),
                    gradient: pdfamCardGradient),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((doc.data()['reason'] ?? '').toString(),
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      'By ' +
                          (doc.data()['reporter_handle'] ?? 'a member')
                              .toString() +
                          '  •  ' +
                          _when(doc.data()['created_at']),
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                    if ((doc.data()['details'] ?? '')
                        .toString()
                        .isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text((doc.data()['details'] ?? '').toString(),
                          style: const TextStyle(
                              color: Color(0xFFF5F1E6), fontSize: 14)),
                    ],
                    const SizedBox(height: 4),
                    Text('Live: ' + (doc.data()['session_id'] ?? '').toString(),
                        style: const TextStyle(color: _muted, fontSize: 11)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _markReviewed(doc.id),
                        child: const Text('Mark reviewed',
                            style: TextStyle(color: _gold)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(color: _gold)),
      );
    }
    if (!_admin) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text('Admins only',
              style: TextStyle(
                  color: Color(0xFFF5F1E6),
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _tabBtn('Applications', 0),
            const SizedBox(width: 8),
            _tabBtn('Live reports', 1),
          ],
        ),
        const SizedBox(height: 14),
        _tab == 0 ? _applications() : _reports(),
      ],
    );
  }
}
