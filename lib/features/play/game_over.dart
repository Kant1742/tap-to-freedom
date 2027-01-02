import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../domain/life_event.dart';
import '../../domain/scenario.dart';
import '../../domain/scenario_rules.dart';
import '../../domain/story_rules.dart';
import '../share/share_life.dart';
import 'panel/profile_tab.dart';
import 'welcome.dart';
import '../../l10n/tr.dart';

/// Covers the game when the life is over, and says why: a short look back,
/// every stat one swipe away, and a way to start a new life.
class GameOverOverlay extends ConsumerStatefulWidget {
  const GameOverOverlay({super.key});

  @override
  ConsumerState<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends ConsumerState<GameOverOverlay> {
  final PageController _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final engine = ref.watch(gameEngineProvider);
    final text = Theme.of(context).textTheme;
    final retired = state.story.retired;
    final flags = state.story.flags;
    final (icon, title, reason) = switch (null) {
      _ when retired && !engine.isFree(state) => (
        Icons.beach_access_rounded,
        tr('You retired'),
        tr('You worked long enough. Now others can.'),
      ),
      _ when retired => (
        Icons.beach_access_rounded,
        tr('You are free'),
        tr('You retired on your own terms.'),
      ),
      _ when flags.contains(prisonFlag) => (
        Icons.gavel_rounded,
        tr('You went to prison'),
        tr('You were in debt for too long.'),
      ),
      _ when flags.contains(outOfTimeFlag) => (
        Icons.hourglass_bottom_rounded,
        tr('Out of time'),
        tr('You did not reach your goal before age {age}.', {
          'age': engine.scenarioOf(state).beforeAge!,
        }),
      ),
      _ when flags.contains(fallenFlag) => (
        Icons.local_florist_rounded,
        tr('Your life has ended'),
        tr('You did not come back from the front.'),
      ),
      _ => (
        Icons.local_florist_rounded,
        tr('Your life has ended'),
        tr('Your health ran out.'),
      ),
    };
    final nextStars = engine.starsForNextLife(state);
    final years = engine.yearsLived(state).floor();
    final scenario = engine.scenarioOf(state);
    final summary = [
      (tr('Scenario'), tr(scenario.name)),
      if (scenario.hasGoal)
        (
          tr('Goal'),
          switch (state.story.goalStatus) {
            GoalStatus.reached => tr('Reached!'),
            _ => tr('Not reached'),
          },
        ),
      (tr('Age'), '${engine.ageYears(state)}'),
      (tr('Years lived'), '$years'),
      (tr('Job'), engine.career(state).title),
      (tr('Net worth'), engine.netWorth(state).format()),
      (tr('Earned by working'), state.stats.workEarned.format()),
      (
        tr('Achievements'),
        tr('{count} of {total}', {
          'count': engine.reachedAchievements(state),
          'total': engine.achievements.length,
        }),
      ),
    ];
    final pages = <(String, List<Widget>)>[
      (
        tr('Summary'),
        [
          for (final (label, value) in summary)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: text.bodyMedium)),
                  Text(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
        ],
      ),
      (
        tr('Experience from this life'),
        [
          for (final (label, count) in engine.lifeStars(state))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: text.bodyMedium)),
                  Text(
                    count == 0 ? '-' : experiencePerTap(count, engine.config),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            tr(
              'Experience adds up from life to life, up to {bonus} at the '
              'start.',
              {
                'bonus': experienceBonus(
                  engine.config.maxLegacyStars,
                  engine.config,
                ),
              },
            ),
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ],
      ),
      ...profileSections(state, engine),
    ];
    final colors = Theme.of(context).colorScheme;

    return ColoredBox(
      key: const Key('game-over'),
      color: Colors.black54,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 44, color: AppTheme.gold),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('{reason} Swipe to see how this life went.', {
                        'reason': reason,
                      }),
                      textAlign: TextAlign.center,
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      pages[_page].$1,
                      key: const Key('game-over-page'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: colors.primary,
                      ),
                    ),
                    // Lower on a small phone.
                    Flexible(
                      child: SizedBox(
                        height: 260,
                        child: PageView(
                          key: const Key('game-over-pages'),
                          controller: _pages,
                          onPageChanged: (i) => setState(() => _page = i),
                          children: [
                            for (final (_, rows) in pages)
                              ListView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                children: rows,
                              ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < pages.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            margin: const EdgeInsets.all(3),
                            width: i == _page ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == _page
                                  ? colors.primary
                                  : colors.outlineVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (nextStars > 0) ...[
                      Text(
                        tr('Your next life starts with {bonus}.', {
                          'bonus': experienceBonus(nextStars, engine.config),
                        }),
                        key: const Key('next-life-bonus'),
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton.icon(
                      key: const Key('share-life'),
                      onPressed: () => showShareLife(context),
                      icon: const Icon(Icons.ios_share_rounded, size: 18),
                      label: const Text('Share this life'),
                    ),
                    const SizedBox(height: 6),
                    FilledButton(
                      key: const Key('new-life'),
                      onPressed: () =>
                          ref.read(welcomeProvider.notifier).startNewLife(),
                      child: Text(tr('Start a new life')),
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
