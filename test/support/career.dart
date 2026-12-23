import 'dart:math';

import 'package:tap_to_freedom/domain/career.dart';
import 'package:tap_to_freedom/domain/game_state.dart';
import 'package:tap_to_freedom/domain/upgrade.dart';

import 'round_numbers.dart';

/// Upgrade levels that finish every role below [roleIndex]: each role's
/// own options, filled in order up to their caps.
Map<String, int> levelsFor(int roleIndex, [List<UpgradeSpec>? options]) {
  final upgrades = options ?? roundNumbers.upgrades;
  final levels = <String, int>{};
  for (var i = 0; i < roleIndex; i++) {
    var needed = careerLadder[i].levels ?? 0;
    for (final u in upgrades.where((u) => u.unlockRoleIndex == i)) {
      final take = min(needed, u.maxLevel ?? needed);
      if (take > 0) levels[u.id] = take;
      needed -= take;
    }
    if (needed > 0) throw StateError('Role $i cannot be finished.');
  }
  return levels;
}

/// [s] promoted to role [roleIndex], with the upgrades it needs.
GameState atRole(GameState s, int roleIndex) =>
    s.copyWith(upgradeLevels: {...s.upgradeLevels, ...levelsFor(roleIndex)});
