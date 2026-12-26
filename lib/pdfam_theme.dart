// Copied into lib/ by pdfam_ensure_native.ps1 after every FlutterFlow export.
// Keeps every popup, sheet, menu, snackbar and picker navy and gold.
import 'package:flutter/material.dart';

const _gold = Color(0xFFD4AF37);
const _navy = Color(0xFF060E1F);
const _card = Color(0xFF0F2A5C);
const _text = Color(0xFFF5F1E6);
const _muted = Color(0xFFB9C2D6);

ThemeData pdfamTheme() {
  final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0x80D4AF37)));
  const scheme = ColorScheme.dark(
    primary: _gold,
    onPrimary: _navy,
    secondary: _gold,
    onSecondary: _navy,
    surface: _navy,
    onSurface: _text,
    error: Color(0xFFE57373),
  );
  return ThemeData(
    brightness: Brightness.dark,
    useMaterial3: false,
    colorScheme: scheme,
    primaryColor: _gold,
    scaffoldBackgroundColor: _navy,
    canvasColor: _navy,
    cardColor: _card,
    dialogBackgroundColor: _navy,
    dividerColor: const Color(0x33D4AF37),
    dialogTheme: DialogThemeData(
      backgroundColor: _navy,
      barrierColor: const Color(0x99000000),
      shape: rounded,
      titleTextStyle: const TextStyle(
          color: _gold, fontSize: 20, fontWeight: FontWeight.w700),
      contentTextStyle: const TextStyle(color: _muted, fontSize: 14.5),
    ),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: _gold)),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: _card,
      contentTextStyle: const TextStyle(color: _gold, fontSize: 14),
      actionTextColor: _text,
      behavior: SnackBarBehavior.floating,
      shape: rounded,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF0C224A),
      modalBackgroundColor: Color(0xFF0C224A),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          side: BorderSide(color: Color(0x80D4AF37))),
    ),
    popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFF0C224A),
        shape: rounded,
        textStyle: const TextStyle(color: _text)),
    datePickerTheme: DatePickerThemeData(
        backgroundColor: _navy,
        headerBackgroundColor: _card,
        headerForegroundColor: _gold,
        shape: rounded),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: _navy,
      dialBackgroundColor: _card,
      dialHandColor: _gold,
      hourMinuteColor: _card,
      hourMinuteTextColor: _text,
      dialTextColor: _text,
      shape: rounded,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: _gold),
    textSelectionTheme: const TextSelectionThemeData(
        cursorColor: _gold, selectionHandleColor: _gold),
  );
}

/// Keeps phone large-text settings from breaking layouts.
Widget pdfamTextClamp(BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
          textScaler: MediaQuery.of(context)
              .textScaler
              .clamp(minScaleFactor: 0.9, maxScaleFactor: 1.15)),
      child: child!,
    );
