import 'dart:typed_data';

import '../../domain/backup/backup_errors.dart';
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

/// Orchestrates a consistent, point-in-time, passwordless backup of explicitly
/// selected trees (or all trees only when explicitly requested) and their
/// referenced media.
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
    required String destinationPath,
    List<FamilyTreeId> selectedTreeIds = const <FamilyTreeId>[],
    bool includeAllTrees = false,
  }) async {
    if (destinationPath.isEmpty) {
      throw ArgumentError('destinationPath must not be empty');
    }
    if (!includeAllTrees && selectedTreeIds.isEmpty) {
      throw const BackupSelectionRequiredException();
    }

    // 1. Resolve the requested set of trees.
    final List<FamilyTree> trees = <FamilyTree>[];
    if (includeAllTrees) {
      final List<FamilyTreeId> ids = await _repository.listTreeIds();
      for (final FamilyTreeId id in ids) {
        final FamilyTree? tree = await _repository.loadTree(id);
        if (tree != null) {
          trees.add(tree);
        }
      }
    } else {
      final Set<String> seen = <String>{};
      for (final FamilyTreeId id in selectedTreeIds) {
        if (!seen.add(id.value)) continue;
        final FamilyTree? tree = await _repository.loadTree(id);
        if (tree == null) {
          throw BackupSelectedTreeMissingException(id.value);
        }
        trees.add(tree);
      }
    }
    if (trees.isEmpty) {
      throw const BackupSelectionRequiredException();
    }

    // 2. Freeze media bytes referenced by the selected trees only.
    final Map<String, Uint8List> media = <String, Uint8List>{};
    final Set<String> refs = <String>{};
    for (final FamilyTree tree in trees) {
      for (final person in tree.people) {
        final String? ref = person.photoRef;
        if (ref != null && ref.isNotEmpty) {
          refs.add(ref);
        }
      }
      for (final record in tree.mergeRecords) {
        refs.addAll(record.referencedPhotoRefs);
      }
    }
    for (final String ref in refs) {
      final Uint8List? bytes = await _mediaStore.load(ref);
      if (bytes != null) {
        media[ref] = bytes;
      }
    }

    // 3. Write the frozen snapshot (passwordless format v2).
    await _backupStore.writeBackup(
      trees: trees,
      media: media,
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
