import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../application/settings.dart';
import '../../domain/game_config.dart';
import '../../domain/scenario_rules.dart';
import 'hard_times_story.dart';
import 'scenario_picker.dart';
import 'tips.dart';
import 'widgets/confetti.dart';
import '../../l10n/tr.dart';

/// Whether the welcome message for a brand-new game is showing.
class WelcomeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(gameControllerProvider.notifier).waitingToStart;

  /// Closes the message. The first time ever, the tips follow before the
  /// clock starts.
  void dismiss() {
    state = false;
    if (!ref.read(settingsProvider).tipsSeen) {
      ref.read(tipsProvider.notifier).show();
    } else {
      ref.read(gameControllerProvider.notifier).startPlaying();
    }
  }

  /// Ends this life and opens the welcome for the next one.
  Future<void> startNewLife() async {
    final game = ref.read(gameControllerProvider.notifier);
    await game.startNewLife();
    state = game.waitingToStart;
  }
}

final welcomeProvider = NotifierProvider<WelcomeNotifier, bool>(
  WelcomeNotifier.new,
);

/// Told when an update made the saved life unplayable.
const String newRulesNote =
    'This update changes how time, prices and promotions work, so you start '
    'a new life. Everything you bought is still yours.';

/// What the experience worth [stars] gives per tap.
String experiencePerTap(int stars, GameConfig config) =>
    tr('+{percent}% per tap', {'percent': stars * config.tapPercentPerStar});

/// All that the experience worth [stars] gives to a new life.
String experienceBonus(int stars, GameConfig config) =>
    tr('{perTap} and an extra {money}', {
      'perTap': experiencePerTap(stars, config),
      'money': config.cashPerStar.times(stars).formatCompact(),
    });

/// What the [stars] from earlier lives bring to a new one.
String legacyNote(int stars, GameConfig config) => tr(
  'Experience from past lives: {bonus}.',
  {'bonus': experienceBonus(stars, config)},
);

/// What a new life opens with: first the choice of scenario, then its
/// story.
class WelcomeOverlay extends ConsumerWidget {
  const WelcomeOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(
      gameControllerProvider.select((s) => s.story.scenario),
    );
    if (id == null) return const ScenarioPicker();
    final hard = ref
        .watch(gameEngineProvider)
        .scenarioOf(ref.read(gameControllerProvider))
        .isHard;
    return hard
        ? HardTimesStory(key: ValueKey(id))
        : WelcomeStory(key: ValueKey(id));
  }
}

/// The story that starts a life in the chosen scenario, and its goal. Pops
/// in with a chime and confetti; hard times have [HardTimesStory] instead.
class WelcomeStory extends ConsumerStatefulWidget {
  const WelcomeStory({super.key});

  @override
  ConsumerState<WelcomeStory> createState() => _WelcomeStoryState();
}

class _WelcomeStoryState extends ConsumerState<WelcomeStory>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _intro.forward();
      ref.read(gameSoundsProvider).welcome();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(gameEngineProvider);
    final config = engine.config;
    final game = ref.watch(gameControllerProvider);
    final scenario = engine.scenarioOf(game);
    final (icon, color) = scenarioLook(scenario.id);
    final stars = game.story.legacyStars;
    final replaced = ref.read(gameControllerProvider.notifier).replacedByUpdate;
    final colors = Theme.of(context).colorScheme;

    final scrim = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    final pop = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.1, 1, curve: Curves.elasticOut),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: FadeTransition(
            opacity: scrim,
            child: const ColoredBox(color: Color(0x99000000)),
          ),
        ),
        Center(
          child: ScaleTransition(
            scale: pop,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                key: const Key('welcome'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Scrolls on small phones; the button always shows.
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color,
                                ),
                                child: Icon(
                                  icon,
                                  size: 44,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                tr(scenario.name),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (replaced) ...[
                                Text(
                                  tr(newRulesNote),
                                  key: const Key('new-rules'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (stars > 0) ...[
                                Text(
                                  legacyNote(stars, config),
                                  key: const Key('past-experience'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.gain,
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              Text(
                                engine.openingStory(game),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.35,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Outside the scrolling part, so a long story never hides it.
                      if (scenario.hasGoal) ...[
                        const SizedBox(height: 14),
                        GoalLine(scenario: scenario, large: true),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () =>
                              ref.read(welcomeProvider.notifier).dismiss(),
                          child: Text(
                            tr(scenario.startLabel),
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('other-scenario'),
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
        const Positioned.fill(child: ConfettiBurst(pieces: 50, power: 0.8)),
      ],
    );
  }
}
