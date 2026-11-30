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

import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';

/// Sanctuary home "Send Love" card: @handle search -> match -> opens
/// SendLoveTokenPage with the recipient pre-selected (amount -> pay next).
class QuickSendLove extends StatefulWidget {
  const QuickSendLove({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<QuickSendLove> createState() => _QuickSendLoveState();
}

class _QuickSendLoveState extends State<QuickSendLove> {
  final TextEditingController _ctrl = TextEditingController();
  bool _busy = false;
  String _message = '';
  Map<String, dynamic>? _match;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String get _clean =>
      _ctrl.text.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();

  Future<void> _find() async {
    final h = _clean;
    if (h.isEmpty) {
      setState(() {
        _match = null;
        _message = 'Type a member\'s @handle first.';
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _message = '';
      _match = null;
    });
    try {
      final res = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('lookupHandle')
          .call(<String, dynamic>{'handle': h});
      final data = Map<String, dynamic>.from((res.data as Map?) ?? {});
      if (!mounted) return;
      if (data['self'] == true) {
        setState(() => _message = 'That\'s your own @handle.');
      } else if (data['found'] == true) {
        setState(() => _match = data);
      } else {
        setState(() => _message = 'No member with that @handle');
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => _message = 'Could not search right now. Please try again.');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  void _send() {
    final m = _match;
    if (m == null) return;
    context.pushNamed(
      'SendLoveTokenPage',
      queryParameters: <String, String>{
        'preselected': 'true',
        'preUid': (m['uid'] ?? '').toString(),
        'preHandle': (m['handle'] ?? '').toString(),
        'preAvatar': (m['profile_image_url'] ?? '').toString(),
        'preVerified': (m['verified'] == true).toString(),
      },
    );
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final navy = theme.primaryBackground;
    final m = _match;
    final verified = m != null && m['verified'] == true;
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.primary, theme.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.favorite, color: navy, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Send Love',
                      style: _t(20, navy, w: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Support a member privately. Only @handles are shown.',
                style: _t(13, navy.withOpacity(0.85))),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    child: TextField(
                      controller: _ctrl,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _find(),
                      onChanged: (_) {
                        if (_match != null || _message.isNotEmpty) {
                          setState(() {
                            _match = null;
                            _message = '';
                          });
                        }
                      },
                      style: _t(15, Colors.white),
                      cursorColor: theme.primary,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: '@handle',
                        hintStyle: _t(15, theme.secondaryText),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PdfamTapEffect(
                  onTap: _busy ? null : _find,
                  borderRadius: 12.0,
                  child: Container(
                    width: 76,
                    height: 48,
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: _busy
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: theme.primary))
                        : Text('Find',
                            style: _t(15, theme.primary, w: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            if (_message.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(_message, style: _t(13, navy, w: FontWeight.w600)),
            ],
            if (m != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: navy,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.person, color: theme.primary, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text((m['handle'] ?? '').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(16, Colors.white, w: FontWeight.w600)),
                        ),
                      ],
                    ),
                    if (!verified) ...[
                      const SizedBox(height: 6),
                      Text(
                          "This member hasn't finished setting up payouts yet.",
                          style: _t(12, theme.error)),
                    ],
                    const SizedBox(height: 10),
                    PdfamTapEffect(
                      onTap: verified ? _send : null,
                      borderRadius: 12.0,
                      haptic: 'medium',
                      child: Container(
                        width: double.infinity,
                        height: 46,
                        decoration: BoxDecoration(
                          color: verified
                              ? theme.primary
                              : theme.primary.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text('Send Love',
                            style: _t(15, navy, w: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
