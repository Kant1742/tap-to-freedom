import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../domain/money.dart';
import '../../domain/scenario_rules.dart';
import '../../domain/venture.dart';
import 'news_window.dart';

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
    List<String> ventures(VentureGroup group) => [
      if (promotion)
        for (final v in engine.config.ventures)
          if (v.group == group &&
              v.unlockRoleIndex == index &&
              v.requires == null &&
              !engine.conditionsOf(state).blockedVentures.contains(v.id))
            v.name,
    ];
    final jobs = [
      if (promotion && index == projectsRoleIndex) 'Projects',
      ...ventures(VentureGroup.team),
    ];
    final businesses = [
      if (promotion && index == dealsRoleIndex) 'Deals',
      ...ventures(VentureGroup.business),
    ];
    final dreams = ventures(VentureGroup.dream);

    return NewsWindow(
      key: const Key('lifestyle-creep'),
      tone: NewsTone.spending,
      speech: promotion
          ? 'I earn more now, so I spend more too. Oops.'
          : 'I have ${milestone!.formatCompact()} now! I can afford nicer '
                'things.',
      mood: promotion ? NewsMood.calm : NewsMood.happy,
      title: 'Lifestyle creep',
      facts: [
        (
          icon: Icons.trending_up_rounded,
          color: AppTheme.loss,
          label: 'Your spending',
          value: '+$percent%',
          valueColor: AppTheme.loss,
        ),
        (
          icon: Icons.home_rounded,
          color: const Color(0xFFDB2777),
          label: engine.halfPaidDaysLeft(state) > 0
              ? "Living costs without parents' help"
              : 'Living costs',
          value: '${engine.regularSpendingPerDay(state).format()} a day',
          valueColor: null,
        ),
        if (unlocked.isNotEmpty)
          _opened(Icons.school_rounded, const Color(0xFF3B82F6), 'Career', [
            ...unlocked,
          ]),
        if (jobs.isNotEmpty)
          _opened(Icons.work_rounded, const Color(0xFFF97316), 'Work', jobs),
        if (businesses.isNotEmpty)
          _opened(
            Icons.storefront_rounded,
            AppTheme.gain,
            'Businesses',
            businesses,
          ),
        if (dreams.isNotEmpty)
          _opened(
            Icons.auto_awesome_rounded,
            const Color(0xFF8B5CF6),
            'Dreams',
            dreams,
          ),
      ],
      button: FilledButton(
        onPressed: () => closeWindow(context),
        child: const Text('Got it'),
      ),
    );
  }

  static NewsFact _opened(
    IconData icon,
    Color color,
    String where,
    List<String> names,
  ) => (
    icon: icon,
    color: color,
    label: 'New in $where',
    // A long list would push the button far down.
    value: names.length > 3
        ? '${names.first} and ${names.length - 1} more'
        : names.join(', '),
    valueColor: null,
  );
}
