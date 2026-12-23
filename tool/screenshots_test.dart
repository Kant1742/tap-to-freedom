// Draws the README screenshots from the real game screens. Run:
//   flutter test tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tap_to_freedom/app/app.dart';
import 'package:tap_to_freedom/application/game_controller.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/story_state.dart';
import 'package:tap_to_freedom/domain/venture.dart';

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

/// A life at [role], as a player could have it.
GameState _life(
  int role, {
  required int age,
  required int dollars,
  int day = 120,
  int extraUpgrades = 0,
  int happiness = 74,
  int health = 88,
  Set<String> items = const {},
  Map<String, String> choices = const {},
  Set<String> boosters = const {},
  StoryState story = const StoryState(),
}) {
  final state = _engine.newGame().copyWith(
    balance: Money.dollars(dollars),
    elapsedMinutes:
        (age - 18) * GameConfig.minutesPerYear + day * GameConfig.minutesPerDay,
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
    story: story.copyWith(nextEventMinute: 1 << 40),
  );
  return _engine.withNewAchievements(_engine.withWealthMilestones(state));
}

void main() {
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

  void shot(String name, GameState state, List<String> taps) {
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
              initialGameProvider.overrideWithValue(state),
              welcomeEnabledProvider.overrideWithValue(false),
            ],
            child: const TapToFreedomApp(),
          ),
        ),
      );
      await tester.pump();
      for (final key in taps) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      final screen = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('shot')),
      );
      await tester.runAsync(() async {
        final image = await screen.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('docs/screenshots/$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      await tester.pumpWidget(const SizedBox());
      debugDisableShadows = true;
    });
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
          untilMinute:
              GameConfig.minutesPerYear + 171 * GameConfig.minutesPerDay,
        ),
      ),
    ),
    ['tab-oneTime'],
  );
  shot(
    '3-event',
    _life(
      3,
      age: 22,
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
      age: 29,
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
    ['tab-life'],
  );
  shot(
    '5-businesses',
    _life(
      5,
      age: 36,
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
    ['tab-passive'],
  );
  shot(
    '6-executive',
    _life(
      6,
      age: 52,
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
            if (v.cost < const Money.dollars(20000000)) v.id,
        },
        flags: const {'partner', 'kids'},
      ),
    ),
    ['tab-passive'],
  );
}
