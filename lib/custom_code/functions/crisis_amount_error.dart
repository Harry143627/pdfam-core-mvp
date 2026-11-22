import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;
import '/flutter_flow/custom_functions.dart';
import '/flutter_flow/lat_lng.dart';
import '/flutter_flow/place.dart';
import '/flutter_flow/uploaded_file.dart';
import '/backend/backend.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import '/flutter_flow/ff_builtin_enums.dart';
import '/auth/firebase_auth/auth_util.dart';

/// Returns an error message for the crisis amount, or empty.
String? crisisAmountError(
  String? requestType,
  String? amountText,
) {
  final t = requestType ?? '';
  final d = double.tryParse(
      (amountText ?? '').replaceAll('\$', '').replaceAll(',', '').trim());
  if (t == 'Crisis grant' && (d == null || d <= 0)) {
    return 'Enter the amount you are requesting';
  }
  if (d != null && d > 5000) {
    return 'The maximum request is \$5,000';
  }
  if (d != null && d < 0) {
    return 'Enter a valid amount';
  }
  return '';
}
