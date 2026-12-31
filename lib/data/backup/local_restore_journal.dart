import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/family/family_tree.dart';
import '../../domain/ports/family_repository.dart';
import '../../domain/ports/media_store.dart';
import '../../domain/ports/restore_journal.dart';

/// File-based restore journal stored under the application documents
/// directory. Recovery removes only media refs that are not referenced by any
/// persisted tree after the (possibly interrupted) restore.
class LocalRestoreJournal implements RestoreJournal {
  LocalRestoreJournal(Directory directory)
    : _directory = directory,
      _file = File(p.join(directory.path, 'nasab_restore_journal.json'));

  factory LocalRestoreJournal.atPath(String directoryPath) =>
      LocalRestoreJournal(Directory(directoryPath));

  final Directory _directory;
  final File _file;

  Future<List<String>> _readRefs() async {
    if (!await _file.exists()) {
      return <String>[];
    }
    try {
      final dynamic decoded = jsonDecode(await _file.readAsString());
      if (decoded is Map<String, dynamic> &&
          decoded['mediaRefs'] is List<dynamic>) {
        return (decoded['mediaRefs'] as List<dynamic>)
            .whereType<String>()
            .toList();
      }
    } catch (_) {
      // A corrupt journal is cleared below; database truth still decides what
      // media to keep during recovery.
    }
    return <String>[];
  }

  Future<void> _writeRefs(List<String> refs) async {
    if (!await _directory.exists()) {
      await _directory.create(recursive: true);
    }
    final File temp = File(
      '${_file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await temp.writeAsString(
        jsonEncode(<String, dynamic>{'mediaRefs': refs}),
        flush: true,
      );
      if (await _file.exists()) {
        await _file.delete();
      }
      await temp.rename(_file.path);
    } catch (_) {
      if (await temp.exists()) {
        await temp.delete();
      }
      rethrow;
    }
  }

  @override
  Future<void> begin() async {
    await _writeRefs(<String>[]);
  }

  @override
  Future<void> recordMediaRef(String ref) async {
    final List<String> refs = await _readRefs();
    if (!refs.contains(ref)) {
      refs.add(ref);
      await _writeRefs(refs);
    }
  }

  @override
  Future<void> clear() async {
    if (await _file.exists()) {
      await _file.delete();
    }
  }

  @override
  Future<void> recover({
    required FamilyRepository repository,
    required MediaStore mediaStore,
  }) async {
    if (!await _file.exists()) {
      return;
    }
    final List<String> journalRefs = await _readRefs();
    final Set<String> referenced = <String>{};
    final List<FamilyTreeId> ids = await repository.listTreeIds();
    for (final FamilyTreeId id in ids) {
      final FamilyTree? tree = await repository.loadTree(id);
      if (tree == null) continue;
      for (final person in tree.people) {
        final String? ref = person.photoRef;
        if (ref != null && ref.isNotEmpty) {
          referenced.add(ref);
        }
      }
      for (final record in tree.mergeRecords) {
        referenced.addAll(record.referencedPhotoRefs);
      }
    }
    for (final String ref in journalRefs) {
      if (!referenced.contains(ref)) {
        try {
          await mediaStore.delete(ref);
        } catch (_) {
          // Recovery is best-effort per reference.
        }
      }
    }
    await clear();
  }
}
