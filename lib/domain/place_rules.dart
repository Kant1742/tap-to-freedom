import '../l10n/tr.dart';
import 'game_config.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'life.dart';
import 'place.dart';
import 'scenario_rules.dart';

/// The rules of where to live.
extension PlaceRules on GameEngine {
  /// Where the player lives, or null before they choose.
  PlaceSpec? placeOf(GameState s) {
    final id = s.story.place;
    if (id == null) return null;
    return config.places.where((p) => p.id == id).firstOrNull;
  }

  /// Whether it is time to choose where to live. Whoever cannot leave the
  /// house chooses once they can.
  bool canChoosePlace(GameState s) =>
      !s.isOver &&
      s.story.scenario != null &&
      placeOf(s) == null &&
      s.elapsedMinutes >= config.placeDay * GameConfig.minutesPerDay &&
      config.places.any((p) => !isPlaceBlocked(s, p.id));

  /// Whether hard times make moving to place [id] impossible.
  bool isPlaceBlocked(GameState s, String id) =>
      conditionsOf(s).blockedPlaces.contains(id);

  /// What life option [o] is called where the player lives, and its
  /// description.
  (String, String) lifeOptionText(GameState s, LifeOptionSpec o) {
    final far = placeOf(s)?.far ?? false;
    final (name, description) =
        (far ? o.farFromFamily : null) ?? (o.name, o.description);
    return (tr(name), tr(description));
  }

  GameState choosePlace(GameState s, String id) {
    if (!canChoosePlace(s) ||
        isPlaceBlocked(s, id) ||
        !config.places.any((p) => p.id == id)) {
      throw const GameRuleException('You cannot move there.');
    }
    return s.copyWith(story: s.story.copyWith(place: id));
  }
}
