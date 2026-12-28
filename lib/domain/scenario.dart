import 'life_event.dart';
import 'money.dart';

/// What a life in a scenario has to reach.
enum GoalKind {
  /// No goal: live as you like.
  none,

  /// Passive income of [ScenarioSpec.goalAmount] dollars a day.
  passiveIncome,

  /// Net worth of [ScenarioSpec.goalAmount] dollars.
  netWorth,

  /// [ScenarioSpec.goalAmount] days in total with high happiness.
  happyDays,

  /// Owning the venture [ScenarioSpec.goalVenture].
  venture,
}

/// How a life's goal stands. The names are stored in save files.
enum GoalStatus { open, reached, missed }

/// A way to start a life, and the goal to reach in it. Chosen before the
/// game starts.
final class ScenarioSpec {
  const ScenarioSpec({
    required this.id,
    required this.name,
    required this.tagline,
    required this.intro,
    this.startingAgeYears,
    this.startingBalance,
    this.startingHealth,
    this.startingHappiness,
    this.startingRoleIndex = 0,
    this.flags = const {},
    this.goalKind = GoalKind.none,
    this.goal = 'No goal: live your own way',
    this.goalAmount = 0,
    this.goalVenture,
    this.beforeAge,
    this.stars = 0,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final String name;

  /// One line for the list.
  final String tagline;

  /// The story told right before the life starts. `{cash}` stands for the
  /// starting money, and `{debt}` for the starting debt.
  final String intro;

  /// Where this life starts; null means as usual.
  final int? startingAgeYears;
  final Money? startingBalance;

  /// In points, from 0 to 100; null means as usual.
  final int? startingHealth;
  final int? startingHappiness;

  /// The role the life starts in, with everything before it learned.
  final int startingRoleIndex;

  /// Facts true from the start, such as having a partner.
  final Set<String> flags;

  final GoalKind goalKind;

  /// The goal in words, without the age limit.
  final String goal;
  final int goalAmount;
  final String? goalVenture;

  /// The goal has to be reached before this birthday.
  final int? beforeAge;

  /// Stars for the next life when the goal is reached.
  final int stars;

  bool get hasGoal => goalKind != GoalKind.none;

  /// The goal in words, with its age limit.
  String get goalText => beforeAge == null ? goal : '$goal before $beforeAge';
}

/// The usual life, and what saves from before scenarios continue as.
const String classicScenarioId = 'classic';

/// Every scenario, in the order shown. The age limits come from the
/// simulated player (`dart run tool/balance_sim.dart scenarios`), with some
/// room to spare.
const List<ScenarioSpec> defaultScenarios = [
  ScenarioSpec(
    id: classicScenarioId,
    name: 'Fresh start',
    tagline: '18 years old, a little cash and a whole life ahead.',
    intro:
        'Your parents gave you {cash}. Nobody expects anything from you, '
        'so surprise them.',
  ),
  ScenarioSpec(
    id: 'early_retirement',
    name: 'Early retirement',
    tagline: 'Everyone laughs at your plan to stop working young.',
    intro:
        'You have {cash} and a spreadsheet called "Freedom". Interest, '
        'dividends and businesses count, your own work and team do not.',
    goalKind: GoalKind.passiveIncome,
    goal: 'Earn \$1,000 a day without working',
    goalAmount: 1000,
    beforeAge: 33,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'first_million',
    name: 'First million',
    tagline: 'You made a bet with your rich cousin.',
    intro:
        'You have {cash}, and your cousin says you will never be a '
        'millionaire. Everything you own counts, not only cash.',
    goalKind: GoalKind.netWorth,
    goal: 'Be worth \$1 million',
    goalAmount: 1000000,
    beforeAge: 28,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'student_debt',
    name: 'Student debt',
    tagline: 'A diploma, a junior job and a big loan.',
    intro:
        'University is over. You start as a Junior, and you owe {debt}. '
        'While you are in debt you cannot buy anything, and it hurts your '
        'health and happiness.',
    startingAgeYears: 22,
    startingBalance: Money.dollars(-4000),
    startingRoleIndex: 1,
    goalKind: GoalKind.netWorth,
    goal: 'Be worth \$100,000',
    goalAmount: 100000,
    beforeAge: 28,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'young_father',
    name: 'Young father',
    tagline: 'A wife, a baby and very little sleep.',
    intro:
        'You have {cash}, a wife and a baby. Children cost money every day, '
        'but they make you happy. You promised them a cabin in the woods.',
    startingAgeYears: 21,
    startingBalance: Money.dollars(300),
    flags: {partnerFlag, kidsFlag},
    goalKind: GoalKind.venture,
    goal: 'Buy the cabin in the woods',
    goalVenture: 'cabin',
    beforeAge: 30,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'happy_years',
    name: 'Ten happy years',
    tagline: 'Money is nice. Being happy is the point.',
    intro:
        'You have {cash} and a promise to yourself. Every day that ends '
        'with happiness above 70 counts, and they do not have to be in a '
        'row.',
    goalKind: GoalKind.happyDays,
    goal: 'Collect 10 happy years',
    goalAmount: 3650,
    beforeAge: 32,
    stars: 2,
  ),
  ScenarioSpec(
    id: 'late_start',
    name: 'Second chance',
    tagline: 'Starting over at 45, with a bad back.',
    intro:
        'The company closed and took your savings with it. You have {cash}, '
        'weaker health and no time to lose: after 50, health fades faster.',
    startingAgeYears: 45,
    startingBalance: Money.dollars(500),
    startingHealth: 70,
    startingHappiness: 45,
    goalKind: GoalKind.passiveIncome,
    goal: 'Earn \$1,000 a day without working',
    goalAmount: 1000,
    beforeAge: 60,
    stars: 4,
  ),
];
