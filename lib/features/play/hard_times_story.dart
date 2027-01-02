import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game_controller.dart';
import '../../domain/scenario_rules.dart';
import 'scenario_picker.dart';
import 'welcome.dart';
import '../../l10n/tr.dart';

/// The story that starts a life in hard times. Nothing to celebrate: a dark
/// page that fades in, without sound or confetti.
class HardTimesStory extends ConsumerWidget {
  const HardTimesStory({super.key});

  static const Color _page = Color(0xFF14161A);
  static const Color _text = Color(0xFFE7E5E4);
  static const Color _quiet = Color(0xFFA8A29E);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final game = ref.watch(gameControllerProvider);
    final scenario = engine.scenarioOf(game);
    final (icon, color) = scenarioLook(scenario.id);
    final accent = Color.lerp(color, Colors.white, 0.35)!;
    final stars = game.story.legacyStars;
    final replaced = ref.read(gameControllerProvider.notifier).replacedByUpdate;
    final theme = Theme.of(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
      child: Theme(
        // The goal line takes its colour from the theme.
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(primary: _text),
        ),
        child: Material(
          key: const Key('welcome'),
          textStyle: theme.textTheme.bodyMedium?.copyWith(color: _text),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [Color.lerp(_page, color, 0.35)!, _page],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 28, 28, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Scrolls on small phones; the button always shows.
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon, size: 40, color: accent),
                            const SizedBox(height: 12),
                            Text(
                              tr(scenario.name),
                              style: const TextStyle(
                                fontSize: 34,
                                height: 1.1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr(scenario.tagline),
                              style: const TextStyle(
                                fontSize: 16,
                                color: _quiet,
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (replaced) ...[
                              Text(
                                tr(newRulesNote),
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            Text(
                              engine.openingStory(game),
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.35,
                              ),
                            ),
                            if (stars > 0) ...[
                              const SizedBox(height: 12),
                              Text(
                                legacyNote(stars, engine.config),
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: _quiet,
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            for (final note
                                in scenario.conditions?.notes ??
                                    const <String>[])
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.only(left: 12),
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(color: accent, width: 3),
                                  ),
                                ),
                                child: Text(
                                  tr(note),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GoalLine(scenario: scenario, large: true),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('start-life'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _text,
                        foregroundColor: _page,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () =>
                          ref.read(welcomeProvider.notifier).dismiss(),
                      child: Text(
                        tr(scenario.startLabel),
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                    TextButton(
                      key: const Key('other-scenario'),
                      style: TextButton.styleFrom(foregroundColor: _quiet),
                      onPressed: () => ref
                          .read(gameControllerProvider.notifier)
                          .chooseScenario(null),
                      child: Text(tr('Choose another life')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
