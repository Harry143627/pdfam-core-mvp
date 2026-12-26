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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Show partner offers" switch (users/{uid}.ads_enabled, default true).
/// Shared by Account Settings and the last onboarding slide.
class AdsPrefSwitch extends StatelessWidget {
  const AdsPrefSwitch({super.key, this.showNote = true});
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    final theme = FlutterFlowTheme.of(context);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snap) {
        final on = snap.data?.data()?['ads_enabled'] != false;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.storefront_outlined, color: theme.primary, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('Show partner offers',
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: theme.primaryText)),
                ),
                Switch(
                  value: on,
                  activeColor: theme.primary,
                  onChanged: (v) async {
                    try {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .update({'ads_enabled': v});
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                            const SnackBar(
                                content: Text('Could not save. Try again.')));
                      }
                    }
                  },
                ),
              ],
            ),
            if (showNote)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                    'Partner offers help keep PDFAM free. They are never shown on memorial, condolence or payout screens.',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.4,
                        color: theme.secondaryText)),
              ),
          ],
        );
      },
    );
  }
}

/// Home-only sponsored section. partnerOffers where is_active == true and
/// placement == "home", ordered by sort_order (filtered/sorted on the device
/// so no composite index is needed). Hidden entirely when ads_enabled is false
/// or there is nothing to show. NEVER place on memorial, condolence, Send
/// Love, payout, balance, crisis or vault screens.
class PartnerOffersSection extends StatelessWidget {
  const PartnerOffersSection({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  Future<void> _open(String? url) async {
    final u = Uri.tryParse((url ?? '').trim());
    if (u == null || !(u.scheme == 'https' || u.scheme == 'http')) return;
    try {
      await launchUrl(u, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    final theme = FlutterFlowTheme.of(context);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, userSnap) {
        if (userSnap.data?.data()?['ads_enabled'] == false) {
          return const SizedBox.shrink();
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('partnerOffers')
              .where('is_active', isEqualTo: true)
              .snapshots(),
          builder: (context, snap) {
            final docs = (snap.data?.docs ?? const [])
                .where((d) => d.data()['placement'] == 'home')
                .toList();
            docs.sort((a, b) {
              final x = a.data()['sort_order'];
              final y = b.data()['sort_order'];
              return ((x is num) ? x : 1 << 30)
                  .compareTo((y is num) ? y : 1 << 30);
            });
            return SizedBox(
              width: widget_width(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text('Partner Offers',
                          style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: theme.primaryText)),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: theme.secondaryText.withOpacity(0.6)),
                        ),
                        child: Text('Sponsored',
                            style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10.5,
                                color: theme.secondaryText)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _francisCard(context, theme),
                  for (final d in docs) _card(context, theme, d.data()),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _call(String number) async {
    try {
      await launchUrl(Uri(scheme: 'tel', path: number),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _callRow(FlutterFlowTheme theme, String city, String addr,
      String phoneLabel, String tel) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(city,
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: theme.primaryText)),
                const SizedBox(height: 2),
                Text(addr,
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.35,
                        color: theme.secondaryText)),
                Text(phoneLabel,
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: theme.secondaryText)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _call(tel),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: theme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.phone, size: 16, color: theme.primaryBackground),
                  const SizedBox(width: 6),
                  Text('Call',
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: theme.primaryBackground)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Featured partner (static client-supplied data).
  Widget _francisCard(BuildContext context, FlutterFlowTheme theme) {
    const gold = Color(0xFFD4AF37);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gold.withOpacity(0.8), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: gold,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Featured Partner',
                style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.black)),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(0xFFF5F1E6),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Image.network(
              'https://pdfam-e9erit.web.app/partners/francis_logo.png',
              height: 90,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('Francis Funeral Home',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Francis Funeral Home',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.primaryText)),
          const SizedBox(height: 6),
          Text(
              'Serving families in Philadelphia and Chester with personalized, dignified funeral and cremation services since 1988.',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  height: 1.4,
                  color: theme.secondaryText)),
          const SizedBox(height: 12),
          _callRow(
              theme,
              'Philadelphia',
              '5201 Whitby Ave, Philadelphia, PA 19143',
              '(215) 747-5200',
              '2157475200'),
          _callRow(theme, 'Chester', '501 West 22nd Street, Chester, PA 19013',
              '(610) 874-0500', '6108740500'),
          Text(
              'Traditional funerals, cremation, veteran services, and 24/7 immediate assistance.',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.4,
                  color: theme.primaryText)),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _open('https://www.francisfunerals.com/'),
            child: Container(
              height: 42,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: gold, width: 1.5),
              ),
              alignment: Alignment.center,
              child: const Text('Visit website',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: gold)),
            ),
          ),
        ],
      ),
    );
  }

  double widget_width() => width ?? double.infinity;

  Widget _card(
      BuildContext context, FlutterFlowTheme theme, Map<String, dynamic> o) {
    final type = (o['type'] ?? '').toString();
    if (type == 'network') {
      // AdMob-ready slot: plug google_mobile_ads' AdWidget (BannerAd) in here
      // once the client's AdMob app ID is available. Intentionally empty.
      return const SizedBox(width: double.infinity);
    }
    final sponsor = (o['sponsor_label'] ?? '').toString();
    final title = (o['title'] ?? '').toString();
    final body = (o['body'] ?? '').toString();
    final image = (o['image_url'] ?? '').toString();
    final cta = (o['cta_label'] ?? o['cta_text'] ?? 'Learn more').toString();
    final url = (o['cta_url'] ?? o['url'] ?? '').toString();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFFF5F1E6).withOpacity(0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (image.isNotEmpty)
            Image.network(image,
                width: double.infinity,
                height: 140,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sponsor.isNotEmpty)
                  Text(sponsor,
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: theme.secondaryText)),
                if (title.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(title,
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: theme.primaryText)),
                ],
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(body,
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          height: 1.4,
                          color: theme.secondaryText)),
                ],
                if (url.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _open(url),
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: theme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(cta,
                          style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: theme.primaryBackground)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
