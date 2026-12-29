import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/economy.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/investment.dart';
import 'package:tap_to_freedom/domain/money.dart';

import '../support/round_numbers.dart';

void main() {
  const engine = GameEngine(roundNumbers);
  const day = GameConfig.minutesPerDay;

  /// A player in the free first week, so living costs do not interfere.
  GameState player({
    int dollars = 100000,
    Map<String, int> skills = const {},
  }) => engine
      .newGame(seed: 42)
      .copyWith(balance: Money.dollars(dollars), skills: skills);

  group('before the Skills and Passive tabs open', () {
    const real = GameEngine();
    final rich = real.newGame().copyWith(balance: const Money.dollars(9000));

    test('nothing can be learned or put in the bank', () {
      expect(real.moneyTabsOpen(rich), isFalse);
      expect(real.canLearnSkill(rich, 'etf'), isFalse);
      expect(
        () => real.learnSkill(rich, 'etf'),
        throwsA(isA<GameRuleException>()),
      );
      expect(
        () => real.depositToBank(rich, const Money.dollars(10)),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('a save that already uses them keeps them open', () {
      expect(real.moneyTabsOpen(rich.copyWith(skills: {'etf': 1})), isTrue);
      expect(
        real.moneyTabsOpen(rich.copyWith(deposit: const Money.dollars(1))),
        isTrue,
      );
    });

    test('frozen investments and old age open them', () {
      expect(real.moneyTabsOpen(real.newGame(scenario: 'war')), isTrue);
      expect(
        real.moneyTabsOpen(
          rich.copyWith(elapsedMinutes: 47 * GameConfig.minutesPerYear),
        ),
        isTrue,
      );
    });
  });

  group('skills', () {
    test('cost money, rise in price and stop at level 10', () {
      var s = player();
      expect(engine.nextSkillCost(s, 'etf'), const Money.dollars(80));
      s = engine.learnSkill(s, 'etf');
      expect(s.skillLevel('etf'), 1);
      expect(s.balance, const Money.dollars(100000 - 80));
      expect(s.stats.skillSpent, const Money.dollars(80));
      expect(engine.nextSkillCost(s, 'etf'), const Money.dollars(128));
      for (var i = 1; i < 10; i++) {
        s = engine.learnSkill(s, 'etf');
      }
      expect(s.skillLevel('etf'), 10);
      expect(engine.canLearnSkill(s, 'etf'), isFalse);
    });

    test('Focus raises tap income by 5% a level', () {
      final s = player(skills: {'focus': 2});
      expect(engine.tapBonusPercent(s), 110);
    });

    test('Frugality cuts living costs by 3% a level', () {
      final s = player(skills: {'frugality': 10})
          .copyWith(elapsedMinutes: engine.config.freeLivingDays * day);
      // $25 a day, 30% less.
      final plain = engine.spendingPerDay(s.copyWith(skills: const {}));
      expect(engine.spendingPerDay(s).cents, closeTo(plain.cents * 0.7, 1));
    });

    test('Negotiation raises gig pay by 10% a level', () {
      final plain = engine.gigPay(player());
      final s = player(skills: {'negotiation': 5});
      expect(engine.gigPay(s).cents, plain.cents * 150 ~/ 100);
    });
  });

  group('investments', () {
    test('open by skill level, not by career', () {
      bool open(String id, Map<String, int> skills) => engine.isInvestmentOpen(
        player(skills: skills),
        engine.investmentById(id),
      );
      expect(open('bonds', {'bonds': 2}), isFalse);
      expect(open('bonds', {'bonds': 3}), isTrue);
      expect(open('etf', {'etf': 3}), isTrue);
      expect(open('stocks', {'stocks': 4}), isFalse);
      expect(open('stocks', {'stocks': 5}), isTrue);
      expect(open('dividend_stocks', {'stocks': 5}), isTrue);
      expect(open('crypto', {'crypto': 9}), isFalse);
      expect(open('crypto', {'crypto': 10}), isTrue);
      expect(open('options', {'options': 9}), isFalse);
      expect(open('options', {'options': 10}), isTrue);
      expect(
        () => engine.invest(player(), 'etf', const Money.dollars(10)),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('buying and selling each cost a 0.1% fee', () {
      var s = player(skills: {'etf': 3});
      s = engine.invest(s, 'etf', const Money.dollars(1000));
      expect(s.balance, const Money.dollars(99000));
      expect(
        s.holdings['etf'],
        const Holding(value: Money.dollars(999), invested: Money.dollars(999)),
      );
      expect(engine.netWorth(s), const Money.dollars(99999));

      s = engine.sell(s, 'etf', 100);
      expect(s.holdings, isEmpty);
      // $99,000 + $999 - $0.99 fee.
      expect(s.balance, const Money.cents(9999801));
      expect(s.stats.feesPaid, const Money.cents(100 + 99));
    });

    test('selling half keeps half the value and half the cost', () {
      var s = engine.invest(
        player(skills: {'etf': 3}),
        'etf',
        const Money.dollars(1001),
      );
      s = engine.sell(s, 'etf', 50);
      expect(s.holdings['etf']!.value, const Money.dollars(500));
      expect(s.holdings['etf']!.invested, const Money.dollars(500));
    });

    test('market prices move once a day and repeat with the same seed', () {
      final start = engine.invest(
        player(skills: {'stocks': 5}),
        'stocks',
        const Money.dollars(10000),
      );
      final a = engine.advance(start, day - 1);
      expect(a.holdings['stocks']!.value, const Money.cents(999000));
      final b = engine.advance(start, day * 5);
      final c = engine.advance(start, day * 5);
      expect(b, c);
      expect(b.holdings['stocks']!.value, isNot(const Money.cents(999000)));
      expect(b.rngSeed, isNot(start.rngSeed));
    });

    test('the ETF grows about 10% a year on average', () {
      var total = 0.0;
      const runs = 40;
      for (var seed = 1; seed <= runs; seed++) {
        var s = engine
            .newGame(seed: seed * 7919)
            .copyWith(balance: const Money.dollars(10000), skills: {'etf': 3});
        s = engine.invest(s, 'etf', const Money.dollars(10000));
        s = s.copyWith(balance: Money.zero, elapsedMinutes: 0);
        // Skip living costs: only the investment matters here.
        for (var d = 0; d < GameConfig.daysPerYear; d++) {
          s = engine.advance(
            s.copyWith(balance: const Money.dollars(1000000)),
            day,
          );
        }
        total += s.holdings['etf']!.value.cents / 999000;
      }
      final average = total / runs;
      expect(average, closeTo(1.106, 0.05));
    });

    test('dividends are paid in cash about 6 times a year', () {
      var s = engine.invest(
        player(skills: {'stocks': 5}),
        'dividend_stocks',
        const Money.dollars(10000),
      );
      s = engine.advance(s, day * GameConfig.daysPerYear);
      expect(s.stats.investmentIncome > Money.zero, isTrue);
    });

    test('bonds pay interest daily and can default', () {
      const sure = GameEngine(GameConfig(bondDefaultChanceBp: 10000 * 365 * 2));
      var s = sure.invest(
        player(skills: {'bonds': 3}),
        'bonds',
        const Money.dollars(10000),
      );
      final before = s.holdings['bonds']!.value;
      s = sure.advance(s, day);
      // Lost 40% in the default.
      expect(
        s.holdings['bonds']!.value.cents,
        closeTo(before.cents * 0.6, before.cents * 0.005),
      );
      expect(s.stats.investmentIncome > Money.zero, isTrue);
    });

    test('crypto can go to zero and the loss is recorded', () {
      const doomed = GameEngine(
        GameConfig(cryptoZeroChanceBp: 10000 * 365 * 2),
      );
      var s = doomed.invest(
        player(skills: {'crypto': 10}),
        'crypto',
        const Money.dollars(1001),
      );
      s = doomed.advance(s, day);
      expect(s.holdings, isEmpty);
      expect(s.stats.investmentGains, const Money.dollars(-1000));
    });

    GameState withMarket(GameState s, double move) => s.copyWith(
      economy: s.economy.copyWith(
        marketPrices: {'etf': (Economy.startPrice * (1 + move)).round()},
      ),
    );

    test('an option is worth about its stake right after buying', () {
      final s = engine.buyOption(
        player(skills: {'options': 10}),
        const Money.dollars(1001),
        up: true,
      );
      final c = s.optionContracts.single;
      expect(c.stake, const Money.dollars(1000));
      expect(c.startPrice, Economy.startPrice);
      expect(engine.optionValue(s, c).cents, closeTo(97000, 300));
      expect(engine.canInvest(s, 'options', const Money.dollars(10)), isFalse);
    });

    test('options move about 10x as hard as the market', () {
      final s = engine.buyOption(
        engine.buyOption(
          player(skills: {'options': 10}),
          const Money.dollars(1001),
          up: true,
        ),
        const Money.dollars(1001),
        up: false,
      );
      final up = withMarket(s, 0.05);
      expect(
        engine.optionValue(up, up.optionContracts[0]).cents,
        closeTo(237000, 5000),
      );
      expect(
        engine.optionValue(up, up.optionContracts[1]).cents,
        lessThan(30000),
      );
    });

    test('at the end: nothing the wrong way, at most 5x the right way', () {
      final s = engine.buyOption(
        player(skills: {'options': 10}),
        const Money.dollars(1001),
        up: true,
      );
      final end = s.copyWith(
        elapsedMinutes: s.optionContracts.single.expiresMinute,
      );
      final c = end.optionContracts.single;
      expect(engine.optionValue(withMarket(end, -0.02), c), Money.zero);
      // +5% pays about 2.1x; +20% would pay 8.5x but stops at 5x.
      expect(
        engine.optionValue(withMarket(end, 0.05), c).cents,
        closeTo(212000, 3000),
      );
      expect(
        engine.optionValue(withMarket(end, 0.2), c),
        const Money.dollars(5000),
      );
    });

    test('options can be sold any time, and the result is recorded', () {
      final s = withMarket(
        engine.buyOption(
          player(skills: {'options': 10}),
          const Money.dollars(1001),
          up: true,
        ),
        0.05,
      );
      final value = engine.optionValue(s, s.optionContracts.single);
      final sold = engine.sellOption(s, 0);
      expect(sold.optionContracts, isEmpty);
      final fee = engine.tradeFee(value);
      expect(sold.balance, s.balance + value - fee);
      expect(
        sold.returnsOf('options').realized,
        value - fee - const Money.dollars(1000),
      );
    });

    test('options that end are paid out at midnight', () {
      const engine = GameEngine(GameConfig(freeLivingDays: 1000));
      final start = engine.buyOption(
        player(skills: {'options': 10}),
        const Money.dollars(1001),
        up: true,
      );
      final before = engine.advance(start, day * 29);
      expect(before.optionContracts, hasLength(1));
      final after = engine.advance(start, day * 30);
      expect(after.optionContracts, isEmpty);
      final payout = after.balance - before.balance;
      expect(payout >= Money.zero, isTrue);
      expect(payout <= const Money.dollars(5000), isTrue);
    });

    test('total returns add sales, payouts and the open PNL', () {
      var s = engine.invest(
        player(skills: {'stocks': 5}),
        'dividend_stocks',
        const Money.dollars(10000),
      );
      s = engine.advance(s, day * GameConfig.daysPerYear);
      final r = s.returnsOf('dividend_stocks');
      expect(r.paidOut > Money.zero, isTrue);
      expect(
        engine.totalReturns(s, 'dividend_stocks'),
        r.paidOut + r.realized + s.holdings['dividend_stocks']!.gain,
      );
      final sold = engine.sell(s, 'dividend_stocks', 100);
      expect(
        engine.totalReturns(sold, 'dividend_stocks').cents,
        closeTo(engine.totalReturns(s, 'dividend_stocks').cents, 2000),
      );
    });

    test('every investment has a known skill', () {
      final skills = engine.config.skills.map((k) => k.id).toSet();
      for (final i in engine.config.investments) {
        expect(skills, contains(i.skillId), reason: i.id);
        expect(i.kind, isA<InvestmentKind>());
      }
    });
  });
}
