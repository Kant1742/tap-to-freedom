import 'dart:async';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/licenses.dart';
import 'application/ads.dart';
import 'application/game_controller.dart';
import 'application/game_sounds.dart';
import 'application/platform.dart';
import 'application/settings.dart';
import 'application/store.dart';
import 'data/app_database.dart';
import 'data/preferences_slots.dart';
import 'data/save_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Full screen while playing: the phone's navigation buttons and status
  // bar hide, so taps near the edges reach the game. A swipe from the edge
  // shows them for a moment. Android can show them again after the app was
  // in the background, so they are hidden again on every return.
  unawaited(_hideSystemBars());
  AppLifecycleListener(onResume: () => unawaited(_hideSystemBars()));

  // The splash screen stays up while the save loads (a few milliseconds).
  final saves = SaveRepository(
    kIsWeb
        ? PreferencesSlots()
        : AppDatabase(driftDatabase(name: 'tap_to_freedom')),
  );
  final loaded = await saves.load();
  final sounds = await AudioGameSounds.create();
  final settingsStore = PreferencesSettingsStore();
  final settings = await settingsStore.load();
  registerLicenses();

  runApp(
    ProviderScope(
      overrides: [
        gameStoreProvider.overrideWithValue(saves),
        if (loaded != null)
          (loaded.oldRules ? replacedGameProvider : initialGameProvider)
              .overrideWithValue(loaded.state),
        loadedSoundsProvider.overrideWithValue(sounds),
        settingsStoreProvider.overrideWithValue(settingsStore),
        initialSettingsProvider.overrideWithValue(settings),
        if (storeInBuild && isPhone)
          storeGatewayProvider.overrideWithValue(PluginStoreGateway()),
        if (storeInBuild && isPhone)
          adGatewayProvider.overrideWithValue(PhoneAdGateway()),
      ],
      child: const TapToFreedomApp(),
    ),
  );
}

Future<void> _hideSystemBars() =>
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
