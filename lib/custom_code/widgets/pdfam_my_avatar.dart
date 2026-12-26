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

import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// The member's own round avatar. Tap = photo picker straight away; a small
/// gold camera badge marks it as editable. Size comes from height (default 56).
class PdfamMyAvatar extends StatefulWidget {
  const PdfamMyAvatar({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<PdfamMyAvatar> createState() => _PdfamMyAvatarState();
}

class _PdfamMyAvatarState extends State<PdfamMyAvatar> {
  static const _gold = Color(0xFFD4AF37);
  bool _busy = false;

  Future<void> _pick() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _busy) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery, imageQuality: 85, maxWidth: 1024);
      if (picked == null) return;
      setState(() => _busy = true);
      final Uint8List bytes = await picked.readAsBytes();
      final ref = FirebaseStorage.instance.ref(
          'users/$uid/profile/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      final db = FirebaseFirestore.instance;
      await db.collection('users').doc(uid).update({'photo_url': url});
      try {
        await db
            .collection('publicProfiles')
            .doc(uid)
            .set({'photo_url': url}, SetOptions(merge: true));
      } catch (_) {}
      messenger.showSnackBar(
          const SnackBar(content: Text('Profile photo updated.')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not update your photo. Please try again.')));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final size = widget.height ?? widget.width ?? 56.0;
    final badge = size * 0.34 < 20 ? 20.0 : size * 0.34;
    return Semantics(
      button: true,
      label: 'Change profile photo',
      child: SizedBox(
        width: size,
        height: size,
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: uid == null
              ? null
              : FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .snapshots(),
          builder: (ctx, s) {
            final url = (s.data?.data()?['photo_url'] ?? '').toString();
            return GestureDetector(
              onTap: _pick,
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1C3A70),
                      border: Border.all(color: _gold, width: 1.5),
                      image: url.isEmpty
                          ? null
                          : DecorationImage(
                              image: NetworkImage(url), fit: BoxFit.cover)),
                  child: url.isEmpty
                      ? Icon(Icons.person, color: _gold, size: size * 0.5)
                      : null,
                ),
                if (_busy)
                  const Positioned.fill(
                      child: Center(
                          child: CircularProgressIndicator(color: _gold))),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: badge,
                    height: badge,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _gold,
                        border: Border.all(
                            color: const Color(0xFF060E1F), width: 2)),
                    child: Icon(Icons.photo_camera,
                        size: badge * 0.55, color: const Color(0xFF060E1F)),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
}
