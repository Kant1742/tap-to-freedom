import 'dart:convert';

import 'package:tap_to_freedom/data/save_codec.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_to_freedom/data/app_database.dart';
import 'package:tap_to_freedom/data/save_repository.dart';
import 'package:tap_to_freedom/domain/game_engine.dart';
import 'package:tap_to_freedom/domain/money.dart';

import '../support/round_numbers.dart';

void main() {
  late AppDatabase db;
  late SaveRepository repo;
  final now = DateTime.utc(2026, 12, 18, 12);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SaveRepository(db, clock: () => now);
  });
  tearDown(() => db.close());

  test('has nothing to load on first launch', () async {
    expect(await repo.load(), isNull);
  });

  test('loads what was saved, with the save time', () async {
    final state = const GameEngine(roundNumbers).newGame().copyWith(
      balance: const Money.dollars(77),
      upgradeLevels: {'course': 2},
    );
    await repo.save(state);

    final loaded = await repo.load();
    expect(loaded?.state, state);
    expect(loaded?.savedAt, now);
    expect(loaded?.oldRules, isFalse);
  });

  test('keeps the latest of several quick saves', () async {
    const engine = GameEngine(roundNumbers);
    final saves = <Future<void>>[];
    for (var i = 1; i <= 5; i++) {
      saves.add(
        repo.save(engine.newGame().copyWith(balance: Money.dollars(i))),
      );
    }
    await Future.wait(saves);

    expect((await repo.load())?.state.balance, const Money.dollars(5));
  });

  test('backs up an unreadable save and starts fresh', () async {
    await db.writeSlot(SaveRepository.mainSlot, 'not json', now);

    expect(await repo.load(), isNull);
    final backup = await db.readSlot(SaveRepository.corruptBackupSlot);
    expect(backup?.data, 'not json');
  });

  test('a life from older rules is marked and backed up', () async {
    final json = SaveCodec.encode(const GameEngine().newGame())..['v'] = 9;
    await db.writeSlot(SaveRepository.mainSlot, jsonEncode(json), now);

    expect((await repo.load())?.oldRules, isTrue);
    final backup = await db.readSlot(SaveRepository.oldRulesBackupSlot);
    expect(backup?.data, jsonEncode(json));
  });
}
