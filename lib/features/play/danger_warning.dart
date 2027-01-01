import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../domain/game_engine.dart';
import '../../domain/scenario_rules.dart';
import 'news_window.dart';

/// Warns that staying in debt ends in a forced sale, or in prison for someone
/// who does not own enough, and says what helps.
class DebtWarning extends ConsumerWidget {
  const DebtWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final engine = ref.watch(gameEngineProvider);
    final days = engine.daysToPrison(state);
    final sale = engine.forcedSale(state) != null;
    return NewsWindow(
      key: const Key('debt-warning'),
      tone: NewsTone.danger,
      mood: NewsMood.worried,
      speech: 'They want their money back!',
      title: 'Debt collectors',
      facts: [
        (
          icon: Icons.credit_card_off_rounded,
          color: AppTheme.loss,
          label: 'You owe',
          value: (-state.balance).format(),
          valueColor: AppTheme.loss,
        ),
        (
          icon: Icons.schedule_rounded,
          color: const Color(0xFFF97316),
          label: 'Pay it back',
          value: 'within $days days',
          valueColor: null,
        ),
        (
          icon: Icons.gavel_rounded,
          color: const Color(0xFF64748B),
          label: 'Or else',
          value: sale
              ? 'All you own is sold, plus a '
                    '${engine.config.debtFinePercent}% fine'
              : 'Prison, and this life is over',
          valueColor: null,
        ),
      ],
      note: sale
          ? 'Selling something yourself is cheaper: no fine.'
          : 'Keep working, do a gig, sell investments or spend less.',
      button: FilledButton(
        onPressed: () => closeWindow(context),
        child: const Text('I will pay'),
      ),
    );
  }
}

/// Tells that everything was sold to pay the debt, and what is left.
class DebtSaleMessage extends ConsumerWidget {
  const DebtSaleMessage(this.sale, {super.key});

  final DebtSale sale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final percent = ref.watch(gameEngineProvider).config.debtFinePercent;
    return NewsWindow(
      key: const Key('debt-sale'),
      tone: NewsTone.danger,
      mood: NewsMood.worried,
      speech: 'They took everything I had.',
      title: 'Your things were sold',
      text: const Text('You were in debt for too long.'),
      facts: [
        (
          icon: Icons.sell_rounded,
          color: const Color(0xFFF97316),
          label: 'Sold for',
          value: sale.sold.format(),
          valueColor: null,
        ),
        (
          icon: Icons.credit_card_off_rounded,
          color: AppTheme.loss,
          label: 'Debt paid',
          value: '-${sale.debt.format()}',
          valueColor: AppTheme.loss,
        ),
        (
          icon: Icons.gavel_rounded,
          color: AppTheme.loss,
          label: '$percent% fine',
          value: '-${sale.fine.format()}',
          valueColor: AppTheme.loss,
        ),
        (
          icon: Icons.account_balance_wallet_rounded,
          color: AppTheme.gain,
          label: 'You have left',
          value: sale.left.format(),
          valueColor: null,
        ),
      ],
      button: FilledButton(
        onPressed: () => closeWindow(context),
        child: const Text('Got it'),
      ),
    );
  }
}

/// Warns that the scenario's goal has to be reached soon.
class GoalWarning extends ConsumerWidget {
  const GoalWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final scenario = engine.scenarioOf(state);
    return NewsWindow(
      key: const Key('goal-warning'),
      tone: NewsTone.danger,
      mood: NewsMood.worried,
      speech: "I'm running out of time!",
      title: 'Not much time left',
      text: Text('${scenario.goalText}, or this life is over.'),
      facts: [
        (
          icon: Icons.flag_rounded,
          color: AppTheme.gain,
          label: 'So far',
          value: engine.goalProgress(state),
          valueColor: null,
        ),
        (
          icon: Icons.hourglass_bottom_rounded,
          color: AppTheme.loss,
          label: 'Time left',
          value: '${engine.goalDaysLeft(state) ?? 0} days',
          valueColor: AppTheme.loss,
        ),
      ],
      button: FilledButton(
        onPressed: () => closeWindow(context),
        child: const Text('Got it'),
      ),
    );
  }
}
