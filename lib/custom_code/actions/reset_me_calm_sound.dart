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

// Set your action name, define your arguments and return parameter,

import '/custom_code/actions/soundscape_stop_all.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Plays (true) or stops (false) the soft ambient loop for the Reset Me page.
/// Returns true when the sound is playing.
Future<bool> resetMeCalmSound(bool play) async {
  final engine = SoundscapeEngine.instance;

  if (!play) {
    engine.setLayerEnabled('ambient', false);
    engine.mixPlaying.value = false;
    return false;
  }

  try {
    if (!engine.hasLayer('ambient')) {
      final snap = await FirebaseFirestore.instance
          .collection('soundscapeTracks')
          .where('kind', isEqualTo: 'layer')
          .where('layer_key', isEqualTo: 'ambient')
          .where('is_active', isEqualTo: true)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return false;
      final url = (snap.docs.first.data()['audio_url'] ?? '').toString();
      await engine.setLayer('ambient', url);
    }
    if (!engine.hasLayer('ambient')) return false;

    // Play only the ambient layer, not the other mixer layers.
    engine.mixPlaying.value = true;
    engine.setLayerEnabled('ambient', true);
    return true;
  } catch (_) {
    return false;
  }
}
// and then add the boilerplate code using the `</>` button on the right!
