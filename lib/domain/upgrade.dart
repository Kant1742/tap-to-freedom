import 'money.dart';

/// Something the player can buy, again and again, to earn more per tap.
///
/// Each kind has its own price, which rises only when that kind is bought.
final class UpgradeSpec {
  const UpgradeSpec({
    required this.id,
    required this.name,
    required this.description,
    required this.ratePerLevel,
    required this.baseCost,
    required this.costGrowthPercent,
    this.unlockRoleIndex = 0,
    this.maxLevel,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final String name;
  final String description;

  /// Extra money per tap from each level bought.
  final Money ratePerLevel;

  /// Price of the first level.
  final Money baseCost;

  /// Each level costs this percentage of the previous one (120 = +20%).
  final int costGrowthPercent;

  /// The career role, by position on the ladder, that makes this upgrade
  /// available (0 = from the start, 1 = Junior, 2 = Middle).
  final int unlockRoleIndex;

  /// The most levels that can be bought, or null for no limit. Caps keep
  /// pay per tap inside the band of each role.
  final int? maxLevel;

  /// Price of the next level when [level] levels are already owned.
  Money costAt(int level) {
    var cents = baseCost.cents;
    for (var i = 0; i < level; i++) {
      cents = cents * costGrowthPercent ~/ 100;
    }
    // Prices of $10 and more are rounded up to whole dollars.
    if (cents < 10 * Money.centsPerDollar) return Money.cents(cents);
    final dollars = (cents + Money.centsPerDollar - 1) ~/ Money.centsPerDollar;
    return Money.dollars(dollars);
  }
}

/// The upgrades in the game, cheapest first. Prices are set so that each
/// role takes the time given on `careerLadder`; check changes with
/// `dart run tool/balance_sim.dart`.
const List<UpgradeSpec> defaultUpgrades = [
  UpgradeSpec(
    id: 'microjob',
    name: 'Micro job',
    description: 'Small tasks for small money',
    ratePerLevel: Money.cents(80),
    baseCost: Money.dollars(110),
    costGrowthPercent: 136,
    maxLevel: 3,
  ),
  UpgradeSpec(
    id: 'course',
    name: 'Online course',
    description: 'Learn a new skill in the evenings',
    ratePerLevel: Money.cents(95),
    baseCost: Money.dollars(150),
    costGrowthPercent: 140,
    maxLevel: 3,
  ),
  UpgradeSpec(
    id: 'certificate',
    name: 'Certificate',
    description: 'Proof that you know your stuff',
    ratePerLevel: Money.cents(85),
    baseCost: Money.dollars(200),
    costGrowthPercent: 114,
    maxLevel: 2,
  ),
  UpgradeSpec(
    id: 'networking',
    name: 'Networking',
    description: 'Meet the people who hire',
    ratePerLevel: Money.cents(100),
    baseCost: Money.dollars(350),
    costGrowthPercent: 121,
    maxLevel: 5,
    unlockRoleIndex: 1,
  ),
  UpgradeSpec(
    id: 'mentor',
    name: 'Mentor',
    description: 'Someone senior shows you the shortcuts',
    ratePerLevel: Money.cents(105),
    baseCost: Money.dollars(440),
    costGrowthPercent: 121,
    maxLevel: 5,
    unlockRoleIndex: 1,
  ),
  UpgradeSpec(
    id: 'mba',
    name: 'MBA',
    description: 'Business school on weekends',
    ratePerLevel: Money.cents(115),
    baseCost: Money.dollars(430),
    costGrowthPercent: 129,
    maxLevel: 5,
    unlockRoleIndex: 1,
  ),
  UpgradeSpec(
    id: 'sideproject',
    name: 'Side project',
    description: 'Something of your own after hours',
    ratePerLevel: Money.cents(135),
    baseCost: Money.dollars(1200),
    costGrowthPercent: 126,
    maxLevel: 10,
    unlockRoleIndex: 2,
  ),
  UpgradeSpec(
    id: 'conference',
    name: 'Conference talks',
    description: 'Speak on stage and get noticed',
    ratePerLevel: Money.cents(135),
    baseCost: Money.dollars(1400),
    costGrowthPercent: 127,
    maxLevel: 10,
    unlockRoleIndex: 2,
  ),
  UpgradeSpec(
    id: 'leadership',
    name: 'Leadership program',
    description: 'Learn to run teams and budgets',
    ratePerLevel: Money.cents(135),
    baseCost: Money.dollars(1800),
    costGrowthPercent: 128,
    maxLevel: 9,
    unlockRoleIndex: 2,
  ),
  UpgradeSpec(
    id: 'consulting',
    name: 'Expert consulting',
    description: 'Companies pay for your advice',
    ratePerLevel: Money.cents(305),
    baseCost: Money.dollars(16000),
    costGrowthPercent: 113,
    maxLevel: 10,
    unlockRoleIndex: 3,
  ),
  UpgradeSpec(
    id: 'book',
    name: 'Published book',
    description: 'Your name on the cover',
    ratePerLevel: Money.cents(315),
    baseCost: Money.dollars(20000),
    costGrowthPercent: 113,
    maxLevel: 10,
    unlockRoleIndex: 3,
  ),
  UpgradeSpec(
    id: 'patent',
    name: 'Patent',
    description: 'You invented something useful',
    ratePerLevel: Money.cents(325),
    baseCost: Money.dollars(23000),
    costGrowthPercent: 113,
    maxLevel: 10,
    unlockRoleIndex: 3,
  ),
  UpgradeSpec(
    id: 'clients',
    name: 'Client portfolio',
    description: 'Big clients follow you',
    ratePerLevel: Money.cents(710),
    baseCost: Money.dollars(85000),
    costGrowthPercent: 123,
    maxLevel: 10,
    unlockRoleIndex: 4,
  ),
  UpgradeSpec(
    id: 'brand',
    name: 'Personal brand',
    description: 'People listen when you speak',
    ratePerLevel: Money.cents(735),
    baseCost: Money.dollars(100000),
    costGrowthPercent: 122,
    maxLevel: 10,
    unlockRoleIndex: 4,
  ),
  UpgradeSpec(
    id: 'board',
    name: 'Board seats',
    description: 'Advise other companies from the top',
    ratePerLevel: Money.cents(755),
    baseCost: Money.dollars(120000),
    costGrowthPercent: 123,
    maxLevel: 10,
    unlockRoleIndex: 4,
  ),
  UpgradeSpec(
    id: 'fundraising',
    name: 'Fundraising',
    description: 'Investors trust you with their money',
    ratePerLevel: Money.cents(2375),
    baseCost: Money.dollars(650000),
    costGrowthPercent: 129,
    maxLevel: 8,
    unlockRoleIndex: 5,
  ),
  UpgradeSpec(
    id: 'deals',
    name: 'Deal flow',
    description: 'The best deals come to you first',
    ratePerLevel: Money.cents(2310),
    baseCost: Money.dollars(840000),
    costGrowthPercent: 131,
    maxLevel: 7,
    unlockRoleIndex: 5,
  ),
  UpgradeSpec(
    id: 'advisors',
    name: 'Circle of advisors',
    description: 'Sharp people who tell you the truth',
    ratePerLevel: Money.cents(2405),
    baseCost: Money.dollars(940000),
    costGrowthPercent: 131,
    maxLevel: 7,
    unlockRoleIndex: 5,
  ),
  UpgradeSpec(
    id: 'expansion',
    name: 'Global expansion',
    description: 'Open offices around the world',
    ratePerLevel: Money.cents(3375),
    baseCost: Money.dollars(3300000),
    costGrowthPercent: 110,
    unlockRoleIndex: 6,
  ),
  UpgradeSpec(
    id: 'acquisitions',
    name: 'Acquisitions',
    description: 'Buy the competition',
    ratePerLevel: Money.cents(3445),
    baseCost: Money.dollars(4000000),
    costGrowthPercent: 110,
    unlockRoleIndex: 6,
  ),
  UpgradeSpec(
    id: 'vision',
    name: 'Big vision',
    description: 'The press quotes you, the market follows',
    ratePerLevel: Money.cents(3390),
    baseCost: Money.dollars(4600000),
    costGrowthPercent: 110,
    unlockRoleIndex: 6,
  ),
];
