import 'package:drift/drift.dart';

/// One family tree aggregate row. The name is stored exactly as entered.
class Trees extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().nullable()();

  TextColumn get ownerId => text().nullable()();

  IntColumn get createdAt => integer()();

  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
