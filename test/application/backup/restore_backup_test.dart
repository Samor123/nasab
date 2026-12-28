import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:nasab/application/backup/restore_backup.dart';

import 'package:nasab/domain/backup/backup_snapshot.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/ports/backup_reader.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/domain/ports/media_store.dart';

class _FakeRepo implements FamilyRepository {
  _FakeRepo([this.trees = const <FamilyTree>[]]);
  final List<FamilyTree> trees;
  final List<FamilyTree> saved = <FamilyTree>[];
  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async {
    for (final FamilyTree t in trees) {
      if (t.id == id) return t;
    }
    for (final FamilyTree t in saved) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Future<void> saveTree(FamilyTree tree) async {
    saved.add(tree);
  }

  @override
  Future<List<FamilyTreeId>> listTreeIds() async =>
      trees.map((t) => t.id).toList();
  @override
  Future<void> deleteTree(FamilyTreeId id) async {}
}

class _FakeMedia implements MediaStore {
  final List<Uint8List> stored = <Uint8List>[];
  @override
  Future<String> store(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) async {
    stored.add(bytes);
    return 'newref_${stored.length}';
  }

  @override
  Future<Uint8List?> load(String ref) async => null;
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

class _FakeReader implements BackupReader {
  _FakeReader(this.snapshot);
  final BackupSnapshot snapshot;
  @override
  Future<BackupSnapshot> readBackup({
    required String sourcePath,
    required String password,
  }) async {
    return snapshot;
  }
}

void main() {
  test('restores trees and media from a snapshot', () async {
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
    final Uint8List originalBytes = Uint8List.fromList(List<int>.filled(8, 1));
    final BackupSnapshot snapshot = BackupSnapshot(
      formatVersion: 1,
      treeIds: ['t1'],
      treeNames: {'t1': 'T'},
      trees: [tree],
      media: {'photo1': originalBytes},
      mediaSizes: {'photo1': 8},
    );
    final _FakeRepo repo = _FakeRepo();
    final _FakeMedia media = _FakeMedia();
    final RestoreBackup useCase = RestoreBackup(
      backupReader: _FakeReader(snapshot),
      repository: repo,
      mediaStore: media,
    );
    final ioDir = await Directory.systemTemp.createTemp('nasab_restore_');
    final result = await useCase.restore(
      sourcePath: '${ioDir.path}/x.zip',
      password: 'pw',
    );
    expect(result.treeCount, 1);
    expect(result.mediaCount, 1);
    expect(repo.saved.length, 1);
    expect(repo.saved.first.people.first.photoRef, 'newref_1');
    await ioDir.delete(recursive: true);
  });

  test('collision throws before writing', () async {
    final FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('t1'),
      name: 'T',
      people: [],
    );
    final BackupSnapshot snapshot = BackupSnapshot(
      formatVersion: 1,
      treeIds: ['t1'],
      treeNames: {'t1': 'T'},
      trees: [tree],
      media: const <String, Uint8List>{},
      mediaSizes: const <String, int>{},
    );
    final _FakeRepo repo = _FakeRepo([tree]);
    final _FakeMedia media = _FakeMedia();
    final RestoreBackup useCase = RestoreBackup(
      backupReader: _FakeReader(snapshot),
      repository: repo,
      mediaStore: media,
    );
    final ioDir = await Directory.systemTemp.createTemp('nasab_restore2_');
    expect(
      () => useCase.restore(sourcePath: '${ioDir.path}/x.zip', password: 'pw'),
      throwsA(anything),
    );
    expect(repo.saved, isEmpty);
    expect(media.stored, isEmpty);
    await ioDir.delete(recursive: true);
  });

  test('empty password throws', () async {
    final RestoreBackup useCase = RestoreBackup(
      backupReader: _FakeReader(
        BackupSnapshot(
          formatVersion: 1,
          treeIds: const [],
          treeNames: const {},
          trees: const [],
          media: const {},
          mediaSizes: const {},
        ),
      ),
      repository: _FakeRepo(),
      mediaStore: _FakeMedia(),
    );
    final ioDir = await Directory.systemTemp.createTemp('nasab_restore3_');
    expect(
      () => useCase.restore(sourcePath: '${ioDir.path}/x.zip', password: ''),
      throwsA(anything),
    );
    await ioDir.delete(recursive: true);
  });
}
