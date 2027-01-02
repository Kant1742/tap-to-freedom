import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../application/settings.dart';
import '../../domain/scenario.dart';
import '../../domain/scenario_rules.dart';
import 'scenario_picker.dart';
import 'widgets/confetti.dart';
import '../../l10n/tr.dart';

/// Tells the player when the scenario's goal is reached (missing it ends
/// the life instead). Stays until closed; tapping around it keeps working.
class ScenarioGoalWindow extends ConsumerStatefulWidget {
  const ScenarioGoalWindow({super.key});

  @override
  ConsumerState<ScenarioGoalWindow> createState() => _ScenarioGoalWindowState();
}

class _ScenarioGoalWindowState extends ConsumerState<ScenarioGoalWindow> {
  bool _shown = false;

  /// The level of scenarios this goal opened, if it did.
  int? _opened;

  void _changed(
    (GoalStatus, Set<String>)? before,
    (GoalStatus, Set<String>) after,
  ) {
    if (before == null || before.$1 == after.$1) return;
    setState(() {
      _shown = after.$1 == GoalStatus.reached;
      _opened = ref
          .read(gameEngineProvider)
          .levelJustOpened(before.$2, after.$2);
    });
    if (_shown) {
      ref.read(gameSoundsProvider).achievement();
      ref.read(gameHapticsProvider).medium();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      gameControllerProvider.select(
        (s) => (s.story.goalStatus, s.story.goalsReached),
      ),
      _changed,
    );
    if (!_shown) return const SizedBox.shrink();
    final engine = ref.watch(gameEngineProvider);
    final game = ref.read(gameControllerProvider);
    final scenario = engine.scenarioOf(game);
    final opened = _opened;
    final (icon, color) = scenarioLook(scenario.id);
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
                        backgroundColor: color,
                        child: Icon(icon, size: 42, color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr('Goal reached!'),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GoalLine(scenario: scenario, large: true),
                      const SizedBox(height: 8),
                      if (opened != null) ...[
                        Text(
                          tr('Level {level} scenarios are now open!', {
                            'level': opened,
                          }),
                          key: const Key('level-opened'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.gain,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        tr(
                          'You take this experience into your next life when '
                          'this one ends. Until then, enjoy the rest of it.',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        key: const Key('goal-close'),
                        onPressed: () => setState(() => _shown = false),
                        child: Text(tr('Awesome!')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(child: ConfettiBurst(pieces: 60)),
          ),
        ],
      ),
    );
  }
}
