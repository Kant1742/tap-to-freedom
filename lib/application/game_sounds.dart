import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'settings.dart';
import 'tap_sound_mix.dart';

/// The game's sound effects.
abstract interface class GameSounds {
  /// The flick of a banknote for working.
  void tap();

  /// The chime when a new game's welcome message appears.
  void welcome();

  /// The fanfare for a promotion to a new career role.
  void promotion();

  /// The sparkle when an achievement is reached.
  void achievement();

  /// The cash register for buying an upgrade or a one-time item.
  void purchase();
}

/// Silent, used in tests and when audio is unavailable.
final class SilentGameSounds implements GameSounds {
  const SilentGameSounds();

  @override
  void tap() {}
  @override
  void welcome() {}
  @override
  void promotion() {}
  @override
  void achievement() {}
  @override
  void purchase() {}
}

/// Real sounds, mixed by SoLoud, a small audio engine for games. Each sound
/// is decoded into memory once at start; playing it is a direct, synchronous
/// call into the engine, with no messages to the phone's media player, so
/// fast tapping stays smooth. Problems are logged and never interrupt the
/// game.
final class AudioGameSounds implements GameSounds {
  AudioGameSounds._(
    this._soloud,
    this._taps,
    this._welcome,
    this._promotion,
    this._achievement,
    this._purchase,
  );

  final SoLoud _soloud;
  final List<AudioSource> _taps;
  final AudioSource _welcome;
  final AudioSource _promotion;
  final AudioSource _achievement;
  final AudioSource _purchase;
  late final TapSoundMix _tapMix = TapSoundMix(variants: _taps.length);
  final Stopwatch _clock = Stopwatch()..start();

  static const int _tapSounds = 6;

  static Future<GameSounds> create() async {
    try {
      final soloud = SoLoud.instance;
      await soloud.init();
      return AudioGameSounds._(
        soloud,
        [
          for (var i = 1; i <= _tapSounds; i++)
            await soloud.loadAsset('assets/sounds/tap_$i.wav'),
        ],
        await soloud.loadAsset('assets/sounds/welcome.wav'),
        await soloud.loadAsset('assets/sounds/promotion.wav'),
        await soloud.loadAsset('assets/sounds/achievement.wav'),
        await soloud.loadAsset('assets/sounds/purchase.wav'),
      );
    } on Object catch (e) {
      debugPrint('Sounds unavailable: $e');
      return const SilentGameSounds();
    }
  }

  @override
  void tap() {
    final sound = _tapMix.next(_clock.elapsed);
    if (sound != null) _play(_taps[sound.variant], sound.volume);
  }

  @override
  void welcome() => _play(_welcome, 0.8);

  @override
  void promotion() => _play(_promotion, 0.9);

  @override
  void achievement() => _play(_achievement, 0.9);

  @override
  void purchase() => _play(_purchase, 0.8);

  void _play(AudioSource sound, double volume) {
    try {
      _soloud.play(sound, volume: volume);
    } on Object catch (e) {
      debugPrint('Sound failed: $e');
    }
  }
}

/// The sounds loaded at app start ([AudioGameSounds] on a phone), whether
/// or not the player wants them.
final loadedSoundsProvider = Provider<GameSounds>(
  (ref) => const SilentGameSounds(),
);

/// The game's sounds: silent when the player turned sound off in Settings.
final gameSoundsProvider = Provider<GameSounds>(
  (ref) => ref.watch(settingsProvider.select((s) => s.sound))
      ? ref.watch(loadedSoundsProvider)
      : const SilentGameSounds(),
);
