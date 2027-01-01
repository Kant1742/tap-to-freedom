import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/economy.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/money.dart';

import '../support/career.dart';
import '../support/round_numbers.dart';

void main() {
  const engine = GameEngine(roundNumbers);
  // Pays living costs from day one, to test costs without the free week.
  const payer = GameEngine(
    GameConfig(
      freeLivingDays: 0,
      halfLivingDays: 0,
      lifestyleCreepPercents: [20, 20],
    ),
  );
  const day = GameConfig.minutesPerDay;
  const year = GameConfig.minutesPerYear;

  GameState withCash(int dollars) =>
      engine.newGame().copyWith(balance: Money.dollars(dollars));

  group('new game', () {
    test('starts with \$10, no deposit, age 18, day 1', () {
      final s = engine.newGame();
      expect(s.balance, const Money.dollars(10));
      expect(s.deposit, Money.zero);
      expect(engine.ageYears(s), 18);
      expect(engine.dayOfLife(s), 1);
      expect(engine.ratePerClick(s), const Money.cents(10));
    });
  });

  group('clicking', () {
    test('each click earns the rate per click', () {
      var s = withCash(0);
      for (var i = 0; i < 3; i++) {
        s = engine.click(s);
      }
      expect(s.balance, const Money.cents(30));
    });
  });

  group('time passing', () {
    test('charges living costs of \$16 per day at the cheapest life', () {
      final s = payer.advance(withCash(100), day);
      expect(s.balance, const Money.dollars(84));
    });

    test('charges the same whether time passes at once or in ticks', () {
      final start = withCash(100).copyWith(elapsedMinutes: 30 * day + 90);
      final once = payer.advance(start, 3 * day);
      var ticked = start;
      for (var i = 0; i < 72; i++) {
        ticked = payer.advance(ticked, 60);
      }
      expect(ticked.balance, once.balance);
    });

    test('can push the balance into debt', () {
      final s = payer.advance(withCash(0), day);
      expect(s.balance, const Money.dollars(-16));
    });

    test('pays the bank rate on the deposit exactly, tick by tick', () {
      final noCosts = GameEngine(
        GameConfig(
          lifeOptions: [
            for (final o in defaultLifeOptions)
              LifeOptionSpec(
                id: o.id,
                category: o.category,
                name: o.name,
                description: o.description,
                costPerDay: Money.zero,
              ),
          ],
        ),
      );
      var s = noCosts.newGame().copyWith(
        balance: Money.zero,
        deposit: const Money.dollars(1000),
        economy: const Economy(historyYear: 1990, runYearsLeft: 3),
      );
      // 1990 had 6.1% inflation: the bank pays 1% less.
      expect(noCosts.bankRateBp(s), 511);
      for (var i = 0; i < year ~/ 15; i++) {
        s = noCosts.advance(s, 15);
      }
      expect(s.balance, const Money.cents(5110));
      expect(s.interestRemainder, 0);
    });

    test('ages the character one year per 365 in-game days', () {
      final s = engine.advance(withCash(100000), year + 2 * day);
      expect(engine.ageYears(s), 19);
      expect(engine.dayOfLife(s), 368);
    });

    test('rejects negative time', () {
      expect(() => engine.advance(engine.newGame(), -1), throwsArgumentError);
    });
  });

  group('living costs', () {
    test('are paid by the parents for the first 7 days', () {
      final s = engine.advance(withCash(100), 7 * day);
      expect(s.balance, const Money.dollars(100));
      expect(engine.freeDaysLeft(engine.newGame()), 7);
      expect(engine.freeDaysLeft(s), 0);
    });

    test('start on day 8 at the regular price', () {
      final s = engine.advance(withCash(100), 8 * day);
      // $16, plus a week of inflation.
      expect(s.balance.cents, closeTo(10000 - 1600, 2));
    });

    test('follow inflation', () {
      final s = withCash(0).copyWith(elapsedMinutes: 8 * day);
      expect(payer.spendingPerDay(s), const Money.dollars(16));
      final later = s.copyWith(
        economy: s.economy.copyWith(priceLevel: Economy.unit * 2),
      );
      expect(payer.spendingPerDay(later), const Money.dollars(32));
    });
  });

  group('daily summary', () {
    test('shows passive income, spending and result per day', () {
      // 1990 had 6.1% inflation, so the bank pays 1% less.
      final s = payer.newGame().copyWith(
        deposit: const Money.dollars(73000),
        economy: const Economy(historyYear: 1990),
      );
      expect(payer.bankRateBp(s), 511);
      expect(payer.passiveIncomePerDay(s), const Money.cents(1022));
      expect(payer.spendingPerDay(s), const Money.dollars(16));
      expect(payer.resultPerDay(s), const Money.cents(1022 - 1600));
    });

    test('shows no spending during the free week', () {
      expect(engine.spendingPerDay(engine.newGame()), Money.zero);
    });
  });

  group('upgrades', () {
    test('each kind has its own price that grows when bought', () {
      var s = withCash(10000);
      final courseCosts = <Money>[];
      for (var i = 0; i < 3; i++) {
        courseCosts.add(engine.nextUpgradeCost(s, 'course'));
        s = engine.buyUpgrade(s, 'course');
      }
      // $15, then +25% each, rounded up to whole dollars.
      expect(courseCosts, const [
        Money.dollars(15),
        Money.dollars(19),
        Money.dollars(24),
      ]);
      expect(engine.nextUpgradeCost(s, 'certificate'), const Money.dollars(80));
    });

    test('raise the rate per click by their bonus per level', () {
      var s = withCash(10000);
      s = engine.buyUpgrade(s, 'course');
      s = engine.buyUpgrade(s, 'course');
      s = engine.buyUpgrade(s, 'microjob');
      // 10 cents base, 2 x 4 cents of courses, 3 cents of Micro job.
      expect(engine.ratePerClick(s), const Money.cents(21));
      s = engine.buyUpgrade(s, 'microjob');
      expect(engine.ratePerClick(s), const Money.cents(24));
    });

    test('stop at their cap', () {
      var s = withCash(1000000);
      for (var i = 0; i < 10; i++) {
        s = engine.buyUpgrade(s, 'course');
      }
      expect(engine.isUpgradeMaxed(s, 'course'), isTrue);
      expect(engine.canBuyUpgrade(s, 'course'), isFalse);
      expect(
        () => engine.buyUpgrade(s, 'course'),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('move the player up the career ladder at any age', () {
      var s = withCash(1000000);
      expect(engine.career(s).title, 'Trainee-01');
      for (var i = 0; i < 8; i++) {
        expect(engine.career(s).role.name, 'Trainee');
        s = engine.buyUpgrade(s, 'microjob');
      }
      expect(engine.career(s).title, 'Junior-01');
    });

    test('the parents pay everything, then half, then nothing', () {
      const real = GameEngine();
      GameState onDay(int day) => real.newGame().copyWith(
        elapsedMinutes: day * GameConfig.minutesPerDay,
      );
      final full = real.regularSpendingPerDay(onDay(0));
      expect(real.spendingPerDay(onDay(74)), Money.zero);
      expect(real.spendingPerDay(onDay(75)).cents, full.cents ~/ 2);
      expect(real.spendingPerDay(onDay(180)), full);
    });

    test("the Boss's cousin promotes without upgrades", () {
      final s = withCash(0).copyWith(giftedRole: 0);
      expect(engine.career(s).title, 'Junior-01');
    });

    test('Networking, Mentor and MBA open at Junior, the rest at Middle', () {
      var s = withCash(10000000);
      for (final id in ['networking', 'mentor', 'mba', 'conference']) {
        expect(engine.canBuyUpgrade(s, id), isFalse, reason: id);
      }
      expect(
        () => engine.buyUpgrade(s, 'networking'),
        throwsA(isA<GameRuleException>()),
      );
      s = atRole(s, 1);
      expect(engine.canBuyUpgrade(s, 'networking'), isTrue);
      expect(engine.canBuyUpgrade(s, 'mba'), isTrue);
      expect(engine.canBuyUpgrade(s, 'conference'), isFalse);
      s = atRole(s, 2);
      expect(engine.canBuyUpgrade(s, 'leadership'), isTrue);
    });

    test('Trainee options stop counting toward promotion at Junior', () {
      var s = atRole(withCash(100000000), 1);
      expect(engine.career(s).title, 'Junior-01');
      expect(engine.countingUpgrades(s).map((u) => u.id), [
        'networking',
        'mentor',
        'mba',
      ]);
      s = engine.buyUpgrade(s, 'certificate');
      expect(engine.career(s).title, 'Junior-01');
      s = engine.buyUpgrade(s, 'networking');
      expect(engine.career(s).title, 'Junior-02');
      expect(engine.careerProgress(s), 9);
    });

    test('every role but the first has its own options', () {
      for (var i = 1; i < careerLadder.length; i++) {
        expect(
          engine.config.upgrades.where((u) => u.unlockRoleIndex == i),
          isNotEmpty,
          reason: careerLadder[i].name,
        );
      }
    });

    test('upgrades are listed from cheapest to most expensive', () {
      final upgrades = engine.config.upgrades;
      for (var i = 1; i < upgrades.length; i++) {
        expect(upgrades[i].baseCost > upgrades[i - 1].baseCost, isTrue);
        if (upgrades[i].unlockRoleIndex == upgrades[i - 1].unlockRoleIndex) {
          // Within a role, the dearer option pays more.
          expect(
            upgrades[i].ratePerLevel > upgrades[i - 1].ratePerLevel,
            isTrue,
          );
        }
        expect(
          upgrades[i].unlockRoleIndex >= upgrades[i - 1].unlockRoleIndex,
          isTrue,
        );
      }
    });

    test('each promotion raises living costs by its percentage', () {
      final trainee = withCash(0);
      expect(payer.spendingPerDay(trainee), const Money.dollars(16));
      final junior = trainee.copyWith(upgradeLevels: levelsFor(1));
      final middle = trainee.copyWith(upgradeLevels: levelsFor(2));
      // Promotions without the years: the Boss's cousin.
      expect(
        payer.spendingPerDay(junior.copyWith(giftedRole: 0)),
        const Money.cents(1920),
      );
      expect(
        payer.spendingPerDay(middle.copyWith(giftedRole: 1)),
        const Money.cents(2304),
      );
    });

    test('cheap prices keep their cents', () {
      var s = withCash(100);
      expect(engine.nextUpgradeCost(s, 'microjob'), const Money.dollars(2));
      s = engine.buyUpgrade(s, 'microjob');
      expect(engine.nextUpgradeCost(s, 'microjob'), const Money.cents(250));
    });

    test('levels of removed upgrades are dropped', () {
      final old = withCash(0)
          .copyWith(upgradeLevels: {'laptop': 3, 'course': 2});
      final s = engine.withKnownUpgradesOnly(old);
      expect(s.upgradeLevels, {'course': 2});
      expect(engine.career(s).title, 'Trainee-03');
    });

    test('cannot be bought without enough money', () {
      final s = withCash(14);
      expect(engine.canBuyUpgrade(s, 'course'), isFalse);
      expect(
        () => engine.buyUpgrade(s, 'course'),
        throwsA(isA<GameRuleException>()),
      );
    });

    test('rejects an unknown upgrade', () {
      expect(
        () => engine.nextUpgradeCost(withCash(1), 'yacht'),
        throwsArgumentError,
      );
    });

    test('say what the next level really adds, bonuses included', () {
      const real = GameEngine();
      var s = real.newGame();
      s = s.copyWith(
        balance: const Money.dollars(1000000),
        items: {'chair'},
        skills: {'focus': 10},
        story: s.story.copyWith(place: 'city'),
      );
      final upgrade = real.upgradeById('microjob');
      final gain =
          real.usualRatePerClick(real.buyUpgrade(s, upgrade.id)) -
          real.usualRatePerClick(s);
      expect(gain, greaterThan(upgrade.ratePerLevel));
      expect(real.upgradeRate(s, upgrade), gain);
    });
  });

  group('bank deposit', () {
    test('moves cash in and out', () {
      var s = engine.depositToBank(withCash(100), const Money.dollars(60));
      expect(s.balance, const Money.dollars(40));
      expect(s.deposit, const Money.dollars(60));
      s = engine.withdrawFromBank(s, const Money.dollars(60));
      expect(s.balance, const Money.dollars(100));
      expect(s.deposit, Money.zero);
    });

    test('rejects amounts that are zero or more than available', () {
      final s = withCash(10);
      expect(
        () => engine.depositToBank(s, Money.zero),
        throwsA(isA<GameRuleException>()),
      );
      expect(
        () => engine.depositToBank(s, const Money.dollars(11)),
        throwsA(isA<GameRuleException>()),
      );
      expect(
        () => engine.withdrawFromBank(s, const Money.dollars(1)),
        throwsA(isA<GameRuleException>()),
      );
    });
  });

  group('growing older', () {
    const real = GameEngine();
    GameState after(double hours, {String? scenario}) => real
        .newGame(scenario: scenario ?? 'classic')
        // One second is six game hours.
        .copyWith(elapsedMinutes: (hours * 3600 * 360).round());

    test('the years go fast at first, and 8 hours are a full life', () {
      expect(real.ageYears(after(0)), 18);
      expect(real.ageYears(after(1)), 27);
      expect(real.ageYears(after(2)), 36);
      expect(real.ageYears(after(8)), 67);
      // It goes on for those who do not retire.
      expect(real.ageYears(after(10)), greaterThan(70));
    });

    test('whoever starts older is just as old after 8 hours', () {
      for (final spec in real.config.scenarios) {
        expect(real.ageYears(after(8, scenario: spec.id)), 67, reason: spec.id);
      }
    });

    test('an age is reached in the very minute asked for', () {
      final life = real.newGame();
      for (final age in [19, 36, 50, 67, 80]) {
        final minute = real.minutesToAge(life, age);
        expect(real.ageYears(life.copyWith(elapsedMinutes: minute)), age);
        expect(
          real.ageYears(life.copyWith(elapsedMinutes: minute - 1)),
          age - 1,
        );
      }
    });
  });
}
