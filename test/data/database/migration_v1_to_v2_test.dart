import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/migrations/migration_registry.dart';

void main() {
  test('MigrationRegistry targets version 4 with ordered steps', () {
    const registry = MigrationRegistry();
    expect(MigrationRegistry.currentVersion, 4);
    expect(registry.stepsBetween(1, 2), hasLength(1));
    expect(registry.stepsBetween(1, 2).first.from, 1);
    expect(registry.stepsBetween(1, 2).first.to, 2);
    expect(registry.stepsBetween(2, 3), hasLength(1));
    expect(registry.stepsBetween(2, 3).first.from, 2);
    expect(registry.stepsBetween(2, 3).first.to, 3);
    expect(registry.stepsBetween(3, 4), hasLength(1));
    expect(registry.stepsBetween(3, 4).first.from, 3);
    expect(registry.stepsBetween(3, 4).first.to, 4);
    expect(registry.stepsBetween(1, 4), hasLength(3));
  });

  test('stepsBetween throws for an unknown future version', () async {
    const registry = MigrationRegistry();
    expect(() => registry.stepsBetween(4, 5), throwsStateError);
  });
}
