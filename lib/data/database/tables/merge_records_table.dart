import 'package:drift/drift.dart';

/// Flat merge-record delta rows ordered per tree (schema v4, T04).
class MergeRecords extends Table {
  TextColumn get treeId => text()();

  IntColumn get seq => integer()();

  TextColumn get keptPersonId => text()();

  TextColumn get duplicatePersonId => text()();

  TextColumn get payload => text()();

  @override
  Set<Column> get primaryKey => {treeId, seq};
}
