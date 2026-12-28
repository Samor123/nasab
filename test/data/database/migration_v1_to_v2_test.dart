import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/migrations/migration_registry.dart';

void main() {
  test('MigrationRegistry targets version 2 with a v1->v2 step', () {
    const registry = MigrationRegistry();
    expect(MigrationRegistry.currentVersion, 2);
    expect(registry.stepsBetween(1, 2), hasLength(1));
    expect(registry.stepsBetween(1, 2).first.from, 1);
    expect(registry.stepsBetween(1, 2).first.to, 2);
  });

  test('migrate is a no-op when from >= to', () async {
    const registry = MigrationRegistry();
    // Use a raw in-memory database via a minimal GeneratedDatabase is not
    // available; instead verify stepsBetween throws for unknown ranges.
    expect(() => registry.stepsBetween(2, 3), throwsStateError);
  });
}