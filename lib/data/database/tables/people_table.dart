import 'package:drift/drift.dart';

/// One person row scoped to a single tree.
class People extends Table {
  TextColumn get treeId => text()();

  TextColumn get id => text()();

  TextColumn get displayName => text()();

  /// 'M' or 'F' or null when unknown. Never inferred from the name.
  TextColumn get sex => text().nullable()();

  TextColumn get lifeStatus => text().nullable()();

  IntColumn get birthYear => integer().nullable()();

  IntColumn get birthMonth => integer().nullable()();

  IntColumn get birthDay => integer().nullable()();

  TextColumn get birthCalendar => text().nullable()();

  TextColumn get birthRaw => text().nullable()();

  BoolColumn get birthIsApproximate =>
      boolean().withDefault(const Constant(false))();

  IntColumn get deathYear => integer().nullable()();

  IntColumn get deathMonth => integer().nullable()();

  IntColumn get deathDay => integer().nullable()();

  TextColumn get deathCalendar => text().nullable()();

  TextColumn get deathRaw => text().nullable()();

  BoolColumn get deathIsApproximate =>
      boolean().withDefault(const Constant(false))();

  TextColumn get birthPlace => text().nullable()();

  TextColumn get deathPlace => text().nullable()();

  TextColumn get occupation => text().nullable()();

  TextColumn get education => text().nullable()();

  TextColumn get residence => text().nullable()();

  TextColumn get bio => text().nullable()();

  TextColumn get notes => text().nullable()();

  TextColumn get photoRef => text().nullable()();

  @override
  Set<Column> get primaryKey => {treeId, id};
}
