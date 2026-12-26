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
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '/custom_code/widgets/memorial_center.dart';
import '/app_state.dart';
import '/custom_code/widgets/pitch_demo_listener.dart';
import '/custom_code/widgets/partner_offers_section.dart';
import '/custom_code/actions/demo_guard.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kPdfamOnboardingKey = 'pdfam_onboarding_seen';

/// Shows the full-screen welcome slides. Used on first launch and from
/// "View welcome slides" in the How it works sheet.
Future<void> showPdfamWelcomeSlides(BuildContext context) =>
    showPdfamWelcomeSlidesOn(Navigator.of(context, rootNavigator: true));

Future<void> showPdfamWelcomeSlidesOn(NavigatorState nav) async {
  await nav.push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const _PdfamWelcomeSlides(),
    ),
  );
}

/// Zero-size widget for DashboardPage: on the first run it shows the slides
/// once (shared_preferences key pdfam_onboarding_seen).
class OnboardingGate extends StatefulWidget {
  const OnboardingGate({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  @override
  void initState() {
    super.initState();
    if (!kDemoMode) _check();
  }

  Future<void> _check() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (await pitchIsDemoAccount()) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      // Brand-new accounts choose what they came to do before anything else.
      final me = FirebaseAuth.instance.currentUser?.uid;
      if (me != null) {
        final s = await FirebaseFirestore.instance
            .collection('profileSettings')
            .doc(me)
            .get();
        if (s.data()?['onboardingDone'] == false && mounted) {
          final nav = Navigator.of(context, rootNavigator: true);
          final memorial = await nav.push<bool>(
              MaterialPageRoute<bool>(builder: (_) => const _StartChoice()));
          if (memorial == true && mounted) {
            nav.push(MaterialPageRoute<void>(
                builder: (_) => const PdfamMemorialFormScreen()));
            // The memorial steps replace each other; wait until they are all closed.
            do {
              await Future<void>.delayed(const Duration(milliseconds: 400));
            } while (mounted && ModalRoute.of(context)?.isCurrent != true);
          }
          if (!mounted) return;
        }
      }
      if (prefs.getBool(kPdfamOnboardingKey) != true) {
        await showPdfamWelcomeSlides(context);
        await prefs.setBool(kPdfamOnboardingKey, true);
      }
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || !mounted) return;
      final db = FirebaseFirestore.instance;
      final settings = await db.collection('profileSettings').doc(uid).get();
      final profile = await db.collection('users').doc(uid).get();
      final h = (profile.data()?['user_handle'] ?? '')
          .toString()
          .replaceFirst('@', '')
          .trim();
      // Older handles that contain a space must be replaced (data is kept).
      final badHandle = RegExp(r'\s').hasMatch(h);
      if (settings.data()?['onboardingDone'] != false && !badHandle) return;
      if (mounted && FirebaseAuth.instance.currentUser?.uid == uid) {
        await Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(
                builder: (_) => _Setup(uid, h.isNotEmpty && !badHandle,
                    fixOnly: badHandle &&
                        settings.data()?['onboardingDone'] != false)));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _PdfamWelcomeSlides extends StatefulWidget {
  const _PdfamWelcomeSlides();

  @override
  State<_PdfamWelcomeSlides> createState() => _PdfamWelcomeSlidesState();
}

class _PdfamWelcomeSlidesState extends State<_PdfamWelcomeSlides> {
  final pager = PageController();
  int current = 0;
  static const slides = [
    [
      'Preserving Memories Privately',
      'A quiet, sacred space to keep your voice, photos, and family legacy safe forever.'
    ],
    [
      'Support Family Without Sharing Contact Info',
      'Send private Love Tokens directly to loved ones using only their @handle.'
    ],
    [
      'Love Tokens, Legacy Vault & Healing Sounds',
      'Everything your family needs to stay connected, protected, and comforted.'
    ]
  ];
  @override
  void dispose() {
    pager.dispose();
    super.dispose();
  }

  void finish() => Navigator.of(context).pop();
  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
        backgroundColor: _navy,
        body: Stack(children: [
          Column(children: [
            Expanded(
                child: PageView.builder(
                    controller: pager,
                    itemCount: 3,
                    onPageChanged: (i) => setState(() => current = i),
                    itemBuilder: (ctx, i) {
                      final height = MediaQuery.sizeOf(ctx).height * .60;
                      return SingleChildScrollView(
                          child: Column(children: [
                        SizedBox(
                            height: height,
                            width: double.infinity,
                            child: Stack(fit: StackFit.expand, children: [
                              const DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [Color(0xFF1C3A70), _navy]))),
                              Image.asset('assets/images/welcome_${i + 1}.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                      child: Icon(Icons.auto_awesome_outlined,
                                          size: 56, color: _gold))),
                              const DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                    Color(0x66060E1F),
                                    Colors.transparent,
                                    Colors.transparent,
                                    _navy
                                  ],
                                          stops: [
                                    0,
                                    .22,
                                    .6,
                                    1
                                  ]))),
                              Positioned(
                                  bottom: 4,
                                  left: 22,
                                  right: 22,
                                  child: Text(slides[i][0],
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.lora(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w600,
                                          height: 1.18,
                                          color: const Color(0xFFE8C96A),
                                          shadows: const [
                                            Shadow(
                                                color: Colors.black87,
                                                blurRadius: 12)
                                          ])))
                            ])),
                        Padding(
                            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                            child: Text(slides[i][1],
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Color(0xB3F5F1E6),
                                    fontSize: 16,
                                    height: 1.45))),
                        if (i == 2)
                          const Padding(
                              padding: EdgeInsets.fromLTRB(22, 10, 22, 0),
                              child: AdsPrefSwitch(showNote: false))
                      ]));
                    })),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (int i = 0; i < 3; i++)
                AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: i == current ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                        color: i == current ? _gold : theme.tertiary,
                        borderRadius: BorderRadius.circular(8)))
            ]),
            SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                child: _goldButton(
                    current == 2 ? 'Get Started' : 'Next',
                    () => current == 2
                        ? finish()
                        : pager.nextPage(
                            duration: const Duration(milliseconds: 290),
                            curve: Curves.easeOut)))
          ]),
          SafeArea(
              child: Align(
                  alignment: Alignment.topRight,
                  child: TextButton(
                      onPressed: finish,
                      child: const Text('Skip',
                          style: TextStyle(color: Color(0xFFF5F1E6), shadows: [
                            Shadow(color: Colors.black, blurRadius: 6)
                          ])))))
        ]));
  }
}

const _navy = Color(0xFF060E1F), _gold = Color(0xFFD4AF37);
Widget _goldButton(String label, VoidCallback? tap) => SizedBox(
    width: double.infinity,
    height: 54,
    child: ElevatedButton(
        style: ElevatedButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: _navy,
            disabledBackgroundColor: _gold.withOpacity(.38),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        onPressed: tap,
        child: Text(label,
            style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))));

/// First step after sign-up: my own page, or a memorial for a loved one.
class _StartChoice extends StatelessWidget {
  const _StartChoice();

  Widget _card(BuildContext context, IconData icon, String title, String text,
          bool memorial) =>
      GestureDetector(
        onTap: () => Navigator.pop(context, memorial),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.6)),
              gradient: pdfamCardGradient),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: _gold, size: 34),
            const SizedBox(height: 14),
            Text(title,
                style: GoogleFonts.lora(
                    color: Color(0xFFF5F1E6),
                    fontSize: 21,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(text,
                style: const TextStyle(
                    color: Color(0xFFB9C2D6), fontSize: 14, height: 1.4)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: false,
      child: Scaffold(
          backgroundColor: _navy,
          body: SafeArea(
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
                  children: [
                Text('Where would you like to begin?',
                    style: GoogleFonts.lora(
                        color: Color(0xFFF5F1E6),
                        fontSize: 28,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 28),
                _card(
                    context,
                    Icons.person_outline,
                    'Set Up My Own Legacy Page',
                    'For living members. Share your story and hold your memories close.',
                    false),
                _card(
                    context,
                    Icons.local_florist_outlined,
                    'Honor a Loved One Who Passed',
                    'Create a Memorial Page under your own account.',
                    true),
              ]))));
}

class _Setup extends StatefulWidget {
  const _Setup(this.uid, this.hasHandle, {this.fixOnly = false});
  final String uid;
  final bool hasHandle, fixOnly;
  @override
  State<_Setup> createState() => _SetupState();
}

class _SetupState extends State<_Setup> {
  final db = FirebaseFirestore.instance;
  final fn = FirebaseFunctions.instanceFor(region: 'us-central1');
  late final user = db.collection('users').doc(widget.uid);
  late final followers = user
      .collection('followers')
      .where('status', isEqualTo: 'approved')
      .snapshots();
  late bool circle = widget.hasHandle;
  final selected = <String>{};
  final controller = TextEditingController();
  String error = '', available = '';
  bool busy = false;
  Timer? debounce;
  int generation = 0;
  String get name =>
      controller.text.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();
  @override
  void dispose() {
    debounce?.cancel();
    controller.dispose();
    super.dispose();
  }

  Future<bool> free(String h) async {
    final existing = await db
        .collection('usernames')
        .where('handle', isEqualTo: h)
        .limit(1)
        .get(const GetOptions(source: Source.server));
    if (existing.docs.isNotEmpty) return false;
    final result = await fn.httpsCallable('lookupHandle').call({'handle': h});
    return result.data['found'] == false && result.data['self'] != true;
  }

  void check(String _) {
    final h = name, n = ++generation;
    debounce?.cancel();
    setState(() {
      available = '';
      error = '';
    });
    if (h.isEmpty) return;
    if (!RegExp(r'^[a-z0-9_.]{3,20}$').hasMatch(h)) {
      setState(() => error =
          'Use 3–20 lowercase letters, numbers, dots or underscores. No spaces.');
      return;
    }
    debounce = Timer(const Duration(milliseconds: 320), () async {
      try {
        final ok = await free(h);
        if (mounted && generation == n)
          setState(() {
            if (ok) {
              available = h;
            } else {
              error = 'That handle is taken.';
            }
          });
      } catch (_) {
        if (mounted && generation == n)
          setState(() => error = 'Could not check this handle. Try again.');
      }
    });
  }

  Future<void> submit({bool skip = false}) async {
    if (busy || FirebaseAuth.instance.currentUser?.uid != widget.uid) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      if (!circle) {
        final h = name;
        if (available != h || h.isEmpty || !await free(h))
          throw StateError('taken');
        final ref = db.collection('usernames').doc(h);
        await db.runTransaction((tx) async {
          if ((await tx.get(ref)).exists) throw StateError('taken');
          tx.set(ref, {
            'handle': h,
            'uid': widget.uid,
            'created_time': FieldValue.serverTimestamp()
          });
          tx.update(user, {'user_handle': '@$h'});
          tx.set(db.collection('publicProfiles').doc(widget.uid),
              {'uid': widget.uid, 'handle': '@$h'}, SetOptions(merge: true));
        });
        FFAppState().update(() => FFAppState().displayHandle = '@$h');
        if (widget.fixOnly) {
          try {
            final old = await db
                .collection('usernames')
                .where('uid', isEqualTo: widget.uid)
                .get();
            for (final d in old.docs) {
              if (d.id != h) await d.reference.delete();
            }
          } catch (_) {}
          if (mounted) Navigator.of(context).pop();
          return;
        }
        if (mounted) setState(() => circle = true);
      } else {
        if (!skip) {
          for (final id in selected.toList()) {
            await fn.httpsCallable('addToLegacyCircle').call({'memberUid': id});
            selected.remove(id);
          }
        }
        await db
            .collection('profileSettings')
            .doc(widget.uid)
            .set({'onboardingDone': true}, SetOptions(merge: true));
        if (mounted) Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted)
        setState(() => error = e is StateError
            ? 'That handle is taken. Try another.'
            : circle
                ? 'Could not save. Only approved followers can join. Please retry.'
                : 'Could not claim your handle. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> find() async {
    var text = '';
    final h = await showDialog<String>(
        context: context,
        builder: (ctx) => PdfamDialog(
                backgroundColor: _navy,
                title: const Text('Find by @handle'),
                content: TextField(
                    autofocus: true,
                    onChanged: (s) => text = s,
                    decoration: const InputDecoration(hintText: '@handle')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, text.trim()),
                      child: const Text('Find Member'))
                ]));
    if (h == null || h.isEmpty || !mounted) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final res = await fn.httpsCallable('lookupHandle').call({'handle': h});
      final id = res.data['uid'] as String?;
      if (id == null) {
        if (mounted)
          setState(() => error = 'No other member found with that handle.');
        return;
      }
      final doc = await user.collection('followers').doc(id).get();
      if (mounted)
        setState(() {
          if (doc.data()?['status'] == 'approved') {
            selected.add(id);
          } else {
            error = 'This member needs to be an approved follower first.';
          }
        });
    } catch (_) {
      if (mounted)
        setState(() => error = 'Could not find this member. Try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget person(String uid, String handle) {
    final picked = selected.contains(uid);
    return InkWell(
        onTap: busy
            ? null
            : () => setState(() {
                  if (!selected.add(uid)) selected.remove(uid);
                  error = '';
                }),
        child: SizedBox(
            width: 88,
            child: Column(children: [
              Stack(children: [
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream:
                        db.collection('publicProfiles').doc(uid).snapshots(),
                    builder: (ctx, s) {
                      final url =
                          (s.data?.data()?['photo_url'] ?? '').toString();
                      return CircleAvatar(
                          radius: 32,
                          backgroundColor: const Color(0xFF1C3A70),
                          foregroundImage:
                              url.isEmpty ? null : NetworkImage(url),
                          child: const Icon(Icons.person, color: _gold));
                    }),
                if (picked)
                  const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                          radius: 12,
                          backgroundColor: _gold,
                          child: Icon(Icons.check, size: 18, color: _navy)))
              ]),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('@${handle.replaceFirst('@', '')}',
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(color: Color(0xFFF5F1E6))))
            ])));
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !busy,
      child: Scaffold(
          backgroundColor: _navy,
          body: SafeArea(
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
                  children: [
                Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                        backgroundColor: const Color(0xFF0C224A),
                        label: Text(circle ? 'Last step' : 'Step 1 of 2',
                            style: const TextStyle(color: _gold)))),
                const SizedBox(height: 20),
                Text(
                    circle
                        ? 'Hand-Pick Your Legacy Circle'
                        : 'Claim Your Private @handle',
                    style: GoogleFonts.lora(
                        color: Color(0xFFF5F1E6),
                        fontSize: 29,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 24),
                if (!circle) ...[
                  TextField(
                      controller: controller,
                      enabled: !busy,
                      onChanged: check,
                      autocorrect: false,
                      maxLength: 21,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'[A-Za-z0-9_.@]'))
                      ],
                      style: const TextStyle(color: Color(0xFFF5F1E6)),
                      decoration: const InputDecoration(
                          hintText: '@handle',
                          hintStyle: TextStyle(color: Color(0xFFC9CDE6)),
                          border: OutlineInputBorder())),
                  if (available.isNotEmpty)
                    Text('✓ @$available is available',
                        style: const TextStyle(color: _gold)),
                  const Text('Can be changed anytime',
                      style: TextStyle(color: Color(0xB3F5F1E6))),
                ] else ...[
                  const Text(
                      'Choose the approved followers you want to keep close.',
                      style: TextStyle(color: Color(0xB3F5F1E6))),
                  const SizedBox(height: 24),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: followers,
                      builder: (ctx, s) {
                        if (s.hasError)
                          return const Text(
                              'Unable to load followers right now.');
                        if (!s.hasData)
                          return const LinearProgressIndicator(color: _gold);
                        if (s.data!.docs.isEmpty) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: _gold.withOpacity(0.35)),
                                gradient: pdfamCardGradient),
                            child: Column(children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _gold.withOpacity(0.14),
                                    border: Border.all(
                                        color: _gold.withOpacity(0.6))),
                                child: const Icon(Icons.groups_2_outlined,
                                    color: _gold, size: 28),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                  'Your approved followers will appear here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Color(0xFFF5F1E6),
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              const Text(
                                  'You can add family and friends any time from Edit Profile.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Color(0xB3F5F1E6), fontSize: 13)),
                            ]),
                          );
                        }
                        return Wrap(spacing: 10, runSpacing: 16, children: [
                          for (final d in s.data!.docs)
                            person(
                                d.id,
                                (d.data()['follower_handle'] ?? 'member')
                                    .toString())
                        ]);
                      }),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            side: BorderSide(color: _gold.withOpacity(0.7)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16))),
                        onPressed: busy ? null : find,
                        child: const Text('+ Add Member',
                            style: TextStyle(color: _gold))),
                  ),
                ],
                if (error.isNotEmpty)
                  Text(error, style: const TextStyle(color: Colors.redAccent)),
                const SizedBox(height: 24),
                _goldButton(
                    busy
                        ? 'Please wait'
                        : circle
                            ? 'Save Circle'
                            : 'Continue',
                    busy || (!circle && available.isEmpty)
                        ? null
                        : () => submit()),
                if (circle) const SizedBox(height: 8),
                if (circle)
                  TextButton(
                      onPressed: busy ? null : () => submit(skip: true),
                      child: const Text('Skip for now',
                          style: TextStyle(color: Color(0xB3F5F1E6))))
              ]))));
}
