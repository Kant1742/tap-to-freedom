import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../domain/scenario.dart';
import '../../domain/scenario_rules.dart';
import 'welcome.dart';
import '../../l10n/tr.dart';

/// The icon and colour of scenario [id].
(IconData, Color) scenarioLook(String id) => switch (id) {
  'early_retirement' => (Icons.beach_access_rounded, const Color(0xFF0891B2)),
  'first_million' => (Icons.diamond_rounded, const Color(0xFF7C3AED)),
  'student_debt' => (Icons.school_rounded, const Color(0xFFDC2626)),
  'young_father' => (Icons.child_friendly_rounded, const Color(0xFFDB2777)),
  'happy_years' => (Icons.wb_sunny_rounded, const Color(0xFFEA8A00)),
  'late_start' => (Icons.replay_rounded, const Color(0xFF475569)),
  'war' => (Icons.public_off_rounded, const Color(0xFF7F1D1D)),
  'invaded' => (Icons.crisis_alert_rounded, const Color(0xFF9A3412)),
  'laid_off' => (Icons.work_off_rounded, const Color(0xFF6B7280)),
  'pandemic' => (Icons.masks_rounded, const Color(0xFF0F766E)),
  'hyperinflation' => (
    Icons.local_fire_department_rounded,
    const Color(0xFFC2410C),
  ),
  'replaced' => (Icons.smart_toy_rounded, const Color(0xFF4338CA)),
  'weak_heart' => (Icons.monitor_heart_rounded, const Color(0xFFBE123C)),
  _ => (Icons.eco_rounded, const Color(0xFF16A34A)),
};

/// The first screen of a new life: the scenarios by level, with their goals.
/// Choosing one opens its story; the life starts from there. Levels not open
/// yet show what waits there.
class ScenarioPicker extends ConsumerWidget {
  const ScenarioPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final scenarios = engine.config.scenarios;
    final reached = ref.watch(
      gameControllerProvider.select((s) => s.story.goalsReached),
    );
    final open = engine.openLevel(reached);
    final theme = Theme.of(context);
    return ColoredBox(
      key: const Key('scenario-picker'),
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          children: [
            Text(
              tr('Choose your life'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                'Reach the goal in time to gain experience for your next '
                'life. Miss it, and this life is over.',
              ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            for (var level = 1; level <= scenarioLevels; level++) ...[
              _LevelHeader(level, openLevel: open),
              for (final s in scenarios.where((s) => s.level == level))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: level <= open
                      ? _ScenarioCard(s, reached: reached.contains(s.id))
                      : _LockedCard(s),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Starts a level, and says how to open it or the next one.
class _LevelHeader extends StatelessWidget {
  const _LevelHeader(this.level, {required this.openLevel});

  final int level;
  final int openLevel;

  @override
  Widget build(BuildContext context) {
    final locked = level > openLevel;
    final colors = Theme.of(context).colorScheme;
    final hint = locked
        ? tr('Reach any level {level} goal to open.', {'level': level - 1})
        : level == openLevel && level < scenarioLevels
        ? tr('Reach any goal here to open level {level}.', {'level': level + 1})
        : null;
    return Padding(
      key: Key('level-$level'),
      padding: EdgeInsets.fromLTRB(4, level == 1 ? 0 : 10, 4, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Level {level}', {'level': level}),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          if (hint != null)
            Text(hint, style: TextStyle(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// A scenario of a level that is not open yet.
class _LockedCard extends StatelessWidget {
  const _LockedCard(this.scenario);

  final ScenarioSpec scenario;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: Key('locked-${scenario.id}'),
      color: colors.surfaceContainerHigh,
      child: _CardRow(
        icon: Icons.lock_rounded,
        iconLabel: tr('Locked'),
        iconColor: colors.onSurfaceVariant,
        circleColor: colors.outlineVariant,
        title: Text(
          tr(scenario.name),
          style: _nameStyle.copyWith(color: colors.onSurfaceVariant),
        ),
        line: Text(
          tr(scenario.tagline),
          style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
        ),
      ),
    );
  }
}

const TextStyle _nameStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w900,
);

/// A low row: the icon centered next to a title and one line.
class _CardRow extends StatelessWidget {
  const _CardRow({
    required this.icon,
    required this.iconColor,
    required this.circleColor,
    required this.title,
    required this.line,
    this.iconLabel,
  });

  final IconData icon;
  final Color iconColor;
  final Color circleColor;
  final Widget title;
  final Widget line;
  final String? iconLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: circleColor,
            child: Icon(
              icon,
              color: iconColor,
              size: 21,
              semanticLabel: iconLabel,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, line],
            ),
          ),
        ],
      ),
    );
  }
}

/// A scenario to choose: its name, reward and goal. Its story follows on the
/// next page.
class _ScenarioCard extends ConsumerWidget {
  const _ScenarioCard(this.scenario, {required this.reached});

  final ScenarioSpec scenario;
  final bool reached;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (icon, color) = scenarioLook(scenario.id);
    final reward = experiencePerTap(
      scenario.stars,
      ref.watch(gameEngineProvider).config,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('scenario-${scenario.id}'),
        onTap: () => ref
            .read(gameControllerProvider.notifier)
            .chooseScenario(scenario.id),
        child: _CardRow(
          icon: icon,
          iconColor: Colors.white,
          circleColor: color,
          title: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(child: Text(tr(scenario.name), style: _nameStyle)),
                    if (reached) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.check_circle_rounded,
                        key: Key('reached-${scenario.id}'),
                        size: 18,
                        color: AppTheme.gain,
                        semanticLabel: tr('Goal reached before'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                reward,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.gain,
                ),
              ),
            ],
          ),
          line: Text(
            scenario.goalText,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// A scenario's goal and what reaching it gives to the next life.
class GoalLine extends ConsumerWidget {
  const GoalLine({required this.scenario, this.large = false, super.key});

  final ScenarioSpec scenario;

  /// Centered and bigger, for the story window.
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reward = experiencePerTap(
      scenario.stars,
      ref.watch(gameEngineProvider).config,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${scenario.goalText}  '),
          // One piece, so the reward never splits over two lines.
          if (scenario.hasGoal)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Text(
                reward,
                style: TextStyle(
                  fontSize: large ? 16 : 13,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.gain,
                ),
              ),
            ),
        ],
      ),
      textAlign: large ? TextAlign.center : TextAlign.start,
      semanticsLabel: tr('Goal: {goal}. Reward: {reward}.', {
        'goal': scenario.goalText,
        'reward': reward,
      }),
      style: TextStyle(
        fontSize: large ? 17 : 14,
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
