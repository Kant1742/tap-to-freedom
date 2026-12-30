import 'dart:math';

import 'game_config.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'investment.dart';
import 'life.dart';
import 'money.dart';
import 'life_event.dart';
import 'story_rules.dart';
import 'venture.dart';

/// How an achievement's progress is counted, for showing it.
enum MeasureUnit { count, money, days, percent, yesNo }

/// How hard an achievement is, for sorting and showing.
enum Difficulty { easy, medium, hard }

/// A lasting bonus an achievement gives once reached. Bonuses of all
/// achievements reached add up.
final class AchievementBonus {
  const AchievementBonus({
    this.maxEnergy = 0,
    this.refillPercent = 0,
    this.tapPercent = 0,
    this.healthSlowerPercent = 0,
    this.happinessPerDay = 0,
  });

  /// Extra points of maximum energy.
  final int maxEnergy;

  /// Faster energy refill, in percent.
  final int refillPercent;

  /// More money per tap, in percent.
  final int tapPercent;

  /// Slower health decline, in percent.
  final int healthSlowerPercent;

  /// Happiness gained each day, in [lifePoint]s.
  final int happinessPerDay;

  AchievementBonus operator +(AchievementBonus o) => AchievementBonus(
    maxEnergy: maxEnergy + o.maxEnergy,
    refillPercent: refillPercent + o.refillPercent,
    tapPercent: tapPercent + o.tapPercent,
    healthSlowerPercent: healthSlowerPercent + o.healthSlowerPercent,
    happinessPerDay: happinessPerDay + o.happinessPerDay,
  );

  /// For the player, such as "+5 max energy".
  String describe() {
    final parts = [
      if (maxEnergy != 0) '+$maxEnergy max energy',
      if (refillPercent != 0) '+$refillPercent% energy refill',
      if (tapPercent != 0) '+$tapPercent% tap income',
      if (healthSlowerPercent != 0) 'health falls $healthSlowerPercent% slower',
      if (happinessPerDay != 0)
        '+${(happinessPerDay * 30 / lifePoint).toStringAsFixed(2)} happiness a '
            'month',
    ];
    return parts.join(', ');
  }
}

/// A goal the player reaches once, celebrated when it happens.
///
/// Progress is a number ([measure]) that counts up to [goal]; the goal is
/// reached when the number gets there.
final class AchievementSpec {
  const AchievementSpec({
    required this.id,
    required this.title,
    required this.description,
    required this.measure,
    required this.goal,
    this.unit = MeasureUnit.count,
    this.bonus = const AchievementBonus(),
    this.difficulty = Difficulty.easy,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final String title;
  final String description;
  final int Function(GameState state, GameEngine engine) measure;
  final int goal;
  final MeasureUnit unit;
  final AchievementBonus bonus;
  final Difficulty difficulty;

  bool reached(GameState state, GameEngine engine) =>
      measure(state, engine) >= goal;

  /// How far along the player is, from 0 to 1.
  double progress(GameState state, GameEngine engine) =>
      (measure(state, engine) / goal).clamp(0.0, 1.0);
}

int _taps(GameState s, GameEngine e) => s.stats.taps;
int _upgrades(GameState s, GameEngine e) => s.upgradesBought;
int _items(GameState s, GameEngine e) => s.items.length;
int _career(GameState s, GameEngine e) => e.careerProgress(s);
int _gigs(GameState s, GameEngine e) => s.stats.gigs;
int _hasDeposit(GameState s, GameEngine e) => s.deposit > Money.zero ? 1 : 0;
int _interest(GameState s, GameEngine e) => s.stats.interestEarned.cents;
int _cash(GameState s, GameEngine e) => max(0, s.balance.cents);
int _days(GameState s, GameEngine e) =>
    s.elapsedMinutes ~/ GameConfig.minutesPerDay;
int _years(GameState s, GameEngine e) => e.yearsLived(s).floor();
int _netWorth(GameState s, GameEngine e) => max(0, e.netWorth(s).cents);
int _inHouse(GameState s, GameEngine e) =>
    e.lifeChoice(s, LifeCategory.housing).id == 'house' ? 1 : 0;
int _happyDays(GameState s, GameEngine e) => s.life.happyDays;
int _freeDays(GameState s, GameEngine e) => s.life.freeDays;
int _debtFreeDays(GameState s, GameEngine e) => s.life.debtFreeDays;
int _fitWhenOld(GameState s, GameEngine e) =>
    e.ageYears(s) >= 65 && s.life.health >= 50 * lifePoint ? 1 : 0;
int _dividends(GameState s, GameEngine e) => e.config.investments
    .where((i) => i.kind == InvestmentKind.market)
    .fold(0, (sum, i) => sum + s.returnsOf(i.id).paidOut.cents);

/// Share of all levels of the skills that can be learned, in percent.
int _skillShare(GameState s, GameEngine e) {
  final skills = e.config.skills;
  final total = skills.fold(0, (sum, k) => sum + k.maxLevel);
  if (total == 0) return 0;
  final learned = skills.fold(
    0,
    (sum, k) => sum + min(s.skillLevel(k.id), k.maxLevel),
  );
  return learned * 100 ~/ total;
}

/// Passive income as a percentage of living costs. Counts the costs the
/// player will pay once the parents stop helping, and stays under 100% until then.
int _coverage(GameState s, GameEngine e) {
  final costs = e.regularSpendingPerDay(s).cents;
  if (costs <= 0) return 100;
  final percent = e.passiveIncomePerDay(s).cents * 100 ~/ costs;
  return e.halfPaidDaysLeft(s) > 0 ? min(percent, 99) : percent;
}

int _owned(GameState s, GameEngine e, VentureGroup group) =>
    e.ownedVentures(s, group).length;
int _team(GameState s, GameEngine e) => _owned(s, e, VentureGroup.team);
int _businesses(GameState s, GameEngine e) =>
    _owned(s, e, VentureGroup.business);
int _dreams(GameState s, GameEngine e) => _owned(s, e, VentureGroup.dream);
int _projects(GameState s, GameEngine e) => s.story.projectsDone;
int _dealsWon(GameState s, GameEngine e) => s.story.dealsWon;
int _eventsLived(GameState s, GameEngine e) => s.story.eventLog.length;
int _family(GameState s, GameEngine e) =>
    e.hasPartner(s) && s.story.flags.contains(kidsFlag) ? 1 : 0;
int _retired(GameState s, GameEngine e) => s.story.retired ? 1 : 0;

const List<AchievementSpec> defaultAchievements = [
  AchievementSpec(
    id: 'taps_100',
    title: 'Getting the hang of it',
    description: 'Tap 100 times.',
    measure: _taps,
    goal: 100,
    bonus: AchievementBonus(maxEnergy: 2),
  ),
  AchievementSpec(
    id: 'taps_1000',
    title: 'Hard worker',
    description: 'Tap 1,000 times.',
    measure: _taps,
    goal: 1000,
    bonus: AchievementBonus(maxEnergy: 3),
  ),
  AchievementSpec(
    id: 'taps_10000',
    title: 'Tireless',
    description: 'Tap 10,000 times.',
    measure: _taps,
    goal: 10000,
    bonus: AchievementBonus(refillPercent: 5),
  ),
  AchievementSpec(
    id: 'first_upgrade',
    title: 'Self-improvement',
    description: 'Buy your first career upgrade.',
    measure: _upgrades,
    goal: 1,
    bonus: AchievementBonus(tapPercent: 1),
  ),
  // The upgrade counts below match the career ladder (tested).
  AchievementSpec(
    id: 'junior',
    title: 'Moving up',
    description: 'Get promoted to Junior.',
    measure: _career,
    goal: 8,
    bonus: AchievementBonus(tapPercent: 2),
  ),
  AchievementSpec(
    id: 'middle',
    title: 'Middle of the pack',
    description: 'Get promoted to Middle.',
    measure: _career,
    goal: 23,
    bonus: AchievementBonus(tapPercent: 3),
  ),
  AchievementSpec(
    id: 'senior',
    title: 'Seniority',
    description: 'Get promoted to Senior.',
    measure: _career,
    goal: 52,
    bonus: AchievementBonus(maxEnergy: 5),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'first_item',
    title: 'Treat yourself',
    description: 'Buy a one-time item.',
    measure: _items,
    goal: 1,
    bonus: AchievementBonus(happinessPerDay: lifePoint * 2 ~/ 600),
  ),
  AchievementSpec(
    id: 'all_items',
    title: 'Fully equipped',
    description: 'Own every one-time item.',
    measure: _items,
    goal: 4,
    bonus: AchievementBonus(tapPercent: 3),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'first_gig',
    title: 'Side hustle',
    description: 'Do your first gig.',
    measure: _gigs,
    goal: 1,
    bonus: AchievementBonus(maxEnergy: 2),
  ),
  AchievementSpec(
    id: 'first_deposit',
    title: 'Saver',
    description: 'Put money in the bank.',
    measure: _hasDeposit,
    goal: 1,
    bonus: AchievementBonus(happinessPerDay: lifePoint * 2 ~/ 600),
  ),
  AchievementSpec(
    id: 'interest_100',
    title: 'Money that works',
    description: r'Earn $100 in bank interest.',
    measure: _interest,
    goal: 100 * Money.centsPerDollar,
    unit: MeasureUnit.money,
    bonus: AchievementBonus(refillPercent: 2),
  ),
  AchievementSpec(
    id: 'cash_1k',
    title: 'Four digits',
    description: r'Have $1,000 in cash.',
    measure: _cash,
    goal: 1000 * Money.centsPerDollar,
    unit: MeasureUnit.money,
    bonus: AchievementBonus(happinessPerDay: lifePoint * 3 ~/ 600),
  ),
  AchievementSpec(
    id: 'cash_10k',
    title: 'Five digits',
    description: r'Have $10,000 in cash.',
    measure: _cash,
    goal: 10000 * Money.centsPerDollar,
    unit: MeasureUnit.money,
    bonus: AchievementBonus(happinessPerDay: lifePoint * 5 ~/ 600),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'first_month',
    title: 'Made it a month',
    description: 'Live on your own for 30 days.',
    measure: _days,
    goal: 30,
    unit: MeasureUnit.days,
    bonus: AchievementBonus(refillPercent: 5),
  ),
  AchievementSpec(
    id: 'free',
    title: 'Freedom in sight',
    description:
        'Earn enough passive income to cover all your living costs, '
        'so you could live without working.',
    measure: _coverage,
    goal: 100,
    unit: MeasureUnit.percent,
    bonus: AchievementBonus(healthSlowerPercent: 10),
    difficulty: Difficulty.medium,
  ),
  // Medium.
  AchievementSpec(
    id: 'taps_100k',
    title: 'Workhorse',
    description: 'Tap 100,000 times.',
    measure: _taps,
    goal: 100000,
    bonus: AchievementBonus(refillPercent: 10),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'partner',
    title: 'Name on the door',
    description: 'Get promoted to Partner.',
    measure: _career,
    goal: 82,
    bonus: AchievementBonus(tapPercent: 5),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'net_worth_100k',
    title: 'Six figures',
    description: r'Reach a net worth of $100,000.',
    measure: _netWorth,
    goal: 100000 * Money.centsPerDollar,
    unit: MeasureUnit.money,
    bonus: AchievementBonus(tapPercent: 2),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'home_owner',
    title: 'Home sweet home',
    description: 'Live in a house with a yard.',
    measure: _inHouse,
    goal: 1,
    unit: MeasureUnit.yesNo,
    bonus: AchievementBonus(happinessPerDay: lifePoint * 5 ~/ 600),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'happy_year',
    title: 'A good year',
    description: 'Keep happiness above 70 for 365 days in a row.',
    measure: _happyDays,
    goal: 365,
    unit: MeasureUnit.days,
    bonus: AchievementBonus(refillPercent: 10),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'dividends_10k',
    title: 'Dividend collector',
    description: r'Receive $10,000 in dividends.',
    measure: _dividends,
    goal: 10000 * Money.centsPerDollar,
    unit: MeasureUnit.money,
    bonus: AchievementBonus(happinessPerDay: lifePoint * 5 ~/ 600),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'ten_years',
    title: 'A decade on your own',
    description: 'Live on your own for 10 years.',
    measure: _years,
    goal: 10,
    bonus: AchievementBonus(maxEnergy: 5),
    difficulty: Difficulty.medium,
  ),
  // Hard.
  AchievementSpec(
    id: 'executive',
    title: 'Corner office',
    description: 'Get promoted to Executive.',
    measure: _career,
    goal: 134,
    bonus: AchievementBonus(tapPercent: 10),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'net_worth_10m',
    title: 'Eight figures',
    description: r'Reach a net worth of $10,000,000.',
    measure: _netWorth,
    goal: 10000000 * Money.centsPerDollar,
    unit: MeasureUnit.money,
    bonus: AchievementBonus(tapPercent: 5),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'financially_free',
    title: 'Financially free',
    description:
        'Have passive income cover all your living costs for 365 days in '
        'a row.',
    measure: _freeDays,
    goal: 365,
    unit: MeasureUnit.days,
    bonus: AchievementBonus(healthSlowerPercent: 10),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'fit_at_70',
    title: 'Fit at sixty-five',
    description: 'Reach age 65 with health of 50 or more.',
    measure: _fitWhenOld,
    goal: 1,
    unit: MeasureUnit.yesNo,
    bonus: AchievementBonus(maxEnergy: 10),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'debt_free_decade',
    title: 'Never borrowed',
    description: 'Stay out of debt for 3,000 days in a row.',
    measure: _debtFreeDays,
    goal: 3000,
    unit: MeasureUnit.days,
    bonus: AchievementBonus(healthSlowerPercent: 5),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'all_skills',
    title: 'Know-it-all',
    description: 'Learn every skill to its top level.',
    measure: _skillShare,
    goal: 100,
    unit: MeasureUnit.percent,
    bonus: AchievementBonus(refillPercent: 10),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'taps_1m',
    title: 'Legend',
    description: 'Tap 1,000,000 times.',
    measure: _taps,
    goal: 1000000,
    bonus: AchievementBonus(tapPercent: 10),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'project_1',
    title: 'On time',
    description: 'Finish a project before its deadline.',
    measure: _projects,
    goal: 1,
    bonus: AchievementBonus(tapPercent: 1),
  ),
  AchievementSpec(
    id: 'projects_50',
    title: 'Reliable',
    description: 'Finish 50 projects.',
    measure: _projects,
    goal: 50,
    bonus: AchievementBonus(tapPercent: 4),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'projects_300',
    title: 'The closer',
    description: 'Finish 300 projects.',
    measure: _projects,
    goal: 300,
    bonus: AchievementBonus(tapPercent: 8),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'first_hire',
    title: 'The boss now',
    description: 'Hire your first team member.',
    measure: _team,
    goal: 1,
    bonus: AchievementBonus(refillPercent: 3),
  ),
  AchievementSpec(
    id: 'full_team',
    title: 'Dream team',
    description: 'Hire the whole team.',
    measure: _team,
    goal: 6,
    bonus: AchievementBonus(refillPercent: 10),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'first_business',
    title: 'Money while you sleep',
    description: 'Own a business.',
    measure: _businesses,
    goal: 1,
    bonus: AchievementBonus(maxEnergy: 3),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'businesses_8',
    title: 'Business empire',
    description: 'Own 8 businesses.',
    measure: _businesses,
    goal: 8,
    bonus: AchievementBonus(tapPercent: 5),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'dreams_3',
    title: 'Living a little',
    description: 'Buy 3 dreams.',
    measure: _dreams,
    goal: 3,
    bonus: AchievementBonus(maxEnergy: 3),
  ),
  AchievementSpec(
    id: 'dreams_all',
    title: 'Nothing left to want',
    description: 'Buy every dream.',
    measure: _dreams,
    goal: 12,
    bonus: AchievementBonus(healthSlowerPercent: 5),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'events_10',
    title: 'Never a dull day',
    description: 'Answer 10 life events.',
    measure: _eventsLived,
    goal: 10,
    bonus: AchievementBonus(maxEnergy: 3),
  ),
  AchievementSpec(
    id: 'family',
    title: 'Full house',
    description: 'Find the woman you love and have children.',
    measure: _family,
    goal: 1,
    unit: MeasureUnit.yesNo,
    bonus: AchievementBonus(maxEnergy: 5),
    difficulty: Difficulty.medium,
  ),
  AchievementSpec(
    id: 'deals_5',
    title: 'A nose for business',
    description: 'Win 5 deals.',
    measure: _dealsWon,
    goal: 5,
    bonus: AchievementBonus(tapPercent: 4),
    difficulty: Difficulty.hard,
  ),
  AchievementSpec(
    id: 'retired',
    title: 'Tap to freedom',
    description: 'Retire.',
    measure: _retired,
    goal: 1,
    unit: MeasureUnit.yesNo,
    bonus: AchievementBonus(happinessPerDay: lifePoint * 2 ~/ 600),
    difficulty: Difficulty.hard,
  ),
];
