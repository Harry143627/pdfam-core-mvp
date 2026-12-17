// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> createPublicProfile(String? handle) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null || uid.isEmpty) return;
  final db = FirebaseFirestore.instance;
  await db.collection('publicProfiles').doc(uid).set({
    'uid': uid,
    'handle': handle ?? '',
    'member_since': FieldValue.serverTimestamp()
  });
  final ref = db.collection('profileSettings').doc(uid);
  await ref.set({'onboardingDone': false}, SetOptions(merge: true));
}
