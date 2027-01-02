import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';

import 'simulated_player.dart';

/// Plays a whole life by the real rules until [retireAt] and retires. The
/// player has this many [children] if he can, and picks the answer [answer] says; null
/// means the first one there is money for. Without the money for the answer
/// he wants, he takes the last one he can pay.
GameState playLife({
  required int? Function(LifeEventSpec event) answer,
  int seed = 1,
  double tapsPerSecond = 5,
  int retireAt = 65,
  int children = 1,
}) {
  final player = SimulatedPlayer(
    tapsPerSecond: tapsPerSecond,
    place: 'city',
    seed: seed,
  );
  final GameEngine engine = player.engine;
  while (!player.state.isOver) {
    player.playUntil((player.seconds + 1) / 3600);
    if (player.state.isOver) break;
    if (engine.ageYears(player.state) >= retireAt) {
      player.state = engine.retire(player.state);
      break;
    }
    if (player.state.story.children.length < children &&
        engine.ageYears(player.state) >= 26 &&
        engine.canAskForChild(player.state)) {
      player.state = engine.askForChild(player.state);
    }
    final event = engine.pendingEvent(player.state);
    if (event == null) continue;
    final wanted = answer(event);
    bool possible(EventChoice c) => engine.canChoose(player.state, c);
    player.state = engine.answerEvent(
      player.state,
      wanted == null
          ? event.choices.indexWhere(possible)
          : possible(event.choices[wanted])
          ? wanted
          : event.choices.lastIndexWhere(possible),
    );
  }
  return player.state;
}

/// Work always comes first.
int? workFirst(LifeEventSpec event) => const {
  'argument': 1,
  'school_play': 0,
  'suitcase': 2,
  'quiet_sunday': 1,
  'mother': 2,
  'health_scare': 2,
  'burnout': 1,
  'child_job': 2,
  'wallet': 1,
  'dog_bite': 0,
  'hospital_call': 0,
  'move_away': 0,
  'boarding_school': 0,
  'cover_story': 0,
  'open_diary': 0,
  'police_call': 0,
  'art_school': 0,
  'wrong_love': 0,
  'slammed_door': 0,
  'did_it_for_you': 1,
}[event.id];

/// The child always comes first.
int? familyFirst(LifeEventSpec event) => const {
  'school_play': 1,
  'dog_bite': 1,
  'hospital_call': 1,
  'move_away': 1,
  'boarding_school': 1,
  'cover_story': 1,
  'open_diary': 1,
  'police_call': 2,
  'art_school': 1,
  'wrong_love': 1,
  'slammed_door': 1,
}[event.id];
