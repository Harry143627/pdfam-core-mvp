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
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

const List<(String, String, IconData)> _moods = [
  ('peaceful', 'Peaceful', Icons.spa_outlined),
  ('grateful', 'Grateful', Icons.favorite_border),
  ('reflective', 'Reflective', Icons.wb_twilight),
  ('heavy', 'Heavy', Icons.cloud_outlined),
];

String _p2(int n) => n.toString().padLeft(2, '0');
String _today() {
  final d = DateTime.now();
  return '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
}

/// Daily Peace Check-In: one private check-in per day (saving again updates it).
class DailyCheckInView extends StatefulWidget {
  const DailyCheckInView({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<DailyCheckInView> createState() => _DailyCheckInViewState();
}

class _DailyCheckInViewState extends State<DailyCheckInView> {
  final _note = TextEditingController();
  String _mood = '';
  bool _saving = false;
  bool _heavyDone = false;
  String _error = '';

  DocumentReference<Map<String, dynamic>>? get _ref {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('checkIns')
        .doc(_today());
  }

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    try {
      final s = await _ref?.get();
      if (s != null && s.exists && mounted) {
        setState(() {
          _mood = (s.data()?['mood'] ?? '').toString();
          _note.text = (s.data()?['note'] ?? '').toString();
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ref = _ref;
    if (ref == null || _mood.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      bool exists = false;
      try {
        exists = (await ref.get()).exists;
      } catch (_) {}
      if (exists) {
        await ref.update(<String, dynamic>{
          'mood': _mood,
          'note': _note.text.trim(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        await ref.set(<String, dynamic>{
          'mood': _mood,
          'note': _note.text.trim(),
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      if (!mounted) return;
      if (_mood == 'heavy') {
        setState(() {
          _saving = false;
          _heavyDone = true;
        });
      } else {
        context.pushReplacementNamed('PeaceStreakPage');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save your check-in. Please try again.';
        });
      }
    }
  }

  Widget _goldButton(String label, VoidCallback? onTap) => SizedBox(
        width: double.infinity,
        height: 52,
        child: Material(
          color: onTap == null ? _gold.withOpacity(0.4) : _gold,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Center(
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _navy))
                  : Text(label,
                      style: const TextStyle(
                          color: _navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      );

  Widget _outlineButton(String label, IconData icon, VoidCallback onTap) =>
      SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, color: _gold, size: 20),
          label: Text(label,
              style: const TextStyle(
                  color: _gold, fontSize: 15, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: _gold, width: 1),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      );

  Widget _heavyCard() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _gold.withOpacity(0.7), width: 1),
                gradient: pdfamCardGradient),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Would it help to talk to someone?',
                    style: TextStyle(
                        color: Color(0xFFF5F1E6),
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                    'Your check-in is saved. Heavy days are part of loving someone. You do not have to carry this alone.',
                    style: TextStyle(color: _muted, fontSize: 14, height: 1.4)),
                const SizedBox(height: 16),
                _outlineButton('Call or text 988', Icons.phone_outlined, () {
                  launchUrl(Uri.parse('tel:988'),
                      mode: LaunchMode.externalApplication);
                }),
                const SizedBox(height: 10),
                _outlineButton('Request Help', Icons.health_and_safety_outlined,
                    () => context.pushNamed('CrisisRequestPage')),
                const SizedBox(height: 10),
                const Text(
                    'In an emergency call 911. The 988 Lifeline is free, private and open 24/7.',
                    style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _goldButton('Continue',
              () => context.pushReplacementNamed('PeaceStreakPage')),
        ],
      );

  @override
  Widget build(BuildContext context) {
    if (_heavyDone) {
      return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 32), child: _heavyCard());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const Text('How is your heart today?',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: _gold, fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          for (final m in _moods)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                button: true,
                selected: _mood == m.$1,
                label: m.$2,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _mood = m.$1),
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: _mood == m.$1
                                ? _gold
                                : Color(0xFFF5F1E6).withOpacity(0.10),
                            width: _mood == m.$1 ? 1.5 : 1),
                        gradient: pdfamCardGradient),
                    child: Row(children: [
                      Icon(m.$3, color: _gold, size: 22),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Text(m.$2,
                              style: const TextStyle(
                                  color: Color(0xFFF5F1E6),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500))),
                      if (_mood == m.$1)
                        const Icon(Icons.check_circle, color: _gold, size: 20),
                    ]),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          const Text('Optional', style: TextStyle(color: _muted, fontSize: 13)),
          const SizedBox(height: 6),
          TextField(
            controller: _note,
            maxLines: 4,
            maxLength: 1000,
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 15),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Write a private note',
              hintStyle: const TextStyle(color: _muted),
              filled: true,
              fillColor: _card,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      BorderSide(color: Color(0xFFF5F1E6).withOpacity(0.10))),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      BorderSide(color: Color(0xFFF5F1E6).withOpacity(0.10))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: _gold)),
            ),
          ),
          const SizedBox(height: 6),
          const Text('Only you can see your check-ins.',
              style: TextStyle(color: _muted, fontSize: 12)),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_error,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          _goldButton('Save Check-In', _mood.isEmpty ? null : _save),
        ],
      ),
    );
  }
}
