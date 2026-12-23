import 'dart:math';

/// A small, seeded random number generator (xorshift64*). The game keeps
/// its seed in the saved state, so market moves are reproducible in tests
/// and continue the same way after loading.
final class GameRandom {
  GameRandom(int seed) : _state = seed == 0 ? 0x9E3779B97F4A7C15 : seed;

  int _state;

  /// The seed to store to continue from here.
  int get seed => _state;

  int _next() {
    var x = _state;
    x ^= x >>> 12;
    x ^= x << 25;
    x ^= x >>> 27;
    _state = x;
    return x * 0x2545F4914F6CDD1D;
  }

  /// A number in [0, 1).
  double nextDouble() => (_next() >>> 11) / 9007199254740992.0;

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
