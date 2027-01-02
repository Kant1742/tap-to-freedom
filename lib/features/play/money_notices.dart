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
import 'news_window.dart';
import '../../l10n/tr.dart';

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
  late final ValueNotifier<StoryNews?> _story;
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

  /// The net worth milestone just passed and how much it raised spending (1
  /// is not at all), until the player hears of it.
  (Money, double)? _wealth;

  /// Waits for windows on top of the game to close: an answer that pays well
  /// first shows how it turned out.
  void _tellWealth() {
    final wealth = _wealth;
    if (wealth == null || !mounted) return;
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    _wealth = null;
    if (ref.read(gameControllerProvider).isOver) return;
    unawaited(
      showWealthCreep(context, wealth.$1, ((wealth.$2 - 1) * 100).round()),
    );
  }

  /// Also called when a window on top of the game closes.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.isCurrentOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tellWealth());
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
    showSmallNews(
      context,
      key: const Key('story-notice'),
      icon: switch (news.kind) {
        StoryKind.projectDone => Icons.assignment_turned_in_rounded,
        StoryKind.projectLate => Icons.assignment_late_rounded,
        StoryKind.dealWon => Icons.handshake_rounded,
        StoryKind.dealLost => Icons.trending_down_rounded,
        StoryKind.event => Icons.schedule_rounded,
      },
      tone: switch (news.kind) {
        StoryKind.projectDone || StoryKind.dealWon => NewsTone.money,
        StoryKind.projectLate || StoryKind.dealLost => NewsTone.danger,
        StoryKind.event => NewsTone.story,
      },
      title: news.title,
      text: news.text,
      seconds: 5,
    );
  }

  void _holidayTaken() {
    final name = _holiday.value;
    if (name == null || !mounted) return;
    _holiday.value = null;
    showSmallNews(
      context,
      key: const Key('holiday-notice'),
      icon: Icons.beach_access_rounded,
      tone: NewsTone.calm,
      title: tr('Vacation!'),
      text: tr('{name} refilled your energy.', {'name': tr(name)}),
    );
  }

  void _paid() {
    final amount = _dividends.value;
    if (amount == null || !mounted) return;
    _dividends.value = null;
    showSmallNews(
      context,
      key: const Key('dividend-notice'),
      icon: Icons.savings_rounded,
      tone: NewsTone.money,
      title: '+${amount.format()}',
      text: tr('Your dividends arrived'),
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
      // Fewer than before: a new life.
      if (before == null || after <= before) {
        _wealth = null;
        return;
      }
      // Several at once (a lucky day) are told as one.
      var percent = _wealth?.$2 ?? 1;
      for (var i = before; i < after; i++) {
        percent *= 1 + engine.config.wealthMilestones[i].$2 / 100;
      }
      _wealth = (engine.config.wealthMilestones[after - 1].$1, percent);
      _tellWealth();
    });
    ref.listen(gameControllerProvider.select(engine.moneyTabsOpen), (
      before,
      after,
    ) {
      if (before != false || !after) return;
      // A new life that starts with the tabs open is no news.
      if (ref.read(gameControllerProvider.notifier).waitingToStart) return;
      showSmallNews(
        context,
        key: const Key('money-tabs-notice'),
        icon: Icons.lock_open_rounded,
        tone: NewsTone.money,
        title: tr('New tabs!'),
        text: tr('Money and Skills are open now.'),
        seconds: 4,
      );
    });
    ref.listen(
      gameControllerProvider.select(
        (s) => engine.ownedVentures(s, VentureGroup.team).isNotEmpty,
      ),
      (before, after) {
        if (before != false || !after) return;
        if (ref.read(gameControllerProvider.notifier).waitingToStart) return;
        showSmallNews(
          context,
          key: const Key('team-notice'),
          icon: Icons.groups_rounded,
          tone: NewsTone.calm,
          title: tr('Your team earns while you work'),
          text: tr(
            'If you do not tap for {days} days, it stops until you '
            'do.',
            {'days': engine.config.teamAloneDays},
          ),
          seconds: 6,
        );
      },
    );
    ref.listen(gameControllerProvider.select(engine.canRetire), (
      before,
      after,
    ) {
      if (before != false || !after) return;
      showSmallNews(
        context,
        key: const Key('retire-notice'),
        icon: Icons.beach_access_rounded,
        tone: NewsTone.money,
        title: tr('You can retire now'),
        text: tr('At the top of the Money tab. Or keep going!'),
        seconds: 6,
      );
    });
    return const SizedBox.shrink();
  }
}
