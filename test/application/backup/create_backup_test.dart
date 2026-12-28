import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nasab/application/backup/create_backup.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/domain/ports/media_store.dart';

class _FakeRepo implements FamilyRepository {
  _FakeRepo(this.trees);
  final List<FamilyTree> trees;
  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async {
    for (final FamilyTree t in trees) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Future<void> saveTree(FamilyTree tree) async {}
  @override
  Future<List<FamilyTreeId>> listTreeIds() async =>
      trees.map((t) => t.id).toList();
  @override
  Future<void> deleteTree(FamilyTreeId id) async {}
}

class _FakeMedia implements MediaStore {
  _FakeMedia(this.bytesByRef);
  final Map<String, Uint8List> bytesByRef;
  int loadCount = 0;
  @override
  Future<String> store(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) async => 'x';
  @override
  Future<Uint8List?> load(String ref) async {
    loadCount++;
    return bytesByRef[ref];
  }

  @override
  Future<Uint8List?> thumbnail(String ref, {int size = 128}) async => null;
  @override
  Future<void> delete(String ref) async {}
  @override
  Future<void> retain(String ref) async {}
  @override
  Future<void> release(String ref) async {}
  @override
  Future<int> referenceCount(String ref) async => 0;
}

void main() {
  test(
    'creates a consistent snapshot even if media changes afterwards',
    () async {
      final Person p = Person(
        id: PersonId('p1'),
        displayName: 'P',
        photoRef: 'photo1',
      );
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('t1'),
        name: 'T',
        people: [p],
      );
      final Uint8List originalBytes = Uint8List.fromList(
        List<int>.filled(8, 1),
      );
      final Map<String, Uint8List> mediaMap = <String, Uint8List>{
        'photo1': originalBytes,
      };
      final _FakeMedia media = _FakeMedia(mediaMap);
      final _FakeRepo repo = _FakeRepo([tree]);
      final LocalBackupArchiveStore archive = LocalBackupArchiveStore();
      final CreateBackup useCase = CreateBackup(
        repository: repo,
        mediaStore: media,
        backupStore: archive,
      );

      final ioDir = await Directory.systemTemp.createTemp('nasab_cb_');
      final String path = '${ioDir.path}/backup.zip';
      final CreateBackupResult result = await useCase.create(
        password: 'pw',
        destinationPath: path,
      );
      expect(result.treeCount, 1);
      expect(result.mediaCount, 1);

      // Simulate image edit after snapshot: change underlying bytes.
      mediaMap['photo1'] = Uint8List.fromList(List<int>.filled(8, 9));

      // Verify archive still has original bytes.
      final Uint8List zipBytes = await File(path).readAsBytes();
      final Archive archiveObj = ZipDecoder().decodeBytes(
        zipBytes,
        password: 'pw',
      );
      final ArchiveFile mediaFile = archiveObj.files.firstWhere(
        (f) => f.name == 'media/photo1.bin',
      );
      expect(mediaFile.content, originalBytes);
      await ioDir.delete(recursive: true);
    },
  );
}
