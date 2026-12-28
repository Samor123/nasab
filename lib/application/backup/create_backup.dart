import 'dart:typed_data';

import '../../domain/family/family_tree.dart';
import '../../domain/ports/backup_store.dart';
import '../../domain/ports/family_repository.dart';
import '../../domain/ports/media_store.dart';

/// Result of a successful backup creation.
class CreateBackupResult {
  const CreateBackupResult({
    required this.destinationPath,
    required this.treeCount,
    required this.personCount,
    required this.mediaCount,
  });

  final String destinationPath;
  final int treeCount;
  final int personCount;
  final int mediaCount;
}

/// Orchestrates a consistent, point-in-time backup of all (or selected) trees
/// and their referenced media.
///
/// The use case freezes the snapshot (trees + media bytes) before any writing
/// happens, so a later edit to a photo or person cannot leak into the archive.
class CreateBackup {
  CreateBackup({
    required this._repository,
    required this._mediaStore,
    required this._backupStore,
  });

  final FamilyRepository _repository;
  final MediaStore _mediaStore;
  final BackupStore _backupStore;

  Future<CreateBackupResult> create({
    required String password,
    required String destinationPath,
    List<FamilyTreeId>? treeIds,
  }) async {
    if (password.isEmpty) {
      throw ArgumentError('password must not be empty');
    }
    if (destinationPath.isEmpty) {
      throw ArgumentError('destinationPath must not be empty');
    }

    // 1. Resolve the set of trees to back up.
    final List<FamilyTreeId> ids =
        treeIds ?? await _repository.listTreeIds();

    // 2. Load every tree first (no writes yet).
    final List<FamilyTree> trees = <FamilyTree>[];
    for (final FamilyTreeId id in ids) {
      final FamilyTree? tree = await _repository.loadTree(id);
      if (tree != null) {
        trees.add(tree);
      }
    }

    // 3. Freeze media bytes: capture every referenced photo up front so that
    //    an edit performed while the archive is being written cannot change the
    //    snapshot. Unknown references are skipped (no bytes to store).
    final Map<String, Uint8List> media = <String, Uint8List>{};
    final Set<String> refs = <String>{};
    for (final FamilyTree tree in trees) {
      for (final person in tree.people) {
        if (person.photoRef != null && person.photoRef!.isNotEmpty) {
          refs.add(person.photoRef!);
        }
      }
    }
    for (final String ref in refs) {
      final Uint8List? bytes = await _mediaStore.load(ref);
      if (bytes != null) {
        media[ref] = bytes;
      }
    }

    // 4. Write the frozen snapshot.
    await _backupStore.writeBackup(
      trees: trees,
      media: media,
      password: password,
      destinationPath: destinationPath,
    );

    int personCount = 0;
    for (final FamilyTree t in trees) {
      personCount += t.people.length;
    }

    return CreateBackupResult(
      destinationPath: destinationPath,
      treeCount: trees.length,
      personCount: personCount,
      mediaCount: media.length,
    );
  }
}
