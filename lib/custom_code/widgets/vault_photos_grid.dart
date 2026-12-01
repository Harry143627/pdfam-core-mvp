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
  const VaultPhotosGrid({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<VaultPhotosGrid> createState() => _VaultPhotosGridState();
}

class _VaultPhotosGridState extends State<VaultPhotosGrid> {
  static const int _limitBytes = 10 * 1024 * 1024 * 1024; // 10 GB
  double? _progress;
  String _busyLabel = '';

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  String _usedText(int bytes) {
    if (bytes <= 0) return '0 GB of 10 GB used';
    const gb = 1024 * 1024 * 1024;
    if (bytes >= gb) {
      return '${(bytes / gb).toStringAsFixed(1)} GB of 10 GB used';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB of 10 GB used';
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

  Future<void> _addDocument() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final uid = _uid;
    if (uid == null || _progress != null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await FilePicker.platform.pickFiles(withData: kIsWeb);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      final path = f.path;
      if (!kIsWeb && path == null) return;
      if (kIsWeb && f.bytes == null) return;
      if (f.size > kPdfamMaxUploadBytes) {
        messenger.showSnackBar(
            const SnackBar(content: Text('Files must be 15 MB or smaller.')));
        return;
      }
      setState(() {
        _progress = 0;
        _busyLabel = 'Uploading document';
      });
      final millis = DateTime.now().millisecondsSinceEpoch;
      final safe = f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final storagePath = 'users/$uid/vault/documents/${millis}_$safe';
      final ref = FirebaseStorage.instance.ref(storagePath);
      final task = (kIsWeb ? ref.putData(f.bytes!) : ref.putFile(File(path!)));
      task.snapshotEvents.listen((s) {
        if (s.totalBytes > 0 && mounted) {
          setState(() => _progress = s.bytesTransferred / s.totalBytes);
        }
      });
      await task;
      final url = await ref.getDownloadURL();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('vaultPhotos')
          .add(<String, dynamic>{
        'type': 'document',
        'storage_path': storagePath,
        'url': url,
        'size_bytes': f.size,
        'name': f.name,
        'created_at': FieldValue.serverTimestamp(),
        'source': 'vault',
      });
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not save that file. Please try again.')));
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
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this file?'),
        content: const Text('It will be removed from your private vault.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    final path = (d.data()?['storage_path'] ?? '').toString();
    try {
      if (path.isNotEmpty) await FirebaseStorage.instance.ref(path).delete();
    } catch (_) {}
    try {
      await d.reference.delete();
    } catch (_) {}
  }

  Widget _addBtn(
      FlutterFlowTheme theme, IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: PdfamTapEffect(
        onTap: onTap,
        borderRadius: 14.0,
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            color: theme.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: theme.primaryBackground, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      softWrap: false,
                      style:
                          _t(14, theme.primaryBackground, w: FontWeight.w700)),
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
          final all = [...(snap.data?.docs ?? [])];
          all.sort((a, b) {
            final ta = a.data()['created_at'];
            final tb = b.data()['created_at'];
            final da = ta is Timestamp ? ta.millisecondsSinceEpoch : 1 << 62;
            final db = tb is Timestamp ? tb.millisecondsSinceEpoch : 1 << 62;
            return db.compareTo(da);
          });
          final photos = all.where((d) => d.data()['type'] == 'photo').toList();
          final docs =
              all.where((d) => d.data()['type'] == 'document').toList();
          var used = 0;
          for (final d in all) {
            final s = d.data()['size_bytes'];
            if (s is num) used += s.toInt();
          }
          final frac = (used / _limitBytes).clamp(0.0, 1.0);
          final loaded = snap.connectionState != ConnectionState.waiting;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
                    Text('Storage',
                        style: _t(14, theme.primaryText, w: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: frac,
                        minHeight: 8,
                        backgroundColor: theme.tertiary,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(theme.primary),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(_usedText(used), style: _t(12, theme.secondaryText)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _addBtn(theme, Icons.add_photo_alternate_outlined,
                      'Add photo', _addPhoto),
                  const SizedBox(width: 12),
                  _addBtn(theme, Icons.upload_file, 'Add doc', _addDocument),
                ],
              ),
              if (_progress != null) ...[
                const SizedBox(height: 10),
                Text('$_busyLabel… ${((_progress ?? 0) * 100).round()}%',
                    style: _t(12, theme.secondaryText)),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: (_progress ?? 0) > 0 ? _progress : null,
                  color: theme.primary,
                  backgroundColor: theme.tertiary,
                ),
              ],
              const SizedBox(height: 16),
              if (loaded && all.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.secondaryBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Text(
                      'Your vault is empty. Tap + to add a photo or document — only you can see it.',
                      style: _t(14, theme.secondaryText)),
                ),
              if (photos.isNotEmpty) ...[
                Text('Photos',
                    style: _t(16, theme.primaryText, w: FontWeight.w600)),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: photos.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                            child: Icon(Icons.broken_image_outlined,
                                color: theme.secondaryText),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],
              if (docs.isNotEmpty) ...[
                Text('Documents',
                    style: _t(16, theme.primaryText, w: FontWeight.w600)),
                const SizedBox(height: 10),
                for (final d in docs)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: theme.secondaryBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.06)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.description_outlined, color: theme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PdfamTapEffect(
                            onTap: () => launchUrl(
                                Uri.parse((d.data()['url'] ?? '').toString()),
                                mode: LaunchMode.inAppBrowserView),
                            borderRadius: 14.0,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    (d.data()['name'] ?? 'Document').toString(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(14, theme.primaryText,
                                        w: FontWeight.w600)),
                                Text(
                                    _sizeText(
                                        ((d.data()['size_bytes'] ?? 0) as num)
                                            .toInt()),
                                    style: _t(12, theme.secondaryText)),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _deleteDoc(d),
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent, size: 22),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
