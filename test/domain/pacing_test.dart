// The ranges are tuned for the app's random numbers. The JavaScript build
// has its own, so a player there gets other luck and slightly other times.
@TestOn('!js')
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/place.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';

import '../support/simulated_player.dart';

/// Guards the pace of the real game: how long, in real minutes of play,
/// things take. Tune with `dart run tool/balance_sim.dart`.
void main() {
  test('a normal player is promoted quickly at first, then less often', () {
    final p = SimulatedPlayer()..playUntil(2.5);
    expect(p.firstTime('Junior'), inInclusiveRange(3, 10));
    expect(p.firstTime('Middle'), inInclusiveRange(9, 20));
    expect(p.firstTime('Senior'), inInclusiveRange(43, 75));
    expect(p.firstTime('Partner'), inInclusiveRange(95, 135));
    expect(p.debtAt, isNull);
  });

  test('the first half hour brings something new every few minutes', () {
    for (final place in defaultPlaces) {
      // One life can be unlucky, so several have to be good on average.
      var total = 0.0;
      for (var seed = 1; seed <= 6; seed++) {
        final p = SimulatedPlayer(place: place.id, seed: seed)..playUntil(0.5);
        var last = 0.0;
        var longest = 0.0;
        for (final f in p.firsts) {
          longest = max(longest, f.minute - last);
          last = f.minute;
        }
        expect(longest, lessThan(8), reason: '${place.id}, seed $seed');
        total += longest;
      }
      expect(total / 6, lessThan(4.5), reason: place.id);
    }
  });

  test('Money and Skills open after about nine minutes', () {
    // For someone who does everything: gigs, upgrades, coffee and rest.
    for (final place in defaultPlaces) {
      for (final (taps, menu) in [(3.0, 2.0), (4.0, 2.0), (4.0, 3.0)]) {
        final p = SimulatedPlayer(
          place: place.id,
          tapsPerSecond: taps,
          menuSeconds: menu,
        )..playUntil(0.3);
        expect(
          p.firstTime('money tabs'),
          inInclusiveRange(7.5, 10.5),
          reason: '${place.id}, $taps taps a second',
        );
      }
    }
  });

  test('a slow player who buys upgrades stays out of debt', () {
    final p = SimulatedPlayer(tapsPerSecond: 0.7)..playUntil(1.5);
    expect(p.firstTime('Junior'), lessThan(20));
    expect(p.debtAt, isNull);
  });

  test('a player who never buys anything is safe at first, then loses', () {
    final p = SimulatedPlayer(buys: false)..playUntil(1.5);
    expect(p.debtAt, inInclusiveRange(12, 60));
    expect(p.state.story.flags, contains(prisonFlag));
  });

  test('someone who stops working ends up in prison', () {
    final p = SimulatedPlayer(tapsPerSecond: 4, menuSeconds: 2)..playUntil(0.5);
    final later = p.engine.advance(
      p.state,
      // Selling the first small businesses pays the debts for a while.
      40 * 60 * p.engine.config.gameMinutesPerTick,
    );
    expect(later.story.flags, contains(prisonFlag));
  });

  test('the middle of the game keeps bringing new things', () {
    final p = SimulatedPlayer()..playUntil(9);
    expect(p.firstTime('General Partner'), inInclusiveRange(200, 280));
    // The last promotion moves by half an hour with the luck of a life, so
    // this is the average of four.
    final executive = [
      p,
      for (var seed = 2; seed <= 4; seed++)
        SimulatedPlayer(seed: seed)..playUntil(9.5),
    ].map((p) => p.firstTime('Executive')!).reduce((a, b) => a + b);
    expect(executive / 4, inInclusiveRange(400, 520));
    expect(p.debtAt, isNull);
    // From hour one to nine, never an hour without a first.
    final times = [
      60.0,
      ...p.firsts.map((f) => f.minute).where((m) => m > 60),
      540.0,
    ];
    for (var i = 1; i < times.length; i++) {
      expect(times[i] - times[i - 1], lessThan(60));
    }
  });

  // Whole lives of people who really play: they tap, and use the menus.
  for (final (taps, seed) in [(2.0, 1), (3.0, 1), (4.0, 2)]) {
    test('8 hours are a full life at $taps taps a second', () {
      final p = SimulatedPlayer(tapsPerSecond: taps, menuSeconds: 2, seed: seed)
        ..playUntil(8);
      expect(p.state.isOver, isFalse);
      expect(p.engine.ageYears(p.state), 67);
      expect(p.engine.canRetire(p.state), isTrue);
      expect(p.firstTime('Executive'), inInclusiveRange(200, 380));
      // Something new comes up all the way to the end.
      final times = [
        60.0,
        ...p.firsts.map((f) => f.minute).where((m) => m > 60),
        480.0,
      ];
      for (var i = 1; i < times.length; i++) {
        expect(times[i] - times[i - 1], lessThan(46), reason: '${times[i]}');
      }
    });
  }

  test('financial freedom comes in the late thirties', () {
    final p = SimulatedPlayer(tapsPerSecond: 3, menuSeconds: 2);
    while (!p.engine.isFree(p.state) && p.minute < 240) {
      p.playUntil((p.minute + 1) / 60);
    }
    expect(p.minute, inInclusiveRange(100, 170));
    expect(p.engine.ageYears(p.state), inInclusiveRange(33, 40));
  });

  test('freedom takes the Money tab, and comes much sooner with Skills', () {
    double? free({bool learns = true, bool investsMoney = true}) =>
        (SimulatedPlayer(
          tapsPerSecond: 3,
          menuSeconds: 2,
          learns: learns,
          investsMoney: investsMoney,
        )..playUntil(3)).freeAt;
    expect(free(), lessThan(170));
    expect(free(learns: false), isNull);
    expect(free(investsMoney: false), isNull);
  });
}
