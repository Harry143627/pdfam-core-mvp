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

/// Savings percentage label, clamped to 0..100.
String? savingsPercentText(
  double? total,
  double? goal,
) {
  final t = total ?? 0.0;
  final g = goal ?? 0.0;
  if (g <= 0) return '0%';
  final r = t / g;
  final c = r < 0 ? 0.0 : (r > 1 ? 1.0 : r);
  return '${(c * 100).round()}%';
}
