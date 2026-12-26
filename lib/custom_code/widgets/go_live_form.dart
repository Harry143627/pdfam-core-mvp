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

import '/custom_code/widgets/sample_kit.dart';
import '/custom_code/actions/demo_guard.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';

/// Form for hosts to start a live session.
class GoLiveForm extends StatefulWidget {
  const GoLiveForm({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<GoLiveForm> createState() => _GoLiveFormState();
}

class _GoLiveFormState extends State<GoLiveForm> {
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _navy = Color(0xFF060E1F);
  static const Color _card2 = Color(0xFF0C224A);
  static const Color _muted = Color(0xFFB9C2D6);

  final TextEditingController _title = TextEditingController();
  final TextEditingController _desc = TextEditingController();
  final TextEditingController _featured = TextEditingController();
  final List<String> _cats = [
    'Christian',
    'Islamic',
    'Universal Mindfulness',
    'Grief Support',
    'Calming Talk',
  ];
  String _cat = 'Universal Mindfulness';
  String _mode = 'video';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _featured.dispose();
    super.dispose();
  }

  InputDecoration _input(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: _muted),
      hintStyle: const TextStyle(color: _muted),
      filled: true,
      fillColor: _card2,
      counterStyle: const TextStyle(color: _muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _pill(String label, bool selected, VoidCallback onTap) {
    return PdfamTapEffect(
      onTap: onTap,
      borderRadius: 20.0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _gold : _card2,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _navy : Color(0xFFF5F1E6),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _start() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final title = _title.text.trim();
    if (title.length < 3 || title.length > 80) {
      setState(() => _error = 'Title must be 3 to 80 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    Map<String, dynamic> res;
    try {
      final raw = await startLive(
        title,
        _desc.text.trim(),
        _mode,
        _cat,
        _featured.text.trim(),
      );
      final v = jsonDecode(raw);
      res = v is Map
          ? Map<String, dynamic>.from(v)
          : <String, dynamic>{'error': 'Unexpected response.'};
    } catch (e) {
      res = <String, dynamic>{'error': 'Could not start the live.'};
    }
    if (!mounted) return;
    if (res['error'] != null || (res['sessionId'] ?? '').toString().isEmpty) {
      setState(() {
        _busy = false;
        _error = (res['error'] ?? 'Could not start the live.').toString();
      });
      return;
    }
    final agora =
        (res['agoraUid'] is num) ? (res['agoraUid'] as num).toInt() : 0;
    context.pushReplacementNamed(
      'LiveRoomPage',
      queryParameters: {
        'sessionId':
            serializeParam(res['sessionId'].toString(), ParamType.String),
        'channelName': serializeParam(
            (res['channelName'] ?? '').toString(), ParamType.String),
        'appId':
            serializeParam((res['appId'] ?? '').toString(), ParamType.String),
        'token':
            serializeParam((res['token'] ?? '').toString(), ParamType.String),
        'agoraUid': serializeParam(agora, ParamType.int),
        'role': serializeParam(
            (res['role'] ?? 'host').toString(), ParamType.String),
        'mode': serializeParam(_mode, ParamType.String),
      }.withoutNulls,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return _pdfamWebOnlyCard(
          'Live rooms are available in the PDFAM iOS and Android app.');
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _title,
          maxLength: 80,
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          decoration: _input('Title'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _desc,
          maxLength: 500,
          maxLines: 3,
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          decoration: _input('Description (optional)'),
        ),
        const SizedBox(height: 8),
        const Text('Category',
            style: TextStyle(
                color: Color(0xFFF5F1E6),
                fontSize: 15,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in _cats)
              _pill(c, _cat == c, () => setState(() => _cat = c))
          ],
        ),
        const SizedBox(height: 16),
        const Text('Mode',
            style: TextStyle(
                color: Color(0xFFF5F1E6),
                fontSize: 15,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _pill('Video + Audio', _mode == 'video',
                () => setState(() => _mode = 'video')),
            _pill('Audio only', _mode == 'audio',
                () => setState(() => _mode = 'audio')),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _featured,
          maxLength: 60,
          style: const TextStyle(color: Color(0xFFF5F1E6)),
          decoration: _input('Featured tribute (optional)', hint: '@handle'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Text(_error ?? '',
              style: const TextStyle(color: Color(0xFFE5484D), fontSize: 13)),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: _navy,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _busy ? null : _start,
            child: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child:
                        CircularProgressIndicator(strokeWidth: 2, color: _navy),
                  )
                : const Text('Start Live',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

Widget _pdfamWebOnlyCard(String msg) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x59D4AF37)),
          gradient: pdfamCardGradient),
      child: Row(children: [
        const Icon(Icons.phone_iphone, color: Color(0xFFD4AF37), size: 28),
        const SizedBox(width: 14),
        Expanded(
            child: Text(msg,
                style: const TextStyle(
                    color: Color(0xFFF5F1E6), fontSize: 15, height: 1.4))),
      ]),
    );
