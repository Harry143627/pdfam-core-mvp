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

import 'package:google_fonts/google_fonts.dart';

const _dGold = Color(0xFFD4AF37);
const _dNavy = Color(0xFF060E1F);
const _dText = Color(0xFFF5F1E6);
const _dMuted = Color(0xFFB9C2D6);
const _dRed = Color(0xFFE57373);

/// Navy glass card with a gold border, used by every popup.
class _DialogCard extends StatelessWidget {
  const _DialogCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1B3158), Color(0xFF0C224A), _dNavy],
              stops: [0, 0.08, 1]),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _dGold),
        ),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children),
      );
}

Widget _dialogTitle(Widget title) => DefaultTextStyle(
      style: GoogleFonts.playfairDisplay(
          color: _dGold, fontSize: 20, fontWeight: FontWeight.w700),
      textAlign: TextAlign.center,
      child: title,
    );

Widget _dialogText(Widget content) => DefaultTextStyle(
      style: const TextStyle(
          color: _dMuted, fontSize: 14.5, height: 1.4, fontFamily: 'Roboto'),
      textAlign: TextAlign.center,
      child: content,
    );

/// Gold filled (main action) or outlined button. Labels scale, never cut off.
Widget _dialogButton(Widget label, VoidCallback? onTap,
    {bool filled = false, bool destructive = false}) {
  final color = destructive ? _dRed : (filled ? _dNavy : _dGold);
  return Opacity(
    opacity: onTap == null ? 0.5 : 1,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 46,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          gradient: filled && !destructive
              ? const LinearGradient(
                  colors: [Color(0xFFE8C96A), _dGold, Color(0xFFB8932A)])
              : null,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _dGold),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: DefaultTextStyle(
            style: TextStyle(
                color: color,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                fontFamily: 'Roboto'),
            child: IconTheme(
                data: IconThemeData(color: color, size: 18), child: label),
          ),
        ),
      ),
    ),
  );
}

final _destructive =
    RegExp(r'delete|remove|unlink|block|reset|^end\b', caseSensitive: false);

/// Takes the same title, content and actions as AlertDialog, in PDFAM style.
class PdfamDialog extends StatelessWidget {
  const PdfamDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.backgroundColor,
    this.surfaceTintColor,
    this.shape,
    this.titleTextStyle,
    this.contentTextStyle,
    this.insetPadding,
    this.contentPadding,
    this.actionsAlignment,
    this.scrollable,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  // Accepted so AlertDialog calls can switch over unchanged; the style is fixed.
  final Color? backgroundColor;
  final Color? surfaceTintColor;
  final ShapeBorder? shape;
  final TextStyle? titleTextStyle;
  final TextStyle? contentTextStyle;
  final EdgeInsets? insetPadding;
  final EdgeInsetsGeometry? contentPadding;
  final MainAxisAlignment? actionsAlignment;
  final bool? scrollable;

  Widget _restyle(Widget a, bool filled) {
    if (a is! ButtonStyleButton) return a;
    final label = a.child ?? const SizedBox();
    final text = label is Text ? (label.data ?? '') : '';
    return _dialogButton(
        label is Text ? Text(text, maxLines: 1) : label, a.onPressed,
        filled: filled, destructive: filled && _destructive.hasMatch(text));
  }

  @override
  Widget build(BuildContext context) {
    final a = actions ?? const <Widget>[];
    final buttons = [
      for (var i = 0; i < a.length; i++) _restyle(a[i], i == a.length - 1)
    ];
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: _DialogCard(children: [
        if (title != null) _dialogTitle(title!),
        if (content != null) ...[
          const SizedBox(height: 12),
          Flexible(child: SingleChildScrollView(child: _dialogText(content!))),
        ],
        if (buttons.isNotEmpty) const SizedBox(height: 18),
        if (buttons.length == 2)
          Row(children: [
            Expanded(child: buttons[0]),
            const SizedBox(width: 10),
            Expanded(child: buttons[1]),
          ])
        else
          for (final b in buttons.reversed)
            Padding(padding: const EdgeInsets.only(top: 6), child: b),
      ]),
    );
  }
}

/// Yes/no question. Returns true only when the confirm button is tapped.
Future<bool> pdfamConfirm(BuildContext context,
    {required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    bool isDestructive = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x99000000),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: PdfamConfirmDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          cancelLabel: cancelLabel,
          isDestructive: isDestructive),
    ),
  );
  return ok == true;
}

/// The reusable confirm card. Pops true (confirm) or false (cancel).
class PdfamConfirmDialog extends StatelessWidget {
  const PdfamConfirmDialog({
    super.key,
    this.width,
    this.height,
    this.title,
    this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.isDestructive,
  });

  final double? width;
  final double? height;
  final String? title;
  final String? message;
  final String? confirmLabel;
  final String? cancelLabel;
  final bool? isDestructive;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: _DialogCard(children: [
          _dialogTitle(Text(title ?? 'Are you sure?')),
          const SizedBox(height: 12),
          _dialogText(Text(message ?? '')),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
                child: _dialogButton(Text(cancelLabel ?? 'Cancel', maxLines: 1),
                    () => Navigator.of(context).pop(false))),
            const SizedBox(width: 10),
            Expanded(
                child: _dialogButton(Text(confirmLabel ?? 'OK', maxLines: 1),
                    () => Navigator.of(context).pop(true),
                    filled: true, destructive: isDestructive == true)),
          ]),
        ]),
      );
}
