import 'game_config.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'career.dart';
import 'life.dart';
import 'money.dart';
import 'scenario.dart';
import 'story_rules.dart';

/// The rules of scenarios: how a life starts, and whether its goal is
/// reached.
extension ScenarioRules on GameEngine {
  /// The scenario called [id]. The first one stands in for one not chosen
  /// yet, or no longer in the game.
  ScenarioSpec scenarioById(String? id) => config.scenarios.firstWhere(
    (s) => s.id == id,
    orElse: () => config.scenarios.first,
  );

  ScenarioSpec scenarioOf(GameState s) => scenarioById(s.story.scenario);

  int startingAge(GameState s) =>
      scenarioOf(s).startingAgeYears ?? config.startingAgeYears;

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
        GoalKind.netWorth => netWorth(s) >= Money.dollars(scenario.goalAmount),
        GoalKind.happyDays => s.story.goalDays >= scenario.goalAmount,
        GoalKind.venture => s.story.ventures.contains(scenario.goalVenture),
      };

  /// Records the goal as reached, or as missed once the player is too old
  /// for it. Either way life goes on. Returns the same state when nothing
  /// changed.
  GameState withGoalChecked(GameState s) {
    final scenario = scenarioOf(s);
    if (!scenario.hasGoal || s.story.goalStatus != GoalStatus.open) return s;
    final limit = scenario.beforeAge;
    if (limit != null && ageYears(s) >= limit) {
      return s.copyWith(story: s.story.copyWith(goalStatus: GoalStatus.missed));
    }
    if (!_isGoalMet(s, scenario)) return s;
    return s.copyWith(
      story: s.story.copyWith(
        goalStatus: GoalStatus.reached,
        goalsReached: {...s.story.goalsReached, scenario.id},
      ),
    );
  }

  /// The stars the goal adds to this life.
  int goalStars(GameState s) =>
      s.story.goalStatus == GoalStatus.reached ? scenarioOf(s).stars : 0;

  /// How far along the goal is, in words.
  String goalProgress(GameState s) {
    final scenario = scenarioOf(s);
    switch (s.story.goalStatus) {
      case GoalStatus.reached:
        return 'Reached!';
      case GoalStatus.missed:
        return 'Not reached in time';
      case GoalStatus.open:
        break;
    }
    return switch (scenario.goalKind) {
      GoalKind.none => '',
      GoalKind.passiveIncome =>
        '${passiveIncomePerDay(s).formatCompact()} of '
            '${Money.dollars(scenario.goalAmount).formatCompact()} a day',
      GoalKind.netWorth =>
        '${netWorth(s).formatCompact()} of '
            '${Money.dollars(scenario.goalAmount).formatCompact()}',
      GoalKind.happyDays =>
        '${(s.story.goalDays / GameConfig.daysPerYear).toStringAsFixed(1)} of '
            '${scenario.goalAmount ~/ GameConfig.daysPerYear} years',
      GoalKind.venture =>
        '${s.balance.formatCompact()} of '
            '${venturePrice(s, scenario.goalVenture!).formatCompact()}',
    };
  }
}
