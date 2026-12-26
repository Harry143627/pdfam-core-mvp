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

/// Profile: tappable round avatar with a small gold camera badge. Picks a photo,
/// uploads it to the member's own Storage folder and saves the URL on the profile.
class ProfileAvatarPicker extends StatefulWidget {
  const ProfileAvatarPicker({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<ProfileAvatarPicker> createState() => _ProfileAvatarPickerState();
}

class _ProfileAvatarPickerState extends State<ProfileAvatarPicker> {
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
    return SizedBox(
      width: 104,
      height: 104,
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
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF1C3A70),
                    border: Border.all(color: _gold, width: 2),
                    image: url.isEmpty
                        ? null
                        : DecorationImage(
                            image: NetworkImage(url), fit: BoxFit.cover)),
                child: url.isEmpty
                    ? const Icon(Icons.person, color: _gold, size: 52)
                    : null,
              ),
              if (_busy)
                const Positioned.fill(
                    child:
                        Center(child: CircularProgressIndicator(color: _gold))),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _gold,
                      border:
                          Border.all(color: const Color(0xFF060E1F), width: 2)),
                  child: const Icon(Icons.photo_camera,
                      size: 17, color: Color(0xFF060E1F)),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}
