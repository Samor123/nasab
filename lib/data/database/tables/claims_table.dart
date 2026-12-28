import 'package:drift/drift.dart';

/// One relation claim row scoped to a single tree.
class Claims extends Table {
  TextColumn get treeId => text()();

  TextColumn get id => text()();

  TextColumn get subjectId => text()();

  TextColumn get relativeId => text()();

  TextColumn get relation => text()();

  TextColumn get source => text()(); // userEntered / imported

  TextColumn get status =>
      text()(); // declared / verified / underReview / needsConfirmation

  @override
  Set<Column> get primaryKey => {treeId, id};
}
