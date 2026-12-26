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

import '/custom_code/widgets/chat_center.dart'
    show PdfamThreadScreen, PdfamMessagesScreen;
import '/custom_code/widgets/sample_kit.dart';

import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '/custom_code/widgets/private_love_flow.dart';
import '/custom_code/widgets/get_paid_card.dart';

const Color _gold = Color(0xFFD4AF37);
const Color _softGold = Color(0xFFE8C96A);
const Color _navy = Color(0xFF060E1F);
const Color _card = Color(0xFF0C224A);
const Color _muted = Color(0xFFB9C2D6);

Future<Map<String, dynamic>> _fn(String name,
    [Map<String, dynamic> data = const {}]) async {
  final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
      .httpsCallable(name)
      .call(data);
  return Map<String, dynamic>.from(r.data as Map);
}

List<Map<String, dynamic>> _maps(dynamic v) => [
      for (final e in (v as List? ?? const []))
        Map<String, dynamic>.from(e as Map)
    ];

String _err(Object e) => e is FirebaseFunctionsException
    ? (e.message ?? 'Please try again.')
    : 'Something went wrong. Please try again.';

void _say(BuildContext context, String m) {
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(m)));
}

Future<void> _push(BuildContext context, Widget w) =>
    Navigator.of(context, rootNavigator: true)
        .push<void>(MaterialPageRoute<void>(builder: (_) => w));

String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';

/// Upload into the member's own users/{uid}/ folder. Returns (path, url).
Future<(String, String)> _upload(
    String folder, Uint8List bytes, String ext) async {
  final path =
      'users/$_me/$folder/${DateTime.now().millisecondsSinceEpoch}.$ext';
  final ref = FirebaseStorage.instance.ref(path);
  final type = ext == 'pdf'
      ? 'application/pdf'
      : ext == 'mp4'
          ? 'video/mp4'
          : ext == 'mov'
              ? 'video/quicktime'
              : (ext == 'png' ? 'image/png' : 'image/jpeg');
  await ref.putData(bytes, SettableMetadata(contentType: type));
  return (path, await ref.getDownloadURL());
}

Future<Uint8List?> _pickPhoto() async {
  final x = await ImagePicker()
      .pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 82);
  return x?.readAsBytes();
}

Future<void> pdfamOpenMemorial(BuildContext context, String memorialId) =>
    _push(context, PdfamMemorialScreen(memorialId: memorialId));

/// Opens the memorial page behind an @handle. False when there is none.
Future<bool> pdfamOpenMemorialByHandle(
    BuildContext context, String handle) async {
  try {
    final r = await _fn('getMemorialPage', {'handle': handle});
    if (r['found'] != true || !context.mounted) return false;
    await pdfamOpenMemorial(context, r['memorialId'].toString());
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> pdfamOpenMemorialChoice(BuildContext context) =>
    _push(context, const PdfamMemorialChoiceScreen());

TextStyle _serif(double s, [Color c = const Color(0xFFF5F1E6)]) =>
    GoogleFonts.lora(fontSize: s, color: c, fontWeight: FontWeight.w600);

BoxDecoration _box([double a = 0.35]) => BoxDecoration(
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _gold.withOpacity(a)),
    gradient: pdfamCardGradient);

InputDecoration _field(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0x99F5F1E6)),
      filled: true,
      fillColor: _card,
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _gold.withOpacity(0.35))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _gold)),
    );

Widget _goldButton(String label, VoidCallback? onTap) => SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: _navy,
            disabledBackgroundColor: _gold.withOpacity(0.35),
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                maxLines: 1,
                style: const TextStyle(fontWeight: FontWeight.w700))),
      ),
    );

Widget _outline(String label, VoidCallback? onTap, [IconData? icon]) =>
    SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
            foregroundColor: _gold,
            padding: const EdgeInsets.symmetric(vertical: 14),
            side: BorderSide(color: _gold.withOpacity(0.5)),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        icon: Icon(icon ?? Icons.add, size: 18),
        label: Text(label),
      ),
    );

PreferredSizeWidget _bar(String title) => AppBar(
      backgroundColor: _navy,
      surfaceTintColor: _navy,
      iconTheme: const IconThemeData(color: _gold),
      elevation: 0,
      title: Text(title,
          style: const TextStyle(
              color: Color(0xFFF5F1E6),
              fontSize: 18,
              fontWeight: FontWeight.w700)),
    );

Widget _screen(String title, List<Widget> children) => Scaffold(
      backgroundColor: _navy,
      appBar: _bar(title),
      body: SafeArea(
          child:
              ListView(padding: const EdgeInsets.all(16), children: children)),
    );

Future<void> _sheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: _navy,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border.all(color: _gold.withOpacity(0.6))),
          child:
              SafeArea(top: false, child: SingleChildScrollView(child: child)),
        ),
      ),
    );

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];
String _date(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? '' : '${_months[d.month - 1]} ${d.day}, ${d.year}';
}

/// My memorial pages (tap to manage) plus "Create a Memorial Page".
/// Used on Profile, Protect and as the Profile Studio page switcher.
class MemorialCenter extends StatefulWidget {
  const MemorialCenter({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<MemorialCenter> createState() => _MemorialCenterState();
}

class _MemorialCenterState extends State<MemorialCenter> {
  List<Map<String, dynamic>> mine = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _fn('listMyMemorials');
      if (mounted) setState(() => mine = _maps(r['memorials']));
    } catch (_) {}
  }

  Widget _row(IconData icon, String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: _box(),
          child: Row(children: [
            Icon(icon, color: _gold, size: 20),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        color: Color(0xFFF5F1E6), fontSize: 14))),
            const Icon(Icons.chevron_right, color: _muted, size: 20),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final m in mine)
              _row(Icons.local_florist_outlined, 'Memorial: ${m['name']}',
                  () async {
                await pdfamOpenMemorial(context, m['memorialId'].toString());
                _load();
              }),
            _row(Icons.add_circle_outline, 'Create a Memorial Page', () async {
              await pdfamOpenMemorialChoice(context);
              _load();
            }),
          ]);
}

class PdfamMemorialChoiceScreen extends StatelessWidget {
  const PdfamMemorialChoiceScreen({super.key});

  Widget _choice(
          IconData icon, String title, String text, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: _box(0.5),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: _gold, size: 30),
            const SizedBox(height: 12),
            Text(title, style: _serif(19)),
            const SizedBox(height: 6),
            Text(text,
                style: const TextStyle(
                    color: _muted, fontSize: 13.5, height: 1.4)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => _screen('', [
        Text('Who is this page for?', style: _serif(26)),
        const SizedBox(height: 8),
        const Text(
            'Take your time. Your account always stays in your own name.',
            style: TextStyle(color: _muted, fontSize: 14)),
        const SizedBox(height: 24),
        _choice(Icons.person_outline, 'Set up my own page',
            'Share your story, moments and the people you hold close.', () {
          final router = GoRouter.of(context);
          Navigator.pop(context);
          router.pushNamed('ProfileStudioPage');
        }),
        _choice(Icons.local_florist_outlined, 'Honor a Loved One Who Passed',
            'Create a memorial page that you look after for your family.', () {
          Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
              builder: (_) => const PdfamMemorialFormScreen()));
        }),
      ]);
}

/// Create (memorialId null) or edit the details of a memorial page.
class PdfamMemorialFormScreen extends StatefulWidget {
  const PdfamMemorialFormScreen({super.key, this.page});
  final Map<String, dynamic>? page;

  @override
  State<PdfamMemorialFormScreen> createState() => _FormState2();
}

class _FormState2 extends State<PdfamMemorialFormScreen> {
  final name = TextEditingController(),
      story = TextEditingController(),
      relation = TextEditingController(),
      handle = TextEditingController();
  String birth = '', passed = '', photo = '', error = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.page;
    if (p != null) {
      name.text = (p['name'] ?? '').toString();
      story.text = (p['story'] ?? '').toString();
      relation.text = (p['relationship'] ?? '').toString();
      birth = (p['birthDate'] ?? '').toString();
      passed = (p['passDate'] ?? '').toString();
      photo = (p['photoUrl'] ?? '').toString();
    }
  }

  @override
  void dispose() {
    name.dispose();
    story.dispose();
    relation.dispose();
    handle.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    final bytes = await _pickPhoto();
    if (bytes == null) return;
    setState(() => busy = true);
    try {
      final (_, url) = await _upload('memorial', bytes, 'jpg');
      if (mounted) setState(() => photo = url);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not upload the photo.');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _dateField(String label, String value, void Function(String) set) =>
      GestureDetector(
        onTap: () async {
          final d = await showDatePicker(
              context: context,
              initialDate: DateTime.tryParse(value) ?? DateTime(1960),
              firstDate: DateTime(1880),
              lastDate: DateTime.now(),
              initialEntryMode: DatePickerEntryMode.input);
          if (d != null && mounted) {
            setState(() => set(d.toIso8601String().substring(0, 10)));
          }
        },
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: _box(),
          child: Text(value.isEmpty ? label : '$label: ${_date(value)}',
              style: TextStyle(
                  color:
                      value.isEmpty ? Color(0x99F5F1E6) : Color(0xFFF5F1E6))),
        ),
      );

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final data = <String, dynamic>{
        'name': name.text.trim(),
        'photoUrl': photo,
        'birthDate': birth,
        'passDate': passed,
        'story': story.text.trim(),
        'relationship': relation.text.trim(),
      };
      if (widget.page != null) {
        await _fn('updateMemorialPage',
            {...data, 'memorialId': widget.page!['memorialId']});
        if (mounted) Navigator.pop(context);
        return;
      }
      final r = await _fn(
          'createMemorialPage', {...data, 'handle': handle.text.trim()});
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => PdfamVerificationScreen(
              memorialId: r['memorialId'].toString(), openPageAfter: true)));
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = _err(e);
        });
      }
    }
  }

  Widget _text(TextEditingController c, String hint,
          {int lines = 1, int? max}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
            controller: c,
            maxLines: lines,
            maxLength: max,
            style: const TextStyle(color: Color(0xFFF5F1E6)),
            decoration: _field(hint)),
      );

  @override
  Widget build(BuildContext context) =>
      _screen(widget.page == null ? 'Memorial page' : 'Edit details', [
        if (widget.page == null) ...[
          Text('Honor someone you love', style: _serif(23)),
          const SizedBox(height: 16),
        ],
        Center(
          child: GestureDetector(
            onTap: busy ? null : _photo,
            child: CircleAvatar(
                radius: 46,
                backgroundColor: _card,
                backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
                child: photo.isEmpty
                    ? const Icon(Icons.add_a_photo_outlined, color: _gold)
                    : null),
          ),
        ),
        const SizedBox(height: 16),
        _text(name, 'Their full name', max: 80),
        _dateField('Birth date', birth, (v) => birth = v),
        _dateField('Date of passing', passed, (v) => passed = v),
        _text(relation, 'Your relationship, e.g. daughter', max: 60),
        _text(story, 'A short life story', lines: 5, max: 2000),
        if (widget.page == null) _text(handle, 'Memorial @handle', max: 20),
        if (error.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child:
                  Text(error, style: const TextStyle(color: Colors.redAccent))),
        _goldButton(
            busy ? 'Please wait' : (widget.page == null ? 'Continue' : 'Save'),
            busy ? null : _save),
      ]);
}

/// Two ways to confirm: the funeral home fast-track, or uploading documents.
class PdfamVerificationScreen extends StatefulWidget {
  const PdfamVerificationScreen(
      {super.key, required this.memorialId, this.openPageAfter = false});
  final String memorialId;
  final bool openPageAfter;

  @override
  State<PdfamVerificationScreen> createState() => _VerifyState();
}

class _VerifyState extends State<PdfamVerificationScreen> {
  String mode = '', certificate = '', photoId = '', error = '';
  String link = '', partner = '';
  final code = TextEditingController();
  bool busy = false, sent = false;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _pick(void Function(String) set) async {
    final r = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true);
    final f = r?.files.firstOrNull;
    if (f == null || f.bytes == null) return;
    if (f.bytes!.length > 15 * 1024 * 1024) {
      setState(() => error = 'Please choose a file under 15 MB.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      var ext = (f.extension ?? 'jpg').toLowerCase();
      if (ext == 'jpeg') ext = 'jpg';
      final (path, _) = await _upload('verification', f.bytes!, ext);
      set(path);
    } catch (_) {
      error = 'Upload failed. Please try again.';
    }
    if (mounted) setState(() => busy = false);
  }

  void _done() {
    if (widget.openPageAfter) {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => PdfamMemorialScreen(memorialId: widget.memorialId)));
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await job();
    } catch (e) {
      error = _err(e);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _submit() => _run(() async {
        await _fn('submitMemorialVerification', {
          'memorialId': widget.memorialId,
          'certificatePath': certificate,
          'idPath': photoId,
        });
        sent = true;
      });

  Future<void> _start() => _run(() async {
        final r = await _fn('startFuneralHomeVerification',
            {'memorialId': widget.memorialId, 'code': code.text.trim()});
        if (r['status'] == 'approved') {
          if (mounted) _done();
          return;
        }
        link = r['link'].toString();
        partner = r['partnerName'].toString();
      });

  Future<void> _send() async {
    final box = context.findRenderObject() as RenderBox?;
    await Share.share(
        'Hello, our family is setting up a memorial page on PDFAM. Could you please confirm the passing and that I am the family steward? '
        'Open this secure link and enter your funeral home PIN: $link (valid for 14 days).',
        subject: 'Please confirm our memorial page',
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size);
  }

  Widget _way(IconData icon, String title, String text, VoidCallback onTap,
          {bool recommended = false}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: _box(recommended ? 0.9 : 0.35),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: _gold, size: 28),
              const Spacer(),
              if (recommended)
                const Text('Recommended',
                    style: TextStyle(
                        color: _gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 12),
            Text(title, style: _serif(18)),
            const SizedBox(height: 6),
            Text(text,
                style: const TextStyle(
                    color: _muted, fontSize: 13.5, height: 1.4)),
          ]),
        ),
      );

  Widget _doc(String label, bool done, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: GestureDetector(
          onTap: busy ? null : onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: _box(),
            child: Row(children: [
              Icon(done ? Icons.check_circle : Icons.upload_file_outlined,
                  color: _gold),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(done ? '$label added' : label,
                      style: const TextStyle(color: Color(0xFFF5F1E6)))),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => _screen('Verification', [
        Text(sent ? 'Documents received' : 'Confirm the family connection',
            style: _serif(22)),
        const SizedBox(height: 20),
        if (sent) ...[
          const Text(
              'The PDFAM team will review them. We will tell you as soon as they have looked.',
              style: TextStyle(color: _muted, height: 1.4)),
          const SizedBox(height: 20),
          _goldButton('Done', _done),
        ] else if (mode.isEmpty) ...[
          _way(Icons.bolt_outlined, 'Funeral Home Fast-Track',
              'Usually confirmed within hours', () {
            setState(() => mode = 'funeral');
          }, recommended: true),
          _way(
              Icons.upload_file_outlined,
              'Upload Death Certificate + ID',
              "If your funeral home isn't a PDFAM partner",
              () => setState(() => mode = 'documents')),
        ] else if (mode == 'funeral') ...[
          if (link.isEmpty) ...[
            const Text('Enter the partner code from your funeral home.',
                style: TextStyle(color: _muted)),
            const SizedBox(height: 12),
            TextField(
                controller: code,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: Color(0xFFF5F1E6)),
                decoration: _field('Funeral Home Partner Code')),
            const SizedBox(height: 20),
            _goldButton(
                busy ? 'Please wait' : 'Continue', busy ? null : _start),
          ] else ...[
            Text(
                'Send this request to the director at $partner. We will tell you as soon as they answer.',
                style: const TextStyle(color: _muted, height: 1.4)),
            const SizedBox(height: 20),
            _goldButton('Send confirmation request', _send),
          ],
        ] else ...[
          const Text(
              'Only the PDFAM review team can see these. Photos or PDF files.',
              style: TextStyle(color: _muted)),
          const SizedBox(height: 20),
          _doc('Certified death certificate', certificate.isNotEmpty,
              () => _pick((p) => certificate = p)),
          _doc('Your government photo ID', photoId.isNotEmpty,
              () => _pick((p) => photoId = p)),
          _goldButton(busy ? 'Please wait' : 'Submit for review',
              busy || certificate.isEmpty || photoId.isEmpty ? null : _submit),
        ],
        if (error.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child:
                  Text(error, style: const TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 8),
        if (!sent && mode.isNotEmpty && link.isEmpty)
          TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                        mode = '';
                        error = '';
                      }),
              child: const Text('Choose another way',
                  style: TextStyle(color: _gold))),
        if (!sent)
          TextButton(
              onPressed: busy ? null : _done,
              child: Text(link.isEmpty ? 'Do this later' : 'Done',
                  style: const TextStyle(color: _muted))),
      ]);
}

class PdfamMemorialScreen extends StatefulWidget {
  const PdfamMemorialScreen({super.key, required this.memorialId});
  final String memorialId;

  @override
  State<PdfamMemorialScreen> createState() => _MemorialState();
}

class _MemorialState extends State<PdfamMemorialScreen> {
  Map<String, dynamic>? page;
  String error = '';
  int tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _fn('getMemorialPage', {'memorialId': widget.memorialId});
      if (!mounted) return;
      setState(() {
        if (r['found'] == true) {
          page = r;
          error = '';
        } else {
          error = 'This page is not available.';
        }
      });
    } catch (e) {
      if (mounted) setState(() => error = _err(e));
    }
  }

  Future<void> _go(Widget w) async {
    await _push(context, w);
    _load();
  }

  Future<void> _call(String fn, Map<String, dynamic> data, [String? ok]) async {
    try {
      await _fn(fn, data);
      if (ok != null) _say(context, ok);
    } catch (e) {
      _say(context, _err(e));
    }
    _load();
  }

  Widget _section(String title, List<Widget> children) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(16),
        decoration: _box(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: _serif(17)),
          const SizedBox(height: 12),
          ...children,
        ]),
      );

  Widget _image(String url, [double height = 180]) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(url,
              width: double.infinity,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                  height: 80,
                  color: _navy,
                  child: const Center(
                      child: Icon(Icons.image_outlined, color: _muted)))),
        ),
      );

  Widget _removeItem(Map<String, dynamic> i) => Align(
        alignment: Alignment.centerRight,
        child: TextButton(
            onPressed: () => _call('deleteMemorialItem',
                {'memorialId': widget.memorialId, 'itemId': i['id']}),
            child: const Text('Remove', style: TextStyle(color: _muted))),
      );

  Future<void> _tributeSafety(Map<String, dynamic> t) async {
    final handle = t['handle'].toString();
    Widget row(IconData icon, String label, VoidCallback run) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: _box(),
          child: ListTile(
              leading: Icon(icon, color: _gold),
              title:
                  Text(label, style: const TextStyle(color: Color(0xFFF5F1E6))),
              onTap: () {
                Navigator.pop(context);
                run();
              }),
        );
    await _sheet(
        context,
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Safety Options', style: _serif(17)),
          const SizedBox(height: 16),
          row(
              Icons.flag_outlined,
              'Report tribute',
              () => _call('reportContent', {'kind': 'tribute', 'id': t['id']},
                  "Thanks, we'll review this.")),
          row(
              Icons.block_outlined,
              'Block $handle',
              () => _call(
                  'blockUserChat', {'otherUid': t['authorUid']}, 'Blocked')),
          _outline('Cancel', () => Navigator.pop(context), Icons.close),
        ]));
  }

  Widget _tribute(Map<String, dynamic> t, {bool pending = false}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: _navy,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withOpacity(0.25))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (t['photoUrl'] != '') _image(t['photoUrl'].toString(), 160),
          Text(t['message'].toString(),
              style: const TextStyle(color: Color(0xFFF5F1E6), height: 1.4)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
                child: Text(t['handle'].toString(),
                    style: const TextStyle(color: _softGold, fontSize: 12.5))),
            if (t['authorUid'] != _me)
              GestureDetector(
                  onTap: () => _tributeSafety(t),
                  child: const Icon(Icons.more_horiz, color: _muted)),
          ]),
          if (pending)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(children: [
                Expanded(
                    child: _goldButton(
                        'Approve',
                        () => _call('reviewTribute',
                            {'tributeId': t['id'], 'approve': true}))),
                const SizedBox(width: 12),
                Expanded(
                    child: _outline(
                        'Decline',
                        () => _call('reviewTribute',
                            {'tributeId': t['id'], 'approve': false}),
                        Icons.close)),
              ]),
            ),
        ]),
      );

  void _sendLove(Map<String, dynamic> p) {
    if (p['isSteward'] == true) {
      _say(context,
          'Visitors send Love Tokens here. They go to your payout account.');
      return;
    }
    _push(
        context,
        Scaffold(
          backgroundColor: _navy,
          appBar: _bar('Send Love'),
          body: SafeArea(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: PrivateLoveFlow(
                    preselected: true,
                    preUid: 'memorial_${widget.memorialId}',
                    preHandle: '@${p['handle']}',
                    preAvatar: (p['photoUrl'] ?? '').toString(),
                    preVerified: true,
                  ))),
        ));
  }

  Widget _status(Map<String, dynamic> p) {
    final s = p['verificationStatus'].toString();
    final verified = p['verified'] == true;
    final note = (p['reviewNote'] ?? '').toString();
    final (title, text, button) = verified
        ? ('Verified', 'This memorial page is confirmed.', '')
        : switch (s) {
            'waiting_funeral' => (
                'Waiting for funeral home',
                'We will tell you as soon as the director answers.',
                'Send the request again'
              ),
            'pending' => (
                'Documents under review',
                'We will let you know as soon as the team has looked.',
                ''
              ),
            'flagged' => (
                'Documents under review',
                'The PDFAM team is looking at this request.',
                ''
              ),
            'more_info' => ('More info needed', note, 'Verify now'),
            'declined' => ('Declined', note, ''),
            _ => (
                'Verification needed',
                'Confirm the family connection to unlock payouts.',
                'Verify now'
              ),
          };
    return _section(title, [
      Text(text, style: const TextStyle(color: _muted)),
      if (!verified) ...[
        const SizedBox(height: 4),
        const Text(
            'Until verified, bank payouts from your account stay on hold.',
            style: TextStyle(color: _muted, fontSize: 12)),
      ],
      if (button.isNotEmpty) ...[
        const SizedBox(height: 12),
        _goldButton(button,
            () => _go(PdfamVerificationScreen(memorialId: widget.memorialId))),
      ],
    ]);
  }

  Future<void> _changePhoto(Map<String, dynamic> p) async {
    try {
      final bytes = await _pickPhoto();
      if (bytes == null) return;
      final (_, url) = await _upload('memorial', bytes, 'jpg');
      await _call(
          'updateMemorialPage',
          {
            'memorialId': widget.memorialId,
            'name': p['name'],
            'photoUrl': url,
            'birthDate': p['birthDate'],
            'passDate': p['passDate'],
            'story': p['story'] ?? '',
            'relationship': p['relationship'] ?? '',
          },
          'Photo updated');
      _load();
    } catch (_) {
      _say(context, 'Could not upload the photo.');
    }
  }

  Future<void> _addItem(String type) async {
    await _sheet(context, _ItemForm(widget.memorialId, type));
    _load();
  }

  Future<void> _addTribute() async {
    await _sheet(context, _TributeForm(widget.memorialId));
    _load();
  }

  List<Widget> _vault(Map<String, dynamic> p) {
    final steward = p['isSteward'] == true;
    final items = _maps(p['items']);
    final anthem = items.where((i) => i['type'] == 'anthem').toList();
    final reels = items.where((i) => i['type'] == 'reel').toList();
    final cards = items.where((i) => i['type'] == 'card').toList();
    final tributes = _maps(p['tributes']);
    if (steward) {
      PdfamSampleStore.real('memorial_reels', reels.isNotEmpty);
      PdfamSampleStore.real('memorial_cards', cards.isNotEmpty);
      PdfamSampleStore.real('memorial_tributes',
          tributes.isNotEmpty || _maps(p['pendingTributes']).isNotEmpty);
    }
    return [
      if (!steward && reels.isEmpty && cards.isEmpty && anthem.isEmpty)
        const Text('No memories have been added yet.',
            textAlign: TextAlign.center, style: TextStyle(color: _muted)),
      if (reels.isNotEmpty || steward)
        _section('Story Reels', [
          if (steward && reels.isEmpty)
            PdfamSampleSet(
                kind: 'reels',
                keyName: 'memorial_reels',
                heading: false,
                replace: () => _addItem('reel')),
          for (final r in reels) ...[
            if (r['mediaType'] == 'photo')
              _image(r['mediaUrl'].toString())
            else
              _outline(
                  'Play video',
                  () => launchUrl(Uri.parse(r['mediaUrl'].toString())),
                  Icons.play_circle_outline),
            if (r['caption'] != '')
              Text(r['caption'].toString(),
                  style: const TextStyle(color: Color(0xFFF5F1E6))),
            if (steward) _removeItem(r) else const SizedBox(height: 12),
          ],
          if (steward) _outline('Add a story reel', () => _addItem('reel')),
        ]),
      if (cards.isNotEmpty || steward)
        _section('Pass-It-On', [
          if (steward && cards.isEmpty)
            PdfamSampleSet(
                kind: 'cards',
                keyName: 'memorial_cards',
                heading: false,
                replace: () => _addItem('card')),
          for (final c in cards) ...[
            if (c['imageUrl'] != '') _image(c['imageUrl'].toString()),
            Text(c['title'].toString(),
                style:
                    const TextStyle(color: _gold, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(c['body'].toString(),
                style: const TextStyle(color: Color(0xFFF5F1E6))),
            if (steward) _removeItem(c) else const SizedBox(height: 16),
          ],
          if (steward)
            _outline('Add a Pass-It-On card', () => _addItem('card')),
        ]),
      if (anthem.isNotEmpty || steward)
        _section('Anthem', [
          if (anthem.isNotEmpty)
            GestureDetector(
              onTap: () => launchURL(anthem.first['url'].toString()),
              child: Row(children: [
                const Icon(Icons.music_note, color: _gold),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                        '${anthem.first['title']} · ${anthem.first['artist']}',
                        style: const TextStyle(color: Color(0xFFF5F1E6)))),
                const Icon(Icons.open_in_new, color: _muted, size: 18),
              ]),
            ),
          if (steward) ...[
            const SizedBox(height: 12),
            _outline(anthem.isEmpty ? 'Add their song' : 'Change song',
                () => _addItem('anthem'), Icons.music_note),
          ],
        ]),
    ];
  }

  List<Widget> _tributeList(Map<String, dynamic> p) {
    final steward = p['isSteward'] == true;
    final tributes = _maps(p['tributes']);
    final pending = _maps(p['pendingTributes']);
    if (steward) {
      PdfamSampleStore.real(
          'memorial_tributes', tributes.isNotEmpty || pending.isNotEmpty);
    }
    return [
      if (steward && pending.isNotEmpty)
        _section('Waiting for your review',
            [for (final t in pending) _tribute(t, pending: true)]),
      if (steward && tributes.isEmpty && pending.isEmpty)
        PdfamSampleSet(
            kind: 'tributes',
            keyName: 'memorial_tributes',
            replace: _addTribute),
      _section('Tributes', [
        if (tributes.isEmpty)
          const Text('Be the first to share a memory.',
              style: TextStyle(color: _muted)),
        for (final t in tributes) _tribute(t),
        const SizedBox(height: 4),
        _outline('Share a Tribute', _addTribute, Icons.favorite_border),
      ]),
    ];
  }

  List<Widget> _poolTab(Map<String, dynamic> p) {
    final pool = p['carePool'] is Map ? p['carePool'] as Map : null;
    return [
      if (pool != null)
        _section('Family Care Pool', [
          Text(pool['purpose'].toString(),
              style: const TextStyle(color: Color(0xFFF5F1E6), height: 1.5)),
          const SizedBox(height: 14),
          _goldButton('Support Family Care Pool',
              () => _go(PdfamThreadScreen(pool['channelId'].toString()))),
        ])
      else if (p['isSteward'] == true)
        _section('Family Care Pool', [
          const Text(
              'No care pool is linked yet. Open a family group chat, tap Start a Care Pool and choose yourself as the person it is for.',
              style: TextStyle(color: _muted, height: 1.45)),
          const SizedBox(height: 14),
          _goldButton(
              'Create a Care Pool', () => _go(const PdfamMessagesScreen())),
        ])
      else
        _section('Family Care Pool', const [
          Text('This family has not shared a care pool with you.',
              style: TextStyle(color: _muted, height: 1.45)),
        ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = page;
    if (p == null) {
      return _screen('', [
        Center(
            child: error.isEmpty
                ? const CircularProgressIndicator(color: _gold)
                : Text(error, style: const TextStyle(color: _muted)))
      ]);
    }
    final steward = p['isSteward'] == true;
    final photo = (p['photoUrl'] ?? '').toString();
    return _screen('', [
      if (steward)
        const PdfamSampleBanner(
            keys: ['memorial_reels', 'memorial_cards', 'memorial_tributes']),
      Row(children: [
        GestureDetector(
          onTap: steward ? () => _changePhoto(p) : null,
          child: Stack(children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                  shape: BoxShape.circle, border: Border.all(color: _gold)),
              child: CircleAvatar(
                  radius: 44,
                  backgroundColor: _card,
                  backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
                  child: photo.isEmpty
                      ? const Icon(Icons.local_florist_outlined,
                          color: _gold, size: 36)
                      : null),
            ),
            if (steward && photo.isEmpty)
              Positioned.fill(
                child: PdfamSamplesOn(
                  builder: (context, show) => show('memorial_reels')
                      ? Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                              CircleAvatar(
                                  radius: 44,
                                  backgroundImage: NetworkImage(pdfamSampleUrl(
                                      'sample_memorial_portrait.jpg'))),
                              Positioned(
                                  top: -4, child: pdfamSamplePill('Sample')),
                            ])
                      : const SizedBox.shrink(),
                ),
              ),
            if (steward)
              const Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                      radius: 15,
                      backgroundColor: _gold,
                      child: Icon(Icons.photo_camera, size: 16, color: _navy))),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p['name'].toString(), style: _serif(24)),
            const SizedBox(height: 2),
            Text('@${p['handle']}',
                style: const TextStyle(color: _muted, fontSize: 13)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                  color: _gold.withOpacity(0.18),
                  border: Border.all(color: _gold.withOpacity(0.6)),
                  borderRadius: BorderRadius.circular(6)),
              child: const Text('Memorial Page',
                  style: TextStyle(
                      color: _gold,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            Text(
                'In Loving Memory\n${_date(p['birthDate'].toString())}  ~  ${_date(p['passDate'].toString())}',
                style: const TextStyle(
                    color: _softGold, fontSize: 13, height: 1.4)),
            if (p['verified'] == true)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Row(children: [
                  Icon(Icons.verified_outlined, color: _gold, size: 16),
                  SizedBox(width: 6),
                  Text('Verified memorial',
                      style: TextStyle(color: _gold, fontSize: 12.5)),
                ]),
              ),
          ]),
        ),
      ]),
      if (!steward) ..._loveActions(p),
      const SizedBox(height: 16),
      if ((p['story'] ?? '') != '')
        _section('Their story', [
          Text(p['story'].toString(),
              style: const TextStyle(color: Color(0xFFF5F1E6), height: 1.5))
        ]),
      Row(children: [
        for (final (i, label) in const [
          (0, 'Tributes'),
          (1, 'Legacy Memory Vault'),
          (2, 'Care Pool')
        ])
          Expanded(
            flex: i == 1 ? 3 : 2,
            child: GestureDetector(
              onTap: () => setState(() => tab = i),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                    border: Border(
                        bottom: BorderSide(
                            width: tab == i ? 2 : 1,
                            color: tab == i ? _gold : Color(0x3DF5F1E6)))),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                          color: tab == i ? _gold : _muted,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 20),
      if (tab == 0)
        ..._tributeList(p)
      else if (tab == 1)
        ..._vault(p)
      else
        ..._poolTab(p),
      if (steward) ...[
        const SizedBox(height: 8),
        _status(p),
        if (p['payoutsReady'] != true)
          const Padding(
              padding: EdgeInsets.only(bottom: 20), child: GetPaidCard()),
        _outline('Edit details', () => _go(PdfamMemorialFormScreen(page: p)),
            Icons.edit_outlined),
        const SizedBox(height: 12),
        ..._loveActions(p),
      ],
    ]);
  }

  List<Widget> _loveActions(Map<String, dynamic> p) => [
        const SizedBox(height: 20),
        if (p['frozen'] == true)
          const Text('Love Tokens are paused on this page for now.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13))
        else if (p['payoutsReady'] == true)
          _goldButton('Send Quiet Love Token', () => _sendLove(p))
        else
          const Text('Love Tokens open once the family finishes payout setup.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13)),
        const SizedBox(height: 12),
        _outline(
            'Share this page',
            () => Share.share(
                'In loving memory of ${p['name']}: find @${p['handle']} on PDFAM.'),
            Icons.ios_share),
        const SizedBox(height: 20),
      ];
}

class _ItemForm extends StatefulWidget {
  const _ItemForm(this.memorialId, this.type);
  final String memorialId, type;

  @override
  State<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<_ItemForm> {
  final a = TextEditingController(),
      b = TextEditingController(),
      c = TextEditingController();
  String media = '', error = '';
  bool busy = false;
  int seconds = 0; // above zero when the reel is a video

  @override
  void dispose() {
    a.dispose();
    b.dispose();
    c.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    final bytes = await _pickPhoto();
    if (bytes == null) return;
    setState(() => busy = true);
    try {
      final (_, url) = await _upload(
          widget.type == 'reel' ? 'reels' : 'cards', bytes, 'jpg');
      media = url;
      seconds = 0;
    } catch (_) {
      error = 'Could not upload the photo.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _video() async {
    final f = await ImagePicker().pickVideo(
        source: ImageSource.gallery, maxDuration: const Duration(seconds: 30));
    if (f == null) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final player = VideoPlayerController.networkUrl(Uri.parse(f.path));
      var length = 1;
      try {
        await player.initialize();
        length = player.value.duration.inMilliseconds;
      } finally {
        await player.dispose();
      }
      if (length > 30500) {
        error = 'Videos can be up to 30 seconds.';
      } else if (await f.length() > 25 * 1024 * 1024) {
        error = 'That file is over 25 MB.';
      } else {
        final ext = f.name.toLowerCase().endsWith('.mov') ? 'mov' : 'mp4';
        final (_, url) = await _upload('reels', await f.readAsBytes(), ext);
        media = url;
        seconds = (length / 1000).round().clamp(1, 30);
      }
    } catch (_) {
      error = 'Could not upload the video.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final t = widget.type;
      await _fn('createProfileItem', {
        'type': t,
        'pageId': widget.memorialId,
        'payload': {
          'visibility': 'public',
          if (t == 'reel') ...{
            'media_type': seconds > 0 ? 'video' : 'photo',
            if (seconds > 0) 'duration_sec': seconds,
            'media_url': media,
            'caption': a.text.trim()
          },
          if (t == 'card') ...{
            'title': a.text.trim(),
            'body': b.text.trim(),
            if (media.isNotEmpty) 'image_url': media
          },
          if (t == 'anthem') ...{
            'title': a.text.trim(),
            'artist': b.text.trim(),
            'url': c.text.trim()
          },
        },
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = _err(e);
        });
      }
    }
  }

  Widget _text(TextEditingController x, String hint, int max,
          [int lines = 1]) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
            controller: x,
            maxLength: max,
            maxLines: lines,
            style: const TextStyle(color: Color(0xFFF5F1E6)),
            decoration: _field(hint)),
      );

  @override
  Widget build(BuildContext context) {
    final t = widget.type;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              t == 'reel'
                  ? 'Add a story reel'
                  : t == 'card'
                      ? 'Add a Pass-It-On card'
                      : 'Their song',
              style: _serif(18)),
          const SizedBox(height: 16),
          if (t != 'anthem') ...[
            _outline(
                media.isNotEmpty && seconds == 0
                    ? 'Photo added'
                    : 'Choose a photo',
                busy ? null : _photo,
                Icons.photo_outlined),
            const SizedBox(height: 12),
            if (t == 'reel') ...[
              _outline(seconds > 0 ? 'Video added' : 'Choose a video',
                  busy ? null : _video, Icons.videocam_outlined),
              const SizedBox(height: 12),
            ],
          ],
          if (t == 'reel') _text(a, 'Caption', 150),
          if (t == 'card') ...[
            _text(a, 'Title', 60),
            _text(b, 'Their words or lesson', 600, 4),
          ],
          if (t == 'anthem') ...[
            _text(a, 'Song title', 80),
            _text(b, 'Artist', 80),
            _text(c, 'Spotify, Apple Music or YouTube link', 300),
          ],
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.redAccent)),
          const SizedBox(height: 8),
          _goldButton(busy ? 'Please wait' : 'Save',
              busy || (t == 'reel' && media.isEmpty) ? null : _save),
        ]);
  }
}

class _TributeForm extends StatefulWidget {
  const _TributeForm(this.memorialId);
  final String memorialId;

  @override
  State<_TributeForm> createState() => _TributeFormState();
}

class _TributeFormState extends State<_TributeForm> {
  final message = TextEditingController();
  String photo = '', error = '';
  bool busy = false, sent = false;

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    final bytes = await _pickPhoto();
    if (bytes == null) return;
    setState(() => busy = true);
    try {
      final (_, url) = await _upload('tributes', bytes, 'jpg');
      photo = url;
    } catch (_) {
      error = 'Could not upload the photo.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _send() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await _fn('submitTribute', {
        'memorialId': widget.memorialId,
        'message': message.text.trim(),
        'photoUrl': photo,
      });
      if (mounted) setState(() => sent = true);
    } catch (e) {
      if (mounted) setState(() => error = _err(e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Share a Tribute', style: _serif(18)),
            const SizedBox(height: 16),
            if (sent) ...[
              const Text(
                  'Thank you. The family will see it first, then it appears on the page.',
                  style: TextStyle(color: Color(0xFFF5F1E6))),
              const SizedBox(height: 16),
              _goldButton('Done', () => Navigator.pop(context)),
            ] else ...[
              _outline(photo.isEmpty ? 'Add a photo' : 'Photo added', _photo,
                  Icons.photo_outlined),
              const SizedBox(height: 12),
              TextField(
                  controller: message,
                  maxLength: 300,
                  maxLines: 4,
                  style: const TextStyle(color: Color(0xFFF5F1E6)),
                  decoration: _field('Your memory')),
              if (error.isNotEmpty)
                Text(error, style: const TextStyle(color: Colors.redAccent)),
              const SizedBox(height: 8),
              _goldButton(busy ? 'Please wait' : 'Send', busy ? null : _send),
            ],
          ]);
}
