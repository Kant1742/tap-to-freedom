import 'booster.dart';
import 'money.dart';

/// What the player spends their days on. Each category has one chosen
/// option at a time.
enum LifeCategory {
  housing('Housing'),
  food('Food'),
  healthCare('Health care'),
  holidays('Vacations');

  const LifeCategory(this.label);
  final String label;
}

/// Life metrics (energy, happiness, health) are counted in millionths of a
/// point, so slow daily changes are never lost to rounding.
const int lifePoint = 1000000;

/// One choice in a [LifeCategory], with its daily cost and effects.
///
/// Costs are per day for one person at today's prices. They started from
/// average US spending (BLS Consumer Expenditure Survey 2025), but the
/// game's pace wins where the two clash, as for food. They rise with
/// inflation and lifestyle creep.
final class LifeOptionSpec {
  const LifeOptionSpec({
    required this.id,
    required this.category,
    required this.name,
    required this.description,
    required this.costPerDay,
    this.happinessPerDay = 0,
    this.healthSpeedPercent = 100,
    this.refillPercent = 0,
    this.unlockRoleIndex = 0,
    this.farFromFamily,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final LifeCategory category;
  final String name;
  final String description;

  /// The name and description for whoever lives far from their family, if
  /// the usual ones make no sense there.
  final (String, String)? farFromFamily;
  final Money costPerDay;

  /// Happiness gained (or lost, if negative) each day, in [lifePoint]s.
  final int happinessPerDay;

  /// How fast health declines with age, in percent (100 = normal).
  final int healthSpeedPercent;

  /// Change to how fast energy refills, in percent.
  final int refillPercent;

  /// The role (index on the ladder) needed to choose it.
  final int unlockRoleIndex;
}

const int _p = lifePoint;

const List<LifeOptionSpec> defaultLifeOptions = [
  // Housing: rent and utilities.
  LifeOptionSpec(
    id: 'couch',
    category: LifeCategory.housing,
    name: "Parents' couch",
    description: 'Free, but Mom asks every day when you are moving out.',
    farFromFamily: (
      "A friend's couch",
      'Free, but his girlfriend asks every day when you are moving out.',
    ),
    costPerDay: Money.zero,
    happinessPerDay: -3 * _p ~/ 60,
    refillPercent: -10,
  ),
  LifeOptionSpec(
    id: 'shared_room',
    category: LifeCategory.housing,
    name: 'Shared room',
    description: 'About \$750 a month. Your roommate plays drums.',
    costPerDay: Money.dollars(25),
    happinessPerDay: -1 * _p ~/ 60,
  ),
  LifeOptionSpec(
    id: 'studio',
    category: LifeCategory.housing,
    name: 'Studio',
    description: 'About \$1,650 a month with bills. Small, but yours.',
    costPerDay: Money.dollars(55),
  ),
  LifeOptionSpec(
    id: 'flat',
    category: LifeCategory.housing,
    name: '2-room apartment',
    description: 'About \$2,700 a month. A real bedroom means real sleep.',
    costPerDay: Money.dollars(90),
    happinessPerDay: 15 * _p ~/ 600,
    refillPercent: 10,
    unlockRoleIndex: 3,
  ),
  LifeOptionSpec(
    id: 'house',
    category: LifeCategory.housing,
    name: 'House with a yard',
    description: 'Mortgage, tax and upkeep, about \$4,800 a month.',
    costPerDay: Money.dollars(160),
    happinessPerDay: 3 * _p ~/ 60,
    refillPercent: 20,
    unlockRoleIndex: 4,
  ),
  // Food.
  LifeOptionSpec(
    id: 'noodles',
    category: LifeCategory.food,
    name: 'Instant noodles',
    description: 'Cheap and fast. Your body keeps the receipts.',
    costPerDay: Money.dollars(16),
    happinessPerDay: -1 * _p ~/ 60,
    healthSpeedPercent: 130,
  ),
  LifeOptionSpec(
    id: 'cook',
    category: LifeCategory.food,
    name: 'Cook at home',
    description: 'Fresh groceries, about \$660 a month.',
    costPerDay: Money.dollars(22),
  ),
  LifeOptionSpec(
    id: 'eat_out',
    category: LifeCategory.food,
    name: 'Home and eating out',
    description: 'Good groceries and a restaurant twice a week.',
    costPerDay: Money.dollars(30),
    happinessPerDay: 5 * _p ~/ 600,
  ),
  LifeOptionSpec(
    id: 'meal_plan',
    category: LifeCategory.food,
    name: 'Healthy meal plan',
    description: 'Fresh, balanced meals delivered every day.',
    costPerDay: Money.dollars(45),
    healthSpeedPercent: 85,
    unlockRoleIndex: 3,
  ),
  LifeOptionSpec(
    id: 'chef',
    category: LifeCategory.food,
    name: 'Personal chef',
    description: 'Someone else cooks, and it is delicious.',
    costPerDay: Money.dollars(80),
    happinessPerDay: 2 * _p ~/ 60,
    healthSpeedPercent: 75,
    unlockRoleIndex: 4,
  ),
  // Health care.
  LifeOptionSpec(
    id: 'no_care',
    category: LifeCategory.healthCare,
    name: 'None',
    description: 'Hope nothing happens.',
    costPerDay: Money.zero,
    healthSpeedPercent: 150,
  ),
  LifeOptionSpec(
    id: 'pharmacy',
    category: LifeCategory.healthCare,
    name: 'Pharmacy',
    description: 'Painkillers, vitamins and a walk-in clinic now and then.',
    costPerDay: Money.dollars(4),
    healthSpeedPercent: 120,
  ),
  LifeOptionSpec(
    id: 'basic_insurance',
    category: LifeCategory.healthCare,
    name: 'Basic insurance',
    description: 'A bronze plan, about \$370 a month.',
    costPerDay: Money.dollars(12),
  ),
  LifeOptionSpec(
    id: 'good_insurance',
    category: LifeCategory.healthCare,
    name: 'Good insurance',
    description: 'A gold plan with checkups and a dentist.',
    costPerDay: Money.dollars(22),
    healthSpeedPercent: 75,
    unlockRoleIndex: 3,
  ),
  LifeOptionSpec(
    id: 'premium_clinic',
    category: LifeCategory.healthCare,
    name: 'Premium clinic',
    description: 'Your own doctor, on call.',
    costPerDay: Money.dollars(50),
    healthSpeedPercent: 50,
    unlockRoleIndex: 4,
  ),
  // Holidays: paid daily, the trip comes every 180 days.
  LifeOptionSpec(
    id: 'stay_home',
    category: LifeCategory.holidays,
    name: 'Stay home',
    description: 'No trips. The couch is a destination too.',
    costPerDay: Money.zero,
    happinessPerDay: -15 * _p ~/ 600,
  ),
  LifeOptionSpec(
    id: 'camping',
    category: LifeCategory.holidays,
    name: 'Camping',
    description: 'A tent, a lake and mosquitoes, about \$1,100 a year.',
    costPerDay: Money.dollars(3),
  ),
  LifeOptionSpec(
    id: 'week_away',
    category: LifeCategory.holidays,
    name: 'Week away in the US',
    description: 'A road trip or a beach week, about \$2,500 a year.',
    costPerDay: Money.dollars(7),
    happinessPerDay: 1 * _p ~/ 60,
  ),
  LifeOptionSpec(
    id: 'abroad',
    category: LifeCategory.holidays,
    name: 'Abroad twice a year',
    description: 'Passport stamps, about \$6,500 a year.',
    costPerDay: Money.dollars(18),
    happinessPerDay: 2 * _p ~/ 60,
    unlockRoleIndex: 3,
  ),
  LifeOptionSpec(
    id: 'world_tour',
    category: LifeCategory.holidays,
    name: 'World tour',
    description: 'Business class and five-star hotels.',
    costPerDay: Money.dollars(45),
    happinessPerDay: 35 * _p ~/ 600,
    unlockRoleIndex: 4,
  ),
];

/// The player's body and mind: energy, happiness and health from 0 to 100
/// (in [lifePoint]s), the life choices made, and the streaks some
/// achievements count.
final class LifeState {
  const LifeState({
    this.energy = 100 * lifePoint,
    this.happiness = 60 * lifePoint,
    this.health = 90 * lifePoint,
    this.choices = const {},
    this.exhaustionsToday = 0,
    this.dayStartWorthCents = 0,
    this.happyDays = 0,
    this.freeDays = 0,
    this.debtFreeDays = 0,
    this.debtDays = 0,
    this.happinessTrend = 0,
    this.boosterUses = const {},
    this.boosterBuys = const {},
    this.effects = const [],
    this.upgrades = const {},
    this.upgradesOff = const {},
    this.napUntilMinute = 0,
  });

  final int energy;
  final int happiness;
  final int health;

  /// The chosen option id in each category, by category name. A missing
  /// category means its first (cheapest) option.
  final Map<String, String> choices;

  /// Times energy ran out today.
  final int exhaustionsToday;

  /// Net worth when the day started, to tell whether the day paid off.
  final int dayStartWorthCents;

  /// Days in a row with happiness above 70, with passive income covering
  /// all living costs, and without debt.
  final int happyDays;
  final int freeDays;
  final int debtFreeDays;

  /// Days in debt that count toward prison. Days without debt take them
  /// back. Below zero while there is extra time for a starting loan.
  final int debtDays;

  /// How much happiness moved over the last full day, in life points.
  final int happinessTrend;

  /// When each booster was used, in game minutes, by id; only uses that
  /// still count toward a limit are kept.
  final Map<String, List<int>> boosterUses;

  /// How many times each booster was paid for in this life, by id; every
  /// time makes the next one more expensive.
  final Map<String, int> boosterBuys;

  /// Timed effects still running or not yet cleared.
  final List<TimedEffect> effects;

  /// Booster upgrades owned, and those of them switched off.
  final Set<String> upgrades;
  final Set<String> upgradesOff;

  /// No tapping until this game minute (a nap).
  final int napUntilMinute;

  LifeState copyWith({
    int? energy,
    int? happiness,
    int? health,
    Map<String, String>? choices,
    int? exhaustionsToday,
    int? dayStartWorthCents,
    int? happyDays,
    int? freeDays,
    int? debtFreeDays,
    int? debtDays,
    int? happinessTrend,
    Map<String, List<int>>? boosterUses,
    Map<String, int>? boosterBuys,
    List<TimedEffect>? effects,
    Set<String>? upgrades,
    Set<String>? upgradesOff,
    int? napUntilMinute,
  }) => LifeState(
    energy: energy ?? this.energy,
    happiness: happiness ?? this.happiness,
    health: health ?? this.health,
    choices: choices != null ? Map.unmodifiable(choices) : this.choices,
    exhaustionsToday: exhaustionsToday ?? this.exhaustionsToday,
    dayStartWorthCents: dayStartWorthCents ?? this.dayStartWorthCents,
    happyDays: happyDays ?? this.happyDays,
    freeDays: freeDays ?? this.freeDays,
    debtFreeDays: debtFreeDays ?? this.debtFreeDays,
    debtDays: debtDays ?? this.debtDays,
    happinessTrend: happinessTrend ?? this.happinessTrend,
    boosterUses: boosterUses != null
        ? Map.unmodifiable({
            for (final e in boosterUses.entries)
              e.key: List<int>.unmodifiable(e.value),
          })
        : this.boosterUses,
    boosterBuys: boosterBuys != null
        ? Map.unmodifiable(boosterBuys)
        : this.boosterBuys,
    effects: effects != null ? List.unmodifiable(effects) : this.effects,
    upgrades: upgrades != null ? Set.unmodifiable(upgrades) : this.upgrades,
    upgradesOff: upgradesOff != null
        ? Set.unmodifiable(upgradesOff)
        : this.upgradesOff,
    napUntilMinute: napUntilMinute ?? this.napUntilMinute,
  );

  @override
  bool operator ==(Object other) =>
      other is LifeState &&
      other.energy == energy &&
      other.happiness == happiness &&
      other.health == health &&
      other.choices.length == choices.length &&
      other.choices.entries.every((e) => choices[e.key] == e.value) &&
      other.exhaustionsToday == exhaustionsToday &&
      other.dayStartWorthCents == dayStartWorthCents &&
      other.happyDays == happyDays &&
      other.freeDays == freeDays &&
      other.debtFreeDays == debtFreeDays &&
      other.debtDays == debtDays &&
      other.happinessTrend == happinessTrend &&
      _sameUses(other.boosterUses, boosterUses) &&
      other.boosterBuys.length == boosterBuys.length &&
      other.boosterBuys.entries.every((e) => boosterBuys[e.key] == e.value) &&
      _sameList(other.effects, effects) &&
      other.upgrades.length == upgrades.length &&
      other.upgrades.containsAll(upgrades) &&
      other.upgradesOff.length == upgradesOff.length &&
      other.upgradesOff.containsAll(upgradesOff) &&
      other.napUntilMinute == napUntilMinute;

  static bool _sameList<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameUses(Map<String, List<int>> a, Map<String, List<int>> b) =>
      a.length == b.length &&
      a.entries.every((e) => b[e.key] != null && _sameList(e.value, b[e.key]!));

  @override
  int get hashCode => Object.hash(
    energy,
    happiness,
    health,
    Object.hashAllUnordered(
      choices.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    exhaustionsToday,
    dayStartWorthCents,
    happyDays,
    freeDays,
    debtFreeDays,
    debtDays,
    happinessTrend,
    Object.hashAllUnordered(
      boosterUses.entries.map(
        (e) => Object.hash(e.key, Object.hashAll(e.value)),
      ),
    ),
    Object.hashAllUnordered(
      boosterBuys.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAll(effects),
    Object.hashAllUnordered(upgrades),
    Object.hashAllUnordered(upgradesOff),
    napUntilMinute,
  );
}
