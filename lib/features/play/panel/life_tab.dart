import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/booster.dart';
import '../../../domain/career.dart';
import '../../../domain/life.dart';
import '../../../domain/life_event.dart';
import '../../../domain/place_rules.dart';
import '../../../domain/scenario_rules.dart';
import '../../../domain/story_rules.dart';
import '../../../domain/venture.dart';
import '../life_event_dialog.dart';
import '../widgets/life_bars.dart';
import '../widgets/scene.dart';
import 'booster_rows.dart';
import 'details_dialog.dart';
import 'panel_row.dart';
import 'venture_rows.dart';

/// How the player lives: one choice each for housing, food, health care
/// and holidays. Their daily costs are the cost of living, and they move
/// energy, happiness and health.
class LifeTab extends ConsumerWidget {
  const LifeTab({this.section = 0, super.key});

  final int section;

  static const Map<LifeCategory, (IconData, Color)> looks = {
    LifeCategory.housing: (Icons.home_rounded, Color(0xFF8B5CF6)),
    LifeCategory.food: (Icons.restaurant_rounded, Color(0xFFF97316)),
    LifeCategory.healthCare: (Icons.local_hospital_rounded, Color(0xFFEF4444)),
    LifeCategory.holidays: (Icons.beach_access_rounded, Color(0xFF0EA5E9)),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w900,
      color: Theme.of(context).colorScheme.outline,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      children: [
        if (section == 0) ...[
          const SizedBox(height: 4),
          const _Metrics(),
          for (final (title, kind) in const [
            ('QUICK BOOSTS', BoosterKind.consumable),
            ('ACTIONS', BoosterKind.action),
            ('UPGRADES', BoosterKind.upgrade),
          ]) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: Text(title, style: style),
            ),
            for (final spec in engine.boosters(kind)) BoosterRow(spec: spec),
          ],
        ],
        if (section == 2) ...[
          const VentureSection(VentureGroup.dream),
          const VentureSection(VentureGroup.dream, owned: true),
        ],
        if (section == 1) ...[
          const SizedBox(height: 4),
          const _Home(),
          const _ChildRow(),
          for (final category in LifeCategory.values) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: Text(category.label.toUpperCase(), style: style),
            ),
            for (final option in engine.lifeOptions(category))
              _OptionRow(option: option, look: looks[category]!),
          ],
        ],
      ],
    );
  }
}

/// The home as it is now, with everyone who lives there.
class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (housing, partner, kids, cat, dreams, place) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.lifeChoice(s, LifeCategory.housing).id,
          engine.hasPartner(s),
          engine.hasKidsAtHome(s),
          s.life.upgrades.contains('cat'),
          s.story.ventures,
          s.story.place,
        ),
      ),
    );
    return HomeScene(
      housingId: housing,
      partner: partner,
      kids: kids,
      cat: cat,
      dreams: dreams,
      place: place,
    );
  }
}

/// Having a child, when the player wants to. Gone once there is one, or
/// when it is too late.
class _ChildRow extends ConsumerWidget {
  const _ChildRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final child = engine.childEvent;
    final (age, partner, done, ready) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.ageYears(s),
          engine.hasPartner(s),
          s.story.flags.contains(kidsFlag),
          engine.canAskForChild(s),
        ),
      ),
    );
    if (child == null || done || age > child.maxAge) {
      return const SizedBox.shrink();
    }
    return PanelRow(
      key: const Key('child-row'),
      icon: Icons.child_friendly_rounded,
      color: const Color(0xFFEC4899),
      dimmed: !partner || age < child.minAge,
      title: 'Have a child',
      subtitle: partner
          ? 'Between ages ${child.minAge} and ${child.maxAge}'
          : 'You need to meet someone first',
      trailing: partner && age >= child.minAge
          ? FilledButton(
              key: const Key('have-child'),
              onPressed: ready
                  ? () {
                      ref.read(gameControllerProvider.notifier).askForChild();
                      unawaited(showLifeEvent(context, ref, child));
                    }
                  : null,
              child: const Text('Talk'),
            )
          : LockBadge(partner ? 'Age ${child.minAge}' : 'Single'),
    );
  }
}

/// The three metrics; each opens what moves it.
class _Metrics extends ConsumerWidget {
  const _Metrics();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final life = ref.watch(gameControllerProvider.select((s) => s.life));
    Widget chip(LifeMetric metric, IconData icon, Color color, int value) =>
        Expanded(
          child: InkWell(
            key: Key('metric-${metric.name}'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => showLifeMetric(context, metric),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: 4),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${metric.name[0].toUpperCase()}'
                        '${metric.name.substring(1)} ${points(value)}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return Row(
      children: [
        chip(LifeMetric.energy, Icons.bolt_rounded, energyColor, life.energy),
        const SizedBox(width: 6),
        chip(
          LifeMetric.happiness,
          Icons.sentiment_satisfied_rounded,
          happinessColor,
          life.happiness,
        ),
        const SizedBox(width: 6),
        chip(
          LifeMetric.health,
          Icons.favorite_rounded,
          healthColor,
          life.health,
        ),
      ],
    );
  }
}

/// What an option does, such as "+0.75 happiness a month, energy refill
/// +10%". Empty when it changes nothing.
String lifeEffects(LifeOptionSpec option) {
  final parts = [
    if (option.happinessPerDay != 0)
      '${signedPerMonth(option.happinessPerDay)} happiness a month',
    if (option.refillPercent != 0)
      'energy refill ${option.refillPercent > 0 ? '+' : ''}'
          '${option.refillPercent}%',
    if (option.healthSpeedPercent < 100)
      'health falls ${100 - option.healthSpeedPercent}% slower',
    if (option.healthSpeedPercent > 100)
      'health falls ${option.healthSpeedPercent - 100}% faster',
  ];
  return parts.join(', ');
}

class _OptionRow extends ConsumerWidget {
  const _OptionRow({required this.option, required this.look});

  final LifeOptionSpec option;
  final (IconData, Color) look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (chosen, unlocked, cost, name) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.lifeChoice(s, option.category).id == option.id,
          engine.isLifeOptionUnlocked(s, option.id),
          engine.lifeCost(s, option.id),
          engine.lifeOptionText(s, option).$1,
        ),
      ),
    );
    final hard = ref.watch(
      gameControllerProvider.select((s) => engine.conditionsOf(s)),
    );
    final blocked = hard.blockedLife.contains(option.id);
    final (icon, color) = look;
    final effects = lifeEffects(option);

    void choose() {
      ref.read(gameControllerProvider.notifier).chooseLife(option.id);
      ref.read(gameSoundsProvider).purchase();
    }

    final Widget trailing;
    if (chosen) {
      trailing = const DoneBadge('Yours');
    } else if (!unlocked) {
      trailing = LockBadge(
        blocked ? hard.label : careerLadder[option.unlockRoleIndex].name,
      );
    } else {
      trailing = FilledButton.tonal(
        key: Key('choose-${option.id}'),
        onPressed: choose,
        child: const Text('Switch'),
      );
    }

    return PanelRow(
      key: Key('life-${option.id}'),
      icon: icon,
      color: color,
      dimmed: !unlocked,
      titleColor: chosen ? color : null,
      title: '$name · ${cost.formatCompact()}/day',
      subtitle: effects.isEmpty ? 'No extra effects' : capitalized(effects),
      trailing: trailing,
      onTap: () => showDetails(context, (context, ref) {
        final s = ref.watch(gameControllerProvider);
        final isChosen = engine.lifeChoice(s, option.category).id == option.id;
        final canChoose = engine.isLifeOptionUnlocked(s, option.id);
        return DetailsCard(
          icon: icon,
          color: color,
          title: name,
          description: engine.lifeOptionText(s, option).$2,
          facts: [
            ('Cost', '${engine.lifeCost(s, option.id).format()} a day'),
            ('Effects', effects.isEmpty ? 'None' : capitalized(effects)),
          ],
          note: canChoose
              ? 'Costs rise with inflation and your lifestyle. You can '
                    'switch at any time.'
              : engine.conditionsOf(s).blockedLife.contains(option.id)
              ? 'Not possible now: ${hard.label}.'
              : 'Opens at ${careerLadder[option.unlockRoleIndex].name}.',
          action: isChosen
              ? const DoneBadge('Yours')
              : FilledButton(
                  key: const Key('details-choose'),
                  onPressed: canChoose
                      ? () {
                          ref
                              .read(gameControllerProvider.notifier)
                              .chooseLife(option.id);
                          ref.read(gameSoundsProvider).purchase();
                        }
                      : null,
                  child: const Text('Switch to this'),
                ),
        );
      }),
    );
  }
}
