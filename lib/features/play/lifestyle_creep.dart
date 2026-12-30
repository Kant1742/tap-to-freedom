import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../application/game_controller.dart';
import '../../domain/money.dart';
import '../../domain/scenario_rules.dart';
import '../../domain/venture.dart';

/// Tells the player that a promotion raised their living costs, and which
/// career options it unlocked. Tapping outside closes it.
Future<void> showLifestyleCreep(BuildContext context, String role) =>
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      builder: (context) => _LifestyleCreepDialog(role: role),
    );

/// Tells the player that passing a net worth milestone raised their living
/// costs by [percent]%.
Future<void> showWealthCreep(
  BuildContext context,
  Money milestone,
  int percent,
) => showDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Close',
  builder: (context) =>
      _LifestyleCreepDialog(milestone: milestone, wealthPercent: percent),
);

class _LifestyleCreepDialog extends ConsumerWidget {
  const _LifestyleCreepDialog({this.role, this.milestone, this.wealthPercent});

  /// The new role, for a promotion.
  final String? role;

  /// The net worth passed and the rise it brings, for wealth.
  final Money? milestone;
  final int? wealthPercent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final promotion = role != null;
    final index = engine.roleIndex(state);
    final percent =
        wealthPercent ??
        (index == 0 ? 0 : engine.config.lifestyleCreepPercents[index - 1]);
    final unlocked = [
      if (promotion)
        for (final u in engine.config.upgrades)
          if (u.unlockRoleIndex == index) u.name,
    ];
    final places = [
      if (promotion) ...[
        if (index == projectsRoleIndex) 'projects (Work, Jobs)',
        if (index == dealsRoleIndex) 'deals (Money, Businesses)',
        for (final v in engine.config.ventures)
          if (v.unlockRoleIndex == index &&
              v.requires == null &&
              !engine.conditionsOf(state).blockedVentures.contains(v.id))
            v.name.toLowerCase(),
      ],
    ];
    final colors = Theme.of(context).colorScheme;

    return Dialog(
      key: const Key('lifestyle-creep'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Scrolls on small phones; the button always shows.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFFF9A8D4), Color(0xFFEC4899)],
                        ),
                      ),
                      child: const Icon(
                        Icons.shopping_bag_rounded,
                        size: 34,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Lifestyle creep',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      promotion
                          ? "You're more experienced and can afford more things to "
                                'improve your life. Your spending increases by '
                                '$percent%.'
                          : 'Your net worth passed ${milestone!.formatCompact()}. You '
                                'feel richer, so you spend more: your spending '
                                'increases by $percent%.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${engine.halfPaidDaysLeft(state) > 0 ? 'Living costs once your parents stop helping: ' : 'Your living costs: '}'
                      '${engine.regularSpendingPerDay(state).format()} a day',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: colors.error,
                      ),
                    ),
                    if (unlocked.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'New career options: ${unlocked.join(', ')}',
                        key: const Key('unlocked-options'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: colors.primary,
                        ),
                      ),
                    ],
                    if (places.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Also new: ${places.join(', ')}',
                        key: const Key('unlocked-ventures'),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => closeWindow(context),
              child: const Text('Got it'),
            ),
          ],
        ),
      ),
    );
  }
}
