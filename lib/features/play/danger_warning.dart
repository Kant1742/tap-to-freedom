import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game_controller.dart';
import '../../domain/scenario_rules.dart';

/// Warns that staying in debt ends in prison, and says what helps.
class DebtWarning extends ConsumerWidget {
  const DebtWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final days = ref.watch(gameEngineProvider).daysToPrison(state);
    return _DangerDialog(
      key: const Key('debt-warning'),
      icon: Icons.gavel_rounded,
      title: 'Debt collectors',
      text:
          'You owe ${(-state.balance).format()}. Pay it back within $days '
          'days or you go to prison, and this life is over.',
      help: 'Keep working, do a gig, sell investments or live cheaper.',
      button: 'I will pay',
    );
  }
}

/// Warns that the scenario's goal has to be reached within a year.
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
      title: 'One year left',
      text: '${scenario.goalText}, or this life is over.',
      help: 'So far: ${engine.goalProgress(state)}',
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
          onPressed: () => Navigator.of(context).pop(),
          child: Text(button),
        ),
      ],
    );
  }
}
