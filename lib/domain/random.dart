import 'dart:math';

// JavaScript has dart:html but no exact 64-bit numbers; phones and
// WebAssembly are the other way round.
import 'random_bits.dart' if (dart.library.html) 'random_bits_js.dart';

/// A small, seeded random number generator. The game keeps
/// its seed in the saved state, so market moves are reproducible in tests
/// and continue the same way after loading.
final class GameRandom {
  GameRandom(int seed) : _state = startState(seed);

  int _state;

  /// The seed to store to continue from here.
  int get seed => _state;

  /// A number in [0, 1).
  double nextDouble() => fraction(_state = nextState(_state));

  /// A number in [low, high).
  double between(double low, double high) => low + (high - low) * nextDouble();

  /// True with probability [p].
  bool chance(double p) => nextDouble() < p;

  /// A normally distributed number with mean 0 and spread 1.
  double nextGaussian() {
    var u = nextDouble();
    while (u <= 1e-12) {
      u = nextDouble();
    }
    final v = nextDouble();
    return sqrt(-2 * log(u)) * cos(2 * pi * v);
  }
}
