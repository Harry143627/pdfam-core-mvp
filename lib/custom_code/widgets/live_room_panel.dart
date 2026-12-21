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

import '/custom_code/actions/demo_guard.dart';
import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '/app_constants.dart' show FFAppConstants;
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Everything below the video in the Live Room: stats, hearts, raise hand,
/// report, love tokens, live chat and host/admin controls.
class LiveRoomPanel extends StatefulWidget {
  const LiveRoomPanel({
    super.key,
    this.width,
    this.height,
    this.sessionId,
  });

  final double? width;
  final double? height;
  final String? sessionId;

  @override
  State<LiveRoomPanel> createState() => _LiveRoomPanelState();
}

class _LiveRoomPanelState extends State<LiveRoomPanel> {
  static const Color _gold = Color(0xFFE5C185);
  static const Color _navy = Color(0xFF0A0E29);
  static const Color _card = Color(0xFF12183D);
  static const Color _card2 = Color(0xFF1B2350);
  static const Color _muted = Color(0xFFA0A5C2);
  static const Color _red = Color(0xFFE5484D);

  final TextEditingController _chat = TextEditingController();
  final ScrollController _scroll = ScrollController();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sessionSub;
  Map<String, dynamic> _s = <String, dynamic>{};
  bool _sessionLoaded = false;
  bool _isAdmin = false;
  String _myHandle = '';
  final Map<String, String> _handles = <String, String>{};
  final List<_Heart> _hearts = <_Heart>[];
  int _lastHeartCount = -1;
  int _heartSeq = 0;
  bool _sending = false;
  int _lastMsgCount = 0;

  String get _sid => (widget.sessionId ?? '').trim();
  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  List<String> _list(String key) {
    final v = _s[key];
    if (v is List) return v.map((e) => e.toString()).toList();
    return <String>[];
  }

  bool get _isHostUser => _me.isNotEmpty && (_s['host_uid'] ?? '') == _me;
  bool get _canModerate => _isHostUser || _isAdmin;
  bool get _isSpeaker => _list('speaker_uids').contains(_me);
  bool get _isMuted => _list('muted_uids').contains(_me);
  bool get _isRemoved => _list('removed_uids').contains(_me);
  bool get _isLive => (_s['status'] ?? 'live') == 'live';
  bool get _hasRaised => _list('raised_hand_uids').contains(_me);

  Timer? _hb;

  void _beat() {
    if (_sid.isEmpty || !_isHostUser || !_isLive) return;
    FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable('liveHeartbeat')
        .call(<String, dynamic>{'sessionId': _sid}).then<void>((_) {},
            onError: (_) {});
  }

  @override
  void initState() {
    super.initState();
    _hb = Timer.periodic(const Duration(seconds: 60), (_) => _beat());
    Timer(const Duration(seconds: 4), _beat);
    _loadMe();
    if (_sid.isNotEmpty) {
      _sessionSub = _db.collection('liveSessions').doc(_sid).snapshots().listen(
        (snap) {
          if (!mounted || !snap.exists) return;
          final d = snap.data() ?? <String, dynamic>{};
          final hc =
              (d['heart_count'] is num) ? (d['heart_count'] as num).toInt() : 0;
          if (_lastHeartCount >= 0 && hc > _lastHeartCount) {
            final n = (hc - _lastHeartCount).clamp(1, 3);
            for (var i = 0; i < n; i++) {
              _spawnHeart();
            }
          }
          _lastHeartCount = hc;
          setState(() {
            _s = d;
            _sessionLoaded = true;
          });
        },
        onError: (e) {
          if (mounted) setState(() => _sessionLoaded = true);
        },
      );
    }
  }

  Future<void> _loadMe() async {
    if (_me.isEmpty) return;
    try {
      final u = await _db.collection('users').doc(_me).get();
      final d = u.data() ?? <String, dynamic>{};
      final h = (d['user_handle'] ?? '').toString();
      if (mounted) {
        setState(() {
          _isAdmin = d['is_admin'] == true;
          _myHandle = h.isEmpty ? '' : (h.startsWith('@') ? h : '@' + h);
        });
      }
    } catch (_) {}
  }

  Future<String> _handleOf(String uid) async {
    if (uid.isEmpty) return '';
    final cached = _handles[uid];
    if (cached != null && cached.isNotEmpty) return cached;
    try {
      final u = await _db.collection('users').doc(uid).get();
      final h = (u.data()?['user_handle'] ?? '').toString();
      final v = h.isEmpty ? 'A member' : (h.startsWith('@') ? h : '@' + h);
      _handles[uid] = v;
      return v;
    } catch (_) {
      return 'A member';
    }
  }

  @override
  void dispose() {
    _hb?.cancel();
    _sessionSub?.cancel();
    _chat.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---------- helpers ----------

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(m), duration: const Duration(seconds: 3)),
    );
  }

  Map<String, dynamic> _decode(String raw) {
    try {
      final v = jsonDecode(raw);
      if (v is Map) return Map<String, dynamic>.from(v);
    } catch (_) {}
    return <String, dynamic>{'error': 'Unexpected response.'};
  }

  /// Runs a callable-result future and toasts on error. Returns true on success.
  Future<bool> _run(Future<String> call, {String? ok}) async {
    final res = _decode(await call);
    if (res['error'] != null) {
      _toast(res['error'].toString());
      return false;
    }
    if (ok != null) _toast(ok);
    return true;
  }

  void _spawnHeart() {
    if (!mounted) return;
    final h = _Heart(_heartSeq++, 8.0 + (_heartSeq % 5) * 9.0);
    setState(() {
      _hearts.add(h);
      if (_hearts.length > 12) _hearts.removeAt(0);
    });
    Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _hearts.remove(h));
    });
  }

  // ---------- actions ----------

  Future<void> _sendHeart() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    if (!_isLive || _isRemoved) return;
    _spawnHeart();
    final res = _decode(await sendLiveHeart(_sid));
    // Rate-limit errors are expected when tapping fast; ignore silently.
    if (res['error'] != null &&
        !res['error'].toString().toLowerCase().contains('hearts')) {
      _toast(res['error'].toString());
    }
  }

  Future<void> _toggleHand() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final next = !_hasRaised;
    await _run(raiseHand(_sid, next),
        ok: next ? 'Hand raised. The host will see it.' : 'Hand lowered.');
  }

  Future<void> _sendChat() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final text = _chat.text.trim();
    if (text.isEmpty || _sending || _me.isEmpty) return;
    if (text.length > 300) {
      _toast('Messages can be up to 300 characters.');
      return;
    }
    setState(() => _sending = true);
    try {
      if (_myHandle.isEmpty) await _loadMe();
      await _db.collection('liveMessages').add({
        'session_id': _sid,
        'sender_uid': _me,
        'sender_handle': _myHandle,
        'text': text,
        'type': 'chat',
        'deleted': false,
        'created_at': FieldValue.serverTimestamp(),
      });
      _chat.clear();
    } catch (e) {
      _toast('Could not send your message.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendToken(int cents) async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final featured = (_s['featured_handle'] ?? '').toString().trim();
    final recipient =
        featured.isNotEmpty ? featured : (_s['host_handle'] ?? '').toString();
    if (recipient.isEmpty) {
      _toast('No recipient is available for this live.');
      return;
    }
    final res = _decode(await createLiveLoveToken(recipient, cents, _sid));
    if (res['error'] != null) {
      final msg = res['error'].toString();
      if (msg.toLowerCase().contains('activated payouts')) {
        _toast("This host hasn't activated payouts yet");
      } else {
        _toast(msg);
      }
      return;
    }
    final url = (res['url'] ?? '').toString();
    if (url.isEmpty) {
      _toast('Could not start checkout.');
      return;
    }
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      _toast('Could not open checkout.');
    }
  }

  Future<void> _confirmEnd() async {
    if (kDemoMode) {
      pdfamDemoSnack();
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        title:
            const Text('End this live?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Everyone will be disconnected.',
          style: TextStyle(color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: _muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('End Live', style: TextStyle(color: _red)),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final ok = await _run(endLive(_sid), ok: 'Live ended.');
    if (ok && mounted && context.canPop()) context.pop();
  }

  // ---------- sheets ----------

  Future<void> _openReport() async {
    String reason = 'Harassment';
    final details = TextEditingController();
    final reasons = [
      'Harassment',
      'Hate or abuse',
      'Self-harm concern',
      'Spam',
      'Other'
    ];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setM) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Report this live',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in reasons)
                        PdfamTapEffect(
                          onTap: () => setM(() => reason = r),
                          borderRadius: 20.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: reason == r ? _gold : _card2,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(r,
                                style: TextStyle(
                                  color: reason == r ? _navy : Colors.white,
                                  fontSize: 13,
                                )),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: details,
                    maxLines: 3,
                    maxLength: 500,
                    style: const TextStyle(color: Colors.white),
                    decoration: _input('Details (optional)'),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: _navy,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        try {
                          await _db.collection('liveReports').add({
                            'session_id': _sid,
                            'reporter_uid': _me,
                            'reporter_handle': _myHandle,
                            'reported_uid': (_s['host_uid'] ?? '').toString(),
                            'reason': reason,
                            'details': details.text.trim(),
                            'status': 'Open',
                            'created_at': FieldValue.serverTimestamp(),
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                          _toast(
                              'Thank you. Your report was sent to our team.');
                        } catch (e) {
                          _toast(
                              'Could not send the report. Please try again.');
                        }
                      },
                      child: const Text('Send report',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
    details.dispose();
  }

  InputDecoration _input(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _muted),
      filled: true,
      fillColor: _card2,
      counterStyle: const TextStyle(color: _muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Future<void> _openHands() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _PeopleSheet(
        sessionId: _sid,
        mode: 'hands',
        resolve: _handleOf,
        onApprove: (uid, approve) => _run(respondToHand(_sid, uid, approve)),
        onUnspeak: (uid) => _run(moderateLive(_sid, uid, 'unspeak')),
      ),
    );
  }

  Future<void> _openSpeakers() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _PeopleSheet(
        sessionId: _sid,
        mode: 'speakers',
        resolve: _handleOf,
        onApprove: (uid, approve) => _run(respondToHand(_sid, uid, approve)),
        onUnspeak: (uid) => _run(moderateLive(_sid, uid, 'unspeak')),
      ),
    );
  }

  Future<void> _messageMenu(
      String messageId, String senderUid, String handle) async {
    if (!_canModerate) return;
    final canTarget = senderUid.isNotEmpty &&
        senderUid != _me &&
        senderUid != (_s['host_uid'] ?? '').toString();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline, color: _red),
              title: const Text('Delete message',
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                _run(deleteLiveMessage(_sid, messageId));
              },
            ),
            if (canTarget)
              ListTile(
                leading: const Icon(Icons.mic_off, color: _gold),
                title: Text('Mute ' + handle,
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  _run(moderateLive(_sid, senderUid, 'mute'),
                      ok: 'Muted ' + handle);
                },
              ),
            if (canTarget)
              ListTile(
                leading: const Icon(Icons.person_remove, color: _red),
                title: Text('Remove ' + handle,
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  _run(moderateLive(_sid, senderUid, 'remove'),
                      ok: 'Removed ' + handle);
                },
              ),
          ],
        ),
      ),
    );
  }

  // ---------- UI pieces ----------

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration:
          BoxDecoration(color: _card2, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _gold),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback? onTap,
      {Color color = Colors.white, bool filled = false, String? badge}) {
    final enabled = onTap != null;
    return PdfamTapEffect(
      onTap: onTap,
      borderRadius: 14.0,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: filled ? _gold : _card2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: filled ? _gold : const Color(0x14FFFFFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: filled ? _navy : color),
              const SizedBox(width: 6),
              Text(
                badge == null ? label : label + ' (' + badge + ')',
                style: TextStyle(
                  color: filled ? _navy : color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _messageTile(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    if (d['deleted'] == true) return const SizedBox.shrink();
    final type = (d['type'] ?? 'chat').toString();
    final text = (d['text'] ?? '').toString();
    if (text.isEmpty) return const SizedBox.shrink();
    final handle = (d['sender_handle'] ?? '').toString();
    final senderUid = (d['sender_uid'] ?? '').toString();
    Widget child;
    if (type == 'system') {
      child = Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        alignment: Alignment.center,
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: _muted, fontSize: 12, fontStyle: FontStyle.italic)),
      );
    } else if (type == 'token') {
      child = Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0x26E5C185),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _gold, width: 1),
        ),
        child: Row(
          children: [
            const Icon(Icons.favorite, color: _gold, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: _gold, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
    } else {
      child = Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: (handle.isEmpty ? 'Member' : handle) + '  ',
                style: const TextStyle(
                    color: _gold, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              TextSpan(
                  text: text,
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
            ],
          ),
        ),
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: _canModerate
          ? () => _messageMenu(
              doc.id, senderUid, handle.isEmpty ? 'sender' : handle)
          : null,
      child: child,
    );
  }

  Widget _chatBox() {
    final stream = _db
        .collection('liveMessages')
        .where('session_id', isEqualTo: _sid)
        .orderBy('created_at')
        .limitToLast(200)
        .snapshots();
    return Container(
      height: 280,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x0FFFFFFF)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Text('Chat is unavailable right now.',
                  style: TextStyle(color: _muted)),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: _gold));
          }
          final docs = snap.data!.docs;
          if (docs.length != _lastMsgCount) {
            _lastMsgCount = docs.length;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_scroll.hasClients) {
                _scroll.animateTo(
                  _scroll.position.maxScrollExtent,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                );
              }
            });
          }
          if (docs.isEmpty) {
            return const Center(
              child: Text('Say hello to the circle.',
                  style: TextStyle(color: _muted)),
            );
          }
          return ListView.builder(
            controller: _scroll,
            itemCount: docs.length,
            itemBuilder: (context, i) => _messageTile(docs[i]),
          );
        },
      ),
    );
  }

  Widget _chatInput() {
    String? blocked;
    if (_isRemoved) {
      blocked = 'You were removed from this live';
    } else if (_isMuted) {
      blocked = 'You are muted in this live';
    } else if (!_isLive) {
      blocked = 'This live has ended';
    }
    final disabled = blocked != null;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _chat,
            enabled: !disabled,
            maxLength: 300,
            maxLines: 1,
            style: const TextStyle(color: Colors.white),
            onSubmitted: (_) => _sendChat(),
            decoration:
                _input(blocked ?? 'Write a message').copyWith(counterText: ''),
          ),
        ),
        const SizedBox(width: 8),
        PdfamTapEffect(
          onTap: disabled ? null : _sendChat,
          borderRadius: 999.0,
          child: Opacity(
            opacity: disabled ? 0.4 : 1,
            child: Container(
              width: 46,
              height: 46,
              decoration:
                  const BoxDecoration(color: _gold, shape: BoxShape.circle),
              child: _sending
                  ? const Padding(
                      padding: EdgeInsets.all(13),
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _navy),
                    )
                  : const Icon(Icons.send, color: _navy, size: 20),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_sid.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child:
            Text('No live session selected.', style: TextStyle(color: _muted)),
      );
    }
    if (!_sessionLoaded) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(color: _gold)),
      );
    }
    if (_s.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('This live could not be found.',
            style: TextStyle(color: _muted)),
      );
    }
    final viewers =
        (_s['viewer_count'] is num) ? (_s['viewer_count'] as num).toInt() : 0;
    final hands = _list('raised_hand_uids').length;
    final speakers = _list('speaker_uids').length;
    final featured = (_s['featured_handle'] ?? '').toString().trim();
    final live = _isLive;
    final audienceMember = !_isHostUser && !_isSpeaker;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (_s['title'] ?? '').toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              (_s['host_handle'] ?? '').toString() +
                  (featured.isEmpty ? '' : '  •  In honor of ' + featured),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(Icons.visibility, viewers.toString() + ' watching'),
                if (!live) _chip(Icons.stop_circle_outlined, 'Ended'),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _actionBtn(Icons.favorite, 'Heart',
                    (live && !_isRemoved) ? _sendHeart : null,
                    color: _red),
                if (audienceMember)
                  _actionBtn(
                    _hasRaised ? Icons.back_hand : Icons.back_hand_outlined,
                    _hasRaised ? 'Lower hand' : 'Raise hand',
                    (live && !_isMuted && !_isRemoved) ? _toggleHand : null,
                    filled: _hasRaised,
                  ),
                _actionBtn(Icons.flag_outlined, 'Report', _openReport,
                    color: _muted),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Send a Love Token',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in [1, 5, 10, 25])
                  PdfamTapEffect(
                    onTap: (live && !_isRemoved)
                        ? () => _sendToken(c * 100)
                        : null,
                    borderRadius: 20.0,
                    child: Opacity(
                      opacity: live ? 1 : 0.4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0x26E5C185),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _gold),
                        ),
                        child: Text('\$' + c.toString(),
                            style: const TextStyle(
                                color: _gold, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
              ],
            ),
            if (_canModerate) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x0FFFFFFF)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_isHostUser ? 'Host controls' : 'Admin controls',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _actionBtn(Icons.back_hand_outlined, 'Raised hands',
                            _openHands,
                            color: _gold, badge: hands.toString()),
                        _actionBtn(
                            Icons.record_voice_over, 'Speakers', _openSpeakers,
                            color: _gold, badge: speakers.toString()),
                        if (live)
                          _actionBtn(Icons.stop_circle, 'End Live', _confirmEnd,
                              color: _red),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                        'Use Speakers and Raised hands to manage who can speak.',
                        style: TextStyle(color: _muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
            if (FFAppConstants.kChatEnabled) ...[
              const SizedBox(height: 16),
              const Text('Live chat',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              _chatBox(),
              const SizedBox(height: 10),
              _chatInput(),
            ],
          ],
        ),
        // floating hearts
        Positioned(
          right: 4,
          top: 40,
          child: IgnorePointer(
            child: SizedBox(
              width: 80,
              height: 200,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final h in _hearts)
                    _FloatingHeart(key: ValueKey(h.id), dx: h.dx)
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Heart {
  _Heart(this.id, this.dx);
  final int id;
  final double dx;
}

class _FloatingHeart extends StatelessWidget {
  const _FloatingHeart({super.key, required this.dx});
  final double dx;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1300),
        builder: (context, t, _) {
          return Align(
            alignment: Alignment(1 - dx / 40, 1 - 2 * t),
            child: Opacity(
              opacity: (1 - t).clamp(0.0, 1.0),
              child: Icon(Icons.favorite,
                  color: const Color(0xFFE5484D), size: 18 + 12 * t),
            ),
          );
        },
      ),
    );
  }
}

/// Live list of raised hands or speakers with host actions.
class _PeopleSheet extends StatelessWidget {
  const _PeopleSheet({
    required this.sessionId,
    required this.mode,
    required this.resolve,
    required this.onApprove,
    required this.onUnspeak,
  });

  final String sessionId;
  final String mode;
  final Future<String> Function(String) resolve;
  final Future<bool> Function(String, bool) onApprove;
  final Future<bool> Function(String) onUnspeak;

  static const Color _gold = Color(0xFFE5C185);
  static const Color _navy = Color(0xFF0A0E29);
  static const Color _card2 = Color(0xFF1B2350);
  static const Color _muted = Color(0xFFA0A5C2);

  @override
  Widget build(BuildContext context) {
    final isHands = mode == 'hands';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('liveSessions')
              .doc(sessionId)
              .snapshots(),
          builder: (context, snap) {
            final d = snap.data?.data() ?? <String, dynamic>{};
            final raw = d[isHands ? 'raised_hand_uids' : 'speaker_uids'];
            final uids = raw is List
                ? raw.map((e) => e.toString()).toList()
                : <String>[];
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isHands ? 'Raised hands' : 'Speakers',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (uids.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                        isHands
                            ? 'No raised hands right now.'
                            : 'No speakers yet.',
                        style: const TextStyle(color: _muted)),
                  ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final u in uids)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                              color: _card2,
                              borderRadius: BorderRadius.circular(12)),
                          child: Row(
                            children: [
                              Expanded(
                                child: FutureBuilder<String>(
                                  future: resolve(u),
                                  builder: (c, s) => Text(s.data ?? '…',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          const TextStyle(color: Colors.white)),
                                ),
                              ),
                              if (isHands) ...[
                                TextButton(
                                  onPressed: () => onApprove(u, false),
                                  child: const Text('Decline',
                                      style: TextStyle(color: _muted)),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: _gold,
                                      foregroundColor: _navy),
                                  onPressed: () => onApprove(u, true),
                                  child: const Text('Approve'),
                                ),
                              ] else
                                TextButton(
                                  onPressed: () => onUnspeak(u),
                                  child: const Text('Unspeak',
                                      style:
                                          TextStyle(color: Color(0xFFE5484D))),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
