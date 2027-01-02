// Draws the README screenshots from the real game screens, and the screens
// that tool/store_listing/compose.js turns into Google Play images. Run:
//   flutter test tool/screenshots_test.dart
// The Google Play screens in Russian, and only those:
//   flutter test --dart-define=LANGUAGE=ru tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tap_to_freedom/app/app.dart';
import 'package:tap_to_freedom/application/game_controller.dart';
import 'package:tap_to_freedom/application/settings.dart';
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/child.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';
import 'package:tap_to_freedom/domain/place.dart';
import 'package:tap_to_freedom/domain/place_rules.dart';
import 'package:tap_to_freedom/domain/story_state.dart';
import 'package:tap_to_freedom/domain/venture.dart';
import 'package:tap_to_freedom/features/play/widgets/character.dart';
import 'package:tap_to_freedom/features/play/widgets/work_area.dart';
import 'package:tap_to_freedom/l10n/tr.dart';

import '../test/support/simulated_player.dart';

const _language = String.fromEnvironment('LANGUAGE', defaultValue: 'en');
const _raw = _language == 'en'
    ? 'build/store_listing/raw'
    : 'build/store_listing/raw-$_language';

const _engine = GameEngine();
const _tools = {'chair', 'laptop', 'headphones', 'internet'};
const _team = [
  'assistant',
  'specialist',
  'manager',
  'sales_lead',
  'director',
  'successor',
];

const _best = {
  'housing': 'house',
  'food': 'chef',
  'healthCare': 'premium_clinic',
  'holidays': 'world_tour',
};

/// A life at [role], as a player could have it.
GameState _life(
  int role, {
  required int age,
  required int dollars,
  int day = 5,
  int extraUpgrades = 0,
  int happiness = 74,
  int health = 88,
  Set<String> items = const {},
  Map<String, String> choices = const {},
  Set<String> boosters = const {},
  StoryState story = const StoryState(),
}) {
  final fresh = _engine.newGame();
  final state = fresh.copyWith(
    balance: Money.dollars(dollars),
    elapsedMinutes:
        _engine.minutesToAge(fresh, age) + day * GameConfig.minutesPerDay,
    items: items,
    upgradeLevels: {
      for (final u in _engine.config.upgrades)
        if (u.unlockRoleIndex < role)
          u.id: u.maxLevel!
        else if (u.unlockRoleIndex == role)
          u.id: extraUpgrades,
    },
    life: LifeState(
      energy: 83 * lifePoint,
      happiness: happiness * lifePoint,
      health: health * lifePoint,
      choices: choices,
      upgrades: boosters,
    ),
    // Far away, so no event comes up by chance.
    story: story.copyWith(
      nextEventMinute: 1 << 40,
      children: [
        if (story.children.isEmpty && story.flags.contains(kidsFlag)) ...[
          Child(
            name: appLanguage == AppLanguage.russian ? 'Маша' : 'Mia',
            isGirl: true,
            born: _engine.minutesToAge(fresh, 24),
          ),
          Child(
            name: appLanguage == AppLanguage.russian ? 'Лёва' : 'Leo',
            isGirl: false,
            born: _engine.minutesToAge(fresh, 27),
          ),
        ] else
          ...story.children,
      ],
      lastWorkMinute:
          _engine.minutesToAge(fresh, age) + day * GameConfig.minutesPerDay,
    ),
  );
  return _engine.withNewAchievements(_engine.withWealthMilestones(state));
}

/// A life played fast by the simulated player, for pictures of the rich years.
class _FastLife {
  final _player = SimulatedPlayer(tapsPerSecond: 5, place: cityPlaceId);

  /// Plays on until [reached], and returns the game then with all
  /// investments sold, so the money is in cash.
  GameState at(bool Function(GameEngine, GameState) reached) {
    final engine = _player.engine;
    while (!reached(engine, _player.state)) {
      if (_player.state.isOver) throw StateError('The life ended too early.');
      _player.playUntil((_player.seconds + 10) / 3600);
      if (engine.ageYears(_player.state) >= 26 &&
          _player.state.story.children.isEmpty &&
          engine.canAskForChild(_player.state)) {
        _player.state = engine.askForChild(_player.state);
      }
    }
    var state = _player.state;
    for (final (i, child) in state.story.children.indexed) {
      state = engine.nameChild(state, i, child.name);
    }
    for (final id in state.holdings.keys.toList()) {
      state = engine.sell(state, id, 100);
    }
    if (state.deposit > Money.zero) {
      state = engine.withdrawFromBank(state, state.deposit);
    }
    debugPrint(
      '${engine.ageYears(state)} years, ${engine.career(state).title}, '
      '${(_player.minute / 60).toStringAsFixed(1)} h: cash '
      '${state.balance.format()}, net worth ${engine.netWorth(state).format()}',
    );
    return engine.withNewAchievements(
      state.copyWith(
        // Rested, as after a few hours without a tap.
        life: state.life.copyWith(energy: engine.maxEnergy(state)),
        // No event comes up by chance.
        story: state.story.copyWith(
          pendingEvent: null,
          nextEventMinute: 1 << 40,
        ),
      ),
    );
  }
}

Future<void> _save(
  RenderRepaintBoundary drawing,
  double sharpness,
  String path,
) async {
  final image = await drawing.toImage(pixelRatio: sharpness);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  appLanguage = AppLanguage.of(_language)!;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final sdk = Platform.environment['FLUTTER_ROOT'];
    for (final (family, path) in [
      ('Nunito', 'assets/fonts/Nunito.ttf'),
      (
        'MaterialIcons',
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      final bytes = File(path).readAsBytesSync().buffer.asByteData();
      await (FontLoader(family)..addFont(Future.value(bytes))).load();
    }
  });

  /// Opens the game at [state], taps [taps], scrolls the panel to [scrollTo]
  /// (and opens it when [open]),
  /// works [work] times, and saves the screen in [folder].
  void shot(
    String name,
    GameState state,
    List<String> taps, {
    String folder = 'docs/screenshots',
    double sharpness = 2,
    String? scrollTo,
    bool open = false,
    int work = 0,
    bool choosing = false,
    bool scrollEnd = false,
  }) {
    if (_language != 'en' && folder != _raw) return;
    testWidgets(name, (tester) async {
      debugDisableShadows = false;
      tester.view
        ..physicalSize = const Size(780, 1688)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('shot'),
          child: ProviderScope(
            overrides: [
              initialGameProvider.overrideWithValue(
                // For the README, the choice of where to live is made.
                folder == 'docs/screenshots' && _engine.canChoosePlace(state)
                    ? state.copyWith(
                        story: state.story.copyWith(scenario: null),
                      )
                    : state,
              ),
              welcomeEnabledProvider.overrideWithValue(choosing),
              idleMotionProvider.overrideWithValue(false),
              phoneLanguageProvider.overrideWithValue(appLanguage),
            ],
            child: const TapToFreedomApp(),
          ),
        ),
      );
      await tester.pump();
      for (final key in taps) {
        if (choosing) {
          await tester.scrollUntilVisible(
            find.byKey(Key(key)),
            200,
            scrollable: find.descendant(
              of: find.byKey(const Key('scenario-picker')),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.ensureVisible(find.byKey(Key(key)));
          await tester.pump();
        }
        await tester.tap(find.byKey(Key(key)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      if (scrollEnd) {
        await tester.drag(
          find.byKey(const Key('scenario-picker')),
          const Offset(0, -3000),
        );
        await tester.pump(const Duration(seconds: 1));
      }
      if (choosing && taps.isNotEmpty) {
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
      }
      if (scrollTo != null) {
        await tester.scrollUntilVisible(
          find.byKey(Key(scrollTo)),
          80,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('game-panel')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pump(const Duration(milliseconds: 500));
        if (open) {
          await tester.tap(find.byKey(Key(scrollTo)));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        }
      }
      for (var i = 0; i < work; i++) {
        await tester.tapAt(Offset(120.0 + 75 * i, 330.0 - 35 * (i % 2)));
        await tester.pump(const Duration(milliseconds: 70));
      }
      final screen = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('shot')),
      );
      await tester.runAsync(() async {
        await _save(screen, sharpness, '$folder/$name.png');
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      debugDisableShadows = true;
    });
  }

  // The choice of scenario, its story, its goal in the Profile tab and the
  // window when it is reached. Not in the README, so not kept in docs.
  const scenarioShots = 'build/scenarios';
  final choosing = _engine.newGame(scenario: null);
  shot('scenario-choice', choosing, [], folder: scenarioShots, choosing: true);
  final levelTwo = choosing.copyWith(
    story: choosing.story.copyWith(goalsReached: {'first_million'}),
  );
  shot(
    'scenario-level-2',
    levelTwo,
    [],
    folder: scenarioShots,
    choosing: true,
    scrollEnd: true,
  );
  shot(
    'scenario-story',
    choosing,
    ['scenario-student_debt'],
    folder: scenarioShots,
    choosing: true,
  );
  final betting = _life(
    4,
    age: 30,
    dollars: 412000,
    extraUpgrades: 3,
    items: _tools,
    choices: _best,
    story: const StoryState(scenario: 'first_million'),
  );
  shot('scenario-goal', betting, ['tab-profile'], folder: scenarioShots);
  shot(
    'scenario-reached',
    betting.copyWith(
      balance: const Money.dollars(1000001),
      wealthMilestones: 6,
    ),
    ['tab-profile', 'tab-work'],
    folder: scenarioShots,
    work: 1,
  );
  final hard = choosing.copyWith(
    story: choosing.story.copyWith(goalsReached: {'laid_off'}),
  );
  shot(
    'hard-times',
    hard,
    [],
    folder: scenarioShots,
    choosing: true,
    scrollEnd: true,
  );
  shot(
    'war-story',
    hard,
    ['scenario-war'],
    folder: scenarioShots,
    choosing: true,
  );
  shot(
    'invaded-story',
    hard,
    ['scenario-invaded'],
    folder: scenarioShots,
    choosing: true,
  );
  shot(
    'laid-off-story',
    hard,
    ['scenario-laid_off'],
    folder: scenarioShots,
    choosing: true,
  );
  final war = _engine.newGame(scenario: 'war');
  shot(
    'war-letter',
    war.copyWith(story: war.story.copyWith(pendingEvent: 'deployed')),
    ['life-event'],
    folder: scenarioShots,
  );
  shot(
    'war-end',
    war.copyWith(
      elapsedMinutes: 900 * GameConfig.minutesPerDay,
      story: war.story.copyWith(flags: {...war.story.flags, fallenFlag}),
    ),
    [],
    folder: scenarioShots,
  );
  shot('war-blocked', war.copyWith(skills: {'etf': 3}), [
    'tab-money',
  ], folder: scenarioShots);
  final ready = _life(1, age: 18, day: 80, dollars: 640);
  shot('place-choice', ready, ['place-pill'], folder: scenarioShots);
  for (final place in ['city', 'abroad', 'family']) {
    shot(
      'place-$place',
      ready.copyWith(story: ready.story.copyWith(place: place)),
      [],
      folder: scenarioShots,
    );
  }
  shot('1-trainee', _life(0, age: 18, day: 20, dollars: 164), []);
  shot(
    '2-project',
    _life(
      2,
      age: 19,
      dollars: 4860,
      extraUpgrades: 2,
      items: {'chair', 'laptop'},
      story: const StoryState(
        ventures: {'assistant'},
        project: Project(
          size: ProjectSize.medium,
          roleIndex: 2,
          workLeft: 7400,
          pay: Money.dollars(2870),
          untilMinute: 156 * GameConfig.minutesPerDay,
        ),
      ),
    ),
    ['tab-work', 'section-1'],
  );
  shot(
    '3-event',
    _life(
      3,
      age: 26,
      dollars: 38400,
      extraUpgrades: 4,
      items: {'chair', 'laptop', 'headphones'},
      story: StoryState(ventures: {..._team.take(3)}, pendingEvent: 'meet'),
    ),
    ['life-event'],
  );
  shot(
    '4-family',
    _life(
      4,
      age: 33,
      dollars: 126000,
      extraUpgrades: 5,
      items: _tools,
      choices: {
        'housing': 'flat',
        'food': 'meal_plan',
        'healthCare': 'good_insurance',
        'holidays': 'abroad',
      },
      boosters: {'cat'},
      story: StoryState(
        ventures: {..._team.take(4), 'rental', 'company', 'guitar', 'car'},
        flags: const {'partner', 'kids'},
      ),
    ),
    ['tab-life', 'section-1'],
  );
  shot(
    '5-businesses',
    _life(
      5,
      age: 40,
      dollars: 1240000,
      extraUpgrades: 3,
      items: _tools,
      choices: {
        'housing': 'house',
        'food': 'chef',
        'healthCare': 'premium_clinic',
        'holidays': 'world_tour',
      },
      story: StoryState(
        ventures: {
          ..._team.take(5),
          'rental',
          'course_site',
          'company',
          'product',
          'city',
        },
        flags: const {'partner', 'kids'},
      ),
    ),
    ['tab-money', 'section-1'],
  );
  shot(
    '6-executive',
    _life(
      6,
      age: 50,
      dollars: 48300000,
      extraUpgrades: 9,
      happiness: 96,
      health: 79,
      items: _tools,
      choices: {
        'housing': 'house',
        'food': 'chef',
        'healthCare': 'premium_clinic',
        'holidays': 'world_tour',
      },
      boosters: {'cat'},
      story: StoryState(
        ventures: {
          for (final v in _engine.config.ventures)
            if (v.cost < const Money.dollars(5000000)) v.id,
        },
        flags: const {'partner', 'kids'},
      ),
    ),
    ['tab-money'],
  );

  // The screens for Google Play, sharper and without a frame.
  void storeShot(
    String name,
    GameState state,
    List<String> taps, {
    String? scrollTo,
    bool open = false,
    int work = 0,
    bool choosing = false,
    bool scrollEnd = false,
  }) => shot(
    name,
    // Without a chosen scenario the game does not ask where to live, which
    // would be on every picture.
    !choosing && _engine.canChoosePlace(state)
        ? state.copyWith(story: state.story.copyWith(scenario: null))
        : state,
    taps,
    folder: _raw,
    sharpness: 3,
    scrollTo: scrollTo,
    open: open,
    work: work,
    choosing: choosing,
    scrollEnd: scrollEnd,
  );

  // The rich years are one real life, so every number on those pictures can
  // be reached: a fast player with 5 taps a second, a wife and a child.
  final fast = _FastLife();
  final family = fast.at((e, s) => e.ageYears(s) >= 37);
  final father = fast.at((e, s) => e.ageYears(s) >= 40);
  // Rich enough for a bank, and about to buy one.
  final buyer = fast.at(
    (e, s) => s.story.ventures.contains('car_brand') && e.roleIndex(s) == 6,
  );
  final winner = fast.at((e, s) => e.ageYears(s) >= 50);

  storeShot('start', _life(0, age: 18, day: 20, dollars: 164), [], work: 3);
  storeShot('executive', buyer, []);
  storeShot('winner', winner, []);
  // The scenarios, all levels open.
  final lives = choosing.copyWith(
    story: choosing.story.copyWith(goalsReached: {'early_retirement'}),
  );
  storeShot('lives top', lives, [], choosing: true);
  storeShot('lives end', lives, [], choosing: true, scrollEnd: true);
  storeShot(
    'date',
    _life(
      3,
      age: 26,
      dollars: 38400,
      extraUpgrades: 4,
      items: {'chair', 'laptop', 'headphones'},
      story: StoryState(ventures: {..._team.take(3)}, pendingEvent: 'meet'),
    ),
    ['life-event'],
  );
  storeShot(
    'play',
    father.copyWith(story: father.story.copyWith(pendingEvent: 'school_play')),
    ['life-event'],
  );
  storeShot('empire', buyer, ['tab-money', 'section-1', 'panel-expand']);
  storeShot('family', family, ['tab-life', 'section-1']);
  storeShot('free', _engine.retire(winner), []);
  for (final (role, age) in [
    (0, 18),
    (1, 19),
    (2, 20),
    (3, 26),
    (4, 33),
    (5, 40),
    (6, 50),
  ]) {
    storeShot(
      'role $role',
      _life(
        role,
        age: age,
        dollars: 1000,
        extraUpgrades: 2,
        // Their signs look out of place without the rest of the screen.
        items: {..._tools.take(role)}..removeAll(['headphones', 'internet']),
        story: StoryState(ventures: {..._team.take(role)}),
      ),
      [],
    );
  }

  // The character alone, without a background, for the main image.
  void figure(String name, String role, {bool cheering = false}) {
    testWidgets(name, (tester) async {
      tester.view
        ..physicalSize = const Size(100, 100)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('character'),
          child: Directionality(
            textDirection: TextDirection.ltr,
            // With room above, as the hair is a little higher than the size.
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Character(role: role, size: 90, cheering: cheering),
            ),
          ),
        ),
      );
      final drawing = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('character')),
      );
      await tester.runAsync(() async {
        await _save(drawing, 8, '$_raw/$name.png');
        // Large enough for a face that fills the app icon.
        await _save(drawing, 30, '$_raw/large $name.png');
      });
    });
  }

  for (final (i, role) in careerLadder.indexed) {
    figure('character $i', role.name, cheering: i == 6);
  }
  figure('calm executive', careerLadder.last.name);
}
