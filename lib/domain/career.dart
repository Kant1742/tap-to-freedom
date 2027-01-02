import '../l10n/tr.dart';

/// A step on the career ladder, such as Junior, with how many levels it has.
final class CareerRole {
  const CareerRole(this.name, this.levels);

  final String name;

  /// Number of levels in this role, or null for no limit (the last role).
  final int? levels;
}

/// Where the player is on the career ladder.
final class CareerPosition {
  const CareerPosition({
    required this.role,
    required this.level,
    required this.nextRole,
    required this.upgradesToNextRole,
  });

  final CareerRole role;

  /// Level within [role], starting at 1.
  final int level;

  /// The next role, or null at the top of the ladder.
  final CareerRole? nextRole;

  /// Upgrades still needed to reach [nextRole], or null at the top.
  final int? upgradesToNextRole;

  /// For example `Trainee-03` or `Executive-1132`.
  String get title => '${tr(role.name)}-${level.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is CareerPosition &&
      other.role.name == role.name &&
      other.level == level &&
      other.upgradesToNextRole == upgradesToNextRole;

  @override
  int get hashCode => Object.hash(role.name, level, upgradesToNextRole);
}

/// The career ladder: every upgrade bought moves the player up one level.
/// Prices alone set the pace: about 10 minutes of play to Junior, an hour
/// to Senior and 9 hours to Executive.
const List<CareerRole> careerLadder = [
  CareerRole('Trainee', 8),
  CareerRole('Junior', 15),
  CareerRole('Middle', 29),
  CareerRole('Senior', 30),
  CareerRole('Partner', 30),
  CareerRole('General Partner', 22),
  CareerRole('Executive', null),
];

/// Position of the role called [name] on the ladder, from 0 (Trainee).
int roleIndexOf(String name, [List<CareerRole> ladder = careerLadder]) =>
    ladder.indexWhere((r) => r.name == name);

/// The career position when [counted] holds, for each role from Trainee
/// up, the upgrades bought that count toward leaving it: only options
/// unlocked at a role move the player out of that role.
CareerPosition careerPositionForTiers(
  List<int> counted, [
  List<CareerRole> ladder = careerLadder,
]) {
  for (var i = 0; i < ladder.length; i++) {
    final role = ladder[i];
    final levels = role.levels;
    final count = i < counted.length ? counted[i] : 0;
    if (levels == null || count < levels) {
      final hasNext = levels != null && i + 1 < ladder.length;
      return CareerPosition(
        role: role,
        level: count + 1,
        nextRole: hasNext ? ladder[i + 1] : null,
        upgradesToNextRole: hasNext ? levels - count : null,
      );
    }
  }
  throw StateError('The career ladder must end with an unlimited role.');
}

/// The career position after [upgradesBought] upgrades in total, if every
/// upgrade counted. Used for ladders where all options count.
CareerPosition careerPositionFor(
  int upgradesBought, [
  List<CareerRole> ladder = careerLadder,
]) {
  var remaining = upgradesBought;
  for (var i = 0; i < ladder.length; i++) {
    final role = ladder[i];
    final levels = role.levels;
    if (levels == null || remaining < levels) {
      final hasNext = levels != null && i + 1 < ladder.length;
      return CareerPosition(
        role: role,
        level: remaining + 1,
        nextRole: hasNext ? ladder[i + 1] : null,
        upgradesToNextRole: hasNext ? levels - remaining : null,
      );
    }
    remaining -= levels;
  }
  throw StateError('The career ladder must end with an unlimited role.');
}
