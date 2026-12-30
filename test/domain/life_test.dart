import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/investment.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';
import 'package:tap_to_freedom/domain/venture.dart';

import '../support/career.dart';
import '../support/round_numbers.dart';

void main() {
  const engine = GameEngine(roundNumbers);
  const day = GameConfig.minutesPerDay;
  const p = lifePoint;

  GameState game({LifeState? life, Money? balance}) {
    final s = engine.newGame();
    return s.copyWith(life: life, balance: balance);
  }

  group('energy', () {
    test('each tap costs 1 energy', () {
      final s = engine.click(game());
      expect(s.life.energy, 99 * p);
    });

    test('with no energy a tap pays half and costs no energy', () {
      final tired = game(life: const LifeState(energy: p ~/ 2));
      expect(engine.isTired(tired), isTrue);
      final after = engine.click(tired);
      expect(
        after.balance - tired.balance,
        Money.cents(engine.ratePerClick(tired).cents ~/ 2),
      );
      expect(after.life, tired.life);
      expect(after.stats.taps, 1);
      expect(after.stats.exhaustions, 0);
    });

    test('running out counts as an exhaustion', () {
      final s = engine.click(game(life: const LifeState(energy: p)));
      expect(s.life.energy, 0);
      expect(s.life.exhaustionsToday, 1);
      expect(s.stats.exhaustions, 1);
    });

    test('refills 2 per game hour up to the maximum', () {
      final s = engine.advance(game(life: const LifeState(energy: 10 * p)), 60);
      // 2 an hour, 10% less on the parents' couch.
      expect(s.life.energy, 118 * p ~/ 10);
      final full = engine.advance(s, 3 * day);
      expect(full.life.energy, 100 * p);
    });

    test('refills half as fast when unhappy', () {
      final s = game(life: const LifeState(happiness: 20 * p));
      // The parents' couch refills 10% slower.
      expect(engine.energyRefillPerDay(s), 48 * p * 90 ~/ 100 ~/ 2);
    });

    test('low health lowers the maximum', () {
      final s = game(life: const LifeState(health: 20 * p));
      expect(engine.maxEnergy(s), 60 * p);
    });
  });

  group('life choices', () {
    test('the cheapest options cost \$16 a day', () {
      expect(engine.regularSpendingPerDay(game()), const Money.dollars(16));
    });

    test('switching changes the daily cost', () {
      final s = engine.chooseLife(game(), 'studio');
      expect(engine.lifeChoice(s, LifeCategory.housing).id, 'studio');
      expect(engine.regularSpendingPerDay(s), const Money.dollars(71));
    });

    test('top options open at Senior and Partner', () {
      expect(engine.isLifeOptionUnlocked(game(), 'flat'), isFalse);
      expect(
        () => engine.chooseLife(game(), 'house'),
        throwsA(isA<GameRuleException>()),
      );
      final senior = game().copyWith(
        upgradeLevels: levelsFor(3),
        giftedRole: 2,
      );
      expect(engine.isLifeOptionUnlocked(senior, 'flat'), isTrue);
      expect(engine.isLifeOptionUnlocked(senior, 'house'), isFalse);
    });

    test('five options in every category', () {
      for (final c in LifeCategory.values) {
        expect(engine.lifeOptions(c), hasLength(5));
      }
    });

    test('low health makes health care pricier', () {
      final s = engine.chooseLife(game(), 'basic_insurance');
      final sick = s.copyWith(life: s.life.copyWith(health: 30 * p));
      expect(engine.lifeCost(s, 'basic_insurance'), const Money.dollars(12));
      expect(engine.lifeCost(sick, 'basic_insurance'), const Money.dollars(18));
    });
  });

  group('happiness', () {
    test('moves each day by the life choices', () {
      // A day with no change in net worth: couch -0.3, noodles -0.1,
      // stay home -0.15, each spread over six days.
      final start = game(balance: Money.zero)
          .copyWith(life: const LifeState(dayStartWorthCents: 0));
      final s = engine.advance(start, day);
      const moved = 60 * p - 3 * p ~/ 60 - p ~/ 60 - 15 * p ~/ 600;
      // Then 2% of the way back toward 50.
      expect(s.life.happiness, moved + (50 * p - moved) * 2 ~/ 100);
    });

    test('too long in debt ends in prison; a day without takes two back', () {
      const start = GameEngine(roundNumbers);
      final broke = start.newGame().copyWith(
        balance: const Money.dollars(-1000000),
      );
      final limit = roundNumbers.debtPrisonDays;
      var s = start.advance(broke, (limit - 1) * GameConfig.minutesPerDay);
      expect(start.daysToPrison(s), 1);
      expect(s.isOver, isFalse);
      final paid = start.advance(
        s.copyWith(balance: const Money.dollars(1000000)),
        GameConfig.minutesPerDay,
      );
      expect(start.daysToPrison(paid), 3);
      s = start.advance(s, GameConfig.minutesPerDay);
      expect(s.story.flags, contains(prisonFlag));
      expect(s.isOver, isTrue);
    });

    group('a debt that lasted too long', () {
      const start = GameEngine(roundNumbers);
      final fresh = start.newGame();
      // One day before prison, with the clock at midnight.
      GameState lastDay({
        required int cash,
        int deposit = 0,
        Map<String, Holding> holdings = const {},
        Set<String> ventures = const {},
      }) => fresh.copyWith(
        balance: Money.dollars(cash),
        deposit: Money.dollars(deposit),
        holdings: holdings,
        story: fresh.story.copyWith(ventures: ventures),
        life: fresh.life.copyWith(debtDays: roundNumbers.debtPrisonDays - 1),
      );
      Holding worth(int dollars) => Holding(
        value: Money.dollars(dollars),
        invested: Money.dollars(dollars),
      );

      test('is paid by selling everything, with a 15% fine', () {
        final business = roundNumbers.ventures.firstWhere(
          (v) => v.group == VentureGroup.business && v.requires == null,
        );
        DebtSale? sale;
        final s = start.advance(
          lastDay(
            cash: -1000,
            deposit: 2000,
            holdings: {'etf': worth(500), 'bonds': worth(300)},
            ventures: {business.id},
          ),
          GameConfig.minutesPerDay,
          onDebtSale: (x) => sale = x,
        );
        expect(s.isOver, isFalse);
        expect(s.life.debtDays, 0);
        expect(s.deposit, Money.zero);
        expect(s.holdings, isEmpty);
        expect(s.story.ventures, isEmpty);
        expect(sale!.fine.cents, sale!.debt.cents * 15 ~/ 100);
        expect(sale!.left, sale!.sold - sale!.debt - sale!.fine);
        expect(s.balance, sale!.left);
        expect(s.balance.isNegative, isFalse);
      });

      test('is prison when the debt is covered but the fine is not', () {
        final poor = lastDay(cash: -1000, deposit: 1149);
        expect(start.forcedSale(poor), isNull);
        expect(
          start.forcedSale(poor.copyWith(deposit: const Money.dollars(1150))),
          isNotNull,
        );
        var heard = false;
        final s = start.advance(
          lastDay(cash: -1000, deposit: 1100),
          GameConfig.minutesPerDay,
          onDebtSale: (_) => heard = true,
        );
        expect(s.story.flags, contains(prisonFlag));
        expect(s.deposit, const Money.dollars(1100));
        expect(heard, isFalse);
      });

      test('a business built on another one is sold too', () {
        final top = roundNumbers.ventures.firstWhere(
          (v) => v.group == VentureGroup.business && v.requires != null,
        );
        final (s, _) = start.forcedSale(
          lastDay(cash: -1, ventures: {top.id, top.requires!}),
        )!;
        expect(start.ownedVentures(s, VentureGroup.business), isEmpty);
      });

      test('frozen investments cannot pay it', () {
        final war = start.newGame(scenario: 'war');
        final s = war.copyWith(
          balance: const Money.dollars(-100),
          holdings: {'etf': worth(100000)},
        );
        expect(start.isInvestmentBlocked(s, 'etf'), isTrue);
        expect(start.forcedSale(s), isNull);
      });
    });

    test('the trend is what happiness moved over the last day', () {
      const real = GameEngine(roundNumbers);
      final before = real.newGame();
      final after = real.advance(before, GameConfig.minutesPerDay);
      expect(after.life.happinessTrend, isNot(0));
      expect(
        after.life.happinessTrend,
        after.life.happiness - before.life.happiness,
      );
    });

    test('a loan the life starts with has more time', () {
      const real = GameEngine();
      final s = real.newGame(scenario: 'student_debt');
      expect(real.daysToPrison(s), 180);
    });

    test('debt costs happiness', () {
      final start = game(balance: const Money.dollars(-100))
          .copyWith(life: const LifeState(dayStartWorthCents: -10000));
      final s = engine.advance(start, day);
      const moved =
          60 * p - 3 * p ~/ 60 - p ~/ 60 - 15 * p ~/ 600 - 5 * p ~/ 10;
      expect(s.life.happiness, moved + (50 * p - moved) * 2 ~/ 100);
    });

    test('changes what taps earn', () {
      final sad = game(life: const LifeState(happiness: 20 * p));
      final glad = game(life: const LifeState(happiness: 80 * p));
      expect(engine.ratePerClick(sad), const Money.cents(8));
      expect(engine.ratePerClick(glad), const Money.cents(11));
    });
  });

  group('health', () {
    test('declines faster with age, bad food, no care and debt', () {
      final young = game();
      // 0.5 a year, x1.3 noodles, x1.5 no care.
      expect(
        engine.healthDeclinePerDay(young),
        (5 * p / 10 / 365 * 1.3 * 1.5).round(),
      );
      final inDebt = young.copyWith(balance: const Money.dollars(-1));
      expect(
        engine.healthDeclinePerDay(inDebt),
        closeTo(engine.healthDeclinePerDay(young) * 2, 1),
      );
      final old = young.copyWith(
        elapsedMinutes: 60 * GameConfig.minutesPerYear,
      );
      expect(
        engine.healthDeclinePerDay(old),
        closeTo(engine.healthDeclinePerDay(young) * 6, 1),
      );
    });

    test('at 0 the game ends and time stops', () {
      final dying = game(life: const LifeState(health: 1000));
      final over = engine.advance(dying, 3 * day);
      expect(over.isOver, isTrue);
      expect(over.elapsedMinutes, day);
      expect(engine.advance(over, day), over);
      expect(engine.click(over), over);
    });
  });

  group('holidays and bonuses', () {
    test('a holiday every 90 days refills energy', () {
      final s = game().copyWith(
        elapsedMinutes: 89 * day + 60,
        life: const LifeState(energy: 0, choices: {'holidays': 'camping'}),
      );
      final after = engine.advance(s, 23 * 60);
      expect(after.life.energy, 100 * p);
    });

    test('staying home brings no holiday', () {
      expect(engine.isHolidayDay(game(), 90), isFalse);
    });

    test('achievements add their bonuses', () {
      final s = game().copyWith(achievements: {'taps_100', 'taps_1000'});
      expect(engine.maxEnergy(s), 105 * p);
      final executive = engine.achievementById('executive')!;
      expect(executive.bonus.tapPercent, 10);
    });

    test('every achievement gives a bonus', () {
      for (final a in engine.achievements) {
        expect(a.bonus.describe(), isNotEmpty, reason: a.id);
      }
    });
  });
}
