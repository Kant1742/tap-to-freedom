import 'life.dart';
import 'money.dart';

/// Ways to raise energy, happiness and health: consumables bought and used
/// at once, actions that cost energy or time, and upgrades bought once.
enum BoosterKind { consumable, action, upgrade }

/// A lasting effect with an end, such as "health falls 15% slower for a
/// month".
enum TimedEffectKind {
  /// Health declines this many percent slower.
  healthSlower,

  /// Energy refills this many percent slower (a coffee crash).
  refillSlower,

  /// Taps earn this many percent more, or less (from life events).
  tapMore,
  tapLess,
}

/// A timed effect started by a booster.
final class TimedEffect {
  const TimedEffect({
    required this.kind,
    required this.percent,
    required this.untilMinute,
  });

  final TimedEffectKind kind;
  final int percent;

  /// The game minute the effect ends.
  final int untilMinute;

  @override
  bool operator ==(Object other) =>
      other is TimedEffect &&
      other.kind == kind &&
      other.percent == percent &&
      other.untilMinute == untilMinute;

  @override
  int get hashCode => Object.hash(kind, percent, untilMinute);
}

/// One booster and everything it does. Amounts of energy, happiness and
/// health are in [lifePoint]s.
final class BoosterSpec {
  const BoosterSpec({
    required this.id,
    required this.kind,
    required this.name,
    required this.description,
    this.price = Money.zero,
    this.unlockRoleIndex = 0,
    this.limit,
    this.limitDays = 1,
    this.energyCost = 0,
    this.priceSteadiness = 0,
    this.energyGains = const [],
    this.fullEnergy = false,
    this.happinessGains = const [],
    this.healthCost = 0,
    this.effect,
    this.effectPercent = 0,
    this.effectMinutes = 0,
    this.napMinutes = 0,
    this.refillPercent = 0,
    this.happinessPerDay = 0,
    this.healthSlowerPercent = 0,
    this.tapPercent = 0,
    this.costPerDay = Money.zero,
    this.switchable = false,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final BoosterKind kind;
  final String name;
  final String description;
  final Money price;
  final int unlockRoleIndex;

  /// How slowly the price climbs with every purchase: it doubles after about
  /// 0.4 times this many, and is 4 times as high after this many. About as
  /// many as can be used in 90 days, so the price keeps up with a career.
  /// 0 for a price that only follows inflation.
  final int priceSteadiness;

  /// What it costs after [bought] purchases, before inflation.
  Money priceAfter(int bought, [Money? base]) {
    final start = base ?? price;
    final steady = priceSteadiness;
    if (steady == 0) return start;
    final part = steady + bought;
    return Money.cents(start.cents * part * part ~/ (steady * steady));
  }

  /// How many times it can be used per [limitDays] (a calendar day when 1,
  /// otherwise the last [limitDays] days); null for no limit. Upgrades are
  /// bought once.
  final int? limit;
  final int limitDays;

  /// Energy it takes to do (actions).
  final int energyCost;

  /// Energy gained by the first, second, ... use within [limitDays]; repeats
  /// past the list use the last value.
  final List<int> energyGains;

  /// Fills energy to the top.
  final bool fullEnergy;

  /// Happiness gained by the first, second, ... use within [limitDays].
  final List<int> happinessGains;

  /// Health lost on each use.
  final int healthCost;

  /// A timed effect each use starts, its strength and length in game
  /// minutes.
  final TimedEffectKind? effect;
  final int effectPercent;
  final int effectMinutes;

  /// No tapping for this many game minutes, while energy refills faster.
  final int napMinutes;

  // Upgrades, while owned (and switched on).

  /// Faster energy refill, in percent.
  final int refillPercent;
  final int happinessPerDay;

  /// Slower health decline, in percent.
  final int healthSlowerPercent;

  /// More money per tap, in percent; less when negative.
  final int tapPercent;

  /// A running cost, like a pet's food, added to the cost of living.
  final Money costPerDay;

  /// Whether the player can switch it off and on again.
  final bool switchable;

  /// The gain for the recent use number [index] (0 = first).
  static int nth(List<int> gains, int index) => gains.isEmpty
      ? 0
      : gains[index < gains.length ? index : gains.length - 1];
}

const int _p = lifePoint;
const int _day = 24 * 60;

/// Ids the engine treats specially.
const String coffeeId = 'coffee';
const String coffeeMachineId = 'coffee_machine';
const String gymId = 'gym';
const String homeGymId = 'home_gym';
const String napId = 'nap';

const List<BoosterSpec> defaultBoosters = [
  // Consumables.
  BoosterSpec(
    id: coffeeId,
    kind: BoosterKind.consumable,
    name: 'Coffee',
    description:
        'A quick lift. The second and third cups help less, and a crash '
        'slows energy refill by 25% for a day and a half.',
    price: Money.dollars(20),
    priceSteadiness: 40,
    limit: 3,
    limitDays: 7,
    energyGains: [20 * _p, 12 * _p, 6 * _p],
    effect: TimedEffectKind.refillSlower,
    effectPercent: 25,
    effectMinutes: 36 * 60,
  ),
  BoosterSpec(
    id: 'energy_drink',
    kind: BoosterKind.consumable,
    name: 'Energy drink',
    description: 'A big jolt of energy. Your heart is not a fan.',
    price: Money.dollars(25),
    priceSteadiness: 13,
    limit: 1,
    limitDays: 7,
    energyGains: [30 * _p],
    healthCost: 35 * _p ~/ 100,
  ),
  BoosterSpec(
    id: 'sweets',
    kind: BoosterKind.consumable,
    name: 'Candy',
    description: 'Sugar makes you happy, a bit less with every piece.',
    price: Money.dollars(12),
    priceSteadiness: 40,
    limit: 3,
    limitDays: 7,
    happinessGains: [3 * _p ~/ 10, 15 * _p ~/ 100, 5 * _p ~/ 100],
    healthCost: 14 * _p ~/ 100,
  ),
  BoosterSpec(
    id: 'pizza',
    kind: BoosterKind.consumable,
    name: 'Pizza night',
    description: 'Greasy, cheesy and worth it.',
    price: Money.dollars(60),
    priceSteadiness: 13,
    unlockRoleIndex: 1,
    limit: 1,
    limitDays: 7,
    happinessGains: [3 * _p],
    healthCost: 20 * _p ~/ 100,
  ),
  BoosterSpec(
    id: 'vitamins',
    kind: BoosterKind.consumable,
    name: 'Vitamins',
    description: 'A six-month supply. Health falls 10% slower while it lasts.',
    price: Money.dollars(90),
    priceSteadiness: 2,
    effect: TimedEffectKind.healthSlower,
    effectPercent: 10,
    effectMinutes: 180 * _day,
  ),
  BoosterSpec(
    id: 'spa',
    kind: BoosterKind.consumable,
    name: 'Spa day',
    description: 'Massage, sauna, silence. You come back a new person.',
    price: Money.dollars(400),
    priceSteadiness: 3,
    unlockRoleIndex: 3,
    limit: 1,
    limitDays: 30,
    fullEnergy: true,
    happinessGains: [6 * _p],
  ),
  // Actions.
  BoosterSpec(
    id: napId,
    kind: BoosterKind.action,
    name: 'Sleep in',
    description:
        'A lazy day and a half in bed: no tapping, but energy refills 5 times '
        'as fast.',
    limit: 1,
    limitDays: 30,
    napMinutes: 36 * 60,
  ),
  BoosterSpec(
    id: 'run',
    kind: BoosterKind.action,
    name: 'Go for a run',
    description: 'Nobody enjoys it, but health falls 15% slower for a month.',
    limit: 3,
    limitDays: 30,
    energyCost: 15 * _p,
    effect: TimedEffectKind.healthSlower,
    effectPercent: 15,
    effectMinutes: 30 * _day,
  ),
  BoosterSpec(
    id: gymId,
    kind: BoosterKind.action,
    name: 'Gym session',
    description: 'Lift things, feel good: health falls 25% slower for a month.',
    price: Money.dollars(40),
    priceSteadiness: 9,
    limit: 3,
    limitDays: 30,
    energyCost: 25 * _p,
    happinessGains: [5 * _p ~/ 10],
    effect: TimedEffectKind.healthSlower,
    effectPercent: 25,
    effectMinutes: 30 * _day,
  ),
  BoosterSpec(
    id: 'meditate',
    kind: BoosterKind.action,
    name: 'Meditate',
    description: 'Breathe in, breathe out. Health falls 5% slower for a month.',
    limit: 1,
    limitDays: 7,
    energyCost: 5 * _p,
    happinessGains: [_p],
    effect: TimedEffectKind.healthSlower,
    effectPercent: 5,
    effectMinutes: 30 * _day,
  ),
  BoosterSpec(
    id: 'friends',
    kind: BoosterKind.action,
    name: 'See friends',
    description: 'Drinks, stories and laughs.',
    price: Money.dollars(60),
    priceSteadiness: 9,
    limit: 3,
    limitDays: 30,
    energyCost: 10 * _p,
    happinessGains: [2 * _p],
  ),
  BoosterSpec(
    id: 'checkup',
    kind: BoosterKind.action,
    name: 'Checkup',
    description:
        'The doctor catches problems early: health falls 20% slower for '
        'a year.',
    price: Money.dollars(300),
    priceSteadiness: 2,
    limit: 1,
    limitDays: 365,
    effect: TimedEffectKind.healthSlower,
    effectPercent: 20,
    effectMinutes: 365 * _day,
  ),
  // Upgrades.
  BoosterSpec(
    id: 'mattress',
    kind: BoosterKind.upgrade,
    name: 'Good mattress',
    description: 'Real sleep at last: energy refills 10% faster.',
    price: Money.dollars(800),
    refillPercent: 10,
  ),
  BoosterSpec(
    id: coffeeMachineId,
    kind: BoosterKind.upgrade,
    name: 'Coffee machine',
    description: 'Coffee costs 80% less and no longer makes you crash.',
    price: Money.dollars(300),
    unlockRoleIndex: 1,
  ),
  BoosterSpec(
    id: 'standing_desk',
    kind: BoosterKind.upgrade,
    name: 'Standing desk',
    description:
        'Better for your body, worse for your typing. You sleep better and '
        'stay healthier, but work is a bit slower. Switch it off any time.',
    price: Money.dollars(500),
    refillPercent: 10,
    healthSlowerPercent: 20,
    tapPercent: -5,
    switchable: true,
  ),
  BoosterSpec(
    id: 'console',
    kind: BoosterKind.upgrade,
    name: 'Game console',
    description: 'One more match. +0.25 happiness a month.',
    price: Money.dollars(400),
    happinessPerDay: 5 * _p ~/ 600,
  ),
  BoosterSpec(
    id: homeGymId,
    kind: BoosterKind.upgrade,
    name: 'Home gym',
    description: 'Gym sessions are free and take only 15 energy.',
    price: Money.dollars(1500),
    unlockRoleIndex: 2,
  ),
  BoosterSpec(
    id: 'cat',
    kind: BoosterKind.upgrade,
    name: 'Cat',
    description:
        'Ignores you lovingly. +0.75 happiness a month; food and litter '
        'add a little to your living costs.',
    price: Money.dollars(1000),
    unlockRoleIndex: 1,
    happinessPerDay: 15 * _p ~/ 600,
    costPerDay: Money.dollars(3),
  ),
];
