import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/booster.dart';
import '../../../domain/career.dart';
import '../../../domain/game_config.dart';
import '../../../domain/life.dart';
import '../../../domain/money.dart';
import '../../../domain/scenario_rules.dart';
import '../widgets/life_bars.dart';
import 'details_dialog.dart';
import 'panel_row.dart';

const Map<String, (IconData, Color)> _looks = {
  'coffee': (Icons.coffee_rounded, Color(0xFF92400E)),
  'energy_drink': (Icons.bolt_rounded, Color(0xFF84CC16)),
  'sweets': (Icons.cake_rounded, Color(0xFFEC4899)),
  'pizza': (Icons.local_pizza_rounded, Color(0xFFF97316)),
  'vitamins': (Icons.medication_rounded, Color(0xFF10B981)),
  'spa': (Icons.spa_rounded, Color(0xFF8B5CF6)),
  'nap': (Icons.bedtime_rounded, Color(0xFF6366F1)),
  'run': (Icons.directions_run_rounded, Color(0xFFEF4444)),
  'gym': (Icons.fitness_center_rounded, Color(0xFF0EA5E9)),
  'meditate': (Icons.self_improvement_rounded, Color(0xFF14B8A6)),
  'friends': (Icons.groups_rounded, Color(0xFFF59E0B)),
  'checkup': (Icons.medical_services_rounded, Color(0xFFDC2626)),
  'mattress': (Icons.bed_rounded, Color(0xFF6366F1)),
  'coffee_machine': (Icons.coffee_maker_rounded, Color(0xFF92400E)),
  'standing_desk': (Icons.desk_rounded, Color(0xFF64748B)),
  'console': (Icons.sports_esports_rounded, Color(0xFF3B82F6)),
  'home_gym': (Icons.fitness_center_rounded, Color(0xFF0EA5E9)),
  'cat': (Icons.pets_rounded, Color(0xFFF59E0B)),
};

/// "6 h" or "3 days", for game time left.
String waitLabel(int minutes) {
  if (minutes < GameConfig.minutesPerDay) {
    return '${(minutes + 59) ~/ 60} h';
  }
  final days =
      (minutes + GameConfig.minutesPerDay - 1) ~/ GameConfig.minutesPerDay;
  return '$days ${days == 1 ? 'day' : 'days'}';
}

String _limitLabel(BoosterSpec spec) {
  final limit = spec.limit;
  if (limit == null) return '';
  final per = switch (spec.limitDays) {
    1 => 'a day',
    7 => 'a week',
    30 => 'a month',
    365 => 'a year',
    _ => 'every ${spec.limitDays} days',
  };
  return limit == 1 ? 'once $per' : '$limit $per';
}

/// What the next use of booster [spec] does, in short: "+20 energy",
/// "health 15% slower". Some help less after [uses] recent ones.
List<String> boosterEffects(BoosterSpec spec, int uses) {
  String points(int value) {
    final v = value / lifePoint;
    return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);
  }

  return [
    if (spec.napMinutes > 0)
      'no tapping for ${spec.napMinutes ~/ 60} h, 5x refill',
    if (spec.fullEnergy) 'full energy',
    if (spec.energyGains.isNotEmpty)
      '+${points(BoosterSpec.nth(spec.energyGains, uses))} energy',
    if (spec.happinessGains.isNotEmpty)
      '+${points(BoosterSpec.nth(spec.happinessGains, uses))} happiness',
    if (spec.healthCost > 0) '-${points(spec.healthCost)} health',
    if (spec.effect == TimedEffectKind.healthSlower)
      'health falls ${spec.effectPercent}% slower',
    if (spec.refillPercent > 0) 'refill +${spec.refillPercent}%',
    if (spec.healthSlowerPercent > 0)
      'health falls ${spec.healthSlowerPercent}% slower',
    if (spec.tapPercent < 0) '${spec.tapPercent}% money per tap',
    if (spec.happinessPerDay > 0)
      '+${points(spec.happinessPerDay * 30)} happiness a month',
  ];
}

/// One consumable, action or upgrade, with what it costs and whether it
/// can be used now.
class BoosterRow extends ConsumerWidget {
  const BoosterRow({required this.spec, super.key});

  final BoosterSpec spec;

  List<RowEffect> _effects(int energyCost, int uses) {
    String points(int value) {
      final v = value / lifePoint;
      return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);
    }

    RowEffect energy(String text) =>
        (icon: Icons.bolt_rounded, color: energyColor, text: text);
    RowEffect happy(String text) => (
      icon: Icons.sentiment_satisfied_rounded,
      color: happinessColor,
      text: text,
    );
    RowEffect health(String text) =>
        (icon: Icons.favorite_rounded, color: healthColor, text: text);
    return [
      if (energyCost > 0) energy('-${energyCost ~/ lifePoint}'),
      if (spec.napMinutes > 0)
        energy('5x refill, ${spec.napMinutes ~/ 60} h off'),
      if (spec.fullEnergy) energy('Full'),
      if (spec.energyGains.isNotEmpty)
        energy('+${points(BoosterSpec.nth(spec.energyGains, uses))}'),
      if (spec.refillPercent > 0) energy('+${spec.refillPercent}% refill'),
      if (spec.happinessGains.isNotEmpty)
        happy('+${points(BoosterSpec.nth(spec.happinessGains, uses))}'),
      if (spec.happinessPerDay > 0)
        happy('+${points(spec.happinessPerDay * 30)}/mo'),
      if (spec.healthCost > 0) health('-${points(spec.healthCost)}'),
      if (spec.effect == TimedEffectKind.healthSlower)
        health('${spec.effectPercent}% slower loss'),
      if (spec.healthSlowerPercent > 0)
        health('${spec.healthSlowerPercent}% slower loss'),
      if (spec.tapPercent < 0)
        (
          icon: Icons.monetization_on_rounded,
          color: AppTheme.loss,
          text: '${spec.tapPercent}% per tap',
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final id = spec.id;
    final (blocker, unlocked, price, wait, left, owned, off) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.boosterBlocker(s, id),
          engine.isBoosterUnlocked(s, id),
          engine.boosterPrice(s, id),
          engine.boosterWaitMinutes(s, id),
          engine.usesLeft(s, id),
          engine.ownsUpgrade(s, id),
          s.life.upgradesOff.contains(id),
        ),
      ),
    );
    final blockedBy = ref.watch(
      gameControllerProvider.select(
        (s) => engine.isBoosterBlocked(s, id)
            ? engine.conditionsOf(s).label
            : null,
      ),
    );
    final (icon, color) = _looks[id] ?? (Icons.star_rounded, Colors.amber);
    final upgrade = spec.kind == BoosterKind.upgrade;

    void use() {
      ref.read(gameControllerProvider.notifier).useBooster(id);
      ref.read(gameSoundsProvider).purchase();
    }

    final Widget trailing;
    if (upgrade && owned) {
      trailing = spec.switchable
          ? Switch(
              key: Key('switch-$id'),
              value: !off,
              onChanged: (_) =>
                  ref.read(gameControllerProvider.notifier).toggleUpgrade(id),
            )
          : const DoneBadge('Owned');
    } else if (blockedBy != null) {
      trailing = LockBadge(blockedBy);
    } else if (!unlocked) {
      trailing = LockBadge(careerLadder[spec.unlockRoleIndex].name);
    } else if (wait > 0) {
      trailing = LockBadge(
        'In ${waitLabel(wait)}',
        icon: Icons.schedule_rounded,
      );
    } else if (price > Money.zero) {
      trailing = PriceButton.price(
        key: Key('boost-$id'),
        price: price,
        onPressed: blocker == null ? use : null,
      );
    } else {
      trailing = FilledButton.tonal(
        key: Key('boost-$id'),
        onPressed: blocker == null ? use : null,
        child: const Text('Do it'),
      );
    }

    final uses = ref.watch(
      gameControllerProvider.select((s) => engine.recentUses(s, id)),
    );
    final energy = ref.watch(
      gameControllerProvider.select((s) => engine.boosterEnergyCost(s, id)),
    );
    final parts = [
      // The cost first, so a small phone never cuts it off.
      if (energy > 0) '-${energy ~/ lifePoint} energy',
      ...boosterEffects(spec, uses),
      if (!upgrade && left != null) '$left left',
      if (upgrade && spec.switchable && owned) off ? 'Off' : 'On',
    ];

    return PanelRow(
      key: Key('booster-$id'),
      icon: icon,
      color: color,
      dimmed: !unlocked,
      title: spec.name,
      titleNote: !upgrade && left != null ? '$left left' : null,
      subtitle: parts.isEmpty
          ? spec.description
          : capitalized(parts.join(' · ')),
      effects: parts.isEmpty ? null : _effects(energy, uses),
      trailing: trailing,
      onTap: () => showDetails(context, (context, ref) {
        final s = ref.watch(gameControllerProvider);
        final why = engine.boosterBlocker(s, id);
        final cost = engine.boosterPrice(s, id);
        final ownedNow = engine.ownsUpgrade(s, id);
        return DetailsCard(
          icon: icon,
          color: color,
          title: spec.name,
          description: spec.description,
          facts: [
            if (cost > Money.zero) ('Price', cost.format()),
            if (engine.boosterEnergyCost(s, id) > 0)
              ('Energy', '${engine.boosterEnergyCost(s, id) ~/ lifePoint}'),
            if (spec.limit != null) ('Limit', _limitLabel(spec)),
            if (spec.healthSlowerPercent > 0)
              ('Health falls', '${spec.healthSlowerPercent}% slower'),
            if (spec.refillPercent > 0)
              ('Energy refills', '${spec.refillPercent}% faster'),
            if (spec.tapPercent < 0) ('Money per tap', '${spec.tapPercent}%'),
          ],
          note: why != null && !(upgrade && ownedNow)
              ? 'Now: $why'
              : spec.priceSteadiness > 0 && cost > Money.zero
              ? 'Each one you buy makes the next one more expensive.'
              : null,
          action: upgrade && ownedNow
              ? const DoneBadge('Owned')
              : FilledButton(
                  key: const Key('details-boost'),
                  onPressed: why == null
                      ? () {
                          ref
                              .read(gameControllerProvider.notifier)
                              .useBooster(id);
                          ref.read(gameSoundsProvider).purchase();
                        }
                      : null,
                  child: Text(switch (spec.kind) {
                    BoosterKind.consumable => 'Buy',
                    BoosterKind.action => 'Do it',
                    BoosterKind.upgrade => 'Buy',
                  }),
                ),
        );
      }),
    );
  }
}
