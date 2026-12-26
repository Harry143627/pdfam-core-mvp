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

import 'package:cloud_functions/cloud_functions.dart';
import '/custom_code/widgets/profile_sections.dart';
import '/custom_code/widgets/plan_comparison.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'dart:typed_data';
import '/custom_code/actions/demo_guard.dart';
import '/custom_code/widgets/cherished_moments_carousel.dart';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

/// Private Vault: live storage bar, photo grid and documents, all read from
/// users/{uid}/vaultPhotos. Photos -> Storage users/{uid}/vault/photos/...,
/// documents -> users/{uid}/vault/documents/...
class VaultPhotosGrid extends StatefulWidget {
  const VaultPhotosGrid({super.key, this.width, this.height, this.collection});

  final String? collection;
  final double? width;
  final double? height;

  @override
  State<VaultPhotosGrid> createState() => _VaultPhotosGridState();
}

class _VaultPhotosGridState extends State<VaultPhotosGrid> {
  double? _progress;
  String _busyLabel = '';

  static const labels = ['Photos', 'Voice Notes', 'Letters', 'Documents'];
  static const _titles = [
    'Family Photos',
    'Voice Notes',
    'Keepsake Letters',
    'Documents'
  ];
  static const _units = ['memories', 'recordings', 'letters', 'files'];
  static const prompts = [
    'Add your first family photo. Only you can see it.',
    'Record a short message for someone you love.',
    'Write a letter to be opened someday.',
    'Keep important papers safe in one place.',
  ];
  static const icons = [
    Icons.photo_library_outlined,
    Icons.mic_none,
    Icons.mail_outline,
    Icons.description_outlined,
  ];
  Widget _sampleTile(
          String key, String label, String? file, VoidCallback replace) =>
      Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          clipBehavior: Clip.antiAlias,
          decoration: pdfamSampleBox(),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 92,
              child: Stack(fit: StackFit.expand, children: [
                if (file != null)
                  Image.network(pdfamSampleUrl(file), fit: BoxFit.cover)
                else
                  const Icon(Icons.graphic_eq,
                      color: Color(0xFFD4AF37), size: 48),
                Positioned(left: 6, top: 6, child: pdfamSamplePill('Sample')),
              ]),
            ),
            SizedBox(
              height: 38,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 4, 0),
                child: Text(label,
                    maxLines: 2,
                    style: const TextStyle(
                        color: Color(0xFFF5F1E6), fontSize: 11.5)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                pdfamSampleAction(Icons.swap_horiz, 'Replace', replace,
                    iconOnly: true),
                pdfamSampleAction(Icons.delete_outline, 'Delete',
                    () => PdfamSampleStore.dismiss(key),
                    iconOnly: true),
              ]),
            ),
          ]),
        ),
      );

  Widget _sampleVault(List<List<Object?>> groups) =>
      PdfamSamplesOn(builder: (context, show) {
        PdfamSampleStore.real('photos', groups[0].isNotEmpty);
        PdfamSampleStore.real('vault_voice', groups[1].isNotEmpty);
        PdfamSampleStore.real('vault_letters', groups[2].isNotEmpty);
        final tiles = [
          if (show('photos'))
            _sampleTile('photos', 'Family Photos', 'sample_vault_photos.jpg',
                _addPhoto),
          if (show('vault_voice'))
            _sampleTile('vault_voice', 'Voice Notes', null,
                () => _addDocument(voice: true)),
          if (show('vault_letters'))
            _sampleTile('vault_letters', 'Keepsake Letters',
                'sample_vault_letters.jpg', _letter),
        ];
        if (tiles.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            pdfamSampleHeading(
                'Private Vault (Sample \u2014 Only visible to you)'),
            Row(children: [
              ...tiles,
              for (var i = tiles.length; i < 3; i++) const Spacer(),
            ]),
          ]),
        );
      });

  int group(Map<String, dynamic> d) {
    if (d['type'] == 'photo') return 0;
    final path = (d['storage_path'] ?? '').toString().split('/').last;
    if (d['type'] == 'voice' ||
        d['type'] == 'voice_note' ||
        path.startsWith('voice-')) return 1;
    if (d['type'] == 'letter' || path.startsWith('letter-')) return 2;
    return 3;
  }

  Widget tile(FlutterFlowTheme theme, int i, int count) => Expanded(
        child: AspectRatio(
          aspectRatio: 1.08,
          child: Material(
            color: theme.secondaryBackground,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.pushNamed(
                'VaultCollectionPage',
                queryParameters: {'collectionName': labels[i]},
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold.withOpacity(0.35)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _gold.withOpacity(0.30),
                              _gold.withOpacity(0.08)
                            ]),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _gold.withOpacity(0.45)),
                      ),
                      child: Icon(icons[i], size: 28, color: _gold),
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _titles[i],
                        maxLines: 1,
                        softWrap: false,
                        style: _t(12, theme.primaryText, w: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count ${_units[i]}',
                      style: _t(12, theme.secondaryText),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  Future<void> _letter() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final uid = _uid;
    if (uid == null || _progress != null) return;
    String title = '', body = '';
    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: const Text('Write a letter'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Title'),
                onChanged: (v) => title = v.trim(),
              ),
              TextField(
                minLines: 5,
                maxLines: 12,
                maxLength: 12000,
                decoration: const InputDecoration(labelText: 'Letter'),
                onChanged: (v) => body = v.trim(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (body.isNotEmpty) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (done != true || !mounted || uid != _uid) return;
    setState(() {
      _progress = 0;
      _busyLabel = 'Saving letter';
    });
    try {
      final bytes = Uint8List.fromList(utf8.encode(body));
      final ref = FirebaseStorage.instance.ref(
        'users/$uid/vault/documents/letter-${DateTime.now().millisecondsSinceEpoch}.txt',
      );
      await pdfamVaultStore(
        path: ref.fullPath,
        bytes: bytes.length,
        name: title.isEmpty ? 'My letter' : title,
        source: 'vault',
        put: () => ref.putData(
          bytes,
          SettableMetadata(contentType: 'text/plain; charset=utf-8'),
        ),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pdfamVaultError(e))),
        );
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        color: color,
        fontWeight: w,
      );

  static const Color _gold = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('registerVaultUpload')
        .call({'op': 'sync'}).then((_) {}, onError: (_) {});
  }

  String _usedText(int bytes, int limit) {
    final cap = '${limit ~/ (1024 * 1024 * 1024)} GB';
    if (bytes <= 0) return '0 GB of $cap used';
    const gb = 1024 * 1024 * 1024;
    if (bytes >= gb) {
      return '${(bytes / gb).toStringAsFixed(1)} GB of $cap used';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB of $cap used';
  }

  Widget _usageBar(FlutterFlowTheme theme, String uid, int fallback) {
    final db = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('accountTiers').doc(uid).snapshots(),
      builder: (context, t) =>
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: db
            .collection('users')
            .doc(uid)
            .collection('meta')
            .doc('vaultUsage')
            .snapshots(),
        builder: (context, u) {
          final plus =
              pdfamHasPlus((t.data?.data()?['tier'] ?? 'free').toString());
          final limit = (plus ? 25 : 1) * 1024 * 1024 * 1024;
          final used =
              ((u.data?.data()?['bytesUsed'] as num?)?.toInt()) ?? fallback;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  color: _gold,
                  backgroundColor: theme.tertiary,
                  value: (used / limit).clamp(0.0, 1.0),
                ),
              ),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                    child: Text(
                        !plus && used > limit
                            ? '${_usedText(used, limit)} \u00b7 uploads paused'
                            : _usedText(used, limit),
                        style: _t(12, theme.secondaryText))),
                if (!plus)
                  GestureDetector(
                    onTap: () => pdfamPlans(context),
                    child: Text('Upgrade for 25 GB',
                        style: _t(12, _gold, w: FontWeight.w700)),
                  ),
              ]),
            ],
          );
        },
      ),
    );
  }

  String _sizeText(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).ceil()} KB';
  }

  Future<void> _addPhoto() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    if (_progress != null) return;
    setState(() {
      _progress = 0;
      _busyLabel = 'Uploading photo';
    });
    await pdfamPickAndUploadPhoto(
      context,
      source: 'vault',
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    if (mounted) setState(() => _progress = null);
  }

  Future<void> _addDocument({bool? voice}) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final uid = _uid;
    if (uid == null || _progress != null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final audio = voice ?? widget.collection == 'Voice Notes';
      final res = await FilePicker.platform.pickFiles(
        type: audio ? FileType.audio : FileType.any,
        withData: kIsWeb,
      );
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      final path = kIsWeb ? null : f.path;
      if (!kIsWeb && path == null) return;
      if (kIsWeb && f.bytes == null) return;
      if (f.size > kPdfamMaxUploadBytes) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Files must be 200 MB or smaller.')),
        );
        return;
      }
      setState(() {
        _progress = 0;
        _busyLabel = audio ? 'Uploading voice note' : 'Uploading document';
      });
      final millis = DateTime.now().millisecondsSinceEpoch;
      final safe = f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final storagePath =
          'users/$uid/vault/documents/${audio ? 'voice-' : ''}${millis}_$safe';
      final ref = FirebaseStorage.instance.ref(storagePath);
      await pdfamVaultStore(
        path: storagePath,
        bytes: f.size,
        name: f.name,
        source: 'vault',
        put: () async {
          final task =
              (kIsWeb ? ref.putData(f.bytes!) : ref.putFile(File(path!)));
          task.snapshotEvents.listen((s) {
            if (s.totalBytes > 0 && mounted) {
              setState(() => _progress = s.bytesTransferred / s.totalBytes);
            }
          });
          await task;
        },
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(pdfamVaultError(e))));
    }
    if (mounted) setState(() => _progress = null);
  }

  Future<void> _deleteDoc(DocumentSnapshot<Map<String, dynamic>> d) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: const Text('Delete this file?'),
        content: const Text('It will be removed from your private vault.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('deleteVaultItem')
          .call({'id': d.id});
    } catch (_) {}
  }

  Widget _addBtn(
    FlutterFlowTheme theme,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: PdfamTapEffect(
        onTap: onTap,
        borderRadius: 14.0,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: _gold.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold.withOpacity(0.7)),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _gold, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: _t(14, _gold, w: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final uid = _uid;
    if (uid == null) return const SizedBox.shrink();
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('vaultPhotos')
            .snapshots(),
        builder: (context, snap) {
          final everything = [...(snap.data?.docs ?? [])];
          // Reset Me files live in the member's vault folder and count toward
          // the quota, but they are not vault items.
          final all =
              everything.where((d) => d.data()['source'] != 'reset').toList();
          all.sort((a, b) {
            final ta = a.data()['created_at'];
            final tb = b.data()['created_at'];
            final da = ta is Timestamp ? ta.millisecondsSinceEpoch : 1 << 62;
            final db = tb is Timestamp ? tb.millisecondsSinceEpoch : 1 << 62;
            return db.compareTo(da);
          });

          if (snap.hasError)
            return Text(
              'Unable to open your vault. Please try again.',
              style: _t(14, theme.secondaryText),
            );
          if (!snap.hasData)
            return LinearProgressIndicator(color: theme.primary);
          final index = labels.indexOf(widget.collection ?? '');
          final current = index < 0 ? 0 : index;
          final normal = index < 0;
          final groups = [
            for (int i = 0; i < 4; i++)
              all.where((d) => group(d.data()) == i).toList(),
          ];
          final photos =
              current == 0 ? groups.first : groups.first.take(0).toList();
          final docs = current != 0 ? groups[current] : groups[3];
          final used = everything.fold<int>(
            0,
            (n, d) => n + ((d.data()['size_bytes'] as num?)?.toInt() ?? 0),
          );
          final add = current == 0
              ? _addPhoto
              : current == 2
                  ? _letter
                  : _addDocument;
          return PdfamSamplesOn(builder: (context, show) {
            final samples = normal &&
                all.isEmpty &&
                const ['photos', 'vault_voice', 'vault_letters'].any(show);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (samples) ...[
                  _sampleVault(groups),
                  const SizedBox(height: 16),
                  _usageBar(theme, uid, used),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.pushNamed('VaultCollectionPage',
                          queryParameters: {'collectionName': labels[3]}),
                      child: Text('Add a document',
                          style: _t(12.5, theme.primary)),
                    ),
                  ),
                ],
                if (normal && !samples) ...[
                  const SizedBox(height: 12),
                  _usageBar(theme, uid, used),
                  const SizedBox(height: 22),
                  Text(
                    'Collections',
                    style: _t(18, theme.primaryText, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    tile(theme, 0, groups[0].length),
                    const SizedBox(width: 12),
                    tile(theme, 1, groups[1].length),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    tile(theme, 2, groups[2].length),
                    const SizedBox(width: 12),
                    tile(theme, 3, groups[3].length),
                  ]),
                ],
                if (!samples && groups[current].isEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: theme.secondaryBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(icons[current], color: theme.primary, size: 32),
                        const SizedBox(height: 14),
                        Text(
                          prompts[current],
                          textAlign: TextAlign.center,
                          style: _t(16, theme.primaryText),
                        ),
                        const SizedBox(height: 16),
                        Row(children: [_addBtn(theme, Icons.add, 'Add', add)]),
                      ],
                    ),
                  )
                else if (!normal)
                  Row(
                    children: [
                      _addBtn(theme, Icons.add, 'Add', add),
                    ],
                  ),
                if (_progress != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '$_busyLabel ${((_progress ?? 0) * 100).round()}%',
                    style: _t(12, theme.secondaryText),
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: (_progress ?? 0) > 0 ? _progress : null,
                    color: theme.primary,
                    backgroundColor: theme.tertiary,
                  ),
                ],
                const SizedBox(height: 16),
                if (photos.isNotEmpty) ...[
                  Text(
                    'Photos',
                    style: _t(16, theme.primaryText, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: photos.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemBuilder: (context, i) {
                      final d = photos[i];
                      return PdfamTapEffect(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            fullscreenDialog: true,
                            builder: (_) => PdfamVaultPhotoViewer(doc: d),
                          ),
                        ),
                        borderRadius: 12.0,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl: (d.data()['url'] ?? '').toString(),
                            fit: BoxFit.cover,
                            memCacheWidth: 400,
                            placeholder: (_, __) =>
                                Container(color: theme.tertiary),
                            errorWidget: (_, __, ___) => Container(
                              color: theme.tertiary,
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: theme.secondaryText,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                if (docs.isNotEmpty) ...[
                  Text(
                    normal ? 'Documents' : labels[current],
                    style: _t(16, theme.primaryText, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  for (final d in docs)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: theme.secondaryBackground,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Color(0xFFF5F1E6).withOpacity(0.06)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.description_outlined,
                              color: theme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PdfamTapEffect(
                              onTap: () => launchUrl(
                                Uri.parse((d.data()['url'] ?? '').toString()),
                                mode: LaunchMode.inAppBrowserView,
                              ),
                              borderRadius: 14.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (d.data()['name'] ?? 'Document').toString(),
                                    maxLines: 2,
                                    style: _t(
                                      14,
                                      theme.primaryText,
                                      w: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    _sizeText(
                                      ((d.data()['size_bytes'] ?? 0) as num)
                                          .toInt(),
                                    ),
                                    style: _t(12, theme.secondaryText),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _deleteDoc(d),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (normal) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _addBtn(theme, Icons.add, 'Add photo', _addPhoto),
                      const SizedBox(width: 10),
                      _addBtn(theme, Icons.add, 'Add voice note',
                          () => _addDocument(voice: true)),
                    ],
                  ),
                ],
                if (normal) ...[
                  const SizedBox(height: 22),
                  Text('Personal Reset Corner',
                      style: _t(18, theme.primaryText, w: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.secondaryBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _gold.withOpacity(0.35)),
                    ),
                    child: Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=300&q=70',
                          width: 78,
                          height: 78,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                              width: 78,
                              height: 78,
                              color: theme.tertiary,
                              child: Icon(Icons.spa_outlined, color: _gold)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('My Own Reset',
                                style: _t(16, theme.primaryText,
                                    w: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text('Your own videos, voice notes and playlist',
                                style: _t(12, theme.secondaryText)),
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: () => context.pushNamed('ResetMePage'),
                              child: Container(
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                    color: _gold,
                                    borderRadius: BorderRadius.circular(12)),
                                child: Text('Open Calm Corner',
                                    style: _t(14, const Color(0xFF060E1F),
                                        w: FontWeight.w800)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height: 120),
              ],
            );
          });
        },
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
