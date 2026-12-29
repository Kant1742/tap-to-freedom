import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/game_controller.dart';
import '../../../domain/game_config.dart';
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
import 'details_dialog.dart';
import 'panel_row.dart';

/// Settings, and everything about this life so far in numbers.
class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider);
    final engine = ref.watch(gameEngineProvider);
    final scenario = engine.scenarioOf(state);
    final (icon, color) = scenarioLook(scenario.id);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [
        PanelRow(
          key: const Key('open-settings'),
          icon: Icons.settings_rounded,
          color: Theme.of(context).colorScheme.primary,
          title: 'Settings',
          subtitle: 'Sound, tips and a new life',
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _openSettings(context, ref),
        ),
        PanelRow(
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
                  ? '${scenario.goalText}.${scenario.beforeAge == null ? '' : ' If you miss it, this life is over.'}'
                  : '${scenario.goal}.',
              facts: [
                if (scenario.hasGoal) ('Goal', engine.goalProgress(s)),
                if (engine.goalDaysLeft(s) case final days?)
                  ('Time left', '$days days'),
                if (scenario.hasGoal) ('Reward', '${scenario.stars} stars'),
              ],
              note: hard.notes.isNotEmpty
                  ? hard.notes.join('\n')
                  : scenario.isHard
                  ? 'The hard times are behind you.'
                  : null,
            );
          }),
        ),
        if (engine.placeOf(state) case final place?)
          PanelRow(
            key: const Key('place'),
            icon: Icons.signpost_rounded,
            color: const Color(0xFF0369A1),
            title: place.name,
            subtitle: [for (final (line, _) in place.effects) line].join(' · '),
          ),
        for (final (title, rows) in profileSections(state, engine)) ...[
          _Section(title),
          ...rows,
        ],
      ],
    );
  }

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
  final days = state.elapsedMinutes ~/ GameConfig.minutesPerDay;
  final totalIncome =
      s.workEarned +
      s.gigEarned +
      s.interestEarned +
      s.investmentIncome +
      story.teamEarned +
      story.businessEarned +
      story.projectEarned +
      s.storeCash;
  final businesses = engine.businessValue(state);
  final deal = story.deal?.stake ?? Money.zero;
  final invested =
      engine.netWorth(state) -
      state.balance -
      state.deposit -
      businesses -
      deal;
  String signed(Money m) => m < Money.zero ? m.format() : '+${m.format()}';
  String count(int n) => _grouped(n);

  return [
    (
      'Life',
      [
        _Stat('Age', '${engine.ageYears(state)}'),
        _Stat('Days on your own', count(days)),
        _Stat('Job', engine.career(state).title),
        _Stat('Health', '${state.life.health ~/ lifePoint} / 100'),
        _Stat('Happiness', '${state.life.happiness ~/ lifePoint} / 100'),
        _Stat('Times out of energy', count(s.exhaustions)),
        _Stat(
          'Dreams come true',
          '${owned(VentureGroup.dream)} of ${all(VentureGroup.dream)}',
        ),
        _Stat('Life events', count(story.eventLog.length)),
        if (story.legacyStars > 0)
          _Stat('Stars from earlier lives', count(story.legacyStars)),
        _Stat(
          'Achievements',
          '${state.achievements.length} of ${engine.achievements.length}',
        ),
      ],
    ),
    (
      'Economy',
      [
        _Stat(
          'Inflation this year',
          '${(engine.inflationBp(state) / 100).toStringAsFixed(1)}%',
        ),
        _Stat(
          'Prices since you started',
          '${state.economy.priceFactor.toStringAsFixed(2)}x',
        ),
        _Stat(
          'Bank interest',
          '${(engine.bankRateBp(state) / 100).toStringAsFixed(1)}% a year',
        ),
      ],
    ),
    (
      'Work',
      [
        _Stat('Times tapped', count(s.taps), key: const Key('stat-taps')),
        _Stat('Money per tap now', engine.ratePerClick(state).format()),
        _Stat('Career upgrades bought', count(state.upgradesBought)),
        _Stat(
          'One-time items owned',
          '${state.items.length} of ${engine.config.items.length}',
        ),
        _Stat('Gigs done', count(s.gigs)),
        _Stat('Projects done', count(story.projectsDone)),
        _Stat(
          'Team',
          '${owned(VentureGroup.team)} of ${all(VentureGroup.team)}',
        ),
        _Stat(
          'Skill levels learned',
          count(state.skills.values.fold(0, (a, b) => a + b)),
        ),
      ],
    ),
    (
      'Income by source',
      [
        _Stat('Work', s.workEarned.format()),
        _Stat('Gigs', s.gigEarned.format()),
        _Stat('Projects', story.projectEarned.format()),
        _Stat('Your team', story.teamEarned.format()),
        _Stat('Businesses', story.businessEarned.format()),
        _Stat('Bank deposit interest', s.interestEarned.format()),
        _Stat('Dividends and bond interest', s.investmentIncome.format()),
        if (s.storeCash > Money.zero) _Stat('Store', s.storeCash.format()),
        _Stat('Total earned', totalIncome.format(), strong: true),
      ],
    ),
    (
      'Spending',
      [
        _Stat('Living costs', s.livingPaid.format()),
        _Stat('Career upgrades', s.upgradeSpent.format()),
        _Stat('One-time items', s.itemSpent.format()),
        _Stat('Skills', s.skillSpent.format()),
        _Stat('Boosters', s.boostSpent.format()),
        _Stat('Team, businesses and dreams', story.ventureSpent.format()),
        _Stat('Trading fees', s.feesPaid.format()),
        _Stat(
          'Total spent',
          (s.livingPaid +
                  s.upgradeSpent +
                  s.itemSpent +
                  s.skillSpent +
                  s.boostSpent +
                  story.ventureSpent +
                  s.feesPaid)
              .format(),
          strong: true,
        ),
      ],
    ),
    (
      'Wealth',
      [
        _Stat('Cash', state.balance.format()),
        _Stat('In the bank', state.deposit.format()),
        _Stat('Investments', invested.format()),
        _Stat('Businesses', businesses.format()),
        if (deal > Money.zero) _Stat('In a deal', deal.format()),
        _Stat('Profit or loss from deals', signed(story.dealProfit)),
        _Stat('Won or lost in life events', signed(story.eventMoney)),
        _Stat(
          'Profit or loss from sold investments',
          signed(s.investmentGains),
        ),
        _Stat('Net worth', engine.netWorth(state).format(), strong: true),
        _Stat('Most cash at once', s.peakBalance.format()),
      ],
    ),
  ];
}

String _grouped(int n) {
  final digits = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w900,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.strong = false, super.key});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final weight = strong ? FontWeight.w900 : FontWeight.w600;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontWeight: weight)),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}
