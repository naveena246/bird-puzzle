import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Sfx { click, pickup, snap, wrong, complete }

/// Volumes for a crossfade, [t] from 0 (start) to 1 (done). Equal power, so
/// the music does not dip in the middle of the blend: out^2 + in^2 is 1.
({double out, double inn}) crossfadeVolumes(double t) {
  final x = t.clamp(0.0, 1.0);
  return (out: math.cos(x * math.pi / 2), inn: math.sin(x * math.pi / 2));
}

/// Offline sound playback. Muting is global: [muted] is honoured by every call.
class AudioService {
  AudioService();
  bool muted = false;
  final _pool = <AudioPlayer>[];
  int _next = 0;

  // ---- background music: one track, looped seamlessly by crossfading it
  // into its own start with two players.
  static const _musicAsset = 'audio/game_music.mp3';

  /// Length of the bundled track, used if the player cannot report it.
  static const _musicFallbackLength = Duration(milliseconds: 17740);

  /// How long the end of the track blends into its start, and how long the
  /// very first start fades in.
  static const _blend = Duration(milliseconds: 2500);

  /// Music level: under the effects, which play at .6 to .8.
  static const _musicVolume = .4;

  final _music = <AudioPlayer>[];
  int _live = 0; // which of the two players is the audible one
  Duration? _musicLength;
  Timer? _loopTimer, _fadeTimer, _retryTimer;
  bool _musicOn = false;

  /// Consecutive failures. Audio must never crash the kiosk (for example when
  /// there is no output device), but one hiccup must not silence a kiosk that
  /// runs for days either: give up only after several failures in a row.
  int _failures = 0;
  static const _maxFailures = 5;
  Future<void>? _context;

  static const _files = {
    Sfx.click: 'audio/click.wav',
    Sfx.pickup: 'audio/pickup.wav',
    Sfx.snap: 'audio/snap.wav',
    Sfx.wrong: 'audio/wrong.wav',
    Sfx.complete: 'audio/complete.wav',
  };

  /// By default every player takes Android audio focus, and each new sound
  /// effect then pauses the others, including the looping background music.
  /// Asking for no focus lets effects and music play together.
  Future<void> _ensureContext() => _context ??= _setContext();

  Future<void> _setContext() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            audioFocus: AndroidAudioFocus.none,
            usageType: AndroidUsageType.game,
            contentType: AndroidContentType.music,
          ),
        ),
      );
    } catch (_) {
      _context = null; // do not remember a failure: the next sound tries again
      rethrow;
    }
  }

  /// A player that does not poll its playback position. By default the
  /// library asks Flutter for a new frame on EVERY screen refresh while
  /// anything is playing, so with the music looping the whole app
  /// was redrawn 45-60 times a second even when nothing on screen moved. This
  /// app never reads the position, so the polling is switched off.
  AudioPlayer _newPlayer() => AudioPlayer()..positionUpdater = null;

  AudioPlayer _player() {
    if (_pool.length < 4) {
      final p = _newPlayer()..setReleaseMode(ReleaseMode.stop);
      _pool.add(p);
      return p;
    }
    return _pool[_next++ % _pool.length];
  }

  Future<void> play(Sfx sfx) => _safe(() async {
    if (muted) return;
    await _ensureContext();
    await _player().play(
      AssetSource(_files[sfx]!),
      volume: sfx == Sfx.pickup ? .5 : .8,
    );
  });

  /// Plays a wildlife sound clip (asset under assets/audio) if available.
  Future<void> playAnimal(String? file) => _safe(() async {
    if (muted || file == null) return;
    await _ensureContext();
    await _player().play(AssetSource('audio/$file'), volume: .8);
  });

  /// Background music, from the start screen on through the games. Safe to
  /// call again: it never restarts music that is already playing.
  Future<void> startAmbient() => _safe(() async {
    await _ensureContext();
    if (muted || _musicOn) return;
    _musicOn = true;
    if (_music.isEmpty) {
      for (var i = 0; i < 2; i++) {
        _music.add(_newPlayer()..setReleaseMode(ReleaseMode.stop));
      }
    }
    _live = 0;
    try {
      await _startTrack(_music[_live], fadeIn: true);
    } catch (_) {
      // Otherwise the music would count as playing and never be tried again.
      _musicOn = false;
      _retryMusic();
      rethrow;
    }
    if (_musicOn) _scheduleNextBlend();
  });

  /// Tries the music again shortly after it failed to start.
  void _retryMusic() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 10), startAmbient);
  }

  Future<void> _startTrack(AudioPlayer p, {required bool fadeIn}) async {
    await p.setVolume(fadeIn ? 0 : _musicVolume);
    await p.play(AssetSource(_musicAsset), volume: fadeIn ? 0 : _musicVolume);
    _musicLength ??= await p.getDuration() ?? _musicFallbackLength;
    // Muted while the track was starting.
    if (!_musicOn) return p.stop();
    if (fadeIn) _fade(from: _music[1 - _live], to: p, stopFrom: false);
  }

  void _scheduleNextBlend() {
    _loopTimer?.cancel();
    final len = _musicLength ?? _musicFallbackLength;
    _loopTimer = Timer(len - _blend, () => _safe(_blendToNext));
  }

  /// The end of the audible player blends into the start of the other one.
  Future<void> _blendToNext() async {
    if (!_musicOn || muted) return;
    final from = _music[_live];
    _live = 1 - _live;
    final to = _music[_live];
    // Booked first, so one failed blend cannot end the music for good.
    _scheduleNextBlend();
    await to.setVolume(0);
    await to.play(AssetSource(_musicAsset), volume: 0);
    // Muted while the track was starting.
    if (!_musicOn) return to.stop();
    _fade(from: from, to: to, stopFrom: true);
  }

  void _fade({
    required AudioPlayer from,
    required AudioPlayer to,
    required bool stopFrom,
  }) {
    _fadeTimer?.cancel();
    const step = Duration(milliseconds: 60);
    var elapsed = Duration.zero;
    _fadeTimer = Timer.periodic(step, (t) {
      elapsed += step;
      final v = crossfadeVolumes(
        elapsed.inMilliseconds / _blend.inMilliseconds,
      );
      _safe(() async {
        await to.setVolume(v.inn * _musicVolume);
        if (stopFrom) await from.setVolume(v.out * _musicVolume);
      });
      if (elapsed >= _blend) {
        t.cancel();
        if (stopFrom) _safe(from.stop);
      }
    });
  }

  Future<void> _stopMusic() async {
    _musicOn = false;
    _loopTimer?.cancel();
    _fadeTimer?.cancel();
    _retryTimer?.cancel();
    for (final p in _music) {
      await _safe(p.stop);
    }
  }

  Future<void> setMuted(bool value) async {
    muted = value;
    if (value) {
      await _stopMusic();
      for (final p in _pool) {
        await _safe(() async => p.stop());
      }
    } else {
      await startAmbient();
    }
  }

  Future<void> _safe(Future<void> Function() f) async {
    if (_failures >= _maxFailures) return;
    try {
      await f();
      _failures = 0;
    } catch (e) {
      debugPrint('audio unavailable: $e');
      _failures++;
      if (_failures >= _maxFailures) _scheduleRevival();
    }
  }

  /// How long audio rests after repeated failures before it is rebuilt.
  static const reviveAfter = Duration(minutes: 1);
  Timer? _reviveTimer;

  /// Throws the players away and starts again with new ones.
  void _scheduleRevival() {
    _reviveTimer ??= Timer(reviveAfter, () async {
      _reviveTimer = null;
      _loopTimer?.cancel();
      _fadeTimer?.cancel();
      final old = [..._pool, ..._music];
      _pool.clear();
      _music.clear();
      _musicOn = false;
      _context = null;
      for (final p in old) {
        try {
          await p.dispose();
        } catch (_) {}
      }
      _failures = 0;
      await startAmbient();
    });
  }

  Future<void> dispose() async {
    _reviveTimer?.cancel();
    _retryTimer?.cancel();
    for (final p in _pool) {
      await p.dispose();
    }
    _loopTimer?.cancel();
    _fadeTimer?.cancel();
    for (final p in _music) {
      await p.dispose();
    }
  }
}
