import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../data/player_profile.dart';

enum Sfx { button, coin, fuel, nitro, win, fail }

/// Music and effects. A sound problem must never stop the game.
class SoundService {
  SoundService(this._profile, {this.enabled = true}) {
    _profile.addListener(_applySettings);
  }

  final PlayerProfile _profile;

  /// Tests turn this off because there is no audio device.
  final bool enabled;

  final Map<Sfx, AudioPool> _pools = {};
  late final AudioPlayer _music = AudioPlayer();
  late final AudioPlayer _engine = AudioPlayer();
  bool _engineOn = false;
  double _engineRate = 1;
  double _lastMusicVolume = -1;

  double get _musicVolume => _profile.muted ? 0 : _profile.musicVolume * 0.6;
  double get _effectsVolume => _profile.muted ? 0 : _profile.effectsVolume;

  Future<void> load() => _safely(() async {
    // Without this, every effect takes the audio focus and stops the music.
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    for (final sfx in Sfx.values) {
      _pools[sfx] = await AudioPool.createFromAsset(
        path: 'audio/${sfx.name}.wav',
        maxPlayers: 3,
      );
    }
    await _engine.setReleaseMode(ReleaseMode.loop);
    await _music.setReleaseMode(ReleaseMode.loop);
    _lastMusicVolume = _musicVolume;
    await _music.play(AssetSource('audio/music.wav'), volume: _musicVolume);
  });

  void play(Sfx sfx) {
    if (_effectsVolume == 0) return;
    _safely(() async => _pools[sfx]?.start(volume: _effectsVolume));
  }

  void startEngine() {
    _engineOn = true;
    _engineRate = 1;
    _safely(
      () => _engine.play(
        AssetSource('audio/engine.wav'),
        volume: _effectsVolume * 0.35,
      ),
    );
  }

  /// [power] goes from 0 (idle) to 1 (top speed).
  void setEnginePower(double power) {
    if (!_engineOn) return;
    final rate = 0.8 + power.clamp(0, 1) * 1.1;
    // The player is slow to change, so small differences are skipped.
    if ((rate - _engineRate).abs() < 0.08) return;
    _engineRate = rate;
    _safely(() => _engine.setPlaybackRate(rate));
  }

  void stopEngine() {
    _engineOn = false;
    _safely(() => _engine.stop());
  }

  void pauseAll() => _safely(() async {
    await _music.pause();
    if (_engineOn) await _engine.pause();
  });

  void resumeAll() => _safely(() async {
    await _music.resume();
    if (_engineOn) await _engine.resume();
  });

  void _applySettings() {
    if (_engineOn) {
      _safely(() => _engine.setVolume(_effectsVolume * 0.35));
    }
    if (_musicVolume == _lastMusicVolume) return;
    _lastMusicVolume = _musicVolume;
    _safely(() => _music.setVolume(_musicVolume));
  }

  Future<void> _safely(Future<void> Function() action) async {
    if (!enabled) return;
    try {
      await action();
    } catch (error) {
      debugPrint('sound: $error');
    }
  }
}
