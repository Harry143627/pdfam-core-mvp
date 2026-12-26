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
import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import '/custom_code/actions/demo_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:plaid_flutter/plaid_flutter.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';
import '/custom_code/actions/create_plaid_link_token.dart';
import '/custom_code/actions/exchange_plaid_public_token.dart';
import '/custom_code/actions/sync_round_ups.dart';
import '/custom_code/actions/unlink_bank.dart';

/// Round-up engine panel: balances, linked banks, settings, sync, history.
/// Reads Firestore directly for the signed-in user. Sandbox mode.
class RoundUpPanel extends StatefulWidget {
  const RoundUpPanel({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<RoundUpPanel> createState() => _RoundUpPanelState();
}

class _RoundUpPanelState extends State<RoundUpPanel> {
  static const Color _bg = Color(0xFF060E1F);
  static const Color _card = Color(0xFF0C224A);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _muted = Color(0xFFB9C2D6);
  static const Color _green = Color(0xFF4CD08A);

  bool _linking = false;
  bool _syncing = false;
  String? _error;
  StreamSubscription<LinkSuccess>? _successSub;
  StreamSubscription<LinkExit>? _exitSub;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _successSub = PlaidLink.onSuccess.listen(_onLinkSuccess);
      _exitSub = PlaidLink.onExit.listen(_onLinkExit);
    }
  }

  @override
  void dispose() {
    _successSub?.cancel();
    _exitSub?.cancel();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Map<String, dynamic> _decode(String s) {
    try {
      final d = jsonDecode(s);
      if (d is Map) return Map<String, dynamic>.from(d);
    } catch (_) {}
    return {'error': 'Unexpected response.'};
  }

  String _money(num cents) {
    final c = cents.round();
    final d = (c ~/ 100).toString();
    final r = (c % 100).toString().padLeft(2, '0');
    return '\$$d.$r';
  }

  String _dateText(dynamic v) {
    DateTime? d;
    if (v is Timestamp) {
      d = v.toDate();
    } else if (v is String && v.length >= 10) {
      d = DateTime.tryParse(v.substring(0, 10));
    }
    if (d == null) return '';
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${m[d.month - 1]} ${d.day}, ${d.year}';
  }

  String _syncText(dynamic v) {
    if (v is! Timestamp) return 'Not synced yet';
    final d = v.toDate().toLocal();
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final mm = d.minute.toString().padLeft(2, '0');
    final ap = d.hour >= 12 ? 'PM' : 'AM';
    return 'Last sync ${_dateText(v)}, $h:$mm $ap';
  }

  // ---- Plaid Link ----
  Future<void> _startLink() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    if (_linking) return;
    if (kIsWeb) {
      setState(() => _error = 'Bank linking is available in the mobile app.');
      return;
    }
    setState(() {
      _linking = true;
      _error = null;
    });
    try {
      final res = _decode(await createPlaidLinkToken());
      final token = res['linkToken'];
      if (token is! String || token.isEmpty) {
        throw (res['error'] ?? 'Could not start bank linking.').toString();
      }
      await PlaidLink.create(
          configuration: LinkTokenConfiguration(token: token));
      await PlaidLink.open();
    } catch (e) {
      if (mounted) {
        setState(() {
          _linking = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _onLinkSuccess(LinkSuccess s) async {
    String name = 'Bank';
    try {
      final inst = s.metadata.institution;
      name = inst?.name ?? 'Bank';
    } catch (_) {}
    final res = _decode(await exchangePlaidPublicToken(s.publicToken, name));
    if (!mounted) return;
    setState(() {
      _linking = false;
      _error = res['error'] != null ? res['error'].toString() : null;
    });
    if (res['error'] == null) _snack('Bank linked. Round-ups are on.');
  }

  void _onLinkExit(LinkExit e) {
    if (!mounted) return;
    final msg = e.error?.displayMessage ?? e.error?.message;
    setState(() {
      _linking = false;
      _error = (msg != null && msg.isNotEmpty) ? msg : null;
    });
    if (msg == null || msg.isEmpty) _snack('Bank linking was cancelled.');
  }

  Future<void> _sync() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    if (_syncing) return;
    setState(() {
      _syncing = true;
      _error = null;
    });
    final res = _decode(await syncRoundUps());
    if (!mounted) return;
    setState(() => _syncing = false);
    if (res['error'] != null) {
      setState(() => _error = res['error'].toString());
      return;
    }
    final n = (res['newTransactions'] as num?)?.toInt() ?? 0;
    final c = (res['savedCents'] as num?)?.toInt() ?? 0;
    _snack('$n new purchases, ${_money(c)} saved');
  }

  Future<void> _unlink(String itemId, String institution) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => PdfamDialog(
        backgroundColor: _card,
        title: const Text('Unlink bank?',
            style: TextStyle(color: Color(0xFFF5F1E6))),
        content: Text(
          'Round-ups from $institution will stop. Your saved round-ups stay.',
          style: const TextStyle(color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: _muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Unlink', style: TextStyle(color: _gold)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final res = _decode(await unlinkBank(itemId));
    if (!mounted) return;
    if (res['error'] != null) {
      setState(() => _error = res['error'].toString());
    } else {
      _snack('Bank unlinked.');
    }
  }

  Future<void> _setUser(Map<String, dynamic> data) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final uid = _uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(data, SetOptions(merge: true));
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Could not save that setting. Try again.');
    }
  }

  // ---- UI helpers ----
  Widget _cardBox({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withOpacity(0.35)),
            gradient: pdfamCardGradient),
        child: child,
      );

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(t,
            style: const TextStyle(
                color: Color(0xFFF5F1E6),
                fontSize: 18,
                fontWeight: FontWeight.w700)),
      );

  Widget _chips(
      String label, int current, List<List<Object>> opts, String field) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in opts)
              PdfamTapEffect(
                onTap: () => _setUser({field: o[1] as int}),
                borderRadius: 20.0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: current == o[1] ? _gold : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _gold.withOpacity(0.6)),
                  ),
                  child: Text(
                    o[0] as String,
                    style: TextStyle(
                      color: current == o[1] ? _bg : _gold,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _statusChip(String status) {
    String t;
    Color c;
    switch (status) {
      case 'saved':
        t = 'Saved';
        c = _green;
        break;
      case 'skipped_paused':
        t = 'Paused';
        c = _muted;
        break;
      case 'skipped_limit':
        t = 'Limit reached';
        c = _gold;
        break;
      default:
        t = 'Exact dollar';
        c = _muted.withOpacity(0.7);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withOpacity(0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(t,
          style:
              TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Widget _message(String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(t, style: const TextStyle(color: _muted, fontSize: 14)),
      );

  Widget _header(Map<String, dynamic> u) {
    final total = (u['roundup_total_cents'] as num?) ?? 0;
    final week = (u['roundup_week_cents'] as num?) ?? 0;
    return _cardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Round-Ups',
              style: TextStyle(
                  color: Color(0xFFF5F1E6),
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('All time',
                        style: TextStyle(color: _muted, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(_money(total),
                        style: const TextStyle(
                            color: _gold,
                            fontSize: 24,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('This week',
                        style: TextStyle(color: _muted, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(_money(week),
                        style: const TextStyle(
                            color: _gold,
                            fontSize: 24,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(_syncText(u['roundup_last_sync']),
              style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 6),
          const Text(
            'Sandbox mode – round-ups are recorded, no real money moves yet.',
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _accounts(String uid) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('linkedAccounts')
          .where('owner_uid', isEqualTo: uid)
          .where('status', isEqualTo: 'active')
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return _message('Could not load linked accounts.');
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.all(14),
            child: Center(child: CircularProgressIndicator(color: _gold)),
          );
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return _message(
              'No bank linked yet. Link a bank or debit card to start saving your spare change.');
        }
        return Column(
          children: [
            for (final d in docs)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
                    gradient: pdfamCardGradient),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance, color: _gold, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (d.data()['institution_name'] ?? 'Bank').toString(),
                            maxLines: 2,
                            style: const TextStyle(
                                color: Color(0xFFF5F1E6),
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d.data()['account_name'] ?? ''} •••• ${d.data()['mask'] ?? ''} · ${d.data()['account_type'] ?? ''}',
                            maxLines: 2,
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _unlink(
                        (d.data()['item_id'] ?? '').toString(),
                        (d.data()['institution_name'] ?? 'this bank')
                            .toString(),
                      ),
                      child:
                          const Text('Unlink', style: TextStyle(color: _gold)),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _goldButton(String label, VoidCallback? onTap, {bool busy = false}) =>
      PdfamTapEffect(
        onTap: onTap,
        borderRadius: 16.0,
        child: Container(
          width: double.infinity,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: _gold, borderRadius: BorderRadius.circular(16)),
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child:
                      CircularProgressIndicator(strokeWidth: 2.4, color: _bg))
              : Text(label,
                  style: const TextStyle(
                      color: _bg, fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );

  Widget _outlineButton(String label, VoidCallback? onTap,
          {bool busy = false}) =>
      PdfamTapEffect(
        onTap: onTap,
        borderRadius: 16.0,
        child: Container(
          width: double.infinity,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold, width: 1.2),
          ),
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child:
                      CircularProgressIndicator(strokeWidth: 2.4, color: _gold))
              : Text(label,
                  style: const TextStyle(
                      color: _gold, fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );

  Widget _settings(Map<String, dynamic> u) {
    final enabled = u['roundup_enabled'] != false;
    final paused = u['roundup_paused'] == true;
    final daily = (u['roundup_daily_limit_cents'] as num?)?.toInt() ?? 0;
    final weekly = (u['roundup_weekly_limit_cents'] as num?)?.toInt() ?? 0;
    return _cardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: _gold,
            title: const Text('Round-ups on',
                style: TextStyle(color: Color(0xFFF5F1E6))),
            value: enabled,
            onChanged: (v) => _setUser({'roundup_enabled': v}),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: _gold,
            title: const Text('Pause round-ups',
                style: TextStyle(color: Color(0xFFF5F1E6))),
            value: paused,
            onChanged: (v) => _setUser({'roundup_paused': v}),
          ),
          const SizedBox(height: 10),
          _chips(
              'Daily limit',
              daily,
              [
                ['No limit', 0],
                ['\$2', 200],
                ['\$5', 500],
                ['\$10', 1000]
              ],
              'roundup_daily_limit_cents'),
          const SizedBox(height: 16),
          _chips(
              'Weekly limit',
              weekly,
              [
                ['No limit', 0],
                ['\$10', 1000],
                ['\$25', 2500],
                ['\$50', 5000]
              ],
              'roundup_weekly_limit_cents'),
        ],
      ),
    );
  }

  Widget _history(String uid) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('roundUps')
          .where('owner_uid', isEqualTo: uid)
          .orderBy('transaction_date', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return _message(
              'Could not load history. If you just linked a bank, try again in a minute.');
        }
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.all(14),
            child: Center(child: CircularProgressIndicator(color: _gold)),
          );
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return _message(
              'No round-ups yet. Link a bank or card, then tap Sync to round up your purchases.');
        }
        return Column(
          children: [
            for (final d in docs)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
                    gradient: pdfamCardGradient),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ((d.data()['merchant_name'] ?? '')
                                    .toString()
                                    .isEmpty)
                                ? 'Purchase'
                                : d.data()['merchant_name'].toString(),
                            maxLines: 2,
                            style: const TextStyle(
                                color: Color(0xFFF5F1E6),
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_dateText(d.data()['transaction_date'])} · ${_money((d.data()['amount_cents'] as num?) ?? 0)}',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '+${_money((d.data()['roundup_cents'] as num?) ?? 0)}',
                          style: const TextStyle(
                              color: _gold, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        _statusChip((d.data()['status'] ?? '').toString()),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: uid == null
          ? _cardBox(
              child: const Text('Please sign in to use Round-Ups.',
                  style: TextStyle(color: _muted)))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .snapshots(),
              builder: (context, snap) {
                final u = snap.data?.data() ?? <String, dynamic>{};
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _header(u),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_error!,
                            style: const TextStyle(
                                color: Color(0xFFFF8A80), fontSize: 13)),
                      ),
                    _title('Linked accounts'),
                    _accounts(uid),
                    const SizedBox(height: 4),
                    _goldButton('Link a bank or debit card',
                        _linking ? null : _startLink,
                        busy: _linking),
                    _title('Settings'),
                    _settings(u),
                    const SizedBox(height: 18),
                    _outlineButton('Sync now', _syncing ? null : _sync,
                        busy: _syncing),
                    _title('History'),
                    _history(uid),
                  ],
                );
              },
            ),
    );
  }
}
