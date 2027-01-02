import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../application/game_controller.dart';
import '../../../application/game_sounds.dart';
import '../../../domain/economy.dart';
import '../../../domain/game_config.dart';
import '../../../domain/game_engine.dart';
import '../../../domain/game_state.dart';
import '../../../domain/investment.dart';
import '../../../domain/market_stats.dart';
import '../../../domain/money.dart';
import '../../../domain/scenario_rules.dart';
import 'game_sheet.dart';
import 'panel_row.dart';
import 'value_chart.dart';
import '../../../l10n/tr.dart';

const Map<String, (IconData, Color)> _looks = {
  'bonds': (Icons.receipt_long_rounded, Color(0xFF64748B)),
  'etf': (Icons.pie_chart_rounded, Color(0xFF3B82F6)),
  'dividend_stocks': (Icons.payments_rounded, Color(0xFF10B981)),
  'stocks': (Icons.show_chart_rounded, Color(0xFF22C55E)),
  'crypto': (Icons.currency_bitcoin_rounded, Color(0xFFF59E0B)),
  'options': (Icons.casino_rounded, Color(0xFFA855F7)),
};

const Color _bankBlue = Color(0xFF3B82F6);

(IconData, Color) _lookOf(InvestmentSpec spec) =>
    _looks[spec.id] ?? (Icons.trending_up_rounded, AppTheme.gain);

/// Money in an investment now.
Money _valueOf(GameEngine engine, GameState s, InvestmentSpec spec) =>
    spec.kind == InvestmentKind.options
    ? engine.optionsValue(s)
    : s.holdings[spec.id]?.value ?? Money.zero;

/// "+$120.00 / +12.0%", or with minus signs for a loss.
String signedWithPercent(Money amount, Money base) {
  final sign = amount < Money.zero ? '' : '+';
  final money = '$sign${amount.format()}';
  if (base <= Money.zero) return money;
  final percent = amount.cents / base.cents * 100;
  return '$money / $sign${decimal(percent, 1)}%';
}

Color _signColor(Money amount) =>
    amount < Money.zero ? AppTheme.loss : AppTheme.gain;

String _pct(int bp) {
  final v = bp / 100;
  return '${decimal(v, v.abs() >= 10 || bp % 100 == 0 ? 0 : 1)}%';
}

/// The bank deposit as a row of the Money tab.
class BankRow extends ConsumerWidget {
  const BankRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (deposit, rate) = ref.watch(
      gameControllerProvider.select((s) => (s.deposit, engine.bankRateBp(s))),
    );
    return PanelRow(
      key: const Key('investment-bank'),
      icon: Icons.account_balance_rounded,
      color: _bankBlue,
      title: tr('Bank deposit'),
      subtitle: tr('{pct} a year · safe, no skill needed', {'pct': _pct(rate)}),
      onTap: () => showBankSheet(context),
      trailing: deposit > Money.zero
          ? Text(
              deposit.formatCompact(),
              key: const Key('deposit'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            )
          : Icon(
              Icons.chevron_right_rounded,
              color: Theme.of(context).colorScheme.outline,
            ),
    );
  }
}

/// One investment in the Money tab. Tapping it shows its details, with
/// buy and sell buttons once it is open.
class InvestmentRow extends ConsumerWidget {
  const InvestmentRow({required this.spec, super.key});

  final InvestmentSpec spec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final (open, value) = ref.watch(
      gameControllerProvider.select(
        (s) => (engine.isInvestmentOpen(s, spec), _valueOf(engine, s, spec)),
      ),
    );
    final (icon, color) = _lookOf(spec);
    final skill = engine.skillById(spec.skillId);

    final skillLevel = ref.watch(
      gameControllerProvider.select((s) => s.skillLevel(skill.id)),
    );
    final frozen = ref.watch(
      gameControllerProvider.select(
        (s) => engine.isInvestmentBlocked(s, spec.id)
            ? tr(engine.conditionsOf(s).label)
            : null,
      ),
    );
    if (frozen != null) {
      return PanelRow(
        key: Key('blocked-investment-${spec.id}'),
        icon: Icons.block_rounded,
        color: color,
        dimmed: true,
        title: tr(spec.name),
        subtitle: value > Money.zero
            ? tr('{value} of yours is frozen', {'value': value.formatCompact()})
            : tr('Trading is blocked'),
        trailing: LockBadge(frozen),
        onTap: () => showInvestmentSheet(context, spec),
      );
    }
    if (!open) {
      return PanelRow(
        key: Key('locked-investment-${spec.id}'),
        icon: icon,
        color: color,
        dimmed: true,
        title: tr(spec.name),
        subtitle: tr('{skill} skill at level {level}', {
          'skill': tr(skill.name),
          'level': spec.requiredSkillLevel,
        }),
        trailing: LockBadge('$skillLevel/${spec.requiredSkillLevel}'),
        onTap: () => showInvestmentSheet(context, spec),
      );
    }

    return PanelRow(
      key: Key('investment-${spec.id}'),
      icon: icon,
      color: color,
      title: tr(spec.name),
      subtitle: tr(spec.summary),
      onTap: () => showInvestmentSheet(context, spec),
      trailing: value > Money.zero
          ? Text(
              value.formatCompact(),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            )
          : Icon(
              Icons.chevron_right_rounded,
              color: Theme.of(context).colorScheme.outline,
            ),
    );
  }
}

/// The bank deposit's window: its value, interest, graphs and buttons.
Future<void> showBankSheet(BuildContext context) => showGameSheet(
  context,
  icon: Icons.account_balance_rounded,
  color: _bankBlue,
  title: tr('Bank deposit'),
  children: (context, ref) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final hasCash = state.balance > Money.zero;
    final hasDeposit = state.deposit > Money.zero;
    final text = Theme.of(context).textTheme;
    return [
      Text(
        tr(
          'Safe and simple: the bank pays interest every hour, and for up to '
          '3 hours while the app is closed. The rate follows inflation. '
          'Money in the bank is safe from spending, but you cannot use it '
          'until you withdraw it.',
        ),
        style: text.bodyMedium,
      ),
      const SizedBox(height: 12),
      _Charts(
        mine: state.economy.portfolioHistory['bank'],
        market: state.economy.marketHistory['bank'],
        ageOnDay: (day) => engine.ageOnDay(state, day),
        marketLabel: tr('Interest rate'),
        marketNote: tr('The bank\'s interest rate, year by year.'),
        marketFormat: _pct,
      ),
      const SizedBox(height: 12),
      _Line(
        tr('In the bank'),
        state.deposit.format(),
        key: const Key('bank-value'),
      ),
      _Line(tr('Interest paid out'), state.stats.interestEarned.format()),
      _Line(
        tr('Total returns'),
        signedWithPercent(engine.totalReturns(state, 'bank'), Money.zero),
        color: AppTheme.gain,
      ),
      const SizedBox(height: 8),
      _Line(
        tr('Interest now'),
        tr('{pct} a year', {'pct': _pct(engine.bankRateBp(state))}),
        small: true,
      ),
      _Line(
        tr('Inflation this year'),
        _pct(engine.inflationBp(state)),
        small: true,
      ),
      _Line(
        tr('Earns now'),
        tr('{money} a day', {'money': engine.bankIncomePerDay(state).format()}),
        small: true,
      ),
      const SizedBox(height: 12),
      _ButtonPair(
        left: FilledButton(
          key: const Key('deposit-share'),
          style: FilledButton.styleFrom(backgroundColor: _bankBlue),
          onPressed: hasCash ? controller.depositShareOfCash : null,
          child: FittedBox(
            child: Text(
              tr('Deposit {share}%', {
                'share': engine.config.depositSharePercent,
              }),
            ),
          ),
        ),
        right: FilledButton(
          key: const Key('deposit-all'),
          style: FilledButton.styleFrom(backgroundColor: _bankBlue),
          onPressed: hasCash ? () => controller.deposit(state.balance) : null,
          child: FittedBox(child: Text(tr('Deposit all'))),
        ),
      ),
      const SizedBox(height: 8),
      _ButtonPair(
        left: OutlinedButton(
          key: const Key('withdraw-share'),
          onPressed: hasDeposit ? controller.withdrawShare : null,
          child: FittedBox(
            child: Text(
              tr('Withdraw {share}%', {
                'share': engine.config.depositSharePercent,
              }),
            ),
          ),
        ),
        right: OutlinedButton(
          key: const Key('withdraw-all'),
          onPressed: hasDeposit ? controller.withdrawAll : null,
          child: FittedBox(child: Text(tr('Withdraw all'))),
        ),
      ),
    ];
  },
);

/// Opens the details of [spec].
Future<void> showInvestmentSheet(BuildContext context, InvestmentSpec spec) {
  final (icon, color) = _lookOf(spec);
  return showGameSheet(
    context,
    icon: icon,
    color: color,
    title: tr(spec.name),
    children: (context, ref) => _investmentContent(context, ref, spec),
  );
}

List<Widget> _investmentContent(
  BuildContext context,
  WidgetRef ref,
  InvestmentSpec spec,
) {
  final engine = ref.watch(gameEngineProvider);
  final state = ref.watch(gameControllerProvider);
  final controller = ref.read(gameControllerProvider.notifier);
  final isOptions = spec.kind == InvestmentKind.options;
  final open = engine.isInvestmentOpen(state, spec);
  final blocked = engine.isInvestmentBlocked(state, spec.id);
  final holding = state.holdings[spec.id];
  final hasCash = open && state.balance > Money.zero;
  final text = Theme.of(context).textTheme;
  final feePercent = engine.config.tradeFeeBp / 100;
  final skill = engine.skillById(spec.skillId);
  final share = engine.config.depositSharePercent;
  final value = _valueOf(engine, state, spec);
  final putIn = isOptions
      ? engine.optionsStake(state)
      : holding?.invested ?? Money.zero;
  final pnl = value - putIn;
  final returns = state.returnsOf(spec.id);
  final total = engine.totalReturns(state, spec.id);

  void buy(VoidCallback action) {
    action();
    ref.read(gameSoundsProvider).purchase();
  }

  return [
    Text(tr(spec.description), style: text.bodyMedium),
    if (!open) ...[
      const SizedBox(height: 8),
      Text(
        blocked
            ? tr('Trading is blocked. You cannot buy or sell it right now.')
            : tr(
                'Learn {skill} to level {level} on the Skills '
                'tab to open it.',
                {'skill': tr(skill.name), 'level': spec.requiredSkillLevel},
              ),
        key: const Key('investment-locked-note'),
        style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
    ],
    const SizedBox(height: 12),
    _Charts(
      mine: state.economy.portfolioHistory[spec.id],
      // Options follow the stock market.
      market: state.economy.marketHistory[isOptions ? 'etf' : spec.id],
      ageOnDay: (day) => engine.ageOnDay(state, day),
      marketLabel: tr('Market'),
      marketNote: isOptions
          ? tr(
              'The stock market: what \$100 invested in the ETF at the start '
              'of this life would be worth now.',
            )
          : tr(
              'What \$100 invested at the start of this life would be worth '
              'now.',
            ),
    ),
    const SizedBox(height: 12),
    _Line(tr('Value'), value.format(), key: const Key('investment-value')),
    _Line(tr('Put in'), putIn.format()),
    _Line(
      tr('Profit / loss'),
      signedWithPercent(pnl, putIn),
      color: _signColor(pnl),
      key: const Key('investment-pnl'),
    ),
    if (spec.kind == InvestmentKind.market)
      _Line(tr('Paid out in dividends'), returns.paidOut.format()),
    if (spec.kind == InvestmentKind.bond)
      _Line(tr('Paid out in interest'), returns.paidOut.format()),
    _Line(
      tr('Total returns'),
      total < Money.zero ? total.format() : '+${total.format()}',
      color: _signColor(total),
      key: const Key('investment-total'),
    ),
    const SizedBox(height: 8),
    for (final (label, fact) in _facts(engine, state, spec))
      _Line(label, fact, small: true),
    if (isOptions) ..._contracts(context, ref, engine, state),
    const SizedBox(height: 12),
    if (isOptions)
      _ButtonPair(
        left: FilledButton(
          key: const Key('option-up'),
          onPressed: hasCash
              ? () => buy(
                  () => controller.buyOption(controller.investShare, up: true),
                )
              : null,
          child: FittedBox(
            child: Text(tr('Up · {share}% of cash', {'share': share})),
          ),
        ),
        right: FilledButton(
          key: const Key('option-down'),
          style: FilledButton.styleFrom(backgroundColor: AppTheme.loss),
          onPressed: hasCash
              ? () => buy(
                  () => controller.buyOption(controller.investShare, up: false),
                )
              : null,
          child: FittedBox(
            child: Text(tr('Down · {share}% of cash', {'share': share})),
          ),
        ),
      )
    else ...[
      _ButtonPair(
        left: FilledButton(
          key: const Key('invest-share'),
          onPressed: hasCash
              ? () => buy(
                  () => controller.invest(spec.id, controller.investShare),
                )
              : null,
          child: FittedBox(
            child: Text(tr('Invest {share}%', {'share': share})),
          ),
        ),
        right: FilledButton(
          key: const Key('invest-all'),
          onPressed: hasCash
              ? () => buy(() => controller.invest(spec.id, state.balance))
              : null,
          child: FittedBox(child: Text(tr('Invest all'))),
        ),
      ),
      const SizedBox(height: 8),
      _ButtonPair(
        left: OutlinedButton(
          key: const Key('sell-share'),
          onPressed: holding == null || blocked
              ? null
              : () => controller.sell(spec.id, 10),
          child: FittedBox(child: Text(tr('Sell 10%'))),
        ),
        right: OutlinedButton(
          key: const Key('sell-all'),
          onPressed: holding == null || blocked
              ? null
              : () => controller.sell(spec.id, 100),
          child: FittedBox(child: Text(tr('Sell all'))),
        ),
      ),
    ],
    const SizedBox(height: 10),
    Text(
      tr(
        'A {feePercent}% fee is paid when you buy and when you sell. Prices '
        'move once a day, at midnight.',
        {'feePercent': feePercent},
      ),
      style: text.bodySmall,
    ),
  ];
}

/// How it behaves now, at the player's skill, and in real history.
List<(String, String)> _facts(
  GameEngine engine,
  GameState state,
  InvestmentSpec spec,
) {
  final skill = engine.skillById(spec.skillId);
  final level = state.skillLevel(spec.skillId);
  final facts = <(String, String)>[
    (
      tr('Your {skill} skill', {'skill': tr(skill.name)}),
      '$level/${skill.maxLevel}',
    ),
  ];
  List<(String, String)> history(MarketStats m) => [
    (
      tr('Real life since 1970'),
      tr('about {pct} a year', {'pct': _pct(m.averageBp)}),
    ),
    (
      tr('Worst year'),
      tr('{pct} in {year}', {'pct': _pct(m.worstYearBp), 'year': m.worstYear}),
    ),
    (
      tr('Biggest fall'),
      tr('{pct} from {year}, {years} years to recover', {
        'pct': _pct(m.biggestFallBp),
        'year': m.fallYear,
        'years': (m.recoveryMonths / 12).round(),
      }),
    ),
  ];
  switch (spec.kind) {
    case InvestmentKind.fund:
      facts.addAll([
        (
          tr('Skill bonus'),
          tr('+{pct} a year', {'pct': _pct(engine.skillGrowthBp(state, spec))}),
        ),
        ...history(MarketStats.stocks),
      ]);
    case InvestmentKind.market:
      facts.addAll([
        (
          tr('Dividends now'),
          tr('{pct} a year, in cash', {
            'pct': _pct(engine.dividendYieldBp(state, spec)),
          }),
        ),
        (tr('Moves with the market'), '${spec.betaPercent}%'),
        (tr('Own swings'), _pct(engine.ownVolatilityBp(state, spec))),
        (
          tr('Skill bonus'),
          tr('+{pct} a year', {'pct': _pct(engine.skillGrowthBp(state, spec))}),
        ),
      ]);
    case InvestmentKind.bond:
      facts.addAll([
        (
          tr('Interest now'),
          tr('{pct} a year', {'pct': _pct(engine.bondRateBp(state))}),
        ),
        (
          tr('Chance of a default'),
          tr('{pct} a year', {'pct': _pct(engine.bondDefaultChanceBp(state))}),
        ),
        ...history(MarketStats.bonds),
      ]);
    case InvestmentKind.crypto:
      facts.addAll([
        (
          tr('Chance of a good year'),
          '${engine.cryptoGoodYearPercent(state)}%',
        ),
        (
          tr('Chance of going to zero'),
          tr('{pct} a year', {'pct': _pct(engine.cryptoZeroChanceBp(state))}),
        ),
      ]);
    case InvestmentKind.options:
      facts.addAll([
        (
          tr('Contract length'),
          tr('{days} days', {'days': engine.config.optionDays}),
        ),
        (
          tr('Most it can pay'),
          tr('{times}x the stake', {'times': engine.config.optionMaxPayout}),
        ),
      ]);
  }
  return facts;
}

List<Widget> _contracts(
  BuildContext context,
  WidgetRef ref,
  GameEngine engine,
  GameState state,
) {
  final small = Theme.of(context).textTheme.bodySmall;
  if (state.optionContracts.isEmpty) {
    return [
      const SizedBox(height: 8),
      Text(tr('No open contracts.'), style: small),
    ];
  }
  return [
    const SizedBox(height: 8),
    for (var i = 0; i < state.optionContracts.length; i++)
      _ContractRow(index: i, contract: state.optionContracts[i]),
  ];
}

class _ContractRow extends ConsumerWidget {
  const _ContractRow({required this.index, required this.contract});

  final int index;
  final OptionContract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(gameEngineProvider);
    final state = ref.watch(gameControllerProvider);
    final value = engine.optionValue(state, contract);
    final pnl = value - contract.stake;
    final minutes = contract.expiresMinute - state.elapsedMinutes;
    final days =
        (minutes + GameConfig.minutesPerDay - 1) ~/ GameConfig.minutesPerDay;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            contract.up
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            color: contract.up ? AppTheme.gain : AppTheme.loss,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${contract.up ? tr('Up') : tr('Down')} · ${value.format()}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                Text(
                  '${signedWithPercent(pnl, contract.stake)} · '
                  '${days <= 1 ? tr('ends today') : tr('ends in {days} days', {'days': days})}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: _signColor(pnl)),
                ),
              ],
            ),
          ),
          OutlinedButton(
            key: Key('sell-option-$index'),
            onPressed: () =>
                ref.read(gameControllerProvider.notifier).sellOption(index),
            child: Text(tr('Sell')),
          ),
        ],
      ),
    );
  }
}

/// "Your money" and "Market" graphs with a switch between them.
class _Charts extends StatefulWidget {
  const _Charts({
    required this.mine,
    required this.market,
    required this.ageOnDay,
    required this.marketLabel,
    required this.marketNote,
    this.marketFormat,
  });

  final ValueHistory? mine;
  final ValueHistory? market;
  final double Function(int day) ageOnDay;
  final String marketLabel;
  final String marketNote;
  final String Function(int)? marketFormat;

  @override
  State<_Charts> createState() => _ChartsState();
}

class _ChartsState extends State<_Charts> {
  bool? _market;

  @override
  Widget build(BuildContext context) {
    final mine = widget.mine;
    final showMarket = _market ?? (mine == null || mine.isEmpty);
    final points = (showMarket ? widget.market : mine)?.points() ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(tr('Your money'))),
            ButtonSegment(value: true, label: Text(widget.marketLabel)),
          ],
          selected: {showMarket},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => _market = v.single),
        ),
        const SizedBox(height: 8),
        ValueChart(
          key: const Key('investment-chart'),
          points: points,
          ageOnDay: widget.ageOnDay,
          format: showMarket && widget.marketFormat != null
              ? widget.marketFormat!
              : (v) => Money.cents(v).formatCompact(),
        ),
        Text(
          showMarket
              ? widget.marketNote
              : tr('The value of your investment, day by day.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _ButtonPair extends StatelessWidget {
  const _ButtonPair({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: left),
      const SizedBox(width: 8),
      Expanded(child: right),
    ],
  );
}

class _Line extends StatelessWidget {
  const _Line(
    this.label,
    this.value, {
    this.color,
    this.small = false,
    super.key,
  });

  final String label;
  final String value;
  final Color? color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final style = small ? Theme.of(context).textTheme.bodySmall : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Expanded(
            flex: small ? 2 : 1,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: (style ?? const TextStyle()).copyWith(
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
