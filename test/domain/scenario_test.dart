import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/scenario.dart';
import 'package:tap_to_freedom/domain/scenario_rules.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';

import '../support/simulated_player.dart';

void main() {
  const engine = GameEngine();

  GameState atAge(GameState s, int age) => s.copyWith(
    elapsedMinutes: (age - engine.startingAge(s)) * GameConfig.minutesPerYear,
  );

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

  test('a goal is missed on the birthday that limits it', () {
    var s = atAge(engine.newGame(scenario: 'first_million'), 28);
    s = engine.withGoalChecked(s);
    expect(s.story.goalStatus, GoalStatus.missed);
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

  // The ranges are tuned for the app's random numbers, not JavaScript's.
  for (final spec in defaultScenarios.where((s) => s.hasGoal)) {
    test('an unhurried player can reach the goal of ${spec.name}', () {
      final p = SimulatedPlayer(scenario: spec.id);
      while (p.state.story.goalStatus == GoalStatus.open && !p.state.isOver) {
        p.playUntil((p.seconds + 60) / 3600);
      }
      expect(p.state.story.goalStatus, GoalStatus.reached);
      // Not too easy either.
      expect(p.minute, greaterThan(60));
    }, testOn: '!js');
  }
}
