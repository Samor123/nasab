import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart';
import 'package:nasab/data/database/migrations/migration_registry.dart';
import 'package:nasab/data/repositories/local_family_repository.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import '../../support/kinship_builders.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nasab_t04_merge_db_');
  });

  tearDown(() async {
    for (int i = 0; i < 5; i++) {
      try {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
        break;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  });

  test('schema version is 4 and merge records survive save/reopen', () async {
    expect(MigrationRegistry.currentVersion, 4);
    FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('tree-merge'),
      name: 'دمج محفوظ',
      people: <Person>[
        testPerson('father', sex: PersonSex.male, name: 'الأب'),
        testPerson('mother', sex: PersonSex.female, name: 'الأم'),
        testPerson('sarah1', sex: PersonSex.female, name: 'سارة'),
        testPerson('sarah2', sex: PersonSex.female, name: 'سارة'),
        testPerson('husband', sex: PersonSex.male, name: 'زوج'),
      ],
      parentLinks: <ParentLink>[
        fatherLink('father', 'sarah1'),
        motherLink('mother', 'sarah1'),
        fatherLink('father', 'sarah2'),
        motherLink('mother', 'sarah2'),
      ],
      unions: <UnionPeriod>[testUnion('u1', 'sarah2', 'husband')],
    );
    tree = (tree.tryMergePeople(
              keepId: PersonId('sarah1'),
              duplicateId: PersonId('sarah2'),
            )
            as FamilyTreeChanged)
        .tree;
    tree = (tree.tryUpdatePerson(
              testPerson('sarah1', sex: PersonSex.female, name: 'سارة بعد الدمج'),
            )
            as FamilyTreeChanged)
        .tree;
    expect(tree.mergeRecords, hasLength(1));

    final db1 = await openAppDatabase(
      fileName: 't04_merge.db',
      passphrase: 'synthetic-test-key',
      directory: tempDir,
    );
    await LocalFamilyRepository(db1).saveTree(tree);
    await db1.close();

    final db2 = await openAppDatabase(
      fileName: 't04_merge.db',
      passphrase: 'synthetic-test-key',
      directory: tempDir,
    );
    final loaded = await LocalFamilyRepository(
      db2,
    ).loadTree(FamilyTreeId('tree-merge'));
    expect(loaded, isNotNull);
    expect(loaded!.mergeRecords, hasLength(1));
    expect(loaded.mergeRecords.single.duplicatePerson.displayName, 'سارة');
    expect(loaded.personById(PersonId('sarah1'))!.displayName, 'سارة بعد الدمج');
    final split = loaded.trySplitPerson(
      keepId: PersonId('sarah1'),
      duplicateId: PersonId('sarah2'),
    );
    expect(split, isA<FamilyTreeChanged>());
    expect((split as FamilyTreeChanged).tree.hasPerson(PersonId('sarah2')), isTrue);
    await db2.close();
  });
}
