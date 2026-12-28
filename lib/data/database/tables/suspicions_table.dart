import 'package:drift/drift.dart';

/// One duplicate suspicion row scoped to a single tree.
class DuplicateSuspicions extends Table {
  TextColumn get treeId => text()();

  TextColumn get id => text()();

  TextColumn get firstPersonId => text()();

  TextColumn get secondPersonId => text()();

  TextColumn get source => text()();

  @override
  Set<Column> get primaryKey => {treeId, id};
}
