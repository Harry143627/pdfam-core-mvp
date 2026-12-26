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

import '/custom_code/actions/demo_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:url_launcher/url_launcher.dart';

/// Questions & concerns: website, email, and an in-app form that writes to
/// supportMessages (create-only). Separate from Crisis Intercept.
class ContactSupportCard extends StatefulWidget {
  const ContactSupportCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<ContactSupportCard> createState() => _ContactSupportCardState();
}

class _ContactSupportCardState extends State<ContactSupportCard> {
  static const List<String> _topics = [
    'Question',
    'Feedback',
    'Concern',
    'Bug'
  ];
  final TextEditingController _msg = TextEditingController();
  String _topic = 'Question';
  bool _busy = false;
  bool _sent = false;
  String _error = '';

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  TextStyle _t(double size, Color color, {FontWeight w = FontWeight.w400}) =>
      TextStyle(
          fontFamily: 'Inter', fontSize: size, color: color, fontWeight: w);

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _send() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final text = _msg.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Please write a short message first.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _error = 'Please sign in first.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      var handle = '';
      try {
        final u = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        handle = (u.data()?['user_handle'] ?? '').toString();
      } catch (_) {}
      await FirebaseFirestore.instance.collection('supportMessages').add({
        'uid': user.uid,
        'email': user.email ?? '',
        'handle': handle,
        'topic': _topic,
        'message': text,
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        'created_at': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        setState(() {
          _sent = true;
          _msg.clear();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Could not send right now. Please email us instead.');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _linkBtn(
      FlutterFlowTheme theme, IconData icon, String label, String url) {
    return Expanded(
      child: PdfamTapEffect(
        onTap: () => _open(url),
        borderRadius: 12.0,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: theme.tertiary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.primary.withOpacity(0.4)),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: theme.primary, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      softWrap: false,
                      style: _t(13, theme.primaryText, w: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.primary.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Questions & concerns',
                style: _t(17, theme.primaryText, w: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
                'We read every message. This is not for emergencies: call 911 or 988.',
                style: _t(12, theme.secondaryText)),
            const SizedBox(height: 12),
            Row(
              children: [
                _linkBtn(
                    theme, Icons.language, 'Our Website', 'https://pdfam.app'),
                const SizedBox(width: 10),
                _linkBtn(theme, Icons.mail_outline, 'Email us',
                    'mailto:pdfaminc@gmail.com?subject=PDFAM%20Support'),
              ],
            ),
            const SizedBox(height: 14),
            if (_sent)
              Text("Thanks, we'll get back to you.",
                  style: _t(14, theme.primary, w: FontWeight.w600))
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _topics)
                    PdfamTapEffect(
                      onTap: () => setState(() => _topic = t),
                      borderRadius: 12.0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: _topic == t ? theme.primary : theme.tertiary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(t,
                            style: _t(
                                13,
                                _topic == t
                                    ? theme.primaryBackground
                                    : theme.secondaryText,
                                w: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _msg,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                style: _t(14, Color(0xFFF5F1E6)),
                cursorColor: theme.primary,
                decoration: InputDecoration(
                  hintText: 'Write your message',
                  hintStyle: _t(14, theme.secondaryText),
                  filled: true,
                  fillColor: theme.primaryBackground,
                  counterStyle: _t(11, theme.secondaryText),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Color(0xFFF5F1E6).withOpacity(0.1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Color(0xFFF5F1E6).withOpacity(0.1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.primary),
                  ),
                ),
              ),
              if (_error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error, style: _t(12, theme.error)),
                ),
              PdfamTapEffect(
                onTap: _busy ? null : _send,
                borderRadius: 14.0,
                haptic: 'medium',
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: theme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: _busy
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: theme.primaryBackground))
                      : Text('Send',
                          style: _t(15, theme.primaryBackground,
                              w: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
