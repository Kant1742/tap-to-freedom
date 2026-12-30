import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../application/game_controller.dart';
import '../../domain/game_engine.dart';
import '../../domain/scenario_rules.dart';

/// Warns that staying in debt ends in a forced sale, or in prison for someone
/// who does not own enough, and says what helps.
class DebtWarning extends ConsumerWidget {
  const DebtWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final engine = ref.watch(gameEngineProvider);
    final days = engine.daysToPrison(state);
    if (engine.forcedSale(state) != null) {
      return _DangerDialog(
        key: const Key('debt-warning'),
        icon: Icons.gavel_rounded,
        title: 'Debt collectors',
        text:
            'You owe ${(-state.balance).format()}. Pay it back within $days '
            'days, or everything you own is sold to pay it, plus a '
            '${engine.config.debtFinePercent}% fine.',
        help: 'Selling something yourself is cheaper: no fine.',
        button: 'I will pay',
      );
    }
    return _DangerDialog(
      key: const Key('debt-warning'),
      icon: Icons.gavel_rounded,
      title: 'Debt collectors',
      text:
          'You owe ${(-state.balance).format()}. Pay it back within $days '
          'days or you go to prison, and this life is over.',
      help: 'Keep working, do a gig, sell investments or spend less.',
      button: 'I will pay',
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
    return _DangerDialog(
      key: const Key('debt-sale'),
      icon: Icons.gavel_rounded,
      title: 'Your things were sold',
      text:
          'You were in debt for too long. Everything you could sell brought '
          '${sale.sold.format()}. It paid your debt of '
          '${sale.debt.format()} and a $percent% fine of '
          '${sale.fine.format()}.',
      help: 'You have ${sale.left.format()} left, and no debt.',
      button: 'Got it',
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
    return _DangerDialog(
      key: const Key('goal-warning'),
      icon: Icons.hourglass_bottom_rounded,
      title: 'Not much time left',
      text: '${scenario.goalText}, or this life is over.',
      help:
          'So far: ${engine.goalProgress(state)}. '
          '${engine.goalDaysLeft(state) ?? 0} days to go.',
      button: 'Got it',
    );
  }
}

class _DangerDialog extends StatelessWidget {
  const _DangerDialog({
    required this.icon,
    required this.title,
    required this.text,
    required this.help,
    required this.button,
    super.key,
  });

  final IconData icon;
  final String title;
  final String text;
  final String help;
  final String button;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      icon: CircleAvatar(
        radius: 32,
        backgroundColor: colors.error,
        child: Icon(icon, size: 34, color: colors.onError),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 10),
          Text(
            help,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => closeWindow(context),
          child: Text(button),
        ),
      ],
    );
  }
}
