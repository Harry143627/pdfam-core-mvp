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

import '/custom_code/widgets/pdfam_confirm_dialog.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';
import '/custom_code/widgets/sample_kit.dart';

/// Agora live stream surface for PDFAM Live Sanctuary.
/// host/speaker publish, audience subscribes. Follows the liveSessions doc for
/// removal, speaker changes and end-of-live.
class LiveStreamView extends StatefulWidget {
  const LiveStreamView({
    super.key,
    this.width,
    this.height,
    this.sessionId,
    this.channelName,
    this.appId,
    this.token,
    this.agoraUid,
    this.role,
    this.mode,
  });

  final double? width;
  final double? height;
  final String? sessionId;
  final String? channelName;
  final String? appId;
  final String? token;
  final int? agoraUid;
  final String? role;
  final String? mode;

  @override
  State<LiveStreamView> createState() => _LiveStreamViewState();
}

class _LiveStreamViewState extends State<LiveStreamView>
    with SingleTickerProviderStateMixin {
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _navy = Color(0xFF060E1F);
  static const Color _card = Color(0xFF0C224A);
  static const Color _muted = Color(0xFFB9C2D6);

  RtcEngine? _engine;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  late final AnimationController _wave;

  String _role = 'audience';
  String _mode = 'video';
  String _channel = '';
  String _appId = '';
  int _myAgoraUid = 0;
  bool _joined = false;
  bool _busy = true;
  bool _switching = false;
  bool _leftReported = false;
  bool _disposed = false;
  bool _micMuted = false;
  bool _camOff = false;
  String? _error;
  String? _ended;

  final Set<int> _remoteUids = <int>{};
  Map<String, dynamic> _session = <String, dynamic>{};
  final Map<String, String> _handles = <String, String>{};

  String get _sessionId => (widget.sessionId ?? '').trim();
  String get _myUid => FirebaseAuth.instance.currentUser?.uid ?? '';
  bool get _isVideo => _mode == 'video';
  bool get _isBroadcaster => _role == 'host' || _role == 'speaker';

  static int _agoraUidFor(String uid) {
    final b = crypto.sha256.convert(utf8.encode(uid)).bytes;
    final n = ((b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]) & 0x7fffffff;
    return n == 0 ? 1 : n;
  }

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _role = (widget.role ?? 'audience').trim().isEmpty
        ? 'audience'
        : (widget.role ?? 'audience').trim();
    _mode = (widget.mode ?? 'video') == 'audio' ? 'audio' : 'video';
    _channel = (widget.channelName ?? '').trim();
    _appId = (widget.appId ?? '').trim();
    _myAgoraUid = widget.agoraUid ?? 0;
    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
    }
  }

  Future<void> _begin() async {
    if (_sessionId.isEmpty) {
      _fail('No live session was provided.');
      return;
    }
    _listenSession();
    if (_channel.isEmpty ||
        _appId.isEmpty ||
        (widget.token ?? '').isEmpty ||
        _myAgoraUid <= 0) {
      // Missing connection details: fetch them.
      final ok = await _refetchAndJoin();
      if (!ok) return;
    } else {
      await _joinWith(widget.token ?? '');
    }
  }

  void _listenSession() {
    _sub?.cancel();
    _sub = FirebaseFirestore.instance
        .collection('liveSessions')
        .doc(_sessionId)
        .snapshots()
        .listen((snap) {
      if (_disposed || !snap.exists) return;
      final d = snap.data() ?? <String, dynamic>{};
      _onSession(d);
    }, onError: (e) {
      // Non-fatal: keep streaming even if the listener fails.
    });
  }

  List<String> _list(Map<String, dynamic> d, String key) {
    final v = d[key];
    if (v is List) return v.map((e) => e.toString()).toList();
    return <String>[];
  }

  void _onSession(Map<String, dynamic> d) {
    if (!mounted) return;
    setState(() => _session = d);
    final me = _myUid;
    if ((d['status'] ?? 'live') == 'ended') {
      _terminate('This live has ended.');
      return;
    }
    if (me.isNotEmpty && _list(d, 'removed_uids').contains(me)) {
      _terminate('You were removed from this live');
      return;
    }
    for (final u in _list(d, 'speaker_uids')) {
      _lookupHandle(u);
    }
    _lookupHandle((d['host_uid'] ?? '').toString());
    if (me.isEmpty || _switching || !_joined) return;
    if (!_micMuted && _list(d, 'host_muted_uids').contains(me)) {
      _engine?.muteLocalAudioStream(true);
      setState(() => _micMuted = true);
    }
    final isSpeaker = _list(d, 'speaker_uids').contains(me);
    if (isSpeaker && _role == 'audience') {
      _changeRole('speaker');
    } else if (!isSpeaker && _role == 'speaker') {
      _changeRole('audience');
    }
  }

  Future<void> _lookupHandle(String uid) async {
    if (uid.isEmpty || _handles.containsKey(uid)) return;
    _handles[uid] = '';
    try {
      final s =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final h = (s.data()?['user_handle'] ?? '').toString();
      if (h.isNotEmpty && mounted && !_disposed) {
        setState(() => _handles[uid] = h.startsWith('@') ? h : '@' + h);
      }
    } catch (_) {}
  }

  Future<bool> _ensurePermissions() async {
    final ok = await pdfamAskMedia(context, camera: _isVideo);
    if (!ok) {
      _fail(_isVideo
          ? 'Camera and microphone permission is needed to go live. Please allow it in Settings.'
          : 'Microphone permission is needed to speak. Please allow it in Settings.');
    }
    return ok;
  }

  void _fail(String message) {
    if (!mounted || _disposed) return;
    setState(() {
      _error = message;
      _busy = false;
    });
  }

  Future<RtcEngine> _ensureEngine() async {
    final existing = _engine;
    if (existing != null) return existing;
    final engine = createAgoraRtcEngine();
    await engine.initialize(RtcEngineContext(
      appId: _appId,
      channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
    ));
    engine.registerEventHandler(RtcEngineEventHandler(
      onJoinChannelSuccess: (RtcConnection c, int elapsed) {
        if (!mounted || _disposed) return;
        setState(() {
          _joined = true;
          _busy = false;
          _error = null;
        });
      },
      onUserJoined: (RtcConnection c, int uid, int elapsed) {
        if (!mounted || _disposed) return;
        setState(() => _remoteUids.add(uid));
      },
      onUserOffline: (RtcConnection c, int uid, UserOfflineReasonType r) {
        if (!mounted || _disposed) return;
        setState(() => _remoteUids.remove(uid));
      },
      onError: (ErrorCodeType err, String msg) {
        // Most Agora errors are recoverable warnings; surface only join failures.
      },
      onConnectionStateChanged: (RtcConnection c, ConnectionStateType state,
          ConnectionChangedReasonType reason) {
        if (!mounted || _disposed) return;
        if (state == ConnectionStateType.connectionStateFailed) {
          _fail(
              'Could not connect to the live. Check your connection and try again.');
        }
      },
      onTokenPrivilegeWillExpire: (RtcConnection c, String token) {
        _renewToken();
      },
    ));
    _engine = engine;
    return engine;
  }

  Future<void> _joinWith(String token) async {
    if (_disposed) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isBroadcaster && !await _ensurePermissions()) return;
      final engine = await _ensureEngine();
      if (_isVideo) {
        await engine.enableVideo();
      } else {
        await engine.disableVideo();
      }
      await engine.enableAudio();
      final broadcaster = _isBroadcaster;
      if (broadcaster) {
        await engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
        if (_isVideo) await engine.startPreview();
      } else {
        await engine.setClientRole(
          role: ClientRoleType.clientRoleAudience,
          options: ClientRoleOptions(
            audienceLatencyLevel:
                AudienceLatencyLevelType.audienceLatencyLevelLowLatency,
          ),
        );
      }
      await engine.joinChannel(
        token: token,
        channelId: _channel,
        uid: _myAgoraUid,
        options: ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
          clientRoleType: broadcaster
              ? ClientRoleType.clientRoleBroadcaster
              : ClientRoleType.clientRoleAudience,
          audienceLatencyLevel:
              AudienceLatencyLevelType.audienceLatencyLevelLowLatency,
          publishMicrophoneTrack: broadcaster,
          publishCameraTrack: broadcaster && _isVideo,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
    } catch (e) {
      _fail('Could not start the live: ' + e.toString());
    }
  }

  Map<String, dynamic> _decode(String raw) {
    try {
      final v = jsonDecode(raw);
      if (v is Map) return Map<String, dynamic>.from(v);
    } catch (_) {}
    return <String, dynamic>{'error': 'Unexpected response.'};
  }

  /// Gets fresh connection details from joinLive and (re)joins.
  Future<bool> _refetchAndJoin() async {
    final res = _decode(await joinLive(_sessionId));
    if (res['error'] != null) {
      final msg = res['error'].toString();
      if (msg.toLowerCase().contains('removed')) {
        _terminate('You were removed from this live');
      } else if (msg.toLowerCase().contains('ended')) {
        _terminate('This live has ended.');
      } else {
        _fail(msg);
      }
      return false;
    }
    _channel = (res['channelName'] ?? '').toString();
    _appId = (res['appId'] ?? '').toString();
    _myAgoraUid =
        (res['agoraUid'] is num) ? (res['agoraUid'] as num).toInt() : 0;
    _role = (res['role'] ?? 'audience').toString();
    _mode = (res['mode'] ?? _mode).toString() == 'audio' ? 'audio' : 'video';
    await _joinWith((res['token'] ?? '').toString());
    return true;
  }

  Future<void> _changeRole(String newRole) async {
    if (_switching || _disposed) return;
    _switching = true;
    try {
      final res = _decode(await joinLive(_sessionId));
      if (res['error'] != null) {
        _fail(res['error'].toString());
        return;
      }
      final engine = _engine;
      if (engine != null) {
        await engine.leaveChannel();
        try {
          await engine.stopPreview();
        } catch (_) {}
      }
      if (!mounted || _disposed) return;
      setState(() {
        _joined = false;
        _remoteUids.clear();
        _role = (res['role'] ?? newRole).toString();
        _micMuted = false;
        _camOff = false;
      });
      await _joinWith((res['token'] ?? '').toString());
    } catch (e) {
      _fail('Could not change role: ' + e.toString());
    } finally {
      _switching = false;
    }
  }

  Future<void> _renewToken() async {
    try {
      final res = _decode(await joinLive(_sessionId));
      final t = (res['token'] ?? '').toString();
      if (t.isNotEmpty) await _engine?.renewToken(t);
    } catch (_) {}
  }

  Future<void> _teardown() async {
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      try {
        await engine.leaveChannel();
      } catch (_) {}
      try {
        await engine.release();
      } catch (_) {}
    }
  }

  void _reportLeft() {
    if (_leftReported || _sessionId.isEmpty) return;
    _leftReported = true;
    leaveLive(_sessionId);
  }

  Future<void> _terminate(String message) async {
    if (_ended != null) return;
    _sub?.cancel();
    _sub = null;
    if (mounted && !_disposed) {
      setState(() {
        _ended = message;
        _busy = false;
        _joined = false;
        _remoteUids.clear();
      });
    }
    await _teardown();
    _reportLeft();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _wave.dispose();
    _teardown();
    _reportLeft();
    super.dispose();
  }

  // ---------------- UI ----------------

  Widget _centerMessage(IconData icon, String text, {bool retry = false}) {
    return Container(
      color: _card,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _gold, size: 36),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 15),
          ),
          if (retry) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                setState(() {
                  _error = null;
                  _busy = true;
                });
                _refetchAndJoin();
              },
              child: const Text('Try again', style: TextStyle(color: _gold)),
            ),
          ],
        ],
      ),
    );
  }

  String _handleFor(String uid) {
    final h = _handles[uid] ?? '';
    return h.isEmpty ? 'Speaker' : h;
  }

  Widget _remoteVideo(int uid) {
    final engine = _engine;
    if (engine == null) return const SizedBox.shrink();
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: engine,
        canvas: VideoCanvas(uid: uid),
        connection: RtcConnection(channelId: _channel),
      ),
    );
  }

  Widget _localVideo() {
    final engine = _engine;
    if (engine == null) return const SizedBox.shrink();
    return AgoraVideoView(
      controller: VideoViewController(
        rtcEngine: engine,
        canvas: VideoCanvas(uid: 0),
      ),
    );
  }

  Widget _videoStage() {
    final hostUid = (_session['host_uid'] ?? '').toString();
    final hostAgora = hostUid.isEmpty ? -1 : _agoraUidFor(hostUid);
    Widget main;
    if (_role == 'host') {
      main = _camOff
          ? _centerMessage(Icons.videocam_off, 'Your camera is off')
          : _localVideo();
    } else if (_remoteUids.contains(hostAgora)) {
      main = _remoteVideo(hostAgora);
    } else {
      main = _centerMessage(Icons.hourglass_top, 'Waiting for the host');
    }
    final tiles = <Widget>[];
    final speakers = _list(_session, 'speaker_uids');
    for (final s in speakers) {
      final a = _agoraUidFor(s);
      Widget? v;
      if (s == _myUid) {
        v = _camOff ? Container(color: _card) : _localVideo();
      } else if (_remoteUids.contains(a)) {
        v = _remoteVideo(a);
      }
      if (v == null) continue;
      tiles.add(_tile(v, s == _myUid ? 'You' : _handleFor(s)));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: main),
        if (tiles.isNotEmpty)
          Positioned(
            left: 8,
            bottom: _isBroadcaster ? 64 : 8,
            right: 8,
            height: 84,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: tiles,
            ),
          ),
      ],
    );
  }

  Widget _tile(Widget video, String label) {
    return Container(
      width: 64,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _gold, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          video,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.black54,
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 3),
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: Color(0xFFF5F1E6), fontSize: 10),
                  )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _audioStage() {
    final hostHandle = (_session['host_handle'] ?? '').toString();
    final speakers = _list(_session, 'speaker_uids');
    return Container(
      color: _navy,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 70,
            child: AnimatedBuilder(
              animation: _wave,
              builder: (context, _) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(15, (i) {
                    final phase = (_wave.value * 2 * math.pi) + i * 0.55;
                    final active =
                        _joined && (_remoteUids.isNotEmpty || _isBroadcaster);
                    final h = active
                        ? 12 + 44 * (0.5 + 0.5 * math.sin(phase)).abs()
                        : 8.0;
                    return Container(
                      width: 6,
                      height: h,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: _gold,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hostHandle.isEmpty ? 'Live audio' : hostHandle,
            style: const TextStyle(
              color: Color(0xFFF5F1E6),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _role == 'host' ? 'You are hosting' : 'Hosting this live audio',
            style: const TextStyle(color: _muted, fontSize: 13),
          ),
          if (speakers.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 28,
              child: ListView(
                scrollDirection: Axis.horizontal,
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final s in speakers)
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _gold, width: 1),
                          gradient: pdfamCardGradient),
                      child: Text(
                        s == _myUid ? 'You' : _handleFor(s),
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6), fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ctrl(IconData icon, bool active, VoidCallback onTap) {
    return PdfamTapEffect(
      onTap: onTap,
      borderRadius: 999.0,
      child: Container(
        width: 44,
        height: 44,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? Colors.red.withOpacity(0.85) : Colors.black54,
          border: Border.all(color: _gold, width: 1),
        ),
        child: Icon(icon, color: Color(0xFFF5F1E6), size: 22),
      ),
    );
  }

  Widget _controls() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 8,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ctrl(_micMuted ? Icons.mic_off : Icons.mic, _micMuted, () async {
            final next = !_micMuted;
            await _engine?.muteLocalAudioStream(next);
            if (mounted) setState(() => _micMuted = next);
          }),
          if (_isVideo)
            _ctrl(_camOff ? Icons.videocam_off : Icons.videocam, _camOff,
                () async {
              final next = !_camOff;
              await _engine?.muteLocalVideoStream(next);
              if (mounted) setState(() => _camOff = next);
            }),
          if (_isVideo)
            _ctrl(Icons.cameraswitch, false, () async {
              try {
                await _engine?.switchCamera();
              } catch (_) {}
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return _pdfamWebOnlyCard(
          'Live rooms are available in the PDFAM iOS and Android app.');
    }
    final w = widget.width;
    final h = widget.height ?? 260;
    Widget body;
    if (_ended != null) {
      body = _centerMessage(Icons.info_outline, _ended ?? '');
    } else if (_error != null) {
      body = _centerMessage(Icons.error_outline, _error ?? '', retry: true);
    } else if (_busy && !_joined) {
      body = Container(
        color: _card,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _gold),
      );
    } else {
      body = Stack(
        fit: StackFit.expand,
        children: [
          _isVideo ? _videoStage() : _audioStage(),
          if (_isBroadcaster) _controls(),
        ],
      );
    }
    return SizedBox(
      width: w,
      height: h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(color: _navy, child: body),
      ),
    );
  }
}

Widget _pdfamWebOnlyCard(String msg) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x59D4AF37)),
          gradient: pdfamCardGradient),
      child: Row(children: [
        const Icon(Icons.phone_iphone, color: Color(0xFFD4AF37), size: 28),
        const SizedBox(width: 14),
        Expanded(
            child: Text(msg,
                style: const TextStyle(
                    color: Color(0xFFF5F1E6), fontSize: 15, height: 1.4))),
      ]),
    );

// ================= Milestone 5: audio rooms and Thank-You calls =================

const Color _rGold = Color(0xFFD4AF37);
const Color _rNavy = Color(0xFF060E1F);
const Color _rCard = Color(0xFF0C224A);
const Color _rMuted = Color(0xFFB9C2D6);

Future<Map<String, dynamic>> pdfamCall(String name,
    [Map<String, dynamic> data = const {}]) async {
  final r = await FirebaseFunctions.instanceFor(region: 'us-central1')
      .httpsCallable(name)
      .call(data);
  return Map<String, dynamic>.from(r.data as Map);
}

String pdfamErr(Object e) => e is FirebaseFunctionsException
    ? (e.message ?? 'Something went wrong.')
    : 'Something went wrong. Please try again.';

void pdfamNote(BuildContext context, String m) =>
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(m)));

/// Opens a live room: audio rooms have their own screen, video uses LiveRoomPage.
Future<void> pdfamOpenRoom(BuildContext context, String sessionId) async {
  final s = await FirebaseFirestore.instance
      .collection('liveSessions')
      .doc(sessionId)
      .get();
  if (!context.mounted) return;
  if (s.data()?['type'] == 'audio_room') {
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
        builder: (_) => PdfamAudioRoom(sessionId: sessionId)));
  } else {
    context.pushNamed('LiveRoomPage',
        queryParameters: <String, String>{'sessionId': sessionId});
  }
}

Widget pdfamAvatar(String handle, String photo, double r) {
  final h = handle.replaceFirst('@', '');
  return CircleAvatar(
    radius: r,
    backgroundColor: const Color(0xFF1C3A70),
    backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
    child: photo.isEmpty
        ? Text(h.isEmpty ? '?' : h[0].toUpperCase(),
            style: TextStyle(
                color: Color(0xFFF5F1E6),
                fontSize: r * 0.8,
                fontWeight: FontWeight.w700))
        : null,
  );
}

/// Asks for the microphone (and camera) before joining the stage or a call.
Future<bool> pdfamAskMedia(BuildContext context, {bool camera = false}) async {
  if (kIsWeb) return true;
  try {
    final needed = <Permission>[
      Permission.microphone,
      if (camera) Permission.camera
    ];
    final res = await needed.request();
    if (needed
        .every((p) => res[p]?.isGranted == true || res[p]?.isLimited == true))
      return true;
  } catch (_) {
    return true; // no permission plugin: the system asks by itself
  }
  if (!context.mounted) return false;
  final open = await pdfamConfirm(context,
      title: camera ? 'Camera and microphone are off' : 'Microphone is off',
      message: camera
          ? 'PDFAM needs your camera and microphone so your family can see and hear you. You can turn them on in Settings.'
          : 'PDFAM needs your microphone so your family can hear you. You can turn it on in Settings.',
      confirmLabel: 'Open Settings',
      cancelLabel: 'Not now');
  if (open) await openAppSettings();
  return false;
}

Future<bool> pdfamAskLeave(BuildContext context) => pdfamConfirm(context,
    title: 'Leave this session?',
    message: 'You can come back any time while the room is live.',
    confirmLabel: 'Step out',
    cancelLabel: 'Stay');

class PdfamAudioRoom extends StatefulWidget {
  const PdfamAudioRoom({super.key, required this.sessionId});
  final String sessionId;
  @override
  State<PdfamAudioRoom> createState() => _PdfamAudioRoomState();
}

class _PdfamAudioRoomState extends State<PdfamAudioRoom> {
  final _db = FirebaseFirestore.instance;
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';
  final _chat = TextEditingController();
  RtcEngine? _engine;
  StreamSubscription? _sub;
  Timer? _beat;
  Map<String, dynamic> _s = {};
  Set<int> _talking = {};
  bool _joined = false;
  bool _muted = false;
  bool _speaking = false;
  bool _gone = false;
  String? _error;
  String? _ended;

  List<String> _l(String k) =>
      [for (final e in (_s[k] as List? ?? const [])) e.toString()];
  bool get _isHost => _s['host_uid'] == _me;
  bool get _canSpeak => _isHost || _l('speaker_uids').contains(_me);
  bool get _hostMuted => _l('host_muted_uids').contains(_me);
  Map<String, dynamic> get _people =>
      _s['people'] is Map ? Map<String, dynamic>.from(_s['people'] as Map) : {};
  String _h(String uid) =>
      ((_people[uid] as Map?)?['h'] ?? 'Member').toString();
  String _p(String uid) => ((_people[uid] as Map?)?['p'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final j =
          await pdfamCall('joinLiveSession', {'sessionId': widget.sessionId});
      if (!mounted) return;
      _speaking = j['role'] != 'audience';
      _sub = _db
          .collection('liveSessions')
          .doc(widget.sessionId)
          .snapshots()
          .listen(_onSession, onError: (_) {});
      if (!kIsWeb) await _connect(j);
      if (mounted) setState(() => _joined = true);
    } catch (e) {
      if (mounted) setState(() => _error = pdfamErr(e));
    }
  }

  Future<void> _connect(Map<String, dynamic> j) async {
    final mic = _speaking && await pdfamAskMedia(context);
    final engine = createAgoraRtcEngine();
    await engine.initialize(RtcEngineContext(
        appId: j['appId'].toString(),
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting));
    engine.registerEventHandler(RtcEngineEventHandler(
      onAudioVolumeIndication: (c, speakers, number, total) {
        // The local user (uid 0) and remote users arrive in separate reports.
        final mine = (j['agoraUid'] as num).toInt();
        final local = speakers.length == 1 && speakers.first.uid == 0;
        final next = local
            ? _talking.where((u) => u != mine).toSet()
            : _talking.where((u) => u == mine).toSet();
        for (final s in speakers) {
          if ((s.volume ?? 0) > 12) next.add(local ? mine : s.uid!);
        }
        if (mounted) setState(() => _talking = next);
      },
      onTokenPrivilegeWillExpire: (c, t) => _renew(),
    ));
    _engine = engine;
    await engine.enableAudio();
    // Playback + voice chat audio session, so the room continues in the
    // background and on the lock screen (UIBackgroundModes: audio).
    await engine.setAudioProfile(
        profile: AudioProfileType.audioProfileDefault,
        scenario: AudioScenarioType.audioScenarioChatroom);
    await engine.enableAudioVolumeIndication(
        interval: 350, smooth: 3, reportVad: true);
    await engine.joinChannel(
      token: j['token'].toString(),
      channelId: j['channelName'].toString(),
      uid: (j['agoraUid'] as num).toInt(),
      options: ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: _speaking
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        publishMicrophoneTrack: mic,
        publishCameraTrack: false,
        autoSubscribeAudio: true,
      ),
    );
    if (_isHost || j['role'] == 'host') {
      _beat ??=
          Timer.periodic(const Duration(seconds: 60), (_) => _heartbeat());
    }
  }

  void _heartbeat() =>
      pdfamCall('liveHeartbeat', {'sessionId': widget.sessionId})
          .then<void>((_) {}, onError: (_) {});

  Future<void> _renew() async {
    try {
      final j =
          await pdfamCall('joinLiveSession', {'sessionId': widget.sessionId});
      await _engine?.renewToken(j['token'].toString());
    } catch (_) {}
  }

  Future<void> _setPublishing(bool on) async {
    _speaking = on;
    final e = _engine;
    if (e == null) return;
    final mic = on && await pdfamAskMedia(context);
    await _renew();
    await e.setClientRole(
        role: on
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience);
    await e.updateChannelMediaOptions(ChannelMediaOptions(
        publishMicrophoneTrack: mic,
        clientRoleType: on
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience));
    await e.muteLocalAudioStream(!mic || _muted);
  }

  void _onSession(DocumentSnapshot<Map<String, dynamic>> snap) {
    if (!mounted || !snap.exists) return;
    setState(() => _s = snap.data() ?? {});
    if (_s['status'] != 'live') return _finish('This room has ended.');
    if (_l('removed_uids').contains(_me)) {
      return _finish('You were removed from this room.');
    }
    if (_isHost) {
      _heartbeatOnce();
    }
    if (_canSpeak != _speaking) {
      _muted = false;
      _setPublishing(_canSpeak);
      if (_canSpeak) pdfamNote(context, 'You can speak now.');
    }
    if (_hostMuted && !_muted) {
      _muted = true;
      _engine?.muteLocalAudioStream(true);
    }
  }

  bool _beaten = false;
  void _heartbeatOnce() {
    if (_beaten) return;
    _beaten = true;
    _heartbeat();
    _beat ??= Timer.periodic(const Duration(seconds: 60), (_) => _heartbeat());
  }

  void _finish(String why) {
    _release();
    setState(() => _ended = why);
  }

  Future<void> _release() async {
    _beat?.cancel();
    _beat = null;
    final e = _engine;
    _engine = null;
    if (e != null) {
      try {
        await e.leaveChannel();
        await e.release();
      } catch (_) {}
    }
    if (!_gone) {
      _gone = true;
      pdfamCall('leaveLiveSession', {'sessionId': widget.sessionId})
          .then<void>((_) {}, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _release();
    _chat.dispose();
    super.dispose();
  }

  Future<void> _act(String name, Map<String, dynamic> data) async {
    try {
      await pdfamCall(name, {'sessionId': widget.sessionId, ...data});
    } catch (e) {
      if (mounted) pdfamNote(context, pdfamErr(e));
    }
  }

  Future<T?> _sheet<T>(Widget Function(BuildContext) child) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _rCard,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: SingleChildScrollView(child: child(ctx)))),
      );

  Widget _option(IconData i, String label, VoidCallback onTap) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(i, color: _rGold),
        title: Text(label, style: const TextStyle(color: Color(0xFFF5F1E6))),
        onTap: onTap,
      );

  void _handsSheet() =>
      _sheet((ctx) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _db
                .collection('liveSessions')
                .doc(widget.sessionId)
                .snapshots(),
            builder: (ctx, _) {
              final hands = _l('raised_hand_uids');
              return Column(mainAxisSize: MainAxisSize.min, children: [
                pdfamTitle('Hands raised', 20),
                const SizedBox(height: 8),
                if (hands.isEmpty)
                  const Text('No hands raised right now.',
                      style: TextStyle(color: _rMuted)),
                for (final u in hands)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: pdfamAvatar(_h(u), _p(u), 20),
                    title: Text(_h(u),
                        style: const TextStyle(color: Color(0xFFF5F1E6))),
                    trailing: Wrap(children: [
                      TextButton(
                          onPressed: () => _act(
                              'setSpeaker', {'targetUid': u, 'speaker': true}),
                          child: const Text('Invite to speak',
                              style: TextStyle(color: _rGold))),
                      IconButton(
                          tooltip: 'Dismiss',
                          onPressed: () => _act('respondToHand',
                              {'targetUid': u, 'approve': false}),
                          icon: const Icon(Icons.close, color: _rMuted)),
                    ]),
                  ),
              ]);
            },
          ));

  /// Actions on one person: host controls, plus Report and Block for everyone.
  void _personSheet(String uid) {
    if (uid == _me) return;
    final speaker = _l('speaker_uids').contains(uid);
    final muted = _l('host_muted_uids').contains(uid);
    _sheet((ctx) {
      void run(String name, Map<String, dynamic> d) {
        Navigator.pop(ctx);
        _act(name, {'targetUid': uid, ...d});
      }

      return Column(mainAxisSize: MainAxisSize.min, children: [
        pdfamTitle(_h(uid), 19),
        if (_isHost) ...[
          if (speaker) ...[
            _option(
                muted ? Icons.mic : Icons.mic_off,
                muted ? 'Unmute speaker' : 'Mute speaker',
                () => run('setSpeaker', {'hostMuted': !muted})),
            _option(Icons.hearing, 'Move back to listener',
                () => run('setSpeaker', {'speaker': false})),
          ] else
            _option(Icons.record_voice_over_outlined, 'Invite to speak',
                () => run('setSpeaker', {'speaker': true})),
          _option(Icons.person_remove_outlined, 'Remove from room',
              () => run('moderateLive', {'action': 'remove'})),
        ],
        _option(Icons.flag_outlined, 'Report this person', () {
          Navigator.pop(ctx);
          _report(uid);
        }),
        _option(Icons.block, 'Block this person', () async {
          Navigator.pop(ctx);
          try {
            await pdfamCall('blockUserChat', {'otherUid': uid});
            if (mounted) pdfamNote(context, 'Blocked.');
          } catch (e) {
            if (mounted) pdfamNote(context, pdfamErr(e));
          }
        }),
      ]);
    });
  }

  Future<String> _myHandle() async {
    final h = _h(_me);
    if (h != 'Member') return h;
    final u = await _db.collection('users').doc(_me).get();
    final v = (u.data()?['user_handle'] ?? '').toString().replaceFirst('@', '');
    return v.isEmpty ? '@member' : '@$v';
  }

  void _report(String uid) =>
      _sheet((ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
            pdfamTitle(uid.isEmpty ? 'Report room' : 'Report person', 19),
            for (final r in const [
              'Harassment',
              'Hate or abuse',
              'Self-harm concern',
              'Spam',
              'Other'
            ])
              _option(Icons.flag_outlined, r, () async {
                Navigator.pop(ctx);
                try {
                  await _db.collection('liveReports').add({
                    'session_id': widget.sessionId,
                    'reporter_uid': _me,
                    'reporter_handle': await _myHandle(),
                    'reported_uid':
                        uid.isEmpty ? (_s['host_uid'] ?? '').toString() : uid,
                    'reason': r,
                    'details': '',
                    'status': 'Open',
                    'created_at': FieldValue.serverTimestamp(),
                  });
                  if (mounted) {
                    pdfamNote(context, 'Thank you. Our team will review it.');
                  }
                } catch (_) {
                  if (mounted) pdfamNote(context, 'Could not send the report.');
                }
              }),
          ]));

  void _more() =>
      _sheet((ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
            _option(Icons.flag_outlined, 'Report room', () {
              Navigator.pop(ctx);
              _report('');
            }),
            _option(Icons.person_off_outlined, 'Report or Block a person', () {
              Navigator.pop(ctx);
              _sheet((c2) => Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final u in _people.keys.where((u) => u != _me))
                      _option(Icons.person_outline, _h(u), () {
                        Navigator.pop(c2);
                        _personSheet(u);
                      }),
                    if (_people.keys.every((u) => u == _me))
                      const Text('No one else is here yet.',
                          style: TextStyle(color: _rMuted)),
                  ]));
            }),
          ]));

  Widget _speaker(String uid) {
    final on = _talking.contains(_LiveStreamViewState._agoraUidFor(uid)) &&
        !_l('host_muted_uids').contains(uid);
    return GestureDetector(
      onTap: () => _personSheet(uid),
      child: SizedBox(
        width: 92,
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _rGold, width: on ? 3 : 1),
              boxShadow: [
                if (on)
                  BoxShadow(
                      color: _rGold.withOpacity(0.7),
                      blurRadius: 18,
                      spreadRadius: 3)
              ],
            ),
            child: pdfamAvatar(_h(uid), _p(uid), 32),
          ),
          const SizedBox(height: 6),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(uid == _me ? 'You' : _h(uid),
                  maxLines: 1,
                  softWrap: false,
                  style:
                      const TextStyle(color: Color(0xFFF5F1E6), fontSize: 12))),
          Text(
              uid == _s['host_uid']
                  ? 'Host'
                  : _l('host_muted_uids').contains(uid)
                      ? 'Muted'
                      : 'Speaker',
              style: const TextStyle(color: _rMuted, fontSize: 11)),
        ]),
      ),
    );
  }

  Future<void> _send() async {
    final t = _chat.text.trim();
    if (t.isEmpty) return;
    if (t.length > 300) {
      pdfamNote(context, 'Messages can be up to 300 characters.');
      return;
    }
    _chat.clear();
    try {
      await _db.collection('liveMessages').add({
        'session_id': widget.sessionId,
        'sender_uid': _me,
        'sender_handle': await _myHandle(),
        'text': t,
        'type': 'chat',
        'deleted': false,
        'created_at': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      if (mounted) pdfamNote(context, 'Could not send your message.');
    }
  }

  Widget _chatBlock() => Container(
        height: 200,
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 4),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _rGold.withOpacity(0.35)),
            gradient: pdfamCardGradient),
        child: Column(children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db
                  .collection('liveMessages')
                  .where('session_id', isEqualTo: widget.sessionId)
                  .orderBy('created_at')
                  .snapshots(),
              builder: (context, snap) {
                final docs = [
                  for (final d in snap.data?.docs ?? const [])
                    if (d.data()['deleted'] != true) d.data()
                ].reversed.toList();
                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final m = docs[i];
                    final who = (m['sender_handle'] ?? '').toString();
                    return GestureDetector(
                      onLongPress: m['type'] == 'chat'
                          ? () => _personSheet((m['sender_uid']).toString())
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                            m['type'] == 'chat'
                                ? '$who  ${m['text']}'
                                : '${m['text']}',
                            style: TextStyle(
                                color: m['type'] == 'chat'
                                    ? Color(0xFFF5F1E6)
                                    : _rMuted,
                                fontSize: 13)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _chat,
                style: const TextStyle(color: Color(0xFFF5F1E6), fontSize: 14),
                decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Say something kind',
                    hintStyle: TextStyle(color: _rMuted),
                    border: InputBorder.none),
                onSubmitted: (_) => _send(),
              ),
            ),
            IconButton(
                tooltip: 'Send',
                onPressed: _send,
                icon: const Icon(Icons.send, color: _rGold, size: 20)),
          ]),
        ]),
      );

  Widget _bar(IconData i, String label, VoidCallback? onTap,
          {bool gold = false, int flex = 1}) =>
      Expanded(
        flex: flex,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: gold ? _rGold : _rCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _rGold)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(children: [
                  Icon(i, size: 18, color: gold ? _rNavy : _rGold),
                  if (label.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(label,
                        style: TextStyle(
                            color: gold ? _rNavy : _rGold,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
                  ],
                ]),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final speakers = _l('speaker_uids');
    final listeners = _people.keys.where((u) => !speakers.contains(u)).toList();
    final hands = _l('raised_hand_uids');
    final raised = hands.contains(_me);
    final message = _error ?? _ended;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        if (message != null || !_joined) {
          Navigator.of(context).pop();
        } else {
          _leave();
        }
      },
      child: Scaffold(
        backgroundColor: _rNavy,
        body: SafeArea(
          child: message != null || !_joined || _s.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (message == null)
                      const CircularProgressIndicator(color: _rGold)
                    else
                      Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Color(0xFFF5F1E6), fontSize: 16))),
                    TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Step out quietly',
                            style: TextStyle(color: _rGold))),
                  ]),
                )
              : Column(children: [
                  Expanded(
                    child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        children: [
                          pdfamTitle((_s['title'] ?? '').toString(), 22),
                          const SizedBox(height: 4),
                          Text(
                              '${_s['category']} \u00b7 Hosted by ${_s['host_handle']}',
                              style: const TextStyle(
                                  color: _rMuted, fontSize: 13)),
                          if (kIsWeb)
                            const Padding(
                                padding: EdgeInsets.only(top: 6),
                                child: Text(
                                    'Sound plays in the PDFAM iPhone app.',
                                    style: TextStyle(
                                        color: _rMuted, fontSize: 12))),
                          if (_isHost) ...[
                            const SizedBox(height: 10),
                            Row(children: [
                              _bar(
                                  Icons.back_hand_outlined,
                                  hands.isEmpty
                                      ? 'Hands raised'
                                      : 'Hands raised \u2022',
                                  _handsSheet),
                              _bar(Icons.stop_circle_outlined, 'End Room',
                                  () async {
                                if (await pdfamConfirm(context,
                                    title: 'End this room?',
                                    message: 'Everyone will be disconnected.',
                                    confirmLabel: 'End Room',
                                    isDestructive: true)) {
                                  await _act('endLiveSession', {});
                                }
                              }),
                            ]),
                          ],
                          const SizedBox(height: 18),
                          Wrap(
                              spacing: 10,
                              runSpacing: 12,
                              alignment: WrapAlignment.center,
                              children: [
                                for (final u in speakers) _speaker(u)
                              ]),
                          if (listeners.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text('Listening',
                                style: TextStyle(
                                    color: _rGold,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 10),
                            Wrap(spacing: 10, runSpacing: 10, children: [
                              for (final u in listeners)
                                GestureDetector(
                                  onTap: () => _personSheet(u),
                                  child: SizedBox(
                                    width: 60,
                                    child: Column(children: [
                                      pdfamAvatar(_h(u), _p(u), 22),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(u == _me ? 'You' : _h(u),
                                            maxLines: 1,
                                            style: const TextStyle(
                                                color: _rMuted, fontSize: 11)),
                                      ),
                                    ]),
                                  ),
                                ),
                            ]),
                          ],
                          const SizedBox(height: 18),
                          _chatBlock(),
                        ]),
                  ),
                  if (!_isHost)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                      child: Row(children: [
                        _bar(Icons.favorite_border, 'Send Love Token', () {
                          final host = (_s['host_uid'] ?? '').toString();
                          context.pushNamed('SendLoveTokenPage',
                              queryParameters: <String, String>{
                                'preselected': 'true',
                                'preUid': host,
                                'preHandle':
                                    (_s['host_handle'] ?? '').toString(),
                                'preAvatar': _p(host),
                                'preVerified': 'false',
                              });
                        }, gold: true),
                      ]),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                    child: Row(children: [
                      if (_canSpeak)
                        _bar(
                            _muted ? Icons.mic_off : Icons.mic,
                            _muted ? 'Unmute' : 'Mute',
                            _hostMuted
                                ? () =>
                                    pdfamNote(context, 'The host muted you.')
                                : () async {
                                    setState(() => _muted = !_muted);
                                    await _engine?.muteLocalAudioStream(_muted);
                                  },
                            flex: 3)
                      else
                        _bar(
                            Icons.back_hand_outlined,
                            raised ? 'Lower Hand' : 'Raise Hand',
                            () => _act('raiseHand', {'raised': !raised}),
                            gold: !raised,
                            flex: 3),
                      _bar(Icons.logout, 'Step out quietly', _leave, flex: 4),
                      _bar(Icons.more_horiz, '', _more, flex: 1),
                    ]),
                  ),
                ]),
        ),
      ),
    );
  }

  Future<void> _leave() async {
    if (await pdfamAskLeave(context) && mounted) Navigator.of(context).pop();
  }
}

// ---------- Thank-You video calls ----------

/// Accept, decline or cancel a request; returns false if it failed.
Future<bool> pdfamThankYouAction(BuildContext context, String callId,
    {bool accept = false, String action = 'cancel'}) async {
  try {
    if (accept) {
      await pdfamCall('acceptThankYouCall', {'callId': callId});
    } else {
      await pdfamCall('endThankYouCall', {'callId': callId, 'action': action});
    }
    return true;
  } catch (e) {
    if (context.mounted) pdfamNote(context, pdfamErr(e));
    return false;
  }
}

Future<void> pdfamJoinThankYou(BuildContext context, String callId) async {
  PdfamCallBanner._close();
  final nav = appNavigatorKey.currentState ??
      Navigator.of(context, rootNavigator: true);
  await nav.push<void>(
      MaterialPageRoute(builder: (_) => PdfamThankYouCall(callId: callId)));
}

/// Buttons for a request's current state (used by the DM card and the banner).
class PdfamThankYouActions extends StatefulWidget {
  const PdfamThankYouActions({super.key, required this.callId});
  final String callId;
  @override
  State<PdfamThankYouActions> createState() => _PdfamThankYouActionsState();
}

class _PdfamThankYouActionsState extends State<PdfamThankYouActions> {
  Map<String, dynamic>? _c;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    try {
      final r = await pdfamCall('listThankYouCalls');
      final m = [
        for (final e in (r['items'] as List? ?? const []))
          Map<String, dynamic>.from(e as Map)
      ].where((c) => c['id'] == widget.callId);
      if (mounted) {
        setState(() => _c = m.isEmpty ? {'status': 'expired'} : m.first);
      }
    } catch (_) {}
  }

  Widget _b(String label, VoidCallback onTap, {bool filled = false}) =>
      OutlinedButton(
        style: OutlinedButton.styleFrom(
            backgroundColor: filled ? _rGold : Colors.transparent,
            foregroundColor: filled ? _rNavy : _rGold,
            side: const BorderSide(color: _rGold),
            shape: const StadiumBorder()),
        onPressed: onTap,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return const SizedBox(height: 40);
    final status = c['status'];
    final sender = c['role'] == 'sender';
    Widget note(String t) =>
        Text(t, style: const TextStyle(color: _rMuted, fontSize: 12.5));
    Future<void> act({bool accept = false, String action = 'cancel'}) async {
      await pdfamThankYouAction(context, widget.callId,
          accept: accept, action: action);
      await _load();
    }

    return Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (status == 'requested' && sender) ...[
            _b('Accept', () => act(accept: true), filled: true),
            _b('Not now', () => act(action: 'decline')),
          ] else if (status == 'requested') ...[
            note('Waiting for a reply'),
            _b('Cancel', () => act()),
          ] else if (status == 'accepted') ...[
            _b('Join call', () async {
              await pdfamJoinThankYou(context, widget.callId);
              if (mounted) await _load();
            }, filled: true),
            _b('Cancel', () => act()),
          ] else
            note(status == 'ended'
                ? 'Call ended'
                : status == 'expired'
                    ? 'This request has expired'
                    : 'Not this time'),
        ]);
  }
}

class PdfamThankYouCall extends StatefulWidget {
  const PdfamThankYouCall({super.key, required this.callId});
  final String callId;
  @override
  State<PdfamThankYouCall> createState() => _PdfamThankYouCallState();
}

class _PdfamThankYouCallState extends State<PdfamThankYouCall> {
  RtcEngine? _engine;
  Timer? _tick;
  Map<String, dynamic> _j = {};
  int _left = 900;
  bool _mic = true;
  bool _cam = true;
  bool _peer = false;
  bool _closing = false;
  String? _error;
  String? _done;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final j =
          await pdfamCall('getThankYouCallToken', {'callId': widget.callId});
      if (!mounted) return;
      setState(() {
        _j = j;
        _left = (j['secondsLeft'] as num).toInt();
      });
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _left--);
        if (_left <= 0) _end('Your 15 minutes together are complete.');
      });
      if (kIsWeb) return;
      if (!await pdfamAskMedia(context, camera: true)) {
        if (mounted) {
          setState(() => _error =
              'Camera and microphone permission is needed for this call.');
        }
        return;
      }
      final e = createAgoraRtcEngine();
      await e.initialize(RtcEngineContext(
          appId: j['appId'].toString(),
          channelProfile: ChannelProfileType.channelProfileCommunication));
      e.registerEventHandler(RtcEngineEventHandler(
        onUserJoined: (c, uid, t) {
          if (mounted) setState(() => _peer = true);
        },
        onUserOffline: (c, uid, r) {
          if (mounted) setState(() => _peer = false);
        },
      ));
      _engine = e;
      await e.enableVideo();
      await e.startPreview();
      await e.joinChannel(
        token: j['token'].toString(),
        channelId: j['channelName'].toString(),
        uid: (j['agoraUid'] as num).toInt(),
        options: const ChannelMediaOptions(
            clientRoleType: ClientRoleType.clientRoleBroadcaster,
            publishMicrophoneTrack: true,
            publishCameraTrack: true,
            autoSubscribeAudio: true,
            autoSubscribeVideo: true),
      );
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _error = pdfamErr(e));
    }
  }

  Future<void> _end([String? message]) async {
    if (_closing) return;
    _closing = true;
    pdfamCall('endThankYouCall', {'callId': widget.callId, 'action': 'end'})
        .then<void>((_) {}, onError: (_) {});
    _tick?.cancel();
    final e = _engine;
    _engine = null;
    e?.leaveChannel().then((_) => e.release());
    if (mounted)
      setState(() => _done = message ?? 'Thank you for sharing this moment.');
  }

  Future<void> _askEnd() async {
    if (await pdfamConfirm(context,
        title: 'End this call?',
        message: 'This thank-you call will close for both of you.',
        confirmLabel: 'End call',
        cancelLabel: 'Stay',
        isDestructive: true)) {
      await _end();
    }
  }

  Widget _ended() => Scaffold(
        backgroundColor: _rNavy,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.favorite, color: _rGold, size: 48),
                  const SizedBox(height: 14),
                  Center(child: pdfamTitle('Call ended', 24)),
                  const SizedBox(height: 10),
                  Text(_done ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _rMuted, fontSize: 15)),
                  const SizedBox(height: 26),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _rGold),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done',
                        style: TextStyle(
                            color: _rGold, fontWeight: FontWeight.w700)),
                  ),
                ]),
          ),
        ),
      );

  @override
  void dispose() {
    _tick?.cancel();
    final e = _engine;
    _engine = null;
    e?.leaveChannel().then((_) => e.release());
    super.dispose();
  }

  Widget _ctrl(IconData i, String label, VoidCallback onTap,
          {bool end = false}) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          onTap: onTap,
          child: CircleAvatar(
              radius: 28,
              backgroundColor: end ? const Color(0xFFB3404A) : _rCard,
              child: Icon(i, color: end ? Color(0xFFF5F1E6) : _rGold)),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: _rMuted, fontSize: 11)),
      ]);

  void _more() => showModalBottomSheet<void>(
        context: context,
        backgroundColor: _rCard,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final block in const [false, true])
              ListTile(
                leading: Icon(block ? Icons.block : Icons.flag_outlined,
                    color: _rGold),
                title: Text(block ? 'Block this person' : 'Report this person',
                    style: const TextStyle(color: Color(0xFFF5F1E6))),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    if (block) {
                      await pdfamCall(
                          'blockUserChat', {'otherUid': _j['peerUid']});
                      await _end('Blocked.');
                    } else {
                      await FirebaseFirestore.instance
                          .collection('liveReports')
                          .add({
                        'session_id': 'ty_${widget.callId}',
                        'reporter_uid':
                            FirebaseAuth.instance.currentUser?.uid ?? '',
                        'reporter_handle': '',
                        'reported_uid': _j['peerUid'] ?? '',
                        'reason': 'Thank-you call',
                        'details': '',
                        'status': 'Open',
                        'created_at': FieldValue.serverTimestamp(),
                      });
                      if (mounted) {
                        pdfamNote(
                            context, 'Thank you. Our team will review it.');
                      }
                    }
                  } catch (e) {
                    if (mounted) pdfamNote(context, pdfamErr(e));
                  }
                },
              ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final e = _engine;
    final peer = (_j['peerHandle'] ?? '').toString();
    final time = '${_left ~/ 60}:${(_left % 60).toString().padLeft(2, '0')}';
    if (_done != null) return _ended();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _askEnd();
      },
      child: Scaffold(
        backgroundColor: _rNavy,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(children: [
                Expanded(child: pdfamTitle('Thank-You Call', 22)),
                if (_j.isNotEmpty)
                  Text(time, style: const TextStyle(color: _rMuted)),
                IconButton(
                    tooltip: 'Report or Block',
                    onPressed: _more,
                    icon: const Icon(Icons.more_horiz, color: _rGold)),
              ]),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _rGold.withOpacity(0.5)),
                    gradient: pdfamCardGradient),
                child: Stack(fit: StackFit.expand, children: [
                  if (e != null && _peer)
                    AgoraVideoView(
                        controller: VideoViewController.remote(
                            rtcEngine: e,
                            canvas: VideoCanvas(
                                uid: (_j['peerAgoraUid'] as num).toInt()),
                            connection: RtcConnection(
                                channelId: _j['channelName'].toString())))
                  else
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                            _error ??
                                (_j.isEmpty
                                    ? 'Connecting'
                                    : kIsWeb
                                        ? 'Video calls work in the PDFAM iPhone app.'
                                        : 'Waiting for $peer'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFF5F1E6))),
                      ),
                    ),
                  Positioned(
                      left: 10,
                      bottom: 10,
                      child: Text(peer,
                          style: const TextStyle(color: _rGold, fontSize: 13))),
                  if (e != null && _cam)
                    Positioned(
                      right: 10,
                      top: 10,
                      width: 96,
                      height: 132,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AgoraVideoView(
                            controller: VideoViewController(
                                rtcEngine: e,
                                canvas: const VideoCanvas(uid: 0))),
                      ),
                    ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ctrl(_mic ? Icons.mic : Icons.mic_off,
                        _mic ? 'Mute' : 'Unmute', () {
                      setState(() => _mic = !_mic);
                      _engine?.muteLocalAudioStream(!_mic);
                    }),
                    _ctrl(_cam ? Icons.videocam : Icons.videocam_off, 'Camera',
                        () {
                      setState(() => _cam = !_cam);
                      _engine?.muteLocalVideoStream(!_cam);
                    }),
                    _ctrl(Icons.cameraswitch, 'Flip',
                        () => _engine?.switchCamera()),
                    _ctrl(Icons.call_end, 'End', _askEnd, end: true),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// While the app is open, shows a banner for thank-you requests and ready calls.
class PdfamCallBanner {
  static StreamSubscription? _sub;
  static String _uid = '';
  static OverlayEntry? _entry;
  static final Set<String> _seen = {};

  static void start() {
    final me = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (me == _uid) return;
    _uid = me;
    _sub?.cancel();
    _seen.clear();
    _close();
    if (me.isEmpty) return;
    _sub = FirebaseFirestore.instance
        .collection('users')
        .doc(me)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .limit(20)
        .snapshots()
        .listen((s) {
      for (final d in s.docs) {
        final type = (d.data()['type'] ?? '').toString();
        final at = d.data()['created_at'];
        if (!type.startsWith('thankyou_') || !_seen.add(d.id)) continue;
        if (at is Timestamp &&
            DateTime.now().difference(at.toDate()).inHours >= 24) continue;
        _show((d.data()['body'] ?? '').toString(),
            (d.data()['link_uid'] ?? '').toString());
      }
    }, onError: (_) {});
  }

  static void _close() {
    _entry?.remove();
    _entry = null;
  }

  static Future<void> _show(String text, String callId) async {
    if (callId.isEmpty) return;
    // Only for a request that is still waiting for this member, or a ready call.
    try {
      final r = await pdfamCall('listThankYouCalls');
      Map? item;
      for (final c in (r['items'] as List? ?? const [])) {
        if (c['id'] == callId) item = c as Map;
      }
      if (item != null &&
          item['status'] == 'requested' &&
          item['role'] == 'sender') {
        _close();
        appNavigatorKey.currentState?.push<void>(MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => PdfamIncomingCall(
                callId: callId,
                handle: (item!['otherHandle'] ?? '').toString(),
                uid: (item['otherUid'] ?? '').toString())));
        return;
      }
      if (item == null || item['status'] != 'accepted') return;
    } catch (_) {
      return;
    }
    final overlay = appNavigatorKey.currentState?.overlay;
    if (overlay == null) return;
    _close();
    _entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 12,
        right: 12,
        top: MediaQuery.of(context).padding.top + 8,
        child: Material(
          color: _rCard,
          elevation: 8,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: _rGold)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(text,
                            style: const TextStyle(
                                color: Color(0xFFF5F1E6), fontSize: 13.5))),
                    IconButton(
                        onPressed: _close,
                        icon:
                            const Icon(Icons.close, color: _rMuted, size: 20)),
                  ]),
                  PdfamThankYouActions(
                      key: ValueKey('$callId$text'), callId: callId),
                ]),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
  }
}

/// Full-screen request: someone wants to say thank you.
class PdfamIncomingCall extends StatefulWidget {
  const PdfamIncomingCall(
      {super.key,
      required this.callId,
      required this.handle,
      required this.uid});
  final String callId, handle, uid;
  @override
  State<PdfamIncomingCall> createState() => _PdfamIncomingCallState();
}

class _PdfamIncomingCallState extends State<PdfamIncomingCall> {
  String _photo = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.uid.isNotEmpty) {
      FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(widget.uid)
          .get()
          .then<void>((s) {
        if (mounted) {
          setState(() => _photo = (s.data()?['photo_url'] ?? '').toString());
        }
      }, onError: (_) {});
    }
  }

  Future<void> _answer(bool accept) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await pdfamThankYouAction(context, widget.callId,
        accept: accept, action: 'decline');
    if (!mounted) return;
    if (ok && accept) {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => PdfamThankYouCall(callId: widget.callId)));
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _button(String label, VoidCallback onTap, {bool filled = false}) =>
      GestureDetector(
        onTap: _busy ? null : onTap,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              gradient: filled
                  ? const LinearGradient(
                      colors: [Color(0xFFE8C96A), _rGold, Color(0xFFB8932A)])
                  : null,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: _rGold)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                style: TextStyle(
                    color: filled ? _rNavy : _rGold,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) async {
          if (popped) return;
          final leave = await pdfamConfirm(context,
              title: 'Dismiss this call?',
              message: 'You can still answer it from your messages.',
              confirmLabel: 'Dismiss',
              cancelLabel: 'Stay');
          if (leave && context.mounted) Navigator.of(context).pop();
        },
        child: _page(context),
      );

  Widget _page(BuildContext context) => Scaffold(
        backgroundColor: _rNavy,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            child: Column(children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                    tooltip: 'Answer later',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: _rMuted)),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _rGold, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Color(0x66D4AF37), blurRadius: 30)
                    ]),
                child: pdfamAvatar(widget.handle, _photo, 62),
              ),
              const SizedBox(height: 22),
              Text(widget.handle,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFFF5F1E6),
                      fontSize: 22,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              const Text('would like to say thank you on a short video call',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _rMuted, fontSize: 15, height: 1.4)),
              const Spacer(flex: 2),
              Row(children: [
                Expanded(child: _button('Decline', () => _answer(false))),
                const SizedBox(width: 14),
                Expanded(
                    child:
                        _button('Accept', () => _answer(true), filled: true)),
              ]),
            ]),
          ),
        ),
      );
}
