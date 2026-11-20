// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'index.dart'; // Imports other custom actions
import 'package:flutter/material.dart';

import 'dart:async';
import 'dart:math';
import 'package:just_audio/just_audio.dart';

/// Shared audio engine for PDFAM.
/// Main track: two players (A/B) so tracks can cross-fade.
/// Mixer: one looping player per layer (gospel, neosoul, ambient).
class SoundscapeEngine {
  SoundscapeEngine._();
  static final SoundscapeEngine instance = SoundscapeEngine._();

  final AudioPlayer _a = AudioPlayer();
  final AudioPlayer _b = AudioPlayer();
  bool _aActive = true;
  AudioPlayer get _active => _aActive ? _a : _b;
  AudioPlayer get _idle => _aActive ? _b : _a;

  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<bool> mixPlaying = ValueNotifier(false);

  List<String> _urls = [];
  List<String> get urls => List.unmodifiable(_urls);
  bool shuffle = false;
  bool repeatOne = false;

  final Map<String, AudioPlayer> _layers = {};
  final Map<String, String> _layerUrl = {};
  final Map<String, double> _layerVolume = {
    'gospel': 0.6,
    'neosoul': 0.4,
    'ambient': 0.5,
  };
  final Map<String, bool> _layerEnabled = {
    'gospel': true,
    'neosoul': false,
    'ambient': true,
  };
  final Map<String, Timer> _layerTimers = {};

  Timer? _fadeTimer;
  bool _initialized = false;
  final Random _rand = Random();

  void _ensureInit() {
    if (_initialized) return;
    _initialized = true;
    for (final p in [_a, _b]) {
      p.positionStream.listen((d) {
        if (identical(p, _active)) position.value = d;
      });
      p.durationStream.listen((d) {
        if (identical(p, _active)) duration.value = d ?? Duration.zero;
      });
      p.playerStateStream.listen((s) {
        if (!identical(p, _active)) return;
        if (s.processingState == ProcessingState.completed) {
          _onCompleted();
        }
      });
    }
  }

  Future<Duration?> _load(AudioPlayer p, String url) {
    final u = url.trim();
    if (u.startsWith('assets/')) return p.setAsset(u);
    return p.setUrl(u);
  }

  // ---------- Main player ----------

  Future<void> loadPlaylist(List<String> newUrls, int start) async {
    _ensureInit();
    _fadeTimer?.cancel();
    _urls = newUrls.where((u) => u.trim().isNotEmpty).toList();
    try {
      await _a.stop();
      await _b.stop();
      await _a.setVolume(1);
      await _b.setVolume(1);
    } catch (_) {}
    _aActive = true;
    isPlaying.value = false;
    position.value = Duration.zero;
    duration.value = Duration.zero;
    if (_urls.isEmpty) return;
    final i = start.clamp(0, _urls.length - 1);
    currentIndex.value = i;
    try {
      final d = await _load(_active, _urls[i]);
      duration.value = d ?? Duration.zero;
    } catch (_) {}
  }

  Future<bool> playPause() async {
    _ensureInit();
    if (_urls.isEmpty) return false;
    if (_active.playing) {
      await _active.pause();
      isPlaying.value = false;
    } else {
      try {
        if (_active.processingState == ProcessingState.idle) {
          await _load(_active, _urls[currentIndex.value]);
        }
        await _active.setVolume(1);
        _active.play();
        isPlaying.value = true;
      } catch (_) {
        isPlaying.value = false;
      }
    }
    return isPlaying.value;
  }

  Future<void> playIndex(int index, {int ms = 3000}) async {
    _ensureInit();
    if (_urls.isEmpty) return;
    final i = ((index % _urls.length) + _urls.length) % _urls.length;
    _fadeTimer?.cancel();
    final from = _active;
    final to = _idle;
    try {
      await to.stop();
      await to.setVolume(0);
      await _load(to, _urls[i]);
    } catch (_) {
      return; // Broken source: keep the current track.
    }
    _aActive = !_aActive;
    currentIndex.value = i;
    position.value = Duration.zero;
    duration.value = to.duration ?? Duration.zero;
    to.play();
    isPlaying.value = true;

    const stepMs = 50;
    final steps = max(1, ms ~/ stepMs);
    final startVol = from.playing ? from.volume : 0.0;
    var n = 0;
    _fadeTimer = Timer.periodic(const Duration(milliseconds: stepMs), (t) {
      n++;
      final f = (n / steps).clamp(0.0, 1.0);
      to.setVolume(f);
      from.setVolume((startVol * (1 - f)).clamp(0.0, 1.0));
      if (n >= steps) {
        t.cancel();
        from.stop();
        from.setVolume(1);
      }
    });
  }

  int _nextIndex() {
    if (_urls.length <= 1) return currentIndex.value;
    if (shuffle) {
      int r;
      do {
        r = _rand.nextInt(_urls.length);
      } while (r == currentIndex.value);
      return r;
    }
    return (currentIndex.value + 1) % _urls.length;
  }

  Future<int> next() async {
    await playIndex(_nextIndex());
    return currentIndex.value;
  }

  Future<int> previous() async {
    if (_active.position > const Duration(seconds: 3)) {
      await _active.seek(Duration.zero);
      return currentIndex.value;
    }
    await playIndex(currentIndex.value - 1);
    return currentIndex.value;
  }

  void _onCompleted() {
    if (repeatOne) {
      _active.seek(Duration.zero);
      _active.play();
      return;
    }
    if (_urls.length <= 1) {
      _active.pause();
      _active.seek(Duration.zero);
      isPlaying.value = false;
      return;
    }
    playIndex(_nextIndex(), ms: 1500);
  }

  Future<void> seekFraction(double f) async {
    final d = duration.value;
    if (d == Duration.zero) return;
    final ms = (d.inMilliseconds * f.clamp(0.0, 1.0)).round();
    await _active.seek(Duration(milliseconds: ms));
  }

  // ---------- Mixer layers ----------

  bool hasLayer(String key) => _layerUrl.containsKey(key);
  bool layerEnabled(String key) => _layerEnabled[key] ?? false;
  double layerVolume(String key) => _layerVolume[key] ?? 0.5;

  Future<void> setLayer(String key, String url) async {
    _ensureInit();
    if (url.trim().isEmpty || _layerUrl[key] == url) return;
    _layerUrl[key] = url;
    final p = _layers.putIfAbsent(key, () => AudioPlayer());
    try {
      await _load(p, url);
      await p.setLoopMode(LoopMode.one);
      await p.setVolume(0);
    } catch (_) {
      _layerUrl.remove(key);
    }
  }

  void _fadeLayer(String key, double target, int ms,
      {bool pauseAtEnd = false}) {
    final p = _layers[key];
    if (p == null) return;
    _layerTimers[key]?.cancel();
    final start = p.volume;
    const stepMs = 50;
    final steps = max(1, ms ~/ stepMs);
    var n = 0;
    _layerTimers[key] =
        Timer.periodic(const Duration(milliseconds: stepMs), (t) {
      n++;
      final v = start + (target - start) * (n / steps);
      p.setVolume(v.clamp(0.0, 1.0));
      if (n >= steps) {
        t.cancel();
        if (pauseAtEnd) p.pause();
      }
    });
  }

  void setLayerEnabled(String key, bool on) {
    _layerEnabled[key] = on;
    final p = _layers[key];
    if (p == null || !mixPlaying.value) return;
    if (on) {
      if (!p.playing) p.play();
      _fadeLayer(key, layerVolume(key), 1500);
    } else {
      _fadeLayer(key, 0, 1500, pauseAtEnd: true);
    }
  }

  void setLayerVolume(String key, double v) {
    _layerVolume[key] = v.clamp(0.0, 1.0);
    final p = _layers[key];
    if (p != null && layerEnabled(key) && mixPlaying.value) {
      _layerTimers[key]?.cancel();
      p.setVolume(_layerVolume[key]!);
    }
  }

  bool mixPlayPause() {
    if (mixPlaying.value) {
      mixPlaying.value = false;
      for (final e in _layers.entries) {
        _fadeLayer(e.key, 0, 800, pauseAtEnd: true);
      }
    } else {
      mixPlaying.value = true;
      for (final e in _layers.entries) {
        if (layerEnabled(e.key)) {
          e.value.setVolume(0);
          e.value.play();
          _fadeLayer(e.key, layerVolume(e.key), 1500);
        }
      }
    }
    return mixPlaying.value;
  }

  /// Live Sanctuary layer control (independent of the mixer's Play Mix state).
  void liveFadeTo(String key, double volume, int ms) {
    final p = _layers[key];
    if (p == null) return;
    if (volume > 0 && !p.playing) p.play();
    _fadeLayer(key, volume.clamp(0.0, 1.0), ms, pauseAtEnd: volume <= 0);
  }

  void liveStopLayer(String key) {
    _layerTimers[key]?.cancel();
    final p = _layers[key];
    if (p == null) return;
    try {
      p.setVolume(0);
      p.pause();
    } catch (_) {}
  }

  // ---------- Clean stop ----------

  Future<void> stopAll() async {
    _fadeTimer?.cancel();
    for (final t in _layerTimers.values) {
      t.cancel();
    }
    _layerTimers.clear();
    try {
      await _a.stop();
      await _b.stop();
    } catch (_) {}
    for (final p in _layers.values) {
      try {
        await p.stop();
        await p.setVolume(0);
      } catch (_) {}
    }
    isPlaying.value = false;
    mixPlaying.value = false;
    position.value = Duration.zero;
  }
}

Future soundscapeStopAll() async {
  await SoundscapeEngine.instance.stopAll();
}
