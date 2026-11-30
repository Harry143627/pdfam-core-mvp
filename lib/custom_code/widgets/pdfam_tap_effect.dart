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

import 'package:flutter/services.dart';

/// Reusable tap feedback for PDFAM custom widgets: an ink ripple painted ABOVE
/// the child (so it is visible on filled buttons), a 0.96 press scale (100 ms),
/// a haptic tap ('light' or 'medium'), and, when [onTap] returns a Future, a
/// small spinner over the child while it runs (taps are ignored meanwhile).
class PdfamTapEffect extends StatefulWidget {
  const PdfamTapEffect({
    super.key,
    this.width,
    this.height,
    this.child,
    this.onTap,
    this.borderRadius = 14.0,
    this.haptic = 'light',
  });

  final double? width;
  final double? height;
  final Widget? child;
  final Function()? onTap;
  final double borderRadius;
  final String haptic;

  @override
  State<PdfamTapEffect> createState() => _PdfamTapEffectState();
}

class _PdfamTapEffectState extends State<PdfamTapEffect> {
  bool _pressed = false;
  bool _busy = false;

  Future<void> _handleTap() async {
    if (_busy) return;
    if (widget.haptic == 'medium') {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    final result = widget.onTap?.call();
    if (result is Future) {
      if (mounted) setState(() => _busy = true);
      try {
        await result;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    final enabled = widget.onTap != null && !_busy;
    return AnimatedScale(
      scale: _pressed && enabled ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 100),
      child: Stack(
        children: [
          widget.child ?? const SizedBox.shrink(),
          if (_busy)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: radius,
                child: Container(
                  color: Colors.black.withOpacity(0.35),
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Color(0xFFE5C185)),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: radius,
                splashColor: const Color(0xFFE5C185).withOpacity(0.30),
                highlightColor: const Color(0xFFE5C185).withOpacity(0.15),
                onHighlightChanged: (v) {
                  if (mounted) setState(() => _pressed = v);
                },
                onTap: enabled ? _handleTap : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
