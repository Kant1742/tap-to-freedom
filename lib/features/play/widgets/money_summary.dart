import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../domain/money.dart';
import '../../../domain/story_rules.dart';
import '../../../domain/venture.dart';
import '../work_feedback.dart';
import 'life_bars.dart';

/// Cash and age on a bright banner, then per tap, income, spending and the daily
/// result as colourful tiles.
class MoneySummary extends ConsumerWidget {
  const MoneySummary({super.key});

  static const TextStyle _smallStyle = TextStyle(
    color: Colors.white,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.1,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final engine = ref.watch(gameEngineProvider);
    final result = engine.resultPerDay(state);
    final freeDays = engine.freeDaysLeft(state);
    final halfDays = engine.halfPaidDaysLeft(state);
    final inDebt = state.balance.isNegative;
    final team = engine.teamIncomePerDay(state);
    final teamStopped =
        engine.isTeamIdle(state) &&
        engine.ownedVentures(state, VentureGroup.team).isNotEmpty;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 9, 18, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: inDebt
                  ? const [Color(0xFFF87171), Color(0xFFDC2626)]
                  : const [Color(0xFF34D399), Color(0xFF059669)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      !inDebt
                          ? 'Cash'
                          : engine.isPrisonNear(state)
                          ? '${engine.forcedSale(state) == null ? 'In debt: prison' : 'Forced sale'} '
                                'in ${engine.daysToPrison(state)} '
                                '${engine.daysToPrison(state) == 1 ? 'day' : 'days'}'
                          : 'In debt: work to pay it off',
                      key: const Key('cash-label'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _smallStyle,
                    ),
                  ),
                  Text(
                    // The days matter while the parents still help.
                    engine.halfPaidDaysLeft(state) > 0 ||
                            engine.freeDaysLeft(state) > 0
                        ? 'Age ${engine.ageYears(state)} · '
                              'Day ${engine.dayOfLife(state)}'
                        : 'Age ${engine.ageYears(state)}',
                    key: const Key('age'),
                    style: _smallStyle,
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _TapPulse(
                  child: Text(
                    state.balance.format(),
                    key: const Key('balance'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _Tile(
              icon: Icons.touch_app_rounded,
              color: const Color(0xFFF59E0B),
              label: 'Per tap',
              value: engine.ratePerClick(state).format(),
            ),
            const SizedBox(width: 8),
            _Tile(
              icon: Icons.savings_rounded,
              color: const Color(0xFF3B82F6),
              label: teamStopped
                  ? 'Team stopped: tap'
                  : team > Money.zero
                  ? 'Income + team / day'
                  : 'Income / day',
              value: (engine.passiveIncomePerDay(state) + team).format(),
            ),
            const SizedBox(width: 8),
            _Tile(
              icon: Icons.shopping_bag_rounded,
              color: const Color(0xFFEC4899),
              label: freeDays > 0
                  ? 'Free: $freeDays ${freeDays == 1 ? 'day' : 'days'} left'
                  : halfDays > 0
                  ? 'Half paid: $halfDays d left'
                  : 'Spending / day',
              value: engine.spendingPerDay(state).format(),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const LifeBars(),
        const SizedBox(height: 6),
        _ResultBar(result: result),
      ],
    );
  }
}

/// Makes [child] swell for a moment on every tap of work.
class _TapPulse extends ConsumerStatefulWidget {
  const _TapPulse({required this.child});

  final Widget child;

  @override
  ConsumerState<_TapPulse> createState() => _TapPulseState();
}

class _TapPulseState extends ConsumerState<_TapPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.07,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.07,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 3,
    ),
  ]).animate(_pulse);
  late final ValueNotifier<int> _taps = ref.read(workFeedbackProvider).taps;

  @override
  void initState() {
    super.initState();
    _taps.addListener(_onTap);
  }

  void _onTap() => _pulse.forward(from: 0);

  @override
  void dispose() {
    _taps.removeListener(_onTap);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    alignment: Alignment.centerLeft,
    child: widget.child,
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    // Long amounts and labels shrink to fit; the lines keep their height, so
    // the three tiles stay equally tall.
    final scaler = MediaQuery.textScalerOf(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: scaler.scale(23),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: 4),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: scaler.scale(16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultBar extends StatelessWidget {
  const _ResultBar({required this.result});

  final Money result;

  @override
  Widget build(BuildContext context) {
    final good = !result.isNegative;
    final color = good ? AppTheme.gain : const Color(0xFFDC2626);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            good ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Result without working',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${good ? '+' : ''}${result.format()} / day',
            style: TextStyle(color: color, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}
