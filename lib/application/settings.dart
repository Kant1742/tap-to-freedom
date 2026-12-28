import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tap_sound.dart';

/// The player's choices for the app itself, kept on the phone apart from
/// the game save, so starting a new life keeps them.
@immutable
class AppSettings {
  const AppSettings({
    this.sound = true,
    this.vibration = true,
    this.tipsSeen = false,
    this.tapSound,
  });

  final bool sound;
  final bool vibration;

  /// Whether the first-time tips were shown once.
  final bool tipsSeen;

  /// The chosen tap sound; null until the player has chosen one.
  final TapSound? tapSound;

  AppSettings copyWith({
    bool? sound,
    bool? vibration,
    bool? tipsSeen,
    TapSound? tapSound,
  }) => AppSettings(
    sound: sound ?? this.sound,
    vibration: vibration ?? this.vibration,
    tipsSeen: tipsSeen ?? this.tipsSeen,
    tapSound: tapSound ?? this.tapSound,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.sound == sound &&
      other.vibration == vibration &&
      other.tipsSeen == tipsSeen &&
      other.tapSound == tapSound;

  @override
  int get hashCode => Object.hash(sound, vibration, tipsSeen, tapSound);
}

/// Where the settings are kept.
abstract interface class SettingsStore {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

/// Keeps the settings in the phone's small key-value storage.
final class PreferencesSettingsStore implements SettingsStore {
  static const _sound = 'sound';
  static const _vibration = 'vibration';
  static const _tipsSeen = 'tips_seen';
  static const _tapSound = 'tap_sound';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  @override
  Future<AppSettings> load() async {
    try {
      return AppSettings(
        sound: await _prefs.getBool(_sound) ?? true,
        vibration: await _prefs.getBool(_vibration) ?? true,
        tipsSeen: await _prefs.getBool(_tipsSeen) ?? false,
        tapSound: TapSound.values
            .asNameMap()[await _prefs.getString(_tapSound)],
      );
    } on Object catch (e) {
      debugPrint('Settings could not be read: $e');
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    try {
      await _prefs.setBool(_sound, settings.sound);
      await _prefs.setBool(_vibration, settings.vibration);
      await _prefs.setBool(_tipsSeen, settings.tipsSeen);
      final tapSound = settings.tapSound;
      if (tapSound != null) await _prefs.setString(_tapSound, tapSound.name);
    } on Object catch (e) {
      debugPrint('Settings could not be saved: $e');
    }
  }
}

/// Keeps nothing; used in tests.
final class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this.saved = const AppSettings()]);

  AppSettings saved;

  @override
  Future<AppSettings> load() async => saved;

  @override
  Future<void> save(AppSettings settings) async => saved = settings;
}

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => MemorySettingsStore(),
);

/// The settings read at app start. Tests start with the defaults and a tap
/// sound already chosen.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(tapSound: TapSound.original),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  void _set(AppSettings next) {
    if (next == state) return;
    state = next;
    unawaited(ref.read(settingsStoreProvider).save(next));
  }

  void setSound(bool on) => _set(state.copyWith(sound: on));
  void setVibration(bool on) => _set(state.copyWith(vibration: on));
  void setTapSound(TapSound sound) => _set(state.copyWith(tapSound: sound));
  void markTipsSeen() => _set(state.copyWith(tipsSeen: true));
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// Vibration for game moments, off when the player turned it off.
class GameHaptics {
  const GameHaptics({required this.enabled});

  final bool enabled;

  void light() {
    if (enabled) unawaited(HapticFeedback.lightImpact());
  }

  void medium() {
    if (enabled) unawaited(HapticFeedback.mediumImpact());
  }

  void heavy() {
    if (enabled) unawaited(HapticFeedback.heavyImpact());
  }
}

final gameHapticsProvider = Provider<GameHaptics>(
  (ref) => GameHaptics(
    enabled: ref.watch(settingsProvider.select((s) => s.vibration)),
  ),
);
