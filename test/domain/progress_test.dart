import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/economy.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/money.dart';

import '../support/round_numbers.dart';

void main() {
  const engine = GameEngine(roundNumbers);
  GameState rich() =>
      engine.newGame().copyWith(balance: const Money.dollars(5000));

  group('one-time items', () {
    test('raise tap income by their percentage, once', () {
      final s = engine.buyItem(rich(), 'laptop');
      // $0.10 base + 20% = $0.12.
      expect(engine.ratePerClick(s), const Money.cents(12));
      expect(s.balance, const Money.dollars(4600));
      expect(s.stats.itemSpent, const Money.dollars(400));
      expect(engine.canBuyItem(s, 'laptop'), isFalse);
      expect(
        () => engine.buyItem(s, 'laptop'),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('triple the price of the others once one is bought', () {
      final s = engine.buyItem(rich(), 'chair');
      expect(engine.itemCost(s, 'laptop'), const Money.dollars(1200));
      final t = engine.buyItem(s, 'laptop');
      expect(engine.itemCost(t, 'internet'), const Money.dollars(8100));
      expect(t.stats.itemSpent, const Money.dollars(1260));
    });

    test('are listed from the smallest bonus to the biggest', () {
      final bonuses = engine.config.items.map((i) => i.tapBonusPercent);
      expect(bonuses.toList(), [...bonuses]..sort());
    });

    test('add up', () {
      var s = engine.buyItem(rich(), 'chair');
      s = engine.buyItem(s, 'laptop');
      expect(engine.tapBonusPercent(s), 130);
    });

    test('cannot be bought without the money', () {
      expect(engine.canBuyItem(engine.newGame(), 'internet'), isFalse);
    });
  });

  group('gigs', () {
    test('pay at least the minimum, then wait a week', () {
      final s = engine.doGig(engine.newGame());
      expect(s.balance, const Money.dollars(40));
      expect(s.stats.gigs, 1);
      expect(s.stats.gigEarned, const Money.dollars(30));
      expect(engine.canDoGig(s), isFalse);
      expect(engine.minutesUntilGig(s), 7 * GameConfig.minutesPerDay);

      final later = s.copyWith(elapsedMinutes: 7 * GameConfig.minutesPerDay);
      expect(engine.canDoGig(later), isTrue);
    });

    test(
      'pay the multiplier of the offer in taps of work once that is more',
      () {
        final s = rich().copyWith(
          upgradeLevels: {'course': 10, 'microjob': 10},
          gigMultiplier: 40,
        );
        // $0.80 a tap x 40.
        expect(engine.gigPay(s), const Money.dollars(32));
      },
    );

    test('show their range and how this offer compares with others', () {
      const real = GameEngine(GameConfig());
      GameState offer(int multiplier, {int level = 10}) =>
          real.newGame().copyWith(
            upgradeLevels: {
              for (final u in real.config.upgrades.take(3)) u.id: level,
            },
            gigMultiplier: multiplier,
          );
      final rate = real.usualRatePerClick(offer(4));
      final (least, most) = real.gigPayRange(offer(40));
      expect(least, rate.times(4));
      expect(most, rate.times(100));
      expect(real.tapsWorth(offer(40), real.gigPay(offer(40))), 40);
      expect(real.gigBetterThanPercent(offer(4)), 0);
      expect(real.gigBetterThanPercent(offer(100)), 100);

      // The share shown matches the offers really rolled.
      var s = real.newGame(seed: 3);
      var lower = 0;
      for (var i = 0; i < 2000; i++) {
        s = real.skipGig(s.copyWith(lastGigMinute: null));
        if (s.gigMultiplier < 40) lower++;
      }
      expect(real.gigBetterThanPercent(offer(40)), closeTo(lower / 20, 4));

      // At the first wage small offers all pay the minimum.
      final beginner = real.newGame().copyWith(gigMultiplier: 10);
      expect(real.gigPayRange(beginner).$1, real.config.minGigPay);
      expect(real.gigBetterThanPercent(beginner), 0);
    });

    test('offers are 4x to 100x, small ones common and big ones rare', () {
      var s = engine.newGame(seed: 9);
      final offers = <int>[];
      for (var i = 0; i < 400; i++) {
        s = engine.skipGig(s.copyWith(lastGigMinute: null));
        offers.add(s.gigMultiplier);
      }
      expect(offers.every((m) => m >= 4 && m <= 100), isTrue);
      final average = offers.reduce((a, b) => a + b) / offers.length;
      expect(average, closeTo(28, 6));
      expect(
        offers.where((m) => m <= 20).length,
        greaterThan(offers.where((m) => m >= 80).length * 3),
      );
    });

    test('can be skipped: nothing paid, and the next one comes sooner', () {
      const real = GameEngine(GameConfig());
      final skipped = real.skipGig(real.newGame());
      expect(real.minutesUntilGig(skipped), 15 * GameConfig.minutesPerDay);
      expect(
        real.minutesUntilGig(real.doGig(real.newGame())),
        90 * GameConfig.minutesPerDay,
      );
      final s = engine.skipGig(engine.newGame());
      expect(s.balance, engine.newGame().balance);
      expect(s.stats.gigs, 0);
      expect(engine.canDoGig(s), isFalse);
      expect(engine.minutesUntilGig(s), 7 * GameConfig.minutesPerDay);
    });
  });

  group('achievements', () {
    test('are recorded once, when reached', () {
      var s = engine.newGame();
      for (var i = 0; i < 999; i++) {
        s = engine.click(s);
      }
      expect(engine.withNewAchievements(s).achievements, isEmpty);
      s = engine.withNewAchievements(engine.click(s));
      expect(s.achievements, {'taps_1000'});
      expect(identical(engine.withNewAchievements(s), s), isTrue);
    });

    test('promotion goals match the career ladder', () {
      for (final (id, role) in [
        ('junior', 'Junior'),
        ('middle', 'Middle'),
        ('senior', 'Senior'),
      ]) {
        final goal = engine.achievementById(id)!.goal;
        expect(careerPositionFor(goal).role.name, role);
        expect(careerPositionFor(goal - 1).role.name, isNot(role));
      }
    });

    test('all items goal matches the item list', () {
      expect(
        engine.achievementById('all_items')!.goal,
        engine.config.items.length,
      );
    });

    test('progress counts up to the goal', () {
      var s = engine.newGame();
      for (var i = 0; i < 25; i++) {
        s = engine.click(s);
      }
      expect(engine.achievementById('taps_1000')!.progress(s, engine), 0.025);
    });

    test('every id is unique', () {
      final ids = engine.achievements.map((a) => a.id).toList();
      expect(ids.toSet().length, ids.length);
    });
  });

  group('store purchases', () {
    test('grant cash once per purchase, at least the minimum', () {
      var s = engine.grantPurchase(engine.newGame(), 'cash_small', 'p1');
      // 50% of $10 is less than the $500 minimum.
      expect(s.balance, const Money.dollars(510));
      expect(s.stats.storeCash, const Money.dollars(500));
      s = engine.grantPurchase(s, 'cash_small', 'p1');
      expect(s.balance, const Money.dollars(510));
    });

    test('cash packs give a share of net worth', () {
      final s = engine.newGame().copyWith(
        balance: const Money.dollars(4000),
        deposit: const Money.dollars(6000),
      );
      expect(
        engine.grantPurchase(s, 'cash_small', 'a').balance,
        const Money.dollars(9000),
      );
      expect(
        engine.grantPurchase(s, 'cash_large', 'b').balance,
        const Money.dollars(29000),
      );
    });

    test('the golden briefcase doubles tap income', () {
      final s = engine.grantPurchase(engine.newGame(), 'golden_briefcase', 'x');
      expect(engine.ratePerClick(s), const Money.cents(20));
    });

    test("the Boss's cousin promotes once and adds 50% to tap income", () {
      var s = engine.newGame().copyWith(upgradeLevels: {'course': 3});
      expect(engine.career(s).role.name, 'Trainee');
      final before = engine.ratePerClick(s);
      s = engine.grantPurchase(s, 'boss_cousin', 'c1');
      expect(engine.career(s).title, 'Junior-01');
      expect(engine.ratePerClick(s), Money.cents(before.cents * 3 ~/ 2));
      // Restoring it later does not promote again.
      s = engine.grantPurchase(s, 'boss_cousin', 'c2');
      expect(engine.career(s).title, 'Junior-01');
      expect(engine.careerProgress(s), 8);
    });

    test('unknown products are ignored', () {
      final s = engine.newGame();
      expect(engine.grantPurchase(s, 'nope', 'x'), s);
    });
  });

  group('ad rewards', () {
    test('In the zone doubles tap income for 30 seconds', () {
      var s = engine.grantAdReward(engine.newGame(), 'in_the_zone');
      expect(engine.ratePerClick(s), const Money.cents(20));
      expect(engine.usualRatePerClick(s), const Money.cents(10));
      s = engine.advance(s, 29 * 60);
      expect(engine.inTheZone(s), isTrue);
      s = engine.advance(s, 60);
      expect(engine.ratePerClick(s), const Money.cents(10));
    });

    test('each ad is ready again after 5 minutes', () {
      var s = engine.grantAdReward(engine.newGame(), 'lucky_coin');
      expect(engine.adWaitMinutes(s, 'lucky_coin'), 300 * 60);
      expect(engine.adWaitMinutes(s, 'in_the_zone'), 0);
      expect(
        () => engine.grantAdReward(s, 'lucky_coin'),
        throwsA(isA<GameRuleException>()),
      );
      s = engine.advance(s, 300 * 60);
      expect(engine.adWaitMinutes(s, 'lucky_coin'), 0);
    });

    test('the Lucky coin pays 500 taps plus a day of passive income', () {
      final s = engine.newGame();
      final paid = engine.grantAdReward(s, 'lucky_coin');
      expect(
        paid.balance - s.balance,
        const Money.dollars(50) + engine.passiveIncomePerDay(s),
      );
    });
  });

  group('stats', () {
    test('count taps, work income and the cash record', () {
      final s = engine.click(engine.click(engine.newGame()));
      expect(s.stats.taps, 2);
      expect(s.stats.workEarned, const Money.cents(20));
      expect(s.stats.peakBalance, const Money.cents(1020));
    });

    test('count interest and living costs', () {
      final s = engine.advance(
        engine.newGame().copyWith(
          deposit: const Money.dollars(36500),
          elapsedMinutes: 7 * GameConfig.minutesPerDay,
          economy: const Economy(historyYear: 1990, runYearsLeft: 3),
        ),
        GameConfig.minutesPerDay,
      );
      // 5.11% a year in 1990: $5.11 a day on $36,500.
      expect(s.stats.interestEarned, const Money.cents(511));
      expect(s.stats.livingPaid >= const Money.dollars(5), isTrue);
    });
  });
}
