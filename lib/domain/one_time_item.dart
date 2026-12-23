import 'money.dart';

/// Something bought once that keeps helping: each raises all tap income by
/// a percentage.
final class OneTimeItemSpec {
  const OneTimeItemSpec({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.tapBonusPercent,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final String name;
  final String description;

  /// Price while no other item is owned. Each item bought multiplies the
  /// price of the rest (see `GameConfig.itemPriceGrowthPercent`).
  final Money cost;

  /// Extra tap income, in percent of the income before items.
  final int tapBonusPercent;
}

/// One-time items, smallest bonus first.
const List<OneTimeItemSpec> defaultItems = [
  OneTimeItemSpec(
    id: 'chair',
    name: 'Ergonomic chair',
    description: 'Work longer without a sore back.',
    cost: Money.dollars(350),
    tapBonusPercent: 10,
  ),
  OneTimeItemSpec(
    id: 'headphones',
    name: 'Noise-cancelling headphones',
    description: 'Focus anywhere.',
    cost: Money.dollars(6000),
    tapBonusPercent: 15,
  ),
  OneTimeItemSpec(
    id: 'laptop',
    name: 'Better laptop',
    description: 'No more waiting for it to wake up.',
    cost: Money.dollars(2500),
    tapBonusPercent: 20,
  ),
  OneTimeItemSpec(
    id: 'internet',
    name: 'Fast internet',
    description: 'Upload work in seconds.',
    cost: Money.dollars(6000),
    tapBonusPercent: 25,
  ),
];
