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

/// Host application form. Shows the member's existing application status.
class ApplyToHostForm extends StatefulWidget {
  const ApplyToHostForm({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<ApplyToHostForm> createState() => _ApplyToHostFormState();
}

class _ApplyToHostFormState extends State<ApplyToHostForm> {
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _navy = Color(0xFF060E1F);
  static const Color _card = Color(0xFF0C224A);
  static const Color _card2 = Color(0xFF0C224A);
  static const Color _muted = Color(0xFFB9C2D6);

  final TextEditingController _reason = TextEditingController();
  final TextEditingController _exp = TextEditingController();
  String _mode = 'Video';
  bool _agree = false;
  bool _busy = false;
  bool _reapply = false;
  String? _error;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _reason.dispose();
    _exp.dispose();
    super.dispose();
  }

  InputDecoration _input(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _muted),
      filled: true,
      fillColor: _card2,
      counterStyle: const TextStyle(color: _muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _pill(String label) {
    final selected = _mode == label;
    return PdfamTapEffect(
      onTap: () => setState(() => _mode = label),
      borderRadius: 20.0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _gold : _card2,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? _navy : Color(0xFFF5F1E6),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            )),
      ),
    );
  }

  Future<void> _submit() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Please tell us why you want to host.');
      return;
    }
    if (!_agree) {
      setState(() =>
          _error = 'Please agree to the community and live safety guidelines.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      String handle = '';
      final u =
          await FirebaseFirestore.instance.collection('users').doc(_uid).get();
      final h = (u.data()?['user_handle'] ?? '').toString();
      if (h.isNotEmpty) handle = h.startsWith('@') ? h : '@' + h;
      await FirebaseFirestore.instance.collection('hostApplications').add({
        'applicant_uid': _uid,
        'applicant_handle': handle,
        'reason': reason,
        'experience': _exp.text.trim(),
        'preferred_mode': _mode,
        'status': 'Pending',
        'created_at': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        setState(() {
          _busy = false;
          _reapply = false;
          _reason.clear();
          _exp.clear();
          _agree = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not send your application. Please try again.';
        });
      }
    }
  }

  Widget _statusCard(Map<String, dynamic> d) {
    final status = (d['status'] ?? 'Pending').toString();
    final note = (d['admin_note'] ?? '').toString();
    IconData icon = Icons.hourglass_top;
    String text = 'Your application is under review.';
    if (status == 'Approved') {
      icon = Icons.check_circle;
      text = "You're an approved host. You can go live from Live Sanctuary.";
    } else if (status == 'Rejected') {
      icon = Icons.info_outline;
      text = 'Your application was not approved this time.';
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold),
          gradient: pdfamCardGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _gold),
              const SizedBox(width: 8),
              Text('Application: ' + status,
                  style: const TextStyle(
                      color: Color(0xFFF5F1E6),
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(color: _muted, fontSize: 14)),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Note from the team: ' + note,
                style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
          ],
          if (status == 'Rejected') ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() => _reapply = true),
              child: const Text('Apply again', style: TextStyle(color: _gold)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _form() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _reason,
          maxLength: 500,
          maxLines: 4,
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          decoration: _input('Why do you want to host? (required)'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _exp,
          maxLength: 500,
          maxLines: 3,
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          decoration: _input('Your experience (optional)'),
        ),
        const SizedBox(height: 8),
        const Text('Preferred mode',
            style: TextStyle(
                color: Color(0xFFF5F1E6),
                fontSize: 15,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [_pill('Video'), _pill('Audio only'), _pill('Both')]),
        const SizedBox(height: 14),
        PdfamTapEffect(
          onTap: () => setState(() => _agree = !_agree),
          borderRadius: 14.0,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_agree ? Icons.check_box : Icons.check_box_outline_blank,
                  color: _agree ? _gold : _muted),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                    'I agree to the PDFAM community and live safety guidelines',
                    style: TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error ?? '',
              style: const TextStyle(color: Color(0xFFE5484D), fontSize: 13)),
        ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: _navy,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child:
                        CircularProgressIndicator(strokeWidth: 2, color: _navy),
                  )
                : const Text('Submit application',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) {
      return const Text('Please sign in to apply.',
          style: TextStyle(color: _muted));
    }
    final stream = FirebaseFirestore.instance
        .collection('hostApplications')
        .where('applicant_uid', isEqualTo: _uid)
        .snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) return _form();
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator(color: _gold)),
          );
        }
        final docs = snap.data!.docs.toList();
        docs.sort((a, b) {
          final ta = a.data()['created_at'];
          final tb = b.data()['created_at'];
          final ma = ta is Timestamp ? ta.millisecondsSinceEpoch : 0;
          final mb = tb is Timestamp ? tb.millisecondsSinceEpoch : 0;
          return mb.compareTo(ma);
        });
        if (docs.isEmpty || _reapply) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (docs.isNotEmpty) ...[
                _statusCard(docs.first.data()),
                const SizedBox(height: 16)
              ],
              _form(),
            ],
          );
        }
        final latest = docs.first.data();
        if ((latest['status'] ?? '') == 'Rejected' && !_reapply) {
          return _statusCard(latest);
        }
        return _statusCard(latest);
      },
    );
  }
}
