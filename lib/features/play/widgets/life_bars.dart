import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../domain/booster.dart';
import '../../../domain/game_config.dart';
import '../../../domain/game_engine.dart';
import '../../../domain/game_state.dart';
import '../../../domain/life.dart';
import '../panel/details_dialog.dart';

/// Details windows of the three metrics, for the Life tab.
enum LifeMetric { energy, happiness, health }

Future<void> showLifeMetric(BuildContext context, LifeMetric metric) =>
    showDetails(context, switch (metric) {
      LifeMetric.energy => energyDetails,
      LifeMetric.happiness => happinessDetails,
      LifeMetric.health => healthDetails,
    });

const Color energyColor = Color(0xFFF59E0B);
const Color happinessColor = Color(0xFFEC4899);
const Color healthColor = Color(0xFF10B981);

/// Energy, happiness and health as three small bars. They sit in the
/// tap-to-work area, so they only show; the Life tab explains them.
class LifeBars extends ConsumerWidget {
  const LifeBars({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final engine = ref.watch(gameEngineProvider);
    final life = state.life;
    return Row(
      children: [
        _Bar(
          key: const Key('bar-energy'),
          icon: Icons.bolt_rounded,
          color: energyColor,
          value: life.energy,
          max: engine.maxEnergy(state),
        ),
        const SizedBox(width: 8),
        _Bar(
          key: const Key('bar-happiness'),
          icon: Icons.sentiment_satisfied_rounded,
          color: happinessColor,
          value: life.happiness,
          max: 100 * lifePoint,
        ),
        const SizedBox(width: 8),
        _Bar(
          key: const Key('bar-health'),
          icon: Icons.favorite_rounded,
          color: healthColor,
          value: life.health,
          max: 100 * lifePoint,
        ),
      ],
    );
  }
}

/// Whole points, rounded down: 72.9 shows as 72.
String points(int lifePoints) => '${lifePoints ~/ lifePoint}';

/// A daily change shown per month of 30 days, where it is big enough to
/// read, such as "+0.75".
String signedPerMonth(int perDay) => signed(perDay * 30);

/// A change such as "+0.15" or "-0.30".
String signed(int lifePoints) {
  final value = lifePoints / lifePoint;
  return '${value >= 0 ? '+' : ''}${value.toStringAsFixed(2)}';
}

DetailsCard energyDetails(BuildContext context, WidgetRef ref) {
  final state = ref.watch(gameControllerProvider);
  final engine = ref.watch(gameEngineProvider);
  // Shown per second of play: that is how the player feels it.
  final refill =
      engine.energyRefillPerDay(state) *
      engine.config.gameMinutesPerTick /
      GameConfig.minutesPerDay /
      lifePoint;
  return DetailsCard(
    icon: Icons.bolt_rounded,
    color: energyColor,
    title: 'Energy',
    description:
        'Each tap costs 1 energy. At 0 you are tired and taps pay half. '
        'Running out also hurts happiness.',
    facts: [
      (
        'Energy',
        '${points(state.life.energy)} / ${points(engine.maxEnergy(state))}',
      ),
      ('Refill', '${refill.toStringAsFixed(1)} a second'),
      ('Ran out today', '${state.life.exhaustionsToday} times'),
      if (engine.isNapping(state))
        (
          'Asleep',
          '${(state.life.napUntilMinute - state.elapsedMinutes) ~/ 60} h left',
        ),
      if (engine.effectMinutesLeft(state, TimedEffectKind.refillSlower) > 0)
        (
          'Coffee crash',
          '${engine.effectMinutesLeft(state, TimedEffectKind.refillSlower) ~/ 60} h left',
        ),
    ],
    note:
        'Better housing refills faster, unhappiness refills slower, and '
        'every holiday trip refills it all.',
  );
}

DetailsCard happinessDetails(BuildContext context, WidgetRef ref) {
  final state = ref.watch(gameControllerProvider);
  final engine = ref.watch(gameEngineProvider);
  final c = engine.config;
  return DetailsCard(
    icon: Icons.sentiment_satisfied_rounded,
    color: happinessColor,
    title: 'Happiness',
    description:
        'Below ${c.lowHappiness}, energy refills half as fast and taps earn '
        '${100 - c.lowHappinessTapPercent}% less. Above ${c.highHappiness}, '
        'taps earn ${c.highHappinessTapPercent - 100}% more.',
    facts: [
      ('Happiness', '${points(state.life.happiness)} / 100'),
      (
        'From how you live',
        '${signedPerMonth(engine.choicesHappinessPerDay(state))} a month',
      ),
      ('Tap income now', '${engine.happinessTapPercent(state)}%'),
    ],
    note:
        'A month of growing richer adds '
        '${signedPerMonth(c.goodDayHappiness)}, a month of growing poorer '
        'takes it away. A month in debt costs '
        '${signedPerMonth(-c.debtHappiness)}, and running out of energy '
        'every day ${signedPerMonth(-c.exhaustionHappiness)}.',
  );
}

DetailsCard healthDetails(BuildContext context, WidgetRef ref) {
  final state = ref.watch(gameControllerProvider);
  final engine = ref.watch(gameEngineProvider);
  final yearly =
      engine.healthDeclinePerDay(state) * GameConfig.daysPerYear / lifePoint;
  return DetailsCard(
    icon: Icons.favorite_rounded,
    color: healthColor,
    title: 'Health',
    description:
        'Health falls with age, faster after 50 and again after 70. When it '
        'reaches 0, your life ends.',
    facts: [
      ('Health', '${points(state.life.health)} / 100'),
      ('Falling now', '${yearly.toStringAsFixed(1)} a year'),
      ('Age', '${engine.ageYears(state)}'),
      if (engine.boosterHealthSlowerPercent(state) > 0)
        ('Boosters', '${engine.boosterHealthSlowerPercent(state)}% slower'),
    ],
    note: healthNote(engine, state),
  );
}

/// What speeds up health loss right now.
String healthNote(GameEngine engine, GameState state) {
  final parts = [
    'Better food and health care slow it down.',
    if (state.balance.isNegative) 'Debt doubles it.',
    if (state.life.happiness < engine.config.lowHappiness * lifePoint)
      'Being unhappy speeds it up.',
    if (state.life.health < 40 * lifePoint)
      'Low health makes health care pricier and lowers max energy.',
  ];
  return parts.join(' ');
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.icon,
    required this.color,
    required this.value,
    required this.max,
    super.key,
  });

  final IconData icon;
  final Color color;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final share = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 3),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                // Glides to a new value instead of jumping there.
                child: TweenAnimationBuilder(
                  tween: Tween(end: share),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (context, shown, _) => LinearProgressIndicator(
                    value: shown,
                    minHeight: 7,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.18),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 24,
              child: Text(
                points(value),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
