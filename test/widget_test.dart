import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tap_to_freedom/app/app.dart';
import 'package:tap_to_freedom/app/phone_frame.dart';
import 'package:tap_to_freedom/application/ads.dart';
import 'package:tap_to_freedom/application/game_controller.dart';
import 'package:tap_to_freedom/application/game_sounds.dart';
import 'package:tap_to_freedom/application/links.dart';
import 'package:tap_to_freedom/application/platform.dart';
import 'package:tap_to_freedom/application/settings.dart';
import 'package:tap_to_freedom/application/tap_sound.dart';
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/conditions.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/child.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/game_stats.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/visit.dart';
import 'package:tap_to_freedom/domain/scenario.dart';
import 'package:tap_to_freedom/domain/story_state.dart';
import 'package:tap_to_freedom/features/play/panel/details_dialog.dart';
import 'package:tap_to_freedom/features/play/panel/game_panel.dart';
import 'package:tap_to_freedom/features/play/panel/life_tab.dart';
import 'package:tap_to_freedom/features/play/news_window.dart';
import 'package:tap_to_freedom/features/play/panel/news.dart';
import 'package:tap_to_freedom/features/play/panel/panel_row.dart';
import 'package:tap_to_freedom/features/play/widgets/character.dart';
import 'package:tap_to_freedom/features/play/widgets/character/character_look.dart';
import 'package:tap_to_freedom/features/play/widgets/character/character_motion.dart';
import 'package:tap_to_freedom/features/play/widgets/confetti.dart';
import 'package:tap_to_freedom/features/play/widgets/work_area.dart';
import 'package:tap_to_freedom/features/play/work_feedback.dart';

import 'support/career.dart';
import 'support/round_numbers.dart';

class _CountingSounds implements GameSounds {
  int taps = 0;
  final List<TapSound> tapped = [];
  int welcomes = 0;
  int promotions = 0;

  @override
  void tap(TapSound sound) {
    taps++;
    tapped.add(sound);
  }

  @override
  void welcome() => welcomes++;
  @override
  void promotion() => promotions++;
  int achievements = 0;
  @override
  void achievement() => achievements++;
  int purchases = 0;
  @override
  void purchase() => purchases++;
}

/// Scrolls the open bottom sheet until [key] is built and visible.
Future<void> _sheetScrollTo(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(
    find.byKey(Key(key)),
    80,
    scrollable: find
        .descendant(
          of: find.byType(DraggableScrollableSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// Opens [tab], and its [section] if it has several.
Future<void> _openTab(WidgetTester tester, String tab, [int? section]) async {
  await tester.tap(find.byKey(Key('tab-$tab')));
  await tester.pump();
  if (section == null) return;
  await tester.tap(find.byKey(Key('section-$section')));
  await tester.pump();
}

/// Opens the Money tab and the bank deposit, the last row.
Future<void> _openBank(WidgetTester tester) async {
  await _openTab(tester, 'money');
  await tester.tap(find.byKey(const Key('panel-expand')));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.byKey(const Key('investment-bank')),
    60,
    scrollable: find
        .descendant(
          of: find.byKey(const Key('game-panel')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.tap(find.byKey(const Key('investment-bank')));
  await tester.pumpAndSettle();
}

int _elapsedMinutes(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(TapToFreedomApp)))
        .read(gameControllerProvider)
        .elapsedMinutes;

String _text(WidgetTester tester, String key) {
  final text = tester.widget<Text>(find.byKey(Key(key)));
  return text.data ?? text.textSpan!.toPlainText();
}

class _FakeAds implements AdGateway {
  int shown = 0;
  bool watchToTheEnd = true;

  @override
  Future<bool> start() async => true;
  @override
  Future<AdResult> showRewarded() async {
    shown++;
    return watchToTheEnd ? AdResult.earned : AdResult.closedEarly;
  }

  @override
  String? get lastProblem => null;

  @override
  Future<bool> canRequestAds() async => true;
  @override
  Future<void> showPrivacyOptions() async {}
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Tap to Freedom',
      packageName: 'com.kantstudio.taptofreedom',
      version: '1.0.0',
      buildNumber: '42',
      buildSignature: '',
    );
  });

  const funded = GameState(
    balance: Money.dollars(100),
    deposit: Money.zero,
    elapsedMinutes: 0,
  );

  Future<void> startApp(
    WidgetTester tester, {
    Size? size,
    GameSounds sounds = const SilentGameSounds(),
    GameState? saved,
    bool welcome = false,
    GameState? replaced,
    AdGateway? ads,
    bool web = false,
    bool store = true,
    SettingsStore? settings,
    Future<bool> Function(Uri)? openLink,
    GameEngine engine = const GameEngine(roundNumbers),
  }) async {
    tester.view.physicalSize = size ?? const Size(1080, 2400);
    tester.view.devicePixelRatio = size == null ? 2.5 : 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameEngineProvider.overrideWithValue(engine),
          loadedSoundsProvider.overrideWithValue(sounds),
          if (settings != null) ...[
            settingsStoreProvider.overrideWithValue(settings),
            initialSettingsProvider.overrideWithValue(
              (settings as MemorySettingsStore).saved,
            ),
          ],
          initialGameProvider.overrideWithValue(saved),
          replacedGameProvider.overrideWithValue(replaced),
          welcomeEnabledProvider.overrideWithValue(welcome),
          newGameSeedProvider.overrideWithValue(1),
          idleMotionProvider.overrideWithValue(false),
          adGatewayProvider.overrideWithValue(ads),
          webVersionProvider.overrideWithValue(web),
          storeProvider.overrideWithValue(store),
          if (openLink != null) openLinkProvider.overrideWithValue(openLink),
        ],
        child: const TapToFreedomApp(),
      ),
    );
    await tester.pump();
  }

  Future<void> work(WidgetTester tester, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byType(Character));
    }
    await tester.pump();
  }

  testWidgets('starts with \$10 at age 18 as Trainee-01', (tester) async {
    await startApp(tester);

    expect(find.byType(AppBar), findsNothing);
    expect(_text(tester, 'balance'), r'$10.00');
    expect(find.textContaining('Age 18 · Day 1'), findsOneWidget);
    expect(_text(tester, 'career-title'), 'Trainee-01');
  });

  testWidgets('tapping empty space works for \$0.10 a tap', (tester) async {
    await startApp(tester);

    await work(tester, 3);
    // An empty spot beside the character works too.
    await tester.tapAt(
      tester.getCenter(find.byType(Character)) + const Offset(150, 0),
    );
    await tester.pump();

    expect(_text(tester, 'balance'), r'$10.40');
  });

  testWidgets('the money tiles count as work, the panel does not', (
    tester,
  ) async {
    await startApp(tester);

    await tester.tap(find.byKey(const Key('balance')));
    await tester.tap(find.text('Result without working'));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$10.20');

    await tester.tap(find.byKey(const Key('section-0')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$10.20');
  });

  testWidgets('a tap plays the sound and floats a green +\$X that fades', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    await startApp(tester, sounds: sounds);

    await tester.tap(find.byType(Character));
    await tester.pump(const Duration(milliseconds: 100));

    expect(sounds.taps, 1);
    final feedback = ProviderScope.containerOf(
      tester.element(find.byType(Character)),
    ).read(workFeedbackProvider);
    expect(feedback.floaters.single.amount, const Money.cents(10));

    await tester.pump(const Duration(seconds: 1));
    expect(feedback.floaters, isEmpty);
  });

  testWidgets('two fingers tapping together both count', (tester) async {
    final sounds = _CountingSounds();
    await startApp(tester, sounds: sounds);
    final field = tester.getRect(find.byKey(const Key('tap-field')));

    final a = await tester.startGesture(field.center + const Offset(-60, 0));
    final b = await tester.startGesture(
      field.center + const Offset(60, 0),
      pointer: 7,
    );
    await a.up();
    await b.up();
    await tester.pump();

    expect(_text(tester, 'balance'), r'$10.20');
  });

  testWidgets('a finger that scrolls does not count as a tap', (tester) async {
    await startApp(tester);
    final field = tester.getRect(find.byKey(const Key('tap-field')));

    final g = await tester.startGesture(field.center);
    await g.moveBy(const Offset(0, -80));
    await g.up();
    await tester.pumpAndSettle();

    expect(_text(tester, 'balance'), r'$10.00');
  });

  testWidgets('buying an upgrade raises the rate and the career level', (
    tester,
  ) async {
    await startApp(tester, saved: funded);
    // Only what counts toward Junior is on the card of the next role.
    final next = find.byKey(const Key('next-role'));
    expect(
      find.descendant(of: next, matching: find.text('Next role: Junior')),
      findsOneWidget,
    );
    expect(
      tester
          .widgetList<PanelRow>(
            find.descendant(of: next, matching: find.byType(PanelRow)),
          )
          .map((row) => row.title),
      ['Micro job', 'Online course', 'Certificate'],
    );

    await tester.tap(find.byKey(const Key('buy-course')));
    await tester.pump();

    expect(_text(tester, 'balance'), r'$85.00');
    expect(find.text(r'$0.14'), findsOneWidget);
    expect(_text(tester, 'career-title'), 'Trainee-02');
    expect(
      find.descendant(of: next, matching: find.text('1 of 8 upgrades')),
      findsOneWidget,
    );
    expect(find.text(r'$19'), findsOneWidget);
    await tester.tap(find.byKey(const Key('buy-course')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$66.00');
    final certificate = find.byKey(const Key('buy-certificate'));
    await tester.scrollUntilVisible(
      certificate,
      40,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('game-panel')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.widget<PriceButton>(certificate).onPressed, isNull);
  });

  testWidgets('the first week is free', (tester) async {
    await startApp(tester);
    expect(find.text('Free: 7 days left'), findsOneWidget);

    // 24 real seconds = 1 in-game day.
    await tester.pump(const Duration(seconds: 24));

    expect(_text(tester, 'balance'), r'$10.00');
    expect(find.textContaining('Day 2'), findsOneWidget);
    expect(find.text('Free: 6 days left'), findsOneWidget);
  });

  testWidgets('living costs are charged after the first week', (tester) async {
    await startApp(
      tester,
      saved: const GameState(
        balance: Money.dollars(100),
        deposit: Money.zero,
        elapsedMinutes: 7 * 24 * 60,
      ),
    );

    await tester.pump(const Duration(seconds: 24));

    expect(_text(tester, 'balance'), r'$84.00');
    expect(find.text('Spending / day'), findsOneWidget);
  });

  testWidgets('a life from older rules is replaced, and the welcome says so', (
    tester,
  ) async {
    // A small phone: the longer message must still fit.
    await startApp(
      tester,
      size: const Size(640, 1136),
      welcome: true,
      replaced: funded,
    );
    await tester.tap(find.byKey(const Key('scenario-classic')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-rules')), findsOneWidget);
    await tester.tap(find.text("Let's go!"));
    await tester.pump();
    expect(find.byKey(const Key('new-rules')), findsNothing);
  });

  testWidgets('a new game opens with the welcome; time waits for it', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    await startApp(tester, sounds: sounds, welcome: true);
    expect(find.byKey(const Key('scenario-picker')), findsOneWidget);
    expect(sounds.welcomes, 0);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byKey(const Key('scenario-classic')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('welcome')), findsOneWidget);
    expect(find.textContaining('Your parents gave you \$10'), findsOneWidget);
    expect(sounds.welcomes, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(_elapsedMinutes(tester), 0);

    await tester.tap(find.text("Let's go!"));
    await tester.pump();
    expect(find.byKey(const Key('welcome')), findsNothing);

    // The first time ever, four tips follow, and time still waits.
    expect(find.byKey(const Key('tips')), findsOneWidget);
    expect(_text(tester, 'tip-title'), 'Tap to work');
    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), 0);
    for (final title in [
      'Mind your energy',
      'Choose how you live',
      'Invest in your career',
    ]) {
      await tester.tap(find.byKey(const Key('tips-next')));
      await tester.pumpAndSettle();
      expect(_text(tester, 'tip-title'), title);
    }
    await tester.tap(find.text('Got it'));
    await tester.pump();
    expect(find.byKey(const Key('tips')), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), 120);
  });

  testWidgets('tips seen once are not shown for the next life', (tester) async {
    final store = MemorySettingsStore(
      const AppSettings(tipsSeen: true, tapSound: TapSound.original),
    );
    await startApp(tester, welcome: true, settings: store);
    await tester.tap(find.byKey(const Key('scenario-classic')));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's go!"));
    await tester.pump();
    expect(find.byKey(const Key('tips')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(_elapsedMinutes(tester), 60);
  });

  testWidgets('skipping the tips remembers them as seen', (tester) async {
    final store = MemorySettingsStore(
      const AppSettings(tapSound: TapSound.original),
    );
    await startApp(tester, welcome: true, settings: store);
    await tester.tap(find.byKey(const Key('scenario-classic')));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's go!"));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tips-skip')));
    await tester.pump();
    expect(find.byKey(const Key('tips')), findsNothing);
    expect(store.saved.tipsSeen, isTrue);
  });

  testWidgets('sound can be turned off in Settings, and time waits there', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    final store = MemorySettingsStore(
      const AppSettings(tapSound: TapSound.original),
    );
    await startApp(tester, sounds: sounds, settings: store);
    await work(tester);
    expect(sounds.taps, 1);

    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.byKey(const Key('setting-sound')));
    await tester.tap(find.byKey(const Key('setting-vibration')));
    await tester.pump();
    expect(store.saved.sound, isFalse);
    expect(store.saved.vibration, isFalse);
    // The game is paused while Settings is open.
    await tester.pump(const Duration(seconds: 3));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_elapsedMinutes(tester), 0);

    await work(tester);
    expect(sounds.taps, 1);
    expect(_text(tester, 'balance'), r'$10.20');
  });

  testWidgets('a new player chooses a tap sound before anything else', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    final store = MemorySettingsStore();
    await startApp(tester, sounds: sounds, welcome: true, settings: store);
    expect(find.byKey(const Key('tap-sounds')), findsOneWidget);
    for (final name in [
      'Original',
      'Marimba with bass',
      'Light ticks',
      'Long tune',
      'Music box',
    ]) {
      expect(find.text(name), findsOneWidget);
    }

    // Touching one plays it like tapping, then stops by itself.
    await tester.tap(find.byKey(const Key('tap-sound-marimbaBass')));
    await tester.pump(const Duration(seconds: 10));
    expect(sounds.tapped, List.filled(16, TapSound.marimbaBass));
    expect(store.saved.tapSound, isNull);

    // Touching another one replaces the first.
    await tester.tap(find.byKey(const Key('tap-sound-longTune')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('tap-sound-musicBox')));
    sounds.tapped.clear();
    await tester.pump(const Duration(milliseconds: 400));
    expect(sounds.tapped, everyElement(TapSound.musicBox));

    await tester.tap(find.byKey(const Key('keep-tap-sound')));
    await tester.pump();
    final played = sounds.taps;
    await tester.pump(const Duration(seconds: 1));
    expect(sounds.taps, played);
    expect(store.saved.tapSound, TapSound.musicBox);
    expect(find.byKey(const Key('tap-sounds')), findsNothing);
    expect(find.byKey(const Key('scenario-picker')), findsOneWidget);
  });

  testWidgets('after the update, a saved life waits for the tap sound', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    final store = MemorySettingsStore(const AppSettings(tipsSeen: true));
    await startApp(tester, sounds: sounds, saved: funded, settings: store);
    expect(find.byKey(const Key('tap-sounds')), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(_elapsedMinutes(tester), 0);
    // The app coming back from the background does not start the clock.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(seconds: 3));
    expect(_elapsedMinutes(tester), 0);

    await tester.tap(find.byKey(const Key('tap-sound-ticks')));
    await tester.tap(find.byKey(const Key('keep-tap-sound')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), 120);
    sounds.tapped.clear();
    await work(tester);
    expect(sounds.tapped, [TapSound.ticks]);
  });

  testWidgets('the tap sound can be changed in Settings', (tester) async {
    final sounds = _CountingSounds();
    final store = MemorySettingsStore(
      const AppSettings(tapSound: TapSound.original),
    );
    await startApp(tester, sounds: sounds, settings: store);
    expect(find.byKey(const Key('tap-sounds')), findsNothing);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();

    // Closing it without the button changes nothing.
    await tester.tap(find.byKey(const Key('setting-tap-sound')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tap-sound-longTune')));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(store.saved.tapSound, TapSound.original);

    await tester.tap(find.byKey(const Key('setting-tap-sound')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tap-sound-longTune')));
    await tester.tap(find.byKey(const Key('keep-tap-sound')));
    await tester.pumpAndSettle();
    expect(store.saved.tapSound, TapSound.longTune);
    expect(find.text('Long tune'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    sounds.tapped.clear();
    await work(tester);
    expect(sounds.tapped, [TapSound.longTune]);
  });

  testWidgets('the choice waits while sound is off', (tester) async {
    final store = MemorySettingsStore(const AppSettings(sound: false));
    await startApp(tester, settings: store);
    expect(find.byKey(const Key('tap-sounds')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(_elapsedMinutes(tester), 60);
  });

  testWidgets('without ads or a store, their settings say why', (tester) async {
    await startApp(tester);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Ads are not available on this device'), findsOneWidget);
    expect(find.textContaining('Opens once the app is in'), findsOneWidget);
    final restore = tester.widget<ListTile>(
      find.byKey(const Key('setting-restore')),
    );
    expect(restore.enabled, isFalse);
  });

  testWidgets('Settings opens the privacy policy, or says it could not', (
    tester,
  ) async {
    final opened = <Uri>[];
    var works = true;
    await startApp(
      tester,
      store: false,
      openLink: (url) async {
        opened.add(url);
        return works;
      },
    );
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('setting-privacy-policy'));
    await tester.scrollUntilVisible(row, 200);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(opened, [
      Uri.parse('https://kant-studio.web.app/tap-to-freedom/privacy'),
    ]);
    expect(find.byType(SnackBar), findsNothing);

    works = false;
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not open https://'), findsOneWidget);
  });

  testWidgets('a new life from Settings asks first, then starts over', (
    tester,
  ) async {
    await startApp(tester, welcome: true, saved: funded);
    await work(tester, 3);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('setting-new-life')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.byKey(const Key('setting-new-life')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-new-life')));
    await tester.pumpAndSettle();
    expect(find.text('Sound and feel'), findsNothing);
    expect(find.byKey(const Key('scenario-picker')), findsOneWidget);
    await tester.tap(find.byKey(const Key('scenario-classic')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('welcome')), findsOneWidget);
    expect(_text(tester, 'balance'), r'$10.00');
    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), 0);
  });

  testWidgets('the tips can be shown again from Settings', (tester) async {
    final store = MemorySettingsStore(
      const AppSettings(tipsSeen: true, tapSound: TapSound.original),
    );
    await startApp(tester, settings: store);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setting-tips')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tips')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), 0);
    await tester.tap(find.byKey(const Key('tips-skip')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(_elapsedMinutes(tester), 60);
  });

  testWidgets('a scenario can be changed before the life starts', (
    tester,
  ) async {
    // A small phone: the longest story must still fit.
    await startApp(tester, size: const Size(640, 1136), welcome: true);
    await tester.scrollUntilVisible(
      find.byKey(const Key('scenario-student_debt')),
      100,
      scrollable: find.descendant(
        of: find.byKey(const Key('scenario-picker')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('scenario-student_debt')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scenario-student_debt')));
    await tester.pumpAndSettle();
    expect(find.textContaining(r'you owe $4,000.'), findsOneWidget);
    // Starting as a Junior is no promotion or achievement.
    expect(find.byKey(const Key('achievement-window')), findsNothing);
    await tester.tap(find.byKey(const Key('other-scenario')));
    await tester.pump();
    expect(find.byKey(const Key('scenario-picker')), findsOneWidget);
    expect(_elapsedMinutes(tester), 0);

    await tester.scrollUntilVisible(
      find.byKey(const Key('scenario-young_father')),
      100,
      scrollable: find.descendant(
        of: find.byKey(const Key('scenario-picker')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('scenario-young_father')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scenario-young_father')));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's go!"));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tips-skip')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(_elapsedMinutes(tester), 60);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    expect(find.text('Young father'), findsOneWidget);
  });

  testWidgets('higher levels stay locked until a goal opens them', (
    tester,
  ) async {
    await startApp(tester, size: const Size(800, 6000), welcome: true);
    expect(find.byKey(const Key('scenario-classic')), findsOneWidget);
    expect(find.byKey(const Key('scenario-laid_off')), findsNothing);
    expect(find.text('Reach any level 1 goal to open.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('locked-laid_off')));
    await tester.pump();
    expect(find.byKey(const Key('scenario-picker')), findsOneWidget);
    final game = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('scenario-picker'))),
    ).read(gameControllerProvider.notifier);
    game.chooseScenario('war');
    await tester.pump();
    expect(find.byKey(const Key('scenario-picker')), findsOneWidget);
  });

  testWidgets('a save from before the choice opens the choice again', (
    tester,
  ) async {
    const engine = GameEngine(roundNumbers);
    await startApp(
      tester,
      welcome: true,
      saved: engine.newGame(scenario: null),
    );
    expect(find.byKey(const Key('scenario-picker')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), 0);
  });

  testWidgets('hard times start quietly, with a button that fits', (
    tester,
  ) async {
    const engine = GameEngine(roundNumbers);
    await startApp(
      tester,
      welcome: true,
      saved: engine
          .newGame(scenario: null)
          .copyWith(
            story: const StoryState(scenario: null, goalsReached: {'laid_off'}),
          ),
    );
    for (final spec in defaultScenarios.where((s) => s.isHard)) {
      ProviderScope.containerOf(
        tester.element(find.byKey(const Key('scenario-picker'))),
      ).read(gameControllerProvider.notifier).chooseScenario(spec.id);
      await tester.pumpAndSettle();
      expect(find.byType(ConfettiBurst), findsNothing);
      expect(find.text("Let's go!"), findsNothing);
      expect(find.text(spec.startLabel), findsOneWidget);
      await tester.tap(find.byKey(const Key('other-scenario')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('after five minutes the player chooses where to live', (
    tester,
  ) async {
    const engine = GameEngine(GameConfig(events: []));
    final life = engine.newGame(scenario: 'war');
    await startApp(
      tester,
      engine: engine,
      saved: life.copyWith(elapsedMinutes: 75 * GameConfig.minutesPerDay - 360),
    );
    expect(find.byKey(const Key('place-pill')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('place-pill')));
    await tester.pumpAndSettle();
    expect(find.text('Near your family'), findsOneWidget);
    // The borders are closed, so nothing happens.
    await tester.tap(find.byKey(const Key('place-abroad')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('place-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('place-city')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('place-dialog')), findsNothing);
    expect(find.byKey(const Key('place-pill')), findsNothing);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();
    expect(find.text('The big city'), findsOneWidget);
  });

  testWidgets('war shows what it blocks, and the letter stops work', (
    tester,
  ) async {
    const engine = GameEngine(GameConfig(events: hardTimesEvents));
    final life = engine.newGame(scenario: 'war');
    await startApp(
      tester,
      engine: engine,
      saved: life.copyWith(
        story: life.story.copyWith(pendingEvent: deployedEventId),
      ),
    );
    final before = _text(tester, 'balance');
    await work(tester, 3);
    expect(_text(tester, 'balance'), before);
    await _openTab(tester, 'money');
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const Key('blocked-investment-etf')),
      60,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('game-panel')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('of yours is frozen'), findsOneWidget);
    await tester.tap(find.byKey(const Key('life-event')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('event-choice-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('event-result')), findsOneWidget);
  });

  testWidgets('reaching a goal is celebrated once', (tester) async {
    const engine = GameEngine(roundNumbers);
    final life = engine.newGame(scenario: 'first_million');
    await startApp(
      tester,
      saved: life.copyWith(
        balance: const Money.dollars(1000000),
        wealthMilestones: roundNumbers.wealthMilestones.length,
      ),
    );
    expect(find.byKey(const Key('goal-window')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Goal reached!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('goal-close')));
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('goal-window')), findsNothing);
  });

  testWidgets('debt is warned about, then ends in prison', (tester) async {
    final life = const GameEngine(roundNumbers).newGame();
    await startApp(
      tester,
      saved: life.copyWith(
        balance: const Money.dollars(-1000000),
        life: life.life.copyWith(debtDays: roundNumbers.debtWarningDays - 1),
      ),
    );
    expect(find.byKey(const Key('debt-warning')), findsNothing);
    // The countdown waits for the warning.
    expect(_text(tester, 'cash-label'), 'In debt: work to pay it off');
    // One tick is a game hour here.
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('debt-warning')), findsOneWidget);
    expect(find.textContaining('within 50 days'), findsOneWidget);
    // Time waits while it is open.
    final minutes = _elapsedMinutes(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(_elapsedMinutes(tester), minutes);
    await tester.tap(find.text('I will pay'));
    await tester.pumpAndSettle();
    expect(_text(tester, 'cash-label'), 'In debt: prison in 50 days');

    for (var i = 0; i < 50 * 24; i++) {
      await tester.pump(const Duration(seconds: 1));
      // Someone who only watches still touches the screen now and then.
      if (i % 200 == 0) await tester.tapAt(const Offset(1, 1));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('game-over')), findsOneWidget);
    expect(find.text('You went to prison'), findsOneWidget);
  });

  testWidgets('a debt is paid by selling everything instead of prison', (
    tester,
  ) async {
    final life = const GameEngine(roundNumbers).newGame();
    await startApp(
      tester,
      saved: life.copyWith(
        balance: const Money.dollars(-10000),
        deposit: const Money.dollars(1000000),
        wealthMilestones: roundNumbers.wealthMilestones.length,
        life: life.life.copyWith(debtDays: roundNumbers.debtPrisonDays - 1),
      ),
    );
    expect(_text(tester, 'cash-label'), 'Forced sale in 1 day');
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('debt-sale')), findsOneWidget);
    expect(find.byKey(const Key('game-over')), findsNothing);
    final minutes = _elapsedMinutes(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(_elapsedMinutes(tester), minutes);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('debt-sale')),
        matching: find.text('Got it'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), greaterThan(minutes));
  });

  testWidgets('five minutes without a touch pause the game', (tester) async {
    await startApp(
      tester,
      saved: const GameEngine(roundNumbers).newGame().copyWith(
        balance: const Money.dollars(1000000),
        wealthMilestones: roundNumbers.wealthMilestones.length,
      ),
    );
    await tester.pump(const Duration(minutes: 4));
    // A touch starts the five minutes again.
    await tester.tapAt(const Offset(1, 1));
    await tester.pump(const Duration(minutes: 4));
    expect(find.byKey(const Key('idle-pause')), findsNothing);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('idle-pause')), findsOneWidget);
    final minutes = _elapsedMinutes(tester);
    await tester.pump(const Duration(minutes: 30));
    expect(_elapsedMinutes(tester), minutes);
    // Only the button goes on.
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('idle-pause')), findsOneWidget);
    await tester.tap(find.byKey(const Key('idle-continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('idle-pause')), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedMinutes(tester), greaterThan(minutes));
  });

  testWidgets('the last year of a goal is announced, then it is over', (
    tester,
  ) async {
    const engine = GameEngine(roundNumbers);
    final life = engine.newGame(scenario: 'first_million');
    final limit = engine.minutesToAge(life, 38);
    await startApp(
      tester,
      saved: life.copyWith(
        balance: const Money.dollars(900000),
        elapsedMinutes: limit - 366 * GameConfig.minutesPerDay - 60,
        wealthMilestones: roundNumbers.wealthMilestones.length,
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('goal-warning')), findsOneWidget);
    expect(
      find.text('Be worth \$1 million before age 38, or this life is over.'),
      findsOneWidget,
    );
  });

  testWidgets('a saved game skips the welcome', (tester) async {
    await startApp(
      tester,
      welcome: true,
      saved: const GameState(
        balance: Money.dollars(5),
        deposit: Money.zero,
        elapsedMinutes: 600,
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const Key('welcome')), findsNothing);
  });

  testWidgets('every tap makes the whole character hop and come down', (
    tester,
  ) async {
    await startApp(tester);
    double feet() =>
        tester.getBottomLeft(find.byKey(const Key('tap-bounce'))).dy;
    // The very first tap also changes what is on the screen.
    await tester.tap(find.byKey(const Key('tap-bounce')));
    await tester.pumpAndSettle();
    final standing = feet();

    await tester.tap(find.byKey(const Key('tap-bounce')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(feet(), closeTo(standing - 5, 0.1));

    await tester.pump(const Duration(milliseconds: 100));
    expect(feet(), standing);
    await tester.pumpAndSettle();
  });

  testWidgets('an achievement waits until the promotion was celebrated', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: const GameState(
        balance: Money.dollars(1000),
        deposit: Money.zero,
        elapsedMinutes: 365 * 24 * 60,
        upgradeLevels: {'microjob': 7},
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    while (find.text('Awesome!').evaluate().isNotEmpty) {
      await tester.tap(find.text('Awesome!'));
      await tester.pump(const Duration(seconds: 1));
    }

    await tester.tap(find.byKey(const Key('buy-microjob')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.byKey(const Key('achievement-window')), findsNothing);

    // Then the window about the new role, and only then the achievement.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Got it'), findsOneWidget);
    expect(find.byKey(const Key('achievement-window')), findsNothing);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('achievement-window')), findsOneWidget);
  });

  testWidgets('a new role is celebrated with a banner and a fanfare', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    await startApp(
      tester,
      sounds: sounds,
      saved: const GameState(
        balance: Money.dollars(1000),
        deposit: Money.zero,
        elapsedMinutes: 365 * 24 * 60,
        upgradeLevels: {'microjob': 7},
      ),
    );
    expect(_text(tester, 'career-title'), 'Trainee-08');

    await tester.tap(find.byKey(const Key('buy-microjob')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(_text(tester, 'career-title'), 'Junior-01');
    expect(find.text('Promoted to Junior!'), findsOneWidget);
    expect(tester.widget<Character>(find.byType(Character)).cheering, isTrue);
    expect(sounds.promotions, 1);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Promoted to Junior!'), findsNothing);
    expect(tester.widget<Character>(find.byType(Character)).cheering, isFalse);

    // Then the promotion's lifestyle creep is explained.
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lifestyle-creep')), findsOneWidget);
    expect(find.text('+20%'), findsOneWidget);
    expect(find.text('New in Career'), findsOneWidget);
    expect(find.text('Networking, Mentor, MBA'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lifestyle-creep')), findsNothing);
    // Close the "Moving up" achievement too.
    await tester.tap(find.text('Awesome!'));
    await tester.pump();

    // A level up within the same role is not a promotion.
    await tester.tap(find.byKey(const Key('buy-networking')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(sounds.promotions, 1);
  });

  testWidgets('cash can be moved into the bank deposit', (tester) async {
    await startApp(tester);
    await _openBank(tester);

    await _sheetScrollTo(tester, 'deposit-share');
    await tester.tap(find.byKey(const Key('deposit-share')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$9.00');

    // The first deposit is an achievement. It waits for the sheet to close.
    expect(find.text('Saver'), findsNothing);
    await tester.tap(find.byKey(const Key('sheet-close')));
    await tester.pumpAndSettle();
    expect(find.text('Saver'), findsWidgets);
    expect(_text(tester, 'deposit'), r'$1');
    await tester.tap(find.text('Awesome!'));
    await tester.pump();

    await tester.tap(find.byKey(const Key('investment-bank')));
    await tester.pumpAndSettle();
    await _sheetScrollTo(tester, 'deposit-all');
    await tester.tap(find.byKey(const Key('deposit-all')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$0.00');
    await _sheetScrollTo(tester, 'withdraw-share');
    await tester.tap(find.byKey(const Key('withdraw-share')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$1.00');
  });

  testWidgets('skills are learned level by level', (tester) async {
    await startApp(tester, saved: funded);
    await tester.tap(find.byKey(const Key('tab-skills')));
    await tester.pump();

    expect(find.text('Stocks  0/10'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-stocks')));
    await tester.pump();
    expect(find.text('Stocks  1/10'), findsOneWidget);
    expect(_text(tester, 'balance'), r'$0.00');
    // The next level costs more than what is left.
    expect(
      tester
          .widget<PriceButton>(find.byKey(const Key('learn-stocks')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('Money and Skills stay locked until Middle-08', (tester) async {
    await startApp(
      tester,
      engine: const GameEngine(GameConfig(events: [], places: [])),
      saved: const GameState(
        balance: Money.dollars(9000),
        deposit: Money.zero,
        elapsedMinutes: 0,
        // All of Trainee and Junior, and 6 of the 7 Middle upgrades needed.
        upgradeLevels: {
          'microjob': 3,
          'course': 3,
          'certificate': 2,
          'networking': 5,
          'mentor': 5,
          'mba': 5,
          'sideproject': 6,
        },
      ),
    );
    expect(_text(tester, 'career-title'), 'Middle-07');
    for (final tab in ['tab-skills', 'tab-money']) {
      await tester.tap(find.byKey(Key(tab)));
      await tester.pump();
      expect(find.text('Opens at Middle-08'), findsOneWidget);
      expect(find.text('1 more career upgrade'), findsOneWidget);
    }
    expect(find.byKey(const Key('investment-bank')), findsNothing);

    await _openTab(tester, 'work');
    await tester.pump();
    await tester.tap(find.byKey(const Key('buy-sideproject')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('money-tabs-notice')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tab-skills')));
    await tester.pump();
    expect(find.byKey(const Key('tab-locked')), findsNothing);
    expect(find.byKey(const Key('skill-stocks')), findsOneWidget);
  });

  testWidgets('a life event waits until it is opened and answered', (
    tester,
  ) async {
    final state = funded.copyWith(
      story: const StoryState(pendingEvent: 'wallet'),
    );
    await startApp(
      tester,
      saved: state,
      engine: const GameEngine(GameConfig()),
    );
    expect(find.byKey(const Key('life-event-dialog')), findsNothing);
    await tester.tap(find.byKey(const Key('life-event')));
    await tester.pumpAndSettle();
    final before = _elapsedMinutes(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(_elapsedMinutes(tester), before);
    // It can still go either way, so the character thinks.
    expect(
      tester.widget<NewsWindow>(find.byType(NewsWindow)).mood,
      NewsMood.thinking,
    );

    await tester.tap(find.byKey(const Key('event-choice-1')));
    await tester.pumpAndSettle();
    expect(find.text('Easy money. You sleep badly.'), findsOneWidget);
    expect(find.text('-8'), findsOneWidget);
    await tester.tap(find.byKey(const Key('event-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('life-event')), findsNothing);
  });

  testWidgets('the first hire says when the team stops, the second does not', (
    tester,
  ) async {
    const engine = GameEngine(GameConfig());
    await startApp(
      tester,
      saved: engine.newGame().copyWith(
        balance: const Money.dollars(100000),
        upgradeLevels: levelsFor(2, engine.config.upgrades),
      ),
      engine: engine,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('balance'))),
    );
    final game = container.read(gameControllerProvider.notifier);
    game.buyVenture('assistant');
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('team-notice')), findsOneWidget);
    expect(find.textContaining('do not tap for 30 days'), findsOneWidget);
    // The time on screen counts from the end of its entrance.
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('team-notice')), findsNothing);
    game.buyVenture('specialist');
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('team-notice')), findsNothing);
  });

  testWidgets('a stopped team is said by the character, not in the income', (
    tester,
  ) async {
    const engine = GameEngine(GameConfig());
    final fresh = engine.newGame();
    final hired = fresh.copyWith(
      elapsedMinutes: 200 * GameConfig.minutesPerDay,
      upgradeLevels: levelsFor(2, engine.config.upgrades),
      story: fresh.story.copyWith(
        ventures: {'assistant'},
        lastWorkMinute: 100 * GameConfig.minutesPerDay,
      ),
    );
    await startApp(tester, saved: hired, engine: engine);
    expect(find.text('Your team stopped. Tap to work'), findsOneWidget);
    await tester.tap(find.byType(Character));
    await tester.pump();
    expect(find.text('Your team stopped. Tap to work'), findsNothing);
    // Back at work, the team still is not in the income.
    expect(find.text('Income / day'), findsOneWidget);
    expect(find.text(r'$0.00'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('two real minutes to answer an event, in its window too', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: funded.copyWith(story: const StoryState(pendingEvent: 'wallet')),
      engine: const GameEngine(GameConfig()),
    );
    expect(find.textContaining('2:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(find.textContaining('1:30'), findsOneWidget);

    await tester.tap(find.byKey(const Key('life-event')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 85));
    expect(find.byKey(const Key('event-choice-0')), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Time is up: Keep the cash'), findsOneWidget);
    expect(find.text('Easy money. You sleep badly.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('event-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('life-event')), findsNothing);
  });

  testWidgets('an event nobody opens ends by itself and says how', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: funded.copyWith(story: const StoryState(pendingEvent: 'wallet')),
      engine: const GameEngine(GameConfig()),
    );
    await tester.pump(const Duration(seconds: 119));
    expect(find.byKey(const Key('life-event')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byKey(const Key('life-event')), findsNothing);
    expect(find.text('A lost wallet: time is up'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a project is started and moves with every tap', (tester) async {
    await startApp(
      tester,
      saved: funded.copyWith(upgradeLevels: {'microjob': 8}),
    );
    await _openTab(tester, 'work', 1);
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('project-small')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('project-small')));
    await tester.pump();
    expect(find.textContaining('60 taps to go'), findsOneWidget);
    await work(tester, 3);
    expect(find.textContaining('57 taps to go'), findsOneWidget);
  });

  testWidgets('retiring ends the life with experience for the next', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: funded.copyWith(elapsedMinutes: 47 * GameConfig.minutesPerYear),
    );
    await _openTab(tester, 'money');
    await tester.pump();
    await tester.tap(find.byKey(const Key('retire')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-retire')));
    await tester.pumpAndSettle();
    // 65, but passive income does not cover the bills.
    expect(find.text('You retired'), findsOneWidget);
    expect(find.text('You are free'), findsNothing);
    // What the experience brings, in plain words; the button only says what it does.
    expect(
      _text(tester, 'next-life-bonus'),
      r'Your next life starts with +6% per tap and an extra $60.',
    );
    expect(find.text('Start a new life'), findsOneWidget);
    await tester.tap(find.byKey(const Key('new-life')));
    await tester.pump();
    expect(find.byKey(const Key('game-over')), findsNothing);
    // The new life opens on the career, not on the tab the last one ended in.
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('next-role')), findsOneWidget);
  });

  testWidgets('the character looks tired until energy is back to 12', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: funded.copyWith(life: const LifeState(energy: 0)),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Character)),
    );
    var tired = 0;
    for (var i = 0; i < 30; i++) {
      final energy = container.read(gameControllerProvider).life.energy;
      final mood = tester
          .widget<Character>(find.byType(Character))
          .motion!
          .mood;
      if (energy >= 12 * lifePoint) {
        expect(mood, isNot(CharacterMood.tired));
        break;
      }
      expect(mood, CharacterMood.tired);
      tired++;
      await tester.pump(const Duration(seconds: 1));
    }
    expect(tired, inInclusiveRange(2, 29));
  });

  testWidgets('a birthday makes the character older, without a promotion', (
    tester,
  ) async {
    CharacterLook look() =>
        tester.widget<Character>(find.byType(Character)).motion!.look;
    await startApp(
      tester,
      saved: funded.copyWith(
        elapsedMinutes: 30 * GameConfig.minutesPerYear - 60,
      ),
    );
    expect(look().age, 47);
    await tester.pump(const Duration(seconds: 1));
    expect(look().age, 48);
    expect(tester.widget<Character>(find.byType(Character)).cheering, isFalse);
  });

  testWidgets('investments open with skills and can be bought and sold', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: const GameState(
        balance: Money.dollars(1000),
        deposit: Money.zero,
        upgradeLevels: {},
        elapsedMinutes: 0,
        skills: {'etf': 3},
        rngSeed: 5,
      ),
    );
    await _openTab(tester, 'money');
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byKey(const Key('game-panel')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('locked-investment-bonds')),
      60,
      scrollable: scrollable,
    );
    expect(find.text('Bonds skill at level 3'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('investment-etf')),
      60,
      scrollable: scrollable,
    );
    await tester.tap(find.byKey(const Key('investment-etf')));
    await tester.pumpAndSettle();
    await _sheetScrollTo(tester, 'invest-share');
    await tester.tap(find.byKey(const Key('invest-share')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$900.00');
    // $100 less the 0.1% fee.
    expect(find.text(r'$99.90'), findsWidgets);

    await _sheetScrollTo(tester, 'sell-all');
    await tester.tap(find.byKey(const Key('sell-all')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$999.81');
  });

  testWidgets('tapping a row shows its description, with a Buy button', (
    tester,
  ) async {
    await startApp(tester, saved: funded);
    await tester.tap(find.byKey(const Key('upgrade-course')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('details')), findsOneWidget);
    expect(find.text('Learn a new skill in the evenings.'), findsOneWidget);
    expect(find.text('Counts toward your next promotion.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('details-buy')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$85.00');

    // A tap outside closes it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('details')), findsNothing);
  });

  testWidgets('a locked investment shows how to open it and its market', (
    tester,
  ) async {
    await startApp(tester);
    await _openTab(tester, 'money');
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    final etf = find.byKey(const Key('locked-investment-etf'));
    await tester.scrollUntilVisible(
      etf,
      60,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('game-panel')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(etf);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('investment-locked-note')), findsOneWidget);
    expect(find.byKey(const Key('investment-chart')), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('invest-all')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('interest earned while away is shown on return', (tester) async {
    await startApp(
      tester,
      saved: GameState(
        balance: Money.zero,
        deposit: const Money.dollars(100000),
        elapsedMinutes: 600,
        lastSeenMs: DateTime.now()
            .subtract(const Duration(minutes: 30))
            .millisecondsSinceEpoch,
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('away-message')), findsOneWidget);
    expect(find.text('While you were away'), findsOneWidget);
    await tester.tap(find.text('Nice!'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('away-message')), findsNothing);
  });

  testWidgets('a long break is welcomed back with the next goals', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: GameState(
        balance: Money.zero,
        deposit: Money.zero,
        elapsedMinutes: 600,
        stats: const GameStats(workEarned: Money.dollars(900)),
        visit: const Visit(earnedBefore: Money.dollars(40)),
        lastSeenMs: DateTime.now()
            .subtract(const Duration(hours: 9))
            .millisecondsSinceEpoch,
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('welcome-back')), findsOneWidget);
    expect(find.text('While you were away'), findsNothing);
    expect(find.text(r'Earned $860'), findsOneWidget);
    expect(find.text('Bank interest'), findsNothing);
    expect(find.text('Become Junior'), findsOneWidget);
    expect(find.text(r'$0 of $500 a day'), findsOneWidget);
    await tester.tap(find.text("Let's go"));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('welcome-back')), findsNothing);
  });

  testWidgets('the outfit follows the career role', (tester) async {
    await startApp(tester);
    expect(tester.widget<Character>(find.byType(Character)).role, 'Trainee');
  });

  for (final (role, shown) in [
    (0, true),
    (1, true),
    (2, false),
    (3, false),
    (6, false),
  ]) {
    final name = careerLadder[role].name;
    testWidgets('$name ${shown ? 'sees' : 'does not see'} the tap hint', (
      tester,
    ) async {
      await startApp(tester, saved: atRole(funded, role));
      expect(_text(tester, 'career-title'), startsWith(name));
      expect(
        find.text('Tap anywhere to work'),
        shown ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('the tabs switch the panel, and the main area stays', (
    tester,
  ) async {
    await startApp(tester);
    for (final (key, title, sections) in [
      ('skills', 'Learn skills', 0),
      ('money', null, 2),
      ('life', null, 3),
      ('store', 'Perks', 0),
      ('profile', null, 2),
      ('work', null, 3),
    ]) {
      await _openTab(tester, key);
      if (title != null) expect(_text(tester, 'panel-title'), title);
      for (var i = 0; i < sections; i++) {
        await tester.tap(find.byKey(Key('section-$i')));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(find.byKey(Key('section-$sections')), findsNothing);
      expect(find.byKey(const Key('balance')), findsOneWidget);
      expect(find.byType(Character), findsOneWidget);
    }
  });

  testWidgets('a boost that helps less each time shows what the next one '
      'gives', (tester) async {
    await startApp(
      tester,
      saved: const GameState(
        balance: Money.dollars(9000),
        deposit: Money.zero,
        elapsedMinutes: 0,
        life: LifeState(energy: 0, happiness: 50 * lifePoint),
      ),
    );
    await _openTab(tester, 'life', 0);
    for (final (id, metric, gains) in [
      ('coffee', 'energy', ['+20', '+12', '+6']),
      ('sweets', 'happiness', ['+0.30', '+0.15', '+0.05']),
    ]) {
      final row = find.byKey(Key('booster-$id'));
      await tester.ensureVisible(row);
      await tester.pump();
      for (final (i, gain) in gains.indexed) {
        // Short for the eye, in words for screen readers.
        expect(
          tester.widget<PanelRow>(row).subtitle,
          startsWith('$gain $metric'),
        );
        expect(
          find.descendant(of: row, matching: find.text(gain)),
          findsOneWidget,
          reason: '$id number ${i + 1}',
        );
        await tester.tap(find.byKey(Key('boost-$id')));
        await tester.pump();
      }
    }
  });

  testWidgets('the open tab moves to its next section, and each tab '
      'remembers the one it was left on', (tester) async {
    await startApp(
      tester,
      engine: const GameEngine(GameConfig(events: [], places: [])),
      saved: funded,
    );
    Future<void> tap(String tab, int open) async {
      await tester.tap(find.byKey(Key('tab-$tab')));
      await tester.pump();
      final panel = tester.widget<KeyedSubtree>(
        find.byKey(const Key('panel-content')),
      );
      expect((panel.child.key! as ValueKey).value, (
        PanelTab.values.byName(tab),
        open,
      ));
    }

    await tap('work', 1);
    await tap('work', 2);
    await tap('work', 0);
    await tap('work', 1);
    // Another tab opens on its own section, and Work is where it was left.
    await tap('life', 0);
    await tap('life', 1);
    await tap('work', 1);
    await tap('life', 1);
    // A tab with one list stays as it is, and so does a locked one.
    for (final tab in ['skills', 'money']) {
      await tap(tab, 0);
      await tap(tab, 0);
    }
  });

  testWidgets('headphones and Wi-Fi are badges that count as work', (
    tester,
  ) async {
    await startApp(tester, saved: funded.copyWith(items: {'internet'}));
    expect(find.byKey(const Key('tool-badge-headphones')), findsNothing);
    final before = _text(tester, 'balance');
    await tester.tapAt(
      tester.getCenter(find.byKey(const Key('tool-badge-internet'))),
    );
    await tester.pump();
    expect(_text(tester, 'balance'), isNot(before));
  });

  testWidgets('the player can start the talk about a child', (tester) async {
    const engine = GameEngine();
    final life = engine.newGame();
    await startApp(
      tester,
      engine: engine,
      saved: life.copyWith(
        elapsedMinutes: engine.minutesToAge(life, 28),
        story: life.story.copyWith(
          flags: {partnerFlag},
          place: 'city',
          nextEventMinute: 1 << 40,
        ),
      ),
    );
    await _openTab(tester, 'life', 1);
    await tester.ensureVisible(find.byKey(const Key('have-child')));
    await tester.tap(find.byKey(const Key('have-child')));
    await tester.pumpAndSettle();
    expect(find.text('Room for one more?'), findsWidgets);
    await tester.tap(find.byKey(const Key('event-choice-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('event-done')));
    await tester.pumpAndSettle();
    // The newborn gets a name, and a row of its own.
    await tester.enterText(find.byKey(const Key('child-name')), 'Ada');
    await tester.pump();
    await tester.tap(find.byKey(const Key('name-child-done')));
    await tester.pumpAndSettle();
    expect(find.text('Close to you'), findsOneWidget);
    expect(find.text('When Ada is a year old'), findsOneWidget);
    // Another one takes at least a year.
    final row = find.byKey(const Key('have-child'));
    expect(tester.widget<FilledButton>(row).onPressed, isNull);
  });

  testWidgets('the day counts on for the whole life', (tester) async {
    const engine = GameEngine();
    final life = engine.newGame();
    await startApp(
      tester,
      engine: engine,
      saved: life.copyWith(
        elapsedMinutes: 2430 * GameConfig.minutesPerDay,
        story: life.story.copyWith(nextEventMinute: 1 << 40),
      ),
    );
    expect(find.textContaining('· Day 2,431'), findsOneWidget);
  });

  testWidgets('hurting one child shows what the others feel', (tester) async {
    const engine = GameEngine();
    final life = engine.newGame();
    final now = engine.minutesToAge(life, 40);
    await startApp(
      tester,
      engine: engine,
      saved: life.copyWith(
        elapsedMinutes: now,
        story: life.story.copyWith(
          flags: {partnerFlag, kidsFlag},
          place: 'city',
          children: [
            Child(
              name: 'Ada',
              isGirl: true,
              born: engine.minutesToAge(life, 28),
            ),
            Child(
              name: 'Finn',
              isGirl: false,
              born: engine.minutesToAge(life, 31),
            ),
          ],
          pendingEvent: 'hospital_call',
          eventChild: 1,
          nextEventMinute: now,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('life-event')));
    await tester.pumpAndSettle();
    expect(find.textContaining("Finn's appendix"), findsOneWidget);
    await tester.tap(find.byKey(const Key('event-choice-0')));
    await tester.pumpAndSettle();
    expect(find.text('Deeply hurt'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Kids talk to each other.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('event-done')));
    await tester.pumpAndSettle();
    await _openTab(tester, 'life', 1);
    expect(find.text('Resents you'), findsNWidgets(2));
  });

  testWidgets('the panel expands and collapses', (tester) async {
    await startApp(tester);
    final panel = find.byKey(const Key('game-panel'));
    final collapsed = tester.getSize(panel).height;

    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).height, greaterThan(collapsed * 1.5));

    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).height, collapsed);
  });

  testWidgets('a gig pays once, then waits a week', (tester) async {
    await startApp(tester);
    await _openTab(tester, 'work', 1);
    await tester.pump();

    expect(find.byKey(const Key('gig-range')), findsOneWidget);
    await tester.tap(find.byKey(const Key('do-gig')));
    await tester.pump();

    expect(_text(tester, 'balance'), r'$40.00');
    expect(find.byKey(const Key('gig-range')), findsNothing);
    expect(find.text('Next gig in 7 days'), findsOneWidget);
    expect(
      tester.widget<PriceButton>(find.byKey(const Key('do-gig'))).onPressed,
      isNull,
    );
  });

  testWidgets('a buy button without enough money works like a tap', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    await startApp(
      tester,
      sounds: sounds,
      saved: const GameState(
        balance: Money.zero,
        deposit: Money.zero,
        elapsedMinutes: 0,
        upgradeLevels: {},
      ),
    );

    await tester.tap(find.byKey(const Key('buy-microjob')));
    await tester.pumpAndSettle();

    expect(_text(tester, 'balance'), r'$0.10');
    expect(sounds.taps, 1);
    expect(find.byKey(const Key('details-close')), findsNothing);
  });

  testWidgets('a gig offer can be skipped for a new one next week', (
    tester,
  ) async {
    await startApp(tester);
    await _openTab(tester, 'work', 1);
    await tester.pump();

    await tester.tap(find.byKey(const Key('skip-gig')));
    await tester.pump();

    expect(_text(tester, 'balance'), r'$10.00');
    expect(find.text('Next gig in 7 days'), findsOneWidget);
    expect(find.byKey(const Key('skip-gig')), findsNothing);
  });

  testWidgets('options can be bought and sold before they expire', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: const GameState(
        balance: Money.dollars(1000),
        deposit: Money.zero,
        upgradeLevels: {},
        elapsedMinutes: 0,
        skills: {'options': 10},
        rngSeed: 5,
      ),
    );
    await _openTab(tester, 'money');
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byKey(const Key('game-panel')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('investment-options')),
      60,
      scrollable: scrollable,
    );
    await tester.tap(find.byKey(const Key('investment-options')));
    await tester.pumpAndSettle();
    await _sheetScrollTo(tester, 'option-up');
    await tester.tap(find.byKey(const Key('option-up')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$900.00');

    await _sheetScrollTo(tester, 'sell-option-0');
    await tester.tap(find.byKey(const Key('sell-option-0')));
    await tester.pump();
    expect(find.byKey(const Key('sell-option-0')), findsNothing);
    // Sold at once, the contract returns its value less the spread.
    expect(_text(tester, 'balance'), startsWith(r'$99'));
  });

  testWidgets('Money lists investments in the order of Skills', (tester) async {
    await startApp(tester);
    await _openTab(tester, 'money');
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    final names = [
      for (final t in tester.widgetList<Text>(
        find.descendant(
          of: find.byKey(const Key('game-panel')),
          matching: find.byType(Text),
        ),
      ))
        t.data ?? t.textSpan!.toPlainText(),
    ];
    final order = [
      for (final n in [
        'Stocks',
        'Dividend stocks',
        'Bonds',
        'ETF',
        'Options',
        'Crypto',
      ])
        names.indexOf(n),
    ];
    expect(order.every((i) => i >= 0), isTrue, reason: '$names');
    expect([...order]..sort(), order);
  });

  testWidgets('a sheet closes with its X button', (tester) async {
    await startApp(tester);
    await _openBank(tester);
    expect(find.byKey(const Key('sheet-handle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sheet-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sheet-handle')), findsNothing);
  });

  testWidgets('a one-time item is bought once and raises tap income', (
    tester,
  ) async {
    await startApp(tester, saved: funded);
    await _openTab(tester, 'work', 2);
    await tester.pump();

    await tester.tap(find.byKey(const Key('buy-item-chair')));
    await tester.pump();
    // The first one-time item is an achievement too.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.text('Awesome!'));
    await tester.pump();

    expect(_text(tester, 'balance'), r'$40.00');
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    expect(find.text('Owned'), findsOneWidget);
    expect(find.text(r'$0.11'), findsOneWidget);
  });

  testWidgets('reaching an achievement shows a window with a sound', (
    tester,
  ) async {
    final sounds = _CountingSounds();
    await startApp(
      tester,
      sounds: sounds,
      saved: const GameState(
        balance: Money.dollars(10),
        deposit: Money.zero,
        elapsedMinutes: 0,
        stats: GameStats(taps: 900),
      ),
    );

    await work(tester, 100);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('achievement-window')), findsOneWidget);
    expect(find.text('Hard worker'), findsOneWidget);
    expect(sounds.achievements, 1);

    // Tapping around the window keeps working, once energy came back.
    await tester.pump(const Duration(seconds: 1));
    final field = tester.getRect(find.byKey(const Key('tap-field')));
    await tester.tapAt(field.bottomLeft + const Offset(20, -30));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$20.10');
    expect(find.byKey(const Key('achievement-window')), findsOneWidget);

    // It stays until the player closes it.
    await tester.pump(const Duration(seconds: 30));
    expect(find.byKey(const Key('achievement-window')), findsOneWidget);
    await tester.tap(find.text('Awesome!'));
    await tester.pump();
    expect(find.byKey(const Key('achievement-window')), findsNothing);

    // The window said it all: no bubble and no mark after it. In the list
    // the new one lights up.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(NewsBubble), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('tab-profile')),
        matching: find.byType(NewsMark),
      ),
      findsNothing,
    );
    await _openTab(tester, 'profile', 1);
    await tester.pump();
    expect(
      tester.widget<Spotlight>(find.byType(Spotlight).first).color,
      isNotNull,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('achievement-count')),
        matching: find.textContaining('1 of '),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a bubble says a gig is ready and leads to it', (tester) async {
    const engine = GameEngine(GameConfig(events: [], places: []));
    final gig = engine.config.gigCooldownDays * GameConfig.minutesPerDay;
    await startApp(
      tester,
      engine: engine,
      saved: funded.copyWith(
        elapsedMinutes: gig - 60,
        lastGigMinute: 0,
        // Nothing else may come up.
        achievements: {for (final a in engine.achievements) a.id},
      ),
    );
    await _openTab(tester, 'life', 1);
    final bubble = find.byKey(const Key('bubble-gig'));
    expect(bubble, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining(r'Gig: +$'), findsOneWidget);

    await tester.tap(bubble);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('do-gig')), findsOneWidget);
    expect(bubble, findsNothing);
    final light = tester.widget<Spotlight>(
      find.ancestor(
        of: find.byKey(const Key('gig')),
        matching: find.byType(Spotlight),
      ),
    );
    expect(light.color, News.gig.colors.first);

    // Coming back later, it is an ordinary row again.
    await _openTab(tester, 'life');
    await _openTab(tester, 'work', 1);
    expect(
      tester.widget<Spotlight>(find.byType(Spotlight).first).color,
      isNull,
    );
  });

  testWidgets('a bubble nobody taps leaves only the mark', (tester) async {
    const engine = GameEngine(GameConfig(events: [], places: []));
    await startApp(
      tester,
      engine: engine,
      saved: funded.copyWith(
        elapsedMinutes:
            engine.config.gigCooldownDays * GameConfig.minutesPerDay - 60,
        lastGigMinute: 0,
        achievements: {for (final a in engine.achievements) a.id},
      ),
    );
    await _openTab(tester, 'life');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('bubble-gig')), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('bubble-gig')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('tab-work')),
        matching: find.byType(NewsMark),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the player hears it when retiring becomes possible', (
    tester,
  ) async {
    const engine = GameEngine(GameConfig(events: [], places: []));
    final life = engine.newGame();
    await startApp(
      tester,
      engine: engine,
      saved: life.copyWith(
        balance: const Money.dollars(1000000),
        elapsedMinutes: engine.minutesToAge(life, 65) - 60,
        wealthMilestones: engine.config.wealthMilestones.length,
      ),
    );
    expect(find.byKey(const Key('retire-notice')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('retire-notice')), findsOneWidget);
    await _openTab(tester, 'money');
    expect(find.byKey(const Key('retire')), findsOneWidget);
  });

  testWidgets('the profile counts taps', (tester) async {
    await startApp(tester);
    await work(tester, 3);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pump();

    final row = find.byKey(const Key('stat-taps'));
    await tester.scrollUntilVisible(
      row,
      60,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('game-panel')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.descendant(of: row, matching: find.text('3')), findsOneWidget);
  });

  testWidgets('a tap on the stats in Profile is work, buttons and scrolling '
      'are not', (tester) async {
    await startApp(tester);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pumpAndSettle();
    final game = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('game-panel'))),
    );
    int taps() => game.read(gameControllerProvider).stats.taps;

    final worth = find.text('Net worth');
    // Two fingers at once are two taps.
    final one = await tester.startGesture(tester.getCenter(worth), pointer: 7);
    final two = await tester.startGesture(
      tester.getCenter(worth) + const Offset(40, 10),
      pointer: 8,
    );
    await one.up();
    await two.up();
    await tester.pump();
    expect(taps(), 2);

    await tester.drag(worth, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(taps(), 2);
    await tester.drag(find.text('Net worth'), const Offset(0, 90));
    await tester.pumpAndSettle();
    expect(taps(), 2);

    await tester.tap(find.byKey(const Key('scenario')));
    await tester.pumpAndSettle();
    expect(find.byType(DetailsCard), findsOneWidget);
    expect(taps(), 2);
  });

  testWidgets('a web build without a store hides what does not work there', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await startApp(tester, web: true, store: false);
    expect(find.byKey(const Key('tab-store')), findsNothing);
    await tester.tap(find.byKey(const Key('tab-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('setting-sound')), findsOneWidget);
    expect(find.byKey(const Key('setting-vibration')), findsNothing);
    expect(find.byKey(const Key('setting-ad-privacy')), findsNothing);
    expect(find.byKey(const Key('setting-restore')), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a wide window shows a phone-shaped game', (tester) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late Size inside;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => PhoneFrame(child: child!),
        home: Builder(
          builder: (context) {
            inside = MediaQuery.sizeOf(context);
            return const SizedBox.expand(key: Key('game'));
          },
        ),
      ),
    );
    expect(inside, const Size(480, 960));
    expect(tester.getRect(find.byKey(const Key('game'))).center.dx, 800);
  });

  testWidgets('without a store, products cannot be bought', (tester) async {
    await startApp(tester);
    await tester.tap(find.byKey(const Key('tab-store')));
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('store-status')), findsOneWidget);
    expect(
      tester
          .widget<PriceButton>(find.byKey(const Key('store-golden_briefcase')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('rewards stay disabled without an ad network', (tester) async {
    await startApp(tester);
    await tester.tap(find.byKey(const Key('tab-store')));
    await tester.pumpAndSettle();

    expect(find.text('Coming soon'), findsNWidgets(2));
    expect(find.byKey(const Key('ad-privacy')), findsNothing);
    for (final id in ['in_the_zone', 'lucky_coin']) {
      final button = find.byKey(Key('ad-$id'));
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
    }
  });

  testWidgets('watching an ad puts you in the zone, then it cools down', (
    tester,
  ) async {
    final ads = _FakeAds();
    await startApp(tester, ads: ads);
    await tester.tap(find.byKey(const Key('tab-store')));
    await tester.pump();

    expect(find.text('Watch ad'), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('ad-in_the_zone')));
    await tester.pump();
    expect(ads.shown, 1);
    expect(find.text('On · 30s'), findsOneWidget);

    await _openTab(tester, 'work');
    await tester.pump();
    await work(tester);
    expect(_text(tester, 'balance'), r'$10.20');

    // After 30 seconds the zone ends; the ad is ready again 5 minutes
    // after watching.
    final game = ProviderScope.containerOf(
      tester.element(find.byType(Character)),
    ).read(gameControllerProvider.notifier);
    for (var i = 0; i < 30; i++) {
      game.tick();
    }
    await tester.tap(find.byKey(const Key('tab-store')));
    await tester.pump();
    expect(find.text('4:30'), findsOneWidget);
  });

  testWidgets('the Lucky coin pays only for an ad watched to the end', (
    tester,
  ) async {
    final ads = _FakeAds()..watchToTheEnd = false;
    await startApp(tester, ads: ads);
    await tester.tap(find.byKey(const Key('tab-store')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('ad-lucky_coin')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$10.00');
    expect(find.byKey(const Key('ads-message')), findsOneWidget);

    ads.watchToTheEnd = true;
    await tester.tap(find.byKey(const Key('ad-lucky_coin')));
    await tester.pump();
    expect(_text(tester, 'balance'), r'$60.00');
  });

  testWidgets('store items show their flavor text', (tester) async {
    await startApp(tester);
    await tester.tap(find.byKey(const Key('tab-store')));
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ads-status')), findsOneWidget);
    expect(find.text('I love nepotism.'), findsOneWidget);
  });

  testWidgets('an achievement shows its progress and opens for details', (
    tester,
  ) async {
    await startApp(tester);
    await work(tester, 3);
    await _openTab(tester, 'profile', 1);
    await tester.pump();

    expect(find.text('3 / 1,000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('achievement-taps_1000')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('achievement-details')), findsOneWidget);
    expect(find.text('Tap 1,000 times.'), findsOneWidget);

    // Tapping outside closes it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('achievement-details')), findsNothing);
  });

  testWidgets('buying plays the purchase sound', (tester) async {
    final sounds = _CountingSounds();
    await startApp(tester, saved: funded, sounds: sounds);

    await tester.tap(find.byKey(const Key('buy-microjob')));
    await tester.pump();
    expect(sounds.purchases, 1);

    await _openTab(tester, 'work', 2);
    await tester.pump();
    await tester.tap(find.byKey(const Key('buy-item-chair')));
    await tester.pump();
    expect(sounds.purchases, 2);
  });

  testWidgets('fits a small 320 x 568 phone without overflow', (tester) async {
    await startApp(tester, size: const Size(640, 1136));

    expect(tester.takeException(), isNull);
  });

  testWidgets('the Life tab switches how you live and what it costs', (
    tester,
  ) async {
    await startApp(tester, saved: funded.copyWith(elapsedMinutes: 8 * 24 * 60));
    expect(find.byKey(const Key('bar-energy')), findsOneWidget);
    expect(find.byKey(const Key('bar-health')), findsOneWidget);
    await _openTab(tester, 'life', 1);
    await tester.pump();
    await tester.tap(find.byKey(const Key('panel-expand')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('choose-studio')),
      60,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('game-panel')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.byKey(const Key('life-studio')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('choose-studio')));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const Key('life-studio')),
        matching: find.text('Yours'),
      ),
      findsOneWidget,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LifeTab)),
    );
    final engine = container.read(gameEngineProvider);
    final state = container.read(gameControllerProvider);
    expect(engine.regularSpendingPerDay(state).cents, closeTo(7100, 30));
  });

  testWidgets('with no energy a tap still pays half', (tester) async {
    await startApp(
      tester,
      saved: funded.copyWith(life: const LifeState(energy: 0)),
    );
    await work(tester, 2);
    expect(_text(tester, 'balance'), r'$100.10');
  });

  testWidgets('when health runs out, the life ends and a new one starts', (
    tester,
  ) async {
    await startApp(
      tester,
      saved: funded.copyWith(
        elapsedMinutes: 23 * 60,
        life: const LifeState(health: 10),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('game-over')), findsOneWidget);
    expect(find.text('Your life has ended'), findsOneWidget);

    // Swiping shows every stat, section by section.
    expect(_text(tester, 'game-over-page'), 'Summary');
    await tester.drag(
      find.byKey(const Key('game-over-pages')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    expect(_text(tester, 'game-over-page'), 'Experience from this life');
    await tester.drag(
      find.byKey(const Key('game-over-pages')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    expect(_text(tester, 'game-over-page'), 'Wealth');

    await tester.tap(find.byKey(const Key('new-life')));
    await tester.pump();
    expect(find.byKey(const Key('game-over')), findsNothing);
    expect(_text(tester, 'balance'), r'$10.00');
    expect(find.textContaining('Age 18 · Day 1'), findsOneWidget);
  });
}
