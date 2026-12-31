import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/data/backup/backup_manifest.dart';
import 'package:nasab/domain/backup/backup_errors.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

import 'backup_test_helpers.dart';

void main() {
  late Directory root;
  late Directory outDir;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_reader_test_');
    outDir = Directory('${root.path}/out');
    await outDir.create();
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  Uint8List bytes(int seed, int length) =>
      Uint8List.fromList(List<int>.generate(length, (i) => (seed + i) & 0xff));

  FamilyTree makeTree(String id, String name) {
    final Person p = Person(id: PersonId('${id}_p'), displayName: 'P $id');
    return FamilyTree.fromParts(id: FamilyTreeId(id), name: name, people: [p]);
  }

  test('reads a passwordless archive', () async {
    final String path = '${outDir.path}/backup.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: [makeTree('t1', 'Tree One')],
      media: <String, Uint8List>{'ref1': bytes(1, 16)},
      destinationPath: path,
    );
    final snapshot = await LocalBackupArchiveReader().readBackup(
      sourcePath: path,
    );
    expect(snapshot.trees.length, 1);
    expect(snapshot.trees.first.id.value, 't1');
    expect(snapshot.media['ref1'], bytes(1, 16));
    expect(snapshot.formatVersion, BackupManifest.currentFormatVersion);
  });

  test('missing file throws typed error', () async {
    await expectLater(
      LocalBackupArchiveReader().readBackup(
        sourcePath: '${outDir.path}/nope.zip',
      ),
      throwsA(isA<BackupFileNotFoundException>()),
    );
  });

  test('legacy v1 password rules live in v2 acceptance tests', () async {
    final String path = await writeLegacyV1Archive(
      path: '${outDir.path}/legacy.zip',
      password: 'pw',
      trees: [makeTree('t1', 'T')],
    );
    final reader = LocalBackupArchiveReader();
    await expectLater(
      reader.readBackup(sourcePath: path),
      throwsA(isA<BackupPasswordRequiredException>()),
    );
    final snapshot = await reader.readBackup(sourcePath: path, password: 'pw');
    expect(snapshot.formatVersion, 1);
  });

  test('no temporary files remain', () async {
    final String path = '${outDir.path}/clean.zip';
    await LocalBackupArchiveStore().writeBackup(
      trees: [makeTree('t1', 'T')],
      media: <String, Uint8List>{'ref1': bytes(1, 16)},
      destinationPath: path,
    );
    await LocalBackupArchiveReader().readBackup(sourcePath: path);
    final List<FileSystemEntity> leftovers = await outDir
        .list(recursive: true)
        .where((e) => e.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });
}
