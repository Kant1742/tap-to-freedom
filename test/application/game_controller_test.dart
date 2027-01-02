import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/application/game_controller.dart';
import 'package:tap_to_freedom/application/game_store.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/game_stats.dart';
import 'package:tap_to_freedom/domain/money.dart';
import 'package:tap_to_freedom/domain/visit.dart';

import '../support/round_numbers.dart';

class _MemoryStore implements GameStore {
  final saved = <GameState>[];

  @override
  Future<void> save(GameState state) async => saved.add(state);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('continues a loaded game instead of starting a new one', () {
    const loaded = GameState(
      balance: Money.dollars(123),
      deposit: Money.zero,
      upgradeLevels: {'course': 4},
      items: {'chair'},
      elapsedMinutes: 600,
    );
    final container = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
        initialGameProvider.overrideWithValue(loaded),
      ],
    );
    addTearDown(container.dispose);

    final state = container.read(gameControllerProvider);
    expect(state.balance, loaded.balance);
    expect(state.upgradeLevels, loaded.upgradeLevels);
    expect(state.elapsedMinutes, loaded.elapsedMinutes);
    // Goals the save already met are recorded quietly.
    expect(state.achievements, {'first_item'});
  });

  test('new games and old saves get their own market seed', () {
    final fresh = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
      ],
    );
    addTearDown(fresh.dispose);
    expect(fresh.read(gameControllerProvider).rngSeed, isNot(1));

    final old = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
        initialGameProvider.overrideWithValue(
          const GameState(
            balance: Money.zero,
            deposit: Money.zero,
            upgradeLevels: {},
            elapsedMinutes: 0,
          ),
        ),
      ],
    );
    addTearDown(old.dispose);
    expect(old.read(gameControllerProvider).rngSeed, greaterThan(1));
  });

  test('skills and investments go through the controller', () {
    final container = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
        initialGameProvider.overrideWithValue(
          const GameState(
            balance: Money.dollars(5000),
            deposit: Money.zero,
            upgradeLevels: {},
            elapsedMinutes: 0,
            skills: {'etf': 2},
            rngSeed: 7,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(gameControllerProvider.notifier);

    controller.invest('etf', const Money.dollars(100));
    expect(container.read(gameControllerProvider).holdings, isEmpty);

    controller.learnSkill('etf');
    expect(container.read(gameControllerProvider).skillLevel('etf'), 3);
    controller.invest('etf', controller.investShare);
    expect(container.read(gameControllerProvider).holdings['etf'], isNotNull);
    controller.sell('etf', 100);
    expect(container.read(gameControllerProvider).holdings, isEmpty);
    // Selling what is not owned does nothing.
    controller.sell('stocks', 100);
  });

  group('while the app is closed', () {
    final now = DateTime.utc(2026, 12, 19, 12);
    GameState saved({required DateTime seen}) => GameState(
      balance: Money.zero,
      deposit: const Money.dollars(100000),
      upgradeLevels: const {},
      elapsedMinutes: 600,
      rngSeed: 5,
      lastSeenMs: seen.millisecondsSinceEpoch,
    );
    ProviderContainer open(GameState game) {
      final c = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
          initialGameProvider.overrideWithValue(game),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('the bank pays interest, and nothing else moves', () {
      final game = saved(seen: now.subtract(const Duration(hours: 2)));
      final c = open(game);
      final state = c.read(gameControllerProvider);
      expect(state.balance > Money.zero, isTrue);
      expect(state.elapsedMinutes, 600);
      final report = c.read(gameControllerProvider.notifier).awayReport.value!;
      expect(report.realSeconds, 7200);
      expect(report.interest, state.balance);
      expect(report.capped, isFalse);
    });

    test('pays for at most 3 hours', () {
      final c = open(saved(seen: now.subtract(const Duration(days: 2))));
      final report = c.read(gameControllerProvider.notifier).awayReport.value!;
      expect(report.realSeconds, 3 * 3600);
      expect(report.capped, isTrue);
    });

    test('a clock set backwards pays nothing', () {
      final c = open(saved(seen: now.add(const Duration(hours: 5))));
      expect(c.read(gameControllerProvider).balance, Money.zero);
      expect(c.read(gameControllerProvider.notifier).awayReport.value, isNull);
    });

    test('a long break starts a new visit and reports the last one', () {
      GameState left(Duration ago) =>
          const GameEngine(roundNumbers).newGame().copyWith(
            stats: const GameStats(
              workEarned: Money.dollars(900),
              storeCash: Money.dollars(5000),
            ),
            visit: const Visit(number: 4, earnedBefore: Money.dollars(40)),
            lastSeenMs: now.subtract(ago).millisecondsSinceEpoch,
          );
      var c = open(left(const Duration(minutes: 59)));
      expect(c.read(gameControllerProvider).visit.number, 4);
      expect(c.read(gameControllerProvider.notifier).awayReport.value, isNull);

      c = open(left(const Duration(hours: 1)));
      final state = c.read(gameControllerProvider);
      expect(state.visit.number, 5);
      expect(state.visit.earnedBefore, const Money.dollars(900));
      final report = c.read(gameControllerProvider.notifier).awayReport.value!;
      expect(report.visit, 5);
      expect(report.lastVisitEarned, const Money.dollars(860));
      expect(report.interest, Money.zero);
    });

    test('bank interest does not count for the next visit', () {
      final c = open(saved(seen: now.subtract(const Duration(hours: 2))));
      final state = c.read(gameControllerProvider);
      expect(state.stats.interestEarned > Money.zero, isTrue);
      expect(state.visit.earnedBefore, state.earned);
      final report = c.read(gameControllerProvider.notifier).awayReport.value!;
      expect(report.lastVisitEarned, isNull);
    });

    test('a life that is over is not welcomed back', () {
      final game = saved(seen: now.subtract(const Duration(hours: 2)));
      final c = open(
        game.copyWith(
          deposit: Money.zero,
          story: game.story.copyWith(retired: true),
        ),
      );
      c.read(gameControllerProvider);
      expect(c.read(gameControllerProvider.notifier).awayReport.value, isNull);
    });

    test('saves carry the time they were made', () async {
      final store = _MemoryStore();
      final c = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
          gameStoreProvider.overrideWithValue(store),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(c.dispose);
      c.read(gameControllerProvider.notifier).click();
      await c.read(gameControllerProvider.notifier).save();
      expect(store.saved.single.lastSeenMs, now.millisecondsSinceEpoch);
    });
  });

  test('autosaves every 10 seconds, only when something changed', () {
    fakeAsync((async) {
      final store = _MemoryStore();
      final container = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
          gameStoreProvider.overrideWithValue(store),
          // No ticks, so the game only changes when the player acts.
          tickIntervalProvider.overrideWithValue(const Duration(hours: 1)),
        ],
      );
      container.read(gameControllerProvider.notifier).click();

      async.elapse(const Duration(seconds: 10));
      expect(store.saved, hasLength(1));
      expect(store.saved.last.balance, const Money.cents(1010));

      async.elapse(const Duration(seconds: 10));
      expect(store.saved, hasLength(1));

      container.dispose();
    });
  });

  test('saves when the player leaves the app', () async {
    final store = _MemoryStore();
    final container = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
        gameStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    container.read(gameControllerProvider.notifier).click();

    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await Future<void>.delayed(Duration.zero);

    expect(store.saved, hasLength(1));
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  test('a new game waits for the player before time passes', () {
    fakeAsync((async) {
      final store = _MemoryStore();
      final container = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
          gameStoreProvider.overrideWithValue(store),
        ],
      );
      final controller = container.read(gameControllerProvider.notifier);
      expect(controller.waitingToStart, isTrue);

      async.elapse(const Duration(seconds: 3));
      expect(container.read(gameControllerProvider).elapsedMinutes, 0);

      controller.startPlaying();
      async.flushMicrotasks();
      expect(store.saved, hasLength(1), reason: 'saved at once');
      async.elapse(const Duration(seconds: 3));
      expect(container.read(gameControllerProvider).elapsedMinutes, 180);
      container.dispose();
    });
  });

  test('one real second advances the game by one hour', () {
    fakeAsync((async) {
      final container = ProviderContainer(
        overrides: [
          gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
          welcomeEnabledProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);
      container.read(gameControllerProvider);

      async.elapse(const Duration(seconds: 4));

      expect(container.read(gameControllerProvider).elapsedMinutes, 240);
      container.dispose();
    });
  });

  test('actions change the state through the engine', () {
    final container = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(gameControllerProvider.notifier);

    for (var i = 0; i < 30; i++) {
      controller.click();
    }
    controller.buyUpgrade('microjob');
    controller.deposit(const Money.dollars(100));

    final state = container.read(gameControllerProvider);
    expect(state.upgradeLevel('microjob'), 1);
    expect(state.deposit, const Money.dollars(11));
    expect(state.balance, Money.zero);

    controller.withdrawAll();
    expect(
      container.read(gameControllerProvider).balance,
      const Money.dollars(11),
    );
  });

  test('buying without enough money does nothing', () {
    final container = ProviderContainer(
      overrides: [
        gameEngineProvider.overrideWithValue(const GameEngine(roundNumbers)),
        initialGameProvider.overrideWithValue(
          const GameState(
            balance: Money.zero,
            deposit: Money.zero,
            elapsedMinutes: 0,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(gameControllerProvider.notifier);

    controller.buyUpgrade('course');
    controller.deposit(const Money.dollars(10));

    final state = container.read(gameControllerProvider);
    expect(state.upgradesBought, 0);
    expect(state.deposit, Money.zero);
  });

  test('a life from older rules is replaced, keeping what was paid for', () {
    final container = ProviderContainer(
      overrides: [
        replacedGameProvider.overrideWithValue(
          const GameState(
            balance: Money.dollars(9999),
            deposit: Money.zero,
            elapsedMinutes: 123456,
            perks: {'golden_briefcase'},
            grantedPurchases: {'order-1'},
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final game = container.read(gameControllerProvider);
    expect(game.balance, const Money.dollars(100));
    expect(game.elapsedMinutes, 0);
    expect(game.perks, {'golden_briefcase'});
    expect(game.grantedPurchases, {'order-1'});
    expect(
      container.read(gameControllerProvider.notifier).replacedByUpdate,
      isTrue,
    );
  });
}
