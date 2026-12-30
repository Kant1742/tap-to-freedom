import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/scenario.dart';
import 'package:tap_to_freedom/domain/scenario_rules.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';
import 'package:tap_to_freedom/domain/venture.dart';

import '../support/career.dart';
import '../support/simulated_player.dart';

void main() {
  const engine = GameEngine();

  GameState atAge(GameState s, int age) =>
      s.copyWith(elapsedMinutes: engine.minutesToAge(s, age));

  test('every scenario starts as it says, with an open goal', () {
    final ids = {for (final s in defaultScenarios) s.id};
    expect(ids, hasLength(defaultScenarios.length));
    expect(defaultScenarios.first.id, classicScenarioId);
    for (final spec in defaultScenarios) {
      final s = engine.newGame(scenario: spec.id);
      expect(engine.ageYears(s), spec.startingAgeYears ?? 18);
      expect(s.balance, spec.startingBalance ?? engine.config.startingBalance);
      expect(engine.roleIndex(s), spec.startingRoleIndex, reason: spec.id);
      expect(s.story.flags, spec.flags);
      expect(engine.withGoalChecked(s), same(s), reason: spec.id);
      expect(spec.stars > 0, spec.hasGoal);
      if (spec.goalVenture case final id?) engine.ventureById(id);
      expect(engine.goalProgress(s).isNotEmpty, spec.hasGoal);
    }
  });

  test('a goal reached in time gives stars and is remembered', () {
    final s = engine.withGoalChecked(
      engine
          .newGame(scenario: 'first_million')
          .copyWith(balance: const Money.dollars(1000000)),
    );
    expect(s.story.goalStatus, GoalStatus.reached);
    expect(engine.goalStars(s), 3);
    expect(engine.withGoalChecked(s), same(s));
    final next = engine.nextLife(
      s.copyWith(story: s.story.copyWith(retired: true)),
      seed: 2,
      scenario: null,
    );
    expect(next.story.scenario, isNull);
    expect(next.story.goalStatus, GoalStatus.open);
    expect(next.story.goalsReached, {'first_million'});
    expect(next.story.legacyStars, greaterThanOrEqualTo(5));
  });

  test('reaching any goal of a level opens the next level', () {
    expect(engine.openLevel({}), 1);
    for (var level = 1; level <= scenarioLevels; level++) {
      final here = defaultScenarios.where((s) => s.level == level);
      expect(here, isNotEmpty);
      for (final spec in here) {
        expect(spec.hasGoal, isTrue, reason: spec.id);
        expect(engine.openLevel({spec.id}), level == 3 ? 3 : level + 1);
      }
    }
    final fresh = engine.newGame(scenario: null);
    expect(engine.isScenarioOpen(fresh, 'classic'), isTrue);
    expect(engine.isScenarioOpen(fresh, 'laid_off'), isFalse);

    final won = engine.withGoalChecked(
      engine
          .newGame(scenario: 'first_million')
          .copyWith(balance: const Money.dollars(1000000)),
    );
    expect(engine.levelJustOpened({}, won.story.goalsReached), 2);
    final next = engine.nextLife(won, seed: 2, scenario: null);
    expect(engine.isScenarioOpen(next, 'laid_off'), isTrue);
    expect(engine.isScenarioOpen(next, 'war'), isFalse);
    // A second goal of the same level opens nothing new.
    expect(
      engine.levelJustOpened({'classic'}, {'classic', 'first_million'}),
      isNull,
    );
    // Neither does the same goal in a later life.
    expect(
      engine.levelJustOpened({'first_million'}, {'first_million'}),
      isNull,
    );
  });

  test('a goal to buy something says which rank opens it', () {
    final spec = defaultScenarios.firstWhere((s) => s.goalVenture != null);
    final v = engine.ventureById(spec.goalVenture!);
    final rank = careerLadder[v.unlockRoleIndex].name;
    final s = engine.newGame(scenario: spec.id);
    expect(engine.goalProgress(s), endsWith(', opens at $rank'));
    final there = s.copyWith(
      upgradeLevels: levelsFor(v.unlockRoleIndex, engine.config.upgrades),
    );
    expect(engine.goalProgress(there), isNot(contains('opens at')));
  });

  test('hard times also block what grows from a blocked business', () {
    final s = engine.newGame(scenario: 'war');
    final blocked = engine.conditionsOf(s).blockedVentures;
    final next = engine.config.ventures.firstWhere(
      (v) => blocked.contains(v.requires) && !blocked.contains(v.id),
    );
    expect(engine.isVentureBlocked(s, next), isTrue);
    final owner = s.copyWith(
      story: s.story.copyWith(ventures: {next.requires!}),
    );
    expect(engine.isVentureBlocked(owner, next), isFalse);
    expect(engine.isVentureBlocked(engine.newGame(), next), isFalse);
  });

  test('investments from the start are not earned on the first day', () {
    final first = engine.newGame(scenario: 'war');
    expect(first.holdings, isNotEmpty);
    final next = engine.nextLife(engine.newGame(), seed: 2, scenario: 'war');
    expect(next.life.dayStartWorthCents, engine.netWorth(next).cents);
  });

  test('a goal is missed on the birthday that limits it', () {
    var s = atAge(engine.newGame(scenario: 'first_million'), 38);
    expect(engine.goalDaysLeft(s), 0);
    s = engine.withGoalChecked(s);
    expect(s.story.goalStatus, GoalStatus.missed);
    expect(s.isOver, isTrue);
    s = engine.withGoalChecked(
      s.copyWith(balance: const Money.dollars(9000000)),
    );
    expect(s.story.goalStatus, GoalStatus.missed);
    expect(engine.goalStars(s), 0);
  });

  test('only days with high happiness count as happy', () {
    var s = engine.newGame(scenario: 'happy_years');
    s = s.copyWith(life: s.life.copyWith(happiness: 95 * lifePoint));
    s = engine.advance(s, GameConfig.minutesPerDay);
    expect(s.story.goalDays, 1);
    s = s.copyWith(life: s.life.copyWith(happiness: 40 * lifePoint));
    s = engine.advance(s, GameConfig.minutesPerDay);
    expect(s.story.goalDays, 1);
  });

  group('hard times', () {
    test('every blocked thing exists, and the flag is there', () {
      final c = engine.config;
      for (final spec in defaultScenarios.where((s) => s.isHard)) {
        final hard = spec.conditions!;
        expect(spec.flags, contains(hard.flag));
        expect(hard.notes, isNotEmpty);
        expect({
          for (final i in c.investments) i.id,
        }, containsAll(hard.blockedInvestments));
        expect({
          for (final o in c.lifeOptions) o.id,
        }, containsAll(hard.blockedLife));
        expect({
          for (final b in c.boosters) b.id,
        }, containsAll(hard.blockedBoosters));
        expect({
          for (final v in c.ventures) v.id,
        }, containsAll(hard.blockedVentures));
        expect({
          for (final e in c.events) e.id,
        }, containsAll(hard.blockedEvents));
        // What is chosen at the start must stay possible.
        for (final category in LifeCategory.values) {
          expect(
            hard.blockedLife,
            isNot(contains(engine.lifeOptions(category).first.id)),
          );
        }
      }
    });

    test('war freezes the ETF, which does not count toward the goal', () {
      final s = engine.newGame(scenario: 'war');
      expect(engine.frozenMoney(s), const Money.dollars(5000));
      expect(engine.usableWorth(s), s.balance);
      expect(
        () => engine.sell(s, 'etf', 100),
        throwsA(isA<GameRuleException>()),
      );
      final skilled = s.copyWith(skills: {'etf': 10, 'bonds': 10});
      const cash = Money.dollars(100);
      expect(engine.canInvest(skilled, 'etf', cash), isFalse);
      expect(engine.canInvest(skilled, 'bonds', cash), isTrue);
      expect(engine.projectSizes(s), isNot(contains(ProjectSize.large)));
    });

    test('about 5% a year are called up, and half do not come back', () {
      const years = 4000;
      var called = 0;
      var fell = 0;
      for (var seed = 1; seed <= years; seed++) {
        final s = engine
            .newGame(seed: seed * 7919, scenario: 'war')
            .copyWith(elapsedMinutes: GameConfig.minutesPerYear);
        final day = engine.hardTimesDay(s);
        if (!engine.isCalledUp(day)) continue;
        called++;
        // No working until the letter is answered.
        expect(engine.click(day), same(day));
        final after = engine.answerEvent(day, 0);
        expect(engine.isCalledUp(after), isFalse);
        if (after.isOver) fell++;
      }
      expect(called / years, inInclusiveRange(0.035, 0.065));
      expect(fell / called, inInclusiveRange(0.38, 0.62));
    }, testOn: '!js');

    test('power cuts cost the team a third until there is a generator', () {
      var s = engine.newGame(scenario: 'invaded');
      s = s.copyWith(story: s.story.copyWith(ventures: {'company'}));
      final dark = engine.businessIncomePerDay(s);
      final lit = engine.businessIncomePerDay(
        s.copyWith(
          story: s.story.copyWith(flags: {...s.story.flags, generatorFlag}),
        ),
      );
      expect(dark.cents / lit.cents, closeTo(0.63, 0.001));
      expect(engine.isLifeOptionUnlocked(s, 'camping'), isFalse);
      expect(engine.boosterBlocker(s, 'run'), 'Under attack');
    });

    test('the first event belongs to the scenario', () {
      for (final spec in defaultScenarios.where((s) => s.isHard)) {
        for (var seed = 1; seed <= 5; seed++) {
          final s = engine.advance(
            engine.newGame(seed: seed, scenario: spec.id),
            26 * GameConfig.minutesPerDay,
          );
          final event = engine.pendingEvent(s);
          expect(event?.needs, contains(spec.conditions!.flag));
        }
      }
    });

    test('at war happiness never gets above half', () {
      for (final id in ['war', 'invaded']) {
        var s = engine.newGame(scenario: id);
        s = s.copyWith(
          life: s.life.copyWith(happiness: 49 * lifePoint),
          story: s.story.copyWith(pendingEvent: 'aid_parcel'),
        );
        expect(engine.answerEvent(s, 1).life.happiness, 50 * lifePoint);
        expect(engine.useBooster(s, 'meditate').life.happiness, 50 * lifePoint);
      }
    });

    test('hard times bring events twice as often, and not the same twice', () {
      final usual = engine.newGame();
      final war = engine.newGame(scenario: 'invaded');
      GameState answered(GameState s, String event) => engine.answerEvent(
        s.copyWith(story: s.story.copyWith(pendingEvent: event)),
        1,
      );
      expect(answered(usual, 'wallet').story.nextEventMinute, 110 * 1440);
      var s = answered(war, 'power_cut');
      expect(s.story.nextEventMinute, 65 * 1440);
      s = engine.advance(s, 65 * 1440);
      expect(s.story.pendingEvent, isNot(anyOf(isNull, 'power_cut')));
    });

    test('at home the gym needs a home gym', () {
      final s = engine.newGame(scenario: 'invaded');
      expect(engine.isBoosterBlocked(s, 'gym'), isTrue);
      final gym = s.copyWith(life: s.life.copyWith(upgrades: {'home_gym'}));
      expect(engine.isBoosterBlocked(gym, 'gym'), isFalse);
    });

    test('a layoff ends with the job offer, which comes first', () {
      var s = engine.newGame(scenario: 'laid_off');
      expect(engine.spendingPerDay(s), greaterThan(Money.zero));
      final poor = engine.ratePerClick(s);
      s = engine.advance(s, 26 * GameConfig.minutesPerDay);
      expect(s.story.pendingEvent, 'job_offer');
      s = engine.answerEvent(s, 0);
      expect(s.story.flags, isEmpty);
      expect(engine.ratePerClick(s).cents, greaterThan(poor.cents * 2));
    });

    test('a lockdown ends after two years', () {
      var s = engine.newGame(scenario: 'pandemic');
      s = s.copyWith(elapsedMinutes: 729 * GameConfig.minutesPerDay);
      expect(engine.isLifeOptionUnlocked(s, 'camping'), isFalse);
      s = engine.advance(s, GameConfig.minutesPerDay);
      expect(engine.isLifeOptionUnlocked(s, 'camping'), isTrue);
    });

    test('hyperinflation melts prices and leaves pay behind', () {
      var s = engine
          .newGame(scenario: 'hyperinflation')
          .copyWith(balance: const Money.dollars(1000000));
      s = engine.advance(s, 364 * GameConfig.minutesPerDay);
      expect(s.economy.priceFactor, greaterThan(1.3));
      expect(s.economy.wageFactor, 1);
    });

    test('with a weak heart, living badly ends the life before 40', () {
      var s = engine.newGame(scenario: 'weak_heart');
      while (!s.isOver && engine.ageYears(s) < 40) {
        s = engine.advance(s, GameConfig.minutesPerDay);
      }
      expect(s.isOver, isTrue);
    });
  });

  // The ranges are tuned for the app's random numbers, not JavaScript's.
  for (final spec in defaultScenarios.where((s) => s.hasGoal)) {
    test('a busy player can reach the goal of ${spec.name}', () {
      final p = SimulatedPlayer(scenario: spec.id, tapsPerSecond: 2);
      while (p.state.story.goalStatus == GoalStatus.open && !p.state.isOver) {
        p.playUntil((p.seconds + 60) / 3600);
      }
      expect(p.state.story.goalStatus, GoalStatus.reached);
      // Not too easy either.
      expect(p.minute, greaterThan(50));
    }, testOn: '!js');
  }

  test('a slow player misses a goal, and that ends the life', () {
    final p = SimulatedPlayer(scenario: 'first_million', tapsPerSecond: 0.8)
      ..playUntil(4);
    expect(p.state.story.goalStatus, GoalStatus.missed);
    expect(p.state.isOver, isTrue);
  }, testOn: '!js');
}
