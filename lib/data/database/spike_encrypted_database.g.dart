// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spike_encrypted_database.dart';

// ignore_for_file: type=lint
class $SpikeEntriesTable extends SpikeEntries
    with TableInfo<$SpikeEntriesTable, SpikeEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpikeEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spike_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpikeEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpikeEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpikeEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SpikeEntriesTable createAlias(String alias) {
    return $SpikeEntriesTable(attachedDatabase, alias);
  }
}

class SpikeEntry extends DataClass implements Insertable<SpikeEntry> {
  final int id;
  final String value;
  const SpikeEntry({required this.id, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['value'] = Variable<String>(value);
    return map;
  }

  SpikeEntriesCompanion toCompanion(bool nullToAbsent) {
    return SpikeEntriesCompanion(id: Value(id), value: Value(value));
  }

  factory SpikeEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpikeEntry(
      id: serializer.fromJson<int>(json['id']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'value': serializer.toJson<String>(value),
    };
  }

  SpikeEntry copyWith({int? id, String? value}) =>
      SpikeEntry(id: id ?? this.id, value: value ?? this.value);
  SpikeEntry copyWithCompanion(SpikeEntriesCompanion data) {
    return SpikeEntry(
      id: data.id.present ? data.id.value : this.id,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpikeEntry(')
          ..write('id: $id, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpikeEntry && other.id == this.id && other.value == this.value);
}

class SpikeEntriesCompanion extends UpdateCompanion<SpikeEntry> {
  final Value<int> id;
  final Value<String> value;
  const SpikeEntriesCompanion({
    this.id = const Value.absent(),
    this.value = const Value.absent(),
  });
  SpikeEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String value,
  }) : value = Value(value);
  static Insertable<SpikeEntry> custom({
    Expression<int>? id,
    Expression<String>? value,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (value != null) 'value': value,
    });
  }

  SpikeEntriesCompanion copyWith({Value<int>? id, Value<String>? value}) {
    return SpikeEntriesCompanion(id: id ?? this.id, value: value ?? this.value);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpikeEntriesCompanion(')
          ..write('id: $id, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }
}

abstract class _$SpikeEncryptedDatabase extends GeneratedDatabase {
  _$SpikeEncryptedDatabase(QueryExecutor e) : super(e);
  $SpikeEncryptedDatabaseManager get managers =>
      $SpikeEncryptedDatabaseManager(this);
  late final $SpikeEntriesTable spikeEntries = $SpikeEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [spikeEntries];
}

typedef $$SpikeEntriesTableCreateCompanionBuilder =
    SpikeEntriesCompanion Function({Value<int> id, required String value});
typedef $$SpikeEntriesTableUpdateCompanionBuilder =
    SpikeEntriesCompanion Function({Value<int> id, Value<String> value});

class $$SpikeEntriesTableFilterComposer
    extends Composer<_$SpikeEncryptedDatabase, $SpikeEntriesTable> {
  $$SpikeEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SpikeEntriesTableOrderingComposer
    extends Composer<_$SpikeEncryptedDatabase, $SpikeEntriesTable> {
  $$SpikeEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpikeEntriesTableAnnotationComposer
    extends Composer<_$SpikeEncryptedDatabase, $SpikeEntriesTable> {
  $$SpikeEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SpikeEntriesTableTableManager
    extends
        RootTableManager<
          _$SpikeEncryptedDatabase,
          $SpikeEntriesTable,
          SpikeEntry,
          $$SpikeEntriesTableFilterComposer,
          $$SpikeEntriesTableOrderingComposer,
          $$SpikeEntriesTableAnnotationComposer,
          $$SpikeEntriesTableCreateCompanionBuilder,
          $$SpikeEntriesTableUpdateCompanionBuilder,
          (
            SpikeEntry,
            BaseReferences<
              _$SpikeEncryptedDatabase,
              $SpikeEntriesTable,
              SpikeEntry
            >,
          ),
          SpikeEntry,
          PrefetchHooks Function()
        > {
  $$SpikeEntriesTableTableManager(
    _$SpikeEncryptedDatabase db,
    $SpikeEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpikeEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpikeEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpikeEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> value = const Value.absent(),
          }) => SpikeEntriesCompanion(id: id, value: value),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String value,
          }) => SpikeEntriesCompanion.insert(id: id, value: value),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpikeEntriesTable, SpikeEntry>(table),
                  BaseReferences<
                    _$SpikeEncryptedDatabase,
                    $SpikeEntriesTable,
                    SpikeEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SpikeEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$SpikeEncryptedDatabase,
      $SpikeEntriesTable,
      SpikeEntry,
      $$SpikeEntriesTableFilterComposer,
      $$SpikeEntriesTableOrderingComposer,
      $$SpikeEntriesTableAnnotationComposer,
      $$SpikeEntriesTableCreateCompanionBuilder,
      $$SpikeEntriesTableUpdateCompanionBuilder,
      (
        SpikeEntry,
        BaseReferences<
          _$SpikeEncryptedDatabase,
          $SpikeEntriesTable,
          SpikeEntry
        >,
      ),
      SpikeEntry,
      PrefetchHooks Function()
    >;

class $SpikeEncryptedDatabaseManager {
  final _$SpikeEncryptedDatabase _db;
  $SpikeEncryptedDatabaseManager(this._db);
  $$SpikeEntriesTableTableManager get spikeEntries =>
      $$SpikeEntriesTableTableManager(_db, _db.spikeEntries);
}
