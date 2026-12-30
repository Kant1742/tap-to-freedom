import 'money.dart';

enum SkillGroup { investing, life }

/// Something the player learns, level by level, for game money.
final class SkillSpec {
  const SkillSpec({
    required this.id,
    required this.name,
    required this.effect,
    required this.group,
    required this.baseCost,
    this.costGrowthPercent = 160,
    this.maxLevel = 10,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final String name;

  /// What each level does, for the player.
  final String effect;
  final SkillGroup group;
  final Money baseCost;
  final int costGrowthPercent;
  final int maxLevel;

  /// Price of the next level when [level] levels are learned.
  Money costAt(int level) {
    var cents = baseCost.cents;
    for (var i = 0; i < level; i++) {
      cents = cents * costGrowthPercent ~/ 100;
    }
    final dollars = (cents + Money.centsPerDollar - 1) ~/ Money.centsPerDollar;
    return Money.dollars(dollars);
  }
}

const List<SkillSpec> defaultSkills = [
  SkillSpec(
    id: 'stocks',
    name: 'Stocks',
    effect: 'Better picks: more growth, smaller swings. Level 5 opens Stocks and Dividend stocks.',
    group: SkillGroup.investing,
    baseCost: Money.dollars(400),
  ),
  SkillSpec(
    id: 'bonds',
    name: 'Bonds',
    effect: 'More interest, fewer defaults. Level 3 opens Bonds.',
    group: SkillGroup.investing,
    baseCost: Money.dollars(320),
  ),
  SkillSpec(
    id: 'etf',
    name: 'ETFs',
    effect: 'Cheaper funds: +0.2% a year per level. Level 3 opens ETFs.',
    group: SkillGroup.investing,
    baseCost: Money.dollars(320),
  ),
  SkillSpec(
    id: 'options',
    name: 'Options',
    effect:
        'Lower chance of options expiring worthless. Level 10 opens Options.',
    group: SkillGroup.investing,
    baseCost: Money.dollars(600),
  ),
  SkillSpec(
    id: 'crypto',
    name: 'Crypto',
    effect: 'More good years, lower chance of losing it all. Level 10 opens Crypto.',
    group: SkillGroup.investing,
    baseCost: Money.dollars(480),
  ),
  SkillSpec(
    id: 'focus',
    name: 'Focus',
    effect: '+5% money per tap per level.',
    group: SkillGroup.life,
    baseCost: Money.dollars(200),
    costGrowthPercent: 170,
  ),
  SkillSpec(
    id: 'frugality',
    name: 'Frugality',
    effect: '-3% living costs per level.',
    group: SkillGroup.life,
    baseCost: Money.dollars(200),
    costGrowthPercent: 170,
  ),
  SkillSpec(
    id: 'negotiation',
    name: 'Negotiation',
    effect: '+10% gig pay per level.',
    group: SkillGroup.life,
    baseCost: Money.dollars(160),
    costGrowthPercent: 170,
  ),
  SkillSpec(
    id: 'relationships',
    name: 'Relationships',
    effect: 'The woman you love makes you 10% happier per level.',
    group: SkillGroup.life,
    baseCost: Money.dollars(240),
  ),
  SkillSpec(
    id: 'parenting',
    name: 'Parenting',
    effect: 'Children cost 5% less and bring 10% more joy per level.',
    group: SkillGroup.life,
    baseCost: Money.dollars(240),
  ),
  SkillSpec(
    id: 'tax',
    name: 'Tax knowledge',
    effect: '+3% business income per level, legally.',
    group: SkillGroup.life,
    baseCost: Money.dollars(240),
  ),
];
