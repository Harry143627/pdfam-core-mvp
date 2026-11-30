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
import 'dart:convert';
import 'dart:math' as math;
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';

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
  static const Color _gold = Color(0xFFE5C185);
  static const Color _navy = Color(0xFF0A0E29);
  static const Color _card = Color(0xFF12183D);
  static const Color _muted = Color(0xFFA0A5C2);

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
    if (kIsWeb) return true;
    try {
      final needed = <Permission>[Permission.microphone];
      if (_isVideo) needed.add(Permission.camera);
      final res = await needed.request();
      for (final p in needed) {
        final st = res[p];
        if (st == null || !(st.isGranted || st.isLimited)) {
          _fail(_isVideo
              ? 'Camera and microphone permission is needed to go live. Please allow it in Settings.'
              : 'Microphone permission is needed to speak. Please allow it in Settings.');
          return false;
        }
      }
    } catch (e) {
      // If the permission plugin is unavailable, let Agora ask the OS.
    }
    return true;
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
            style: const TextStyle(color: Colors.white, fontSize: 15),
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
      main = _centerMessage(Icons.hourglass_top, 'Waiting for the host…');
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
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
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
              color: Colors.white,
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
                        color: _card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _gold, width: 1),
                      ),
                      child: Text(
                        s == _myUid ? 'You' : _handleFor(s),
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12),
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
        child: Icon(icon, color: Colors.white, size: 22),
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
        color: const Color(0xFF12183D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x59E5C185)),
      ),
      child: Row(children: [
        const Icon(Icons.phone_iphone, color: Color(0xFFE5C185), size: 28),
        const SizedBox(width: 14),
        Expanded(
            child: Text(msg,
                style: const TextStyle(
                    color: Colors.white, fontSize: 15, height: 1.4))),
      ]),
    );
