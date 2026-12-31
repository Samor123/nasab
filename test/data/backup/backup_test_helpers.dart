import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:nasab/data/backup/backup_manifest.dart';
import 'package:nasab/data/backup/backup_serializer.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/ports/atomic_family_repository.dart';
import 'package:nasab/domain/ports/backup_store.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/domain/ports/media_store.dart';
import 'package:nasab/domain/ports/restore_journal.dart';

Uint8List patternBytes(int seed, int length) =>
    Uint8List.fromList(List<int>.generate(length, (i) => (seed + i) & 0xff));

FamilyTree makeTree(
  String id,
  String name, {
  List<Person> people = const <Person>[],
}) => FamilyTree.fromParts(id: FamilyTreeId(id), name: name, people: people);

Map<String, dynamic> legacyManifestJson({
  required List<FamilyTree> trees,
  required Map<String, Uint8List> media,
  int formatVersion = 1,
  Map<String, int>? mediaSizeOverride,
}) {
  int personCount = 0;
  int linkCount = 0;
  int unionCount = 0;
  int claimCount = 0;
  for (final FamilyTree tree in trees) {
    personCount += tree.people.length;
    linkCount += tree.parentLinks.length;
    unionCount += tree.unions.length;
    claimCount += tree.claims.length;
  }
  return <String, dynamic>{
    'formatVersion': formatVersion,
    'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
    'appVersion': '1.0.0+1',
    'treeIds': trees.map((FamilyTree t) => t.id.value).toList(),
    'treeNames': <String, String>{
      for (final FamilyTree t in trees) t.id.value: t.name,
    },
    'mediaRefs': media.keys.toList(),
    'mediaSizes':
        mediaSizeOverride ??
        <String, int>{
          for (final MapEntry<String, Uint8List> e in media.entries)
            e.key: e.value.length,
        },
    'personCount': personCount,
    'linkCount': linkCount,
    'unionCount': unionCount,
    'claimCount': claimCount,
  };
}

/// Writes an old format-v1 archive using the old layout:
/// `manifest.json` / `trees/<id>.json` / `media/<ref>.bin` with no checksum.
/// A null [password] writes an unencrypted legacy archive.
Future<String> writeLegacyV1Archive({
  required String path,
  required String? password,
  required List<FamilyTree> trees,
  Map<String, Uint8List> media = const <String, Uint8List>{},
  int formatVersion = 1,
  Map<String, int>? mediaSizeOverride,
}) async {
  const BackupSerializer serializer = BackupSerializer();
  final Map<String, dynamic> manifest = legacyManifestJson(
    trees: trees,
    media: media,
    formatVersion: formatVersion,
    mediaSizeOverride: mediaSizeOverride,
  );
  final List<int> manifestBytes = utf8.encode(jsonEncode(manifest));
  final Archive archive = Archive();
  archive.addFile(
    ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
  );
  for (final FamilyTree tree in trees) {
    final List<int> bytes = utf8.encode(
      jsonEncode(serializer.serializeTree(tree)),
    );
    archive.addFile(
      ArchiveFile('trees/${tree.id.value}.json', bytes.length, bytes),
    );
  }
  for (final MapEntry<String, Uint8List> entry in media.entries) {
    archive.addFile(
      ArchiveFile('media/${entry.key}.bin', entry.value.length, entry.value),
    );
  }
  final Uint8List bytes = ZipEncoder(password: password).encodeBytes(archive);
  final File file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes, flush: true);
  return path;
}

/// Writes an unencrypted zip from raw entries, for malformed/tampered fixtures.
Future<String> writeRawZip({
  required String path,
  required Map<String, List<int>> entries,
}) async {
  final Archive archive = Archive();
  for (final MapEntry<String, List<int>> entry in entries.entries) {
    archive.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
  }
  final Uint8List bytes = ZipEncoder().encodeBytes(archive);
  final File file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes, flush: true);
  return path;
}

/// Writes an unencrypted ZIP with a duplicated entry name by constructing the
/// central directory manually (archive's Archive.add replaces duplicates).
Future<String> writeDuplicateEntryZip({
  required String path,
  required String name,
  required List<int> first,
  required List<int> second,
  Map<String, List<int>> others = const <String, List<int>>{},
}) async {
  final List<(String, List<int>)> entries = <(String, List<int>)>[
    ...others.entries.map((MapEntry<String, List<int>> e) => (e.key, e.value)),
    (name, first),
    (name, second),
  ];
  final BytesBuilder out = BytesBuilder();
  final List<(String, List<int>, int, int)> records =
      <(String, List<int>, int, int)>[];
  void u16(int v) => out.add(<int>[v & 0xff, (v >> 8) & 0xff]);
  void u32(int v) => out.add(<int>[
    v & 0xff,
    (v >> 8) & 0xff,
    (v >> 16) & 0xff,
    (v >> 24) & 0xff,
  ]);
  for (final (String entryName, List<int> data) in entries) {
    final List<int> nameBytes = utf8.encode(entryName);
    final int crc = _crc32(data);
    final int localOffset = out.length;
    u32(0x04034b50);
    u16(20);
    u16(0x0800);
    u16(0);
    u16(0);
    u16(0);
    u32(crc);
    u32(data.length);
    u32(data.length);
    u16(nameBytes.length);
    u16(0);
    out.add(nameBytes);
    out.add(data);
    records.add((entryName, nameBytes, crc, localOffset));
    // Store data length separately via record tuple extension below.
    records[records.length - 1] = (
      entryName,
      <int>[...nameBytes, data.length],
      crc,
      localOffset,
    );
  }
  final int centralStart = out.length;
  for (final (_, List<int> nameAndSize, int crc, int offset) in records) {
    final int nameLen = nameAndSize.length - 1;
    final int dataLen = nameAndSize.last;
    u32(0x02014b50);
    u16(20);
    u16(20);
    u16(0x0800);
    u16(0);
    u16(0);
    u16(0);
    u32(crc);
    u32(dataLen);
    u32(dataLen);
    u16(nameLen);
    u16(0);
    u16(0);
    u16(0);
    u16(0);
    u32(0);
    u32(offset);
    out.add(nameAndSize.sublist(0, nameLen));
  }
  final int centralSize = out.length - centralStart;
  u32(0x06054b50);
  u16(0);
  u16(0);
  u16(records.length);
  u16(records.length);
  u32(centralSize);
  u32(centralStart);
  u16(0);
  final File file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(out.toBytes(), flush: true);
  return path;
}

int _crc32(List<int> data) {
  int crc = 0xffffffff;
  for (final int byte in data) {
    crc ^= byte;
    for (int i = 0; i < 8; i++) {
      if ((crc & 1) != 0) {
        crc = (crc >> 1) ^ 0xedb88320;
      } else {
        crc >>= 1;
      }
    }
  }
  return (crc ^ 0xffffffff) & 0xffffffff;
}

/// Re-encodes a zip, replacing/appending/removing entries.
Future<String> rewriteZip({
  required String sourcePath,
  required String destinationPath,
  Map<String, List<int>> replacements = const <String, List<int>>{},
  Map<String, List<int>> extras = const <String, List<int>>{},
  Set<String> remove = const <String>{},
}) async {
  final Archive old = ZipDecoder().decodeBytes(
    await File(sourcePath).readAsBytes(),
    verify: true,
  );
  final Archive next = Archive();
  for (final ArchiveFile file in old.files) {
    if (remove.contains(file.name)) continue;
    final List<int>? replacement = replacements[file.name];
    if (replacement != null) {
      next.addFile(ArchiveFile(file.name, replacement.length, replacement));
    } else {
      final List<int> content = file.content as List<int>;
      next.addFile(ArchiveFile(file.name, content.length, content));
    }
  }
  for (final MapEntry<String, List<int>> extra in extras.entries) {
    next.addFile(ArchiveFile(extra.key, extra.value.length, extra.value));
  }
  final File out = File(destinationPath);
  await out.parent.create(recursive: true);
  await out.writeAsBytes(ZipEncoder().encodeBytes(next), flush: true);
  return destinationPath;
}

List<int> encodeManifest(BackupManifest manifest) =>
    utf8.encode(manifest.encode());

class InMemoryFamilyRepository
    implements FamilyRepository, AtomicFamilyRepository {
  InMemoryFamilyRepository([
    Iterable<FamilyTree> initial = const <FamilyTree>[],
  ]) {
    for (final FamilyTree tree in initial) {
      trees[tree.id.value] = tree;
    }
  }

  final Map<String, FamilyTree> trees = <String, FamilyTree>{};
  final List<List<String>> atomicBatches = <List<String>>[];
  final List<String> events = <String>[];
  bool failAtomic = false;

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async => trees[id.value];

  @override
  Future<void> saveTree(FamilyTree tree) async {
    events.add('save:${tree.id.value}');
    trees[tree.id.value] = tree;
  }

  @override
  Future<List<FamilyTreeId>> listTreeIds() async {
    return trees.keys.map(FamilyTreeId.new).toList();
  }

  @override
  Future<void> deleteTree(FamilyTreeId id) async {
    events.add('delete:${id.value}');
    trees.remove(id.value);
  }

  @override
  Future<void> saveTreesAtomically(List<FamilyTree> batch) async {
    events.add('atomic:${batch.map((FamilyTree t) => t.id.value).join(',')}');
    if (failAtomic) {
      throw StateError('simulated atomic failure');
    }
    final Map<String, FamilyTree> next = Map<String, FamilyTree>.of(trees);
    for (final FamilyTree tree in batch) {
      next[tree.id.value] = tree;
    }
    trees
      ..clear()
      ..addAll(next);
    atomicBatches.add(batch.map((FamilyTree t) => t.id.value).toList());
  }
}

class InMemoryMediaStore implements MediaStore {
  final Map<String, Uint8List> bytesByRef = <String, Uint8List>{};
  final Map<String, int> counts = <String, int>{};
  final Map<String, Uint8List> storedByNewRef = <String, Uint8List>{};
  final List<String> storedRefs = <String>[];
  final List<String> deletedRefs = <String>[];
  final List<String> releasedRefs = <String>[];
  int failOnStoreIndex = -1;
  int _next = 0;

  void seed(String ref, Uint8List bytes, {int count = 1}) {
    bytesByRef[ref] = bytes;
    counts[ref] = count;
  }

  @override
  Future<String> store(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) async {
    if (failOnStoreIndex >= 0 && _next == failOnStoreIndex) {
      throw StateError('simulated media store failure');
    }
    _next += 1;
    final String ref = 'new-$_next';
    storedRefs.add(ref);
    storedByNewRef[ref] = bytes;
    bytesByRef[ref] = bytes;
    counts[ref] = 1;
    return ref;
  }

  @override
  Future<Uint8List?> load(String ref) async => bytesByRef[ref];

  @override
  Future<Uint8List?> thumbnail(String ref, {int size = 128}) async =>
      bytesByRef[ref];

  @override
  Future<void> delete(String ref) async {
    deletedRefs.add(ref);
    bytesByRef.remove(ref);
    counts.remove(ref);
    storedByNewRef.remove(ref);
  }

  @override
  Future<void> retain(String ref) async {
    counts[ref] = (counts[ref] ?? 0) + 1;
  }

  @override
  Future<void> release(String ref) async {
    releasedRefs.add(ref);
    final int current = (counts[ref] ?? 1) - 1;
    if (current <= 0) {
      bytesByRef.remove(ref);
      counts.remove(ref);
    } else {
      counts[ref] = current;
    }
  }

  @override
  Future<int> referenceCount(String ref) async => counts[ref] ?? 0;
}

class MemoryRestoreJournal implements RestoreJournal {
  bool begun = false;
  bool cleared = false;
  final List<String> recordedRefs = <String>[];
  List<String>? recoveredRefs;

  @override
  Future<void> begin() async {
    begun = true;
    cleared = false;
  }

  @override
  Future<void> recordMediaRef(String ref) async {
    recordedRefs.add(ref);
  }

  @override
  Future<void> clear() async {
    cleared = true;
  }

  @override
  Future<void> recover({
    required FamilyRepository repository,
    required MediaStore mediaStore,
  }) async {
    recoveredRefs = List<String>.of(recordedRefs);
  }
}

class ThrowingBackupStore implements BackupStore {
  @override
  Future<void> writeBackup({
    required List<FamilyTree> trees,
    required Map<String, Uint8List> media,
    required String destinationPath,
  }) async {
    throw StateError('simulated pre-restore copy failure');
  }
}

class RecordingBackupStore implements BackupStore {
  final List<List<String>> writtenTreeIds = <List<String>>[];
  final List<String> writtenPaths = <String>[];
  Map<String, Uint8List> lastMedia = <String, Uint8List>{};

  @override
  Future<void> writeBackup({
    required List<FamilyTree> trees,
    required Map<String, Uint8List> media,
    required String destinationPath,
  }) async {
    writtenTreeIds.add(trees.map((FamilyTree t) => t.id.value).toList());
    writtenPaths.add(destinationPath);
    lastMedia = Map<String, Uint8List>.of(media);
  }
}
