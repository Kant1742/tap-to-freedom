import 'conditions.dart';
import 'life_event.dart';
import 'money.dart';
import '../l10n/tr.dart';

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

  /// Being alive at age [ScenarioSpec.goalAmount].
  survive,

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
    this.level = 1,
    this.startingAgeYears,
    this.startingBalance,
    this.startingHealth,
    this.startingHappiness,
    this.startingRoleIndex = 0,
    this.flags = const {},
    this.skipsEvents = const {},
    this.startingHoldings = const {},
    this.conditions,
    this.parentsHelp = true,
    this.firstEventDay,
    this.startLabel = "Let's go!",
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

  /// 1 is open from the start. Each later level opens once a goal of the
  /// level before it is reached.
  final int level;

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

  /// Events that make no sense in this life, such as a wedding for someone
  /// who is married.
  final Set<String> skipsEvents;

  /// Money already in investments, by investment id.
  final Map<String, Money> startingHoldings;

  /// The hard times this life goes through, if any. Their flag has to be
  /// in [flags].
  final Conditions? conditions;

  /// Whether the parents pay the first bills.
  final bool parentsHelp;

  /// The day the first life event can come; null means as usual.
  final int? firstEventDay;

  /// What the button that starts this life says.
  final String startLabel;

  final GoalKind goalKind;

  /// The goal in words, without the age limit.
  final String goal;
  final int goalAmount;
  final String? goalVenture;

  /// The goal has to be reached before this birthday.
  final int? beforeAge;

  /// Stars for the next life when the goal is reached.
  final int stars;

  /// Whether this life starts in hard times.
  bool get isHard => conditions != null;

  bool get hasGoal => goalKind != GoalKind.none;

  /// The goal in words, with its age limit.
  String get goalText => beforeAge == null
      ? tr(goal)
      : tr('{goal} before age {age}', {'goal': tr(goal), 'age': beforeAge!});
}

/// The number of scenario levels.
const int scenarioLevels = 3;

/// The usual life, and what saves from before scenarios continue as.
const String classicScenarioId = 'classic';

/// Every scenario, in the order shown. Missing the age limit
/// ends the life, so the limits are tight: about 20 to 60 minutes of play after
/// a steady player with 2 taps a second gets there
/// (`dart run tool/balance_sim.dart scenarios 2`). Slower ones can lose.
const List<ScenarioSpec> defaultScenarios = [
  ScenarioSpec(
    id: classicScenarioId,
    name: 'Fresh start',
    tagline: '18 years old, a little cash and a whole life ahead.',
    intro:
        'Your parents gave you {cash}. Nobody expects anything from you, '
        'so surprise them.',
    goalKind: GoalKind.passiveIncome,
    goal: 'Reach \$500 a day in passive income',
    goalAmount: 500,
    stars: 1,
  ),
  ScenarioSpec(
    id: 'early_retirement',
    level: 2,
    name: 'Early retirement',
    tagline: 'Everyone laughs at your plan to stop working young.',
    intro:
        'You have {cash} and a spreadsheet called "Freedom". Interest, '
        'dividends and businesses count, your own work and team do not.',
    goalKind: GoalKind.passiveIncome,
    goal: 'Reach \$1,000 a day in passive income',
    goalAmount: 1000,
    beforeAge: 45,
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
    beforeAge: 38,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'student_debt',
    name: 'Student debt',
    tagline: 'A diploma, a junior job and a big loan.',
    intro:
        'College is over. You start as a Junior, and you owe {debt}. '
        'While you are in debt you cannot buy anything, and it hurts your '
        'health and happiness. Pay it back within 180 days, or you go to '
        'prison.',
    startingAgeYears: 22,
    startingBalance: Money.dollars(-4000),
    startingRoleIndex: 1,
    goalKind: GoalKind.netWorth,
    goal: 'Be worth \$100,000',
    goalAmount: 100000,
    beforeAge: 35,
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
    skipsEvents: {'wedding'},
    goalKind: GoalKind.venture,
    goal: 'Buy the cabin in the woods',
    goalVenture: 'cabin',
    beforeAge: 39,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'happy_years',
    name: 'A happy life',
    tagline: 'Money is nice. Being happy is the point.',
    intro:
        'You have {cash} and a promise to yourself. Every day that ends '
        'with happiness above 70 counts, and they do not have to be in a '
        'row.',
    goalKind: GoalKind.happyDays,
    goal: 'Collect 3,000 happy days',
    goalAmount: 3000,
    beforeAge: 47,
    stars: 2,
  ),
  ScenarioSpec(
    id: 'late_start',
    level: 2,
    name: 'Second chance',
    tagline: 'Starting over at 45, with a bad back.',
    intro:
        'The company closed and took your savings with it. You have {cash}, '
        'weaker health and your old room at your parents\' place. Do not take '
        'too long: after 50, health fades faster.',
    startingAgeYears: 45,
    startingBalance: Money.dollars(500),
    startingHealth: 70,
    startingHappiness: 45,
    goalKind: GoalKind.passiveIncome,
    goal: 'Reach \$1,000 a day in passive income',
    goalAmount: 1000,
    beforeAge: 57,
    stars: 4,
  ),
  // Hard times.
  ScenarioSpec(
    id: 'war',
    level: 3,
    name: 'War',
    tagline: 'Your government started a war.',
    firstEventDay: 25,
    startLabel: 'Live through it',
    intro:
        'You did not choose it, but it changed your life overnight. You have '
        '{cash}, and \$5,000 in an ETF that you cannot touch.',
    startingAgeYears: 24,
    startingBalance: Money.dollars(1000),
    startingHappiness: 35,
    startingRoleIndex: 1,
    startingHoldings: {'etf': Money.dollars(5000)},
    flags: {atWarFlag},
    conditions: warConditions,
    goalKind: GoalKind.netWorth,
    goal: 'Save \$300,000 to start again abroad',
    goalAmount: 300000,
    beforeAge: 40,
    stars: 4,
  ),
  ScenarioSpec(
    id: 'invaded',
    level: 3,
    name: 'Under attack',
    tagline: 'Your neighbor invaded your country.',
    startLabel: 'Stay alive',
    intro:
        'You have {cash}, a laptop and a cellar. Life goes on between the '
        'sirens.',
    startingAgeYears: 24,
    startingBalance: Money.dollars(500),
    startingHappiness: 35,
    startingRoleIndex: 1,
    flags: {invadedFlag},
    conditions: invadedConditions,
    firstEventDay: 25,
    goalKind: GoalKind.venture,
    goal: 'Open your own company',
    goalVenture: 'company',
    beforeAge: 42,
    stars: 4,
  ),
  ScenarioSpec(
    id: 'laid_off',
    level: 2,
    name: 'Laid off',
    tagline: '"We are a family here." Not anymore.',
    startLabel: 'Carry the box home',
    intro:
        'Ten years in one company fit into one box. You have {cash} and '
        'plenty of experience.',
    startingAgeYears: 34,
    startingBalance: Money.dollars(3000),
    startingHappiness: 35,
    startingRoleIndex: 2,
    flags: {joblessFlag},
    conditions: joblessConditions,
    parentsHelp: false,
    firstEventDay: 25,
    goalKind: GoalKind.netWorth,
    goal: 'Be worth \$500,000',
    goalAmount: 500000,
    beforeAge: 46,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'pandemic',
    level: 2,
    name: 'Lockdown',
    tagline: 'Two weeks at home, they said.',
    firstEventDay: 25,
    startLabel: 'Lock the door',
    intro:
        'The streets are empty and the bread is homemade. You have {cash} '
        'and a very good view of the wall.',
    startingAgeYears: 22,
    startingBalance: Money.dollars(300),
    startingHappiness: 45,
    flags: {pandemicFlag},
    conditions: pandemicConditions,
    goalKind: GoalKind.netWorth,
    goal: 'Be worth \$250,000',
    goalAmount: 250000,
    beforeAge: 39,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'hyperinflation',
    level: 2,
    name: 'Melting money',
    tagline: 'Bread costs more after lunch.',
    firstEventDay: 25,
    startLabel: 'Make it last',
    intro:
        'You have {cash}. By next year it will buy a sandwich. Spend it on '
        'something that earns.',
    startingAgeYears: 20,
    startingBalance: Money.dollars(300),
    flags: {hyperinflationFlag},
    conditions: hyperinflationConditions,
    goalKind: GoalKind.venture,
    goal: 'Open your own company',
    goalVenture: 'company',
    beforeAge: 39,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'replaced',
    level: 3,
    name: 'Replaced by AI',
    tagline: 'It does your job, and it never sleeps.',
    firstEventDay: 25,
    startLabel: 'Start over',
    intro:
        'It even wrote your goodbye card. You have {cash}. If you cannot '
        'beat the machines, own a few.',
    startingAgeYears: 27,
    startingBalance: Money.dollars(1500),
    startingHappiness: 45,
    startingRoleIndex: 1,
    flags: {replacedFlag},
    conditions: replacedConditions,
    goalKind: GoalKind.passiveIncome,
    goal: 'Reach \$1,000 a day in passive income',
    goalAmount: 1000,
    beforeAge: 54,
    stars: 3,
  ),
  ScenarioSpec(
    id: 'weak_heart',
    level: 3,
    name: 'Weak heart',
    tagline: 'The doctor used the word "careful" six times.',
    firstEventDay: 25,
    startLabel: 'Take it slowly',
    intro:
        'You have {cash} and a heart that needs rest. Money buys good food '
        'and good doctors, but earning it takes energy.',
    startingAgeYears: 28,
    startingBalance: Money.dollars(500),
    startingHealth: 60,
    flags: {weakHeartFlag},
    conditions: weakHeartConditions,
    goalKind: GoalKind.survive,
    goal: 'Live to see 50',
    goalAmount: 50,
    stars: 3,
  ),
];
