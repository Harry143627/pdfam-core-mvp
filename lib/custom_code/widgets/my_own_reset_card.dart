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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    if (_uid == null) return const SizedBox.shrink();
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
            Row(children: [
              Icon(Icons.lock_outline, size: 16, color: theme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text('My own reset',
                    style: _t(17, theme.primaryText, w: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 4),
            Text(
                'Private to you. Add a comfort photo, a short video (up to 30 seconds), a voice note, or a calming song link.',
                style: _t(13, theme.secondaryText)),
            for (var i = 0; i < _items.length; i++) _row(theme, i, _items[i]),
            const SizedBox(height: 12),
            Row(children: [
              _addBtn(theme, Icons.photo_outlined, 'Photo', _addPhoto),
              const SizedBox(width: 8),
              _addBtn(theme, Icons.videocam_outlined, 'Video', _addVideo),
              const SizedBox(width: 8),
              _addBtn(theme, Icons.mic_none, 'Voice note', _addVoice),
              const SizedBox(width: 8),
              _addBtn(theme, Icons.music_note, 'Song link', _addLink),
            ]),
            if (_busy) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                  value: _progress,
                  minHeight: 4,
                  color: theme.primary,
                  backgroundColor: theme.tertiary),
              const SizedBox(height: 4),
              Text(_busyLabel, style: _t(12, theme.secondaryText)),
            ],
            if (!_plus && _items.isNotEmpty) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => pdfamPlans(context),
                child: Text(
                    'Free includes 1 item. Upgrade to Legacy+ for unlimited.',
                    style: _t(12, theme.primary, w: FontWeight.w600)),
              ),
            ],
          ],
        ),
      ),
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
          style: TextStyle(color: Colors.white70, fontFamily: 'Inter'));
    }
    if (widget.kind == 'photo') {
      return InteractiveViewer(
        child: Image.network(widget.url,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Text(
                'This photo could not be loaded.',
                style: TextStyle(color: Colors.white70, fontFamily: 'Inter'))),
      );
    }
    if (widget.kind == 'video') {
      final c = _video;
      if (c == null || !c.value.isInitialized) {
        return const CircularProgressIndicator(color: Color(0xFFE5C185));
      }
      return GestureDetector(
        onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
        child: AspectRatio(
            aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
      );
    }
    final a = _audio;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.mic_none, size: 72, color: Color(0xFFE5C185)),
      const SizedBox(height: 16),
      Text(widget.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.white,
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
              color: const Color(0xFFE5C185),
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
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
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
    const gold = Color(0xFFE5C185);
    return Theme(
      data: Theme.of(context).copyWith(
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: gold)),
      ),
      child: AlertDialog(
        backgroundColor: backgroundColor ?? const Color(0xFF161D45),
        surfaceTintColor: Colors.transparent,
        shape: shape ??
            RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: gold.withOpacity(0.5))),
        titleTextStyle: const TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
        contentTextStyle: const TextStyle(color: Colors.white70, fontSize: 14),
        title: title,
        content: content,
        actions: actions,
      ),
    );
  }
}
