import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/family/family_tree.dart';
import '../../domain/ports/backup_store.dart';
import 'backup_manifest.dart';
import 'backup_serializer.dart';

/// Local implementation of [BackupStore] that writes a password-protected
/// zip archive containing a manifest, serialized trees and captured media bytes.
class LocalBackupArchiveStore implements BackupStore {
  LocalBackupArchiveStore({this._serializer = const BackupSerializer()});

  final BackupSerializer _serializer;

  @override
  Future<void> writeBackup({
    required List<FamilyTree> trees,
    required Map<String, Uint8List> media,
    required String password,
    required String destinationPath,
  }) async {
    if (password.isEmpty) {
      throw ArgumentError('password must not be empty');
    }
    if (destinationPath.isEmpty) {
      throw ArgumentError('destinationPath must not be empty');
    }

    final List<String> treeIds = trees.map((t) => t.id.value).toList();
    final Map<String, String> treeNames = <String, String>{
      for (final FamilyTree t in trees) t.id.value: t.name,
    };

    int personCount = 0;
    int linkCount = 0;
    int unionCount = 0;
    int claimCount = 0;
    for (final FamilyTree t in trees) {
      personCount += t.people.length;
      linkCount += t.parentLinks.length;
      unionCount += t.unions.length;
      claimCount += t.claims.length;
    }

    final BackupManifest manifest = BackupManifest(
      formatVersion: BackupManifest.currentFormatVersion,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
      appVersion: '1.0.0+1',
      treeIds: treeIds,
      treeNames: treeNames,
      mediaRefs: media.keys.toList(),
      mediaSizes: <String, int>{
        for (final MapEntry<String, Uint8List> e in media.entries)
          e.key: e.value.length,
      },
      personCount: personCount,
      linkCount: linkCount,
      unionCount: unionCount,
      claimCount: claimCount,
    );

    final Archive archive = Archive();
    archive.addFile(
      ArchiveFile(
        'manifest.json',
        utf8.encode(manifest.encode()).length,
        utf8.encode(manifest.encode()),
      ),
    );

    for (final FamilyTree tree in trees) {
      final String json = jsonEncode(_serializer.serializeTree(tree));
      final List<int> bytes = utf8.encode(json);
      archive.addFile(
        ArchiveFile('trees/${tree.id.value}.json', bytes.length, bytes),
      );
    }

    for (final MapEntry<String, Uint8List> entry in media.entries) {
      archive.addFile(
        ArchiveFile('media/${entry.key}.bin', entry.value.length, entry.value),
      );
    }

    final ZipEncoder encoder = ZipEncoder(password: password);
    final Uint8List zipBytes = encoder.encodeBytes(archive);

    final File destination = File(destinationPath);
    final Directory parent = destination.parent;
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }
    final File temp = File('${destination.path}.tmp');
    await temp.writeAsBytes(zipBytes, flush: true);
    if (await destination.exists()) {
      await destination.delete();
    }
    await temp.rename(destination.path);
  }
}
