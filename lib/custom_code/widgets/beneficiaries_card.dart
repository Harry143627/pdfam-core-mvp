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

import '/custom_code/actions/demo_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// "My Beneficiaries / Legacy contacts": users/{uid}/beneficiaries.
class BeneficiariesCard extends StatefulWidget {
  const BeneficiariesCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<BeneficiariesCard> createState() => _BeneficiariesCardState();
}

class _BeneficiariesCardState extends State<BeneficiariesCard> {
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('beneficiaries');
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Future<void> _remove(DocumentSnapshot<Map<String, dynamic>> d) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this contact?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok == true) {
      try {
        await d.reference.delete();
      } catch (_) {}
    }
  }

  void _openAdd() {
    final theme = FlutterFlowTheme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.primaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _AddBeneficiarySheet(col: _col!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final col = _col;
    if (col == null) return const SizedBox.shrink();
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.primary.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('My beneficiaries',
                      style: _t(17, theme.primaryText, w: FontWeight.w600)),
                ),
                PdfamTapEffect(
                  onTap: _openAdd,
                  borderRadius: 12.0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add,
                            size: 16, color: theme.primaryBackground),
                        const SizedBox(width: 4),
                        Text('Add',
                            style: _t(13, theme.primaryBackground,
                                w: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
                'Choose the trusted people who should receive support for your family. Funds are released only after verification. Their details stay private.',
                style: _t(12, theme.secondaryText).copyWith(height: 1.4)),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: col.snapshots(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Text(
                      snap.connectionState == ConnectionState.waiting
                          ? ''
                          : 'No beneficiaries yet. Tap Add to choose someone you trust.',
                      style: _t(13, theme.secondaryText));
                }
                return Column(
                  children: [
                    for (final d in docs)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: theme.tertiary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.favorite_border,
                                color: theme.primary, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      ((d.data()['name'] ?? '')
                                                  .toString()
                                                  .isNotEmpty
                                              ? d.data()['name']
                                              : d.data()['handle'])
                                          .toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(14, theme.primaryText,
                                          w: FontWeight.w600)),
                                  Text(
                                      [
                                        if ((d.data()['handle'] ?? '')
                                            .toString()
                                            .isNotEmpty)
                                          d.data()['handle'].toString(),
                                        if ((d.data()['relationship'] ?? '')
                                            .toString()
                                            .isNotEmpty)
                                          d.data()['relationship'].toString(),
                                      ].join(' · '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(12, theme.secondaryText)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove',
                              onPressed: () => _remove(d),
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent, size: 20),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AddBeneficiarySheet extends StatefulWidget {
  const _AddBeneficiarySheet({required this.col});

  final CollectionReference<Map<String, dynamic>> col;

  @override
  State<_AddBeneficiarySheet> createState() => _AddBeneficiarySheetState();
}

class _AddBeneficiarySheetState extends State<_AddBeneficiarySheet> {
  final TextEditingController _handle = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _rel = TextEditingController();
  bool _busy = false;
  String _msg = '';
  String _foundUid = '';
  String _foundHandle = '';

  @override
  void dispose() {
    _handle.dispose();
    _name.dispose();
    _rel.dispose();
    super.dispose();
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Future<void> _lookup() async {
    final h =
        _handle.text.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();
    if (h.isEmpty) return;
    setState(() {
      _busy = true;
      _msg = '';
      _foundUid = '';
    });
    try {
      final snap = await FirebaseFirestore.instance
          .collection('publicProfiles')
          .where('handle', whereIn: [h, '@$h'])
          .limit(1)
          .get();
      if (snap.docs.isEmpty) {
        setState(() => _msg =
            'No member with that @handle. You can still save a name instead.');
      } else {
        setState(() {
          _foundUid = snap.docs.first.id;
          _foundHandle = '@$h';
          _msg = 'Found $_foundHandle';
        });
      }
    } catch (_) {
      setState(() => _msg = 'Could not search right now.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final name = _name.text.trim();
    final h =
        _handle.text.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();
    if (name.isEmpty && h.isEmpty) {
      setState(() => _msg = 'Enter an @handle or a name.');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.col.add(<String, dynamic>{
        'handle': h.isEmpty ? '' : '@$h',
        'recipient_uid': _foundUid,
        'name': name,
        'relationship': _rel.text.trim(),
        'created_at': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _msg = 'Could not save right now. Please try again.';
        });
      }
    }
  }

  InputDecoration _dec(FlutterFlowTheme theme, String hint) => InputDecoration(
        hintText: hint,
        hintStyle: _t(14, theme.secondaryText),
        filled: true,
        fillColor: theme.secondaryBackground,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.primary),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add a beneficiary',
                style: _t(20, theme.primaryText, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Look up a member by @handle, or just enter a name.',
                style: _t(12, theme.secondaryText)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _handle,
                    autocorrect: false,
                    style: _t(14, Colors.white),
                    cursorColor: theme.primary,
                    decoration: _dec(theme, '@handle'),
                  ),
                ),
                const SizedBox(width: 10),
                PdfamTapEffect(
                  onTap: _busy ? null : _lookup,
                  borderRadius: 12.0,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: theme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text('Find',
                        style: _t(14, theme.primaryBackground,
                            w: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            if (_msg.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_msg, style: _t(12, theme.secondaryText)),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              style: _t(14, Colors.white),
              cursorColor: theme.primary,
              decoration: _dec(theme, 'Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _rel,
              style: _t(14, Colors.white),
              cursorColor: theme.primary,
              decoration: _dec(theme, 'Relationship (e.g. Sister)'),
            ),
            const SizedBox(height: 16),
            PdfamTapEffect(
              onTap: _busy ? null : _save,
              borderRadius: 14.0,
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: theme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: _busy
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: theme.primaryBackground))
                    : Text('Save',
                        style: _t(15, theme.primaryBackground,
                            w: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
