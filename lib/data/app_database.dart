import 'package:drift/drift.dart';

import 'slot_storage.dart';

part 'app_database.g.dart';

/// One row per save slot. The game state itself is a versioned JSON document
/// (see `SaveCodec`), so most game changes need no database migration.
class SaveSlots extends Table {
  IntColumn get slot => integer()();
  TextColumn get data => text()();
  IntColumn get savedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {slot};
}

@DriftDatabase(tables: [SaveSlots])
class AppDatabase extends _$AppDatabase implements SlotStorage {
  AppDatabase(super.executor);

  /// Bump when tables change, and add the step to [migration].
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (m) => m.createAll());

  @override
  Future<StoredSlot?> readSlot(int slot) async {
    final query = select(saveSlots)..where((s) => s.slot.equals(slot));
    final row = await query.getSingleOrNull();
    return row == null ? null : (data: row.data, savedAtMs: row.savedAtMs);
  }

  @override
  Future<void> writeSlot(int slot, String data, DateTime savedAt) =>
      into(saveSlots).insertOnConflictUpdate(
        SaveSlotsCompanion.insert(
          slot: Value(slot),
          data: data,
          savedAtMs: savedAt.millisecondsSinceEpoch,
        ),
      );
}
