import 'package:drift/drift.dart';

/// One directed parent link row scoped to a single tree.
class ParentLinks extends Table {
  TextColumn get treeId => text()();

  TextColumn get parentId => text()();

  TextColumn get childId => text()();

  TextColumn get role => text()(); // father / mother

  TextColumn get type => text()(); // biological / adoptive / foster

  TextColumn get status => text()(); // confirmed / provisional / underReview

  @override
  Set<Column> get primaryKey => {treeId, parentId, childId, role};
}
