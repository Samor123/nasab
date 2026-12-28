import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/data/backup/backup_manifest.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  late Directory root;
  late Directory outDir;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_backup_test_');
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

  test('writes a password-protected archive with manifest and trees', () async {
    final LocalBackupArchiveStore store = LocalBackupArchiveStore();
    final FamilyTree t = makeTree('t1', 'Tree One');
    final String path = '${outDir.path}/backup.zip';
    final Map<String, Uint8List> media = <String, Uint8List>{
      'ref1': bytes(1, 16),
    };

    await store.writeBackup(
      trees: [t],
      media: media,
      password: 'secret',
      destinationPath: path,
    );

    expect(File(path).existsSync(), isTrue);
    final Uint8List zipBytes = await File(path).readAsBytes();
    final Archive archive = ZipDecoder().decodeBytes(
      zipBytes,
      password: 'secret',
    );
    final List<String> names = archive.files.map((f) => f.name).toList();
    expect(names, contains('manifest.json'));
    expect(names, contains('trees/t1.json'));
    expect(names, contains('media/ref1.bin'));

    final ArchiveFile manifestFile = archive.files.firstWhere(
      (f) => f.name == 'manifest.json',
    );
    final BackupManifest manifest = BackupManifest.decode(
      utf8.decode(manifestFile.content as List<int>),
    );
    expect(manifest.treeIds, ['t1']);
    expect(manifest.treeNames['t1'], 'Tree One');
    expect(manifest.mediaRefs, contains('ref1'));
    expect(manifest.mediaSizes['ref1'], 16);
    expect(manifest.personCount, 1);
  });

  test('wrong password cannot read the archive', () async {
    final LocalBackupArchiveStore store = LocalBackupArchiveStore();
    final String path = '${outDir.path}/backup2.zip';
    await store.writeBackup(
      trees: [makeTree('t2', 'T2')],
      media: const <String, Uint8List>{},
      password: 'secret',
      destinationPath: path,
    );

    final Uint8List zipBytes = await File(path).readAsBytes();
    expect(() {
      final Archive a = ZipDecoder().decodeBytes(zipBytes, password: 'wrong');
      // Force decryption/decompression of an entry.
      return a.files.first.content;
    }, throwsA(anything));
  });

  test('empty password is rejected', () async {
    final LocalBackupArchiveStore store = LocalBackupArchiveStore();
    expect(
      () => store.writeBackup(
        trees: const <FamilyTree>[],
        media: const <String, Uint8List>{},
        password: '',
        destinationPath: '${outDir.path}/x.zip',
      ),
      throwsA(anything),
    );
  });

  test('media bytes are stored verbatim', () async {
    final LocalBackupArchiveStore store = LocalBackupArchiveStore();
    final String path = '${outDir.path}/backup3.zip';
    final Uint8List payload = bytes(7, 64);
    await store.writeBackup(
      trees: const <FamilyTree>[],
      media: <String, Uint8List>{'r': payload},
      password: 'pw',
      destinationPath: path,
    );
    final Archive archive = ZipDecoder().decodeBytes(
      await File(path).readAsBytes(),
      password: 'pw',
    );
    final ArchiveFile mediaFile = archive.files.firstWhere(
      (f) => f.name == 'media/r.bin',
    );
    expect(mediaFile.content, payload);
  });

  test('no temporary files remain', () async {
    final LocalBackupArchiveStore store = LocalBackupArchiveStore();
    final String path = '${outDir.path}/backup4.zip';
    await store.writeBackup(
      trees: const <FamilyTree>[],
      media: const <String, Uint8List>{},
      password: 'pw',
      destinationPath: path,
    );
    final List<FileSystemEntity> leftovers = await outDir
        .list(recursive: true)
        .where((e) => e.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });
}
