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

import '/auth/firebase_auth/auth_util.dart';
import 'package:go_router/go_router.dart';

class HomePortrait extends StatelessWidget {
  const HomePortrait({super.key, this.width, this.height});
  final double? width, height;
  String get currentUserPhoto {
    final profile = currentUserDocument?.profileImageUrl ?? '';
    return profile.isEmpty ? (currentUserDocument?.photoUrl ?? '') : profile;
  }

  @override
  Widget build(BuildContext context) => AuthUserStreamWidget(
      builder: (_) => Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
              tooltip: 'Profile',
              onPressed: () => context.pushNamed('ProfilePage'),
              icon: CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xffE5C185),
                  foregroundImage: currentUserPhoto.isEmpty
                      ? null
                      : NetworkImage(currentUserPhoto),
                  child: const Icon(Icons.person, color: Color(0xff0b1030))))));
}
