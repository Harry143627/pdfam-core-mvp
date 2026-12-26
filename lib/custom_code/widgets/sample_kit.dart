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
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

/// Photo and audio files used only by the owner's sample content.
String pdfamSampleUrl(String file) =>
    'https://pdfam-e9erit.web.app/samples/$file';

/// Which samples this member has dismissed. Null until loaded, so nothing flashes.
class PdfamSampleStore {
  static final ValueNotifier<Set<String>?> gone =
      ValueNotifier<Set<String>?>(null);
  static String _uid = '';
  static bool _loading = false;
  static final Set<String> _pending = {};
  static const _legacy = ['cards', 'reels', 'photos'];

  static String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';

  static Future<void> load({bool force = false}) async {
    final me = _me;
    if (me.isEmpty) return;
    if (me != _uid) {
      _uid = me;
      _pending.clear();
      _loading = false;
      Future.microtask(() => gone.value = null);
    } else if (_loading || (!force && gone.value != null)) {
      return;
    }
    _loading = true;
    try {
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('getSampleState')
          .call();
      final s = await FirebaseFirestore.instance
          .collection('profileSettings')
          .doc(me)
          .get();
      final old = s.data()?['hideSamples'];
      if (me != _me) return;
      gone.value = {
        for (final k in (r.data['dismissed'] as List)) k.toString(),
        if (old is Map)
          for (final k in _legacy)
            if (old[k] == true) k,
        ..._pending,
      };
    } catch (_) {
    } finally {
      _loading = false;
    }
  }

  /// Removes a sample for good.
  static Future<void> dismiss(String key) async {
    final me = _me;
    if (me.isEmpty || !_pending.add(key)) return;
    final now = gone.value;
    if (now != null) gone.value = {...now, key};
    try {
      if (_legacy.contains(key)) {
        await FirebaseFirestore.instance
            .collection('profileSettings')
            .doc(me)
            .set({
          'hideSamples': {key: true}
        }, SetOptions(merge: true));
      } else {
        await FirebaseFunctions.instanceFor(region: 'us-central1')
            .httpsCallable('dismissSample')
            .call({'section': key});
      }
    } catch (_) {
      _pending.remove(key);
    }
  }

  /// Call once a section's real items are known. One real item retires the sample.
  static void real(String key, bool has) {
    if (has && !(gone.value?.contains(key) ?? false)) {
      Future.microtask(() => dismiss(key));
    }
  }
}

/// Rebuilds with a `show(key)` test for the signed-in member's samples.
class PdfamSamplesOn extends StatefulWidget {
  const PdfamSamplesOn({super.key, required this.builder});
  final Widget Function(BuildContext context, bool Function(String) show)
      builder;
  @override
  State<PdfamSamplesOn> createState() => _SamplesOnState();
}

class _SamplesOnState extends State<PdfamSamplesOn> {
  @override
  void initState() {
    super.initState();
    PdfamSampleStore.load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>?>(
        valueListenable: PdfamSampleStore.gone,
        builder: (context, gone, _) => widget.builder(
            context, (key) => gone != null && !gone.contains(key)),
      );
}

Widget pdfamSamplePill([String text = 'Sample · Only visible to you']) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration:
          BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(8)),
      child: Text(text,
          style: const TextStyle(
              fontFamily: 'Inter',
              color: _navy,
              fontSize: 10.5,
              fontWeight: FontWeight.w700)),
    );

/// A small "Replace" or "Delete" chip that sits on a sample card.
Widget pdfamSampleAction(IconData icon, String label, VoidCallback onTap,
        {bool iconOnly = false}) =>
    Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(left: 6),
          padding: EdgeInsets.symmetric(
              horizontal: iconOnly ? 6 : 8, vertical: iconOnly ? 6 : 5),
          decoration: BoxDecoration(
              color: _navy.withOpacity(0.82),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _gold.withOpacity(0.4))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: _gold, size: 14),
            if (!iconOnly) ...[
              const SizedBox(width: 4),
              Text(label,
                  style: const TextStyle(
                      fontFamily: 'Inter', color: _gold, fontSize: 11)),
            ],
          ]),
        ),
      ),
    );

/// Pill on the left, Replace and Delete on the right.
Widget pdfamSampleBar(String keyName,
        {VoidCallback? replace, bool delete = true}) =>
    Row(children: [
      Expanded(
          child: Align(
              alignment: Alignment.centerLeft,
              child:
                  FittedBox(fit: BoxFit.scaleDown, child: pdfamSamplePill()))),
      if (replace != null)
        pdfamSampleAction(Icons.swap_horiz, 'Replace', replace),
      if (delete)
        pdfamSampleAction(Icons.delete_outline, 'Delete',
            () => PdfamSampleStore.dismiss(keyName)),
    ]);

BoxDecoration pdfamSampleBox() => BoxDecoration(
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _gold.withOpacity(0.6)),
    gradient: pdfamCardGradient);

/// A wide sample photo with the pill and actions laid over it.
Widget pdfamSamplePhoto(String file, String keyName,
        {VoidCallback? replace, double aspect = 16 / 9}) =>
    AspectRatio(
      aspectRatio: aspect,
      child: Stack(fit: StackFit.expand, children: [
        Image.network(pdfamSampleUrl(file),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const ColoredBox(color: _navy)),
        Positioned(
            left: 8,
            right: 8,
            top: 8,
            child: pdfamSampleBar(keyName, replace: replace)),
      ]),
    );

Future<void> pdfamSampleInfo(BuildContext context, String title, String text) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: _gold, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFF5F1E6), height: 1.45)),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _gold, foregroundColor: _navy),
                  child: const Text('Got it')),
            ),
          ]),
        ),
      ),
    );

/// Full-screen story view of a sample reel photo.
Future<void> pdfamSampleViewer(BuildContext context, String file,
        String keyName, VoidCallback replace) =>
    Navigator.of(context, rootNavigator: true)
        .push<void>(MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (ctx) => Scaffold(
                  backgroundColor: Colors.black,
                  body: SafeArea(
                    child: Column(children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: LinearProgressIndicator(
                            value: 1, color: _gold, minHeight: 3),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          pdfamSamplePill(),
                          const Spacer(),
                          IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close, color: _gold)),
                        ]),
                      ),
                      Expanded(
                          child: Image.network(pdfamSampleUrl(file),
                              width: double.infinity, fit: BoxFit.contain)),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              pdfamSampleAction(Icons.swap_horiz, 'Replace',
                                  () {
                                Navigator.pop(ctx);
                                replace();
                              }),
                              pdfamSampleAction(Icons.delete_outline, 'Delete',
                                  () {
                                PdfamSampleStore.dismiss(keyName);
                                Navigator.pop(ctx);
                              }),
                            ]),
                      ),
                    ]),
                  ),
                )));

/// Gold serif screen title, as on the client's sheets.
Widget pdfamTitle(String text, [double size = 24]) => Text(text,
    style: GoogleFonts.playfairDisplay(
        fontSize: size, color: _gold, fontWeight: FontWeight.w600));

Widget pdfamSampleHeading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text,
          style: const TextStyle(
              color: Color(0xFFF5F1E6),
              fontSize: 16,
              fontWeight: FontWeight.w700)),
    );

/// Three story reels, one Pass-It-On keepsake, or one pending tribute.
class PdfamSampleSet extends StatelessWidget {
  const PdfamSampleSet(
      {super.key,
      required this.kind,
      required this.keyName,
      required this.replace,
      this.heading = true});

  /// 'reels', 'cards' or 'tributes'.
  final String kind, keyName;
  final VoidCallback replace;
  final bool heading;

  Widget _reel(BuildContext context, int n) => Container(
        width: 104,
        height: 146,
        margin: const EdgeInsets.only(right: 10),
        clipBehavior: Clip.antiAlias,
        decoration: pdfamSampleBox(),
        child: Stack(fit: StackFit.expand, children: [
          GestureDetector(
            onTap: () => pdfamSampleViewer(
                context, 'sample_reel_$n.jpg', keyName, replace),
            child: Image.network(pdfamSampleUrl('sample_reel_$n.jpg'),
                fit: BoxFit.cover),
          ),
          Positioned(left: 6, top: 6, child: pdfamSamplePill('Sample')),
          Positioned(
              right: 4,
              bottom: 4,
              child: Row(children: [
                pdfamSampleAction(Icons.swap_horiz, 'Replace', replace,
                    iconOnly: true),
                pdfamSampleAction(Icons.delete_outline, 'Delete',
                    () => PdfamSampleStore.dismiss(keyName),
                    iconOnly: true),
              ])),
        ]),
      );

  @override
  Widget build(BuildContext context) => PdfamSamplesOn(builder: (ctx, show) {
        if (!show(keyName)) return const SizedBox.shrink();
        final Widget body = switch (kind) {
          'reels' => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var n = 1; n <= 3; n++) _reel(ctx, n),
              ]),
            ),
          'cards' => Container(
              clipBehavior: Clip.antiAlias,
              decoration: pdfamSampleBox(),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    pdfamSamplePhoto('sample_passiton_album.jpg', keyName,
                        replace: replace),
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                          "Pass-it-on: Grandma's sweet potato pie recipe and stories",
                          style: TextStyle(
                              color: Color(0xFFF5F1E6), fontSize: 13.5)),
                    ),
                  ]),
            ),
          _ => Container(
              padding: const EdgeInsets.all(12),
              decoration: pdfamSampleBox(),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    pdfamSamplePill(),
                    const SizedBox(height: 10),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                                pdfamSampleUrl('sample_chat_family.jpg'),
                                width: 68,
                                height: 68,
                                fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                      "Visitor tribute from Uncle Marcus: 'Always had a smile for everyone'",
                                      style: TextStyle(
                                          color: Color(0xFFF5F1E6),
                                          fontSize: 13,
                                          height: 1.35)),
                                  const SizedBox(height: 8),
                                  Row(children: [
                                    for (final (label, fill) in const [
                                      ('Approve', Color(0xFF2E7D4F)),
                                      ('Dismiss', Colors.transparent)
                                    ])
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8),
                                        child: GestureDetector(
                                          onTap: () =>
                                              PdfamSampleStore.dismiss(keyName),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 6),
                                            decoration: BoxDecoration(
                                                color: fill,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                    color: _gold
                                                        .withOpacity(0.5))),
                                            child: Text(label,
                                                style: const TextStyle(
                                                    color: Color(0xFFF5F1E6),
                                                    fontSize: 12)),
                                          ),
                                        ),
                                      ),
                                  ]),
                                ]),
                          ),
                        ]),
                  ]),
            ),
        };
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (heading)
              pdfamSampleHeading(switch (kind) {
                'reels' => 'Story Reels',
                'cards' => 'Pass-It-On Keepsake',
                _ => 'Pending Tributes (1 Sample)',
              }),
            body,
          ]),
        );
      });
}

/// "Preview" strip shown at the top of a page while any of its samples remain.
class PdfamSampleBanner extends StatelessWidget {
  const PdfamSampleBanner({super.key, required this.keys});
  final List<String> keys;
  @override
  Widget build(BuildContext context) => PdfamSamplesOn(
        builder: (context, show) => keys.any(show)
            ? Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                    color: _gold, borderRadius: BorderRadius.circular(8)),
                child: const Text(
                    'Preview: Sample items are only visible to you',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: _navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              )
            : const SizedBox.shrink(),
      );
}

/// Library entry (the helpers above are what the screens use).
class SampleKit extends StatelessWidget {
  const SampleKit({super.key, this.width, this.height});
  final double? width, height;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// True for a reminder dated in the future (it shows once that time arrives).
bool pdfamNotYet(Map<String, dynamic> n) {
  final at = n['show_at'];
  return at != null && at.toDate().isAfter(DateTime.now());
}

/// The one PDFAM card fill: royal blue glass with a faint top highlight.
const pdfamCardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1B3158), Color(0xFF0C224A), Color(0xFF0C224A)],
    stops: [0, 0.08, 1]);
