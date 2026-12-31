import 'dart:typed_data';

import '../../domain/backup/backup_errors.dart';
import '../../domain/backup/forbidden_union_gate.dart';
import '../../domain/backup/backup_preview.dart';
import '../../domain/backup/backup_snapshot.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';
import '../../domain/ports/atomic_family_repository.dart';
import '../../domain/ports/backup_reader.dart';
import '../../domain/ports/backup_store.dart';
import '../../domain/ports/family_repository.dart';
import '../../domain/ports/media_store.dart';
import '../../domain/ports/restore_journal.dart';

/// How an archive tree whose id already exists locally is handled.
enum RestoreConflictMode { restoreAsNewId, replaceExisting }

/// Result of a successful restore operation.
class RestoreBackupResult {
  const RestoreBackupResult({
    required this.treeCount,
    required this.personCount,
    required this.mediaCount,
    required this.restoredTreeIds,
  });

  final int treeCount;
  final int personCount;
  final int mediaCount;
  final List<FamilyTreeId> restoredTreeIds;
}

/// Orchestrates a staged, atomic restore of explicitly selected trees from a
/// portable backup archive.
///
/// The archive is fully read and validated into memory first; only when that
/// succeeds are any trees or media written. Default restore creates fresh tree
/// identifiers so local data is never overwritten. Replacing an existing tree
/// requires the exact local tree name and a verified durable pre-restore copy.
class RestoreBackup {
  RestoreBackup({
    BackupReader? backupReader,
    BackupReader? reader,
    required this._repository,
    required this._mediaStore,
    this._journal,
    this._backupStore,
    this._preRestoreDirectoryPath,
  }) : _reader = (backupReader ?? reader)!;

  final BackupReader _reader;
  final FamilyRepository _repository;
  final MediaStore _mediaStore;
  final RestoreJournal? _journal;
  final BackupStore? _backupStore;
  final String? _preRestoreDirectoryPath;

  Future<BackupPreview> preview({
    required String sourcePath,
    String? password,
  }) async {
    if (sourcePath.isEmpty) {
      throw ArgumentError('sourcePath must not be empty');
    }
    final BackupSnapshot snapshot = await _reader.readBackup(
      sourcePath: sourcePath,
      password: password,
    );
    final List<BackupTreePreview> trees = <BackupTreePreview>[];
    for (final FamilyTree tree in snapshot.trees) {
      final FamilyTree? local = await _repository.loadTree(tree.id);
      trees.add(
        BackupTreePreview(
          id: tree.id.value,
          name: tree.name,
          personCount: tree.people.length,
          linkCount: tree.parentLinks.length,
          unionCount: tree.unions.length,
          claimCount: tree.claims.length,
          existsLocally: local != null,
        ),
      );
    }
    return BackupPreview(
      formatVersion: snapshot.formatVersion,
      checksum: snapshot.checksum,
      trees: List<BackupTreePreview>.unmodifiable(trees),
      mediaCount: snapshot.media.length,
    );
  }

  Future<RestoreBackupResult> restore({
    required String sourcePath,
    String? password,
    List<FamilyTreeId> selectedTreeIds = const <FamilyTreeId>[],
    bool includeAllTrees = false,
    RestoreConflictMode conflictMode = RestoreConflictMode.restoreAsNewId,
    Map<String, String> replaceConfirmations = const <String, String>{},
  }) async {
    if (sourcePath.isEmpty) {
      throw ArgumentError('sourcePath must not be empty');
    }
    if (!includeAllTrees && selectedTreeIds.isEmpty) {
      throw const BackupSelectionRequiredException();
    }

    // Stage 1: read and validate the entire archive before any write.
    final BackupSnapshot snapshot = await _reader.readBackup(
      sourcePath: sourcePath,
      password: password,
    );

    final List<FamilyTree> selected;
    if (includeAllTrees) {
      selected = snapshot.trees;
    } else {
      final Map<String, FamilyTree> byId = <String, FamilyTree>{
        for (final FamilyTree tree in snapshot.trees) tree.id.value: tree,
      };
      final List<FamilyTree> chosen = <FamilyTree>[];
      final Set<String> seen = <String>{};
      for (final FamilyTreeId id in selectedTreeIds) {
        if (!seen.add(id.value)) continue;
        final FamilyTree? tree = byId[id.value];
        if (tree == null) {
          throw BackupSelectedTreeMissingException(id.value);
        }
        chosen.add(tree);
      }
      selected = chosen;
    }
    if (selected.isEmpty) {
      throw const BackupSelectionRequiredException();
    }

    // Defense in depth: re-run the full forbidden-union gate on selected trees
    // before any durable write, even when an injected reader is used.
    const ForbiddenUnionGate().validateTrees(selected);

    // Stage 2: plan identifiers and verify replace confirmation.
    final Set<String> existingIds = (await _repository.listTreeIds())
        .map((FamilyTreeId id) => id.value)
        .toSet();
    final List<FamilyTree> replacedLocalTrees = <FamilyTree>[];
    final Map<String, String> targetIds = <String, String>{};
    final Set<String> usedIds = <String>{...existingIds, ...snapshot.treeIds};
    for (final FamilyTree tree in selected) {
      final String archiveId = tree.id.value;
      if (conflictMode == RestoreConflictMode.restoreAsNewId) {
        final String fresh = _freshId(archiveId, usedIds);
        usedIds.add(fresh);
        targetIds[archiveId] = fresh;
      } else {
        final FamilyTree? local = await _repository.loadTree(tree.id);
        if (local != null) {
          final String? confirmation = replaceConfirmations[archiveId];
          if (confirmation != local.name) {
            throw BackupReplaceConfirmationException(archiveId);
          }
          replacedLocalTrees.add(local);
        }
        targetIds[archiveId] = archiveId;
      }
    }

    // Stage 3: fail-closed durable pre-restore copy before any write.
    if (replacedLocalTrees.isNotEmpty) {
      await _writePreRestoreCopy(replacedLocalTrees);
    }

    // Stage 4: store only media referenced by the selected trees, journaling
    // every new reference so an interrupted restore can be recovered.
    final Set<String> neededRefs = <String>{};
    for (final FamilyTree tree in selected) {
      for (final Person person in tree.people) {
        final String? ref = person.photoRef;
        if (ref != null && ref.isNotEmpty && snapshot.media.containsKey(ref)) {
          neededRefs.add(ref);
        }
      }
      for (final record in tree.mergeRecords) {
        for (final String ref in record.referencedPhotoRefs) {
          if (snapshot.media.containsKey(ref)) {
            neededRefs.add(ref);
          }
        }
      }
    }

    final List<String> storedNewRefs = <String>[];
    final Map<String, String> refMap = <String, String>{};
    try {
      await _journal?.begin();
      for (final String ref in neededRefs) {
        final Uint8List bytes = snapshot.media[ref]!;
        final String newRef = await _mediaStore.store(bytes);
        storedNewRefs.add(newRef);
        refMap[ref] = newRef;
        await _journal?.recordMediaRef(newRef);
      }
    } catch (error) {
      await _rollbackStoredMedia(storedNewRefs);
      await _clearJournal();
      throw BackupRestoreFailedException(error);
    }

    // Stage 5: remap photo references, clear missing ones and persist all
    // restored trees in one atomic transaction (or roll back on failure).
    final List<FamilyTree> restoredTrees = <FamilyTree>[];
    try {
      for (final FamilyTree tree in selected) {
        final List<Person> people = tree.people.map((Person person) {
          final String? ref = person.photoRef;
          if (ref == null || ref.isEmpty) {
            return person;
          }
          final String? newRef = refMap[ref];
          if (newRef != null) {
            return person.copyWith(photoRef: newRef);
          }
          return person.copyWith(clearPhotoRef: true);
        }).toList();

        restoredTrees.add(
          FamilyTree.fromParts(
            id: FamilyTreeId(targetIds[tree.id.value]!),
            name: tree.name,
            ownerId: tree.ownerId,
            people: people,
            parentLinks: tree.parentLinks,
            unions: tree.unions,
            breastfeedingLinks: tree.breastfeedingLinks,
            claims: tree.claims,
            duplicateSuspicions: tree.duplicateSuspicions,
            mergeRecords: tree.mergeRecords
                .map(
                  (record) => record.mapPhotoRef((String ref) => refMap[ref]),
                )
                .toList(growable: false),
          ),
        );
      }

      final Object maybeAtomic = _repository;
      if (maybeAtomic is AtomicFamilyRepository) {
        await maybeAtomic.saveTreesAtomically(restoredTrees);
      } else {
        for (final FamilyTree tree in restoredTrees) {
          await _repository.saveTree(tree);
        }
      }
    } catch (error) {
      await _rollbackStoredMedia(storedNewRefs);
      await _clearJournal();
      throw BackupRestoreFailedException(error);
    }

    await _clearJournal();

    // Stage 6: release old media references of replaced trees that are no
    // longer referenced anywhere locally.
    if (replacedLocalTrees.isNotEmpty) {
      await _releaseReplacedMedia(replacedLocalTrees);
    }

    int personCount = 0;
    for (final FamilyTree tree in restoredTrees) {
      personCount += tree.people.length;
    }
    return RestoreBackupResult(
      treeCount: restoredTrees.length,
      personCount: personCount,
      mediaCount: refMap.length,
      restoredTreeIds: restoredTrees
          .map((FamilyTree t) => t.id)
          .toList(growable: false),
    );
  }

  Future<void> _writePreRestoreCopy(List<FamilyTree> localTrees) async {
    final BackupStore? store = _backupStore;
    final String? directoryPath = _preRestoreDirectoryPath;
    if (store == null || directoryPath == null || directoryPath.isEmpty) {
      throw const BackupPreRestoreCopyException();
    }
    try {
      final Map<String, Uint8List> media = <String, Uint8List>{};
      final Set<String> refs = <String>{};
      for (final FamilyTree tree in localTrees) {
        for (final Person person in tree.people) {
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
      final String separator = directoryPath.contains('\\') ? '\\' : '/';
      final String destination =
          '$directoryPath$separator'
          'pre-restore-${DateTime.now().toUtc().microsecondsSinceEpoch}.zip';
      await store.writeBackup(
        trees: localTrees,
        media: media,
        destinationPath: destination,
      );
    } on BackupPreRestoreCopyException {
      rethrow;
    } catch (error) {
      throw BackupPreRestoreCopyException(error);
    }
  }

  Future<void> _rollbackStoredMedia(List<String> storedNewRefs) async {
    for (final String ref in storedNewRefs.reversed) {
      try {
        await _mediaStore.delete(ref);
      } catch (_) {
        // Best-effort rollback; journal recovery covers remaining refs.
      }
    }
  }

  Future<void> _clearJournal() async {
    try {
      await _journal?.clear();
    } catch (_) {
      // Clearing the journal is best-effort after rollback/commit.
    }
  }

  Future<void> _releaseReplacedMedia(List<FamilyTree> replaced) async {
    final Set<String> oldRefs = <String>{};
    for (final FamilyTree tree in replaced) {
      for (final Person person in tree.people) {
        final String? ref = person.photoRef;
        if (ref != null && ref.isNotEmpty) {
          oldRefs.add(ref);
        }
      }
      for (final record in tree.mergeRecords) {
        oldRefs.addAll(record.referencedPhotoRefs);
      }
    }
    if (oldRefs.isEmpty) return;
    final Set<String> stillReferenced = <String>{};
    final List<FamilyTreeId> ids = await _repository.listTreeIds();
    for (final FamilyTreeId id in ids) {
      final FamilyTree? tree = await _repository.loadTree(id);
      if (tree == null) continue;
      for (final Person person in tree.people) {
        final String? ref = person.photoRef;
        if (ref != null && ref.isNotEmpty) {
          stillReferenced.add(ref);
        }
      }
      for (final record in tree.mergeRecords) {
        stillReferenced.addAll(record.referencedPhotoRefs);
      }
    }
    for (final String ref in oldRefs) {
      if (stillReferenced.contains(ref)) continue;
      try {
        await _mediaStore.release(ref);
      } catch (_) {
        // Releasing old references is best-effort after the commit succeeded.
      }
    }
  }

  static String _freshId(String base, Set<String> used) {
    String candidate = '$base-restored';
    int suffix = 2;
    while (used.contains(candidate)) {
      candidate = '$base-restored-$suffix';
      suffix += 1;
    }
    return candidate;
  }
}
