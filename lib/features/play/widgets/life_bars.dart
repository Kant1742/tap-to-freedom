import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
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
          // Achievements raise the most, so it can be over 100.
          showMax: true,
        ),
        const SizedBox(width: 8),
        _Bar(
          key: const Key('bar-happiness'),
          icon: Icons.sentiment_satisfied_rounded,
          color: happinessColor,
          value: life.happiness,
          max: 100 * lifePoint,
          trendPerDay: life.happinessTrend,
        ),
        const SizedBox(width: 8),
        _Bar(
          key: const Key('bar-health'),
          icon: Icons.favorite_rounded,
          color: healthColor,
          value: life.health,
          max: 100 * lifePoint,
          trendPerDay: -engine.healthLossPerDay(state),
        ),
      ],
    );
  }
}

/// Whole points, rounded down: 72.9 shows as 72.
String points(int lifePoints) => '${lifePoints ~/ lifePoint}';

/// A daily change shown per week, for the small bars: "+0.4", or two
/// decimals when it is smaller than that can show, such as "-0.02".
String signedPerWeek(int perDay) {
  final week = perDay * 7 / lifePoint;
  final digits = week.abs() < 0.095 ? 2 : 1;
  final text = week.abs().toStringAsFixed(digits);
  if (double.parse(text) == 0) return '0';
  return '${week > 0 ? '+' : '-'}$text';
}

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
      (
        'Ran out today',
        '${state.life.exhaustionsToday} '
            '${state.life.exhaustionsToday == 1 ? 'time' : 'times'}',
      ),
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
        'every vacation refills it all.',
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
      ('Change now', '${signedPerWeek(state.life.happinessTrend)} a week'),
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
      engine.healthLossPerDay(state) * GameConfig.daysPerYear / lifePoint;
  return DetailsCard(
    icon: Icons.favorite_rounded,
    color: healthColor,
    title: 'Health',
    description:
        'Health falls with age, faster after 50 and again after 70. When it '
        'reaches 0, your life ends.',
    facts: [
      ('Health', '${points(state.life.health)} / 100'),
      (
        'Change now',
        '${signedPerWeek(-engine.healthLossPerDay(state))} a week',
      ),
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
    'Better food and health care slow the decline.',
    if (state.balance.isNegative) 'Debt makes health fall twice as fast.',
    if (state.life.happiness < engine.config.lowHappiness * lifePoint)
      'Being unhappy makes it fall faster too.',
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
    this.showMax = false,
    this.trendPerDay,
    super.key,
  });

  final IconData icon;
  final Color color;
  final int value;
  final int max;

  /// Whether [max] is written after the value, small.
  final bool showMax;

  /// Where it is heading, in life points a day; shown per week.
  final int? trendPerDay;

  @override
  Widget build(BuildContext context) {
    final share = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              Icon(icon, color: color, size: 14),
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
              // Shrinks to leave room for the bar on small phones and with
              // large text.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.max(0, box.maxWidth - 35),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Text.rich(
                        TextSpan(
                          text: points(value),
                          children: [
                            if (showMax)
                              TextSpan(
                                text: ' / ${points(max)}',
                                style: const TextStyle(fontSize: 9),
                              ),
                          ],
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (trendPerDay case final trend?) ...[
                        const SizedBox(width: 3),
                        // A fixed width, so the bar does not jump as the
                        // number changes.
                        SizedBox(
                          width: 24,
                          child: Text(
                            signedPerWeek(trend),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: trend < 0 ? AppTheme.loss : AppTheme.gain,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
