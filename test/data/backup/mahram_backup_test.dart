import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/data/backup/backup_manifest.dart';
import 'package:nasab/domain/backup/backup_errors.dart';
import 'package:nasab/domain/family/breastfeeding_link.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'backup_test_helpers.dart';

void main() {
  late Directory root;
  late String outDir;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_mahram_backup_');
    outDir = '${root.path}${Platform.pathSeparator}out';
    await Directory(outDir).create(recursive: true);
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  test(
    'backup v3 round-trips consummation, claim acknowledgements and milk',
    () async {
      expect(BackupManifest.currentFormatVersion, 3);
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('t1'),
        name: 'عائلة الرضاعة',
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
            state: UnionState.contracted,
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
      final String path = '$outDir${Platform.pathSeparator}v3.zip';
      await LocalBackupArchiveStore().writeBackup(
        trees: <FamilyTree>[tree],
        media: const <String, Uint8List>{},
        destinationPath: path,
      );
      final snapshot = await LocalBackupArchiveReader().readBackup(
        sourcePath: path,
      );
      expect(snapshot.formatVersion, 3);
      final FamilyTree restored = snapshot.trees.single;
      expect(
        restored.unions.single.consummation,
        ConsummationStatus.notConsummated,
      );
      expect(restored.unions.single.acknowledgedClaimIds, <ClaimId>[
        ClaimId('claim-1'),
      ]);
      expect(restored.breastfeedingLinks, hasLength(1));
      expect(
        restored.breastfeedingLinks.single.wetNurseHusbandId,
        PersonId('nh'),
      );
    },
  );

  test(
    'forbidden union in raw archive is classified forbiddenUnion before write',
    () async {
      final String path = '$outDir${Platform.pathSeparator}bad.zip';
      final Map<String, dynamic> treeJson = <String, dynamic>{
        'id': 'bad',
        'name': 'Bad',
        'ownerId': null,
        'people': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'f',
            'displayName': 'F',
            'sex': 'male',
            'lifeStatus': 'unknown',
            'birthDate': null,
            'deathDate': null,
            'birthPlace': null,
            'deathPlace': null,
            'occupation': null,
            'education': null,
            'residence': null,
            'bio': null,
            'notes': null,
            'photoRef': null,
          },
          <String, dynamic>{
            'id': 'd',
            'displayName': 'D',
            'sex': 'female',
            'lifeStatus': 'unknown',
            'birthDate': null,
            'deathDate': null,
            'birthPlace': null,
            'deathPlace': null,
            'occupation': null,
            'education': null,
            'residence': null,
            'bio': null,
            'notes': null,
            'photoRef': null,
          },
        ],
        'parentLinks': <Map<String, dynamic>>[
          <String, dynamic>{
            'parentId': 'f',
            'childId': 'd',
            'role': 'father',
            'type': 'biological',
            'status': 'confirmed',
          },
        ],
        'unions': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'u1',
            'personAId': 'f',
            'personBId': 'd',
            'state': 'contracted',
            'consummation': 'notConsummated',
            'start': null,
            'end': null,
            'acknowledgedClaimIds': <String>[],
          },
        ],
        'claims': <Map<String, dynamic>>[],
        'duplicateSuspicions': <Map<String, dynamic>>[],
        'mergeRecords': <Map<String, dynamic>>[],
        'breastfeedingLinks': <Map<String, dynamic>>[],
      };
      final Map<String, dynamic> manifest = <String, dynamic>{
        'formatVersion': 1,
        'createdAt': '2026-01-01T00:00:00.000Z',
        'appVersion': '1.0.0+1',
        'treeIds': <String>['bad'],
        'treeNames': <String, String>{'bad': 'Bad'},
        'mediaRefs': <String>[],
        'mediaSizes': <String, int>{},
        'personCount': 2,
        'linkCount': 1,
        'unionCount': 1,
        'claimCount': 0,
      };
      await writeRawZip(
        path: path,
        entries: <String, List<int>>{
          'manifest.json': utf8.encode(jsonEncode(manifest)),
          'trees/bad.json': utf8.encode(jsonEncode(treeJson)),
        },
      );
      await expectLater(
        LocalBackupArchiveReader().readBackup(sourcePath: path),
        throwsA(
          isA<BackupValidationException>().having(
            (BackupValidationException e) => e.kind,
            'kind',
            BackupValidationKind.forbiddenUnion,
          ),
        ),
      );
    },
  );
}
