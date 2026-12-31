import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart' hide BreastfeedingLink;
import 'package:nasab/data/database/migrations/migration_registry.dart';
import 'package:nasab/data/repositories/local_family_repository.dart';
import 'package:nasab/domain/family/breastfeeding_link.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nasab_mahram_db_');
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

  test('MigrationRegistry targets version 4 with v2->v3 and v3->v4 steps', () {
    const MigrationRegistry registry = MigrationRegistry();
    expect(MigrationRegistry.currentVersion, 4);
    expect(registry.stepsBetween(2, 3), hasLength(1));
    expect(registry.stepsBetween(1, 3), hasLength(2));
    expect(registry.stepsBetween(3, 4), hasLength(1));
    expect(registry.stepsBetween(1, 4), hasLength(3));
  });

  test(
    'repository round-trips consummation, ack claims, and breastfeeding links',
    () async {
      final AppDatabase db = await openAppDatabase(
        fileName: 'mahram.db',
        passphrase: 'key',
        directory: tempDir,
      );
      final LocalFamilyRepository repo = LocalFamilyRepository(db);
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('t1'),
        name: 'عائلة',
        people: <Person>[
          Person(id: PersonId('m'), displayName: 'أحمد', sex: PersonSex.male),
          Person(id: PersonId('w'), displayName: 'مريم', sex: PersonSex.female),
          Person(
            id: PersonId('n'),
            displayName: 'حليمة',
            sex: PersonSex.female,
          ),
          Person(
            id: PersonId('nh'),
            displayName: 'عبدالله',
            sex: PersonSex.male,
          ),
          Person(id: PersonId('c'), displayName: 'سامي', sex: PersonSex.male),
        ],
        unions: <UnionPeriod>[
          UnionPeriod(
            id: UnionId('u1'),
            personAId: PersonId('m'),
            personBId: PersonId('w'),
            state: UnionState.current,
            consummation: ConsummationStatus.notConsummated,
            acknowledgedClaimIds: <ClaimId>[ClaimId('claim-1')],
          ),
        ],
        claims: <RelationClaim>[
          RelationClaim(
            id: ClaimId('claim-1'),
            subjectId: PersonId('m'),
            relativeId: PersonId('w'),
            relation: ClaimRelation.siblingUnspecified,
          ),
        ],
        breastfeedingLinks: <BreastfeedingLink>[
          BreastfeedingLink(
            childId: PersonId('c'),
            wetNurseId: PersonId('n'),
            wetNurseHusbandId: PersonId('nh'),
          ),
        ],
      );
      await repo.saveTree(tree);
      final FamilyTree? loaded = await repo.loadTree(FamilyTreeId('t1'));
      expect(loaded, isNotNull);
      expect(
        loaded!.unions.single.consummation,
        ConsummationStatus.notConsummated,
      );
      expect(loaded.unions.single.acknowledgedClaimIds, <ClaimId>[
        ClaimId('claim-1'),
      ]);
      expect(
        loaded.breastfeedingLinks.single.wetNurseHusbandId,
        PersonId('nh'),
      );
      await repo.deleteTree(FamilyTreeId('t1'));
      final List<dynamic> rows = await db.select(db.breastfeedingLinks).get();
      expect(rows, isEmpty);
      await db.close();
    },
  );
}
