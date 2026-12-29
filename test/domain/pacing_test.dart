// The ranges are tuned for the app's random numbers. The JavaScript build
// has its own, so a player there gets other luck and slightly other times.
@TestOn('!js')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/place.dart';

import '../support/simulated_player.dart';

/// Guards the pace of the real game: how long, in real minutes of play,
/// things take. Tune with `dart run tool/balance_sim.dart`.
void main() {
  test('a normal player is promoted quickly at first, then less often', () {
    final p = SimulatedPlayer()..playUntil(2.5);
    expect(p.firstTime('Junior'), inInclusiveRange(3, 10));
    expect(p.firstTime('Middle'), inInclusiveRange(9, 20));
    expect(p.firstTime('Senior'), inInclusiveRange(45, 75));
    expect(p.firstTime('Partner'), inInclusiveRange(95, 135));
    expect(p.debtAt, isNull);
  });

  test('the first half hour brings something new every few minutes', () {
    for (final place in defaultPlaces) {
      final p = SimulatedPlayer(place: place.id)..playUntil(0.5);
      var last = 0.0;
      for (final f in p.firsts) {
        expect(f.minute - last, lessThan(5), reason: '${place.id} ${f.what}');
        last = f.minute;
      }
    }
  });

  test('Skills and Passive open after about nine minutes', () {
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
      20 * 60 * p.engine.config.gameMinutesPerTick,
    );
    expect(later.story.flags, contains(prisonFlag));
  });

  test('the middle of the game keeps bringing new things', () {
    final p = SimulatedPlayer()..playUntil(9);
    expect(p.firstTime('General Partner'), inInclusiveRange(200, 280));
    expect(p.firstTime('Executive'), inInclusiveRange(400, 520));
    expect(p.debtAt, isNull);
    // From hour one to nine, never much more than an hour without a first.
    // Around hour six it depends on luck: which life events come up.
    final times = [
      60.0,
      ...p.firsts.map((f) => f.minute).where((m) => m > 60),
      540.0,
    ];
    for (var i = 1; i < times.length; i++) {
      expect(times[i] - times[i - 1], lessThan(90));
    }
  });
}
