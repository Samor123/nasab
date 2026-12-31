import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/backup/local_backup_temp_storage.dart';
import 'package:nasab/data/backup/local_restore_journal.dart';
import 'package:nasab/data/media/local_media_store.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

import 'backup_test_helpers.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_local_backup_');
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  test(
    'temp storage clears only its own directory and ignores outside paths',
    () async {
      final Directory tempRoot = Directory(
        '${root.path}${Platform.pathSeparator}nasab_backup_temp',
      );
      final Directory preCopy = Directory(
        '${root.path}${Platform.pathSeparator}nasab_pre_restore',
      );
      await preCopy.create(recursive: true);
      final File userBackup = File(
        '${preCopy.path}${Platform.pathSeparator}pre-restore-1.zip',
      );
      await userBackup.writeAsBytes(<int>[1, 2, 3]);
      final LocalBackupTempStorage storage = LocalBackupTempStorage(tempRoot);
      final String first = await storage.preparePath('backup-1.zip');
      final String second = await storage.preparePath('backup-2.zip');
      await File(first).writeAsBytes(<int>[1]);
      await File(second).writeAsBytes(<int>[2]);
      expect(File(first).existsSync(), isTrue);

      await storage.delete(userBackup.path);
      expect(userBackup.existsSync(), isTrue);

      await storage.clear();
      expect(File(first).existsSync(), isFalse);
      expect(File(second).existsSync(), isFalse);
      expect(userBackup.existsSync(), isTrue);
    },
  );

  test(
    'restore journal recovery deletes only unreferenced media refs',
    () async {
      final Directory docs = Directory(
        '${root.path}${Platform.pathSeparator}docs',
      );
      await docs.create(recursive: true);
      final LocalMediaStore media = LocalMediaStore(
        Directory('${docs.path}${Platform.pathSeparator}nasab_media'),
      );
      final String kept = await media.store(Uint8List.fromList(<int>[1, 2]));
      final String orphan = await media.store(Uint8List.fromList(<int>[3, 4]));
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('t1'),
        name: 'T',
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'P', photoRef: kept),
        ],
      );
      final InMemoryFamilyRepository repo = InMemoryFamilyRepository(
        <FamilyTree>[tree],
      );
      final LocalRestoreJournal journal = LocalRestoreJournal(docs);
      await journal.begin();
      await journal.recordMediaRef(orphan);
      await journal.recordMediaRef(kept);

      await journal.recover(repository: repo, mediaStore: media);

      expect(await media.load(orphan), isNull);
      expect(await media.load(kept), isNotNull);
      final List<FileSystemEntity> journals = docs
          .listSync()
          .where((FileSystemEntity e) => e.path.contains('restore_journal'))
          .toList();
      expect(journals, isEmpty);

      // Second recovery is a safe no-op.
      await journal.recover(repository: repo, mediaStore: media);
      expect(await media.load(kept), isNotNull);
    },
  );

  test(
    'media store rejects unsafe refs and keeps files outside untouched',
    () async {
      final Directory mediaRoot = Directory(
        '${root.path}${Platform.pathSeparator}media',
      );
      final File outside = File(
        '${root.path}${Platform.pathSeparator}outside.txt',
      );
      await outside.writeAsString('keep');
      final LocalMediaStore media = LocalMediaStore(mediaRoot);
      final String ref = await media.store(Uint8List.fromList(<int>[7, 8, 9]));
      expect(await media.load(ref), isNotNull);
      final List<FileSystemEntity> tempLeftovers = mediaRoot
          .listSync(recursive: true)
          .where((FileSystemEntity e) => e.path.endsWith('.tmp'))
          .toList();
      expect(tempLeftovers, isEmpty);

      expect(await media.load('../outside.txt'), isNull);
      expect(await media.load('..'), isNull);
      expect(await media.referenceCount('../outside.txt'), 0);
      await media.delete('../outside.txt');
      await media.release('../outside.txt');
      expect(outside.readAsStringSync(), 'keep');
    },
  );
}
