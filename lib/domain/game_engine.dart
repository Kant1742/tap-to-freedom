import 'dart:math';

import 'achievement.dart';
import 'booster.dart';
import 'career.dart';
import 'economy.dart';
import 'game_config.dart';
import 'game_state.dart';
import 'money.dart';
import 'investment.dart';
import 'life.dart';
import 'life_event.dart';
import 'market_data.dart' as data;
import 'one_time_item.dart';
import 'random.dart';
import 'scenario.dart';
import 'place_rules.dart';
import 'scenario_rules.dart';
import 'skill.dart';
import 'store_product.dart';
import 'story_rules.dart';
import 'venture.dart';
import 'visit.dart';
import 'story_state.dart';
import 'upgrade.dart';

/// Thrown when the player tries something the rules do not allow, such as
/// buying what they cannot afford. The UI disables such actions, so this
/// signals a bug rather than normal play.
final class GameRuleException implements Exception {
  const GameRuleException(this.message);
  final String message;

  @override
  String toString() => 'GameRuleException: $message';
}

/// How a forced sale paid back a debt that would have ended in prison.
final class DebtSale {
  const DebtSale({
    required this.sold,
    required this.debt,
    required this.fine,
    required this.left,
  });

  /// What everything sold brought in, after fees.
  final Money sold;
  final Money debt;
  final Money fine;

  /// Cash left once the debt and the fine were paid.
  final Money left;
}

/// The rules of the game as pure functions: state in, new state out.
///
/// Has no Flutter, timer or storage code, so every rule is unit tested.
final class GameEngine {
  const GameEngine([
    this.config = const GameConfig(),
    this.achievements = defaultAchievements,
  ]);

  final GameConfig config;

  /// Goals celebrated when reached.
  final List<AchievementSpec> achievements;

  /// A fresh game in [scenario], or one that still waits for the player to
  /// choose (null). [seed] drives the markets; give each game its own.
  GameState newGame({int seed = 1, String? scenario = classicScenarioId}) {
    final start = scenarioById(scenario);
    final balance = start.startingBalance ?? config.startingBalance;
    final rng = GameRandom(seed);
    final (year, left) = _randomRun(rng);
    final gig = _rollGig(rng);
    const fresh = LifeState();
    return GameState(
      visit: const Visit(earnedBefore: Money.zero),
      gigMultiplier: gig,
      balance: balance,
      upgradeLevels: startingUpgrades(start),
      holdings: startingHoldings(start),
      deposit: Money.zero,
      elapsedMinutes: 0,
      rngSeed: rng.seed,
      economy: Economy(historyYear: year, runYearsLeft: left),
      story: StoryState(
        nextEventMinute:
            (start.firstEventDay ?? config.firstEventDay) *
            GameConfig.minutesPerDay,
        flags: start.flags,
        scenario: scenario,
      ),
      life: LifeState(
        energy: config.maxEnergy * lifePoint,
        dayStartWorthCents: start.startingHoldings.values
            .fold(balance, (sum, m) => sum + m)
            .cents,
        // A loan the life starts with has more time.
        debtDays: balance.isNegative ? -config.startingLoanExtraDays : 0,
        health: switch (start.startingHealth) {
          final points? => points * lifePoint,
          null => fresh.health,
        },
        happiness: switch (start.startingHappiness) {
          final points? => points * lifePoint,
          null => fresh.happiness,
        },
      ),
    );
  }

  /// A random point in market history, and how many more years to play in
  /// order from there: runs last 3 to 6 years.
  static (int, int) _randomRun(GameRandom rng) {
    final year =
        data.marketFirstYear +
        (rng.nextDouble() * (data.marketLastYear - data.marketFirstYear + 1))
            .floor();
    final left = 2 + (rng.nextDouble() * 4).floor();
    return (year, left);
  }

  /// [price] after inflation: prices of \$10 and more round up to whole
  /// dollars.
  Money inflated(GameState state, Money price) {
    final cents = (price.cents * state.economy.priceFactor).round();
    if (cents < 10 * Money.centsPerDollar) return Money.cents(cents);
    return Money.dollars(
      (cents + Money.centsPerDollar - 1) ~/ Money.centsPerDollar,
    );
  }

  /// [amount] after this year's pay rise.
  Money _withRaise(GameState state, Money amount) =>
      Money.cents((amount.cents * state.economy.wageFactor).round());

  /// What one more level of [upgrade] adds to the money per tap, with every
  /// bonus of the player's.
  Money upgradeRate(GameState state, UpgradeSpec upgrade) {
    final base = _baseRatePerClick(state);
    return _rateFrom(state, base + upgrade.ratePerLevel) -
        _rateFrom(state, base);
  }

  // Derived values -----------------------------------------------------------

  /// Money per tap: the base rate plus upgrades, raised by one-time items
  /// and store perks.
  Money ratePerClick(GameState state) => inTheZone(state)
      ? usualRatePerClick(state).times(2)
      : usualRatePerClick(state);

  /// Money per tap without "In the zone". Gigs and the Lucky coin are paid
  /// from this rate.
  Money usualRatePerClick(GameState state) =>
      _rateFrom(state, _baseRatePerClick(state));

  /// The first pay plus what every upgrade owned adds to it.
  Money _baseRatePerClick(GameState state) => config.upgrades.fold(
    config.baseRatePerClick,
    (rate, u) => rate + u.ratePerLevel.times(state.upgradeLevel(u.id)),
  );

  /// Money per tap from [base], with every bonus and loss.
  Money _rateFrom(GameState state, Money base) {
    var cents =
        base.cents *
        tapBonusPercent(state) *
        happinessTapPercent(state) ~/
        10000;
    final swing =
        effectPercent(state, TimedEffectKind.tapMore) -
        effectPercent(state, TimedEffectKind.tapLess);
    if (swing != 0) cents = cents * max(50, 100 + swing) ~/ 100;
    cents = cents * conditionsOf(state).tapPercent ~/ 100;
    cents = cents * (placeOf(state)?.tapPercent ?? 100) ~/ 100;
    final tools = activeUpgrades(state).fold(0, (sum, b) => sum + b.tapPercent);
    cents = cents * (100 + tools) ~/ 100;
    if (state.perks.contains(doubleIncomePerk)) cents *= 2;
    if (state.perks.contains(bossCousinPerk)) {
      cents = cents * (100 + config.bossCousinPercent) ~/ 100;
    }
    return _withRaise(state, Money.cents(cents));
  }

  /// Whether "In the zone" doubles tap income right now.
  bool inTheZone(GameState state) =>
      state.elapsedMinutes < state.boostUntilMinute;

  /// Game minutes until the ad reward [id] can be collected again; 0 when
  /// it is ready.
  int adWaitMinutes(GameState state, String id) {
    final last = state.adsWatched[id];
    if (last == null) return 0;
    final ready = last + config.adCooldownTicks * config.gameMinutesPerTick;
    return max(0, ready - state.elapsedMinutes);
  }

  /// The cash the Lucky coin pays now.
  Money luckyCoinCash(GameState state) =>
      usualRatePerClick(state).times(config.luckyCoinTaps) +
      passiveIncomePerDay(state);

  /// Gives the reward for watching the ad [id].
  GameState grantAdReward(GameState state, String id) {
    if (adRewardById(id) == null) {
      throw GameRuleException('Unknown ad reward $id.');
    }
    if (adWaitMinutes(state, id) > 0) {
      throw const GameRuleException('This reward is not ready yet.');
    }
    final watched = {...state.adsWatched, id: state.elapsedMinutes};
    if (id == luckyCoinAd) {
      final cash = luckyCoinCash(state);
      final balance = state.balance + cash;
      return state.copyWith(
        balance: balance,
        adsWatched: watched,
        stats: state.stats.withBalance(balance),
      );
    }
    return state.copyWith(
      adsWatched: watched,
      boostUntilMinute:
          state.elapsedMinutes + config.zoneTicks * config.gameMinutesPerTick,
    );
  }

  /// 100 plus the tap bonus of every one-time item owned.
  int tapBonusPercent(GameState state) =>
      config.items
          .where((i) => state.items.contains(i.id))
          .fold(100, (sum, i) => sum + i.tapBonusPercent) +
      state.skillLevel('focus') * config.focusPercentPerLevel +
      state.story.legacyStars * config.tapPercentPerStar +
      achievementBonus(state).tapPercent;

  /// The player's place on the ladder. Only options unlocked at a role
  /// count toward leaving it, so each role has its own set of upgrades.
  CareerPosition career(GameState state) => careerPositionForTiers([
    for (var i = 0; i < careerLadder.length; i++) countedAt(state, i),
  ], careerLadder);

  /// Upgrades bought of the options unlocked at role [roleIndex].
  /// The role the Boss's cousin promoted the player out of counts as done.
  int countedAt(GameState state, int roleIndex) {
    final bought = config.upgrades
        .where((u) => u.unlockRoleIndex == roleIndex)
        .fold(0, (sum, u) => sum + state.upgradeLevel(u.id));
    if (roleIndex != state.giftedRole) return bought;
    return max(bought, careerLadder[roleIndex].levels ?? bought);
  }

  /// The options that count toward the next promotion.
  List<UpgradeSpec> countingUpgrades(GameState state) {
    final index = roleIndex(state);
    return [
      for (final u in config.upgrades)
        if (u.unlockRoleIndex == index) u,
    ];
  }

  /// Total promotion progress: the levels of every role left behind plus
  /// the counted upgrades in the current role.
  int careerProgress(GameState state) {
    final index = roleIndex(state);
    var total = 0;
    for (var i = 0; i < index; i++) {
      total += careerLadder[i].levels ?? 0;
    }
    return total + career(state).level - 1;
  }

  /// Position of the player's role on the ladder, from 0 (Trainee).
  int roleIndex(GameState state) => roleIndexOf(career(state).role.name);

  /// How much more the player spends than a Trainee: costs rise with every
  /// promotion ("lifestyle creep").
  double lifestyleFactor(GameState state) => config.lifestyleCreepPercents
      .take(roleIndex(state))
      .fold(1, (factor, percent) => factor * (1 + percent / 100));

  /// Career upgrades still needed to open the Money and Skills tabs.
  int upgradesToMoneyTabs(GameState state) {
    var needed = config.moneyTabsLevel - 1;
    for (var i = 0; i < config.moneyTabsRole; i++) {
      needed += careerLadder[i].levels ?? 0;
    }
    return max(0, needed - careerProgress(state));
  }

  /// Whether the Money and Skills tabs are open: from a career level on,
  /// and always for a player who already has something in them (an older
  /// save, or a scenario that starts with investments) or who can retire.
  bool moneyTabsOpen(GameState state) =>
      upgradesToMoneyTabs(state) == 0 ||
      state.skills.isNotEmpty ||
      state.holdings.isNotEmpty ||
      state.deposit > Money.zero ||
      canRetire(state);

  /// Whether the player's role is high enough to buy [upgrade].
  bool isUnlocked(GameState state, UpgradeSpec upgrade) =>
      roleIndex(state) >= upgrade.unlockRoleIndex;

  /// The bank's yearly interest rate now: the year's inflation less a
  /// little, but never below a floor.
  int bankRateBp(GameState state) => max(
    config.bankRateMinBp,
    state.economy.yearInflationBp - config.bankRateBelowInflationBp,
  );

  /// Inflation over the current game year, in basis points.
  int inflationBp(GameState state) =>
      state.economy.yearInflationBp + conditionsOf(state).extraInflationBp;

  /// Interest the bank deposit alone earns per in-game day.
  Money bankIncomePerDay(GameState state) => Money.cents(
    state.deposit.cents *
        bankRateBp(state) ~/
        (GameConfig.basisPointsPerUnit * GameConfig.daysPerYear),
  );

  /// Cash the player's money earns per in-game day: bank interest, bond
  /// interest, average dividends and businesses. Rounded down to the cent.
  Money passiveIncomePerDay(GameState state) {
    var cents = bankIncomePerDay(state).cents;
    for (final e in state.holdings.entries) {
      final spec = _investmentOrNull(e.key);
      if (spec == null) continue;
      final yearlyBp = switch (spec.kind) {
        InvestmentKind.bond => bondRateBp(state),
        InvestmentKind.market => dividendYieldBp(state, spec),
        _ => 0,
      };
      cents +=
          e.value.value.cents *
          yearlyBp ~/
          (GameConfig.basisPointsPerUnit * GameConfig.daysPerYear);
    }
    return Money.cents(cents) + businessIncomePerDay(state);
  }

  /// Living costs for the current in-game day: nothing during the first
  /// `freeLivingDays` (the parents pay), half of the regular costs until
  /// `halfLivingDays` (they pay the other half), then all of them.
  Money spendingPerDay(GameState state) {
    if (freeDaysLeft(state) > 0) return Money.zero;
    final regular = regularSpendingPerDay(state);
    return halfPaidDaysLeft(state) > 0
        ? Money.cents(regular.cents ~/ 2)
        : regular;
  }

  /// Living costs once the parents stop helping: the life choices' costs after
  /// inflation, at the player's lifestyle.
  Money regularSpendingPerDay(GameState state) =>
      LifeCategory.values.fold(
        Money.zero,
        (sum, c) => sum + lifeCost(state, lifeChoice(state, c).id),
      ) +
      upkeepPerDay(state);

  /// Running costs of booster upgrades owned, such as a cat's food, and of
  /// children at home.
  Money upkeepPerDay(GameState state) {
    final base = config.boosters
        .where((b) => state.life.upgrades.contains(b.id))
        .fold(kidsBaseCost(state), (sum, b) => sum + b.costPerDay);
    return base.scaledBy(state.economy.priceFactor * _spendingFactor(state));
  }

  /// What life option [id] costs per day for this player now. Health care
  /// costs more when health is low.
  Money lifeCost(GameState state, String id) {
    final option = lifeOptionById(id);
    var factor = state.economy.priceFactor * _spendingFactor(state);
    if (option.category == LifeCategory.healthCare) {
      factor *= healthCareFactor(state);
      factor *= conditionsOf(state).healthCarePercent / 100;
    }
    return option.costPerDay.scaledBy(factor);
  }

  /// Health care costs 1.5 times as much below 40 health, twice below 20.
  double healthCareFactor(GameState state) {
    final health = state.life.health;
    if (health < 20 * lifePoint) return 2;
    if (health < 40 * lifePoint) return 1.5;
    return 1;
  }

  /// Lifestyle creep, less what the Frugality skill saves, where the player
  /// lives.
  double _spendingFactor(GameState state) =>
      lifestyleFactor(state) *
      wealthFactor(state) *
      (1 -
          state.skillLevel('frugality') *
              config.frugalityPercentPerLevel /
              100) *
      (placeOf(state)?.spendingPercent ?? 100) /
      100;

  /// Days of free living left, or 0 once the player pays their own way.
  int freeDaysLeft(GameState state) {
    if (!scenarioOf(state).parentsHelp) return 0;
    final day = state.elapsedMinutes ~/ GameConfig.minutesPerDay;
    return max(0, config.freeLivingDays - day);
  }

  /// Days in debt left before prison.
  int daysToPrison(GameState state) =>
      max(0, config.debtPrisonDays - state.life.debtDays);

  /// Whether debt has lasted long enough for the prison countdown to show.
  bool isPrisonNear(GameState state) =>
      state.balance.isNegative && state.life.debtDays >= config.debtWarningDays;

  /// The fine for a debt paid back by a forced sale.
  Money debtFine(GameState state) => state.balance.isNegative
      ? Money.cents(-state.balance.cents * config.debtFinePercent ~/ 100)
      : Money.zero;

  /// Sells everything that can be sold, pays the debt with a fine and wipes
  /// the countdown to prison. Null if that does not bring enough money.
  ///
  /// Frozen investments, a running deal, the team and dreams cannot be sold.
  (GameState, DebtSale)? forcedSale(GameState state) {
    if (!state.balance.isNegative) return null;
    final debt = -state.balance;
    final fine = debtFine(state);
    var next = state;
    if (next.deposit > Money.zero) {
      next = withdrawFromBank(next, next.deposit);
    }
    for (final MapEntry(key: id, value: holding) in state.holdings.entries) {
      if (holding.value > Money.zero && !isInvestmentBlocked(state, id)) {
        next = sell(next, id, 100);
      }
    }
    while (next.optionContracts.isNotEmpty) {
      next = sellOption(next, 0);
    }
    // A business built on another one is sold before it.
    while (true) {
      final business = ownedVentures(
        next,
        VentureGroup.business,
      ).where((v) => canSellVenture(next, v.id)).firstOrNull;
      if (business == null) break;
      next = sellVenture(next, business.id);
    }
    final sold = next.balance - state.balance;
    final left = next.balance - fine;
    if (left.isNegative) return null;
    return (
      next.copyWith(balance: left, life: next.life.copyWith(debtDays: 0)),
      DebtSale(sold: sold, debt: debt, fine: fine, left: left),
    );
  }

  /// Days left of the parents paying at least half of the living costs.
  int halfPaidDaysLeft(GameState state) {
    if (!scenarioOf(state).parentsHelp) return 0;
    final day = state.elapsedMinutes ~/ GameConfig.minutesPerDay;
    return max(0, config.halfLivingDays - day);
  }

  /// What a day without working brings: passive income minus spending. The
  /// team is not in it, because it stops soon after the player does.
  Money resultPerDay(GameState state) =>
      passiveIncomePerDay(state) - spendingPerDay(state);

  // Life ---------------------------------------------------------------------

  /// The options of [category], cheapest first.
  List<LifeOptionSpec> lifeOptions(LifeCategory category) => [
    for (final o in config.lifeOptions)
      if (o.category == category) o,
  ];

  LifeOptionSpec lifeOptionById(String id) => config.lifeOptions.firstWhere(
    (o) => o.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'unknown life option'),
  );

  /// The option chosen in [category]; the first one if none was chosen.
  LifeOptionSpec lifeChoice(GameState state, LifeCategory category) {
    final options = lifeOptions(category);
    final id = state.life.choices[category.name];
    return options.firstWhere((o) => o.id == id, orElse: () => options.first);
  }

  /// Whether the player's role is high enough for life option [id].
  bool isLifeOptionUnlocked(GameState state, String id) =>
      roleIndex(state) >= lifeOptionById(id).unlockRoleIndex &&
      !conditionsOf(state).blockedLife.contains(id);

  /// Switches to life option [id]. Costs and effects change from now on.
  GameState chooseLife(GameState state, String id) {
    final option = lifeOptionById(id);
    if (!isLifeOptionUnlocked(state, id)) {
      throw const GameRuleException('This option is still locked.');
    }
    return state.copyWith(
      life: state.life.copyWith(
        choices: {...state.life.choices, option.category.name: id},
      ),
    );
  }

  /// How many achievements of the list are reached. Old saves can hold more:
  /// ones that are not in the game any more.
  int reachedAchievements(GameState state) =>
      achievements.where((a) => state.achievements.contains(a.id)).length;

  /// The bonuses of every achievement reached, added up.
  AchievementBonus achievementBonus(GameState state) => achievements
      .where((a) => state.achievements.contains(a.id))
      .fold(const AchievementBonus(), (sum, a) => sum + a.bonus);

  /// The most energy the player can have now, in life points: lower when
  /// health is under 40.
  int maxEnergy(GameState state) {
    final full =
        (min(config.maxEnergy, conditionsOf(state).maxEnergy) +
            achievementBonus(state).maxEnergy) *
        lifePoint;
    final health = state.life.health;
    if (health >= 40 * lifePoint) return full;
    return min(full, 50 * lifePoint + health ~/ 2);
  }

  /// Where happiness drifts to by itself, in life points.
  int happinessBase(GameState state) =>
      (conditionsOf(state).happinessBase +
          (placeOf(state)?.happinessBase ?? 0)) *
      lifePoint;

  /// The happiest the player can be now, in life points.
  int maxHappiness(GameState state) =>
      conditionsOf(state).maxHappiness * lifePoint;

  /// Energy that comes back each game day, in life points.
  int energyRefillPerDay(GameState state) {
    final percent =
        100 +
        lifeChoice(state, LifeCategory.housing).refillPercent +
        achievementBonus(state).refillPercent +
        activeUpgrades(state).fold(0, (sum, b) => sum + b.refillPercent) -
        effectPercent(state, TimedEffectKind.refillSlower);
    var refill = config.energyRefillPerDay * lifePoint * percent ~/ 100;
    if (state.life.happiness < config.lowHappiness * lifePoint) {
      refill = refill * config.lowHappinessRefillPercent ~/ 100;
    }
    if (isNapping(state)) refill *= config.napRefillTimes;
    return max(0, refill);
  }

  /// Tap income from happiness, in percent: less when unhappy, more when
  /// happy.
  int happinessTapPercent(GameState state) {
    final happiness = state.life.happiness;
    if (happiness < config.lowHappiness * lifePoint) {
      return config.lowHappinessTapPercent;
    }
    if (happiness > config.highHappiness * lifePoint) {
      return config.highHappinessTapPercent;
    }
    return 100;
  }

  /// Whether the player has no energy left to work.
  bool isTired(GameState state) => state.life.energy < tapEnergyCost;

  /// Energy one tap costs, in life points.
  int get tapEnergyCost => lifePoint;

  /// Whether the player is asleep and cannot work.
  bool isNapping(GameState state) =>
      state.elapsedMinutes < state.life.napUntilMinute;

  /// Health lost per day now, in life points, before exhaustion.
  int healthDeclinePerDay(GameState state) {
    final age = ageYears(state);
    final tenths = config.healthDeclinePerYear
        .firstWhere(
          (band) => age < band.$1,
          orElse: () => config.healthDeclinePerYear.last,
        )
        .$2;
    var decline = tenths * lifePoint / 10 / GameConfig.daysPerYear;
    decline *= lifeChoice(state, LifeCategory.food).healthSpeedPercent / 100;
    decline *=
        lifeChoice(state, LifeCategory.healthCare).healthSpeedPercent / 100;
    if (state.life.happiness < config.lowHappiness * lifePoint) {
      decline *= config.unhappyHealthPercent / 100;
    }
    if (state.balance.isNegative) decline *= config.debtHealthPercent / 100;
    decline *= max(0, 100 - achievementBonus(state).healthSlowerPercent) / 100;
    decline *= (100 - boosterHealthSlowerPercent(state)) / 100;
    decline *= conditionsOf(state).healthSpeedPercent / 100;
    return decline.round();
  }

  /// Health lost per day lately: [healthDeclinePerDay] plus what energy
  /// drinks and the like took.
  int healthLossPerDay(GameState state) =>
      healthDeclinePerDay(state) +
      _recentUses(state).entries.fold(0, (sum, e) {
        final spec = boosterById(e.key);
        return sum + spec.healthCost * e.value.length ~/ max(1, spec.limitDays);
      });

  /// Happiness gained (or lost) per day from life choices, family, dreams
  /// and bonuses, in
  /// life points.
  int choicesHappinessPerDay(GameState state) =>
      lifeChoice(state, LifeCategory.housing).happinessPerDay +
      lifeChoice(state, LifeCategory.food).happinessPerDay +
      lifeChoice(state, LifeCategory.healthCare).happinessPerDay +
      lifeChoice(state, LifeCategory.holidays).happinessPerDay +
      achievementBonus(state).happinessPerDay +
      storyHappinessPerDay(state) +
      activeUpgrades(state).fold(0, (sum, b) => sum + b.happinessPerDay);

  // Boosters -------------------------------------------------------------------

  BoosterSpec boosterById(String id) => config.boosters.firstWhere(
    (b) => b.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'unknown booster'),
  );

  List<BoosterSpec> boosters(BoosterKind kind) => [
    for (final b in config.boosters)
      if (b.kind == kind) b,
  ];

  /// Upgrades owned and switched on.
  Iterable<BoosterSpec> activeUpgrades(GameState state) =>
      config.boosters.where(
        (b) =>
            state.life.upgrades.contains(b.id) &&
            !state.life.upgradesOff.contains(b.id),
      );

  bool ownsUpgrade(GameState state, String id) =>
      state.life.upgrades.contains(id);

  /// What booster [id] costs now: more with every one bought, and with
  /// inflation.
  Money boosterPrice(GameState state, String id) {
    final bought = state.life.boosterBuys[id] ?? 0;
    if (id == coffeeId && ownsUpgrade(state, coffeeMachineId)) {
      return inflated(
        state,
        boosterById(id).priceAfter(bought, config.machineCoffeePrice),
      );
    }
    if (id == gymId && ownsUpgrade(state, homeGymId)) return Money.zero;
    return inflated(state, boosterById(id).priceAfter(bought));
  }

  /// Energy booster [id] takes, in life points.
  int boosterEnergyCost(GameState state, String id) {
    if (id == gymId && ownsUpgrade(state, homeGymId)) {
      return config.homeGymEnergy * lifePoint;
    }
    return boosterById(id).energyCost;
  }

  /// Start of the window booster [spec]'s limit counts uses in: today for
  /// daily limits, otherwise the last `limitDays` days.
  int _windowStart(GameState state, BoosterSpec spec) {
    if (spec.limitDays <= 1) {
      return state.elapsedMinutes -
          state.elapsedMinutes % GameConfig.minutesPerDay;
    }
    return state.elapsedMinutes - spec.limitDays * GameConfig.minutesPerDay;
  }

  List<int> _usesInWindow(GameState state, BoosterSpec spec) {
    final start = _windowStart(state, spec);
    return [
      for (final m in state.life.boosterUses[spec.id] ?? const <int>[])
        if (m >= start) m,
    ];
  }

  /// Uses of booster [id] that still count toward its limit; each repeat
  /// helps less.
  int recentUses(GameState state, String id) =>
      _usesInWindow(state, boosterById(id)).length;

  /// Uses left in the current window, or null when unlimited.
  int? usesLeft(GameState state, String id) {
    final spec = boosterById(id);
    final limit = spec.limit;
    if (limit == null) return null;
    return max(0, limit - _usesInWindow(state, spec).length);
  }

  /// Game minutes until booster [id] can be used again; 0 when it can.
  int boosterWaitMinutes(GameState state, String id) {
    final spec = boosterById(id);
    if (usesLeft(state, id) != 0) return 0;
    if (spec.limitDays <= 1) {
      return GameConfig.minutesPerDay -
          state.elapsedMinutes % GameConfig.minutesPerDay;
    }
    final uses = _usesInWindow(state, spec)..sort();
    return max(
      0,
      uses.first +
          spec.limitDays * GameConfig.minutesPerDay -
          state.elapsedMinutes,
    );
  }

  bool isBoosterUnlocked(GameState state, String id) =>
      roleIndex(state) >= boosterById(id).unlockRoleIndex &&
      !isBoosterBlocked(state, id);

  /// Whether hard times make booster [id] impossible.
  bool isBoosterBlocked(GameState state, String id) =>
      conditionsOf(state).blockedBoosters.contains(id) &&
      !(id == gymId && ownsUpgrade(state, homeGymId));

  /// Why booster [id] cannot be used now, or null if it can.
  String? boosterBlocker(GameState state, String id) {
    final spec = boosterById(id);
    if (state.isOver) return 'Game over';
    if (isBoosterBlocked(state, id)) return conditionsOf(state).label;
    if (!isBoosterUnlocked(state, id)) {
      return careerLadder[spec.unlockRoleIndex].name;
    }
    if (spec.kind == BoosterKind.upgrade && ownsUpgrade(state, id)) {
      return 'Owned';
    }
    if (isNapping(state)) return 'Asleep';
    if (boosterWaitMinutes(state, id) > 0) return 'Used up';
    if (state.balance < boosterPrice(state, id)) return 'Not enough cash';
    if (state.life.energy < boosterEnergyCost(state, id)) {
      return 'Not enough energy';
    }
    return null;
  }

  bool canUseBooster(GameState state, String id) =>
      boosterBlocker(state, id) == null;

  /// Buys or does booster [id]: pays, applies its effects and counts the
  /// use toward its limit. Upgrades are kept for good.
  GameState useBooster(GameState state, String id) {
    final blocker = boosterBlocker(state, id);
    if (blocker != null) throw GameRuleException(blocker);
    final spec = boosterById(id);
    final price = boosterPrice(state, id);
    final life = state.life;
    final now = state.elapsedMinutes;
    final repeat = recentUses(state, id);
    final top = maxEnergy(state);

    var energy = life.energy - boosterEnergyCost(state, id);
    if (spec.fullEnergy) {
      energy = max(energy, top);
    } else {
      energy = min(top, energy + BoosterSpec.nth(spec.energyGains, repeat));
    }
    final happiness = min(
      maxHappiness(state),
      life.happiness + BoosterSpec.nth(spec.happinessGains, repeat),
    );
    final health = max(0, life.health - spec.healthCost);
    final crashFree = id == coffeeId && ownsUpgrade(state, coffeeMachineId);
    final effect = spec.effect;
    final effects = [
      ...life.effects.where((e) => e.untilMinute > now),
      if (effect != null && !crashFree)
        TimedEffect(
          kind: effect,
          percent: spec.effectPercent,
          untilMinute: now + spec.effectMinutes,
        ),
    ];
    final upgrade = spec.kind == BoosterKind.upgrade;
    return state.copyWith(
      balance: state.balance - price,
      life: life.copyWith(
        energy: energy,
        happiness: happiness,
        health: health,
        effects: effects,
        boosterUses: upgrade
            ? null
            : {
                ...life.boosterUses,
                id: [..._usesInWindow(state, spec), now],
              },
        boosterBuys: !upgrade && price > Money.zero
            ? {...life.boosterBuys, id: (life.boosterBuys[id] ?? 0) + 1}
            : null,
        upgrades: upgrade ? {...life.upgrades, id} : null,
        napUntilMinute: spec.napMinutes > 0 ? now + spec.napMinutes : null,
      ),
      stats: state.stats.copyWith(boostSpent: state.stats.boostSpent + price),
    );
  }

  /// Switches upgrade [id] off, or on again.
  GameState toggleUpgrade(GameState state, String id) {
    if (!boosterById(id).switchable || !ownsUpgrade(state, id)) {
      throw const GameRuleException('This upgrade cannot be switched.');
    }
    final off = {...state.life.upgradesOff};
    if (!off.remove(id)) off.add(id);
    return state.copyWith(life: state.life.copyWith(upgradesOff: off));
  }

  /// The strength of running timed effects of [kind], added up.
  int effectPercent(GameState state, TimedEffectKind kind) => state.life.effects
      .where((e) => e.kind == kind && e.untilMinute > state.elapsedMinutes)
      .fold(0, (sum, e) => sum + e.percent);

  /// How much boosters slow health decline now (timed effects and
  /// upgrades), in percent, up to a cap.
  int boosterHealthSlowerPercent(GameState state) => min(
    config.boosterHealthCapPercent,
    effectPercent(state, TimedEffectKind.healthSlower) +
        activeUpgrades(state).fold(0, (sum, b) => sum + b.healthSlowerPercent),
  );

  /// Game minutes left of the longest running effect of [kind]; 0 if none.
  int effectMinutesLeft(GameState state, TimedEffectKind kind) => state
      .life
      .effects
      .where((e) => e.kind == kind)
      .fold(0, (m, e) => max(m, e.untilMinute - state.elapsedMinutes));

  /// Booster uses that can still count toward a limit; older ones are
  /// dropped so saves stay small.
  Map<String, List<int>> _recentUses(GameState state) {
    final out = <String, List<int>>{};
    for (final e in state.life.boosterUses.entries) {
      final spec = config.boosters.where((b) => b.id == e.key).firstOrNull;
      if (spec == null) continue;
      final start =
          state.elapsedMinutes -
          max(1, spec.limitDays) * GameConfig.minutesPerDay;
      final kept = [
        for (final m in e.value)
          if (m >= start) m,
      ];
      if (kept.isNotEmpty) out[e.key] = kept;
    }
    return out;
  }

  /// Whether the holiday trip happens at the start of game day [day].
  bool isHolidayDay(GameState state, int day) =>
      day > 0 &&
      day % config.holidayEveryDays == 0 &&
      lifeChoice(state, LifeCategory.holidays).costPerDay > Money.zero;

  /// The end of a game day for body and mind: happiness and health move,
  /// streaks are counted, and every 90 days the holiday refills energy.
  GameState _lifeDay(
    GameState state,
    void Function(DebtSale sale)? onDebtSale,
  ) {
    final life = state.life;
    final worth = netWorth(state).cents;
    final exhaustions = min(
      life.exhaustionsToday,
      config.exhaustionsCountedPerDay,
    );
    var happiness =
        life.happiness +
        choicesHappinessPerDay(state) -
        exhaustions * config.exhaustionHappiness;
    if (worth > life.dayStartWorthCents) happiness += config.goodDayHappiness;
    if (worth < life.dayStartWorthCents) happiness -= config.goodDayHappiness;
    final inDebt = state.balance.isNegative;
    if (inDebt) happiness -= config.debtHappiness;
    // Happiness slowly returns toward the middle (or lower, in hard
    // times): highs and lows both fade.
    happiness +=
        (happinessBase(state) - happiness) *
        config.happinessDriftBp ~/
        GameConfig.basisPointsPerUnit;
    final health =
        life.health -
        healthDeclinePerDay(state) -
        exhaustions * config.exhaustionHealth;
    final nextHappiness = happiness.clamp(0, maxHappiness(state));
    final spending = regularSpendingPerDay(state);
    final free =
        spending > Money.zero && passiveIncomePerDay(state) >= spending;
    final day = state.elapsedMinutes ~/ GameConfig.minutesPerDay;
    final debtDays = inDebt ? life.debtDays + 1 : max(0, life.debtDays - 2);
    // Too long in debt: whatever the player owns pays it back. Only someone
    // who does not own enough goes to prison.
    final tooLong = inDebt && debtDays >= config.debtPrisonDays;
    final rescue = tooLong ? forcedSale(state) : null;
    if (rescue != null) onDebtSale?.call(rescue.$2);
    final next = (rescue?.$1 ?? state).copyWith(
      story: tooLong && rescue == null
          ? state.story.copyWith(flags: {...state.story.flags, prisonFlag})
          : null,
      life: life.copyWith(
        happiness: nextHappiness,
        happinessTrend: nextHappiness - life.happiness,
        health: health.clamp(0, 100 * lifePoint),
        exhaustionsToday: 0,
        dayStartWorthCents: worth,
        happyDays: life.happiness > config.highHappiness * lifePoint
            ? life.happyDays + 1
            : 0,
        freeDays: free ? life.freeDays + 1 : 0,
        debtFreeDays: inDebt ? 0 : life.debtFreeDays + 1,
        debtDays: rescue == null ? debtDays : 0,
        effects: [
          for (final e in life.effects)
            if (e.untilMinute > state.elapsedMinutes) e,
        ],
        boosterUses: _recentUses(state),
      ),
    );
    if (!isHolidayDay(next, day)) return next;
    return next.copyWith(life: next.life.copyWith(energy: maxEnergy(next)));
  }

  UpgradeSpec upgradeById(String id) => config.upgrades.firstWhere(
    (u) => u.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'unknown upgrade'),
  );

  Money nextUpgradeCost(GameState state, String id) =>
      inflated(state, upgradeById(id).costAt(state.upgradeLevel(id)));

  /// Drops levels of upgrades that are no longer in the game, and levels
  /// above an upgrade's cap, for example from an older save.
  GameState withKnownUpgradesOnly(GameState state) {
    final caps = {for (final u in config.upgrades) u.id: u.maxLevel};
    final fixed = {
      for (final e in state.upgradeLevels.entries)
        if (caps.containsKey(e.key))
          e.key: min(e.value, caps[e.key] ?? e.value),
    };
    final same =
        fixed.length == state.upgradeLevels.length &&
        fixed.entries.every((e) => state.upgradeLevels[e.key] == e.value);
    if (same) return state;
    return state.copyWith(upgradeLevels: fixed);
  }

  bool canBuyUpgrade(GameState state, String id) =>
      isUnlocked(state, upgradeById(id)) &&
      !isUpgradeMaxed(state, id) &&
      state.balance >= nextUpgradeCost(state, id);

  /// Whether every level of upgrade [id] is bought.
  bool isUpgradeMaxed(GameState state, String id) {
    final max = upgradeById(id).maxLevel;
    return max != null && state.upgradeLevel(id) >= max;
  }

  int ageYears(GameState state) =>
      startingAge(state) + _aged(state, state.elapsedMinutes) ~/ _ageUnit;

  /// The age the player had, or will have, on game day [day].
  double ageOnDay(GameState state, int day) =>
      startingAge(state) +
      _aged(state, day * GameConfig.minutesPerDay) / _ageUnit;

  /// Years older since the start of this life, with their fraction.
  double yearsLived(GameState state) =>
      _aged(state, state.elapsedMinutes) / _ageUnit;

  /// Parts of a year ages are counted in, so they stay whole numbers.
  static const int _ageUnit = 10000;

  /// How much older the player is [minutes] game minutes into this life, in
  /// parts of a year.
  int _aged(GameState state, int minutes) {
    final curve = config.ageCurve;
    if (curve.isEmpty) return minutes * _ageUnit ~/ GameConfig.minutesPerYear;
    // The piece of the curve we are on; the last one goes on for ever.
    var (fromDay, fromYears) = (0, 0);
    var (toDay, toYears) = curve.first;
    for (final (day, years) in curve.skip(1)) {
      if (minutes < toDay * GameConfig.minutesPerDay) break;
      (fromDay, fromYears) = (toDay, toYears);
      (toDay, toYears) = (day, years);
    }
    final usual =
        fromYears * _ageUnit +
        (minutes - fromDay * GameConfig.minutesPerDay) *
            (toYears - fromYears) *
            _ageUnit ~/
            ((toDay - fromDay) * GameConfig.minutesPerDay);
    final span = config.oldAge - startingAge(state);
    return usual * span ~/ curve.last.$2;
  }

  /// The game minutes into this life at which the player turns [age].
  int minutesToAge(GameState state, int age) {
    // The first minute at which the age is reached, by halving.
    var low = 0;
    var high = 200 * GameConfig.minutesPerYear;
    final goal = (age - startingAge(state)) * _ageUnit;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_aged(state, middle) >= goal) {
        high = middle;
      } else {
        low = middle + 1;
      }
    }
    return low;
  }

  /// The game day, counted from the start of this life at 1.
  int dayOfLife(GameState state) =>
      state.elapsedMinutes ~/ GameConfig.minutesPerDay + 1;

  // Actions ------------------------------------------------------------------

  /// What the next tap pays: less when no energy is left.
  Money tapPay(GameState state) {
    final rate = ratePerClick(state);
    if (!isTired(state)) return rate;
    return Money.cents(rate.cents * config.tiredTapPercent ~/ 100);
  }

  /// One tap of the Work button. Costs a point of energy; with none left it
  /// costs nothing and does half as much. Asleep, called up or after the
  /// game ended it changes nothing.
  GameState click(GameState state) {
    if (isNapping(state) || isCalledUp(state) || state.isOver) {
      return state;
    }
    final tired = isTired(state);
    final earned = tapPay(state);
    final balance = state.balance + earned;
    final cost = tapEnergyCost;
    final energy = tired ? state.life.energy : state.life.energy - cost;
    final exhausted = !tired && energy < cost;
    final worked = state.copyWith(
      balance: balance,
      life: state.life.copyWith(
        energy: energy,
        exhaustionsToday: state.life.exhaustionsToday + (exhausted ? 1 : 0),
      ),
      story: state.story.copyWith(lastWorkMinute: state.elapsedMinutes),
      stats: state.stats
          .copyWith(
            taps: state.stats.taps + 1,
            workEarned: state.stats.workEarned + earned,
            exhaustions: state.stats.exhaustions + (exhausted ? 1 : 0),
          )
          .withBalance(balance),
    );
    return workOnProject(worked, tired ? config.tiredTapPercent : 100);
  }

  /// Lets [minutes] of in-game time pass: pays deposit interest and charges
  /// living costs. Fractions of a cent carry over, so results are exact no
  /// matter how time is split into steps. [onDebtSale] hears about a forced
  /// sale that saved the player from prison.
  GameState advance(
    GameState state,
    int minutes, {
    void Function(DebtSale sale)? onDebtSale,
  }) {
    if (minutes < 0) {
      throw ArgumentError.value(minutes, 'minutes', 'must not be negative');
    }
    if (minutes == 0 || state.isOver) return state;

    // Living costs change every day, so step one day at most at a time.
    var current = state;
    var left = minutes;
    while (left > 0 && !current.isOver) {
      final toNextDay =
          GameConfig.minutesPerDay -
          current.elapsedMinutes % GameConfig.minutesPerDay;
      final step = min(left, toNextDay);
      current = _advanceWithinDay(current, step);
      if (current.elapsedMinutes % GameConfig.minutesPerDay == 0) {
        current = withYearNoted(
          countGoalDay(
            hardTimesDay(_lifeDay(storyDay(_marketDay(current)), onDebtSale)),
          ),
        );
      }
      left -= step;
    }
    return current;
  }

  GameState _advanceWithinDay(GameState state, int minutes) {
    final interest = _accrue(
      amountPerPeriod: state.deposit.cents * bankRateBp(state),
      minutes: minutes,
      periodMinutes: GameConfig.minutesPerYear * GameConfig.basisPointsPerUnit,
      remainder: state.interestRemainder,
    );
    final spending = _accrue(
      amountPerPeriod: spendingPerDay(state).cents,
      minutes: minutes,
      periodMinutes: GameConfig.minutesPerDay,
      remainder: state.spendingRemainder,
    );

    final balance =
        state.balance +
        Money.cents(interest.cents) -
        Money.cents(spending.cents);
    final top = maxEnergy(state);
    final refilled =
        state.life.energy +
        energyRefillPerDay(state) * minutes ~/ GameConfig.minutesPerDay;
    final energy = state.life.energy > top ? top : min(top, refilled);
    return state.copyWith(
      balance: balance,
      life: state.life.copyWith(energy: energy),
      elapsedMinutes: state.elapsedMinutes + minutes,
      interestRemainder: interest.remainder,
      spendingRemainder: spending.remainder,
      stats: state.stats
          .copyWith(
            interestEarned:
                state.stats.interestEarned + Money.cents(interest.cents),
            livingPaid: state.stats.livingPaid + Money.cents(spending.cents),
          )
          .withBalance(balance),
    );
  }

  GameState buyUpgrade(GameState state, String id) {
    final cost = nextUpgradeCost(state, id);
    if (!isUnlocked(state, upgradeById(id))) {
      throw const GameRuleException('The upgrade is still locked.');
    }
    if (isUpgradeMaxed(state, id)) {
      throw const GameRuleException('Every level is already bought.');
    }
    if (state.balance < cost) {
      throw const GameRuleException('Not enough money for the upgrade.');
    }
    return state.copyWith(
      balance: state.balance - cost,
      upgradeLevels: {...state.upgradeLevels, id: state.upgradeLevel(id) + 1},
      stats: state.stats.copyWith(
        upgradeSpent: state.stats.upgradeSpent + cost,
      ),
    );
  }

  // One-time items and gigs ---------------------------------------------------

  OneTimeItemSpec itemById(String id) => config.items.firstWhere(
    (i) => i.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'unknown item'),
  );

  /// Price of item [id] now: its base price, multiplied for every other
  /// item already owned.
  Money itemCost(GameState state, String id) {
    final owned = state.items.where((i) => i != id).length;
    var cents = itemById(id).cost.cents;
    for (var i = 0; i < owned; i++) {
      cents = cents * config.itemPriceGrowthPercent ~/ 100;
    }
    return inflated(state, Money.cents(cents));
  }

  bool canBuyItem(GameState state, String id) =>
      !state.items.contains(id) && state.balance >= itemCost(state, id);

  GameState buyItem(GameState state, String id) {
    final cost = itemCost(state, id);
    if (state.items.contains(id)) {
      throw const GameRuleException('Item already owned.');
    }
    if (state.balance < cost) {
      throw const GameRuleException('Not enough money for the item.');
    }
    return state.copyWith(
      balance: state.balance - cost,
      items: {...state.items, id},
      stats: state.stats.copyWith(itemSpent: state.stats.itemSpent + cost),
    );
  }

  /// What the offered gig pays: its multiplier times the money per tap,
  /// at least [GameConfig.minGigPay], raised by Negotiation.
  Money gigPay(GameState state) => _gigPayFor(state, state.gigMultiplier);

  /// The least and the most a gig can pay at the player's rate now.
  (Money, Money) gigPayRange(GameState state) => (
    _gigPayFor(state, config.gigMinMultiplier),
    _gigPayFor(state, config.gigMaxMultiplier),
  );

  /// How many taps of work [pay] is worth, rounded.
  int tapsWorth(GameState state, Money pay) =>
      (pay.cents / max(1, usualRatePerClick(state).cents)).round();

  /// How many of 100 offers pay less than this one, so the player can tell
  /// a good offer from a poor one.
  int gigBetterThanPercent(GameState state) {
    if (gigPay(state) <= gigPayRange(state).$1) return 0;
    // The share of rolls below this one: see [_rollGig].
    final span = config.gigMaxMultiplier - config.gigMinMultiplier;
    final part = (state.gigMultiplier - config.gigMinMultiplier - 0.5) / span;
    return (pow(part.clamp(0, 1), 1 / 3) * 100).round();
  }

  Money _gigPayFor(GameState state, int multiplier) {
    final base = usualRatePerClick(state).times(multiplier);
    final least = _withRaise(state, config.minGigPay);
    final pay = base > least ? base : least;
    // Negotiation raises every gig's pay, the smallest one included.
    return Money.cents(
      pay.cents *
          (100 +
              state.skillLevel('negotiation') *
                  config.negotiationPercentPerLevel) ~/
          100 *
          conditionsOf(state).gigPercent ~/
          100,
    );
  }

  /// Game minutes until the next gig, or 0 when one is available.
  int minutesUntilGig(GameState state) {
    final last = state.lastGigMinute;
    if (last == null) return 0;
    final ready = last + config.gigCooldownDays * GameConfig.minutesPerDay;
    return max(0, ready - state.elapsedMinutes);
  }

  bool canDoGig(GameState state) => minutesUntilGig(state) == 0;

  /// A random gig size: small ones are common, big ones rare.
  int _rollGig(GameRandom rng) {
    final u = rng.nextDouble();
    final span = config.gigMaxMultiplier - config.gigMinMultiplier;
    return config.gigMinMultiplier + (span * u * u * u).round();
  }

  GameState doGig(GameState state) {
    if (!canDoGig(state)) {
      throw const GameRuleException('The next gig is not available yet.');
    }
    final pay = gigPay(state);
    final balance = state.balance + pay;
    final rng = GameRandom(state.rngSeed);
    return state.copyWith(
      balance: balance,
      lastGigMinute: state.elapsedMinutes,
      gigMultiplier: _rollGig(rng),
      rngSeed: rng.seed,
      stats: state.stats
          .copyWith(
            gigs: state.stats.gigs + 1,
            gigEarned: state.stats.gigEarned + pay,
          )
          .withBalance(balance),
    );
  }

  /// Turns the offered gig down; the next one comes sooner than after doing
  /// it.
  GameState skipGig(GameState state) {
    if (!canDoGig(state)) {
      throw const GameRuleException('There is no gig to skip.');
    }
    final rng = GameRandom(state.rngSeed);
    return state.copyWith(
      // As if the last gig was long enough ago for only that wait to be left.
      lastGigMinute:
          state.elapsedMinutes -
          max(0, config.gigCooldownDays - config.gigSkipDays) *
              GameConfig.minutesPerDay,
      gigMultiplier: _rollGig(rng),
      rngSeed: rng.seed,
    );
  }

  // Lifestyle creep from wealth ------------------------------------------------

  /// How much the wealth milestones reached raise living costs (1.0 = not).
  double wealthFactor(GameState state) {
    var factor = 1.0;
    final reached = min(state.wealthMilestones, config.wealthMilestones.length);
    for (var i = 0; i < reached; i++) {
      factor *= 1 + config.wealthMilestones[i].$2 / 100;
    }
    return factor;
  }

  /// The next net worth milestone, or null after the last.
  (Money, int)? nextWealthMilestone(GameState state) =>
      state.wealthMilestones < config.wealthMilestones.length
      ? config.wealthMilestones[state.wealthMilestones]
      : null;

  /// Records every net worth milestone newly passed. Returns the same state
  /// when there is none.
  GameState withWealthMilestones(GameState state) {
    var count = state.wealthMilestones;
    final worth = netWorth(state);
    while (count < config.wealthMilestones.length &&
        worth >= config.wealthMilestones[count].$1) {
      count++;
    }
    if (count == state.wealthMilestones) return state;
    return state.copyWith(wealthMilestones: count);
  }

  // Achievements and store -----------------------------------------------------

  /// Adds every achievement reached but not yet recorded. Returns the same
  /// state when there is none.
  GameState withNewAchievements(GameState state) {
    Set<String>? reached;
    for (final a in achievements) {
      if (!state.achievements.contains(a.id) && a.reached(state, this)) {
        (reached ??= {...state.achievements}).add(a.id);
      }
    }
    return reached == null ? state : state.copyWith(achievements: reached);
  }

  AchievementSpec? achievementById(String id) {
    for (final a in achievements) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Delivers a store purchase. [purchaseId] identifies this purchase, so
  /// delivering it again changes nothing.
  GameState grantPurchase(
    GameState state,
    String productId,
    String purchaseId,
  ) {
    final product = storeProductById(productId);
    if (product == null || state.grantedPurchases.contains(purchaseId)) {
      return state;
    }
    final cash = product.cashFor(netWorth(state));
    final balance = state.balance + cash;
    // The cousin promotes once, out of the role the player has now.
    final promote =
        product.perk == bossCousinPerk &&
        !state.perks.contains(bossCousinPerk) &&
        career(state).nextRole != null;
    return state.copyWith(
      balance: balance,
      giftedRole: promote ? roleIndex(state) : null,
      perks: product.perk == null ? null : {...state.perks, product.perk!},
      grantedPurchases: {...state.grantedPurchases, purchaseId},
      stats: state.stats
          .copyWith(storeCash: state.stats.storeCash + cash)
          .withBalance(balance),
    );
  }

  /// Moves [amount] of cash into the bank deposit.
  GameState depositToBank(GameState state, Money amount) {
    if (!moneyTabsOpen(state)) {
      throw const GameRuleException('The bank is still locked.');
    }
    if (amount <= Money.zero) {
      throw const GameRuleException('Deposit amount must be positive.');
    }
    if (amount > state.balance) {
      throw const GameRuleException('Not enough cash to deposit.');
    }
    return state.copyWith(
      balance: state.balance - amount,
      deposit: state.deposit + amount,
    );
  }

  /// Moves [amount] from the bank deposit back to cash.
  GameState withdrawFromBank(GameState state, Money amount) {
    if (amount <= Money.zero) {
      throw const GameRuleException('Withdrawal amount must be positive.');
    }
    if (amount > state.deposit) {
      throw const GameRuleException('Not enough money in the deposit.');
    }
    return state.copyWith(
      balance: state.balance + amount,
      deposit: state.deposit - amount,
    );
  }

  // Away from the game --------------------------------------------------------

  /// Bank interest earned during [realSeconds] with the app closed: game
  /// time passes for the bank alone, slower than while playing, for at most
  /// `awayMaxRealSeconds`. Nothing else moves while the app is closed.
  Money awayInterest(GameState state, int realSeconds) {
    final seconds = realSeconds.clamp(0, config.awayMaxRealSeconds);
    final minutes = seconds * config.awayMinutesPerSecond;
    final cents =
        state.deposit.cents *
        bankRateBp(state) /
        GameConfig.basisPointsPerUnit *
        minutes /
        GameConfig.minutesPerYear;
    return Money.cents(cents.floor());
  }

  /// Pays [interest] earned while away into cash.
  GameState collectAwayInterest(GameState state, Money interest) {
    if (interest <= Money.zero) return state;
    final balance = state.balance + interest;
    return state.copyWith(
      balance: balance,
      stats: state.stats
          .copyWith(interestEarned: state.stats.interestEarned + interest)
          .withBalance(balance),
    );
  }

  /// Ends the visit that was going on, after a long break.
  GameState startVisit(GameState state) => state.copyWith(
    visit: Visit(number: state.visit.number + 1, earnedBefore: state.earned),
  );

  // Skills ---------------------------------------------------------------------

  SkillSpec skillById(String id) => config.skills.firstWhere(
    (k) => k.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'unknown skill'),
  );

  Money nextSkillCost(GameState state, String id) =>
      inflated(state, skillById(id).costAt(state.skillLevel(id)));

  bool canLearnSkill(GameState state, String id) {
    final skill = skillById(id);
    return moneyTabsOpen(state) &&
        state.skillLevel(id) < skill.maxLevel &&
        state.balance >= nextSkillCost(state, id);
  }

  GameState learnSkill(GameState state, String id) {
    if (!moneyTabsOpen(state)) {
      throw const GameRuleException('Skills are still locked.');
    }
    final skill = skillById(id);
    if (state.skillLevel(id) >= skill.maxLevel) {
      throw const GameRuleException('Skill already at the top level.');
    }
    final cost = nextSkillCost(state, id);
    if (state.balance < cost) {
      throw const GameRuleException('Not enough money for the skill.');
    }
    return state.copyWith(
      balance: state.balance - cost,
      skills: {...state.skills, id: state.skillLevel(id) + 1},
      stats: state.stats.copyWith(skillSpent: state.stats.skillSpent + cost),
    );
  }

  // Investments ----------------------------------------------------------------

  InvestmentSpec investmentById(String id) =>
      _investmentOrNull(id) ??
      (throw ArgumentError.value(id, 'id', 'unknown investment'));

  InvestmentSpec? _investmentOrNull(String id) {
    for (final i in config.investments) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Whether the player's skill is high enough for [spec].
  bool isInvestmentOpen(GameState state, InvestmentSpec spec) =>
      state.skillLevel(spec.skillId) >= spec.requiredSkillLevel &&
      !isInvestmentBlocked(state, spec.id);

  /// Whether hard times stop all trading in investment [id].
  bool isInvestmentBlocked(GameState state, String id) =>
      conditionsOf(state).blockedInvestments.contains(id);

  /// The fee to buy or sell [amount]: 0.1%, at least a cent.
  Money tradeFee(Money amount) {
    if (amount <= Money.zero) return Money.zero;
    final cents =
        amount.cents * config.tradeFeeBp ~/ GameConfig.basisPointsPerUnit;
    return Money.cents(max(1, cents));
  }

  /// Bond interest a year: the real 10-year rate of the month being
  /// replayed, plus the player's Bonds skill.
  int bondRateBp(GameState state) =>
      data.bondYieldBp[state.economy.monthIndex(_monthNow(state))].round() +
      state.skillLevel('bonds') * config.bondRatePerSkillBp;

  /// Yearly dividends of a stock basket now, from the market's real yield.
  int dividendYieldBp(GameState state, InvestmentSpec spec) =>
      (data.dividendYieldBp[state.economy.monthIndex(_monthNow(state))] *
              spec.dividendSharePercent /
              100)
          .round() +
      spec.extraDividendBp;

  /// The real month (0-11) the current game day replays.
  static int _monthNow(GameState state) => gameMonthOf(
    state.elapsedMinutes %
        GameConfig.minutesPerYear ~/
        GameConfig.minutesPerDay,
  );

  /// Growth a stock investment adds, at the player's skill, per year.
  int skillGrowthBp(GameState state, InvestmentSpec spec) =>
      spec.growthPerSkillBp * state.skillLevel(spec.skillId);

  /// Its own swings, beyond the market's, at the player's skill.
  int ownVolatilityBp(GameState state, InvestmentSpec spec) =>
      spec.ownVolatilityBp *
      max(
        0,
        100 -
            spec.volatilityCutPerSkillPercent * state.skillLevel(spec.skillId),
      ) ~/
      100;

  /// Yearly chance of a bond default at the player's Bonds skill.
  int bondDefaultChanceBp(GameState state) => max(
    0,
    config.bondDefaultChanceBp -
        state.skillLevel('bonds') * config.bondDefaultCutPerSkillBp,
  );

  int cryptoGoodYearPercent(GameState state) =>
      config.cryptoGoodYearPercent +
      state.skillLevel('crypto') * config.cryptoGoodYearPerSkillPercent;

  int cryptoZeroChanceBp(GameState state) => max(
    0,
    config.cryptoZeroChanceBp -
        state.skillLevel('crypto') * config.cryptoZeroCutPerSkillBp,
  );

  /// What [contract] is worth now: what it would pay at the end, on
  /// average, given the market's move so far and the time left.
  Money optionValue(GameState state, OptionContract contract) {
    final price = state.economy.marketPrice('etf');
    final move = (price / contract.startPrice - 1) * (contract.up ? 1 : -1);
    final daysLeft = max(
      0,
      (contract.expiresMinute - state.elapsedMinutes) /
          GameConfig.minutesPerDay,
    );
    final expected = _expectedGain(move, _optionSwing(daysLeft));
    final times = min(
      config.optionMaxPayout.toDouble(),
      contract.payoutFactor / 100 * expected,
    );
    return Money.cents((contract.stake.cents * times).floor());
  }

  /// Market swings over [days], as priced by the options market.
  double _optionSwing(num days) =>
      config.optionImpliedVolatilityBp /
      GameConfig.basisPointsPerUnit *
      sqrt(days / GameConfig.daysPerYear);

  /// The average of max(0, X) for X normal with mean [mean] and spread
  /// [swing].
  static double _expectedGain(double mean, double swing) {
    if (swing <= 0) return max(0, mean);
    final z = mean / swing;
    return mean * _normalCdf(z) + swing * exp(-z * z / 2) / sqrt(2 * pi);
  }

  static double _normalCdf(double x) {
    // Abramowitz and Stegun 7.1.26, accurate to about 1e-7.
    final t = 1 / (1 + 0.3275911 * x.abs() / sqrt2);
    final y =
        1 -
        (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t -
                        0.284496736) *
                    t +
                0.254829592) *
            t *
            exp(-x * x / 2);
    return x >= 0 ? (1 + y) / 2 : (1 - y) / 2;
  }

  /// The payout factor that makes a new contract worth its stake, less the
  /// spread.
  int _fairPayoutFactor() {
    final expected = _expectedGain(0, _optionSwing(config.optionDays));
    return (100 * (1 - config.optionSpreadPercent / 100) / expected).round();
  }

  /// Buys an options contract for [amount] (fee included) that the market
  /// goes [up], or down.
  GameState buyOption(GameState state, Money amount, {required bool up}) {
    final spec = investmentById('options');
    if (!isInvestmentOpen(state, spec)) {
      throw const GameRuleException('Options are still locked.');
    }
    if (amount <= Money.zero || amount > state.balance) {
      throw const GameRuleException('Not enough cash to invest.');
    }
    final fee = tradeFee(amount);
    final net = amount - fee;
    if (net <= Money.zero) {
      throw const GameRuleException('Amount too small to invest.');
    }
    final today = state.elapsedMinutes ~/ GameConfig.minutesPerDay;
    return state.copyWith(
      balance: state.balance - amount,
      optionContracts: [
        ...state.optionContracts,
        OptionContract(
          stake: net,
          expiresMinute: (today + config.optionDays) * GameConfig.minutesPerDay,
          up: up,
          startPrice: state.economy.marketPrice('etf'),
          payoutFactor: _fairPayoutFactor(),
        ),
      ],
      stats: state.stats.copyWith(feesPaid: state.stats.feesPaid + fee),
    );
  }

  /// Sells the options contract at [index] at its current value, less the
  /// fee.
  GameState sellOption(GameState state, int index) {
    if (index < 0 || index >= state.optionContracts.length) {
      throw const GameRuleException('No such contract.');
    }
    final contract = state.optionContracts[index];
    final value = optionValue(state, contract);
    final fee = value > Money.zero ? tradeFee(value) : Money.zero;
    final balance = state.balance + value - fee;
    return state.copyWith(
      balance: balance,
      optionContracts: [...state.optionContracts]..removeAt(index),
      returns: _addReturns(
        state,
        'options',
        sold: value - fee - contract.stake,
      ),
      stats: state.stats
          .copyWith(
            feesPaid: state.stats.feesPaid + fee,
            investmentGains:
                state.stats.investmentGains + value - contract.stake,
          )
          .withBalance(balance),
    );
  }

  /// Total value of the open options contracts.
  Money optionsValue(GameState state) => state.optionContracts.fold(
    Money.zero,
    (sum, c) => sum + optionValue(state, c),
  );

  /// Money put into the open options contracts.
  Money optionsStake(GameState state) =>
      state.optionContracts.fold(Money.zero, (sum, c) => sum + c.stake);

  Map<String, InvestmentReturns> _addReturns(
    GameState state,
    String id, {
    Money paid = Money.zero,
    Money sold = Money.zero,
  }) => {...state.returns, id: state.returnsOf(id).add(paid: paid, sold: sold)};

  /// Everything an investment ever made: sales, payouts and the current
  /// profit or loss.
  Money totalReturns(GameState state, String id) {
    if (id == 'bank') return state.stats.interestEarned;
    final r = state.returnsOf(id);
    final open = id == 'options'
        ? optionsValue(state) - optionsStake(state)
        : state.holdings[id]?.gain ?? Money.zero;
    return r.paidOut + r.realized + open;
  }

  /// Everything the player owns: cash, bank, investments, open options,
  /// businesses and the running deal.
  Money netWorth(GameState state) {
    var total = state.balance + state.deposit;
    for (final h in state.holdings.values) {
      total += h.value;
    }
    return total +
        optionsValue(state) +
        businessValue(state) +
        (state.story.deal?.stake ?? Money.zero);
  }

  bool canInvest(GameState state, String id, Money amount) =>
      isInvestmentOpen(state, investmentById(id)) &&
      investmentById(id).kind != InvestmentKind.options &&
      amount > Money.zero &&
      amount <= state.balance &&
      amount > tradeFee(amount);

  /// Puts [amount] of cash into investment [id], less the fee. Options are
  /// bought with [buyOption].
  GameState invest(GameState state, String id, Money amount) {
    final spec = investmentById(id);
    if (!isInvestmentOpen(state, spec)) {
      throw const GameRuleException('This investment is still locked.');
    }
    if (amount <= Money.zero || amount > state.balance) {
      throw const GameRuleException('Not enough cash to invest.');
    }
    final fee = tradeFee(amount);
    final net = amount - fee;
    if (net <= Money.zero) {
      throw const GameRuleException('Amount too small to invest.');
    }
    final stats = state.stats.copyWith(feesPaid: state.stats.feesPaid + fee);
    if (spec.kind == InvestmentKind.options) {
      throw const GameRuleException('Options are bought with buyOption.');
    }
    final old = state.holdings[id];
    return state.copyWith(
      balance: state.balance - amount,
      holdings: {
        ...state.holdings,
        id: Holding(
          value: (old?.value ?? Money.zero) + net,
          invested: (old?.invested ?? Money.zero) + net,
        ),
      },
      stats: stats,
    );
  }

  /// Sells [percent] (1 to 100) of investment [id], less the fee.
  GameState sell(GameState state, String id, int percent) {
    if (isInvestmentBlocked(state, id)) {
      throw const GameRuleException('This investment is blocked.');
    }
    final holding = state.holdings[id];
    if (holding == null || holding.value <= Money.zero) {
      throw const GameRuleException('Nothing to sell.');
    }
    if (percent < 1 || percent > 100) {
      throw ArgumentError.value(percent, 'percent', 'must be 1 to 100');
    }
    final proceeds = percent == 100
        ? holding.value
        : Money.cents(holding.value.cents * percent ~/ 100);
    final basis = percent == 100
        ? holding.invested
        : Money.cents(holding.invested.cents * percent ~/ 100);
    final fee = tradeFee(proceeds);
    final holdings = {...state.holdings};
    if (percent == 100) {
      holdings.remove(id);
    } else {
      holdings[id] = Holding(
        value: holding.value - proceeds,
        invested: holding.invested - basis,
      );
    }
    final balance = state.balance + proceeds - fee;
    return state.copyWith(
      balance: balance,
      holdings: holdings,
      returns: _addReturns(state, id, sold: proceeds - fee - basis),
      stats: state.stats
          .copyWith(
            feesPaid: state.stats.feesPaid + fee,
            investmentGains: state.stats.investmentGains + proceeds - basis,
          )
          .withBalance(balance),
    );
  }

  /// One market day, at midnight: prices and inflation move as in the real
  /// month being replayed, dividends and bond interest are paid, defaults
  /// and crashes may happen, options that ended are settled, and the day's
  /// prices are added to the history. At the turn of a game year the next
  /// real year starts and pay catches up with prices.
  GameState _marketDay(GameState state) {
    final rng = GameRandom(state.rngSeed);
    const days = GameConfig.daysPerYear;
    const bp = GameConfig.basisPointsPerUnit;
    final economy = state.economy;
    final endedDay = state.elapsedMinutes ~/ GameConfig.minutesPerDay - 1;
    final month = gameMonthOf(endedDay % days);
    final i = economy.monthIndex(month);
    final n = daysInGameMonth[month];
    final year = endedDay ~/ days;

    // The market's real move for one day of this month, with a small
    // random wiggle so days differ.
    final wiggle = config.marketWiggleBp / bp;
    final marketLog =
        log(1 + data.stockPriceReturnBp[i] / bp) / n +
        wiggle / sqrt(days) * rng.nextGaussian() -
        wiggle * wiggle / (2 * days);
    final marketYield = data.dividendYieldBp[i] / bp;
    final bondYield = data.bondYieldBp[i] / bp;
    final bondTotal = log(1 + data.bondReturnBp[i] / bp) / n;
    final bondPrice = bondTotal - log(1 + bondYield / 12) / n;

    var cryptoYear = state.cryptoYear;
    var cryptoYearBp = state.cryptoYearBp;
    if (cryptoYear != year) {
      cryptoYear = year;
      final good = rng.chance(cryptoGoodYearPercent(state) / 100);
      cryptoYearBp = good
          ? rng.between(5000, 30000).round()
          : rng.between(-6000, 300).round();
    }
    final cryptoSigma = config.cryptoDailyVolatilityBp / bp;
    final cryptoLog =
        (log(1 + cryptoYearBp / bp) - cryptoSigma * cryptoSigma / 2) / days +
        cryptoSigma / sqrt(days) * rng.nextGaussian();
    final cryptoCrash = rng.chance(cryptoZeroChanceBp(state) / bp / days);
    final bondDefault = rng.chance(bondDefaultChanceBp(state) / bp / days);

    // Log moves of each investment's price (without payouts), and of what
    // $100 put in at the start would be worth (with payouts put back in).
    final priceMove = <String, double>{};
    final totalMove = <String, double>{};
    for (final spec in config.investments) {
      switch (spec.kind) {
        case InvestmentKind.fund:
          final move = marketLog + marketYield / days;
          priceMove[spec.id] = move + skillGrowthBp(state, spec) / bp / days;
          totalMove[spec.id] = move;
        case InvestmentKind.market:
          final own = ownVolatilityBp(state, spec) / bp;
          final base = spec.ownVolatilityBp / bp;
          final z = rng.nextGaussian();
          final common =
              marketLog * spec.betaPercent / 100 +
              spec.extraGrowthBp / bp / days;
          final yieldNow = dividendYieldBp(state, spec) / bp;
          priceMove[spec.id] =
              common +
              skillGrowthBp(state, spec) / bp / days +
              own / sqrt(days) * z -
              own * own / (2 * days);
          totalMove[spec.id] =
              common +
              yieldNow / days +
              base / sqrt(days) * z -
              base * base / (2 * days);
        case InvestmentKind.bond:
          priceMove[spec.id] = bondPrice;
          totalMove[spec.id] = bondTotal;
        case InvestmentKind.crypto:
          priceMove[spec.id] = cryptoLog;
          totalMove[spec.id] = cryptoLog;
        case InvestmentKind.options:
          break;
      }
    }

    var balance = state.balance;
    var income = Money.zero;
    var gains = Money.zero;
    var returns = state.returns;
    void record(String id, {Money paid = Money.zero, Money sold = Money.zero}) {
      returns = {
        ...returns,
        id: (returns[id] ?? const InvestmentReturns()).add(
          paid: paid,
          sold: sold,
        ),
      };
    }

    final holdings = <String, Holding>{};
    for (final MapEntry(key: id, value: h) in state.holdings.entries) {
      final spec = _investmentOrNull(id);
      if (spec == null) continue;
      var value = Money.cents(
        (h.value.cents * exp(priceMove[id] ?? 0)).round(),
      );
      var invested = h.invested;
      switch (spec.kind) {
        case InvestmentKind.market:
          final yearly = dividendYieldBp(state, spec);
          if (yearly > 0 && rng.chance(config.dividendsPerYear / days)) {
            final paid = Money.cents(
              value.cents * yearly ~/ (bp * config.dividendsPerYear),
            );
            balance += paid;
            income += paid;
            record(id, paid: paid);
          }
        case InvestmentKind.bond:
          final paid = Money.cents(
            h.value.cents * bondRateBp(state) ~/ (bp * days),
          );
          balance += paid;
          income += paid;
          record(id, paid: paid);
          if (bondDefault) {
            value = Money.cents(
              value.cents * (100 - config.bondDefaultLossPercent) ~/ 100,
            );
          }
        case InvestmentKind.crypto:
          if (cryptoCrash) {
            // Gone: the whole cost is lost.
            gains -= invested;
            record(id, sold: Money.zero - invested);
            value = Money.zero;
            invested = Money.zero;
          }
        case InvestmentKind.fund || InvestmentKind.options:
          break;
      }
      if (value > Money.zero) {
        holdings[id] = Holding(value: value, invested: invested);
      }
    }

    // Prices, inflation and history.
    final prices = <String, int>{};
    final marketHistory = {...economy.marketHistory};
    for (final spec in config.investments) {
      if (!spec.hasPrice) continue;
      var price = economy.marketPrice(spec.id);
      if (spec.kind == InvestmentKind.crypto && cryptoCrash) {
        // A coin dies; the market moves on to the next one.
        price = max(1, price ~/ 20);
      } else {
        price = max(1, (price * exp(totalMove[spec.id]!)).round());
      }
      prices[spec.id] = price;
      marketHistory[spec.id] =
          (marketHistory[spec.id] ?? ValueHistory(startDay: endedDay)).add(
            price,
          );
    }
    final bankRate = bankRateBp(state);
    marketHistory['bank'] =
        (marketHistory['bank'] ?? ValueHistory(startDay: endedDay)).add(
          bankRate,
        );

    // Options that ended pay out at the new prices.
    final priced = state.copyWith(
      economy: economy.copyWith(marketPrices: prices),
    );
    final open = <OptionContract>[];
    var optionsValue = Money.zero;
    for (final c in state.optionContracts) {
      final value = optionValue(priced, c);
      if (c.expiresMinute > state.elapsedMinutes) {
        open.add(c);
        optionsValue += value;
        continue;
      }
      balance += value;
      gains += value - c.stake;
      record('options', sold: value - c.stake);
    }

    final portfolio = {...economy.portfolioHistory};
    for (final (id, cents) in [
      ('bank', state.deposit.cents),
      ('options', optionsValue.cents),
      for (final spec in config.investments)
        if (spec.hasPrice) (spec.id, holdings[spec.id]?.value.cents ?? 0),
    ]) {
      final past = portfolio[id];
      if (past == null && cents == 0) continue;
      portfolio[id] = (past ?? ValueHistory(startDay: endedDay)).add(cents);
    }
    // A real month's inflation is spread over its n game days.
    var next = economy.copyWith(
      priceLevel:
          (economy.priceLevel *
                  pow(1 + data.inflationBp[i] / bp, 1 / n) *
                  pow(1 + conditionsOf(state).extraInflationBp / bp, 1 / days))
              .round(),
      marketPrices: prices,
      marketHistory: marketHistory,
      portfolioHistory: portfolio,
    );
    if (state.elapsedMinutes % GameConfig.minutesPerYear == 0) {
      next = _nextYear(next, rng);
    }

    return state.copyWith(
      balance: balance,
      holdings: holdings,
      optionContracts: open,
      returns: returns,
      rngSeed: rng.seed,
      cryptoYear: cryptoYear,
      cryptoYearBp: cryptoYearBp,
      economy: next,
      stats: state.stats
          .copyWith(
            investmentIncome: state.stats.investmentIncome + income,
            investmentGains: state.stats.investmentGains + gains,
          )
          .withBalance(balance),
    );
  }

  /// A new game year: the next real year of the run, or a jump to a random
  /// point in history; pay catches up with prices.
  Economy _nextYear(Economy economy, GameRandom rng) {
    final inRun =
        economy.runYearsLeft > 0 && economy.historyYear < data.marketLastYear;
    final (year, left) = inRun
        ? (economy.historyYear + 1, economy.runYearsLeft - 1)
        : _randomRun(rng);
    return economy.copyWith(
      historyYear: year,
      runYearsLeft: left,
      wageLevel: economy.priceLevel,
    );
  }

  static ({int cents, int remainder}) _accrue({
    required int amountPerPeriod,
    required int minutes,
    required int periodMinutes,
    required int remainder,
  }) {
    final total = amountPerPeriod * minutes + remainder;
    return (cents: total ~/ periodMinutes, remainder: total % periodMinutes);
  }
}
