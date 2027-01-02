import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/data/save_codec.dart';
import 'package:tap_to_freedom/domain/booster.dart';
import 'package:tap_to_freedom/domain/economy.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/game_stats.dart';
import 'package:tap_to_freedom/domain/investment.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/visit.dart';
import 'package:tap_to_freedom/domain/scenario.dart';

void main() {
  const state = GameState(
    balance: Money.cents(-1234),
    deposit: Money.dollars(500),
    upgradeLevels: {'course': 3, 'laptop': 1},
    elapsedMinutes: 99999,
    interestRemainder: 42,
    spendingRemainder: 7,
    items: {'laptop', 'chair'},
    lastGigMinute: 4321,
    achievements: {'saver', 'taps_100'},
    perks: {'double_income'},
    grantedPurchases: {'GPA.1'},
    stats: GameStats(
      taps: 120,
      workEarned: Money.cents(1200),
      gigs: 2,
      gigEarned: Money.dollars(60),
      interestEarned: Money.cents(77),
      livingPaid: Money.dollars(250),
      upgradeSpent: Money.dollars(31),
      itemSpent: Money.dollars(210),
      storeCash: Money.dollars(1000),
      peakBalance: Money.dollars(1400),
      investmentIncome: Money.dollars(12),
      investmentGains: Money.dollars(-30),
      feesPaid: Money.cents(250),
      skillSpent: Money.dollars(400),
      exhaustions: 4,
      boostSpent: Money.dollars(77),
    ),
    life: LifeState(
      energy: 42 * lifePoint,
      happiness: 71 * lifePoint + 5,
      health: 63 * lifePoint,
      choices: {'housing': 'studio', 'food': 'cook'},
      exhaustionsToday: 2,
      dayStartWorthCents: 123456,
      happyDays: 3,
      freeDays: 1,
      debtFreeDays: 0,
      boosterUses: {
        'coffee': [99000, 99100],
        'run': [95000],
      },
      effects: [
        TimedEffect(
          kind: TimedEffectKind.healthSlower,
          percent: 15,
          untilMinute: 105000,
        ),
      ],
      boosterBuys: {'coffee': 12, 'gym': 3},
      upgrades: {'standing_desk', 'cat'},
      upgradesOff: {'standing_desk'},
      napUntilMinute: 99300,
    ),
    skills: {'etf': 3, 'focus': 1},
    holdings: {
      'etf': Holding(value: Money.dollars(1100), invested: Money.dollars(999)),
    },
    optionContracts: [
      OptionContract(
        stake: Money.dollars(50),
        expiresMinute: 120000,
        up: false,
        startPrice: 12000,
        payoutFactor: 4240,
      ),
    ],
    rngSeed: 987654321987,
    cryptoYear: 2,
    cryptoYearBp: -1500,
    lastSeenMs: 1766000000000,
    visit: Visit(number: 7, earnedBefore: Money.cents(123456)),
    wealthMilestones: 3,
    gigMultiplier: 17,
    boostUntilMinute: 4000,
    adsWatched: {'in_the_zone': 0, 'lucky_coin': 1200},
    giftedRole: 1,
    returns: {
      'etf': InvestmentReturns(
        paidOut: Money.dollars(5),
        realized: Money.cents(-1234),
      ),
    },
    economy: Economy(
      historyYear: 1974,
      runYearsLeft: 2,
      priceLevel: 1234567890,
      wageLevel: 1200000000,
      marketPrices: {'etf': 12345, 'bonds': 9900},
      marketHistory: {
        'etf': ValueHistory(
          startDay: 0,
          weekly: [10000],
          daily: [10100, 12345],
        ),
      },
      portfolioHistory: {
        'etf': ValueHistory(startDay: 40, daily: [99900, 0]),
      },
    ),
  );

  test('round-trips the scenario, chosen or not', () {
    for (final scenario in ['happy_years', null]) {
      final s = state.copyWith(
        story: state.story.copyWith(
          scenario: scenario,
          goalStatus: GoalStatus.missed,
          goalDays: 12,
          goalsReached: {'first_million'},
          place: 'abroad',
        ),
      );
      final read = SaveCodec.decode(SaveCodec.encode(s));
      expect(read, s);
      expect(read.story.scenario, scenario);
    }
  });

  test('a life saved before scenarios goes on as a fresh start', () {
    final json = SaveCodec.encode(state)..['v'] = 11;
    (json['story']! as Map<String, Object?>)
      ..remove('scenario')
      ..remove('goalStatus')
      ..remove('goalDays')
      ..remove('goalsReached')
      ..remove('place');
    expect(SaveCodec.decode(json).story.scenario, classicScenarioId);
  });

  test('a life saved before prison for debt starts with a clean record', () {
    final json = SaveCodec.encode(state)..['v'] = 12;
    (json['life']! as Map<String, Object?>).remove('debtDays');
    expect(SaveCodec.decode(json).life.debtDays, 0);
  });

  test('round-trips every field', () {
    expect(SaveCodec.decode(SaveCodec.encode(state)), state);
  });

  test('reads format 7 saves with fresh life metrics', () {
    final json = SaveCodec.encode(state)
      ..['v'] = 7
      ..remove('life');
    final loaded = SaveCodec.decode(json);
    expect(loaded.life.health, 90 * lifePoint);
    expect(loaded.life.energy, 100 * lifePoint);
    expect(loaded.life.choices, isEmpty);
    expect(loaded.life.dayStartWorthCents, state.balance.cents);
    expect(loaded.stats.exhaustions, 0);
  });

  test('rejects impossible life metrics', () {
    final json = SaveCodec.encode(state);
    (json['life']! as Map<String, Object?>)['health'] = -1;
    expect(() => SaveCodec.decode(json), throwsFormatException);
  });

  test('reads format 2 saves, with empty progress and stats', () {
    final json = {
      'v': 2,
      'balanceCents': 500,
      'depositCents': 0,
      'upgrades': {'course': 2},
      'elapsedMinutes': 60,
      'interestRemainder': 0,
      'spendingRemainder': 0,
    };
    final loaded = SaveCodec.decode(json);
    expect(loaded.upgradeLevels, {'course': 2});
    expect(loaded.items, isEmpty);
    expect(loaded.lastGigMinute, isNull);
    expect(loaded.stats, const GameStats());
  });

  test('reads format 3 saves, with no skills or investments', () {
    final json = SaveCodec.encode(state)
      ..['v'] = 3
      ..remove('skills')
      ..remove('holdings')
      ..remove('options')
      ..remove('rngSeed');
    final loaded = SaveCodec.decode(json);
    expect(loaded.skills, isEmpty);
    expect(loaded.holdings, isEmpty);
    expect(loaded.optionContracts, isEmpty);
    expect(loaded.rngSeed, 1);
    expect(loaded.stats.feesPaid, Money.zero);
    expect(loaded.upgradeLevels, state.upgradeLevels);
  });

  test('reads saves from before visits were counted', () {
    final json = SaveCodec.encode(state)
      ..remove('visitNumber')
      ..remove('visitEarnedBeforeCents');
    final loaded = SaveCodec.decode(json);
    expect(loaded, state.copyWith(visit: const Visit()));
  });

  test('reads format 4 saves, with a fresh economy', () {
    final json = SaveCodec.encode(state)
      ..['v'] = 4
      ..remove('economy')
      ..remove('lastSeenMs');
    final loaded = SaveCodec.decode(json);
    expect(loaded.economy, const Economy());
    expect(loaded.lastSeenMs, isNull);
    expect(loaded.holdings, state.holdings);
  });

  test('reads format 5 saves: old options bet on the market going up', () {
    final json = SaveCodec.encode(state)
      ..['v'] = 5
      ..remove('wealthMilestones')
      ..remove('gigMultiplier')
      ..remove('returns');
    final loaded = SaveCodec.decode(json);
    expect(loaded.wealthMilestones, 0);
    expect(loaded.gigMultiplier, 10);
    expect(loaded.returns, isEmpty);
    final c = loaded.optionContracts.single;
    expect(c.up, isTrue);
    expect(c.startPrice, 12345);
  });

  test('reads format 6 saves: no ad rewards, no cousin', () {
    final json = SaveCodec.encode(state)
      ..['v'] = 6
      ..remove('boostUntilMinute')
      ..remove('adsWatched')
      ..remove('giftedRole');
    final loaded = SaveCodec.decode(json);
    expect(loaded.boostUntilMinute, 0);
    expect(loaded.adsWatched, isEmpty);
    expect(loaded.giftedRole, -1);
  });

  test('rejects a damaged child number instead of crashing', () {
    final json = SaveCodec.encode(state);
    (json['story']! as Map<String, Object?>)['eventChild'] = 'one';
    expect(() => SaveCodec.decode(json), throwsFormatException);
  });

  test('rejects an economy outside the market data', () {
    final json = SaveCodec.encode(state);
    (json['economy']! as Map<String, Object?>)['historyYear'] = 1900;
    expect(() => SaveCodec.decode(json), throwsFormatException);
  });

  test('rejects negative investments', () {
    final json = SaveCodec.encode(state);
    (json['holdings']! as Map<String, Object?>)['etf'] = {
      'valueCents': -1,
      'investedCents': 0,
    };
    expect(() => SaveCodec.decode(json), throwsFormatException);
  });

  test('writes the current format version', () {
    expect(SaveCodec.encode(state)['v'], SaveCodec.currentVersion);
  });

  test('rejects saves from a newer app', () {
    final json = SaveCodec.encode(state)..['v'] = SaveCodec.currentVersion + 1;
    expect(() => SaveCodec.decode(json), throwsFormatException);
  });

  test('rejects missing, mistyped and impossible fields', () {
    expect(() => SaveCodec.decode({}), throwsFormatException);
    expect(
      () => SaveCodec.decode(SaveCodec.encode(state)..remove('balanceCents')),
      throwsFormatException,
    );
    expect(
      () => SaveCodec.decode(
        SaveCodec.encode(state)..['upgrades'] = {'course': '3'},
      ),
      throwsFormatException,
    );
    expect(
      () => SaveCodec.decode(SaveCodec.encode(state)..['depositCents'] = -1),
      throwsFormatException,
    );
  });

  test('upgrades a format 1 save: courses become the Online course', () {
    final v1 = {
      'v': 1,
      'balanceCents': 500,
      'depositCents': 0,
      'coursesTaken': 4,
      'elapsedMinutes': 60,
      'interestRemainder': 0,
      'spendingRemainder': 0,
    };
    final state = SaveCodec.decode(v1);
    expect(state.upgradeLevel('course'), 4);
    expect(state.balance, const Money.cents(500));
  });
}
