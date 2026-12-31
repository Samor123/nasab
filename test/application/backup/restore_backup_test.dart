import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/backup/restore_backup.dart';
import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/domain/backup/backup_errors.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

import '../../data/backup/backup_test_helpers.dart';

void main() {
  test('restores selected trees and media from an archive', () async {
    final FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('t1'),
      name: 'T',
      people: <Person>[
        Person(
          id: PersonId('p1'),
          displayName: 'P',
          photoRef: 'photo1',
        ),
      ],
    );
    final Directory dir =
        await Directory.systemTemp.createTemp('nasab_restore_');
    addTearDown(() => dir.delete(recursive: true));
    final String path = '${dir.path}/x.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: <FamilyTree>[tree],
      media: <String, Uint8List>{
        'photo1': patternBytes(1, 8),
      },
      destinationPath: path,
    );
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository();
    final InMemoryMediaStore media = InMemoryMediaStore();
    final MemoryRestoreJournal journal = MemoryRestoreJournal();
    final RestoreBackup useCase = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: repo,
      mediaStore: media,
      journal: journal,
    );

    final RestoreBackupResult result = await useCase.restore(
      sourcePath: path,
      selectedTreeIds: <FamilyTreeId>[FamilyTreeId('t1')],
    );
    expect(result.treeCount, 1);
    expect(result.mediaCount, 1);
    expect(repo.trees.length, 1);
    final FamilyTree restored = repo.trees.values.single;
    expect(restored.people.single.photoRef, isNot('photo1'));
    expect(media.storedRefs.length, 1);
    expect(journal.cleared, isTrue);
  });

  test('empty selection throws typed error before reading', () async {
    final RestoreBackup useCase = RestoreBackup(
      backupReader: LocalBackupArchiveReader(),
      repository: InMemoryFamilyRepository(),
      mediaStore: InMemoryMediaStore(),
    );
    final Directory dir =
        await Directory.systemTemp.createTemp('nasab_restore2_');
    addTearDown(() => dir.delete(recursive: true));
    await expectLater(
      useCase.restore(sourcePath: '${dir.path}/x.zip'),
      throwsA(isA<BackupSelectionRequiredException>()),
    );
  });
}
