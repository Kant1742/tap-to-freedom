import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/close_window.dart';
import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../domain/achievement.dart';
import '../../../domain/money.dart';
import 'panel_row.dart';

/// Every goal with its progress, reached ones first. Tapping one opens it
/// with the full description.
class AchievementsTab extends ConsumerStatefulWidget {
  const AchievementsTab({super.key});

  @override
  ConsumerState<AchievementsTab> createState() => _AchievementsTabState();
}

class _AchievementsTabState extends ConsumerState<AchievementsTab> {
  @override
  void initState() {
    super.initState();
    _seen();
  }

  /// The list is on screen, so nothing in it is new any more.
  void _seen() {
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
    final ordered = [
      ...all.where((a) => reached.contains(a.id)),
      ...all.where((a) => !reached.contains(a.id)),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      children: [
        Text(
          '${reached.length} of ${all.length} reached · tap one for details',
          key: const Key('achievement-count'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        for (final a in ordered)
          _AchievementRow(
            spec: a,
            done: reached.contains(a.id),
            value: a.measure(state, engine),
          ),
      ],
    );
  }
}

/// "812 / 1,000", "$12 / $100", "9 / 30 days" or "45%".
String progressLabel(AchievementSpec spec, int value, {bool done = false}) {
  final shown = done ? spec.goal : value.clamp(0, spec.goal);
  return switch (spec.unit) {
    MeasureUnit.count => '${_grouped(shown)} / ${_grouped(spec.goal)}',
    MeasureUnit.money =>
      '${Money.cents(shown).formatCompact()} / '
          '${Money.cents(spec.goal).formatCompact()}',
    MeasureUnit.days => '$shown / ${spec.goal} days',
    MeasureUnit.percent => '$shown%',
    MeasureUnit.yesNo => done || value >= spec.goal ? 'Done' : 'Not yet',
  };
}

String difficultyLabel(Difficulty d) => switch (d) {
  Difficulty.easy => 'Easy',
  Difficulty.medium => 'Medium',
  Difficulty.hard => 'Hard',
};

String _grouped(int n) {
  final digits = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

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

    return InkWell(
      key: Key('achievement-${spec.id}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => showAchievementDetails(context, spec),
      child: SizedBox(
        height: PanelRow.height,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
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
                    spec.title,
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
            if (done) ...[const SizedBox(width: 8), const DoneBadge('Done')],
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
  barrierLabel: 'Close',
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
                spec.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                spec.description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 10),
              Text(
                '${difficultyLabel(spec.difficulty)} · '
                'Reward: ${spec.bonus.describe()}',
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
                done ? 'Reached!' : progressLabel(spec, value),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => closeWindow(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
