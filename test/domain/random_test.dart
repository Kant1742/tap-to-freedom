import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/random.dart';
import 'package:tap_to_freedom/domain/random_bits_js.dart' as js;

void main() {
  test('continues the same way from its stored seed', () {
    final rng = GameRandom(42)..nextDouble();
    final again = GameRandom(rng.seed);
    expect(again.nextDouble(), rng.nextDouble());
  });

  test('the JavaScript numbers are the same on every platform', () {
    final state = js.nextState(js.startState(42));
    expect(state, 1831565855);
    expect(js.fraction(state), closeTo(0.6011037500526308, 1e-15));
  });

  test('the JavaScript numbers are spread evenly', () {
    var state = js.startState(7);
    final tenths = List.filled(10, 0);
    var pairs = 0;
    var last = 0.5;
    for (var i = 0; i < 20000; i++) {
      state = js.nextState(state);
      final x = js.fraction(state);
      expect(x, inInclusiveRange(0, 1 - 1e-16));
      tenths[(x * 10).floor()]++;
      if (x < 0.5 && last < 0.5) pairs++;
      last = x;
    }
    for (final count in tenths) {
      expect(count, closeTo(2000, 200));
    }
    expect(pairs, closeTo(5000, 300));
  });
}
