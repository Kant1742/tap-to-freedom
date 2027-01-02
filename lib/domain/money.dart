import '../l10n/tr.dart';

/// An exact amount of in-game money, stored as a whole number of cents.
///
/// Money never uses floating point for storage, so balances stay exact no
/// matter how long the game runs. A Dart `int` holds up to about
/// 92 quadrillion dollars on mobile, far beyond any realistic balance.
///
/// Instances are immutable value objects: arithmetic returns a new [Money].
final class Money implements Comparable<Money> {
  /// Creates money from a whole number of cents.
  const Money.cents(this.cents);

  /// Creates money from whole dollars.
  const Money.dollars(int dollars) : cents = dollars * centsPerDollar;

  /// Zero money.
  static const Money zero = Money.cents(0);

  /// Number of cents in one dollar.
  static const int centsPerDollar = 100;

  /// The amount in cents. Negative values mean debt.
  final int cents;

  bool get isNegative => cents < 0;
  bool get isZero => cents == 0;

  Money operator +(Money other) => Money.cents(cents + other.cents);
  Money operator -(Money other) => Money.cents(cents - other.cents);
  Money operator -() => Money.cents(-cents);

  /// Multiplies by a whole number, for example a number of clicks.
  Money times(int count) => Money.cents(cents * count);

  /// Multiplies by a fractional factor, such as an interest rate or a share
  /// of a tick, rounding to the nearest cent (halves round away from zero).
  ///
  /// Use this only at the edges of a calculation: round once, then keep
  /// working in exact cents.
  Money scaledBy(num factor) {
    if (!factor.isFinite) {
      throw ArgumentError.value(factor, 'factor', 'must be finite');
    }
    return Money.cents((cents * factor).round());
  }

  bool operator <(Money other) => cents < other.cents;
  bool operator <=(Money other) => cents <= other.cents;
  bool operator >(Money other) => cents > other.cents;
  bool operator >=(Money other) => cents >= other.cents;

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  /// Full amount with thousands separators, for example `-$1,234.56`.
  String format() {
    final abs = cents.abs();
    final dollars = grouped(abs ~/ centsPerDollar);
    final rest = (abs % centsPerDollar).toString().padLeft(2, '0');
    final point = appLanguage == AppLanguage.russian ? ',' : '.';
    return '${isNegative ? '-' : ''}\$$dollars$point$rest';
  }

  /// Short amount for tight spaces, for example `$5K`, `$1.23M` or `-$950`.
  ///
  /// Amounts under \$1,000 show whole dollars, rounded down.
  String formatCompact() {
    final sign = isNegative ? '-' : '';
    final dollars = cents.abs() ~/ centsPerDollar;
    for (final (threshold, suffix) in _compactUnits) {
      if (dollars >= threshold) {
        // Truncate (not round) so $999,999 never shows as $1000.00K.
        final hundredths = dollars * 100 ~/ threshold;
        final whole = hundredths ~/ 100;
        var fraction = (hundredths % 100).toString().padLeft(2, '0');
        // Drop trailing zeros: $5K, $1.5M, $1.23B.
        fraction = fraction.replaceFirst(RegExp(r'0+$'), '');
        final russian = appLanguage == AppLanguage.russian;
        final decimals = fraction.isEmpty
            ? ''
            : '${russian ? ',' : '.'}$fraction';
        final unit = russian ? '\u00A0${_russianUnits[suffix]}' : suffix;
        return '$sign\$$whole$decimals$unit';
      }
    }
    return '$sign\$$dollars';
  }

  @override
  String toString() => format();

  static const List<(int, String)> _compactUnits = [
    (1000000000000, 'T'),
    (1000000000, 'B'),
    (1000000, 'M'),
    (1000, 'K'),
  ];

  static const Map<String, String> _russianUnits = {
    'T': 'трлн',
    'B': 'млрд',
    'M': 'млн',
    'K': 'тыс.',
  };
}
