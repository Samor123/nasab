import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/data/backup/backup_manifest.dart';
import 'package:nasab/data/backup/backup_serializer.dart';
import 'package:nasab/domain/backup/backup_errors.dart';
import 'package:nasab/domain/backup/backup_limits.dart';
import 'package:nasab/domain/backup/backup_snapshot.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/merge_record.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'backup_test_helpers.dart';

void main() {
  late Directory root;
  late String outDir;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_v2_test_');
    outDir = '${root.path}${Platform.pathSeparator}out';
    await Directory(outDir).create(recursive: true);
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  FamilyTree treeWithPhoto(String id, String name, String? photoRef) {
    final Person p = Person(
      id: PersonId('${id}_p'),
      displayName: 'Person $id',
      photoRef: photoRef,
    );
    return FamilyTree.fromParts(id: FamilyTreeId(id), name: name, people: [p]);
  }

  test('serializer preserves null rawValue dates and mergeRecords', () {
    const BackupSerializer serializer = BackupSerializer();
    final Person person = Person(
      id: PersonId('p1'),
      displayName: 'أحمد',
      birthDate: PartialDate.year(1990),
    );
    final Person duplicate = Person(
      id: PersonId('p2'),
      displayName: 'سارة',
      birthDate: PartialDate.year(1992),
    );
    final FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('t1'),
      name: 'عائلة',
      people: [person],
      mergeRecords: <MergeRecord>[
        MergeRecord(
          keptPersonId: PersonId('p1'),
          duplicatePersonId: PersonId('p2'),
          duplicatePerson: duplicate,
          duplicateWasOwner: true,
        ),
      ],
    );

    final Map<String, dynamic> json = serializer.serializeTree(tree);
    final FamilyTree decoded = serializer.deserializeTree(json);

    expect(decoded.people.single.birthDate, isNotNull);
    expect(decoded.people.single.birthDate!.rawValue, isNull);
    expect(decoded.mergeRecords, hasLength(1));
    expect(decoded.mergeRecords.single.keptPersonId, PersonId('p1'));
    expect(decoded.mergeRecords.single.duplicatePersonId, PersonId('p2'));
    expect(decoded.mergeRecords.single.previousTree, isNull);
    expect(decoded.mergeRecords.single.duplicatePerson.displayName, 'سارة');
    expect(decoded.mergeRecords.single.duplicatePerson.birthDate, isNotNull);
  });

  test(
    'v2 archive is passwordless with format version 2 and checksum',
    () async {
      final FamilyTree tree = treeWithPhoto('t1', 'Tree One', 'ref1');
      final Map<String, Uint8List> media = <String, Uint8List>{
        'ref1': patternBytes(1, 24),
      };
      final LocalBackupArchiveStore store = LocalBackupArchiveStore();
      final String path = '$outDir${Platform.pathSeparator}backup.zip';
      await store.writeBackup(
        trees: <FamilyTree>[tree],
        media: media,
        destinationPath: path,
      );

      final Uint8List zipBytes = await File(path).readAsBytes();
      final Archive archive = ZipDecoder().decodeBytes(
        zipBytes,
        verify: true,
        throwOnError: true,
      );
      expect(archive.files.map((ArchiveFile f) => f.name).toSet(), <String>{
        'manifest.json',
        'trees/t1.json',
        'media/ref1.bin',
      });
      final ArchiveFile manifestFile = archive.files.firstWhere(
        (ArchiveFile f) => f.name == 'manifest.json',
      );
      final BackupManifest manifest = BackupManifest.decode(
        utf8.decode(manifestFile.content as List<int>),
      );
      expect(manifest.formatVersion, 3);
      expect(BackupManifest.currentFormatVersion, 3);
      expect(manifest.checksum, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(manifest.personCount, 1);

      final LocalBackupArchiveReader reader = LocalBackupArchiveReader();
      final BackupSnapshot snapshot = await reader.readBackup(sourcePath: path);
      expect(snapshot.formatVersion, 3);
      expect(snapshot.checksum, manifest.checksum);
      expect(snapshot.trees.single.id.value, 't1');
      expect(snapshot.media['ref1'], media['ref1']);
    },
  );

  test('tampered media is rejected with checksum mismatch', () async {
    final String path = '$outDir${Platform.pathSeparator}backup.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', 'ref1')],
      media: <String, Uint8List>{'ref1': patternBytes(2, 32)},
      destinationPath: path,
    );
    final String tampered = '$outDir${Platform.pathSeparator}tampered.zip';
    await rewriteZip(
      sourcePath: path,
      destinationPath: tampered,
      replacements: <String, List<int>>{'media/ref1.bin': patternBytes(9, 32)},
    );
    expect(
      () => LocalBackupArchiveReader().readBackup(sourcePath: tampered),
      throwsA(isA<BackupChecksumMismatchException>()),
    );
  });

  test('tampered manifest is rejected with checksum mismatch', () async {
    final FamilyTree tree = treeWithPhoto('t1', 'T', null);
    final String path = '$outDir${Platform.pathSeparator}backup.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[tree],
      media: const <String, Uint8List>{},
      destinationPath: path,
    );
    final Archive archive = ZipDecoder().decodeBytes(
      await File(path).readAsBytes(),
      verify: true,
    );
    final ArchiveFile mf = archive.files.firstWhere(
      (ArchiveFile f) => f.name == 'manifest.json',
    );
    final Map<String, dynamic> json = jsonDecode(
      utf8.decode(mf.content as List<int>),
    ) as Map<String, dynamic>;
    json['personCount'] = 99;
    final List<int> bytes = utf8.encode(jsonEncode(json));
    final String tampered = '$outDir${Platform.pathSeparator}tampered.zip';
    await rewriteZip(
      sourcePath: path,
      destinationPath: tampered,
      replacements: <String, List<int>>{'manifest.json': bytes},
    );
    expect(
      () => LocalBackupArchiveReader().readBackup(sourcePath: tampered),
      throwsA(isA<BackupChecksumMismatchException>()),
    );
  });

  test(
    'legacy v1 encrypted archive asks for password only when needed',
    () async {
      final FamilyTree tree = treeWithPhoto('t1', 'قديم', 'ref1');
      final String path = await writeLegacyV1Archive(
        path: '$outDir${Platform.pathSeparator}legacy.zip',
        password: 'secret',
        trees: <FamilyTree>[tree],
        media: <String, Uint8List>{'ref1': patternBytes(3, 16)},
      );
      final LocalBackupArchiveReader reader = LocalBackupArchiveReader();
      await expectLater(
        reader.readBackup(sourcePath: path),
        throwsA(isA<BackupPasswordRequiredException>()),
      );
      await expectLater(
        reader.readBackup(sourcePath: path, password: 'wrong'),
        throwsA(isA<BackupWrongPasswordException>()),
      );
      final BackupSnapshot snapshot = await reader.readBackup(
        sourcePath: path,
        password: 'secret',
      );
      expect(snapshot.formatVersion, 1);
      expect(snapshot.checksum, isNull);
      expect(snapshot.trees.single.name, 'قديم');
      expect(snapshot.media['ref1'], patternBytes(3, 16));
    },
  );

  test('legacy v1 unencrypted archive reads without password', () async {
    final String path = await writeLegacyV1Archive(
      path: '$outDir${Platform.pathSeparator}legacy-open.zip',
      password: null,
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', null)],
    );
    final BackupSnapshot snapshot = await LocalBackupArchiveReader().readBackup(
      sourcePath: path,
    );
    expect(snapshot.formatVersion, 1);
    expect(snapshot.trees.single.id.value, 't1');
  });

  test('unsupported newer format version is rejected', () async {
    final String path = await writeLegacyV1Archive(
      path: '$outDir${Platform.pathSeparator}future.zip',
      password: null,
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', null)],
      formatVersion: 4,
    );
    await expectLater(
      LocalBackupArchiveReader().readBackup(sourcePath: path),
      throwsA(
        isA<BackupUnsupportedVersionException>().having(
          (BackupUnsupportedVersionException e) => e.version,
          'version',
          4,
        ),
      ),
    );
  });

  test('oversized file is rejected before decoding', () async {
    final String path = '$outDir${Platform.pathSeparator}large.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', null)],
      media: <String, Uint8List>{},
      destinationPath: path,
    );
    final int size = await File(path).length();
    final LocalBackupArchiveReader reader = LocalBackupArchiveReader(
      limits: BackupLimits(maxFileBytes: size - 1),
    );
    await expectLater(
      reader.readBackup(sourcePath: path),
      throwsA(isA<BackupLimitExceededException>()),
    );
  });

  test('extra archive entry is rejected before write', () async {
    final String path = '$outDir${Platform.pathSeparator}base.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', null)],
      media: const <String, Uint8List>{},
      destinationPath: path,
    );
    final String bad = '$outDir${Platform.pathSeparator}extra.zip';
    await rewriteZip(
      sourcePath: path,
      destinationPath: bad,
      extras: <String, List<int>>{'evil.txt': utf8.encode('x')},
    );
    await expectLater(
      LocalBackupArchiveReader().readBackup(sourcePath: bad),
      throwsA(isA<BackupValidationException>()),
    );
  });

  test('path traversal entry is rejected', () async {
    final String bad = '$outDir${Platform.pathSeparator}traversal.zip';
    await writeRawZip(
      path: bad,
      entries: <String, List<int>>{'../evil.txt': utf8.encode('evil')},
    );
    await expectLater(
      LocalBackupArchiveReader().readBackup(sourcePath: bad),
      throwsA(isA<BackupValidationException>()),
    );
  });

  test('duplicate central directory entry is rejected', () async {
    final String path = '$outDir${Platform.pathSeparator}base.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', null)],
      media: const <String, Uint8List>{},
      destinationPath: path,
    );
    final Archive archive = ZipDecoder().decodeBytes(
      await File(path).readAsBytes(),
      verify: true,
    );
    final Map<String, List<int>> others = <String, List<int>>{};
    List<int> manifestBytes = <int>[];
    for (final ArchiveFile file in archive.files) {
      final List<int> bytes = List<int>.from(file.content as List<int>);
      if (file.name == 'manifest.json') {
        manifestBytes = bytes;
      } else {
        others[file.name] = bytes;
      }
    }
    final String bad = '$outDir${Platform.pathSeparator}duplicate.zip';
    await writeDuplicateEntryZip(
      path: bad,
      name: 'manifest.json',
      first: manifestBytes,
      second: manifestBytes,
      others: others,
    );
    await expectLater(
      LocalBackupArchiveReader().readBackup(sourcePath: bad),
      throwsA(isA<BackupValidationException>()),
    );
  });

  test('corrupt bytes are rejected', () async {
    final String bad = '$outDir${Platform.pathSeparator}corrupt.zip';
    await File(bad).writeAsBytes(<int>[1, 2, 3, 4, 5, 6, 7, 8]);
    await expectLater(
      LocalBackupArchiveReader().readBackup(sourcePath: bad),
      throwsA(isA<BackupCorruptException>()),
    );
  });

  test('media size mismatch in legacy manifest is rejected', () async {
    final String path = await writeLegacyV1Archive(
      path: '$outDir${Platform.pathSeparator}badsize.zip',
      password: null,
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', 'ref1')],
      media: <String, Uint8List>{'ref1': patternBytes(1, 10)},
      mediaSizeOverride: <String, int>{'ref1': 99},
    );
    await expectLater(
      LocalBackupArchiveReader().readBackup(sourcePath: path),
      throwsA(isA<BackupValidationException>()),
    );
  });

  test('forbidden union is rejected even in a large tree', () async {
    final List<Person> people = <Person>[
      Person(id: PersonId('p0'), displayName: 'A', sex: PersonSex.male),
      Person(id: PersonId('p1'), displayName: 'B', sex: PersonSex.female),
      for (int i = 2; i <= 105; i++)
        Person(id: PersonId('p$i'), displayName: 'P$i'),
    ];
    final FamilyTree tree = FamilyTree.fromIllustrativeParts(
      id: FamilyTreeId('big'),
      name: 'Big',
      people: people,
      parentLinks: <ParentLink>[
        ParentLink(
          parentId: PersonId('p0'),
          childId: PersonId('p1'),
          role: ParentRole.father,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        ),
      ],
      unions: <UnionPeriod>[
        UnionPeriod(
          id: UnionId('u1'),
          personAId: PersonId('p0'),
          personBId: PersonId('p1'),
          state: UnionState.unknown,
        ),
      ],
    );
    final String path = '$outDir${Platform.pathSeparator}forbidden.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[tree],
      media: const <String, Uint8List>{},
      destinationPath: path,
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
  });

  test('forbidden union is rejected even when a partner is deceased', () async {
    final Person father = Person(
      id: PersonId('p0'),
      displayName: 'A',
      sex: PersonSex.male,
      lifeStatus: PersonLifeStatus.deceased,
    );
    final Person child = Person(
      id: PersonId('p1'),
      displayName: 'B',
      sex: PersonSex.female,
    );
    final FamilyTree tree = FamilyTree.fromIllustrativeParts(
      id: FamilyTreeId('dec'),
      name: 'Deceased',
      people: <Person>[father, child],
      parentLinks: <ParentLink>[
        ParentLink(
          parentId: PersonId('p0'),
          childId: PersonId('p1'),
          role: ParentRole.father,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        ),
      ],
      unions: <UnionPeriod>[
        UnionPeriod(
          id: UnionId('u1'),
          personAId: PersonId('p0'),
          personBId: PersonId('p1'),
          state: UnionState.unknown,
        ),
      ],
    );
    final String path = '$outDir${Platform.pathSeparator}forbidden-dec.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[tree],
      media: const <String, Uint8List>{},
      destinationPath: path,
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
  });

  test('no temporary files remain after write and failed write', () async {
    final LocalBackupArchiveStore store = LocalBackupArchiveStore();
    final String path = '$outDir${Platform.pathSeparator}ok.zip';
    await store.writeBackup(
      trees: <FamilyTree>[treeWithPhoto('t1', 'T', null)],
      media: const <String, Uint8List>{},
      destinationPath: path,
    );
    await expectLater(
      store.writeBackup(
        trees: <FamilyTree>[treeWithPhoto('t2', 'T2', null)],
        media: const <String, Uint8List>{},
        destinationPath:
            '$outDir${Platform.pathSeparator}missing'
            '${Platform.pathSeparator}sub${Platform.pathSeparator}x.zip',
      ),
      completes,
    );
    final List<FileSystemEntity> leftovers = await Directory(outDir)
        .list(recursive: true)
        .where((FileSystemEntity e) => e.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });
}
