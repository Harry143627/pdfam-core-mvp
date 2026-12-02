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

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '/flutter_flow/nav/nav.dart' show appNavigatorKey;

// ---------------------------------------------------------------------------
// M10 Pitch Demo Mode shared helpers. Everything here is inert unless
// pitchDemo/{myUid} exists (or, if that doc cannot be read, the signed-in
// email is one of the *.pitch@pdfam.app demo accounts).
// ---------------------------------------------------------------------------

const Color kPitchGold = Color(0xFFE5C185);
const Color kPitchNavy = Color(0xFF0B0F2B);

class PitchLegacy {
  const PitchLegacy({
    required this.handle,
    required this.name,
    required this.bio,
    required this.photo,
    required this.beneficiaryName,
  });
  final String handle;
  final String name;
  final String bio;
  final String photo;
  final String beneficiaryName;
}

/// Lowercase handle (no @) -> legacy profile shown in the Send Love flow.
const Map<String, PitchLegacy> kPitchLegacy = {
  'marcusvancelegacy': PitchLegacy(
    handle: '@MarcusVanceLegacy',
    name: 'Marcus Vance',
    bio:
        'Beloved father, jazz enthusiast, and Philly community mentor. Forever in our hearts—thank you for keeping his memory and family supported.',
    photo: 'https://pdfam-e9erit.web.app/demo/marcus.jpg',
    beneficiaryName: 'Elena Vance',
  ),
  'mayacarter': PitchLegacy(
    handle: '@MayaCarter',
    name: 'Maya Lin-Carter',
    bio:
        'Building a generational safety net for my family. Sharing cherished moments, favorite gospel & soul playlists, and peace of mind.',
    photo: 'https://pdfam-e9erit.web.app/demo/maya.jpg',
    beneficiaryName: 'Jordan Carter',
  ),
  'carlosrivera': PitchLegacy(
    handle: '@CarlosRivera',
    name: 'Carlos Rivera',
    bio:
        'Devoted husband, coach, and lifelong friend. Tap Send Love to support the Rivera family sanctuary directly.',
    photo: 'https://pdfam-e9erit.web.app/demo/carlos.jpg',
    beneficiaryName: 'Sofia Rivera',
  ),
  'priyapatellegacy': PitchLegacy(
    handle: '@PriyaPatelLegacy',
    name: 'Priya Patel',
    bio:
        'Educator, grandmother, and believer in community care. Celebrating a life of service and love.',
    photo: 'https://pdfam-e9erit.web.app/demo/priya.jpg',
    beneficiaryName: 'Arjun Patel',
  ),
};

/// Beneficiary demo email -> the legacy @handle they inherit.
const Map<String, String> kPitchBeneficiaryOf = {
  'elena.pitch@pdfam.app': '@MarcusVanceLegacy',
  'jordan.pitch@pdfam.app': '@MayaCarter',
  'sofia.pitch@pdfam.app': '@CarlosRivera',
  'arjun.pitch@pdfam.app': '@PriyaPatelLegacy',
};

/// Set by the demo redirect; consumed by QuickSendLove to focus its field.
bool pitchFocusSendPending = false;
final ValueNotifier<int> pitchFocusSendTick = ValueNotifier<int>(0);

/// Go to the Home tab even when another tab is showing. Tab switches keep the
/// same router location, so goNamed alone cannot change tabs: clear the stack,
/// then press the bottom bar's Home item (tab 0) if another tab is selected.
void pitchGoHome(GoRouter router) {
  router.goNamed('DashboardPage');
  for (final ms in const [250, 700, 1400]) {
    Timer(Duration(milliseconds: ms), _pitchSelectHomeTab);
  }
}

void _pitchSelectHomeTab() {
  BottomNavigationBar? bar;
  void visit(Element e) {
    if (bar != null) return;
    final w = e.widget;
    if (w is BottomNavigationBar) {
      bar = w;
      return;
    }
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  final b = bar;
  if (b == null) return;
  if (b.currentIndex != 0) b.onTap?.call(0);
}

bool? _pitchCache;
String? _pitchCacheUid;

bool _pitchEmailGuess() {
  final e = (FirebaseAuth.instance.currentUser?.email ?? '').toLowerCase();
  return e.endsWith('.pitch@pdfam.app');
}

/// Synchronous best guess (cached doc check, else email pattern).
bool pitchIsDemoSync() {
  final u = FirebaseAuth.instance.currentUser;
  if (u == null) return false;
  if (_pitchCacheUid != u.uid) return _pitchEmailGuess();
  return _pitchCache ?? _pitchEmailGuess();
}

/// Authoritative check: pitchDemo/{myUid} exists.
Future<bool> pitchIsDemoAccount() async {
  final u = FirebaseAuth.instance.currentUser;
  if (u == null) return false;
  if (_pitchCacheUid == u.uid && _pitchCache != null) return _pitchCache!;
  bool result;
  try {
    final d = await FirebaseFirestore.instance
        .collection('pitchDemo')
        .doc(u.uid)
        .get();
    result = d.exists;
  } catch (_) {
    result = _pitchEmailGuess();
  }
  _pitchCacheUid = u.uid;
  _pitchCache = result;
  return result;
}

String pitchMoney(num cents) {
  final neg = cents < 0;
  final v = cents.abs().round();
  final dollars = (v ~/ 100).toString();
  final buf = StringBuffer();
  for (int i = 0; i < dollars.length; i++) {
    if (i > 0 && (dollars.length - i) % 3 == 0) buf.write(',');
    buf.write(dollars[i]);
  }
  final c = (v % 100).toString().padLeft(2, '0');
  return '${neg ? '-' : ''}\$${buf.toString()}.$c';
}

Future<bool> pitchReset() async {
  try {
    await FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('pitchDemoReset')
        .call();
    return true;
  } catch (_) {
    return false;
  }
}

OverlayEntry? _pitchBannerEntry;

void pitchShowBanner(String text) {
  final overlay = appNavigatorKey.currentState?.overlay;
  if (overlay == null) return;
  try {
    _pitchBannerEntry?.remove();
  } catch (_) {}
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _PitchBanner(
      text: text,
      onDone: () {
        try {
          entry.remove();
        } catch (_) {}
        if (identical(_pitchBannerEntry, entry)) _pitchBannerEntry = null;
      },
    ),
  );
  _pitchBannerEntry = entry;
  overlay.insert(entry);
  HapticFeedback.heavyImpact();
}

class _PitchBanner extends StatefulWidget {
  const _PitchBanner({required this.text, required this.onDone});
  final String text;
  final VoidCallback onDone;

  @override
  State<_PitchBanner> createState() => _PitchBannerState();
}

class _PitchBannerState extends State<_PitchBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _c.forward();
    _t = Timer(const Duration(seconds: 5), () async {
      if (!mounted) return;
      await _c.reverse();
      widget.onDone();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final slide = CurvedAnimation(
        parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, -1.2), end: Offset.zero)
            .animate(slide),
        child: GestureDetector(
          onTap: () {
            _t?.cancel();
            _c.reverse().then((_) => widget.onDone());
          },
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: EdgeInsets.fromLTRB(12, top + 8, 12, 0),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF3D9A4), Color(0xFFE5C185)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                      color: kPitchGold.withOpacity(0.5),
                      blurRadius: 24,
                      spreadRadius: 1),
                ],
              ),
              child: Text(
                widget.text,
                style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: kPitchNavy),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Zero-size widget for Home and every main tab: listens to
/// pitchDemoEvents where to_uid == my uid and shows a gold banner on each
/// NEW event (events that already existed at app start are ignored).
class PitchDemoListener extends StatefulWidget {
  const PitchDemoListener({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<PitchDemoListener> createState() => _PitchDemoListenerState();
}

class _PitchDemoListenerState extends State<PitchDemoListener> {
  static final Set<String> _seen = <String>{};
  static bool _seeded = false;
  static String? _seedUid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    if (!await pitchIsDemoAccount()) return;
    if (!mounted) return;
    if (_seedUid != uid) {
      _seedUid = uid;
      _seen.clear();
      _seeded = false;
    }
    _sub = FirebaseFirestore.instance
        .collection('pitchDemoEvents')
        .where('to_uid', isEqualTo: uid)
        .snapshots()
        .listen(_onSnap, onError: (_) {});
  }

  void _onSnap(QuerySnapshot<Map<String, dynamic>> snap) {
    if (!_seeded) {
      for (final d in snap.docs) {
        _seen.add(d.id);
      }
      // Only trust the baseline once the server has answered.
      if (!snap.metadata.isFromCache) _seeded = true;
      return;
    }
    final fresh = snap.docs.where((d) => !_seen.contains(d.id)).toList();
    if (fresh.isEmpty) return;
    for (final d in fresh) {
      _seen.add(d.id);
    }
    fresh.sort((a, b) {
      final ta = a.data()['created_at'];
      final tb = b.data()['created_at'];
      final ma = ta is Timestamp ? ta.millisecondsSinceEpoch : 1 << 50;
      final mb = tb is Timestamp ? tb.millisecondsSinceEpoch : 1 << 50;
      return ma.compareTo(mb);
    });
    final e = fresh.last.data();
    final cents = (e['amount_cents'] is num) ? (e['amount_cents'] as num) : 0;
    final from = (e['from_name'] ?? 'a friend').toString();
    final legacy = (e['legacy_name'] ?? '').toString();
    pitchShowBanner(
        '\u{1F49B} Love Token received · ${pitchMoney(cents)} from $from in memory of $legacy');
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
