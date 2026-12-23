import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../application/settings.dart';
import 'tips.dart';
import 'widgets/confetti.dart';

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

/// The story that starts a new life: money from the parents and help with
/// the first bills. Pops in with a chime and confetti.
class WelcomeOverlay extends ConsumerStatefulWidget {
  const WelcomeOverlay({super.key});

  @override
  ConsumerState<WelcomeOverlay> createState() => _WelcomeOverlayState();
}

class _WelcomeOverlayState extends ConsumerState<WelcomeOverlay>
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
    final config = ref.watch(gameEngineProvider).config;
    final game = ref.watch(gameControllerProvider);
    final cash = game.balance.formatCompact();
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
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFFFDE68A),
                                      Color(0xFFF59E0B),
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.volunteer_activism_rounded,
                                  size: 44,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Welcome to adult life!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (replaced) ...[
                                const Text(
                                  'This update changes how time, prices and '
                                  'promotions work, so you start a new life. '
                                  'Everything you bought in the Store is still yours.',
                                  key: Key('new-rules'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 15, height: 1.35),
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (stars > 0) ...[
                                Text(
                                  'Your $stars ${stars == 1 ? 'star' : 'stars'} '
                                  'from earlier lives: '
                                  '+${stars * config.tapPercentPerStar}% per '
                                  'tap and a bigger start.',
                                  key: const Key('legacy-stars'),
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
                                'Your parents gave you $cash and pay your bills for '
                                'the first ${config.freeLivingDays} days, then half '
                                'of them until day ${config.halfLivingDays}. Each tap '
                                'uses energy, and how you live shapes your happiness '
                                'and health. Earn enough to be free, and retire!',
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
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () =>
                              ref.read(welcomeProvider.notifier).dismiss(),
                          child: const Text(
                            "Let's go!",
                            style: TextStyle(fontSize: 18),
                          ),
                        ),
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
