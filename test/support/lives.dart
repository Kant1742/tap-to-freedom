import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/life_event.dart';
import 'package:tap_to_freedom/domain/story_rules.dart';

import 'simulated_player.dart';

/// Plays a whole life by the real rules until [retireAt] and retires. The
/// player has a child if he can, and picks the answer [answer] says; null
/// means the first one there is money for.
GameState playLife({
  required int? Function(LifeEventSpec event) answer,
  int seed = 1,
  double tapsPerSecond = 5,
  int retireAt = 65,
  bool children = true,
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
    if (children &&
        engine.ageYears(player.state) >= 26 &&
        engine.canAskForChild(player.state)) {
      player.state = engine.askForChild(player.state);
    }
    final event = engine.pendingEvent(player.state);
    if (event == null) continue;
    final wanted = answer(event);
    player.state = engine.answerEvent(
      player.state,
      wanted != null && engine.canChoose(player.state, event.choices[wanted])
          ? wanted
          : event.choices.indexWhere((c) => engine.canChoose(player.state, c)),
    );
  }
  return player.state;
}

/// Work always comes first.
int? workFirst(LifeEventSpec event) => const {
  'argument': 1,
  'school_play': 1,
  'suitcase': 2,
  'quiet_sunday': 1,
  'mother': 2,
  'health_scare': 2,
  'burnout': 1,
  'child_job': 2,
  'wallet': 1,
}[event.id];
