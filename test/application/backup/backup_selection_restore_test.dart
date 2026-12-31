import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/backup/create_backup.dart';
import 'package:nasab/application/backup/restore_backup.dart';
import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/domain/backup/backup_errors.dart';
import 'package:nasab/domain/backup/backup_preview.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import '../../data/backup/backup_test_helpers.dart';

void main() {
  late Directory root;
  late String outDir;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_restore_app_');
    outDir = '${root.path}${Platform.pathSeparator}out';
    await Directory(outDir).create(recursive: true);
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  FamilyTree tree(String id, String name, {String? photoRef}) {
    return FamilyTree.fromParts(
      id: FamilyTreeId(id),
      name: name,
      people: <Person>[
        Person(
          id: PersonId('${id}_p'),
          displayName: 'person $id',
          photoRef: photoRef,
        ),
      ],
    );
  }

  Future<String> writeV2({
    required List<FamilyTree> trees,
    Map<String, Uint8List> media = const <String, Uint8List>{},
    String name = 'backup.zip',
  }) async {
    final String path = '$outDir${Platform.pathSeparator}$name';
    await LocalBackupArchiveStore().writeBackup(
      trees: trees,
      media: media,
      destinationPath: path,
    );
    return path;
  }

  test(
    'create requires explicit selection unless all trees are requested',
    () async {
      final FamilyTree t1 = tree('t1', 'One', photoRef: 'r1');
      final FamilyTree t2 = tree('t2', 'Two', photoRef: 'r2');
      final InMemoryFamilyRepository repo = InMemoryFamilyRepository(
        <FamilyTree>[t1, t2],
      );
      final InMemoryMediaStore media = InMemoryMediaStore()
        ..seed('r1', patternBytes(1, 8))
        ..seed('r2', patternBytes(2, 8));
      final CreateBackup create = CreateBackup(
        repository: repo,
        mediaStore: media,
        backupStore: LocalBackupArchiveStore(),
      );
      final String path = '$outDir${Platform.pathSeparator}create.zip';

      await expectLater(
        create.create(destinationPath: path),
        throwsA(isA<BackupSelectionRequiredException>()),
      );
      await expectLater(
        create.create(
          destinationPath: path,
          selectedTreeIds: <FamilyTreeId>[FamilyTreeId('missing')],
        ),
        throwsA(isA<BackupSelectedTreeMissingException>()),
      );

      final CreateBackupResult one = await create.create(
        destinationPath: path,
        selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
      );
      expect(one.treeCount, 1);
      expect(one.mediaCount, 1);
      final snapshot = await LocalBackupArchiveReader().readBackup(
        sourcePath: path,
      );
      expect(snapshot.treeIds, <String>['t1']);
      expect(snapshot.media.keys, <String>['r1']);

      final String allPath = '$outDir${Platform.pathSeparator}all.zip';
      final CreateBackupResult all = await create.create(
        destinationPath: allPath,
        includeAllTrees: true,
      );
      expect(all.treeCount, 2);
      final snapshotAll = await LocalBackupArchiveReader().readBackup(
        sourcePath: allPath,
      );
      expect(snapshotAll.treeIds.toSet(), <String>{'t1', 't2'});
      expect(snapshotAll.media.keys.toSet(), <String>{'r1', 'r2'});
    },
  );

  test('preview validates archive without writing anything', () async {
    final String path = await writeV2(
      trees: <FamilyTree>[tree('t1', 'Imported', photoRef: 'r1')],
      media: <String, Uint8List>{'r1': patternBytes(1, 8)},
    );
    final FamilyTree local = tree('t1', 'Local');
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository(<FamilyTree>[
      local,
    ]);
    final InMemoryMediaStore media = InMemoryMediaStore();
    final RestoreBackup restore = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: repo,
      mediaStore: media,
      journal: MemoryRestoreJournal(),
    );

    final BackupPreview preview = await restore.preview(sourcePath: path);

    expect(preview.formatVersion, 3);
    expect(preview.checksum, isNotNull);
    expect(preview.mediaCount, 1);
    expect(preview.trees, hasLength(1));
    expect(preview.trees.single.id, 't1');
    expect(preview.trees.single.name, 'Imported');
    expect(preview.trees.single.existsLocally, isTrue);
    expect(preview.trees.single.personCount, 1);
    expect(preview.isLegacy, isFalse);
    expect(repo.events, isEmpty);
    expect(media.storedRefs, isEmpty);
  });

  test(
    'default restore uses a fresh id and keeps the original untouched',
    () async {
      final String path = await writeV2(
        trees: <FamilyTree>[tree('t1', 'Imported', photoRef: 'r1')],
        media: <String, Uint8List>{'r1': patternBytes(4, 12)},
      );
      final FamilyTree original = tree('t1', 'Original');
      final InMemoryFamilyRepository repo = InMemoryFamilyRepository(
        <FamilyTree>[original],
      );
      final InMemoryMediaStore media = InMemoryMediaStore();
      final MemoryRestoreJournal journal = MemoryRestoreJournal();
      final RestoreBackup restore = RestoreBackup(
        backupReader: LocalBackupArchiveReader(),
        repository: repo,
        mediaStore: media,
        journal: journal,
      );

      final RestoreBackupResult result = await restore.restore(
        sourcePath: path,
        selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
      );

      expect(result.treeCount, 1);
      expect(result.restoredTreeIds, hasLength(1));
      final String newId = result.restoredTreeIds.single.value;
      expect(newId, isNot('t1'));
      expect(repo.trees['t1']!.name, 'Original');
      final FamilyTree restored = repo.trees[newId]!;
      expect(restored.name, 'Imported');
      final String newRef = restored.people.single.photoRef!;
      expect(newRef, isNot('r1'));
      expect(media.storedByNewRef[newRef], patternBytes(4, 12));
      expect(media.storedRefs.length, 1);
      expect(journal.begun, isTrue);
      expect(journal.cleared, isTrue);
    },
  );

  test(
    'restore only selected tree and clears references to missing media',
    () async {
      final FamilyTree t1 = tree('t1', 'One', photoRef: 'missing');
      final FamilyTree t2 = tree('t2', 'Two', photoRef: 'r2');
      final String path = await writeV2(
        trees: <FamilyTree>[t1, t2],
        media: <String, Uint8List>{'r2': patternBytes(2, 8)},
      );
      final InMemoryFamilyRepository repo = InMemoryFamilyRepository();
      final InMemoryMediaStore media = InMemoryMediaStore();
      final RestoreBackup restore = RestoreBackup(
        backupReader: LocalBackupArchiveReader(),
        repository: repo,
        mediaStore: media,
      );

      final RestoreBackupResult result = await restore.restore(
        sourcePath: path,
        selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
      );

      expect(result.treeCount, 1);
      expect(repo.trees.keys, hasLength(1));
      final FamilyTree restored = repo.trees.values.single;
      expect(restored.name, 'One');
      expect(restored.people.single.photoRef, isNull);
      expect(media.storedRefs, isEmpty);
    },
  );

  test('explicit all-trees restore imports every tree', () async {
    final String path = await writeV2(
      trees: <FamilyTree>[tree('t1', 'One'), tree('t2', 'Two')],
    );
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository();
    final RestoreBackup restore = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: repo,
      mediaStore: InMemoryMediaStore(),
    );

    await expectLater(
      restore.restore(sourcePath: path),
      throwsA(isA<BackupSelectionRequiredException>()),
    );
    final RestoreBackupResult result = await restore.restore(
      sourcePath: path,
      includeAllTrees: true,
    );
    expect(result.treeCount, 2);
    expect(repo.trees.length, 2);
    expect(repo.trees.keys.toSet(), isNot(<String>{'t1', 't2'}));
  });

  test(
    'replace requires exact name confirmation and writes a pre-restore copy',
    () async {
      final String path = await writeV2(
        trees: <FamilyTree>[tree('t1', 'Imported', photoRef: 'r1')],
        media: <String, Uint8List>{'r1': patternBytes(5, 8)},
      );
      final FamilyTree original = tree(
        't1',
        'Original Name',
        photoRef: 'oldref',
      );
      final InMemoryFamilyRepository repo = InMemoryFamilyRepository(
        <FamilyTree>[original],
      );
      final InMemoryMediaStore media = InMemoryMediaStore()
        ..seed('oldref', patternBytes(7, 5));
      final String preDir = '${root.path}${Platform.pathSeparator}pre_restore';
      final LocalBackupArchiveStore store = LocalBackupArchiveStore();
      final RestoreBackup restore = RestoreBackup(
        backupReader: LocalBackupArchiveReader(),
        repository: repo,
        mediaStore: media,
        journal: MemoryRestoreJournal(),
        backupStore: store,
        preRestoreDirectoryPath: preDir,
      );

      await expectLater(
        restore.restore(
          sourcePath: path,
          selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
          conflictMode: RestoreConflictMode.replaceExisting,
        ),
        throwsA(isA<BackupReplaceConfirmationException>()),
      );
      await expectLater(
        restore.restore(
          sourcePath: path,
          selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
          conflictMode: RestoreConflictMode.replaceExisting,
          replaceConfirmations: <String, String>{'t1': 'wrong'},
        ),
        throwsA(isA<BackupReplaceConfirmationException>()),
      );
      expect(repo.trees['t1']!.name, 'Original Name');
      expect(media.storedRefs, isEmpty);

      final RestoreBackupResult result = await restore.restore(
        sourcePath: path,
        selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
        conflictMode: RestoreConflictMode.replaceExisting,
        replaceConfirmations: <String, String>{'t1': 'Original Name'},
      );
      expect(result.restoredTreeIds.single.value, 't1');
      expect(repo.trees['t1']!.name, 'Imported');

      final List<File> copies = Directory(preDir)
          .listSync()
          .whereType<File>()
          .toList();
      expect(copies, hasLength(1));
      final snapshot = await LocalBackupArchiveReader().readBackup(
        sourcePath: copies.single.path,
      );
      expect(snapshot.trees.single.name, 'Original Name');
      expect(snapshot.media['oldref'], patternBytes(7, 5));
      expect(media.releasedRefs, contains('oldref'));
    },
  );

  test('pre-restore copy failure aborts replace before any write', () async {
    final String path = await writeV2(
      trees: <FamilyTree>[tree('t1', 'Imported', photoRef: 'r1')],
      media: <String, Uint8List>{'r1': patternBytes(5, 8)},
    );
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository(<FamilyTree>[
      tree('t1', 'Original'),
    ]);
    final InMemoryMediaStore media = InMemoryMediaStore();
    final RestoreBackup restore = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: repo,
      mediaStore: media,
      backupStore: ThrowingBackupStore(),
      preRestoreDirectoryPath: '$outDir${Platform.pathSeparator}pre',
    );

    await expectLater(
      restore.restore(
        sourcePath: path,
        selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
        conflictMode: RestoreConflictMode.replaceExisting,
        replaceConfirmations: <String, String>{'t1': 'Original'},
      ),
      throwsA(isA<BackupPreRestoreCopyException>()),
    );
    expect(repo.trees['t1']!.name, 'Original');
    expect(media.storedRefs, isEmpty);
  });

  test('atomic save failure rolls back stored media and journal', () async {
    final String path = await writeV2(
      trees: <FamilyTree>[tree('t1', 'Imported', photoRef: 'r1')],
      media: <String, Uint8List>{'r1': patternBytes(5, 8)},
    );
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository()
      ..failAtomic = true;
    final InMemoryMediaStore media = InMemoryMediaStore();
    final MemoryRestoreJournal journal = MemoryRestoreJournal();
    final RestoreBackup restore = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: repo,
      mediaStore: media,
      journal: journal,
    );

    await expectLater(
      restore.restore(
        sourcePath: path,
        selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
      ),
      throwsA(isA<BackupRestoreFailedException>()),
    );
    expect(media.storedByNewRef, isEmpty);
    expect(media.storedRefs, hasLength(1));
    expect(media.deletedRefs, contains(media.storedRefs.single));
    expect(journal.cleared, isTrue);
    expect(repo.trees, isEmpty);
  });

  test('legacy encrypted restore requires password only on demand', () async {
    final String path = await writeLegacyV1Archive(
      path: '$outDir${Platform.pathSeparator}legacy.zip',
      password: 'secret',
      trees: <FamilyTree>[tree('t1', 'Legacy')],
    );
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository();
    final RestoreBackup restore = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: repo,
      mediaStore: InMemoryMediaStore(),
    );

    await expectLater(
      restore.preview(sourcePath: path),
      throwsA(isA<BackupPasswordRequiredException>()),
    );
    await expectLater(
      restore.preview(sourcePath: path, password: 'nope'),
      throwsA(isA<BackupWrongPasswordException>()),
    );
    final BackupPreview preview = await restore.preview(
      sourcePath: path,
      password: 'secret',
    );
    expect(preview.isLegacy, isTrue);
    final RestoreBackupResult result = await restore.restore(
      sourcePath: path,
      password: 'secret',
      selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
    );
    expect(result.treeCount, 1);
    expect(repo.trees.values.single.name, 'Legacy');
  });

  test('forbidden archive is rejected before any local write', () async {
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
    final FamilyTree forbidden = FamilyTree.fromIllustrativeParts(
      id: FamilyTreeId('bad'),
      name: 'Bad',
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
    final String path = '$outDir${Platform.pathSeparator}forbidden.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[forbidden],
      media: const <String, Uint8List>{},
      destinationPath: path,
    );
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository();
    final InMemoryMediaStore media = InMemoryMediaStore();
    final RestoreBackup restore = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: repo,
      mediaStore: media,
    );

    await expectLater(
      restore.preview(sourcePath: path),
      throwsA(isA<BackupValidationException>()),
    );
    await expectLater(
      restore.restore(
        sourcePath: path,
        selectedTreeIds: <FamilyTreeId>[FamilyTreeId('bad')],
      ),
      throwsA(isA<BackupValidationException>()),
    );
    expect(repo.events, isEmpty);
    expect(media.storedRefs, isEmpty);
  });
}
