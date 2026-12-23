/// The raw numbers behind [GameRandom] where whole numbers have 64 bits:
/// on phones and in WebAssembly (xorshift64*).
int startState(int seed) => seed == 0 ? 0x9E3779B97F4A7C15 : seed;

/// The state after [state].
int nextState(int state) {
  var x = state;
  x ^= x >>> 12;
  x ^= x << 25;
  x ^= x >>> 27;
  return x;
}

/// A number in [0, 1) from the step to [state].
double fraction(int state) =>
    ((state * 0x2545F4914F6CDD1D) >>> 11) / 9007199254740992.0;
