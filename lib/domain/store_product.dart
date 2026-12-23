import 'money.dart';

/// Something sold for real money in the app store. The price is set in the
/// store (Google Play Console, App Store Connect), not here.
final class StoreProductSpec {
  const StoreProductSpec({
    required this.id,
    required this.title,
    required this.description,
    required this.flavor,
    required this.consumable,
    this.cashPercent = 0,
    this.minCash = Money.zero,
    this.perk,
  });

  /// Product id, the same in both stores. Never change it once released.
  final String id;
  final String title;
  final String description;

  /// A funny line about the item, shown in italics.
  final String flavor;

  /// Consumables can be bought again and again; the others once, and can be
  /// restored on a new phone.
  final bool consumable;

  /// In-game cash granted, as a percentage of the player's net worth (cash
  /// plus bank deposit) at the moment of purchase, but at least [minCash].
  final int cashPercent;
  final Money minCash;

  /// The cash this purchase would grant to a player worth [netWorth].
  Money cashFor(Money netWorth) {
    if (cashPercent == 0) return Money.zero;
    final base = netWorth.isNegative ? Money.zero : netWorth;
    final cash = Money.cents(base.cents * cashPercent ~/ 100);
    return cash > minCash ? cash : minCash;
  }

  /// Lasting bonus granted by the purchase, if any.
  final String? perk;
}

/// Perk that doubles all tap income.
const String doubleIncomePerk = 'double_income';

/// Perk of the Boss's cousin: a promotion and 50% more tap income.
const String bossCousinPerk = 'boss_cousin';

const List<StoreProductSpec> storeProducts = [
  StoreProductSpec(
    id: 'cash_small',
    title: 'Pocket money',
    description: r'Cash worth 50% of your net worth (at least $500).',
    flavor: "Grandma slipped it into your pocket. Don't tell Mom.",
    consumable: true,
    cashPercent: 50,
    minCash: Money.dollars(500),
  ),
  StoreProductSpec(
    id: 'cash_large',
    title: 'Inheritance',
    description: r'Cash worth 250% of your net worth (at least $5,000).',
    flavor: 'I am an African prince and need to stash my millions of dollars.',
    consumable: true,
    cashPercent: 250,
    minCash: Money.dollars(5000),
  ),
  StoreProductSpec(
    id: 'golden_briefcase',
    title: 'Golden briefcase',
    description: 'Double all money from tapping, forever.',
    flavor: "It's not heavy. It's full of opportunities.",
    consumable: false,
    perk: doubleIncomePerk,
  ),
  StoreProductSpec(
    id: 'boss_cousin',
    title: "Boss's cousin",
    description:
        'You are promoted to the next role right away, and your tap income '
        'rises by 50% for good. Can be bought only once.',
    flavor: 'I love nepotism.',
    consumable: false,
    perk: bossCousinPerk,
  ),
];

/// A reward for watching an ad, ready again after a cool-down.
final class AdRewardSpec {
  const AdRewardSpec({
    required this.id,
    required this.title,
    required this.description,
    required this.flavor,
  });

  final String id;
  final String title;
  final String description;
  final String flavor;
}

const String inTheZoneAd = 'in_the_zone';
const String luckyCoinAd = 'lucky_coin';

const List<AdRewardSpec> adRewards = [
  AdRewardSpec(
    id: inTheZoneAd,
    title: 'In the zone',
    description: 'Your tap income doubles for 30 seconds.',
    flavor: 'Headphones on, phone face down.',
  ),
  AdRewardSpec(
    id: luckyCoinAd,
    title: 'Lucky coin',
    description: 'Cash worth 500 taps plus a day of passive income, now.',
    flavor: 'Found it on the sidewalk. Heads, you win.',
  ),
];

AdRewardSpec? adRewardById(String id) {
  for (final a in adRewards) {
    if (a.id == id) return a;
  }
  return null;
}

StoreProductSpec? storeProductById(String id) {
  for (final p in storeProducts) {
    if (p.id == id) return p;
  }
  return null;
}
