import 'package:tap_to_freedom/domain/booster.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/place.dart';
import 'package:tap_to_freedom/domain/place_rules.dart';
import 'package:tap_to_freedom/domain/scenario.dart';
import 'package:tap_to_freedom/domain/scenario_rules.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';
import 'package:tap_to_freedom/domain/venture.dart';

/// Something that happened for the first time, and after how many real
/// minutes of play.
typedef FirstTime = ({double minute, String what});

/// Plays the game the way a simple person would, to check its pace: taps
/// at a steady speed, always buys the cheapest useful thing, improves
/// their life when it takes a small part of their income, and invests a
/// little. Used by the pacing tests and `tool/balance_sim.dart`.
final class SimulatedPlayer {
  SimulatedPlayer({
    this.engine = const GameEngine(),
    this.tapsPerSecond = 1.2,
    this.buys = true,
    this.learns = true,
    this.investsMoney = true,
    this.menuSeconds,
    this.place = familyPlaceId,
    int seed = 1,
    String scenario = classicScenarioId,
  }) : state = engine.withNewAchievements(
         engine.newGame(seed: seed, scenario: scenario),
       );

  final GameEngine engine;
  final double tapsPerSecond;

  /// False for a player who only taps and never spends anything.
  final bool buys;

  /// False for a player who never opens Skills, or never opens Money.
  final bool learns;
  final bool investsMoney;

  /// Set for a player who does everything a real one does: taps in bursts,
  /// never at zero energy, drinks coffee and energy drinks when it runs out,
  /// sleeps in or rests, and spends this long in the menus on every purchase.
  /// Null for the steady tapper the pace is tuned with.
  final double? menuSeconds;

  /// Where they move when it is time to choose.
  final String place;

  GameState state;
  int seconds = 0;
  double _tapsDue = 0;
  double _busySeconds = 0;
  bool _resting = false;
  final Set<String> _seen = {};

  final List<FirstTime> firsts = [];

  /// When career upgrades and one-time items were bought, in minutes.
  final List<double> purchases = [];

  /// When cash first went below zero, and when passive income first
  /// covered living costs, in minutes; null if never.
  double? debtAt;
  double? freeAt;

  double get minute => seconds / 60;

  double? firstTime(String what) =>
      firsts.where((f) => f.what == what).firstOrNull?.minute;

  /// Plays until [hours] of real time have passed or the life ends.
  void playUntil(double hours) {
    while (seconds < hours * 3600 && !state.isOver) {
      _second();
    }
  }

  void _second() {
    menuSeconds == null ? _tapSteadily() : _tapInBursts();
    if (buys) {
      _shop();
      _chooseLife();
      if (seconds % 10 == 0) _useBoosters();
      _live();
      if (investsMoney && seconds % 300 == 299) _invest();
    }
    state = engine.withNewAchievements(
      engine.withGoalChecked(engine.withWealthMilestones(state)),
    );
    _record();
    state = engine.advance(state, engine.config.gameMinutesPerTick);
    seconds++;
  }

  void _tapSteadily() {
    _tapsDue += tapsPerSecond;
    while (_tapsDue >= 1) {
      _tapsDue -= 1;
      state = engine.click(state);
    }
  }

  void _tapInBursts() {
    if (_busySeconds >= 1) {
      _busySeconds--;
      return;
    }
    if (engine.isNapping(state)) return;
    if (_resting) {
      _resting = state.life.energy < 20 * lifePoint && !_refuel();
      if (_resting) return;
    }
    _tapsDue += tapsPerSecond;
    while (_tapsDue >= 1) {
      if (engine.isTired(state) && !_refuel()) {
        _resting = true;
        _tapsDue = 0;
        return;
      }
      _tapsDue--;
      state = engine.click(state);
    }
  }

  /// Gets some energy back, and says whether there is enough to tap now.
  bool _refuel() {
    for (final id in const [coffeeId, 'energy_drink', napId]) {
      if (!engine.canUseBooster(state, id)) continue;
      // The game warns about low health; energy drinks are what costs it.
      if (id == 'energy_drink' &&
          state.life.health < engine.config.healthWarning * lifePoint) {
        continue;
      }
      // Nobody pays more for energy than work with it brings.
      final most = engine
          .ratePerClick(state)
          .times(engine.boosterById(id).energyGains.firstOrNull ?? 0);
      if (engine.boosterPrice(state, id).cents > most.cents ~/ lifePoint) {
        continue;
      }
      state = engine.useBooster(state, id);
      _busySeconds += menuSeconds!;
      return id != napId;
    }
    return false;
  }

  void _note(String what) {
    if (_seen.add(what)) firsts.add((minute: minute, what: what));
  }

  void _record() {
    if (state.balance.isNegative) debtAt ??= minute;
    if (engine.halfPaidDaysLeft(state) == 0 &&
        engine.passiveIncomePerDay(state) >= engine.spendingPerDay(state)) {
      freeAt ??= minute;
    }
    _note(engine.career(state).role.name);
    if (engine.moneyTabsOpen(state)) _note('money tabs');
    state.life.choices.values.forEach(_note);
    state.holdings.keys.forEach(_note);
  }

  Money get _incomePerDay =>
      engine
          .ratePerClick(state)
          .times(
            (tapsPerSecond *
                    GameConfig.minutesPerDay /
                    engine.config.gameMinutesPerTick)
                .round(),
          ) +
      engine.passiveIncomePerDay(state);

  /// Buys the cheapest thing on sale, again and again while there is cash
  /// beyond a week of living costs.
  void _shop() {
    while (true) {
      final free = state.balance - engine.regularSpendingPerDay(state).times(7);
      (Money, String, GameState Function())? cheapest;
      void offer(Money price, String name, GameState Function() buy) {
        if (cheapest == null || price < cheapest!.$1) {
          cheapest = (price, name, buy);
        }
      }

      for (final u in engine.config.upgrades) {
        if (!engine.isUnlocked(state, u) ||
            engine.isUpgradeMaxed(state, u.id)) {
          continue;
        }
        offer(
          engine.nextUpgradeCost(state, u.id),
          u.id,
          () => engine.buyUpgrade(state, u.id),
        );
      }
      for (final i in engine.config.items) {
        if (state.items.contains(i.id)) continue;
        offer(
          engine.itemCost(state, i.id),
          i.id,
          () => engine.buyItem(state, i.id),
        );
      }
      for (final v in engine.config.ventures) {
        if (state.story.ventures.contains(v.id) ||
            !engine.isVentureUnlocked(state, v) ||
            v.group == VentureGroup.business && !investsMoney) {
          continue;
        }
        offer(
          engine.venturePrice(state, v.id),
          v.id,
          () => engine.buyVenture(state, v.id),
        );
      }
      for (final b in engine.boosters(BoosterKind.upgrade)) {
        if (engine.ownsUpgrade(state, b.id) ||
            !engine.isBoosterUnlocked(state, b.id)) {
          continue;
        }
        offer(
          engine.boosterPrice(state, b.id),
          b.id,
          () => engine.useBooster(state, b.id),
        );
      }
      for (final id in const ['focus', 'frugality', 'negotiation', 'stocks']) {
        if (!learns || !engine.moneyTabsOpen(state)) break;
        if (state.skillLevel(id) >= engine.skillById(id).maxLevel) continue;
        offer(
          engine.nextSkillCost(state, id),
          'skill $id',
          () => engine.learnSkill(state, id),
        );
      }
      final best = cheapest;
      if (best == null || best.$1 > free || engine.isNapping(state)) return;
      state = best.$3();
      _note(best.$2);
      purchases.add(minute);
      _busySeconds += menuSeconds ?? 0;
    }
  }

  /// Moves up to the best option that costs under a tenth of income.
  void _chooseLife() {
    final limit = Money.cents(_incomePerDay.cents ~/ 10);
    for (final category in LifeCategory.values) {
      final now = engine.lifeCost(state, engine.lifeChoice(state, category).id);
      for (final o in engine.lifeOptions(category).reversed) {
        if (!engine.isLifeOptionUnlocked(state, o.id)) continue;
        final cost = engine.lifeCost(state, o.id);
        if (cost > now && cost <= limit) {
          state = engine.chooseLife(state, o.id);
        }
        if (cost <= limit) break;
      }
    }
  }

  /// Takes projects and safe deals, and answers life events after half a
  /// minute with the first choice there is money for.
  void _live() {
    if (engine.canStartProject(state)) {
      state = engine.startProject(
        state,
        engine.projectSizes(state).contains(ProjectSize.medium)
            ? ProjectSize.medium
            : ProjectSize.small,
      );
      _note('project');
    }
    if (engine.canMakeDeal(state)) {
      state = engine.makeDeal(state, DealRisk.balanced);
      _note('deal');
    }
    if (engine.canChoosePlace(state)) {
      state = engine.choosePlace(state, place);
      _note('place');
    }
    final event = engine.pendingEvent(state);
    if (event != null &&
        state.elapsedMinutes - state.story.nextEventMinute >
            30 * engine.config.gameMinutesPerTick) {
      final choice = event.choices.indexWhere(
        (c) => engine.canChoose(state, c),
      );
      state = engine.answerEvent(state, choice);
      _note('event ${event.id}');
    }
  }

  void _useBoosters() {
    if (engine.canDoGig(state)) {
      state = engine.doGig(state);
      _note('gig');
    }
    for (final id in const ['meditate', 'run', 'gym', 'friends', 'checkup']) {
      if (engine.canUseBooster(state, id) &&
          engine.boosterPrice(state, id) <= _incomePerDay) {
        state = engine.useBooster(state, id);
      }
    }
  }

  /// Puts a fifth of the cash into dividend stocks, or the bank before
  /// they open.
  void _invest() {
    final amount = Money.cents(state.balance.cents ~/ 5);
    if (amount <= Money.zero || !engine.moneyTabsOpen(state)) return;
    if (engine.canInvest(state, 'dividend_stocks', amount)) {
      state = engine.invest(state, 'dividend_stocks', amount);
    } else {
      state = engine.depositToBank(state, amount);
      _note('bank');
    }
  }
}
