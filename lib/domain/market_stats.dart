import 'dart:math';

import 'market_data.dart';

/// Facts about a real market from 1970 on, for the details window.
final class MarketStats {
  const MarketStats({
    required this.averageBp,
    required this.worstYearBp,
    required this.worstYear,
    required this.biggestFallBp,
    required this.fallYear,
    required this.recoveryMonths,
  });

  /// Average growth a year, compounded, with payouts put back in.
  final int averageBp;

  /// The worst calendar year and how much it lost.
  final int worstYearBp;
  final int worstYear;

  /// The biggest fall from a high, the year it began, and how many months
  /// it took to get back to that high.
  final int biggestFallBp;
  final int fallYear;
  final int recoveryMonths;

  /// The S&P 500 with dividends put back in.
  static final MarketStats stocks = _from([
    for (var i = 0; i < stockPriceReturnBp.length; i++)
      (1 + stockPriceReturnBp[i] / 10000) * (1 + dividendYieldBp[i] / 120000),
  ]);

  /// The 10-year US government bond with interest put back in.
  static final MarketStats bonds = _from([
    for (final r in bondReturnBp) 1 + r / 10000,
  ]);

  static MarketStats _from(List<double> monthly) {
    final years = monthly.length ~/ 12;
    var worst = double.infinity;
    var worstYear = marketFirstYear;
    for (var y = 0; y < years; y++) {
      var f = 1.0;
      for (var m = 0; m < 12; m++) {
        f *= monthly[y * 12 + m];
      }
      if (f < worst) {
        worst = f;
        worstYear = marketFirstYear + y;
      }
    }

    var value = 1.0;
    var peak = 1.0;
    var peakMonth = 0;
    var fall = 0.0;
    var fallStart = 0;
    var recovery = 0;
    var inFall = false;
    for (var i = 0; i < monthly.length; i++) {
      value *= monthly[i];
      if (value >= peak) {
        if (inFall && fallStart == peakMonth) recovery = i - peakMonth;
        inFall = false;
        peak = value;
        peakMonth = i;
      } else {
        final dd = value / peak - 1;
        if (dd < fall) {
          fall = dd;
          fallStart = peakMonth;
          recovery = 0;
          inFall = true;
        } else if (fallStart == peakMonth) {
          inFall = true;
        }
      }
    }
    final average = pow(value, 1 / years) - 1;
    return MarketStats(
      averageBp: (average * 10000).round(),
      worstYearBp: ((worst - 1) * 10000).round(),
      worstYear: worstYear,
      biggestFallBp: (fall * 10000).round(),
      fallYear: marketFirstYear + fallStart ~/ 12,
      recoveryMonths: recovery,
    );
  }
}
