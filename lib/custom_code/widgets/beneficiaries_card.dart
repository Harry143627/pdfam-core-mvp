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

import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import '/custom_code/widgets/sample_kit.dart';

import '/custom_code/actions/demo_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// "My Beneficiaries / Legacy contacts": users/{uid}/beneficiaries.
class BeneficiariesCard extends StatefulWidget {
  const BeneficiariesCard({super.key, this.width, this.height});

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
        fontFamily: 'Inter',
        fontSize: size,
        color: color,
        fontWeight: w,
      );

  Future<void> _remove(DocumentSnapshot<Map<String, dynamic>> d) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: const Text('Remove this contact?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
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
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: _AddBeneficiarySheet(col: _col!),
      ),
    );
  }

  Widget portrait(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final uid = (d['recipient_uid'] ?? '').toString();
    final name = (d['name'] ?? '').toString().trim();
    final display = name.isEmpty ? (d['handle'] ?? '').toString() : name;
    final initials = display
        .replaceAll('@', '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first)
        .join()
        .toUpperCase();
    return SizedBox(
      width: 86,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          backgroundColor: const Color(0xFF0C224A),
          builder: (ctx) => SafeArea(
            child: ListTile(
              title: Text(display),
              subtitle: Text(
                [
                  d['handle'],
                  d['relationship'],
                ].where((v) => v != null && v != '').join(' · '),
              ),
              trailing: IconButton(
                tooltip: 'Remove',
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _remove(doc);
                },
              ),
            ),
          ),
        ),
        child: Column(
          children: [
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: uid.isEmpty
                  ? null
                  : FirebaseFirestore.instance
                      .collection('publicProfiles')
                      .doc(uid)
                      .snapshots(),
              builder: (ctx, s) {
                final photo =
                    (s.data?.data()?['photo_url'] ?? d['photo_url'] ?? '')
                        .toString();
                return CircleAvatar(
                  radius: 31,
                  backgroundColor: const Color(0xFF1C3A70),
                  foregroundImage: photo.isEmpty ? null : NetworkImage(photo),
                  child: Text(
                    initials.isEmpty ? '?' : initials,
                    style: _t(18, const Color(0xFFD4AF37), w: FontWeight.bold),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              display,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: _t(13, Color(0xFFF5F1E6)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sampleBeneficiary() => PdfamSamplesOn(
        builder: (context, show) =>
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _col!.snapshots(),
          builder: (context, s) {
            if (!s.hasData) return const SizedBox.shrink();
            PdfamSampleStore.real('beneficiary', s.data!.docs.isNotEmpty);
            if (s.data!.docs.isNotEmpty || !show('beneficiary')) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    pdfamSampleHeading('My Beneficiaries (Sample)'),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: pdfamSampleBox(),
                      child: Column(children: [
                        pdfamSampleBar('beneficiary', replace: _openAdd),
                        const SizedBox(height: 10),
                        const Row(children: [
                          CircleAvatar(
                              radius: 24,
                              backgroundColor: Color(0xFFD4AF37),
                              child: Text('M',
                                  style: TextStyle(
                                      color: Color(0xFF060E1F),
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800))),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Maya (Daughter)',
                                      style: TextStyle(
                                          color: Color(0xFFF5F1E6),
                                          fontWeight: FontWeight.w700)),
                                  SizedBox(height: 3),
                                  Text(
                                      'Primary Beneficiary \u00b7 100% Payout Allocation',
                                      style: TextStyle(
                                          color: Color(0xFFB9C2D6),
                                          fontSize: 12)),
                                ]),
                          ),
                        ]),
                      ]),
                    ),
                  ]),
            );
          },
        ),
      );

  Widget _shop(String key, String file, String name) {
    void open() => context.pushNamed('PartnerDirectoryPage');
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        clipBehavior: Clip.antiAlias,
        decoration: pdfamSampleBox(),
        child: Column(children: [
          SizedBox(
            height: 110,
            child: Stack(fit: StackFit.expand, children: [
              GestureDetector(
                  onTap: open,
                  child:
                      Image.network(pdfamSampleUrl(file), fit: BoxFit.cover)),
              Positioned(left: 6, top: 6, child: pdfamSamplePill('Sample')),
              Positioned(
                  right: 4,
                  bottom: 4,
                  child: Row(children: [
                    pdfamSampleAction(Icons.swap_horiz, 'Replace', open,
                        iconOnly: true),
                    pdfamSampleAction(Icons.delete_outline, 'Delete',
                        () => PdfamSampleStore.dismiss(key),
                        iconOnly: true),
                  ])),
            ]),
          ),
          GestureDetector(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style:
                      const TextStyle(color: Color(0xFFF5F1E6), fontSize: 12)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _sampleShops() => PdfamSamplesOn(builder: (context, show) {
        final shops = [
          if (show('shop_catering'))
            _shop('shop_catering', 'sample_shop_catering.jpg',
                "Sample: Sister's Kitchen Catering"),
          if (show('shop_flowers'))
            _shop('shop_flowers', 'sample_shop_flowers.jpg',
                'Sample: Blossoms & Blessings'),
        ];
        if (shops.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            pdfamSampleHeading('Local & Shop Partners (Sample)'),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ...shops,
              if (shops.length == 1) const Spacer(),
            ]),
          ]),
        );
      });

  @override
  Widget build(BuildContext context) {
    if (_col == null) return const SizedBox.shrink();
    return Column(children: [
      _sampleBeneficiary(),
      PdfamSamplesOn(
        builder: (context, show) =>
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _col!.snapshots(),
          builder: (context, s) =>
              !s.hasData || (s.data!.docs.isEmpty && show('beneficiary'))
                  ? const SizedBox.shrink()
                  : _mine(context),
        ),
      ),
      _sampleShops(),
    ]);
  }

  Widget _mine(BuildContext context) {
    final theme = FlutterFlowTheme.of(context), col = _col;
    if (col == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.primary.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Beneficiaries',
            style: _t(18, Color(0xFFF5F1E6), w: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: col.snapshots(),
            builder: (ctx, s) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: _openAdd,
                    child: SizedBox(
                      width: 74,
                      child: Column(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.primaryBackground,
                              border: Border.all(color: theme.primary),
                            ),
                            child:
                                Icon(Icons.add, size: 26, color: theme.primary),
                          ),
                          const SizedBox(height: 6),
                          Text('+ Add', style: _t(14, theme.primary)),
                        ],
                      ),
                    ),
                  ),
                  if (s.hasData)
                    for (final doc in s.data!.docs) portrait(doc),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Choose the trusted people who should receive support for your family. Funds are released only after verification. Their details stay private.',
            style: _t(12, theme.secondaryText).copyWith(height: 1.4),
          ),
        ],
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
        fontFamily: 'Inter',
        fontSize: size,
        color: color,
        fontWeight: w,
      );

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
        setState(
          () => _msg =
              'No member with that @handle. You can still save a name instead.',
        );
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
          borderSide: BorderSide(color: Color(0xFFF5F1E6).withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Color(0xFFF5F1E6).withOpacity(0.1)),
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Add a beneficiary',
                    style: _t(20, theme.primaryText, w: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: theme.secondaryText),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Look up a member by @handle, or just enter a name.',
              style: _t(12, theme.secondaryText),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _handle,
                    autocorrect: false,
                    style: _t(14, Color(0xFFF5F1E6)),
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
                    child: Text(
                      'Find',
                      style: _t(
                        14,
                        theme.primaryBackground,
                        w: FontWeight.w700,
                      ),
                    ),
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
              style: _t(14, Color(0xFFF5F1E6)),
              cursorColor: theme.primary,
              decoration: _dec(theme, 'Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _rel,
              style: _t(14, Color(0xFFF5F1E6)),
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
                          strokeWidth: 2.4,
                          color: theme.primaryBackground,
                        ),
                      )
                    : Text(
                        'Save',
                        style: _t(
                          15,
                          theme.primaryBackground,
                          w: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Navy dialog with a thin gold border, matching the rest of the app.
class _PdfamAlert extends StatelessWidget {
  const _PdfamAlert(
      {this.title,
      this.content,
      this.actions,
      this.backgroundColor,
      this.shape});
  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final ShapeBorder? shape;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    return Theme(
      data: Theme.of(context).copyWith(
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: gold)),
      ),
      child: PdfamDialog(
        backgroundColor: backgroundColor ?? const Color(0xFF0C224A),
        surfaceTintColor: Colors.transparent,
        shape: shape ??
            RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: gold.withOpacity(0.5))),
        titleTextStyle: const TextStyle(
            color: Color(0xFFF5F1E6),
            fontSize: 18,
            fontWeight: FontWeight.w700),
        contentTextStyle:
            const TextStyle(color: Color(0xB3F5F1E6), fontSize: 14),
        title: title,
        content: content,
        actions: actions,
      ),
    );
  }
}
