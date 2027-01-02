import 'dart:math';

import 'game_config.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'career.dart';
import 'conditions.dart';
import 'investment.dart';
import 'life.dart';
import 'life_event.dart';
import 'random.dart';
import 'money.dart';
import 'scenario.dart';
import 'story_rules.dart';
import 'venture.dart';
import '../l10n/tr.dart';

/// The rules of scenarios: how a life starts, and whether its goal is
/// reached.
extension ScenarioRules on GameEngine {
  /// The scenario called [id]. The first one stands in for one not chosen
  /// yet, or no longer in the game.
  ScenarioSpec scenarioById(String? id) => config.scenarios.firstWhere(
    (s) => s.id == id,
    orElse: () => config.scenarios.first,
  );

  /// The story that opens the chosen life, with its starting money and who
  /// pays the first bills.
  String openingStory(GameState s) {
    // Whole amounts, without cents.
    String dollars(Money money) =>
        money.format().replaceFirst(RegExp(r'[.,]00$'), '');
    final scenario = scenarioOf(s);
    final intro = tr(scenario.intro, {
      'cash': dollars(s.balance),
      'debt': dollars(-s.balance),
    });
    if (!scenario.parentsHelp) return intro;
    final help = tr(
      'Your parents pay your bills for {free} days, then half until day '
      '{half}.',
      {'free': config.freeLivingDays, 'half': config.halfLivingDays},
    );
    return '$intro\n\n$help';
  }

  ScenarioSpec scenarioOf(GameState s) => scenarioById(s.story.scenario);

  int startingAge(GameState s) =>
      scenarioOf(s).startingAgeYears ?? config.startingAgeYears;

  /// The hard times that hold now; the usual rules if none do.
  Conditions conditionsOf(GameState s) {
    if (s.story.flags.isEmpty) return const Conditions();
    final hard = scenarioOf(s).conditions;
    return hard != null && s.story.flags.contains(hard.flag)
        ? hard
        : const Conditions();
  }

  /// What the team and businesses earn, in percent of the usual. A
  /// generator makes up for power cuts.
  int workPercent(GameState s) =>
      s.story.flags.contains(generatorFlag) ? 100 : conditionsOf(s).workPercent;

  /// Money in investments that hard times have blocked.
  Money frozenMoney(GameState s) => conditionsOf(s).blockedInvestments.fold(
    Money.zero,
    (sum, id) => sum + (s.holdings[id]?.value ?? Money.zero),
  );

  /// What the player owns and can use, for goals.
  Money usableWorth(GameState s) => netWorth(s) - frozenMoney(s);

  /// Whether the player has been called to the front and has to answer
  /// before doing anything else.
  bool isCalledUp(GameState s) => s.story.pendingEvent == deployedEventId;

  /// The end of a day in hard times: they may be over, and once a year the
  /// letter from the army may come.
  GameState hardTimesDay(GameState s) {
    final hard = conditionsOf(s);
    if (hard.flag.isEmpty || s.isOver) return s;
    final day = s.elapsedMinutes ~/ GameConfig.minutesPerDay;
    final last = hard.endsAfterDays;
    if (last != null && day >= last) {
      return s.copyWith(
        story: s.story.copyWith(flags: {...s.story.flags}..remove(hard.flag)),
      );
    }
    if (hard.deploymentBp > 0 && day % GameConfig.daysPerYear == 0) {
      final dice = GameRandom((s.rngSeed ^ (s.elapsedMinutes * 7919)) + 5)
        ..nextDouble();
      if (dice.chance(hard.deploymentBp / GameConfig.basisPointsPerUnit)) {
        return s.copyWith(
          story: s.story.copyWith(pendingEvent: deployedEventId),
        );
      }
    }
    return s;
  }

  /// The investments [scenario] starts with.
  Map<String, Holding> startingHoldings(ScenarioSpec scenario) => {
    for (final e in scenario.startingHoldings.entries)
      e.key: Holding(value: e.value, invested: e.value),
  };

  /// Everything learned in the roles below the one [scenario] starts in.
  Map<String, int> startingUpgrades(ScenarioSpec scenario) => {
    for (final u in config.upgrades)
      if (u.unlockRoleIndex < scenario.startingRoleIndex)
        u.id: u.maxLevel ?? careerLadder[u.unlockRoleIndex].levels!,
  };

  /// Counts a day that just ended toward a goal of happy days.
  GameState countGoalDay(GameState s) {
    if (scenarioOf(s).goalKind != GoalKind.happyDays ||
        s.story.goalStatus != GoalStatus.open ||
        s.life.happiness <= config.highHappiness * lifePoint) {
      return s;
    }
    return s.copyWith(story: s.story.copyWith(goalDays: s.story.goalDays + 1));
  }

  bool _isGoalMet(GameState s, ScenarioSpec scenario) =>
      switch (scenario.goalKind) {
        GoalKind.none => false,
        GoalKind.passiveIncome =>
          passiveIncomePerDay(s) >= Money.dollars(scenario.goalAmount),
        GoalKind.survive => ageYears(s) >= scenario.goalAmount && !s.isOver,
        GoalKind.netWorth =>
          usableWorth(s) >= Money.dollars(scenario.goalAmount),
        GoalKind.happyDays => s.story.goalDays >= scenario.goalAmount,
        GoalKind.venture => s.story.ventures.contains(scenario.goalVenture),
      };

  /// Days left to reach the scenario's goal; null when there is no hurry.
  int? goalDaysLeft(GameState s) {
    final limit = scenarioOf(s).beforeAge;
    if (limit == null || s.story.goalStatus != GoalStatus.open) return null;
    return max(
      0,
      (minutesToAge(s, limit) - s.elapsedMinutes) ~/ GameConfig.minutesPerDay,
    );
  }

  /// Records the goal as reached, after which life goes on, or as missed
  /// once the player is too old for it, which ends the life. Returns the
  /// same state when nothing changed.
  GameState withGoalChecked(GameState s) {
    final scenario = scenarioOf(s);
    if (!scenario.hasGoal || s.story.goalStatus != GoalStatus.open) return s;
    final limit = scenario.beforeAge;
    if (limit != null && ageYears(s) >= limit) {
      return s.copyWith(
        story: s.story.copyWith(
          goalStatus: GoalStatus.missed,
          flags: {...s.story.flags, outOfTimeFlag},
        ),
      );
    }
    if (!_isGoalMet(s, scenario)) return s;
    return s.copyWith(
      story: s.story.copyWith(
        goalStatus: GoalStatus.reached,
        goalsReached: {...s.story.goalsReached, scenario.id},
      ),
    );
  }

  /// The highest level open to someone who reached the goals of the
  /// scenarios [reached]: one above the highest among them.
  int openLevel(Set<String> reached) => min(
    scenarioLevels,
    [
      1,
      for (final s in config.scenarios)
        if (reached.contains(s.id)) s.level + 1,
    ].reduce(max),
  );

  bool isScenarioOpen(GameState s, String id) =>
      scenarioById(id).level <= openLevel(s.story.goalsReached);

  /// The level that opened when the goals reached grew from [before] to
  /// [after]; null if none did.
  int? levelJustOpened(Set<String> before, Set<String> after) {
    final now = openLevel(after);
    return now > openLevel(before) ? now : null;
  }

  /// The stars the goal adds to this life.
  int goalStars(GameState s) =>
      s.story.goalStatus == GoalStatus.reached ? scenarioOf(s).stars : 0;

  /// Money alone does not buy what [v] is before its rank.
  String _goalRankHint(GameState s, VentureSpec v) =>
      roleIndex(s) >= v.unlockRoleIndex
      ? ''
      : tr(', opens at {role}', {
          'role': tr(careerLadder[v.unlockRoleIndex].name),
        });

  /// How far along the goal is, from 0 to 1.
  double goalShare(GameState s) {
    final scenario = scenarioOf(s);
    if (s.story.goalStatus == GoalStatus.reached) return 1;
    double share(int now, int goal) => goal <= 0 ? 0 : (now / goal).clamp(0, 1);
    final dollars = Money.dollars(scenario.goalAmount).cents;
    return switch (scenario.goalKind) {
      GoalKind.none => 0,
      GoalKind.survive => share(
        ageYears(s) - startingAge(s),
        scenario.goalAmount - startingAge(s),
      ),
      GoalKind.passiveIncome => share(passiveIncomePerDay(s).cents, dollars),
      GoalKind.netWorth => share(usableWorth(s).cents, dollars),
      GoalKind.happyDays => share(s.story.goalDays, scenario.goalAmount),
      GoalKind.venture => share(
        s.balance.cents,
        venturePrice(s, scenario.goalVenture!).cents,
      ),
    };
  }

  /// How far along the goal is, in words.
  String goalProgress(GameState s) {
    final scenario = scenarioOf(s);
    switch (s.story.goalStatus) {
      case GoalStatus.reached:
        return tr('Reached!');
      case GoalStatus.missed:
        return tr('Not reached in time');
      case GoalStatus.open:
        break;
    }
    return switch (scenario.goalKind) {
      GoalKind.none => '',
      GoalKind.survive => tr('Age {age} of {goal}', {
        'age': ageYears(s),
        'goal': scenario.goalAmount,
      }),
      GoalKind.passiveIncome => tr('{now} of {goal} a day', {
        'now': passiveIncomePerDay(s).formatCompact(),
        'goal': Money.dollars(scenario.goalAmount).formatCompact(),
      }),
      GoalKind.netWorth => tr('{count} of {all}', {
        'count': usableWorth(s).formatCompact(),
        'all': Money.dollars(scenario.goalAmount).formatCompact(),
      }),
      GoalKind.happyDays => tr('{now} of {goal} days', {
        'now': s.story.goalDays,
        'goal': scenario.goalAmount,
      }),
      GoalKind.venture =>
        tr('{count} of {all}', {
              'count': s.balance.formatCompact(),
              'all': venturePrice(s, scenario.goalVenture!).formatCompact(),
            }) +
            _goalRankHint(s, ventureById(scenario.goalVenture!)),
    };
  }
}
