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

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import '/custom_code/actions/demo_guard.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';

bool pdfamHasPlus(String tier) =>
    const ['legacy_plus', 'employer_sponsored', 'employer'].contains(tier);
void pdfamPlans(BuildContext context) =>
    context.pushNamed('ChooseYourPlanPage');

class PlanComparison extends StatefulWidget {
  const PlanComparison({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<PlanComparison> createState() => _PlansState();
}

class _PlansState extends State<PlanComparison> {
  static const navy = Color(0xff0b1030), gold = Color(0xffe5c185);
  bool busy = false;
  String error = '';
  static const free = [
    'Bio and interests',
    '1 Story Reel',
    '1 Pass-It-On card',
    'Daily Poll',
    'Send and receive Love Tokens',
    '1 GB Private Vault',
    'Beneficiaries',
    'Legacy Circle',
    'Payouts',
    'Crisis help'
  ];
  static const plus = [
    'Everything in Free',
    'Unlimited Story Reels',
    'Unlimited Pass-It-On cards',
    'Profile Anthem',
    'Custom page layout',
    'Custom section order',
    '25 GB Legacy Vault',
    'Legacy+ badge'
  ];
  Future<void> open(String tier) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      if (tier == 'employer' || tier == 'employer_sponsored') {
        await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
                    backgroundColor: navy,
                    title: const Text('Employer-Sponsored'),
                    content: const Text(
                        'Your employer manages your plan. You have all Legacy+ features. Contact your benefits team to make changes.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Done'))
                    ]));
        return;
      }
      if (await demoGuard() || await pitchIsDemoAccount()) return;
      final call =
          pdfamHasPlus(tier) ? 'manageLegacyPlus' : 'createLegacyPlusCheckout';
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable(call)
          .call();
      final u = Uri.tryParse((r.data['url'] ?? '').toString());
      if (u == null ||
          u.scheme != 'https' ||
          !u.host.endsWith('.stripe.com') ||
          !await launchUrl(u, mode: LaunchMode.externalApplication))
        throw StateError('unavailable');
    } on FirebaseFunctionsException catch (e) {
      if (mounted) setState(() => error = e.message ?? 'Please try again.');
    } catch (_) {
      if (mounted)
        setState(() => error = 'Unable to open Stripe. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget option(bool premium, bool current) => Expanded(
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 18),
          decoration: BoxDecoration(
              color:
                  premium ? const Color(0xff1b2350) : const Color(0xff141b3f),
              border: Border.all(
                  color: premium ? gold : Colors.white24,
                  width: premium ? 1.5 : 1),
              borderRadius: BorderRadius.circular(16),
              boxShadow: premium
                  ? const [BoxShadow(color: Color(0x44f5c474), blurRadius: 17)]
                  : null),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(
                premium
                    ? Icons.workspace_premium_outlined
                    : Icons.person_outline,
                color: premium ? gold : Colors.white,
                size: 30),
            const SizedBox(height: 8),
            Text(premium ? 'Legacy+' : 'Free',
                style: TextStyle(
                    color: premium ? gold : Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold)),
            Text(premium ? r'$9.99/mo' : r'$0/mo',
                style: const TextStyle(color: Colors.white, fontSize: 15)),
            const SizedBox(height: 18),
            for (final item in premium ? plus : free)
              Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check, size: 15, color: gold),
                        const SizedBox(width: 4),
                        Expanded(
                            child: Text(item,
                                style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.3,
                                    color: Colors.white)))
                      ])),
            const Spacer(),
            if (current)
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: const Color(0x22e5c185)),
                  child: const Text('Your plan',
                      style:
                          TextStyle(color: gold, fontWeight: FontWeight.bold)))
          ])));
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Center(child: Text('Please sign in.'));
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('accountTiers')
            .doc(uid)
            .snapshots(),
        builder: (ctx, s) {
          if (s.hasError)
            return const Center(
                child: Text('Unable to load your plan. Please try again.'));
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator(color: gold));
          final tier = (s.data?.data()?['tier'] ?? 'free').toString();
          final paid = pdfamHasPlus(tier);
          return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                        tooltip: 'Back',
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.goNamed('ProfilePage'),
                        icon: const Icon(Icons.arrow_back, color: gold))),
                const Text('Choose Your Plan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 6),
                const Text('PDFAM Legacy Page',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: gold, fontSize: 16)),
                const SizedBox(height: 24),
                IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      option(false, !paid),
                      const SizedBox(width: 12),
                      option(true, paid)
                    ])),
                const SizedBox(height: 22),
                ElevatedButton(
                    onPressed: busy ? null : () => open(tier),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: navy,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 17)),
                    child: Text(
                        busy
                            ? 'Opening…'
                            : paid
                                ? 'Manage plan'
                                : 'Upgrade to Legacy+',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold))),
                const SizedBox(height: 12),
                const Text(
                    'Love Tokens, payouts, beneficiaries and Crisis help are always free.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white70, fontSize: 12, height: 1.45)),
                if (error.isNotEmpty)
                  Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(error, style: const TextStyle(color: gold)))
              ]);
        });
  }
}
