import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../domain/booster.dart';
import '../../domain/life_event.dart';
import '../../domain/money.dart';
import '../../domain/story_rules.dart';

/// Says that something happened and waits for the player to look. It never
/// opens by itself, so a tap of work cannot choose an answer by accident.
class LifeEventPill extends ConsumerWidget {
  const LifeEventPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final event = ref.watch(
      gameControllerProvider.select((s) => engine.pendingEvent(s)),
    );
    if (event == null) return const SizedBox.shrink();
    return FilledButton.icon(
      key: const Key('life-event'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      onPressed: () => showLifeEvent(context, ref, event),
      icon: const Icon(Icons.mark_chat_unread_rounded, size: 18),
      label: Text(event.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

/// Opens [event] for an answer; time stands still meanwhile.
Future<void> showLifeEvent(
  BuildContext context,
  WidgetRef ref,
  LifeEventSpec event,
) => ref
    .read(gameControllerProvider.notifier)
    .whilePaused(
      () => showDialog<void>(
        context: context,
        builder: (_) => LifeEventDialog(event: event),
      ),
    );

/// A life event: what happened, the answers, then how it turned out.
class LifeEventDialog extends ConsumerStatefulWidget {
  const LifeEventDialog({required this.event, super.key});

  final LifeEventSpec event;

  @override
  ConsumerState<LifeEventDialog> createState() => _LifeEventDialogState();
}

class _LifeEventDialogState extends ConsumerState<LifeEventDialog> {
  (EventOutcome, Money)? _result;

  void _answer(int index) {
    final result = ref.read(gameControllerProvider.notifier).answerEvent(index);
    if (result == null) return;
    ref.read(gameSoundsProvider).purchase();
    setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final text = Theme.of(context).textTheme;
    final result = _result;
    return Dialog(
      key: const Key('life-event-dialog'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              result == null
                  ? Icons.mark_chat_unread_rounded
                  : Icons.auto_stories_rounded,
              size: 40,
              color: const Color(0xFF7C3AED),
            ),
            const SizedBox(height: 8),
            Text(
              widget.event.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              result?.$1.text ?? widget.event.text,
              key: Key(result == null ? 'event-text' : 'event-result'),
              textAlign: TextAlign.center,
              style: text.bodyLarge,
            ),
            const SizedBox(height: 16),
            if (result == null)
              for (final (i, choice) in widget.event.choices.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton.tonal(
                    key: Key('event-choice-$i'),
                    onPressed: engine.canChoose(state, choice)
                        ? () => _answer(i)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        choice.costTaps == 0
                            ? choice.label
                            : '${choice.label} · '
                                  '${engine.eventCost(state, choice).formatCompact()}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
            else ...[
              for (final (line, good) in _changes(result))
                Text(
                  line,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: good ? AppTheme.gain : AppTheme.loss,
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('event-done'),
                onPressed: () => closeWindow(context),
                child: const Text('Go on'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// What the outcome changed, and whether each change is good.
  static List<(String, bool)> _changes((EventOutcome, Money) result) {
    final (o, money) = result;
    String signed(int n) => n > 0 ? '+$n' : '$n';
    return [
      if (money > Money.zero) ('+${money.format()}', true),
      if (money.isNegative) (money.format(), false),
      if (o.happiness != 0)
        ('${signed(o.happiness)} happiness', o.happiness > 0),
      if (o.health != 0) ('${signed(o.health)} health', o.health > 0),
      if (o.energy != 0) ('${signed(o.energy)} energy', o.energy > 0),
      if (o.effect == TimedEffectKind.tapMore)
        ('+${o.effectPercent}% per tap for ${o.effectDays} days', true),
      if (o.effect == TimedEffectKind.tapLess)
        ('-${o.effectPercent}% per tap for ${o.effectDays} days', false),
    ];
  }
}
