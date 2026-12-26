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
import 'package:cloud_functions/cloud_functions.dart';
import '/custom_code/actions/demo_guard.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

const int kPdfamMaxUploadBytes = 200 * 1024 * 1024;

String pdfamVaultError(Object e) =>
    e is FirebaseFunctionsException && (e.message ?? '').isNotEmpty
        ? e.message!
        : 'Could not save that file. Please try again.';

/// Reserves space (registerVaultUpload), runs [put], then finishes. Storage
/// is checked server side: Free 1 GB, Legacy+ 25 GB, 200 MB per file.
Future<void> pdfamVaultStore({
  required String path,
  required int bytes,
  required String name,
  required String source,
  required Future<void> Function() put,
}) async {
  final fn = FirebaseFunctions.instanceFor(region: 'us-central1')
      .httpsCallable('registerVaultUpload');
  final args = <String, dynamic>{
    'path': path,
    'bytes': bytes,
    'name': name,
    'source': source
  };
  await fn.call({...args, 'op': 'reserve'});
  try {
    await put();
    await fn.call({...args, 'op': 'finish'});
  } catch (e) {
    try {
      await fn.call({...args, 'op': 'cancel'});
    } catch (_) {}
    rethrow;
  }
}

/// Picks a photo from the gallery and saves it privately for the signed-in
/// member: Storage users/{uid}/vault/photos/{millis}.jpg plus a
/// users/{uid}/vaultPhotos doc. Returns true when a photo was added.
Future<bool> pdfamPickAndUploadPhoto(
  BuildContext context, {
  required String source,
  void Function(double progress)? onProgress,
}) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return false;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 2000,
    );
    if (picked == null) return false;
    final Uint8List bytes = await picked.readAsBytes();
    if (bytes.length > kPdfamMaxUploadBytes) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Photos must be 200 MB or smaller.')));
      return false;
    }
    final millis = DateTime.now().millisecondsSinceEpoch;
    final path = 'users/$uid/vault/photos/$millis.jpg';
    final ref = FirebaseStorage.instance.ref(path);
    await pdfamVaultStore(
      path: path,
      bytes: bytes.length,
      name: picked.name,
      source: source,
      put: () async {
        final task =
            ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
        task.snapshotEvents.listen((s) {
          if (s.totalBytes > 0) {
            onProgress?.call(s.bytesTransferred / s.totalBytes);
          }
        });
        await task;
      },
    );
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(pdfamVaultError(e))));
    return false;
  }
}

/// Full-screen photo with a Delete button (removes the Storage file and doc).
class PdfamVaultPhotoViewer extends StatelessWidget {
  const PdfamVaultPhotoViewer({super.key, required this.doc});

  final DocumentSnapshot<Map<String, dynamic>> doc;

  Future<void> _delete(BuildContext context) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PdfamAlert(
        title: const Text('Delete this photo?'),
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
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('deleteVaultItem')
          .call({'id': doc.id});
    } catch (_) {}
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final url = (doc.data()?['url'] ?? '').toString();
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, __) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Color(0x8AF5F1E6),
                      size: 48),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Color(0xFFF5F1E6)),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _delete(context),
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.redAccent),
                    label: const Text('Delete',
                        style: TextStyle(color: Colors.redAccent)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dashboard "Cherished Moments": horizontal carousel of the member's private
/// vault photos plus an "Add photo" tile.
class CherishedMomentsCarousel extends StatefulWidget {
  const CherishedMomentsCarousel({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<CherishedMomentsCarousel> createState() =>
      _CherishedMomentsCarouselState();
}

class _CherishedMomentsCarouselState extends State<CherishedMomentsCarousel> {
  double? _progress;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Future<void> _add() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    if (_progress != null) return;
    setState(() => _progress = 0);
    await pdfamPickAndUploadPhoto(
      context,
      source: 'cherished_moments',
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    if (mounted) setState(() => _progress = null);
  }

  Widget _addTile(FlutterFlowTheme theme) {
    final busy = _progress != null;
    return PdfamTapEffect(
      onTap: _add,
      borderRadius: 16.0,
      child: Container(
        width: 112,
        height: 112,
        decoration: BoxDecoration(
          color: theme.tertiary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.primary.withOpacity(0.5)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy) ...[
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    value: (_progress ?? 0) > 0 ? _progress : null,
                    strokeWidth: 3,
                    color: theme.primary),
              ),
              const SizedBox(height: 8),
              Text('${((_progress ?? 0) * 100).round()}%',
                  style: _t(12, theme.secondaryText)),
            ] else ...[
              Icon(Icons.add, color: theme.primary, size: 30),
              const SizedBox(height: 4),
              Text('Add photo',
                  style: _t(12, theme.primary, w: FontWeight.w600)),
            ],
          ],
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
            .where('type', isEqualTo: 'photo')
            .snapshots(),
        builder: (context, snap) {
          final docs = [...(snap.data?.docs ?? [])]
            ..removeWhere((d) => d.data()['source'] == 'reset');
          docs.sort((a, b) {
            final ta = a.data()['created_at'];
            final tb = b.data()['created_at'];
            final da = ta is Timestamp ? ta.millisecondsSinceEpoch : 1 << 62;
            final db = tb is Timestamp ? tb.millisecondsSinceEpoch : 1 << 62;
            return db.compareTo(da);
          });
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: docs.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    if (i == 0) return _addTile(theme);
                    final d = docs[i - 1];
                    final url = (d.data()['url'] ?? '').toString();
                    return PdfamTapEffect(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          fullscreenDialog: true,
                          builder: (_) => PdfamVaultPhotoViewer(doc: d),
                        ),
                      ),
                      borderRadius: 16.0,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          width: 112,
                          height: 112,
                          child: CachedNetworkImage(
                            imageUrl: url,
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
                      ),
                    );
                  },
                ),
              ),
              if (snap.connectionState != ConnectionState.waiting &&
                  docs.isEmpty) ...[
                const SizedBox(height: 10),
                Text(
                    'Add your first cherished moment. Tap + to save a photo privately to your Vault.',
                    style: _t(13, theme.secondaryText)),
              ],
            ],
          );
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
