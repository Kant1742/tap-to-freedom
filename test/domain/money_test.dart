import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/domain/money.dart';

void main() {
  group('Money arithmetic', () {
    test('adds and subtracts exactly', () {
      expect(
        const Money.cents(10) + const Money.cents(20),
        const Money.cents(30),
      );
      expect(
        const Money.dollars(5) - const Money.cents(1),
        const Money.cents(499),
      );
      expect(-const Money.cents(7), const Money.cents(-7));
    });

    test('stays exact where doubles would drift', () {
      var total = Money.zero;
      for (var i = 0; i < 1000000; i++) {
        total += const Money.cents(10);
      }
      expect(total, const Money.dollars(100000));
    });

    test('multiplies by a whole count', () {
      expect(const Money.cents(250).times(4), const Money.dollars(10));
    });

    test('scales by a factor and rounds halves away from zero', () {
      expect(const Money.dollars(100).scaledBy(0.035), const Money.cents(350));
      expect(const Money.cents(5).scaledBy(0.5), const Money.cents(3));
      expect(const Money.cents(-5).scaledBy(0.5), const Money.cents(-3));
      expect(const Money.cents(1).scaledBy(0.4), Money.zero);
    });

    test('rejects a non-finite factor', () {
      expect(
        () => const Money.cents(1).scaledBy(double.nan),
        throwsArgumentError,
      );
      expect(
        () => const Money.cents(1).scaledBy(double.infinity),
        throwsArgumentError,
      );
    });

    test('compares and reports sign', () {
      expect(const Money.cents(1) > Money.zero, isTrue);
      expect(const Money.cents(-1).isNegative, isTrue);
      expect(Money.zero.isZero, isTrue);
      final sorted = [const Money.cents(3), const Money.cents(-1), Money.zero]
        ..sort();
      expect(sorted, [const Money.cents(-1), Money.zero, const Money.cents(3)]);
    });

    test('is a value type', () {
      expect(const Money.cents(42), const Money.cents(42));
      expect(const Money.cents(42).hashCode, const Money.cents(42).hashCode);
      expect(const Money.cents(42), isNot(const Money.cents(43)));
    });
  });

  group('Money formatting', () {
    test('formats full amounts with separators', () {
      expect(Money.zero.format(), r'$0.00');
      expect(const Money.cents(5).format(), r'$0.05');
      expect(const Money.cents(123456).format(), r'$1,234.56');
      expect(const Money.cents(-100000000).format(), r'-$1,000,000.00');
    });

    test('formats compact amounts', () {
      expect(const Money.cents(95099).formatCompact(), r'$950');
      expect(const Money.dollars(1000).formatCompact(), r'$1K');
      expect(const Money.dollars(1500).formatCompact(), r'$1.5K');
      expect(const Money.dollars(999999).formatCompact(), r'$999.99K');
      expect(const Money.dollars(1234567).formatCompact(), r'$1.23M');
      expect(const Money.dollars(-2500000000).formatCompact(), r'-$2.5B');
      expect(const Money.dollars(7000000000000).formatCompact(), r'$7T');
    });
  });
}
