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

import 'package:url_launcher/url_launcher.dart';
import '/custom_code/widgets/sample_kit.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'dart:convert';
import '/custom_code/widgets/pitch_demo_listener.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '/custom_code/widgets/quick_send_love.dart';
import '/custom_code/actions/index.dart' as actions;
import '/flutter_flow/custom_functions.dart' as calc;
import '/flutter_flow/flutter_flow_util.dart';

/// Set while contributing to a Care Pool from a chat thread.
String pdfamPoolId = '';

class PrivateLoveFlow extends StatefulWidget {
  const PrivateLoveFlow({
    super.key,
    this.width,
    this.height,
    this.preselected,
    this.preUid,
    this.preHandle,
    this.preAvatar,
    this.preVerified,
  });
  final double? width, height;
  final String? preUid, preHandle, preAvatar;
  final bool? preselected, preVerified;
  @override
  State<PrivateLoveFlow> createState() => _LoveState();
}

class _LoveState extends State<PrivateLoveFlow> with WidgetsBindingObserver {
  final note = TextEditingController(), custom = TextEditingController();
  int amount = 2500;
  bool manual = false, busy = false, checking = false;
  String id = '', message = '';
  static const gold = Color(0xFFD4AF37), navy = Color(0xFF060E1F);
  String money(int cents) => calc.centsToMoney(cents) ?? '';
  String get handle => '@${(widget.preHandle ?? '').replaceFirst('@', '')}';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    note.dispose();
    custom.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && id.isNotEmpty) refresh();
  }

  Future<void> refresh() async {
    if (checking || id.isEmpty) return;
    setState(() => checking = true);
    try {
      await actions.confirmLoveTokenPayment(id);
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> checkout() async {
    if (busy ||
        id.isNotEmpty ||
        widget.preVerified != true ||
        calc.loveAmountValid(amount) != true) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      message = '';
    });
    try {
      if (await actions.demoGuard() || await pitchIsDemoAccount()) return;
      Map<String, dynamic> reply;
      if (pdfamPoolId.isEmpty) {
        reply = Map<String, dynamic>.from(jsonDecode(
          await actions.createLoveTokenCheckout(
            widget.preHandle,
            amount,
            note.text,
            false,
          ),
        ) as Map);
      } else {
        try {
          final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
              .httpsCallable('createLoveTokenCheckout')
              .call(<String, dynamic>{
            'recipientHandle': widget.preHandle,
            'amountCents': amount,
            'note': note.text,
            'poolId': pdfamPoolId,
          });
          reply = Map<String, dynamic>.from(r.data as Map);
        } on FirebaseFunctionsException catch (e) {
          reply = {'error': e.message};
        }
      }
      final url = reply['url']?.toString() ?? '';
      if (!mounted) return;
      if (url.isEmpty) {
        setState(
          () => message = reply['error']?.toString() ?? 'Please try again.',
        );
        return;
      }
      setState(() => id = reply['loveTokenId']?.toString() ?? '');
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted)
        setState(
          () => message = 'Unable to open checkout. Check your connection.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget button(String label, VoidCallback? tap) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: tap,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            backgroundColor: gold,
            foregroundColor: navy,
            disabledBackgroundColor: gold.withOpacity(.35),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      );
  Widget cost(String label, int cents) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child:
                  Text(label, style: const TextStyle(color: Color(0xB3F5F1E6))),
            ),
            Text(
              money(cents),
              style: const TextStyle(
                color: Color(0xFFF5F1E6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
  Widget card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: pdfamCardGradient,
            border: Border.all(color: const Color(0x59D4AF37))),
        child: child,
      );
  Widget line(String label, {bool heading = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: heading ? gold : Color(0xFFF5F1E6),
            fontWeight: heading ? FontWeight.bold : FontWeight.normal,
            fontSize: heading ? 22 : 15,
          ),
        ),
      );

  Widget status() => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('loveTokens')
            .doc(id)
            .snapshots(),
        builder: (ctx, s) {
          final d = s.data?.data();
          final mine = d != null &&
              d['sender_uid'] == FirebaseAuth.instance.currentUser?.uid &&
              d['recipient_uid'] == widget.preUid &&
              d['amount_cents'] == amount;
          if (mine && d['status'] == 'completed') {
            return card(
              Column(
                children: [
                  const Icon(Icons.check_circle_outline, size: 72, color: gold),
                  line('Love Token Sent Safely', heading: true),
                  line('Sent to $handle'),
                  line('Amount ${money(amount)}'),
                  line('Transferred privately via Stripe'),
                  line('Your support stays completely confidential'),
                  const SizedBox(height: 20),
                  button(
                      'Back to Home', () => context.goNamed('DashboardPage')),
                ],
              ),
            );
          }
          final expired = mine && d['status'] == 'expired';
          return card(
            Column(
              children: [
                line(
                  expired
                      ? 'Checkout expired'
                      : s.hasError
                          ? 'Payment status unavailable'
                          : 'Waiting for Stripe confirmation',
                  heading: true,
                ),
                if (!expired)
                  line('Complete payment in Stripe, then return here.'),
                if (message.isNotEmpty) line(message),
                button(
                  expired
                      ? 'Return to Send'
                      : checking
                          ? 'Checking'
                          : 'Check payment status',
                  checking
                      ? null
                      : expired
                          ? () => setState(() => id = '')
                          : refresh,
                ),
                TextButton(
                  onPressed: () => context.goNamed('DashboardPage'),
                  child: const Text('Back to Home'),
                ),
              ],
            ),
          );
        },
      );
  @override
  Widget build(BuildContext context) {
    if (id.isNotEmpty) return status();
    if (widget.preselected != true ||
        (widget.preUid ?? '').isEmpty ||
        (widget.preHandle ?? '').isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          line('Find Member', heading: true),
          const SizedBox(height: 10),
          const QuickSendLove(),
        ],
      );
    }
    final total = calc.loveChargeCents(amount, false) ?? 0;
    final charge = money(total).replaceFirst(RegExp(r'\.00$'), '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line('Send Love', heading: true),
        card(
          Column(
            children: [
              PdfamMemberCard(
                uid: widget.preUid!,
                handle: handle,
                photo: widget.preAvatar ?? '',
              ),
              if (!widget.preUid!.startsWith('memorial_')) ...[
                const SizedBox(height: 12),
                ProfileLinkButton(uid: widget.preUid, handle: handle),
              ],
            ],
          ),
        ),
        if (widget.preVerified != true)
          line("This member hasn't finished setting up payouts yet."),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final n in [2500, 5000, 10000, 0])
              ChoiceChip(
                label: Text(n == 0 ? 'Custom' : money(n).split('.').first),
                selected: n == 0 ? manual : !manual && amount == n,
                selectedColor: gold,
                backgroundColor: const Color(0xFF0C224A),
                showCheckmark: false,
                labelStyle: TextStyle(
                  color: (n == 0 ? manual : !manual && amount == n)
                      ? navy
                      : Color(0xFFF5F1E6),
                ),
                onSelected: busy
                    ? null
                    : (_) => setState(() {
                          manual = n == 0;
                          amount = manual
                              ? (calc.dollarsTextToCents(custom.text) ?? 0)
                              : n;
                          message = '';
                        }),
              ),
          ],
        ),
        if (manual)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextField(
              enabled: !busy,
              controller: custom,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Custom amount (USD)',
                border: OutlineInputBorder(),
              ),
              onChanged: (s) =>
                  setState(() => amount = calc.dollarsTextToCents(s) ?? 0),
            ),
          ),
        const SizedBox(height: 18),
        TextField(
          enabled: !busy,
          controller: note,
          maxLines: 3,
          minLines: 2,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Private message (optional)',
            border: OutlineInputBorder(),
          ),
        ),
        card(
          Column(
            children: [
              cost('Love Token', amount),
              cost(
                'PDFAM fee (4%) · paid by you',
                calc.loveFeeCents(amount) ?? 0,
              ),
              cost('Recipient receives', calc.loveNetCents(amount, false) ?? 0),
              const Divider(),
              cost('Total', total),
            ],
          ),
        ),
        if (message.isNotEmpty) line(message),
        if (calc.loveAmountValid(amount) != true) line('Enter at least \$1'),
        const SizedBox(height: 16),
        button(
          busy ? 'Opening Stripe' : 'Send Love Token — $charge',
          busy ||
                  widget.preVerified != true ||
                  calc.loveAmountValid(amount) != true
              ? null
              : checkout,
        ),
        line(
          'Payments are processed by Stripe. Recipient contact and bank details are never shared.',
        ),
      ],
    );
  }
}
