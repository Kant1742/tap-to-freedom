import 'money.dart';

/// How an investment behaves.
enum InvestmentKind {
  /// Follows the whole stock market, with dividends put back in.
  fund,

  /// A basket of stocks that moves with the market, harder or softer, with
  /// dividends paid in cash.
  market,

  /// Interest paid daily; the price moves with real bond rates. Can default.
  bond,

  /// Wild yearly swings, and a chance of going to zero.
  crypto,

  /// Contracts that end after a fixed time, worth nothing or a multiple.
  options,
}

/// Something the player can put money into. Numbers are yearly and in
/// basis points (100 = 1%) unless noted.
final class InvestmentSpec {
  const InvestmentSpec({
    required this.id,
    required this.name,
    required this.summary,
    required this.description,
    required this.kind,
    required this.skillId,
    required this.requiredSkillLevel,
    this.betaPercent = 100,
    this.extraGrowthBp = 0,
    this.ownVolatilityBp = 0,
    this.dividendSharePercent = 0,
    this.extraDividendBp = 0,
    this.growthPerSkillBp = 0,
    this.volatilityCutPerSkillPercent = 0,
  });

  /// Stable id stored in save files. Never change it once released.
  final String id;
  final String name;

  /// One short line for the list.
  final String summary;

  /// A few plain sentences for the details window.
  final String description;
  final InvestmentKind kind;

  /// The skill that opens it and improves it, and the level that opens it.
  final String skillId;
  final int requiredSkillLevel;

  /// How strongly it follows the market's moves (100 = exactly).
  final int betaPercent;

  /// Growth on top of following the market.
  final int extraGrowthBp;

  /// Its own ups and downs on top of the market's.
  final int ownVolatilityBp;

  /// Dividends: this share of the market's real dividend yield, plus
  /// [extraDividendBp]. Paid in cash on random days.
  final int dividendSharePercent;
  final int extraDividendBp;

  /// Each skill level adds this much growth and makes its own swings
  /// smaller by this percentage.
  final int growthPerSkillBp;
  final int volatilityCutPerSkillPercent;

  /// Whether it has a market price to show as a graph.
  bool get hasPrice => kind != InvestmentKind.options;
}

const List<InvestmentSpec> defaultInvestments = [
  InvestmentSpec(
    id: 'bonds',
    name: 'Bonds',
    summary: 'Steady interest, paid every day',
    description:
        'You lend money to governments and big companies, and they pay you '
        'interest every day. The price dips when interest rates rise and '
        'climbs when they fall. Once in a while a borrower cannot pay you '
        'back.',
    kind: InvestmentKind.bond,
    skillId: 'bonds',
    requiredSkillLevel: 3,
  ),
  InvestmentSpec(
    id: 'etf',
    name: 'ETF',
    summary: 'The 500 biggest US companies in one fund',
    description:
        'One purchase spreads your money over the 500 biggest US companies, '
        'so it follows the whole market: up in most years, with a few '
        'painful crashes along the way. Dividends are put back in for you.',
    kind: InvestmentKind.fund,
    skillId: 'etf',
    requiredSkillLevel: 3,
    growthPerSkillBp: 20,
  ),
  InvestmentSpec(
    id: 'dividend_stocks',
    name: 'Dividend stocks',
    summary: 'Steady companies that pay you cash',
    description:
        'Big, steady companies like food makers and utilities. They move '
        'less than the market and pay generous dividends in cash, about '
        'twice a year.',
    kind: InvestmentKind.market,
    skillId: 'stocks',
    requiredSkillLevel: 5,
    betaPercent: 80,
    ownVolatilityBp: 600,
    dividendSharePercent: 100,
    extraDividendBp: 150,
    growthPerSkillBp: 20,
    volatilityCutPerSkillPercent: 5,
  ),
  InvestmentSpec(
    id: 'stocks',
    name: 'Stocks',
    summary: 'Growth companies: bigger swings, bigger gains',
    description:
        'Fast-growing companies. They rise and fall harder than the market '
        'and can beat it over many years. Small dividends, paid in cash.',
    kind: InvestmentKind.market,
    skillId: 'stocks',
    requiredSkillLevel: 5,
    betaPercent: 120,
    extraGrowthBp: 100,
    ownVolatilityBp: 1000,
    dividendSharePercent: 50,
    growthPerSkillBp: 30,
    volatilityCutPerSkillPercent: 5,
  ),
  InvestmentSpec(
    id: 'crypto',
    name: 'Crypto',
    summary: 'Digital coins: wild swings, can crash to zero',
    description:
        'In most years it goes nowhere or falls. Now and then it multiplies. '
        'A coin can also collapse to zero overnight.',
    kind: InvestmentKind.crypto,
    skillId: 'crypto',
    requiredSkillLevel: 10,
  ),
  InvestmentSpec(
    id: 'options',
    name: 'Options',
    summary: '30-day bets on the market going up or down',
    description:
        'A contract that bets the stock market goes up, or down, within 30 '
        'days. It moves about 10 times as hard as the market and loses a '
        'little value every day as time runs out. At the end it is worth '
        'nothing if the market went the wrong way, and up to 5x if it moved '
        'a lot your way. Sell it any time.',
    kind: InvestmentKind.options,
    skillId: 'options',
    requiredSkillLevel: 10,
  ),
];

final class Holding {
  const Holding({required this.value, required this.invested});

  final Money value;

  /// Cost basis: money put in (after fees) minus the share sold.
  final Money invested;

  Money get gain => value - invested;

  @override
  bool operator ==(Object other) =>
      other is Holding && other.value == value && other.invested == invested;

  @override
  int get hashCode => Object.hash(value, invested);
}

/// One options contract on the stock market (the ETF): a bet that it goes
/// [up] (or down) within a few weeks, with about 10x the market's moves.
final class OptionContract {
  const OptionContract({
    required this.stake,
    required this.expiresMinute,
    this.up = true,
    this.startPrice = 10000,
    this.payoutFactor = 4000,
  });

  /// Money paid for it, after the fee.
  final Money stake;

  /// When it ends, in game minutes.
  final int expiresMinute;

  /// True for a bet on the market going up, false for down.
  final bool up;

  /// The market's price (the ETF's price index) when it was bought.
  final int startPrice;

  /// At the end it is worth the stake times the market's move in its
  /// direction times this / 100, capped (so 4000 means a 1% move pays 0.4x
  /// the stake, and a 5% move 2x). Set when bought so it is fairly priced.
  final int payoutFactor;

  @override
  bool operator ==(Object other) =>
      other is OptionContract &&
      other.stake == stake &&
      other.expiresMinute == expiresMinute &&
      other.up == up &&
      other.startPrice == startPrice &&
      other.payoutFactor == payoutFactor;

  @override
  int get hashCode =>
      Object.hash(stake, expiresMinute, up, startPrice, payoutFactor);
}

/// What one investment has brought in over the whole game, apart from its
/// current value.
final class InvestmentReturns {
  const InvestmentReturns({
    this.paidOut = Money.zero,
    this.realized = Money.zero,
  });

  /// Dividends and interest paid out in cash.
  final Money paidOut;

  /// Profit or loss locked in by selling (or by a crash to zero, or an
  /// option ending).
  final Money realized;

  InvestmentReturns add({Money paid = Money.zero, Money sold = Money.zero}) =>
      InvestmentReturns(paidOut: paidOut + paid, realized: realized + sold);

  @override
  bool operator ==(Object other) =>
      other is InvestmentReturns &&
      other.paidOut == paidOut &&
      other.realized == realized;

  @override
  int get hashCode => Object.hash(paidOut, realized);
}
