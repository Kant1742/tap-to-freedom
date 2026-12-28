import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../application/settings.dart';
import '../../domain/scenario.dart';
import '../../domain/scenario_rules.dart';
import 'scenario_picker.dart';
import 'widgets/confetti.dart';

/// Tells the player when the scenario's goal is reached, or when its age
/// limit has passed. Stays until closed; tapping around it keeps working.
class ScenarioGoalWindow extends ConsumerStatefulWidget {
  const ScenarioGoalWindow({super.key});

  @override
  ConsumerState<ScenarioGoalWindow> createState() => _ScenarioGoalWindowState();
}

class _ScenarioGoalWindowState extends ConsumerState<ScenarioGoalWindow> {
  GoalStatus _shown = GoalStatus.open;

  void _changed(GoalStatus? before, GoalStatus after) {
    if (before == null || before == after) return;
    setState(() => _shown = after);
    if (after == GoalStatus.reached) {
      ref.read(gameSoundsProvider).achievement();
      ref.read(gameHapticsProvider).medium();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      gameControllerProvider.select((s) => s.story.goalStatus),
      _changed,
    );
    if (_shown == GoalStatus.open) return const SizedBox.shrink();
    final scenario = ref
        .watch(gameEngineProvider)
        .scenarioOf(ref.read(gameControllerProvider));
    final reached = _shown == GoalStatus.reached;
    final (icon, color) = scenarioLook(scenario.id);
    final colors = Theme.of(context).colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: Color(0x40000000))),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Card(
                key: const Key('goal-window'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: reached ? color : colors.outline,
                        child: Icon(icon, size: 42, color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        reached ? 'Goal reached!' : 'Out of time',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GoalLine(scenario: scenario, large: true),
                      const SizedBox(height: 8),
                      Text(
                        reached
                            ? 'You take ${scenario.stars} stars into your next '
                                  'life when this one ends. Until then, enjoy '
                                  'the rest of it.'
                            : 'You are ${scenario.beforeAge} now. This goal '
                                  'is gone, but your life goes on, and you '
                                  'can try again in the next one.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        key: const Key('goal-close'),
                        onPressed: () =>
                            setState(() => _shown = GoalStatus.open),
                        child: Text(reached ? 'Awesome!' : 'Carry on'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (reached)
            const Positioned.fill(
              child: IgnorePointer(child: ConfettiBurst(pieces: 60)),
            ),
        ],
      ),
    );
  }
}
