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
  static const navy = Color(0xFF060E1F), gold = Color(0xFFD4AF37);
  bool busy = false, yearly = false;
  String error = '';
  static const free = [
    '1 Pass-It-On card (1 photo keepsake card; to add a new one, you delete the old one)',
    '1 Story Reel (1 short photo or video clip up to 30 seconds)',
    '1 GB Private Vault (starter space for private photos, letters, and voice notes)',
    '1 personal Reset item and 1 saved tribute song',
    'Always included free: send and receive private Love Tokens, payouts, beneficiaries, Legacy Circle, Daily Poll and Crisis help',
  ];
  static const plus = [
    'Unlimited Pass-It-On cards and Story Reels',
    'Profile Anthem pinned to the top of your Legacy Page',
    'Custom page layout and section order',
    '25 GB Legacy Vault for photos, letters, voice notes and documents',
    'Unlimited personal Reset items and saved tribute songs',
    'Gold Legacy+ badge on your Legacy Page',
    'If you ever cancel, everything you saved stays view-only \u2014 never deleted.',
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
            builder: (ctx) => PdfamDialog(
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
      final paid = pdfamHasPlus(tier);
      final call = paid ? 'manageLegacyPlus' : 'createLegacyPlusCheckout';
      final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable(call)
          .call(paid ? null : {'interval': yearly ? 'year' : 'month'});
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

  Widget bullets(List<String> items) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final item in items)
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.check, size: 16, color: gold)),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(item,
                        softWrap: true,
                        style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: Color(0xFFF5F1E6))))
              ])),
      ]);

  Widget card(
          {required IconData icon,
          required String title,
          required String price,
          required bool premium,
          required bool current,
          required List<String> items}) =>
      Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color:
                  premium ? const Color(0xFF0C224A) : const Color(0xFF0C224A),
              border: Border.all(
                  color: premium ? gold : Color(0x3DF5F1E6),
                  width: premium ? 1.5 : 1),
              borderRadius: BorderRadius.circular(16),
              boxShadow: premium
                  ? const [BoxShadow(color: Color(0x44f5c474), blurRadius: 17)]
                  : null),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: premium ? gold : Color(0xFFF5F1E6), size: 28),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(title,
                      style: TextStyle(
                          color: premium ? gold : Color(0xFFF5F1E6),
                          fontSize: 19,
                          fontWeight: FontWeight.bold))),
              if (current)
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: const Color(0x22D4AF37)),
                    child: const Text('Your plan',
                        style: TextStyle(
                            color: gold,
                            fontSize: 12,
                            fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 4),
            Text(price,
                style: const TextStyle(color: Color(0xB3F5F1E6), fontSize: 14)),
            const SizedBox(height: 14),
            bullets(items),
          ]));

  Widget link(String label, String path) => InkWell(
      onTap: () => launchUrl(Uri.parse('https://pdfam-e9erit.web.app/$path'),
          mode: LaunchMode.externalApplication),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Text(label,
              style: const TextStyle(
                  color: gold,
                  fontSize: 12,
                  decoration: TextDecoration.underline))));

  Widget seg(String label, bool on, VoidCallback tap) => Expanded(
      child: GestureDetector(
          onTap: tap,
          child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: on ? gold : Colors.transparent,
                  borderRadius: BorderRadius.circular(12)),
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: on ? navy : Color(0xFFF5F1E6),
                      fontSize: 13,
                      fontWeight: FontWeight.bold)))));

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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              children: [
                Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                        tooltip: 'Back',
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.goNamed('ProfilePage'),
                        icon: const Icon(Icons.arrow_back, color: gold))),
                Image.asset('assets/images/fist_gold.png',
                    height: 46,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                const Text('Choose Your Plan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFF5F1E6))),
                const SizedBox(height: 6),
                const Text('PDFAM Legacy Page',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: gold, fontSize: 16)),
                const SizedBox(height: 20),
                if (!paid) ...[
                  Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          border: Border.all(color: gold.withOpacity(0.4)),
                          borderRadius: BorderRadius.circular(16),
                          gradient: pdfamCardGradient),
                      child: Row(children: [
                        seg('Monthly (\$9.99/mo)', !yearly,
                            () => setState(() => yearly = false)),
                        seg('Annual (\$99/yr \u00b7 Save \$20)', yearly,
                            () => setState(() => yearly = true)),
                      ])),
                  const SizedBox(height: 16),
                ],
                LayoutBuilder(builder: (context, c) {
                  final freeCard = card(
                      icon: Icons.person_outline,
                      title: 'Free \u00b7 \$0/mo',
                      price: '',
                      premium: false,
                      current: !paid,
                      items: free);
                  final plusCard = card(
                      icon: Icons.workspace_premium_outlined,
                      title: yearly
                          ? 'Legacy+ \u00b7 \$99/yr'
                          : 'Legacy+ \u00b7 \$9.99/mo',
                      price: '',
                      premium: true,
                      current: paid,
                      items: plus);
                  if (c.maxWidth >= 560) {
                    return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: freeCard),
                          const SizedBox(width: 14),
                          Expanded(child: plusCard),
                        ]);
                  }
                  return Column(children: [
                    freeCard,
                    const SizedBox(height: 14),
                    plusCard
                  ]);
                }),
                const SizedBox(height: 20),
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
                            ? 'Opening'
                            : paid
                                ? 'Manage plan'
                                : 'Upgrade to Legacy+',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold))),
                const SizedBox(height: 12),
                const Text(
                    '\$9.99/month or \$99/year, billed securely by Stripe. Renews automatically until you cancel from Manage plan in your profile.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Color(0xB3F5F1E6), fontSize: 12, height: 1.45)),
                Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      link('Terms', 'terms.html'),
                      const Text('\u00b7',
                          style: TextStyle(color: Color(0x8AF5F1E6))),
                      link('Privacy', 'privacy.html'),
                    ]),
                if (error.isNotEmpty)
                  Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(error, style: const TextStyle(color: gold))),
                const SizedBox(height: 18),
                const Icon(Icons.verified_user_outlined, color: gold, size: 34),
                const SizedBox(height: 8),
                const Text('Why Families Choose Legacy+',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: gold,
                        fontSize: 21,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                for (final (icon, head, body) in const [
                  (
                    Icons.videocam_outlined,
                    '1. Leave Your Real Voice',
                    'Unlimited Story Reels and Pass-It-On cards so family can see and hear you.'
                  ),
                  (
                    Icons.lock_outline,
                    '2. A Bigger Private Vault',
                    '25 GB for photos, letters, voice notes and documents.'
                  ),
                  (
                    Icons.all_inclusive,
                    '3. Nothing You Saved Is Deleted',
                    'If you ever cancel, what you saved stays view-only.'
                  ),
                ])
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        gradient: pdfamCardGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0x59D4AF37))),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, color: gold, size: 26),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(head,
                                      style: const TextStyle(
                                          color: Color(0xFFF5F1E6),
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 3),
                                  Text(body,
                                      style: const TextStyle(
                                          color: Color(0xFFB9C2D6),
                                          fontSize: 13,
                                          height: 1.4)),
                                ]),
                          ),
                        ]),
                  ),
                const SizedBox(height: 8),
                Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                        border: Border.all(color: Color(0x3DF5F1E6)),
                        borderRadius: BorderRadius.circular(16),
                        gradient: pdfamCardGradient),
                    child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('What is a Pass-It-On card?',
                              style: TextStyle(
                                  color: gold,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold)),
                          SizedBox(height: 8),
                          Text(
                              'A photo keepsake card (1 title, short message, and 1 optional photo) posted by the page owner \u2014 advice, a recipe, a prayer, or favorite memories that family can view (Public or Legacy Circle) and share. Strangers cannot post directly onto someone\'s page.',
                              style: TextStyle(
                                  color: Color(0xFFF5F1E6),
                                  fontSize: 14,
                                  height: 1.45)),
                        ])),
              ]);
        });
  }
}
