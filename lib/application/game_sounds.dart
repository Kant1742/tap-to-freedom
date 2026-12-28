import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'settings.dart';
import 'tap_sound.dart';

/// The game's sound effects.
abstract interface class GameSounds {
  /// The next note of [sound], for working.
  void tap(TapSound sound);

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
  void tap(TapSound sound) {}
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
    this._welcome,
    this._promotion,
    this._achievement,
    this._purchase,
  );

  final SoLoud _soloud;
  final AudioSource _welcome;
  final AudioSource _promotion;
  final AudioSource _achievement;
  final AudioSource _purchase;
  final Map<String, AudioSource> _taps = {};
  final TapNotes _tapNotes = TapNotes();
  final Stopwatch _clock = Stopwatch()..start();

  static Future<GameSounds> create() async {
    try {
      final soloud = SoLoud.instance;
      await soloud.init();
      final sounds = AudioGameSounds._(
        soloud,
        await soloud.loadAsset('assets/sounds/welcome.wav'),
        await soloud.loadAsset('assets/sounds/promotion.wav'),
        await soloud.loadAsset('assets/sounds/achievement.wav'),
        await soloud.loadAsset('assets/sounds/purchase.wav'),
      );
      // Many small files: the game does not wait for them.
      unawaited(sounds._loadTaps());
      return sounds;
    } on Object catch (e) {
      debugPrint('Sounds unavailable: $e');
      return const SilentGameSounds();
    }
  }

  Future<void> _loadTaps() async {
    for (final file in {
      for (final s in TapSound.values) ...TapNotes.files(s),
    }) {
      try {
        _taps[file] = await _soloud.loadAsset('assets/sounds/$file.wav');
      } on Object catch (e) {
        debugPrint('Tap sound unavailable: $e');
      }
    }
  }

  @override
  void tap(TapSound sound) {
    final file = _tapNotes.next(_clock.elapsed, sound);
    final source = _taps[file];
    // The coin is a little quieter as a file; this makes them equally loud.
    if (source != null) _play(source, file == TapNotes.coin ? 0.6 : 0.55);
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
