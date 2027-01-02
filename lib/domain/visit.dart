import 'money.dart';

/// One stretch of play, from opening the game until a long break.
final class Visit {
  const Visit({this.number = 0, this.earnedBefore});

  /// How many visits there were before this one, over all lives.
  final int number;

  /// Everything this life had earned when the visit began; null in saves
  /// from before visits were counted.
  final Money? earnedBefore;

  @override
  bool operator ==(Object other) =>
      other is Visit &&
      other.number == number &&
      other.earnedBefore == earnedBefore;

  @override
  int get hashCode => Object.hash(number, earnedBefore);
}
