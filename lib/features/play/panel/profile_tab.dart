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
                  title: scenario.name,
                  subtitle: scenario.hasGoal
                      ? '${engine.goalProgress(state)} · ${scenario.goalText}'
                      : scenario.goal,
                  onTap: () => showDetails(context, (context, ref) {
                    final s = ref.watch(gameControllerProvider);
                    final hard = engine.conditionsOf(s);
                    return DetailsCard(
                      icon: icon,
                      color: color,
                      title: scenario.name,
                      flavor: scenario.tagline,
                      description: scenario.hasGoal
                          ? '${scenario.goalText}.${engine.goalDaysLeft(s) == null ? '' : ' If you miss it, this life is over.'}'
                          : '${scenario.goal}.',
                      facts: [
                        if (scenario.hasGoal) ('Goal', engine.goalProgress(s)),
                        if (engine.goalDaysLeft(s) case final days?)
                          ('Time left', '$days days'),
                        if (scenario.hasGoal)
                          (
                            'Reward',
                            experiencePerTap(scenario.stars, engine.config),
                          ),
                      ],
                      note: hard.notes.isNotEmpty
                          ? hard.notes.join('\n')
                          : scenario.isHard
                          ? 'The hard times are behind you.'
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
                  title: place.name,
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
    tooltip: 'Settings',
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
  String count(int n) => _grouped(n);
  const income = Color(0xFF16A34A);
  const spending = Color(0xFFDB2777);
  const wealth = Color(0xFF0284C7);

  return [
    (
      'Wealth',
      [
        _Bars(
          color: wealth,
          empty: 'Nothing saved yet.',
          values: [
            ('Cash', state.balance),
            ('In the bank', state.deposit),
            ('Investments', invested),
            ('Businesses', businesses),
            ('In a deal', deal),
          ],
        ),
        _Result('Deals, won or lost', story.dealProfit),
        _Result('Life events, won or lost', story.eventMoney),
        _Result('Investments sold', s.investmentGains),
      ],
    ),
    (
      'Income by source',
      [
        _Bars(
          color: income,
          empty: 'Nothing earned yet.',
          values: [
            ('Work', s.workEarned),
            ('Gigs', s.gigEarned),
            ('Projects', story.projectEarned),
            ('Your team', story.teamEarned),
            ('Businesses', story.businessEarned),
            ('Bank interest', s.interestEarned),
            ('Dividends and bonds', s.investmentIncome),
            ('Perks', s.storeCash),
          ],
        ),
      ],
    ),
    (
      'Spending',
      [
        _Bars(
          color: spending,
          empty: 'Nothing spent yet.',
          values: [
            ('Living costs', s.livingPaid),
            ('Career upgrades', s.upgradeSpent),
            ('Tools', s.itemSpent),
            ('Skills', s.skillSpent),
            ('Boosts', s.boostSpent),
            ('Team, businesses, dreams', story.ventureSpent),
            ('Trading fees', s.feesPaid),
          ],
        ),
      ],
    ),
    (
      'Work',
      [
        _Tiles([
          ('Taps', count(s.taps), const Key('stat-taps')),
          ('Per tap now', _perTap(engine.ratePerClick(state)), null),
          ('Upgrades', count(state.upgradesBought), null),
          ('Gigs done', count(s.gigs), null),
          ('Projects done', count(story.projectsDone), null),
          (
            'Skill levels',
            count(state.skills.values.fold(0, (a, b) => a + b)),
            null,
          ),
          (
            'Team',
            '${owned(VentureGroup.team)} of ${all(VentureGroup.team)}',
            null,
          ),
          (
            'Tools',
            '${state.items.length} of ${engine.config.items.length}',
            null,
          ),
          (
            'Businesses',
            '${owned(VentureGroup.business)} of ${all(VentureGroup.business)}',
            null,
          ),
        ]),
      ],
    ),
    (
      'Life',
      [
        _Tiles([
          ('Age', '${engine.ageYears(state)}', null),
          ('Years lived', count(engine.yearsLived(state).floor()), null),
          ('Job', engine.career(state).title, null),
          ('Health', '${state.life.health ~/ lifePoint} / 100', null),
          ('Happiness', '${state.life.happiness ~/ lifePoint} / 100', null),
          ('Out of energy', '${count(s.exhaustions)}x', null),
          (
            'Dreams',
            '${owned(VentureGroup.dream)} of ${all(VentureGroup.dream)}',
            null,
          ),
          ('Life events', count(story.eventLog.length), null),
          (
            'Achievements',
            '${engine.reachedAchievements(state)} of ${engine.achievements.length}',
            null,
          ),
          if (story.legacyStars > 0)
            (
              'Past-life experience',
              experiencePerTap(story.legacyStars, engine.config),
              null,
            ),
        ]),
      ],
    ),
    (
      'Economy',
      [
        _Tiles([
          (
            'Inflation',
            '${(engine.inflationBp(state) / 100).toStringAsFixed(1)}%',
            null,
          ),
          (
            'Prices since start',
            '${state.economy.priceFactor.toStringAsFixed(2)}x',
            null,
          ),
          (
            'Bank interest',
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

String _grouped(int n) {
  final digits = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

Money _totalIncome(GameState state) {
  final s = state.stats;
  final story = state.story;
  return s.workEarned +
      s.gigEarned +
      s.interestEarned +
      s.investmentIncome +
      story.teamEarned +
      story.businessEarned +
      story.projectEarned +
      s.storeCash;
}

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
          const Text(
            'Net worth',
            style: TextStyle(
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
              small('Earned', _totalIncome(state)),
              small('Spent', spent),
              small('Most cash', s.peakBalance),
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
                title,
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
