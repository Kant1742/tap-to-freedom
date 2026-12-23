/// The raw numbers behind `GameRandom` for browsers without WebAssembly
/// support, where JavaScript keeps only 53 exact bits (mulberry32). Every
/// step here stays below that, so results are the same everywhere.
int startState(int seed) => seed & _mask;

/// The state after [state].
int nextState(int state) => (state + 0x6D2B79F5) & _mask;

/// A number in [0, 1) from the step to [state].
double fraction(int state) {
  final high = _mix(state) >>> 5;
  final low = _mix(state ^ 0x5BD1E995) >>> 6;
  return (high * 67108864 + low) / 9007199254740992.0;
}

const int _mask = 0xFFFFFFFF;

int _mix(int state) {
  var t = _multiply(state ^ (state >>> 15), state | 1);
  t ^= (t + _multiply(t ^ (t >>> 7), t | 61)) & _mask;
  return (t ^ (t >>> 14)) & _mask;
}

/// The lowest 32 bits of [a] * [b], without passing 53 bits on the way.
int _multiply(int a, int b) {
  final high = ((a >>> 16) * b) & 0xFFFF;
  return ((a & 0xFFFF) * b + high * 65536) & _mask;
}
