import 'dart:math';

import 'market_data.dart';

/// A value recorded once per game day, kept small for long games: the last
/// [dailyKept] days one point each, older days one point per week.
final class ValueHistory {
  const ValueHistory({
    required this.startDay,
    this.weekly = const [],
    this.daily = const [],
  });

  /// How many recent days keep one point each.
  static const int dailyKept = 364;

  /// Game day of the first point.
  final int startDay;

  /// Older points, 7 days apart, starting at [startDay].
  final List<int> weekly;

  /// Recent points, one per day, right after the weekly ones.
  final List<int> daily;

  bool get isEmpty => weekly.isEmpty && daily.isEmpty;

  /// Adds the value of the next day.
  ValueHistory add(int value) {
    final recent = [...daily, value];
    var older = weekly;
    if (recent.length >= dailyKept + 7) {
      // The oldest week of daily points becomes one weekly point.
      older = [...weekly, recent.first];
      recent.removeRange(0, 7);
    }
    return ValueHistory(
      startDay: startDay,
      weekly: List.unmodifiable(older),
      daily: List.unmodifiable(recent),
    );
  }

  /// Every point as (game day, value), oldest first.
  List<(int, int)> points() => [
    for (var i = 0; i < weekly.length; i++) (startDay + i * 7, weekly[i]),
    for (var i = 0; i < daily.length; i++)
      (startDay + weekly.length * 7 + i, daily[i]),
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValueHistory &&
          other.startDay == startDay &&
          _same(other.weekly, weekly) &&
          _same(other.daily, daily);

  @override
  int get hashCode => Object.hash(startDay, weekly.length, daily.length);

  static bool _same(List<int> a, List<int> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The world outside the player: which real market year is being replayed,
/// how much prices and pay have risen, and the price history of every
/// investment.
final class Economy {
  const Economy({
    this.historyYear = 1990,
    this.runYearsLeft = 0,
    this.priceLevel = unit,
    this.wageLevel = unit,
    this.marketPrices = const {},
    this.marketHistory = const {},
    this.portfolioHistory = const {},
  });

  /// 1.0 for [priceLevel] and [wageLevel], which are kept as whole numbers
  /// so saves stay exact.
  static const int unit = 1000000000;

  /// Start value of every market price: $100 put in at the start.
  static const int startPrice = 10000;

  /// The real year whose markets and inflation the current game year
  /// replays.
  final int historyYear;

  /// Real years still to play in order before jumping to another random
  /// point in history.
  final int runYearsLeft;

  /// How much prices have risen since the game started ([unit] = not at
  /// all). Living costs and shop prices follow it.
  final int priceLevel;

  /// How much pay has risen: catches up with [priceLevel] once a year.
  final int wageLevel;

  /// What $100 put in each investment at the start would be worth now, in
  /// cents, with dividends and interest put back in.
  final Map<String, int> marketPrices;

  /// Daily history of [marketPrices], by investment id.
  final Map<String, ValueHistory> marketHistory;

  /// Daily value of the player's money in each investment, in cents, from
  /// the first purchase on.
  final Map<String, ValueHistory> portfolioHistory;

  double get priceFactor => priceLevel / unit;
  double get wageFactor => wageLevel / unit;

  int marketPrice(String id) => marketPrices[id] ?? startPrice;

  /// Index of [month] (0-11) of [historyYear] in the market data.
  int monthIndex(int month) => (historyYear - marketFirstYear) * 12 + month;

  /// Inflation over the whole of [historyYear], in basis points.
  int get yearInflationBp {
    var factor = 1.0;
    for (var m = 0; m < 12; m++) {
      factor *= 1 + inflationBp[monthIndex(m)] / 10000;
    }
    return ((factor - 1) * 10000).round();
  }

  Economy copyWith({
    int? historyYear,
    int? runYearsLeft,
    int? priceLevel,
    int? wageLevel,
    Map<String, int>? marketPrices,
    Map<String, ValueHistory>? marketHistory,
    Map<String, ValueHistory>? portfolioHistory,
  }) => Economy(
    historyYear: historyYear ?? this.historyYear,
    runYearsLeft: runYearsLeft ?? this.runYearsLeft,
    priceLevel: priceLevel ?? this.priceLevel,
    wageLevel: wageLevel ?? this.wageLevel,
    marketPrices: marketPrices != null
        ? Map.unmodifiable(marketPrices)
        : this.marketPrices,
    marketHistory: marketHistory != null
        ? Map.unmodifiable(marketHistory)
        : this.marketHistory,
    portfolioHistory: portfolioHistory != null
        ? Map.unmodifiable(portfolioHistory)
        : this.portfolioHistory,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Economy &&
          other.historyYear == historyYear &&
          other.runYearsLeft == runYearsLeft &&
          other.priceLevel == priceLevel &&
          other.wageLevel == wageLevel &&
          _sameMap(other.marketPrices, marketPrices) &&
          _sameMap(other.marketHistory, marketHistory) &&
          _sameMap(other.portfolioHistory, portfolioHistory);

  @override
  int get hashCode => Object.hash(
    historyYear,
    runYearsLeft,
    priceLevel,
    wageLevel,
    marketPrices.length,
    marketHistory.length,
  );

  static bool _sameMap<V>(Map<String, V> a, Map<String, V> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (b[e.key] != e.value) return false;
    }
    return true;
  }
}

/// Days of the game year (0-364) that replay each real month.
final List<int> daysInGameMonth = List.unmodifiable([
  for (var m = 0; m < 12; m++)
    [for (var d = 0; d < 365; d++) d].where((d) => gameMonthOf(d) == m).length,
]);

/// The real month (0-11) a day of the game year (0-364) replays.
int gameMonthOf(int dayOfYear) => min(11, dayOfYear * 12 ~/ 365);
