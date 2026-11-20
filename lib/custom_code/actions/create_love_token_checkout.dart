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

import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';

Future<String> createLoveTokenCheckout(
  String? recipientHandle,
  int? amountCents,
  String? note,
  bool? donorCoversFee,
) async {
  try {
    final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('createLoveTokenCheckout');
    final result = await callable.call(<String, dynamic>{
      'recipientHandle': recipientHandle ?? '',
      'amountCents': amountCents ?? 0,
      'note': note ?? '',
      'donorCoversFee': donorCoversFee ?? false,
    });
    return jsonEncode(result.data);
  } on FirebaseFunctionsException catch (e) {
    return jsonEncode({'error': e.message ?? e.code});
  } catch (e) {
    return jsonEncode({'error': 'Request failed: ' + e.toString()});
  }
}
