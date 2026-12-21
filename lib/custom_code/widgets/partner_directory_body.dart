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

/// Partner Directory: "Help right now" and "Community Partners" sections.
class PartnerDirectoryBody extends StatelessWidget {
  const PartnerDirectoryBody({super.key, this.width, this.height});
  final double? width, height;
  static const _gold = Color(0xffe5c185);
  static const _card = Color(0xff141a3c);
  static const _muted = Color(0xffa9afc9);
  static const _community = [
    ['Funeral & Memorial', 'funeral', Icons.volunteer_activism],
    ['Grocery & Repast', 'grocer', Icons.restaurant],
    ['Florists & Gifts', 'florist', Icons.local_florist],
    ['Estate & Family', 'estate', Icons.account_balance],
    ['Licensed Educational Resources', 'educational', Icons.school],
  ];

  static Future<void> _open(String u) async {
    final uri = Uri.tryParse(u.trim());
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  static IconData _icon(String c) {
    final l = c.toLowerCase();
    if (l.contains('legal')) return Icons.gavel;
    if (l.contains('trade')) return Icons.handyman;
    if (l.contains('hotline') || l.contains('211') || l.contains('help')) {
      return Icons.support_agent;
    }
    for (final k in _community) {
      if (l.contains(k[1] as String)) return k[2] as IconData;
    }
    return Icons.handshake;
  }

  bool _isCommunity(String cat) {
    final l = cat.toLowerCase();
    return _community.any((k) => l.contains(k[1] as String));
  }

  Widget _title(String t, String sub) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          if (sub.isNotEmpty)
            Text(sub, style: const TextStyle(color: _muted, fontSize: 13)),
        ]),
      );

  Widget _pill(String label, IconData i, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _gold.withOpacity(0.7))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 15, color: _gold),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    color: _gold, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
      );

  Widget _thumb(String image, String cat) => Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
            color: _gold.withOpacity(0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _gold.withOpacity(0.35))),
        clipBehavior: Clip.antiAlias,
        child: image.isEmpty
            ? Icon(_icon(cat), color: _gold, size: 28)
            : Image.network(image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Icon(_icon(cat), color: _gold, size: 28)),
      );

  Widget _item(Map<String, dynamic> d, {bool photos = false}) {
    final name = (d['name'] ?? d['title'] ?? '').toString();
    final desc = (d['description'] ?? d['body'] ?? '').toString();
    final phone = (d['phone'] ?? '').toString();
    final web = (d['website'] ?? d['cta_url'] ?? '').toString();
    final cat = (d['category'] ?? '').toString();
    final image = photos ? (d['image_url'] ?? '').toString() : '';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withOpacity(0.35))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _thumb(image, cat),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                  ),
                  if (d['is_verified'] == true)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(Icons.verified,
                          size: 16, color: Color(0xff3ddc84)),
                    ),
                ]),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(desc,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _muted, fontSize: 13, height: 1.35)),
                ],
                if (phone.isNotEmpty || web.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (phone.isNotEmpty)
                      _pill(
                          'Call',
                          Icons.call,
                          () => _open(
                              'tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}')),
                    if (web.isNotEmpty)
                      _pill('Website', Icons.language, () => _open(web)),
                  ]),
                ],
              ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('partnerDirectory')
          .where('is_active', isEqualTo: true)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: _gold));
        }
        final docs = snap.data!.docs.map((d) => d.data()).toList()
          ..sort((a, b) {
            final x = a['sort_order'], y = b['sort_order'];
            return ((x is num) ? x : 1 << 30)
                .compareTo((y is num) ? y : 1 << 30);
          });
        final help = docs
            .where((d) => !_isCommunity((d['category'] ?? '').toString()))
            .toList();
        final comm = docs
            .where((d) => _isCommunity((d['category'] ?? '').toString()))
            .toList();
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 160),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _title('Help right now', 'Legal aid, skilled trades and hotlines'),
            if (help.isEmpty)
              const Text('No partners to show yet.',
                  style: TextStyle(color: _muted)),
            for (final d in help) _item(d),
            _title('Community Partners',
                'Funeral & Memorial, Grocery & Repast, Florists & Gifts, Estate & Family, Licensed Educational Resources'),
            for (final k in _community)
              if (comm.any((d) => (d['category'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(k[1] as String))) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 4),
                  child: Text(k[0] as String,
                      style: const TextStyle(
                          color: _gold,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                ),
                for (final d in comm.where((d) => (d['category'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(k[1] as String)))
                  _item(d, photos: true),
              ],
            if (comm.isEmpty)
              const Text('Community partners will appear here.',
                  style: TextStyle(color: _muted)),
            if (uid != null)
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .snapshots(),
                builder: (context, us) {
                  if (us.data?.data()?['ads_enabled'] == false) {
                    return const SizedBox.shrink();
                  }
                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('partnerOffers')
                        .where('is_active', isEqualTo: true)
                        .snapshots(),
                    builder: (context, os) {
                      final offers = (os.data?.docs ?? const [])
                          .map((d) => d.data())
                          .where(
                              (o) => (o['type'] ?? '').toString() != 'network')
                          .toList();
                      if (offers.isEmpty) return const SizedBox.shrink();
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8, top: 8),
                              child: Text('Partner offers \u00b7 Sponsored',
                                  style: TextStyle(
                                      color: _gold,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                            ),
                            for (final o in offers)
                              _item(<String, dynamic>{
                                'name': (o['title'] ?? o['sponsor_label'] ?? '')
                                    .toString(),
                                'description': (o['body'] ?? '').toString(),
                                'website':
                                    (o['cta_url'] ?? o['url'] ?? '').toString(),
                                'image_url': (o['image_url'] ?? '').toString(),
                                'category': 'partner',
                              }, photos: true),
                          ]);
                    },
                  );
                },
              ),
          ]),
        );
      },
    );
  }
}
