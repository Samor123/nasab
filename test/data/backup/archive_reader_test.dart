import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/data/backup/backup_manifest.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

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

  Future<String> writeArchive({
    required String password,
    List<FamilyTree>? trees,
    Map<String, Uint8List>? media,
    int? formatVersionOverride,
  }) async {
    final store = LocalBackupArchiveStore();
    final String path = '${outDir.path}/backup.zip';
    await store.writeBackup(
      trees: trees ?? [makeTree('t1', 'Tree One')],
      media: media ?? <String, Uint8List>{'ref1': bytes(1, 16)},
      password: password,
      destinationPath: path,
    );
    if (formatVersionOverride != null) {
      // rewrite manifest version by re-encoding archive (not needed for tests)
    }
    return path;
  }

  test('reads a password-protected archive', () async {
    final String path = await writeArchive(password: 'secret');
    final reader = LocalBackupArchiveReader();
    final snapshot = await reader.readBackup(
      sourcePath: path,
      password: 'secret',
    );
    expect(snapshot.trees.length, 1);
    expect(snapshot.trees.first.id.value, 't1');
    expect(snapshot.media['ref1'], bytes(1, 16));
    expect(snapshot.formatVersion, BackupManifest.currentFormatVersion);
  });

  test('wrong password throws', () async {
    final String path = await writeArchive(password: 'secret');
    final reader = LocalBackupArchiveReader();
    expect(
      () => reader.readBackup(sourcePath: path, password: 'wrong'),
      throwsA(anything),
    );
  });

  test('missing file throws', () async {
    final reader = LocalBackupArchiveReader();
    expect(
      () => reader.readBackup(
        sourcePath: '${outDir.path}/nope.zip',
        password: 'pw',
      ),
      throwsA(anything),
    );
  });

  test('empty password throws', () async {
    final reader = LocalBackupArchiveReader();
    expect(
      () => reader.readBackup(sourcePath: '${outDir.path}/x.zip', password: ''),
      throwsA(anything),
    );
  });

  test('media size mismatch throws', () async {
    // Build archive manually with wrong manifest size.
    final store = LocalBackupArchiveStore();
    final String path = '${outDir.path}/badmedia.zip';
    await store.writeBackup(
      trees: [makeTree('t1', 'T')],
      media: <String, Uint8List>{'ref1': bytes(1, 16)},
      password: 'pw',
      destinationPath: path,
    );
    // Tamper: rewrite archive with manifest claiming different size.
    final Uint8List zipBytes = await File(path).readAsBytes();
    final Archive archive = ZipDecoder().decodeBytes(zipBytes, password: 'pw');
    // modify manifest
    final ArchiveFile mf = archive.files.firstWhere(
      (f) => f.name == 'manifest.json',
    );
    final BackupManifest m = BackupManifest.decode(
      utf8.decode(mf.content as List<int>),
    );
    final BackupManifest tampered = BackupManifest(
      formatVersion: m.formatVersion,
      createdAtIso: m.createdAtIso,
      appVersion: m.appVersion,
      treeIds: m.treeIds,
      treeNames: m.treeNames,
      mediaRefs: m.mediaRefs,
      mediaSizes: <String, int>{'ref1': 999},
      personCount: m.personCount,
      linkCount: m.linkCount,
      unionCount: m.unionCount,
      claimCount: m.claimCount,
    );
    // rebuild archive
    final Archive newArchive = Archive();
    for (final ArchiveFile f in archive.files) {
      if (f.name == 'manifest.json') {
        final List<int> b = utf8.encode(tampered.encode());
        newArchive.addFile(ArchiveFile('manifest.json', b.length, b));
      } else {
        newArchive.addFile(ArchiveFile(f.name, f.size, f.content));
      }
    }
    final ZipEncoder enc = ZipEncoder(password: 'pw');
    final Uint8List newBytes = enc.encodeBytes(newArchive);
    await File(path).writeAsBytes(newBytes);
    final reader = LocalBackupArchiveReader();
    expect(
      () => reader.readBackup(sourcePath: path, password: 'pw'),
      throwsA(anything),
    );
  });

  test('no temporary files remain', () async {
    final String path = await writeArchive(password: 'pw');
    final reader = LocalBackupArchiveReader();
    await reader.readBackup(sourcePath: path, password: 'pw');
    final List<FileSystemEntity> leftovers = await outDir
        .list(recursive: true)
        .where((e) => e.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });
}
