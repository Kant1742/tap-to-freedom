import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../domain/scenario.dart';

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

/// The first screen of a new life: every scenario with its goal. Choosing
/// one opens its story; the life starts from there.
class ScenarioPicker extends ConsumerWidget {
  const ScenarioPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scenarios = ref.watch(gameEngineProvider).config.scenarios;
    final reached = ref.watch(
      gameControllerProvider.select((s) => s.story.goalsReached),
    );
    final theme = Theme.of(context);
    return ColoredBox(
      key: const Key('scenario-picker'),
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          children: [
            const Text(
              'Choose your life',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              'Reach its goal to earn stars for your next life.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            for (final hard in [false, true]) ...[
              if (hard)
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 12, 4, 10),
                  child: Text(
                    'Hard times',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ),
              for (final s in scenarios.where((s) => s.isHard == hard))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ScenarioCard(s, reached: reached.contains(s.id)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScenarioCard extends ConsumerWidget {
  const _ScenarioCard(this.scenario, {required this.reached});

  final ScenarioSpec scenario;
  final bool reached;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (icon, color) = scenarioLook(scenario.id);
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('scenario-${scenario.id}'),
        onTap: () => ref
            .read(gameControllerProvider.notifier)
            .chooseScenario(scenario.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color,
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            scenario.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (reached) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.check_circle_rounded,
                            key: Key('reached-${scenario.id}'),
                            size: 20,
                            color: AppTheme.gain,
                            semanticLabel: 'Goal reached before',
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      scenario.tagline,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    if (scenario.hasGoal) ...[
                      const SizedBox(height: 6),
                      GoalLine(scenario: scenario),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What is different in hard times, one line each.
class ConditionNotes extends StatelessWidget {
  const ConditionNotes(this.notes, {super.key});

  final List<String> notes;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final note in notes)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: Color(0xFFEA580C),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  note,
                  style: const TextStyle(fontSize: 15, height: 1.25),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// A scenario's goal and the stars it brings.
class GoalLine extends StatelessWidget {
  const GoalLine({required this.scenario, this.large = false, super.key});

  final ScenarioSpec scenario;

  /// Centered and bigger, for the story window.
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${scenario.goalText}  '),
          // One piece, so the stars never split over two lines.
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < scenario.stars; i++)
                  Icon(
                    Icons.star_rounded,
                    size: large ? 20 : 17,
                    color: AppTheme.gold,
                  ),
              ],
            ),
          ),
        ],
      ),
      textAlign: large ? TextAlign.center : TextAlign.start,
      semanticsLabel: 'Goal: ${scenario.goalText}. ${scenario.stars} stars.',
      style: TextStyle(
        fontSize: large ? 17 : 14,
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
