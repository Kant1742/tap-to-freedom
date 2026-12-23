// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SaveSlotsTable extends SaveSlots
    with TableInfo<$SaveSlotsTable, SaveSlot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SaveSlotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slotMeta = const VerificationMeta('slot');
  @override
  late final GeneratedColumn<int> slot = GeneratedColumn<int>(
    'slot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMsMeta = const VerificationMeta(
    'savedAtMs',
  );
  @override
  late final GeneratedColumn<int> savedAtMs = GeneratedColumn<int>(
    'saved_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [slot, data, savedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'save_slots';
  @override
  VerificationContext validateIntegrity(
    Insertable<SaveSlot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slot')) {
      context.handle(
        _slotMeta,
        slot.isAcceptableOrUnknown(data['slot']!, _slotMeta),
      );
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('saved_at_ms')) {
      context.handle(
        _savedAtMsMeta,
        savedAtMs.isAcceptableOrUnknown(data['saved_at_ms']!, _savedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slot};
  @override
  SaveSlot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SaveSlot(
      slot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      )!,
      savedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}saved_at_ms'],
      )!,
    );
  }

  @override
  $SaveSlotsTable createAlias(String alias) {
    return $SaveSlotsTable(attachedDatabase, alias);
  }
}

class SaveSlot extends DataClass implements Insertable<SaveSlot> {
  final int slot;
  final String data;
  final int savedAtMs;
  const SaveSlot({
    required this.slot,
    required this.data,
    required this.savedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slot'] = Variable<int>(slot);
    map['data'] = Variable<String>(data);
    map['saved_at_ms'] = Variable<int>(savedAtMs);
    return map;
  }

  SaveSlotsCompanion toCompanion(bool nullToAbsent) {
    return SaveSlotsCompanion(
      slot: Value(slot),
      data: Value(data),
      savedAtMs: Value(savedAtMs),
    );
  }

  factory SaveSlot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SaveSlot(
      slot: serializer.fromJson<int>(json['slot']),
      data: serializer.fromJson<String>(json['data']),
      savedAtMs: serializer.fromJson<int>(json['savedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slot': serializer.toJson<int>(slot),
      'data': serializer.toJson<String>(data),
      'savedAtMs': serializer.toJson<int>(savedAtMs),
    };
  }

  SaveSlot copyWith({int? slot, String? data, int? savedAtMs}) => SaveSlot(
    slot: slot ?? this.slot,
    data: data ?? this.data,
    savedAtMs: savedAtMs ?? this.savedAtMs,
  );
  SaveSlot copyWithCompanion(SaveSlotsCompanion data) {
    return SaveSlot(
      slot: data.slot.present ? data.slot.value : this.slot,
      data: data.data.present ? data.data.value : this.data,
      savedAtMs: data.savedAtMs.present ? data.savedAtMs.value : this.savedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SaveSlot(')
          ..write('slot: $slot, ')
          ..write('data: $data, ')
          ..write('savedAtMs: $savedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(slot, data, savedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SaveSlot &&
          other.slot == this.slot &&
          other.data == this.data &&
          other.savedAtMs == this.savedAtMs);
}

class SaveSlotsCompanion extends UpdateCompanion<SaveSlot> {
  final Value<int> slot;
  final Value<String> data;
  final Value<int> savedAtMs;
  const SaveSlotsCompanion({
    this.slot = const Value.absent(),
    this.data = const Value.absent(),
    this.savedAtMs = const Value.absent(),
  });
  SaveSlotsCompanion.insert({
    this.slot = const Value.absent(),
    required String data,
    required int savedAtMs,
  }) : data = Value(data),
       savedAtMs = Value(savedAtMs);
  static Insertable<SaveSlot> custom({
    Expression<int>? slot,
    Expression<String>? data,
    Expression<int>? savedAtMs,
  }) {
    return RawValuesInsertable({
      if (slot != null) 'slot': slot,
      if (data != null) 'data': data,
      if (savedAtMs != null) 'saved_at_ms': savedAtMs,
    });
  }

  SaveSlotsCompanion copyWith({
    Value<int>? slot,
    Value<String>? data,
    Value<int>? savedAtMs,
  }) {
    return SaveSlotsCompanion(
      slot: slot ?? this.slot,
      data: data ?? this.data,
      savedAtMs: savedAtMs ?? this.savedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slot.present) {
      map['slot'] = Variable<int>(slot.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (savedAtMs.present) {
      map['saved_at_ms'] = Variable<int>(savedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SaveSlotsCompanion(')
          ..write('slot: $slot, ')
          ..write('data: $data, ')
          ..write('savedAtMs: $savedAtMs')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SaveSlotsTable saveSlots = $SaveSlotsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [saveSlots];
}

typedef $$SaveSlotsTableCreateCompanionBuilder = SaveSlotsCompanion Function({
  Value<int> slot,
  required String data,
  required int savedAtMs,
});
typedef $$SaveSlotsTableUpdateCompanionBuilder = SaveSlotsCompanion Function({
  Value<int> slot,
  Value<String> data,
  Value<int> savedAtMs,
});

class $$SaveSlotsTableFilterComposer
    extends Composer<_$AppDatabase, $SaveSlotsTable> {
  $$SaveSlotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get savedAtMs => $composableBuilder(
    column: $table.savedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SaveSlotsTableOrderingComposer
    extends Composer<_$AppDatabase, $SaveSlotsTable> {
  $$SaveSlotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedAtMs => $composableBuilder(
    column: $table.savedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SaveSlotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SaveSlotsTable> {
  $$SaveSlotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get slot =>
      $composableBuilder(column: $table.slot, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<int> get savedAtMs =>
      $composableBuilder(column: $table.savedAtMs, builder: (column) => column);
}

class $$SaveSlotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SaveSlotsTable,
          SaveSlot,
          $$SaveSlotsTableFilterComposer,
          $$SaveSlotsTableOrderingComposer,
          $$SaveSlotsTableAnnotationComposer,
          $$SaveSlotsTableCreateCompanionBuilder,
          $$SaveSlotsTableUpdateCompanionBuilder,
          (SaveSlot, BaseReferences<_$AppDatabase, $SaveSlotsTable, SaveSlot>),
          SaveSlot,
          PrefetchHooks Function()
        > {
  $$SaveSlotsTableTableManager(_$AppDatabase db, $SaveSlotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SaveSlotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SaveSlotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SaveSlotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> slot = const Value.absent(),
                Value<String> data = const Value.absent(),
                Value<int> savedAtMs = const Value.absent(),
              }) => SaveSlotsCompanion(
                slot: slot,
                data: data,
                savedAtMs: savedAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> slot = const Value.absent(),
                required String data,
                required int savedAtMs,
              }) => SaveSlotsCompanion.insert(
                slot: slot,
                data: data,
                savedAtMs: savedAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SaveSlotsTable, SaveSlot>(table),
                  BaseReferences<_$AppDatabase, $SaveSlotsTable, SaveSlot>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SaveSlotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SaveSlotsTable,
      SaveSlot,
      $$SaveSlotsTableFilterComposer,
      $$SaveSlotsTableOrderingComposer,
      $$SaveSlotsTableAnnotationComposer,
      $$SaveSlotsTableCreateCompanionBuilder,
      $$SaveSlotsTableUpdateCompanionBuilder,
      (SaveSlot, BaseReferences<_$AppDatabase, $SaveSlotsTable, SaveSlot>),
      SaveSlot,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SaveSlotsTableTableManager get saveSlots =>
      $$SaveSlotsTableTableManager(_db, _db.saveSlots);
}
