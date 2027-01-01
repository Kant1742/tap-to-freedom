import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/booster.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/money.dart';

import '../support/career.dart';
import '../support/round_numbers.dart';

void main() {
  const engine = GameEngine(roundNumbers);
  const day = GameConfig.minutesPerDay;
  const p = lifePoint;

  GameState game({int energy = 50, int happiness = 60}) =>
      engine.newGame().copyWith(
        balance: const Money.dollars(5000),
        elapsedMinutes: 10 * day,
        life: LifeState(energy: energy * p, happiness: happiness * p),
      );

  // Promoted early by the Boss's cousin, so age stays the same.
  GameState junior(GameState s) =>
      s.copyWith(upgradeLevels: levelsFor(1), giftedRole: 0);
  GameState middle(GameState s) =>
      s.copyWith(upgradeLevels: levelsFor(2), giftedRole: 1);

  test('coffee helps less each time and runs out for the week', () {
    var s = game(energy: 10);
    s = engine.useBooster(s, 'coffee');
    expect(s.life.energy, 30 * p);
    expect(s.balance, const Money.dollars(4980));
    s = engine.useBooster(s, 'coffee');
    expect(s.life.energy, 42 * p);
    s = engine.useBooster(s, 'coffee');
    expect(s.life.energy, 48 * p);
    expect(engine.canUseBooster(s, 'coffee'), isFalse);
    expect(engine.boosterWaitMinutes(s, 'coffee'), 7 * day);
    final later = s.copyWith(elapsedMinutes: s.elapsedMinutes + 8 * day);
    expect(engine.canUseBooster(later, 'coffee'), isTrue);
  });

  test('coffee crashes energy refill unless you own the machine', () {
    final plain = game();
    final crashed = engine.useBooster(plain, 'coffee');
    // The couch's -10% and the crash's -25% add up.
    expect(engine.energyRefillPerDay(plain), 48 * p * 90 ~/ 100);
    expect(engine.energyRefillPerDay(crashed), 48 * p * 65 ~/ 100);
    final machine = junior(game())
        .copyWith(life: game().life.copyWith(upgrades: {coffeeMachineId}));
    expect(engine.boosterPrice(machine, 'coffee'), const Money.dollars(4));
    final smooth = engine.useBooster(machine, 'coffee');
    expect(smooth.life.effects, isEmpty);
  });

  test('sweets raise happiness less each time and cost a little health', () {
    var s = engine.useBooster(game(), 'sweets');
    expect(s.life.happiness, 60 * p + 3 * p ~/ 10);
    expect(s.life.health, 90 * p - 14 * p ~/ 100);
    s = engine.useBooster(s, 'sweets');
    expect(s.life.happiness, 60 * p + 45 * p ~/ 100);
  });

  test('a run costs energy and slows health decline for a month', () {
    final before = game();
    final s = engine.useBooster(before, 'run');
    expect(s.life.energy, 35 * p);
    expect(s.life.happiness, before.life.happiness);
    expect(engine.boosterHealthSlowerPercent(s), 15);
    final later = s.copyWith(elapsedMinutes: s.elapsedMinutes + 30 * day);
    expect(engine.boosterHealthSlowerPercent(later), 0);
  });

  test('runs are limited to 3 a month', () {
    var s = game(energy: 100);
    for (var i = 0; i < 3; i++) {
      s = engine.useBooster(s, 'run');
      s = s.copyWith(elapsedMinutes: s.elapsedMinutes + day);
    }
    expect(engine.canUseBooster(s, 'run'), isFalse);
    expect(engine.boosterWaitMinutes(s, 'run'), 27 * day);
  });

  test('health slowing from boosters is capped at 50%', () {
    final s = game().copyWith(
      life: game().life.copyWith(
        effects: const [
          TimedEffect(
            kind: TimedEffectKind.healthSlower,
            percent: 40,
            untilMinute: 99 * day,
          ),
          TimedEffect(
            kind: TimedEffectKind.healthSlower,
            percent: 25,
            untilMinute: 99 * day,
          ),
        ],
      ),
    );
    expect(engine.boosterHealthSlowerPercent(s), 50);
  });

  test('a nap blocks tapping and refills energy 5 times as fast', () {
    final s = engine.useBooster(game(energy: 0), 'nap');
    expect(engine.isNapping(s), isTrue);
    expect(
      engine.click(s.copyWith(life: s.life.copyWith(energy: 50 * p))),
      s.copyWith(life: s.life.copyWith(energy: 50 * p)),
    );
    // 2 an hour, 10% less on the couch, times 5.
    expect(engine.advance(s, 6 * 60).life.energy, 54 * p);
    final woke = engine.advance(s, 36 * 60);
    expect(engine.isNapping(woke), isFalse);
    expect(engine.canUseBooster(woke, 'nap'), isFalse);
  });

  test('the standing desk trades money for health and can be switched off', () {
    final owned = game().copyWith(
      life: game().life.copyWith(upgrades: {'standing_desk'}),
    );
    expect(
      engine.ratePerClick(owned).cents,
      engine.ratePerClick(game()).cents * 95 ~/ 100,
    );
    expect(engine.boosterHealthSlowerPercent(owned), 20);
    final off = engine.toggleUpgrade(owned, 'standing_desk');
    expect(engine.ratePerClick(off), engine.ratePerClick(game()));
    expect(engine.boosterHealthSlowerPercent(off), 0);
  });

  test('upgrades are bought once and some open later', () {
    final s = engine.useBooster(game(), 'mattress');
    expect(engine.ownsUpgrade(s, 'mattress'), isTrue);
    expect(engine.canUseBooster(s, 'mattress'), isFalse);
    expect(engine.isBoosterUnlocked(game(), 'cat'), isFalse);
    expect(engine.isBoosterUnlocked(junior(game()), 'cat'), isTrue);
    expect(engine.isBoosterUnlocked(junior(game()), 'home_gym'), isFalse);
    expect(engine.isBoosterUnlocked(middle(game()), 'home_gym'), isTrue);
  });

  test('a cat costs \$3 a day and the home gym makes gym sessions free', () {
    final cat = engine.useBooster(junior(game()), 'cat');
    expect(
      engine.regularSpendingPerDay(cat) -
          engine.regularSpendingPerDay(junior(game())),
      // $3 a day, plus 20% lifestyle creep at Junior.
      const Money.cents(360),
    );
    final gym = engine.useBooster(middle(game()), 'home_gym');
    expect(engine.boosterPrice(gym, 'gym'), Money.zero);
    expect(engine.boosterEnergyCost(gym, 'gym'), 15 * p);
  });

  test('an energy drink a week counts in where health is heading', () {
    final before = game();
    final after = engine.useBooster(before, 'energy_drink');
    final drink = engine.boosterById('energy_drink').healthCost;
    expect(
      engine.healthLossPerDay(after) - engine.healthLossPerDay(before),
      closeTo(drink / 7, 1),
    );
  });

  test('happiness drifts back toward 50', () {
    final high = game(happiness: 90).copyWith(
      life: game(happiness: 90).life.copyWith(
        dayStartWorthCents: 500000,
        choices: {
          'housing': 'shared_room',
          'food': 'cook',
          'holidays': 'camping',
        },
      ),
    );
    final next = engine.advance(high, day);
    expect(next.life.happiness < 90 * p, isTrue);
  });

  test('everything bought again and again costs more every time', () {
    const real = GameEngine(GameConfig());
    for (final b in real.config.boosters) {
      if (b.kind == BoosterKind.upgrade || b.price == Money.zero) continue;
      var last = Money.zero;
      for (var bought = 0; bought < 50; bought++) {
        final now = b.priceAfter(bought);
        expect(now, greaterThan(last), reason: '${b.id} after $bought');
        last = now;
      }
    }
    final rich = real.newGame().copyWith(balance: const Money.dollars(9999));
    final price = real.boosterPrice(rich, coffeeId);
    final after = real.useBooster(rich, coffeeId);
    expect(after.life.boosterBuys, {coffeeId: 1});
    expect(real.boosterPrice(after, coffeeId), greaterThan(price));
  });
}
