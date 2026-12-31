import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart';
import 'package:nasab/data/repositories/local_family_repository.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nasab_repo_');
  });

  tearDown(() async {
    for (int i = 0; i < 5; i++) {
      try {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
        break;
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
    }
  });

  test('save and load a tree round-trips identity and people', () async {
    final db = await openAppDatabase(
      fileName: 't.db',
      passphrase: 'k',
      directory: tempDir,
    );
    final repo = LocalFamilyRepository(db);
    final tree = FamilyTree.create(id: FamilyTreeId('tree-1'), name: 'Test');
    final withPerson = tree.tryAddPerson(
      Person(id: PersonId('p1'), displayName: 'أحمد'),
    );
    expect(withPerson, isA<FamilyTreeChanged>());
    final saved = (withPerson as FamilyTreeChanged).tree;
    await repo.saveTree(saved);

    final loaded = await repo.loadTree(FamilyTreeId('tree-1'));
    expect(loaded, isNotNull);
    expect(loaded!.id.value, 'tree-1');
    expect(loaded.name, 'Test');
    expect(loaded.people, hasLength(1));
    expect(loaded.people.first.displayName, 'أحمد');
    await db.close();
  });

  test('two trees with the same person id stay isolated', () async {
    final db = await openAppDatabase(
      fileName: 't.db',
      passphrase: 'k',
      directory: tempDir,
    );
    final repo = LocalFamilyRepository(db);

    final t1 = FamilyTree.create(id: FamilyTreeId('tree-1'), name: 'A');
    final t1p = (t1.tryAddPerson(
      Person(id: PersonId('p1'), displayName: 'X'),
    ) as FamilyTreeChanged).tree;
    await repo.saveTree(t1p);

    final t2 = FamilyTree.create(id: FamilyTreeId('tree-2'), name: 'B');
    final t2p = (t2.tryAddPerson(
      Person(id: PersonId('p1'), displayName: 'Y'),
    ) as FamilyTreeChanged).tree;
    await repo.saveTree(t2p);

    final ids = await repo.listTreeIds();
    expect(ids.map((e) => e.value).toSet(), {'tree-1', 'tree-2'});

    final a = await repo.loadTree(FamilyTreeId('tree-1'));
    final b = await repo.loadTree(FamilyTreeId('tree-2'));
    expect(a!.people.first.displayName, 'X');
    expect(b!.people.first.displayName, 'Y');
    await db.close();
  });

  test('loadTree throws on a dangling parent link', () async {
    final db = await openAppDatabase(
      fileName: 't.db',
      passphrase: 'k',
      directory: tempDir,
    );
    // Insert a tree and a person, plus a parent link referencing a missing
    // parent directly into the database to simulate corruption.
    await db
        .into(db.trees)
        .insert(
          TreesCompanion.insert(
            id: 'tree-1',
            name: const Value('T'),
            createdAt: DateTime.now().millisecondsSinceEpoch,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    await db
        .into(db.people)
        .insert(
          PeopleCompanion.insert(
            treeId: 'tree-1',
            id: 'child',
            displayName: 'child',
          ),
        );
    await db
        .into(db.parentLinks)
        .insert(
          ParentLinksCompanion.insert(
            treeId: 'tree-1',
            parentId: 'missing-parent',
            childId: 'child',
            role: 'father',
            type: 'biological',
            status: 'confirmed',
          ),
        );
    await db.close();

    final db2 = await openAppDatabase(
      fileName: 't.db',
      passphrase: 'k',
      directory: tempDir,
    );
    final repo = LocalFamilyRepository(db2);
    expect(() => repo.loadTree(FamilyTreeId('tree-1')), throwsA(anything));
    await db2.close();
  });

  test(
    'rejects a database with a newer schema version without writing',
    () async {
      final file = File('${tempDir.path}/newer.db');
      // Create a valid encrypted file first, then bump its user_version.
      final db = await openAppDatabase(
        fileName: 'newer.db',
        passphrase: 'k',
        directory: tempDir,
      );
      await db.customStatement('PRAGMA user_version = 99;');
      await db.close();
      final List<int> bytesBefore = file.readAsBytesSync();

      await expectLater(
        openAppDatabase(
          fileName: 'newer.db',
          passphrase: 'k',
          directory: tempDir,
        ),
        throwsA(
          isA<DatabaseSchemaVersionException>()
              .having(
                (DatabaseSchemaVersionException e) => e.found,
                'found',
                99,
              )
              .having(
                (DatabaseSchemaVersionException e) => e.supported,
                'supported',
                3,
              ),
        ),
      );
      expect(file.existsSync(), isTrue);
      expect(file.readAsBytesSync(), bytesBefore);
      expect(tempDir.listSync(), hasLength(1));
    },
  );
}
