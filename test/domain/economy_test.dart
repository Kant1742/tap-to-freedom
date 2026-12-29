import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/economy.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/market_data.dart';
import 'package:tap_to_freedom/domain/money.dart';

import '../support/round_numbers.dart';

void main() {
  const engine = GameEngine(roundNumbers);
  const day = GameConfig.minutesPerDay;
  const year = GameConfig.minutesPerYear;

  group('history', () {
    test('keeps recent days daily and older days weekly', () {
      var h = const ValueHistory(startDay: 10);
      for (var i = 0; i < 400; i++) {
        h = h.add(i);
      }
      expect(h.daily.length, lessThan(ValueHistory.dailyKept + 7));
      expect(h.weekly.first, 0);
      expect(h.weekly[1], 7);
      final points = h.points();
      expect(points.first, (10, 0));
      expect(points.last, (409, 399));
    });

    test('the data covers 1970 to 2025 month by month', () {
      const months = (marketLastYear - marketFirstYear + 1) * 12;
      for (final list in [
        stockPriceReturnBp,
        dividendYieldBp,
        bondReturnBp,
        bondYieldBp,
        inflationBp,
      ]) {
        expect(list, hasLength(months));
      }
      expect(daysInGameMonth.reduce((a, b) => a + b), 365);
    });
  });

  group('economy', () {
    test('a new game starts at a random real year', () {
      final years = {
        for (var seed = 1; seed < 40; seed++)
          engine.newGame(seed: seed).economy.historyYear,
      };
      expect(years.length, greaterThan(10));
      expect(years.every((y) => y >= 1970 && y <= 2025), isTrue);
    });

    test('a game year replays the real year, then the next one', () {
      final start = engine.newGame().copyWith(
        balance: const Money.dollars(1000000),
        economy: const Economy(historyYear: 1979, runYearsLeft: 2),
      );
      final s = engine.advance(start, year);
      // 1979 had about 13% inflation.
      expect(s.economy.priceFactor, closeTo(1.133, 0.01));
      expect(s.economy.historyYear, 1980);
      expect(s.economy.runYearsLeft, 1);
      // Pay catches up with prices once a year.
      expect(s.economy.wageLevel, s.economy.priceLevel);
    });

    test('after a run ends, history jumps to a random year', () {
      final start = engine.newGame().copyWith(
        balance: const Money.dollars(100000),
        economy: const Economy(historyYear: 2001, runYearsLeft: 0),
      );
      final s = engine.advance(start, year);
      expect(s.economy.historyYear, isNot(2002));
      expect(s.economy.runYearsLeft, inInclusiveRange(2, 5));
    });

    test('a run never goes past the last year of data', () {
      final start = engine.newGame().copyWith(
        economy: const Economy(historyYear: 2025, runYearsLeft: 4),
      );
      final s = engine.advance(start, year);
      expect(s.economy.historyYear, lessThanOrEqualTo(2025));
      expect(s.economy.runYearsLeft, inInclusiveRange(2, 5));
    });

    test('prices follow inflation and pay follows a year later', () {
      final s = engine.newGame().copyWith(
        balance: const Money.dollars(1000),
        economy: const Economy(
          priceLevel: Economy.unit * 2,
          wageLevel: Economy.unit * 3,
        ),
      );
      expect(engine.nextUpgradeCost(s, 'course'), const Money.dollars(30));
      expect(engine.ratePerClick(s), const Money.cents(30));
      expect(engine.nextSkillCost(s, 'etf'), const Money.dollars(160));
      expect(engine.itemCost(s, 'chair'), const Money.dollars(120));
    });

    test('the bank pays inflation less 1%, at least 0.5%', () {
      GameState inYear(int y) =>
          engine.newGame().copyWith(economy: Economy(historyYear: y));
      expect(engine.bankRateBp(inYear(1980)), closeTo(1150, 30));
      expect(engine.bankRateBp(inYear(2015)), 50);
    });

    test('market prices are recorded every day', () {
      final s = engine.advance(engine.newGame(seed: 3), day * 10);
      for (final id in [
        'etf',
        'stocks',
        'dividend_stocks',
        'bonds',
        'crypto',
      ]) {
        expect(s.economy.marketHistory[id]!.daily, hasLength(10), reason: id);
      }
      expect(s.economy.marketHistory['options'], isNull);
      expect(s.economy.portfolioHistory, isEmpty);
    });

    test(
      'your money is recorded from the first purchase, also after selling',
      () {
        var s = engine
            .newGame(seed: 3)
            .copyWith(balance: const Money.dollars(1000), skills: {'etf': 3});
        s = engine.invest(s, 'etf', const Money.dollars(100));
        s = engine.advance(s, day * 3);
        s = engine.sell(s, 'etf', 100);
        s = engine.advance(s, day * 2);
        final points = s.economy.portfolioHistory['etf']!.daily;
        expect(points, hasLength(5));
        expect(points.first, greaterThan(9000));
        expect(points.last, 0);
      },
    );
  });

  group('lifestyle creep from wealth', () {
    test('each milestone passed raises living costs, once', () {
      final s = engine.newGame().copyWith(
        elapsedMinutes: 8 * day,
        balance: const Money.dollars(60000),
      );
      final plain = engine.regularSpendingPerDay(s);
      final richer = engine.withWealthMilestones(s);
      expect(richer.wealthMilestones, 2);
      expect(
        engine.regularSpendingPerDay(richer).cents,
        closeTo(plain.cents * 1.21, 1),
      );
      // Falling back does not undo it, and it is not counted twice.
      final poorer = engine.withWealthMilestones(
        richer.copyWith(balance: Money.zero),
      );
      expect(poorer.wealthMilestones, 2);
      expect(identical(engine.withWealthMilestones(richer), richer), isTrue);
    });

    test('after a million each milestone adds 25%', () {
      final s = engine.withWealthMilestones(
        engine.newGame().copyWith(balance: const Money.dollars(3000000)),
      );
      expect(s.wealthMilestones, 7);
      // Six times +10%, then +25%.
      expect(
        engine.wealthFactor(s),
        closeTo(1.1 * 1.1 * 1.1 * 1.1 * 1.1 * 1.1 * 1.25, 1e-9),
      );
      expect(engine.nextWealthMilestone(s)!.$1, const Money.dollars(5000000));
    });
  });

  group('away from the game', () {
    test('only the bank earns, for at most 3 hours of real time', () {
      final s = engine.newGame().copyWith(
        deposit: const Money.dollars(100000),
        economy: const Economy(historyYear: 1990),
      );
      // One real hour is 150 game days.
      final hour = engine.awayInterest(s, 3600);
      expect(hour.cents, closeTo(10000000 * 0.0511 * 150 / 365, 1));
      expect(
        engine.awayInterest(s, 10 * 3600),
        engine.awayInterest(s, 3 * 3600),
      );
      expect(engine.awayInterest(s, -50), Money.zero);

      final paid = engine.collectAwayInterest(s, hour);
      expect(paid.balance, s.balance + hour);
      expect(paid.elapsedMinutes, s.elapsedMinutes);
      expect(paid.stats.interestEarned, hour);
    });
  });
}
