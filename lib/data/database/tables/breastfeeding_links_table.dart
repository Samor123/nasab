import 'package:drift/drift.dart';

/// One breastfeeding (rada'a) link row scoped to a single tree.
class BreastfeedingLinks extends Table {
  TextColumn get treeId => text()();

  TextColumn get childId => text()();

  TextColumn get wetNurseId => text()();

  @override
  Set<Column> get primaryKey => {treeId, childId, wetNurseId};
}
