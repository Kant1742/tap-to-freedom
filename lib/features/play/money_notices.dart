import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game_controller.dart';
import '../../domain/game_config.dart';
import '../../domain/game_engine.dart';
import '../../domain/money.dart';
import '../../domain/scenario_rules.dart';
import '../../domain/story_rules.dart';
import '../../domain/venture.dart';
import 'danger_warning.dart';
import 'lifestyle_creep.dart';
import 'panel/game_panel.dart';

/// Pops up news: dividends paid, a holiday taken, a project or deal done,
/// the first hire, the Money and Skills tabs opening, retiring becoming possible, and living costs rising when net
/// worth passes a milestone. Invisible itself.
class MoneyNotices extends ConsumerStatefulWidget {
  const MoneyNotices({super.key});

  @override
  ConsumerState<MoneyNotices> createState() => _MoneyNoticesState();
}

class _MoneyNoticesState extends ConsumerState<MoneyNotices> {
  late final ValueNotifier<Money?> _dividends;
  late final ValueNotifier<String?> _holiday;
  late final ValueNotifier<String?> _story;
  late final ValueNotifier<DebtSale?> _debtSale;

  @override
  void initState() {
    super.initState();
    final controller = ref.read(gameControllerProvider.notifier);
    _dividends = controller.dividendNotice;
    _dividends.addListener(_paid);
    _holiday = controller.holidayNotice;
    _holiday.addListener(_holidayTaken);
    _story = controller.storyNotice;
    _story.addListener(_storyNews);
    _debtSale = controller.debtSaleNotice;
    _debtSale.addListener(_soldForDebt);
  }

  @override
  void dispose() {
    _dividends.removeListener(_paid);
    _holiday.removeListener(_holidayTaken);
    _story.removeListener(_storyNews);
    _debtSale.removeListener(_soldForDebt);
    super.dispose();
  }

  void _soldForDebt() {
    final sale = _debtSale.value;
    if (sale == null || !mounted) return;
    _debtSale.value = null;
    unawaited(_warn(DebtSaleMessage(sale)));
  }

  void _storyNews() {
    final news = _story.value;
    if (news == null || !mounted) return;
    _story.value = null;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('story-notice'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          content: Text(news),
        ),
      );
  }

  void _holidayTaken() {
    final name = _holiday.value;
    if (name == null || !mounted) return;
    _holiday.value = null;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('holiday-notice'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text('Vacation! $name refilled your energy.'),
        ),
      );
  }

  void _paid() {
    final amount = _dividends.value;
    if (amount == null || !mounted) return;
    _dividends.value = null;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('dividend-notice'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text('You received ${amount.format()} in dividends'),
        ),
      );
  }

  /// Shows a warning; time waits until it is closed.
  Future<void> _warn(Widget warning) async {
    final game = ref.read(gameControllerProvider.notifier);
    if (game.waitingToStart) return;
    game.pause();
    await showDialog<void>(context: context, builder: (_) => warning);
    game.resume();
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(gameEngineProvider);
    ref.listen(
      gameControllerProvider.select(
        (s) => s.life.debtDays >= engine.config.debtWarningDays && !s.isOver,
      ),
      (before, after) {
        if (before == false && after) _warn(const DebtWarning());
      },
    );
    ref.listen(
      gameControllerProvider.select(
        (s) =>
            (engine.goalDaysLeft(s) ?? 9999) <= GameConfig.daysPerYear &&
            !s.isOver,
      ),
      (before, after) {
        if (before == false && after) _warn(const GoalWarning());
      },
    );
    ref.listen(gameControllerProvider.select((s) => s.wealthMilestones), (
      before,
      after,
    ) {
      if (before == null || after <= before) return;
      // Several at once (a lucky day) are told as one.
      var percent = 1.0;
      for (var i = before; i < after; i++) {
        percent *= 1 + engine.config.wealthMilestones[i].$2 / 100;
      }
      showWealthCreep(
        context,
        engine.config.wealthMilestones[after - 1].$1,
        ((percent - 1) * 100).round(),
      );
    });
    ref.listen(gameControllerProvider.select(engine.moneyTabsOpen), (
      before,
      after,
    ) {
      if (before != false || !after) return;
      // A new life that starts with the tabs open is no news.
      if (ref.read(gameControllerProvider.notifier).waitingToStart) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            key: Key('money-tabs-notice'),
            behavior: SnackBarBehavior.floating,
            // Above the tab bar, so the tabs it talks about can be tapped.
            margin: EdgeInsets.fromLTRB(16, 0, 16, GamePanel.tabBarHeight + 8),
            duration: Duration(seconds: 4),
            content: Text('New: the Money and Skills tabs are open!'),
          ),
        );
    });
    ref.listen(
      gameControllerProvider.select(
        (s) => engine.ownedVentures(s, VentureGroup.team).isNotEmpty,
      ),
      (before, after) {
        if (before != false || !after) return;
        if (ref.read(gameControllerProvider.notifier).waitingToStart) return;
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              key: const Key('team-notice'),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                GamePanel.tabBarHeight + 8,
              ),
              duration: const Duration(seconds: 6),
              content: Text(
                'Your team earns money while you work. If you do not tap for '
                '${engine.config.teamAloneDays} days, it stops until you do.',
              ),
            ),
          );
      },
    );
    ref.listen(gameControllerProvider.select(engine.canRetire), (
      before,
      after,
    ) {
      if (before != false || !after) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            key: Key('retire-notice'),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(16, 0, 16, GamePanel.tabBarHeight + 8),
            duration: Duration(seconds: 6),
            content: Text(
              'You can retire now, at the top of the Money tab. Or keep going!',
            ),
          ),
        );
    });
    return const SizedBox.shrink();
  }
}
