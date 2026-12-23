import '../domain/game_state.dart';

/// Somewhere the running game can be saved. Implemented by the data layer's
/// `SaveRepository`; tests use an in-memory fake.
abstract interface class GameStore {
  Future<void> save(GameState state);
}
