import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/booster.dart';
import '../../../domain/career.dart';
import '../../../domain/child.dart';
import '../../../domain/game_engine.dart';
import '../../../domain/game_state.dart';
import '../../../domain/life.dart';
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      children: [
        if (section == 0) ...[
          for (final (title, kind) in const [
            ('Quick boosts', BoosterKind.consumable),
            ('Things to do', BoosterKind.action),
            ('Things to own', BoosterKind.upgrade),
          ])
            PanelCard(
              title: title,
              children: [
                for (final spec in engine.boosters(kind))
                  BoosterRow(spec: spec),
              ],
            ),
          const _Metrics(),
        ],
        if (section == 2) ...[
          const VentureSection(VentureGroup.dream),
          const VentureSection(VentureGroup.dream, owned: true),
        ],
        if (section == 1) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: const _Home(),
          ),
          const SizedBox(height: 14),
          const _Kids(),
          for (final category in LifeCategory.values)
            PanelCard(
              title: category.label,
              children: [
                for (final option in engine.lifeOptions(category))
                  _OptionRow(option: option, look: looks[category]!),
              ],
            ),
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
    // The ages as text, which is the same while nobody has a birthday.
    final (housing, partner, kids, cat, dreams, place) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.lifeChoice(s, LifeCategory.housing).id,
          engine.hasPartner(s),
          engine
              .kidsAtHome(s)
              .map((c) => engine.childAge(s, c).floor())
              .join(' '),
          s.life.upgrades.contains('cat'),
          s.story.ventures,
          s.story.place,
        ),
      ),
    );
    return HomeScene(
      housingId: housing,
      partner: partner,
      kids: [
        for (final age in kids.split(' '))
          if (age.isNotEmpty) int.parse(age),
      ],
      cat: cat,
      dreams: dreams,
      place: place,
    );
  }
}

/// The children, and having one when the player wants to. Gone when there
/// are none and it is too late.
class _Kids extends ConsumerWidget {
  const _Kids();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final spec = engine.childEvent;
    // All but the ages, which change only once a year.
    final (age, partner, children, feelings, ready, waiting, _) = ref.watch(
      gameControllerProvider.select(
        (s) => (
          engine.ageYears(s),
          engine.hasPartner(s),
          s.story.children,
          s.story.answers.length,
          engine.canAskForChild(s),
          s.story.pendingEvent != null,
          s.story.children.map((c) => engine.childAge(s, c).floor()).join(' '),
        ),
      ),
    );
    final s = ref.read(gameControllerProvider);
    final canHaveMore =
        spec != null && age <= spec.maxAge && children.length < Child.most;
    if (children.isEmpty && !canHaveMore) return const SizedBox.shrink();
    return PanelCard(
      title: children.isEmpty ? null : 'Your kids',
      children: [
        for (final (i, child) in children.indexed) _kid(engine, s, i, child),
        if (canHaveMore)
          PanelRow(
            key: const Key('child-row'),
            icon: Icons.child_friendly_rounded,
            color: const Color(0xFFEC4899),
            dimmed: !partner || age < spec.minAge,
            title: children.isEmpty ? 'Have a child' : 'Have another child',
            subtitle: !partner
                ? 'You need to meet someone first'
                : ready || age < spec.minAge
                ? 'Between ages ${spec.minAge} and ${spec.maxAge}'
                : waiting
                ? 'Something else waits for your answer'
                : 'When ${children.last.name} is a year old',
            trailing: partner && age >= spec.minAge
                ? FilledButton(
                    key: const Key('have-child'),
                    onPressed: ready ? () => _talk(context, ref) : null,
                    child: const Text('Talk'),
                  )
                : LockBadge(partner ? 'Age ${spec.minAge}' : 'Single'),
          ),
      ],
    );
  }

  static void _talk(BuildContext context, WidgetRef ref) {
    ref.read(gameControllerProvider.notifier).askForChild();
    final event = ref
        .read(gameEngineProvider)
        .pendingEvent(ref.read(gameControllerProvider));
    if (event != null) unawaited(showLifeEvent(context, ref, event));
  }

  static Widget _kid(GameEngine engine, GameState s, int index, Child child) {
    final age = engine.childAge(s, child).floor();
    final home = engine.kidsAtHome(s).contains(child);
    final (feeling, icon, color) = switch (engine.childResentment(s, index)) {
      0 => ('Close to you', Icons.favorite_rounded, AppTheme.gain),
      1 => (
        'A little hurt',
        Icons.sentiment_neutral_rounded,
        const Color(0xFFF97316),
      ),
      < 5 => (
        'Resents you',
        Icons.sentiment_dissatisfied_rounded,
        AppTheme.loss,
      ),
      _ => ('Wants no contact', Icons.heart_broken_rounded, AppTheme.loss),
    };
    final where = home ? 'At home' : 'Moved out';
    return PanelRow(
      key: Key('kid-$index'),
      icon: child.isGirl ? Icons.face_3_rounded : Icons.face_rounded,
      color: child.isGirl ? const Color(0xFFEC4899) : const Color(0xFF0EA5E9),
      title: child.name,
      titleNote: age == 0 ? 'newborn' : 'age $age',
      subtitle: '$feeling, ${where.toLowerCase()}',
      effects: [
        (icon: icon, color: color, text: feeling),
        (icon: null, color: color, text: where),
      ],
    );
  }
}

/// What moves energy, happiness and health, one window each.
class _Metrics extends StatelessWidget {
  const _Metrics();

  @override
  Widget build(BuildContext context) => PanelCard(
    title: 'How they work',
    children: [
      for (final (metric, icon, color, text) in const [
        (
          LifeMetric.energy,
          Icons.bolt_rounded,
          energyColor,
          'Each tap costs some',
        ),
        (
          LifeMetric.happiness,
          Icons.sentiment_satisfied_rounded,
          happinessColor,
          'Changes your pay per tap',
        ),
        (
          LifeMetric.health,
          Icons.favorite_rounded,
          healthColor,
          'At zero, life is over',
        ),
      ])
        PanelRow(
          key: Key('metric-${metric.name}'),
          icon: icon,
          color: color,
          title: capitalized(metric.name),
          subtitle: text,
          onTap: () => showLifeMetric(context, metric),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
    ],
  );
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
      highlighted: chosen,
      title: name,
      subtitle: '${cost.formatCompact()} a day, $effects',
      effects: [
        (icon: null, color: null, text: '${cost.formatCompact()}/day'),
        if (option.happinessPerDay != 0)
          (
            icon: Icons.sentiment_satisfied_rounded,
            color: happinessColor,
            text: '${signedPerMonth(option.happinessPerDay)}/mo',
          ),
        if (option.refillPercent != 0)
          (
            icon: Icons.bolt_rounded,
            color: energyColor,
            text:
                '${option.refillPercent > 0 ? '+' : ''}'
                '${option.refillPercent}%',
          ),
        if (option.healthSpeedPercent != 100)
          (
            icon: Icons.favorite_rounded,
            color: healthColor,
            text: option.healthSpeedPercent < 100
                ? '${100 - option.healthSpeedPercent}% slower loss'
                : '${option.healthSpeedPercent - 100}% faster loss',
          ),
      ],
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
