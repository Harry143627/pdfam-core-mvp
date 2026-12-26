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

import 'package:url_launcher/url_launcher.dart';
import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import '/custom_code/widgets/sample_kit.dart';

import 'dart:async';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';
import '/custom_code/actions/demo_guard.dart';
import '/custom_code/widgets/plan_comparison.dart';
import '/custom_code/widgets/cherished_moments_carousel.dart';
import '/custom_code/widgets/connect_your_music_card.dart';

/// Private "My own reset": a comfort photo, a short video (max 30 s), a voice
/// note, or a calming song/playlist link. Stored in users/{uid}/resetItems
/// (callables only). Files live in the member's own vault folder and count
/// against their vault quota. Free = 1 item, Legacy+ = unlimited.
class MyOwnResetCard extends StatefulWidget {
  const MyOwnResetCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<MyOwnResetCard> createState() => _MyOwnResetCardState();
}

class _MyOwnResetCardState extends State<MyOwnResetCard> {
  bool _plus = false;
  bool _busy = false;
  double? _progress;
  String _busyLabel = '';
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _items = [];
  final List<StreamSubscription> _subs = [];

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    final uid = _uid;
    if (uid == null) return;
    final db = FirebaseFirestore.instance;
    _subs.add(db.collection('accountTiers').doc(uid).snapshots().listen((s) {
      if (mounted) {
        setState(() =>
            _plus = pdfamHasPlus((s.data()?['tier'] ?? 'free').toString()));
      }
    }, onError: (_) {}));
    _subs.add(db
        .collection('users')
        .doc(uid)
        .collection('resetItems')
        .snapshots()
        .listen((s) {
      final docs = [...s.docs];
      int ms(QueryDocumentSnapshot<Map<String, dynamic>> d) {
        final t = d.data()['created_at'];
        return t is Timestamp ? t.millisecondsSinceEpoch : 1 << 50;
      }

      docs.sort((a, b) => ms(a).compareTo(ms(b)));
      if (mounted) setState(() => _items = docs);
    }, onError: (_) {}));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  /// Free members can hold one item. Returns true when adding is blocked.
  bool _blocked() {
    if (kDemoMode) {
      pdfamDemoSnack();
      return true;
    }
    if (_uid == null || _busy) return true;
    if (!_plus && _items.isNotEmpty) {
      pdfamPlans(context);
      return true;
    }
    return false;
  }

  Future<void> _register(Map<String, dynamic> data) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('addResetItem')
          .call(data);
      _snack('Added to My own reset');
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'resource-exhausted' && mounted) {
        pdfamPlans(context);
      } else {
        _snack(e.message ?? 'Could not save this item.');
      }
    } catch (_) {
      _snack('Could not save this item.');
    }
  }

  Future<void> _addLink() async {
    if (_blocked()) return;
    final picked = await pdfamPickMusicLink(context,
        heading: 'Add a calming song or playlist');
    if (picked == null || !mounted) return;
    setState(() {
      _busy = true;
      _busyLabel = 'Saving';
    });
    await _register(
        {'kind': 'link', 'title': picked['title'], 'url': picked['url']});
    if (mounted) setState(() => _busy = false);
  }

  String _safe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  Future<void> _store({
    required String kind,
    required String path,
    required int bytes,
    required String title,
    required Future<void> Function() put,
    int? duration,
  }) async {
    setState(() {
      _busy = true;
      _progress = 0;
      _busyLabel = 'Uploading';
    });
    try {
      await pdfamVaultStore(
          path: path,
          bytes: bytes,
          name: 'My reset: $title',
          source: 'reset',
          put: put);
      await _register({
        'kind': kind,
        'path': path,
        'title': title,
        if (duration != null) 'duration_sec': duration,
      });
    } catch (e) {
      _snack(pdfamVaultError(e));
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _progress = null;
      });
    }
  }

  Future<void> _addPhoto() async {
    if (_blocked()) return;
    try {
      final f = await ImagePicker().pickImage(
          source: ImageSource.gallery, imageQuality: 82, maxWidth: 2000);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (bytes.length > kPdfamMaxUploadBytes) {
        _snack('Files must be 200 MB or smaller.');
        return;
      }
      final uid = _uid!;
      final path =
          'users/$uid/vault/photos/reset-${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref(path);
      await _store(
        kind: 'photo',
        path: path,
        bytes: bytes.length,
        title: 'Comfort photo',
        put: () async {
          await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
        },
      );
    } catch (_) {
      _snack('Could not add that photo.');
    }
  }

  Future<void> _addVideo() async {
    if (_blocked()) return;
    try {
      final f = await ImagePicker().pickVideo(
          source: ImageSource.gallery,
          maxDuration: const Duration(seconds: 30));
      if (f == null) return;
      int dur;
      try {
        final c = kIsWeb
            ? VideoPlayerController.networkUrl(Uri.parse(f.path))
            : VideoPlayerController.file(File(f.path));
        await c.initialize();
        final ms = c.value.duration.inMilliseconds;
        await c.dispose();
        if (ms > 30500) {
          _snack('Videos can be up to 30 seconds.');
          return;
        }
        dur = ((ms + 999) ~/ 1000).clamp(1, 30);
      } catch (_) {
        _snack('Could not read that video. Try a short clip.');
        return;
      }
      final bytes = await f.readAsBytes();
      if (bytes.length > kPdfamMaxUploadBytes) {
        _snack('Files must be 200 MB or smaller.');
        return;
      }
      final name = f.name.toLowerCase();
      final ext = name.contains('.') && name.length - name.lastIndexOf('.') <= 6
          ? name.substring(name.lastIndexOf('.') + 1)
          : 'mp4';
      final ct = const {'mov': 'video/quicktime', 'webm': 'video/webm'}[ext] ??
          'video/mp4';
      final path =
          'users/${_uid!}/vault/documents/reset-${DateTime.now().millisecondsSinceEpoch}.${_safe(ext)}';
      final ref = FirebaseStorage.instance.ref(path);
      await _store(
        kind: 'video',
        path: path,
        bytes: bytes.length,
        title: 'Comfort video',
        duration: dur,
        put: () async {
          await ref.putData(bytes, SettableMetadata(contentType: ct));
        },
      );
    } catch (_) {
      _snack('Could not add that video.');
    }
  }

  Future<void> _addVoice() async {
    if (_blocked()) return;
    try {
      final res = await FilePicker.platform
          .pickFiles(type: FileType.audio, withData: kIsWeb);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      final local = kIsWeb ? null : f.path;
      if ((kIsWeb && f.bytes == null) || (!kIsWeb && local == null)) return;
      if (f.size > kPdfamMaxUploadBytes) {
        _snack('Files must be 200 MB or smaller.');
        return;
      }
      final path =
          'users/${_uid!}/vault/documents/reset-voice-${DateTime.now().millisecondsSinceEpoch}_${_safe(f.name)}';
      final ref = FirebaseStorage.instance.ref(path);
      final title = f.name.contains('.')
          ? f.name.substring(0, f.name.lastIndexOf('.'))
          : f.name;
      await _store(
        kind: 'voice',
        path: path,
        bytes: f.size,
        title: title.isEmpty
            ? 'Voice note'
            : (title.length > 80 ? title.substring(0, 80) : title),
        put: () async {
          final task =
              kIsWeb ? ref.putData(f.bytes!) : ref.putFile(File(local!));
          task.snapshotEvents.listen((s) {
            if (s.totalBytes > 0 && mounted) {
              setState(() => _progress = s.bytesTransferred / s.totalBytes);
            }
          });
          await task;
        },
      );
    } catch (_) {
      _snack('Could not add that voice note.');
    }
  }

  Future<void> _delete(String id) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: const Text('Remove this item?'),
        content: const Text('It will be removed from My own reset.'),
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
    if (ok != true) return;
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('deleteResetItem')
          .call({'id': id});
    } catch (_) {
      _snack('Could not remove that item.');
    }
  }

  void _open(Map<String, dynamic> m) {
    final kind = (m['kind'] ?? '').toString();
    final url = (m['url'] ?? '').toString();
    if (url.isEmpty) return;
    if (kind == 'link') {
      pdfamOpenMusicLink(context, url);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _ResetPlayer(
          kind: kind, url: url, title: (m['title'] ?? '').toString()),
    ));
  }

  IconData _icon(String kind, String service) {
    switch (kind) {
      case 'photo':
        return Icons.photo_outlined;
      case 'video':
        return Icons.videocam_outlined;
      case 'voice':
        return Icons.mic_none;
    }
    return pdfamServiceIcon(service);
  }

  Widget _row(FlutterFlowTheme theme, int index,
      QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final kind = (m['kind'] ?? '').toString();
    final viewOnly = !_plus && index > 0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        decoration: BoxDecoration(
            color: theme.tertiary, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _open(m),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Row(children: [
                  Icon(_icon(kind, (m['service'] ?? '').toString()),
                      color: theme.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text((m['title'] ?? '').toString(),
                        maxLines: 2,
                        style: _t(14, theme.primaryText, w: FontWeight.w600)),
                  ),
                  if (viewOnly)
                    Text('View only', style: _t(11, theme.secondaryText)),
                  Icon(kind == 'link' ? Icons.open_in_new : Icons.play_arrow,
                      size: 18, color: theme.secondaryText),
                ]),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline,
                size: 20, color: theme.secondaryText),
            onPressed: () => _delete(d.id),
          ),
        ]),
      ),
    );
  }

  Widget _addBtn(
      FlutterFlowTheme theme, IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: _busy ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: theme.tertiary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.primary.withOpacity(0.35)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: theme.primary, size: 22),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: _t(12, theme.primaryText, w: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _bigBtn(IconData icon, String label, VoidCallback onTap,
          {bool filled = true}) =>
      Expanded(
        child: GestureDetector(
          onTap: _busy ? null : onTap,
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: filled ? const Color(0xFFD4AF37) : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFD4AF37))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon,
                  size: 18,
                  color: filled
                      ? const Color(0xFF060E1F)
                      : const Color(0xFFD4AF37)),
              const SizedBox(width: 6),
              Text(label,
                  style: _t(
                      13.5,
                      filled
                          ? const Color(0xFF060E1F)
                          : const Color(0xFFD4AF37),
                      w: FontWeight.w800)),
            ]),
          ),
        ),
      );

  Widget _samples() => PdfamSamplesOn(builder: (context, show) {
        PdfamSampleStore.real(
            'reset_photo', _items.any((d) => d.data()['type'] == 'photo'));
        PdfamSampleStore.real('reset_voice',
            _items.any((d) => d.data()['type'].toString().startsWith('voice')));
        return Column(children: [
          if (show('reset_photo'))
            Container(
              margin: const EdgeInsets.only(top: 14),
              clipBehavior: Clip.antiAlias,
              decoration: pdfamSampleBox(),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    pdfamSamplePhoto('sample_reset_sunset.jpg', 'reset_photo',
                        replace: _addPhoto),
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Sample: Evening Breath & Quiet Reflection',
                          style: TextStyle(color: Color(0xFFF5F1E6))),
                    ),
                  ]),
            ),
          if (show('reset_voice')) _SampleVoice(replace: _addVoice),
        ]);
      });

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    if (_uid == null) return const SizedBox.shrink();
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                pdfamTitle('My Own Reset'),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: pdfamCardGradient,
                      border: Border.all(color: const Color(0x59D4AF37))),
                  child: Text('Private \u00b7 Owner Only',
                      style: _t(11, const Color(0xFFB9C2D6))),
                ),
              ]),
          const SizedBox(height: 6),
          Text('Your personal quiet space \u2014 never shared publicly.',
              style: _t(13, theme.secondaryText)),
          const SizedBox(height: 16),
          const Center(child: PdfamBreathingRing()),
          _samples(),
          for (var i = 0; i < _items.length; i++) _row(theme, i, _items[i]),
          const SizedBox(height: 14),
          Row(children: [
            _bigBtn(Icons.add, 'Add Photo', _addPhoto),
            const SizedBox(width: 10),
            _bigBtn(Icons.add, 'Add Voice Note', _addVoice, filled: false),
          ]),
          const PdfamCareCards(),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton(
                onPressed: _busy ? null : _addVideo,
                child: Text('Add video', style: _t(12.5, theme.primary))),
            TextButton(
                onPressed: _busy ? null : _addLink,
                child: Text('Add song link', style: _t(12.5, theme.primary))),
          ]),
          if (_busy) ...[
            LinearProgressIndicator(
                value: _progress,
                minHeight: 4,
                color: theme.primary,
                backgroundColor: theme.tertiary),
            const SizedBox(height: 4),
            Text(_busyLabel, style: _t(12, theme.secondaryText)),
          ],
          if (!_plus && _items.isNotEmpty)
            GestureDetector(
              onTap: () => pdfamPlans(context),
              child: Text(
                  'Free includes 1 item. Upgrade to Legacy+ for unlimited.',
                  style: _t(12, theme.primary, w: FontWeight.w600)),
            ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: Color(0x1FF5F1E6)),
          const SizedBox(height: 16),
          Text('Guided resets',
              style: _t(15, theme.primaryText, w: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// The sample 60-second breathing note.
class _SampleVoice extends StatefulWidget {
  const _SampleVoice({required this.replace});
  final VoidCallback replace;
  @override
  State<_SampleVoice> createState() => _SampleVoiceState();
}

class _SampleVoiceState extends State<_SampleVoice> {
  AudioPlayer? _player;
  StreamSubscription? _sub;
  Duration _at = Duration.zero;
  bool _playing = false;

  Future<void> _toggle() async {
    try {
      var p = _player;
      if (p == null) {
        p = _player = AudioPlayer();
        _sub = p.positionStream.listen((d) {
          if (mounted) setState(() => _at = d);
          if (d.inSeconds >= 60 && _playing) {
            _player?.pause();
            _player?.seek(Duration.zero);
            if (mounted) setState(() => _playing = false);
          }
        });
        await p.setUrl(pdfamSampleUrl('sample_reset_voice.mp3'));
      }
      if (_playing) {
        p.pause();
      } else {
        p.play();
      }
      if (mounted) setState(() => _playing = !_playing);
    } catch (_) {}
  }

  @override
  void dispose() {
    _sub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    final secs = _at.inSeconds.clamp(0, 60);
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: pdfamSampleBox(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        pdfamSampleBar('reset_voice', replace: widget.replace),
        const SizedBox(height: 10),
        const Text('Sample: 60-Second Peace Check-In',
            style: TextStyle(
                color: Color(0xFFF5F1E6), fontWeight: FontWeight.w700)),
        const Text('Voice note & prayer',
            style: TextStyle(color: Color(0xFFB9C2D6), fontSize: 12)),
        const SizedBox(height: 10),
        Row(children: [
          GestureDetector(
            onTap: _toggle,
            child: CircleAvatar(
                radius: 22,
                backgroundColor: gold,
                child: Icon(_playing ? Icons.pause : Icons.play_arrow,
                    color: const Color(0xFF060E1F))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 32,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 36; i++)
                      Container(
                          width: 3,
                          height: 6.0 + (i * 13 % 26),
                          color: i * 60 / 36 < secs
                              ? gold
                              : gold.withOpacity(0.4)),
                  ]),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(
            value: secs / 60,
            minHeight: 3,
            color: gold,
            backgroundColor: Color(0x1FF5F1E6)),
        const SizedBox(height: 4),
        Text('00:${secs.toString().padLeft(2, '0')} / 01:00',
            style: const TextStyle(color: Color(0xFFB9C2D6), fontSize: 11)),
      ]),
    );
  }
}

/// Full-screen player for a reset photo, video or voice note.
class _ResetPlayer extends StatefulWidget {
  const _ResetPlayer(
      {required this.kind, required this.url, required this.title});
  final String kind;
  final String url;
  final String title;

  @override
  State<_ResetPlayer> createState() => _ResetPlayerState();
}

class _ResetPlayerState extends State<_ResetPlayer> {
  VideoPlayerController? _video;
  AudioPlayer? _audio;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      if (widget.kind == 'video') {
        final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
        _video = c;
        await c.initialize();
        await c.setLooping(true);
        await c.play();
      } else if (widget.kind == 'voice') {
        final a = AudioPlayer();
        _audio = a;
        await a.setUrl(widget.url);
        a.play();
      }
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _video?.dispose();
    _audio?.dispose();
    super.dispose();
  }

  Widget _body() {
    if (_failed) {
      return const Text('This item could not be played.',
          style: TextStyle(color: Color(0xB3F5F1E6), fontFamily: 'Inter'));
    }
    if (widget.kind == 'photo') {
      return InteractiveViewer(
        child: Image.network(widget.url,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Text(
                'This photo could not be loaded.',
                style:
                    TextStyle(color: Color(0xB3F5F1E6), fontFamily: 'Inter'))),
      );
    }
    if (widget.kind == 'video') {
      final c = _video;
      if (c == null || !c.value.isInitialized) {
        return const CircularProgressIndicator(color: Color(0xFFD4AF37));
      }
      return GestureDetector(
        onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
        child: AspectRatio(
            aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
      );
    }
    final a = _audio;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.mic_none, size: 72, color: Color(0xFFD4AF37)),
      const SizedBox(height: 16),
      Text(widget.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Color(0xFFF5F1E6),
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600)),
      const SizedBox(height: 20),
      if (a != null)
        StreamBuilder<PlayerState>(
          stream: a.playerStateStream,
          builder: (_, s) {
            final playing = s.data?.playing ?? false;
            return IconButton(
              iconSize: 64,
              color: const Color(0xFFD4AF37),
              icon: Icon(playing ? Icons.pause_circle : Icons.play_circle),
              onPressed: () {
                if (playing) {
                  a.pause();
                } else if (a.processingState == ProcessingState.completed) {
                  a.seek(Duration.zero);
                  a.play();
                } else {
                  a.play();
                }
              },
            );
          },
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          Center(child: _body()),
          Positioned(
            top: 8,
            left: 8,
            child: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close, color: Color(0xFFF5F1E6), size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ]),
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

/// 60-second breathing reset: in, hold, out.
class PdfamBreathingRing extends StatefulWidget {
  const PdfamBreathingRing({super.key});
  @override
  State<PdfamBreathingRing> createState() => _PdfamBreathingRingState();
}

class _PdfamBreathingRingState extends State<PdfamBreathingRing> {
  Timer? _timer;
  int _second = -1;

  void _toggle() {
    _timer?.cancel();
    if (_second >= 0) return setState(() => _second = -1);
    setState(() => _second = 0);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _second++);
      if (_second >= 60) {
        t.cancel();
        setState(() => _second = -1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _second >= 0;
    final beat = on ? _second % 12 : 0;
    final word = !on
        ? 'Breathe In\nHold\nBreathe Out'
        : (beat < 4 ? 'Breathe In' : (beat < 8 ? 'Hold' : 'Breathe Out'));
    final size = !on ? 210.0 : (beat < 8 ? 224.0 : 190.0);
    return SizedBox(
      height: 232,
      child: Center(
        child: GestureDetector(
          onTap: _toggle,
          child: AnimatedContainer(
            duration: const Duration(seconds: 3),
            width: size,
            height: size,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFD4AF37), width: 5),
                boxShadow: const [
                  BoxShadow(color: Color(0x66D4AF37), blurRadius: 28)
                ]),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(word,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Color(0xFFF5F1E6),
                        fontSize: 20,
                        height: 1.35,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    on
                        ? '${60 - _second} seconds \u00b7 Tap to stop'
                        : '60-Second Peace Reset \u00b7 Tap to Begin',
                    style: const TextStyle(
                        color: Color(0xFFB9C2D6), fontSize: 12)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Daily scripture and the 24/7 988 lifeline.
class PdfamCareCards extends StatelessWidget {
  const PdfamCareCards({super.key});
  static const _verses = [
    ('The Lord is near to the brokenhearted.', 'Psalm 34:18'),
    ('Be still, and know that I am God.', 'Psalm 46:10'),
    ('He heals the broken in heart, and binds up their wounds.', 'Psalm 147:3'),
    (
      'Weeping may stay for the night, but joy comes in the morning.',
      'Psalm 30:5'
    ),
    ('Cast your burden on the Lord, and he will sustain you.', 'Psalm 55:22'),
    ('The Lord is my shepherd; I shall not want.', 'Psalm 23:1'),
    (
      'This is the day the Lord has made; we will rejoice in it.',
      'Psalm 118:24'
    ),
  ];

  Widget _reach(String label, String uri) => Expanded(
        child: GestureDetector(
          onTap: () =>
              launchUrl(Uri.parse(uri), mode: LaunchMode.externalApplication),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: const Color(0xFF060E1F),
                borderRadius: BorderRadius.circular(20)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: const TextStyle(
                      color: Color(0xFFD4AF37), fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final (verse, ref) =
        _verses[now.difference(DateTime(now.year)).inDays % _verses.length];
    return Column(children: [
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            gradient: pdfamCardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x59D4AF37))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Daily Encouragement & Scripture',
              style: TextStyle(
                  color: Color(0xFFF5F1E6), fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('"$verse"\n\u2014 $ref',
              style: const TextStyle(
                  color: Color(0xFFB9C2D6), fontSize: 13, height: 1.45)),
        ]),
      ),
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [
              Color(0xFFE8C96A),
              Color(0xFFD4AF37),
              Color(0xFFB8932A)
            ]),
            borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          const Text('24/7 Support & Care Lifeline',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Color(0xFF060E1F),
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
          const Text('988 Suicide & Crisis Lifeline: free and private',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF060E1F), fontSize: 12.5)),
          const SizedBox(height: 10),
          Row(children: [
            _reach('Call 988', 'tel:988'),
            const SizedBox(width: 10),
            _reach('Text 988', 'sms:988'),
          ]),
        ]),
      ),
    ]);
  }
}
