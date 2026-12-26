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

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';

/// Demo-only Legacy Fund balance streamed from pitchDemo/{uid}, with an
/// animated count-up whenever it changes. Renders nothing for real users.
class PitchBalanceCard extends StatefulWidget {
  const PitchBalanceCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<PitchBalanceCard> createState() => _PitchBalanceCardState();
}

class _PitchBalanceCardState extends State<PitchBalanceCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  bool _pitch = false;
  bool _error = false;
  int? _to;
  int _from = 0;
  String _label = 'Legacy Fund Balance';

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _c.addListener(() {
      if (mounted) setState(() {});
    });
    _start();
  }

  Future<void> _start() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    if (!await pitchIsDemoAccount()) return;
    if (!mounted) return;
    setState(() => _pitch = true);
    _sub = FirebaseFirestore.instance
        .collection('pitchDemo')
        .doc(uid)
        .snapshots()
        .listen((s) {
      final raw = s.data()?['balance_cents'];
      if (raw is! num) return;
      final v = raw.round();
      final lbl = s.data()?['label'];
      if (!mounted) return;
      setState(() {
        _error = false;
        if (lbl is String && lbl.isNotEmpty) _label = lbl;
        if (_to == null) {
          _from = v;
          _to = v;
        } else if (v != _to) {
          _from = _shown();
          _to = v;
          _c.forward(from: 0);
        }
      });
    }, onError: (_) {
      if (mounted) setState(() => _error = true);
    });
  }

  int _shown() {
    final to = _to ?? 0;
    final t = Curves.easeOutCubic.transform(_c.value);
    return (_from + (to - _from) * t).round();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_pitch) return const SizedBox.shrink();
    final theme = FlutterFlowTheme.of(context);
    final email =
        (FirebaseAuth.instance.currentUser?.email ?? '').toLowerCase();
    final legacy = kPitchBeneficiaryOf[email];
    final animating = _c.isAnimating;
    final amount = _to == null ? '—' : pitchMoney(_shown());
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kPitchGold.withOpacity(0.7), width: 1.2),
          boxShadow: [
            BoxShadow(
                color: kPitchGold.withOpacity(animating ? 0.45 : 0.12),
                blurRadius: animating ? 28 : 14),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.savings_outlined, color: kPitchGold, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_label,
                      style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: kPitchGold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              amount,
              maxLines: 1,
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFF5F1E6)),
            ),
            if (_error)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Balance unavailable',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: theme.secondaryText)),
              ),
            if (legacy != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.favorite, color: kPitchGold, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Legacy of $legacy',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                color: theme.secondaryText))),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
