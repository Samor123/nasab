import 'package:drift/drift.dart';

/// One union record row scoped to a single tree.
class Unions extends Table {
  TextColumn get treeId => text()();

  TextColumn get id => text()();

  TextColumn get personAId => text()();

  TextColumn get personBId => text()();

  TextColumn get state => text()(); // contracted / current / revocablyDivorced / irrevocablyDivorced / waitingPeriod / widowed / unknown

  TextColumn get consummation =>
      text().withDefault(const Constant('unknown'))();

  TextColumn get acknowledgedClaimIds =>
      text().withDefault(const Constant('[]'))();

  IntColumn get startYear => integer().nullable()();

  IntColumn get startMonth => integer().nullable()();

  IntColumn get startDay => integer().nullable()();

  TextColumn get startCalendar => text().nullable()();

  TextColumn get startRaw => text().nullable()();

  IntColumn get endYear => integer().nullable()();

  IntColumn get endMonth => integer().nullable()();

  IntColumn get endDay => integer().nullable()();

  TextColumn get endCalendar => text().nullable()();

  TextColumn get endRaw => text().nullable()();

  @override
  Set<Column> get primaryKey => {treeId, id};
}
