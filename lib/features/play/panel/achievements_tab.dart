import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/close_window.dart';
import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../domain/achievement.dart';
import '../../../domain/money.dart';
import 'news.dart';
import 'panel_row.dart';
import '../../../l10n/tr.dart';

/// Every goal with its progress, reached ones first. Tapping one opens it
/// with the full description.
class AchievementsTab extends ConsumerStatefulWidget {
  const AchievementsTab({super.key});

  @override
  ConsumerState<AchievementsTab> createState() => _AchievementsTabState();
}

class _AchievementsTabState extends ConsumerState<AchievementsTab> {
  /// What the player has not seen yet; it lights up.
  final Set<String> _new = {};

  @override
  void initState() {
    super.initState();
    _seen();
  }

  /// The list is on screen, so nothing in it is new any more.
  void _seen() {
    final s = ref.read(gameControllerProvider);
    _new.addAll(s.achievements.skip(s.story.awardsSeen));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameControllerProvider.notifier).awardsSeen();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      gameControllerProvider.select((s) => s.achievements.length),
      (_, _) => _seen(),
    );
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final reached = state.achievements;
    final all = engine.achievements;
    // The latest first.
    final done = [
      for (final id in reached.toList().reversed) ?engine.achievementById(id),
    ];
    final left = all.where((a) => !reached.contains(a.id)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      children: [
        if (done.isNotEmpty)
          PanelCard(
            key: const Key('achievement-count'),
            title: tr('Reached'),
            note: tr('{count} of {all}', {
              'count': done.length,
              'all': all.length,
            }),
            children: [
              for (final a in done)
                Spotlight(
                  key: ValueKey(a.id),
                  color: _new.contains(a.id) ? AppTheme.gold : null,
                  child: _AchievementRow(
                    spec: a,
                    done: true,
                    value: a.measure(state, engine),
                  ),
                ),
            ],
          ),
        if (left.isNotEmpty)
          PanelCard(
            title: tr('Still to go'),
            note: '${left.length}',
            children: [
              for (final a in left)
                _AchievementRow(
                  spec: a,
                  done: false,
                  value: a.measure(state, engine),
                ),
            ],
          ),
      ],
    );
  }
}

/// "812 / 1,000", "$12 / $100", "9 / 30 days" or "45%".
String progressLabel(AchievementSpec spec, int value, {bool done = false}) {
  final shown = done ? spec.goal : value.clamp(0, spec.goal);
  return switch (spec.unit) {
    MeasureUnit.count => '${grouped(shown)} / ${grouped(spec.goal)}',
    MeasureUnit.money =>
      '${Money.cents(shown).formatCompact()} / '
          '${Money.cents(spec.goal).formatCompact()}',
    MeasureUnit.days => tr('{shown} / {goal} days', {
      'shown': shown,
      'goal': spec.goal,
    }),
    MeasureUnit.percent => '$shown%',
    MeasureUnit.yesNo =>
      done || value >= spec.goal ? tr('Done') : tr('Not yet'),
  };
}

String difficultyLabel(Difficulty d) => switch (d) {
  Difficulty.easy => tr('Easy'),
  Difficulty.medium => tr('Medium'),
  Difficulty.hard => tr('Hard'),
};

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({
    required this.spec,
    required this.done,
    required this.value,
  });

  final AchievementSpec spec;
  final bool done;
  final int value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final progress = done ? 1.0 : (value / spec.goal).clamp(0.0, 1.0);
    final iconColor = done ? AppTheme.gold : colors.outline;
    if (done) {
      return PanelRow(
        key: Key('achievement-${spec.id}'),
        icon: Icons.emoji_events_rounded,
        color: AppTheme.gold,
        title: tr(spec.title),
        subtitle: tr(spec.description),
        onTap: () => showAchievementDetails(context, spec),
        trailing: const Icon(Icons.check_rounded, color: AppTheme.gain),
      );
    }

    return InkWell(
      key: Key('achievement-${spec.id}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => showAchievementDetails(context, spec),
      child: Container(
        height: PanelRow.height,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                done ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
                color: iconColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(spec.title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: done ? null : colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            color: done ? AppTheme.gain : AppTheme.gold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        progressLabel(spec, value, done: done),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (done) ...[const SizedBox(width: 8), DoneBadge(tr('Done'))],
          ],
        ),
      ),
    );
  }
}

/// Opens one achievement with its full description and live progress.
/// Tapping anywhere outside closes it.
Future<void> showAchievementDetails(
  BuildContext context,
  AchievementSpec spec,
) => showDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: tr('Close'),
  builder: (context) => _AchievementDialog(spec: spec),
);

class _AchievementDialog extends ConsumerWidget {
  const _AchievementDialog({required this.spec});

  final AchievementSpec spec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final done = state.achievements.contains(spec.id);
    final value = spec.measure(state, engine);
    final colors = Theme.of(context).colorScheme;

    return Dialog(
      key: const Key('achievement-details'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: done
                      ? const LinearGradient(
                          colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
                        )
                      : null,
                  color: done ? null : colors.surfaceContainerHighest,
                ),
                child: Icon(
                  done
                      ? Icons.emoji_events_rounded
                      : Icons.lock_outline_rounded,
                  size: 34,
                  color: done ? Colors.white : colors.outline,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(spec.title),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(spec.description),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 10),
              Text(
                tr('{difficulty} · Reward: {bonus}', {
                  'difficulty': difficultyLabel(spec.difficulty),
                  'bonus': spec.bonus.describe(),
                }),
                key: const Key('achievement-reward'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: done ? AppTheme.gain : colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: done ? 1 : spec.progress(state, engine),
                  minHeight: 10,
                  color: done ? AppTheme.gain : AppTheme.gold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                done ? tr('Reached!') : progressLabel(spec, value),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => closeWindow(context),
                child: Text(tr('Close')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
