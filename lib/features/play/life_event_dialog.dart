import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/close_window.dart';
import '../../app/theme.dart';
import '../../application/game_controller.dart';
import '../../application/game_sounds.dart';
import '../../domain/booster.dart';
import '../../domain/child.dart';
import '../../domain/conditions.dart';
import '../../domain/game_engine.dart';
import '../../domain/game_state.dart';
import '../../domain/life_event.dart';
import '../../domain/money.dart';
import '../../domain/story_rules.dart';
import 'name_child.dart';
import 'news_window.dart';
import 'widgets/life_bars.dart';
import '../../l10n/tr.dart';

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
    final title = ref.watch(
      gameControllerProvider.select((s) => engine.tell(s, event.title)),
    );
    return FilledButton.icon(
      key: const Key('life-event'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      onPressed: () => showLifeEvent(context, ref, event),
      icon: const Icon(Icons.mark_chat_unread_rounded, size: 18),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const _TimeLeft(prefix: ' · '),
        ],
      ),
    );
  }
}

/// The time left to answer, such as "1:45". Nothing for an event that waits.
class _TimeLeft extends ConsumerWidget {
  const _TimeLeft({required this.prefix, this.style});

  final String prefix;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ValueListenableBuilder(
    valueListenable: ref.read(gameControllerProvider.notifier).eventSecondsLeft,
    builder: (context, left, _) => left == null
        ? const SizedBox.shrink()
        : Text(
            '$prefix${left ~/ 60}:${'${left % 60}'.padLeft(2, '0')}',
            key: const Key('event-time-left'),
            textAlign: TextAlign.center,
            style: style,
          ),
  );
}

/// Opens [event] for an answer; the game stands still meanwhile, but the
/// time to answer goes on.
Future<void> showLifeEvent(
  BuildContext context,
  WidgetRef ref,
  LifeEventSpec event,
) async {
  await ref
      .read(gameControllerProvider.notifier)
      .whileAnswering(
        () => showDialog<void>(
          context: context,
          builder: (_) => LifeEventDialog(event: event),
        ),
      );
  // A newborn gets its name at once.
  if (const {childEventId, anotherChildEventId}.contains(event.id) &&
      context.mounted) {
    await showNameChild(context, ref);
  }
}

/// A life event: what happened, the answers, then how it turned out.
class LifeEventDialog extends ConsumerStatefulWidget {
  const LifeEventDialog({required this.event, super.key});

  final LifeEventSpec event;

  @override
  ConsumerState<LifeEventDialog> createState() => _LifeEventDialogState();
}

class _LifeEventDialogState extends ConsumerState<LifeEventDialog> {
  (EventOutcome, Money)? _result;
  bool _late = false;

  /// Whom it is about, from before the answer: then the event is over.
  late final Child _child;
  late final List<Child> _siblings;
  late final ValueNotifier<(EventOutcome, Money)?> _timeUp = ref
      .read(gameControllerProvider.notifier)
      .eventTimeUp;

  @override
  void initState() {
    super.initState();
    final engine = ref.read(gameEngineProvider);
    final state = ref.read(gameControllerProvider);
    _child = engine.eventChild(state);
    _siblings = engine.siblingsOf(state, state.story.eventChild ?? 0);
    _timeUp.addListener(_onTimeUp);
  }

  @override
  void dispose() {
    _timeUp.removeListener(_onTimeUp);
    super.dispose();
  }

  void _onTimeUp() {
    final result = _timeUp.value;
    if (result == null || !mounted) return;
    setState(() {
      _result = result;
      _late = true;
    });
  }

  void _answer(int index) {
    final result = ref.read(gameControllerProvider.notifier).answerEvent(index);
    if (result == null) return;
    ref.read(gameSoundsProvider).purchase();
    setState(() => _result = result);
  }

  /// How the character takes the news: never cheerful about something bad,
  /// and thinking while it can still go either way.
  (NewsMood, String) _reaction((EventOutcome, Money)? result) {
    final event = widget.event;
    final hard = hardTimesEvents.any((e) => e.id == event.id);
    if (result == null) {
      return switch (event.mood) {
        EventMood.good => (NewsMood.happy, tr('Oh, what do I say?')),
        EventMood.bad when hard => (
          NewsMood.worried,
          tr('What happens to me now?'),
        ),
        EventMood.bad => (NewsMood.worried, tr('Oh no. What now?')),
        EventMood.unclear => (NewsMood.thinking, tr('Hmm, what to do?')),
      };
    }
    final (o, money) = result;
    // Tired, and happy all the same.
    if (o.newChild) return (NewsMood.happy, tr('Hello, little one!'));
    final signs = [
      o.happiness.sign,
      -o.childHurt.sign,
      o.health.sign,
      o.energy.sign,
      money.cents.sign,
      switch (o.effect) {
        TimedEffectKind.tapMore => 1,
        TimedEffectKind.tapLess => -1,
        _ => 0,
      },
    ];
    final good = signs.contains(1);
    final bad = signs.contains(-1);
    if (bad && !good) {
      return (
        NewsMood.worried,
        hard ? tr('So that is how it went.') : tr('That did not go well.'),
      );
    }
    if (good && !bad && !hard) return (NewsMood.happy, tr('That went well!'));
    return (NewsMood.thinking, tr('So that is how it went.'));
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final result = _result;
    final (mood, speech) = _reaction(result);
    String tell(String text) => _child.tell(text);
    final heard = result == null || _siblings.isEmpty
        ? 0
        : StoryRules.siblingHurt(result.$1.childHurt);
    return NewsWindow(
      key: const Key('life-event-dialog'),
      tone: NewsTone.story,
      mood: mood,
      speech: speech,
      title: tell(widget.event.title),
      text: Column(
        children: [
          if (_late)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                tr('Time is up: {answer}', {
                  'answer': tell(
                    widget.event.choices[widget.event.lateChoice].label,
                  ),
                }),
                key: const Key('event-late'),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          Text(
            tell(result?.$1.text ?? widget.event.text),
            key: Key(result == null ? 'event-text' : 'event-result'),
          ),
          if (result == null && widget.event.mayComeBack)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                key: const Key('event-may-come-back'),
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.history_rounded, size: 18, color: _later),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      tr('This may come back one day'),
                      style: const TextStyle(
                        color: _later,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      facts: result == null ? _offer(engine, state) : _changes(result, heard),
      note: heard > 0 ? tr('Kids talk to each other.') : null,
      button: result == null
          ? null
          : FilledButton(
              key: const Key('event-done'),
              onPressed: () => closeWindow(context),
              child: Text(tr('Go on')),
            ),
      children: [
        if (result?.$1 case EventOutcome(:final right?, :final wrong?)) ...[
          const SizedBox(height: 10),
          _Side(
            key: const Key('event-right'),
            icon: Icons.thumb_up_rounded,
            color: AppTheme.gain,
            label: tr('Why it was right'),
            text: tell(right),
          ),
          const SizedBox(height: 8),
          _Side(
            key: const Key('event-wrong'),
            icon: Icons.thumb_down_rounded,
            color: AppTheme.loss,
            label: tr('Why it was wrong'),
            text: tell(wrong),
          ),
        ],
        if (result == null) ...[
          const SizedBox(height: 10),
          _TimeLeft(
            prefix: tr('Time to decide: '),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          for (final (i, choice) in widget.event.choices.indexed)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == widget.event.choices.length - 1 ? 0 : 8,
              ),
              child: FilledButton.tonal(
                key: Key('event-choice-$i'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: engine.canChoose(state, choice)
                    ? () => _answer(i)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    choice.costTaps == 0
                        ? tell(choice.label)
                        : '${tell(choice.label)} · '
                              '${engine.eventCost(state, choice).formatCompact()}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  static const Color _later = Color(0xFF7C3AED);

  /// What the rival wants to buy, and for how much.
  List<NewsFact> _offer(GameEngine engine, GameState state) {
    final business = widget.event.needsBusiness
        ? engine.biggestBusiness(state)
        : null;
    if (business == null) return const [];
    return [
      (
        icon: Icons.storefront_rounded,
        color: const Color(0xFF2563EB),
        label: tr(business.name),
        value: tr('{amount}/day', {
          'amount': engine.businessIncome(state, business).formatCompact(),
        }),
        valueColor: null,
      ),
      (
        icon: Icons.monetization_on_rounded,
        color: AppTheme.gold,
        label: tr('He offers'),
        value: engine.businessOffer(state, business, 200).formatCompact(),
        valueColor: AppTheme.gain,
      ),
    ];
  }

  /// What the outcome changed, green when it is good and red when it is bad.
  List<NewsFact> _changes((EventOutcome, Money) result, int heard) {
    final (o, money) = result;
    String signed(int n) => n > 0 ? '+$n' : '$n';
    NewsFact fact(
      IconData icon,
      Color color,
      String label,
      String value,
      bool good,
    ) => (
      icon: icon,
      color: color,
      label: label,
      value: value,
      valueColor: good ? AppTheme.gain : AppTheme.loss,
    );
    NewsFact pay(String value, bool good) => fact(
      Icons.touch_app_rounded,
      const Color(0xFFF97316),
      tr('Per tap for {days} days', {'days': o.effectDays}),
      value,
      good,
    );
    NewsFact feels(String who, int hurt) => fact(
      Icons.child_care_rounded,
      const Color(0xFF0EA5E9),
      who,
      switch (hurt) {
        < 0 => tr('Closer to you'),
        1 => tr('A little hurt'),
        2 => tr('Hurt'),
        _ => tr('Deeply hurt'),
      },
      hurt < 0,
    );
    return [
      if (money != Money.zero)
        fact(
          Icons.monetization_on_rounded,
          AppTheme.gold,
          tr('Money'),
          '${money.isNegative ? '' : '+'}${money.format()}',
          !money.isNegative,
        ),
      if (o.happiness != 0)
        fact(
          Icons.sentiment_satisfied_rounded,
          happinessColor,
          tr('Happiness'),
          signed(o.happiness),
          o.happiness > 0,
        ),
      if (o.childHurt != 0) feels(_child.name, o.childHurt),
      if (heard != 0)
        feels(
          _siblings.length < 3
              ? _siblings.map((c) => c.name).join(tr(' and '))
              : tr('The other kids'),
          heard,
        ),
      if (o.health != 0)
        fact(
          Icons.favorite_rounded,
          healthColor,
          tr('Health'),
          signed(o.health),
          o.health > 0,
        ),
      if (o.energy != 0)
        fact(
          Icons.bolt_rounded,
          energyColor,
          tr('Energy'),
          signed(o.energy),
          o.energy > 0,
        ),
      if (o.effect == TimedEffectKind.tapMore)
        pay('+${o.effectPercent}%', true),
      if (o.effect == TimedEffectKind.tapLess)
        pay('-${o.effectPercent}%', false),
    ];
  }
}

/// One side of a hard choice, after it was made.
class _Side extends StatelessWidget {
  const _Side({
    required this.icon,
    required this.color,
    required this.label,
    required this.text,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(icon, size: 18, color: color),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w900),
            ),
            Text(text),
          ],
        ),
      ),
    ],
  );
}
