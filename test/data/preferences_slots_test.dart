import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tap_to_freedom/data/preferences_slots.dart';
import 'package:tap_to_freedom/data/save_repository.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('a game saved in the browser loads again', () async {
    final now = DateTime.utc(2026, 12, 23);
    final repo = SaveRepository(PreferencesSlots(), clock: () => now);
    expect(await repo.load(), isNull);

    final state = const GameEngine().newGame(seed: 3);
    await repo.save(state);

    final loaded = await SaveRepository(PreferencesSlots()).load();
    expect(loaded!.state, state);
    expect(loaded.savedAt, now);
  });

  test('an unreadable save is kept in the backup slot', () async {
    final slots = PreferencesSlots();
    await slots.writeSlot(SaveRepository.mainSlot, 'broken', DateTime(2026));
    expect(await SaveRepository(slots).load(), isNull);
    final backup = await slots.readSlot(SaveRepository.corruptBackupSlot);
    expect(backup!.data, 'broken');
  });
}
