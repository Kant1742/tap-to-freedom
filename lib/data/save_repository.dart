import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../application/game_store.dart';
import '../domain/game_state.dart';
import 'save_codec.dart';
import 'slot_storage.dart';

/// A loaded save: the game, when it was written (real time), and whether it
/// was played under older rules, so that a new life has to start.
typedef LoadedGame = ({GameState state, DateTime savedAt, bool oldRules});

/// Reads and writes the player's game.
class SaveRepository implements GameStore {
  SaveRepository(this._slots, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final SlotStorage _slots;
  final DateTime Function() _clock;

  /// The slot used for the current game. More slots come with scenarios.
  static const int mainSlot = 0;

  /// Where an unreadable save is moved, so it is never silently lost.
  static const int corruptBackupSlot = -1;

  /// Where a life from older rules is kept once a new one replaces it.
  static const int oldRulesBackupSlot = -2;

  Future<void> _pending = Future.value();

  /// Loads the main save, or returns null when there is none.
  ///
  /// An unreadable save is copied to a backup slot and null is returned,
  /// so the player can start a new game instead of being stuck.
  Future<LoadedGame?> load() async {
    final row = await _slots.readSlot(mainSlot);
    if (row == null) return null;
    try {
      final json = jsonDecode(row.data);
      if (json is! Map<String, Object?>) {
        throw const FormatException('Save is not a JSON object.');
      }
      final state = SaveCodec.decode(json);
      final oldRules = SaveCodec.isFromOldRules(json);
      if (oldRules) {
        await _slots.writeSlot(oldRulesBackupSlot, row.data, _clock());
      }
      return (
        state: state,
        oldRules: oldRules,
        savedAt: DateTime.fromMillisecondsSinceEpoch(
          row.savedAtMs,
          isUtc: true,
        ),
      );
    } on FormatException catch (e) {
      debugPrint('Could not read save, backing it up: $e');
      await _slots.writeSlot(corruptBackupSlot, row.data, _clock());
      return null;
    }
  }

  /// Saves [state]. Writes run one at a time in the order requested.
  @override
  Future<void> save(GameState state) {
    final data = jsonEncode(SaveCodec.encode(state));
    final savedAt = _clock();
    return _pending = _pending
        .catchError((Object _) {})
        .then((_) => _slots.writeSlot(mainSlot, data, savedAt));
  }
}
