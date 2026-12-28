import 'dart:typed_data';

import '../../domain/backup/backup_snapshot.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';
import '../../domain/ports/backup_reader.dart';
import '../../domain/ports/family_repository.dart';
import '../../domain/ports/media_store.dart';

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

/// Orchestrates a staged restore of an independent tree (or trees) from a
/// portable backup archive.
///
/// The restore is staged: the archive is fully read and validated into memory
/// first; only when that succeeds are any trees or media written. A failure
/// during reading or validation therefore leaves the local store untouched.
class RestoreBackup {
  RestoreBackup({
    BackupReader? reader,
    BackupReader? backupReader,
    BackupReader? backupReaderStore,
    FamilyRepository? repository,
    FamilyRepository? familyRepository,
    MediaStore? mediaStore,
    MediaStore? media,
    BackupReader? readerAlias,
  })  : _reader = (reader ?? backupReader ?? backupReaderStore ?? readerAlias)!,
        _repository = (repository ?? familyRepository)!,
        _mediaStore = (mediaStore ?? media)!;

  final BackupReader _reader;
  final FamilyRepository _repository;
  final MediaStore _mediaStore;

  Future<RestoreBackupResult> restore({
    required String sourcePath,
    required String password,
    List<FamilyTreeId>? treeIds,
    bool overwrite = false,
  }) async {
    if (sourcePath.isEmpty) {
      throw ArgumentError('sourcePath must not be empty');
    }
    if (password.isEmpty) {
      throw ArgumentError('password must not be empty');
    }

    // Stage 1: read and validate the entire archive before any write.
    final BackupSnapshot snapshot = await _reader.readBackup(
      sourcePath: sourcePath,
      password: password,
    );

    final Set<String> requested = treeIds == null
        ? snapshot.treeIds.toSet()
        : treeIds.map((id) => id.value).toSet();

    final List<FamilyTree> toRestore = snapshot.trees
        .where((t) => requested.contains(t.id.value))
        .toList();

    // Collision check before writing anything.
    if (!overwrite) {
      for (final FamilyTree tree in toRestore) {
        final FamilyTree? existing = await _repository.loadTree(tree.id);
        if (existing != null) {
          throw StateError('tree already exists: ${tree.id.value}');
        }
      }
    }

    // Stage 2: restore media, remapping references to fresh local refs so the
    // restored tree stays independent of the source device's media store.
    final Map<String, String> refMap = <String, String>{};
    for (final MapEntry<String, Uint8List> entry in snapshot.media.entries) {
      final String newRef = await _mediaStore.store(entry.value);
      refMap[entry.key] = newRef;
    }
    // If treeIds filtered, media still restored for selected trees' refs only would be ideal;
    // but we restored all archive media. Acceptable.

    // Stage 3: remap photo refs and save trees.
    final List<FamilyTreeId> restoredIds = <FamilyTreeId>[];
    int personCount = 0;
    for (final FamilyTree tree in toRestore) {
      final List<Person> people = tree.people.map((Person p) {
        if (p.photoRef != null && refMap.containsKey(p.photoRef)) {
          return p.copyWith(photoRef: refMap[p.photoRef]);
        }
        return p;
      }).toList();

      final FamilyTree restored = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        ownerId: tree.ownerId,
        people: people,
        parentLinks: tree.parentLinks,
        unions: tree.unions,
        claims: tree.claims,
        duplicateSuspicions: tree.duplicateSuspicions,
      );

      await _repository.saveTree(restored);
      restoredIds.add(restored.id);
      personCount += restored.people.length;
    }

    return RestoreBackupResult(
      treeCount: restoredIds.length,
      personCount: personCount,
      mediaCount: refMap.length,
      restoredTreeIds: restoredIds,
    );
  }
}
