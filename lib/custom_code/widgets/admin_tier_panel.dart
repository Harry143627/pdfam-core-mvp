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
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Admin only: set a member's tier, create employer codes, toggle Memorial / Mutual Aid mode.
class AdminTierPanel extends StatefulWidget {
  const AdminTierPanel({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<AdminTierPanel> createState() => _AdminTierPanelState();
}

class _AdminTierPanelState extends State<AdminTierPanel> {
  static const _gold = Color(0xFFD4AF37);
  static const _card = Color(0xFF0C224A);
  static const _muted = Color(0xFFB9C2D6);
  bool? _admin;
  final _tHandle = TextEditingController();
  final _tEmployer = TextEditingController();
  String _tier = 'free';
  final _cCode = TextEditingController();
  final _cEmployer = TextEditingController();
  final _cMax = TextEditingController(text: '50');
  final _mHandle = TextEditingController();
  bool _mOn = true;
  String _msg = '';
  bool _ok = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    bool a = false;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final u =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      a = u.data()?['is_admin'] == true;
    } catch (_) {}
    if (mounted) setState(() => _admin = a);
  }

  Future<void> _call(String fn, Map<String, dynamic> data, String okMsg) async {
    setState(() {
      _busy = true;
      _msg = '';
    });
    try {
      await FirebaseFunctions.instanceFor(
        region: 'us-central1',
      ).httpsCallable(fn).call(data);
      _ok = true;
      _msg = okMsg;
    } on FirebaseFunctionsException catch (e) {
      _ok = false;
      _msg = e.message ?? 'Something went wrong.';
    } catch (_) {
      _ok = false;
      _msg = 'Something went wrong.';
    }
    if (mounted) setState(() => _busy = false);
  }

  TextStyle _t(double s, Color c, {FontWeight w = FontWeight.w400}) =>
      TextStyle(fontFamily: 'Inter', fontSize: s, color: c, fontWeight: w);

  InputDecoration _dec(String l) => InputDecoration(
        labelText: l,
        labelStyle: const TextStyle(color: _muted),
        filled: true,
        fillColor: const Color(0xFF060E1F),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _box(String title, List<Widget> kids) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
            gradient: pdfamCardGradient),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: _t(15, Color(0xFFF5F1E6), w: FontWeight.w700)),
            const SizedBox(height: 10),
            ...kids,
          ],
        ),
      );

  Widget _btn(String l, VoidCallback? f) => GestureDetector(
        onTap: f,
        child: Container(
          height: 46,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _gold,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            l,
            style: _t(14, const Color(0xFF060E1F), w: FontWeight.w800),
          ),
        ),
      );

  Widget _gap() => const SizedBox(height: 10);

  @override
  Widget build(BuildContext context) {
    if (_admin == null) {
      return const Center(child: CircularProgressIndicator(color: _gold));
    }
    if (_admin != true) {
      return Text('Admins only.', style: _t(15, _muted));
    }
    const white = TextStyle(color: Color(0xFFF5F1E6));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _box('Review and moderation', [
          for (final link in const {
            'Review requests': 'CrisisAdminPage',
            'Host applications & live reports': 'HostApplicationsAdminPage',
          }.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(link.key, style: _t(15, _gold)),
              trailing: const Icon(Icons.chevron_right, color: _gold),
              onTap: () => context.pushNamed(link.value),
            ),
        ]),
        _gap(),
        _box('Set account tier', [
          TextField(
            controller: _tHandle,
            style: white,
            decoration: _dec('@handle'),
          ),
          _gap(),
          DropdownButtonFormField<String>(
            value: _tier,
            dropdownColor: _card,
            style: white,
            decoration: _dec('Tier'),
            items: const [
              DropdownMenuItem(value: 'free', child: Text('Free')),
              DropdownMenuItem(value: 'legacy_plus', child: Text('Legacy+')),
              DropdownMenuItem(
                value: 'employer',
                child: Text('Employer-Sponsored'),
              ),
            ],
            onChanged: (v) => setState(() => _tier = v ?? 'free'),
          ),
          if (_tier == 'employer') ...[
            _gap(),
            TextField(
              controller: _tEmployer,
              style: white,
              decoration: _dec('Employer name'),
            ),
          ],
          _gap(),
          _btn(
            _busy ? 'Saving' : 'Set tier',
            _busy
                ? null
                : () => _call(
                    'adminSetTier',
                    {
                      'handle': _tHandle.text.trim(),
                      'tier': _tier,
                      'employer_name': _tEmployer.text.trim(),
                    },
                    'Tier updated.'),
          ),
        ]),
        _box('Create employer code', [
          TextField(
            controller: _cCode,
            textCapitalization: TextCapitalization.characters,
            style: white,
            decoration: _dec('Code'),
          ),
          _gap(),
          TextField(
            controller: _cEmployer,
            style: white,
            decoration: _dec('Employer name'),
          ),
          _gap(),
          TextField(
            controller: _cMax,
            keyboardType: TextInputType.number,
            style: white,
            decoration: _dec('Max uses'),
          ),
          _gap(),
          _btn(
            _busy ? 'Saving' : 'Create code',
            _busy
                ? null
                : () => _call(
                    'adminCreateEmployerCode',
                    {
                      'code': _cCode.text.trim(),
                      'employer_name': _cEmployer.text.trim(),
                      'max_uses': int.tryParse(_cMax.text.trim()) ?? 0,
                    },
                    'Code created.'),
          ),
        ]),
        _box('Memorial / Mutual Aid mode', [
          TextField(
            controller: _mHandle,
            style: white,
            decoration: _dec('@handle'),
          ),
          Row(
            children: [
              Expanded(
                  child: Text('Mode on', style: _t(14, Color(0xFFF5F1E6)))),
              Switch(
                value: _mOn,
                activeColor: _gold,
                onChanged: (v) => setState(() => _mOn = v),
              ),
            ],
          ),
          _btn(
            _busy ? 'Saving' : 'Apply',
            _busy
                ? null
                : () => _call(
                      'setMemorialMode',
                      {'handle': _mHandle.text.trim(), 'on': _mOn},
                      _mOn
                          ? 'Memorial mode turned on.'
                          : 'Memorial mode turned off.',
                    ),
          ),
        ]),
        if (_msg.isNotEmpty)
          Text(
            _msg,
            style: _t(14, _ok ? Colors.greenAccent : Colors.redAccent),
          ),
      ],
    );
  }
}
