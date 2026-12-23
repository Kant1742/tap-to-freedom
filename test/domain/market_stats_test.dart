import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/market_stats.dart';

void main() {
  test('match the real history of stocks and bonds since 1970', () {
    final s = MarketStats.stocks;
    expect(s.averageBp, closeTo(1100, 30));
    expect(s.worstYear, 2008);
    expect(s.fallYear, 2007);
    expect(s.biggestFallBp, closeTo(-4900, 150));
    expect(s.recoveryMonths, greaterThan(40));

    final b = MarketStats.bonds;
    expect(b.averageBp, closeTo(650, 40));
    expect(b.worstYear, 2022);
  });
}
