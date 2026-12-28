import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/game_config.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life.dart';
import 'package:tap_to_freedom/domain/place.dart';
import 'package:tap_to_freedom/domain/place_rules.dart';

void main() {
  const engine = GameEngine();
  const day = GameConfig.minutesPerDay;

  GameState at(int days, {String scenario = 'classic'}) =>
      engine.newGame(scenario: scenario).copyWith(elapsedMinutes: days * day);

  test('the choice comes after five minutes of play, once', () {
    const config = GameConfig();
    expect(config.placeDay * day ~/ config.gameMinutesPerTick, 5 * 60);
    expect(engine.canChoosePlace(at(74)), isFalse);
    final s = at(75);
    expect(engine.canChoosePlace(s), isTrue);
    final moved = engine.choosePlace(s, familyPlaceId);
    expect(engine.placeOf(moved)?.id, familyPlaceId);
    expect(engine.canChoosePlace(moved), isFalse);
    expect(
      () => engine.choosePlace(moved, cityPlaceId),
      throwsA(isA<GameRuleException>()),
    );
    expect(
      () => engine.choosePlace(s, 'moon'),
      throwsA(isA<GameRuleException>()),
    );
  });

  test('each place changes pay, costs and mood as it says', () {
    final s = at(200);
    for (final place in defaultPlaces) {
      final moved = engine.choosePlace(s, place.id);
      expect(
        engine.ratePerClick(moved).cents,
        engine.ratePerClick(s).cents * place.tapPercent ~/ 100,
      );
      expect(
        engine.regularSpendingPerDay(moved).cents /
            engine.regularSpendingPerDay(s).cents,
        closeTo(place.spendingPercent / 100, 0.01),
      );
      expect(
        engine.happinessBase(moved) - engine.happinessBase(s),
        place.happinessBase * lifePoint,
      );
      expect(place.effects, hasLength(greaterThan(1)));
    }
  });

  test('far from home nobody sleeps on their parents\' couch', () {
    final s = at(75);
    final couch = engine.lifeOptionById('couch');
    expect(engine.lifeOptionText(s, couch).$1, "Parents' couch");
    for (final place in defaultPlaces) {
      final (name, _) = engine.lifeOptionText(
        engine.choosePlace(s, place.id),
        couch,
      );
      expect(name, place.far ? "A friend's couch" : "Parents' couch");
    }
  });

  test('hard times decide where one can go', () {
    final war = at(100, scenario: 'war');
    expect(engine.canChoosePlace(war), isTrue);
    expect(engine.isPlaceBlocked(war, abroadPlaceId), isTrue);
    expect(
      () => engine.choosePlace(war, abroadPlaceId),
      throwsA(isA<GameRuleException>()),
    );
    // Nobody moves while they cannot leave the house.
    expect(engine.canChoosePlace(at(100, scenario: 'invaded')), isFalse);
    final lockdown = at(729, scenario: 'pandemic');
    expect(engine.canChoosePlace(lockdown), isFalse);
    expect(engine.canChoosePlace(engine.advance(lockdown, day)), isTrue);
  });
}
