import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../domain/game_engine.dart';
import '../../../domain/game_state.dart';
import '../../../domain/life.dart';
import '../../../domain/money.dart';
import '../../../domain/place_rules.dart';
import '../../../domain/scenario_rules.dart';
import '../../../domain/story_rules.dart';
import '../../../domain/venture.dart';
import '../../settings/settings_screen.dart';
import '../scenario_picker.dart';
import '../tips.dart';
import '../welcome.dart';
import '../widgets/tap_field.dart';
import 'details_dialog.dart';
import 'panel_row.dart';
import '../../../l10n/tr.dart';

/// Everything about this life so far in numbers. Looking at them is no break
/// from work: a tap anywhere but on a button earns money.
class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final engine = ref.watch(gameEngineProvider);
    final scenario = engine.scenarioOf(state);
    final (icon, color) = scenarioLook(scenario.id);
    return TapField(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        children: [
          PanelCard(
            children: [
              NotWork(
                child: PanelRow(
                  key: const Key('scenario'),
                  icon: icon,
                  color: color,
                  title: tr(scenario.name),
                  subtitle: scenario.hasGoal
                      ? '${engine.goalProgress(state)} · ${scenario.goalText}'
                      : tr(scenario.goal),
                  onTap: () => showDetails(context, (context, ref) {
                    final s = ref.watch(gameControllerProvider);
                    final hard = engine.conditionsOf(s);
                    return DetailsCard(
                      icon: icon,
                      color: color,
                      title: tr(scenario.name),
                      flavor: tr(scenario.tagline),
                      description: scenario.hasGoal
                          ? '${scenario.goalText}.${engine.goalDaysLeft(s) == null ? '' : tr(' If you miss it, this life is over.')}'
                          : '${tr(scenario.goal)}.',
                      facts: [
                        if (scenario.hasGoal)
                          (tr('Goal'), engine.goalProgress(s)),
                        if (engine.goalDaysLeft(s) case final days?)
                          (tr('Time left'), tr('{days} days', {'days': days})),
                        if (scenario.hasGoal)
                          (
                            tr('Reward'),
                            experiencePerTap(scenario.stars, engine.config),
                          ),
                      ],
                      note: hard.notes.isNotEmpty
                          ? hard.notes.join('\n')
                          : scenario.isHard
                          ? tr('The hard times are behind you.')
                          : null,
                    );
                  }),
                ),
              ),
              if (engine.placeOf(state) case final place?)
                PanelRow(
                  key: const Key('place'),
                  icon: Icons.signpost_rounded,
                  color: const Color(0xFF0369A1),
                  title: tr(place.name),
                  subtitle: [for (final (line, _) in place.effects) line]
                      .join(' · '),
                ),
            ],
          ),
          _NetWorthCard(state: state, engine: engine),
          const SizedBox(height: 12),
          for (final (title, rows) in profileSections(state, engine))
            _SectionCard(title: title, children: rows),
        ],
      ),
    );
  }
}

/// The gear in the panel's header on the Profile tab.
class SettingsButton extends ConsumerWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    key: const Key('open-settings'),
    tooltip: tr('Settings'),
    onPressed: () => _openSettings(context, ref),
    icon: const Icon(Icons.settings_rounded),
  );

  /// Opens Settings with the game paused, and the tips after it if the
  /// player asked for them.
  Future<void> _openSettings(BuildContext context, WidgetRef ref) async {
    final game = ref.read(gameControllerProvider.notifier);
    final tips = ref.read(tipsProvider.notifier);
    final result = await game.whilePaused(
      () => context.push<SettingsResult>(SettingsScreen.path),
    );
    if (result == SettingsResult.showTips) await game.whilePaused(tips.show);
  }
}

/// Every number about this life, by section: the Profile tab shows them
/// all, the end-of-life screen one section per page.
List<(String, List<Widget>)> profileSections(
  GameState state,
  GameEngine engine,
) {
  final s = state.stats;
  final story = state.story;
  int owned(VentureGroup g) => engine.ownedVentures(state, g).length;
  int all(VentureGroup g) =>
      engine.config.ventures.where((v) => v.group == g).length;
  final businesses = engine.businessValue(state);
  final deal = story.deal?.stake ?? Money.zero;
  final invested =
      engine.netWorth(state) -
      state.balance -
      state.deposit -
      businesses -
      deal;
  String count(int n) => grouped(n);
  const income = Color(0xFF16A34A);
  const spending = Color(0xFFDB2777);
  const wealth = Color(0xFF0284C7);

  return [
    (
      tr('Wealth'),
      [
        _Bars(
          color: wealth,
          empty: tr('Nothing saved yet.'),
          values: [
            (tr('Cash'), state.balance),
            (tr('In the bank'), state.deposit),
            (tr('Investments'), invested),
            (tr('Businesses'), businesses),
            (tr('In a deal'), deal),
          ],
        ),
        _Result(tr('Deals, won or lost'), story.dealProfit),
        _Result(tr('Life events, won or lost'), story.eventMoney),
        _Result(tr('Investments sold'), s.investmentGains),
      ],
    ),
    (
      tr('Income by source'),
      [
        _Bars(
          color: income,
          empty: tr('Nothing earned yet.'),
          values: [
            (tr('Work'), s.workEarned),
            (tr('Gigs'), s.gigEarned),
            (tr('Projects'), story.projectEarned),
            (tr('Your team'), story.teamEarned),
            (tr('Businesses'), story.businessEarned),
            (tr('Bank interest'), s.interestEarned),
            (tr('Dividends and bonds'), s.investmentIncome),
            (tr('Perks'), s.storeCash),
          ],
        ),
      ],
    ),
    (
      tr('Spending'),
      [
        _Bars(
          color: spending,
          empty: tr('Nothing spent yet.'),
          values: [
            (tr('Living costs'), s.livingPaid),
            (tr('Career upgrades'), s.upgradeSpent),
            (tr('Tools'), s.itemSpent),
            (tr('Skills'), s.skillSpent),
            (tr('Boosts'), s.boostSpent),
            (tr('Team, businesses, dreams'), story.ventureSpent),
            (tr('Trading fees'), s.feesPaid),
          ],
        ),
      ],
    ),
    (
      tr('Work'),
      [
        _Tiles([
          (tr('Taps'), count(s.taps), const Key('stat-taps')),
          (tr('Per tap now'), _perTap(engine.ratePerClick(state)), null),
          (tr('Upgrades'), count(state.upgradesBought), null),
          (tr('Gigs done'), count(s.gigs), null),
          (tr('Projects done'), count(story.projectsDone), null),
          (
            tr('Skill levels'),
            count(state.skills.values.fold(0, (a, b) => a + b)),
            null,
          ),
          (
            tr('Team'),
            tr('{count} of {all}', {
              'count': owned(VentureGroup.team),
              'all': all(VentureGroup.team),
            }),
            null,
          ),
          (
            tr('Tools'),
            tr('{count} of {all}', {
              'count': state.items.length,
              'all': engine.config.items.length,
            }),
            null,
          ),
          (
            tr('Businesses'),
            tr('{count} of {all}', {
              'count': owned(VentureGroup.business),
              'all': all(VentureGroup.business),
            }),
            null,
          ),
        ]),
      ],
    ),
    (
      tr('Life'),
      [
        _Tiles([
          (tr('Age'), '${engine.ageYears(state)}', null),
          (tr('Years lived'), count(engine.yearsLived(state).floor()), null),
          (tr('Job'), engine.career(state).title, null),
          (tr('Health'), '${state.life.health ~/ lifePoint} / 100', null),
          (tr('Happiness'), '${state.life.happiness ~/ lifePoint} / 100', null),
          (
            tr('Out of energy'),
            tr('{count}x', {'count': count(s.exhaustions)}),
            null,
          ),
          (
            tr('Dreams'),
            tr('{count} of {all}', {
              'count': owned(VentureGroup.dream),
              'all': all(VentureGroup.dream),
            }),
            null,
          ),
          (tr('Life events'), count(story.eventLog.length), null),
          (
            tr('Achievements'),
            tr('{count} of {all}', {
              'count': engine.reachedAchievements(state),
              'all': engine.achievements.length,
            }),
            null,
          ),
          if (story.legacyStars > 0)
            (
              tr('Past-life experience'),
              experiencePerTap(story.legacyStars, engine.config),
              null,
            ),
        ]),
      ],
    ),
    (
      tr('Economy'),
      [
        _Tiles([
          (
            tr('Inflation'),
            '${(engine.inflationBp(state) / 100).toStringAsFixed(1)}%',
            null,
          ),
          (
            tr('Prices since start'),
            tr('{count}x', {
              'count': state.economy.priceFactor.toStringAsFixed(2),
            }),
            null,
          ),
          (
            tr('Bank interest'),
            '${(engine.bankRateBp(state) / 100).toStringAsFixed(1)}%',
            null,
          ),
        ]),
      ],
    ),
  ];
}

/// Small pay with its cents, like the tile at the top; big pay in short.
String _perTap(Money rate) =>
    rate < const Money.dollars(1000) ? rate.format() : rate.formatCompact();

/// The headline of the stats: net worth, and what came in and went out.
class _NetWorthCard extends StatelessWidget {
  const _NetWorthCard({required this.state, required this.engine});

  final GameState state;
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final s = state.stats;
    final story = state.story;
    final spent =
        s.livingPaid +
        s.upgradeSpent +
        s.itemSpent +
        s.skillSpent +
        s.boostSpent +
        story.ventureSpent +
        s.feesPaid;
    Widget small(String label, Money value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          Text(
            value.formatCompact(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF065F46)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Net worth'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              engine.netWorth(state).format(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              small(tr('Earned'), state.earned + state.stats.storeCash),
              small(tr('Spent'), spent),
              small(tr('Most cash'), s.peakBalance),
            ],
          ),
        ],
      ),
    );
  }
}

/// One section of the stats on its own soft card.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  static const Map<String, (IconData, Color)> _looks = {
    'Wealth': (Icons.account_balance_wallet_rounded, Color(0xFF0284C7)),
    'Income by source': (Icons.trending_up_rounded, Color(0xFF16A34A)),
    'Spending': (Icons.shopping_bag_rounded, Color(0xFFDB2777)),
    'Work': (Icons.work_rounded, Color(0xFFD97706)),
    'Life': (Icons.favorite_rounded, Color(0xFFDC2626)),
    'Economy': (Icons.public_rounded, Color(0xFF7C3AED)),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _looks[title] ?? (Icons.star_rounded, AppTheme.gold);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: panelCardColor(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                tr(title),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

/// Amounts as bars, the largest first. What is zero is left out.
class _Bars extends StatelessWidget {
  const _Bars({required this.color, required this.values, required this.empty});

  final Color color;
  final List<(String, Money)> values;

  /// Shown when every amount is zero.
  final String empty;

  @override
  Widget build(BuildContext context) {
    final shown = values.where((v) => v.$2 > Money.zero).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    if (shown.isEmpty) return Text(empty);
    final most = shown.first.$2.cents;
    return Column(
      children: [
        for (final (label, value) in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      value.formatCompact(),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (value.cents / most).clamp(0.015, 1),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Money won or lost, green or red. Nothing while it is zero.
class _Result extends StatelessWidget {
  const _Result(this.label, this.value);

  final String label;
  final Money value;

  @override
  Widget build(BuildContext context) {
    if (value == Money.zero) return const SizedBox.shrink();
    final lost = value < Money.zero;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            '${lost ? '' : '+'}${value.formatCompact()}',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: lost ? AppTheme.loss : AppTheme.gain,
            ),
          ),
        ],
      ),
    );
  }
}

/// Short facts, three in a row: a big number with its label under it.
class _Tiles extends StatelessWidget {
  const _Tiles(this.facts);

  final List<(String, String, Key?)> facts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget tile((String, String, Key?) fact) => Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        key: fact.$3,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              fact.$2,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              fact.$1,
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < facts.length; i += 3)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: Row(
              children: [
                for (var j = i; j < i + 3; j++) ...[
                  if (j > i) const SizedBox(width: 8),
                  Expanded(
                    child: j < facts.length
                        ? tile(facts[j])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
