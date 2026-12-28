import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/backup/backup_snapshot.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/ports/backup_reader.dart';
import 'backup_manifest.dart';
import 'backup_serializer.dart';

/// Local implementation of [BackupReader] that decodes a password-protected
/// zip archive produced by [LocalBackupArchiveStore].
class LocalBackupArchiveReader implements BackupReader {
  LocalBackupArchiveReader({this._serializer = const BackupSerializer()});

  final BackupSerializer _serializer;

  @override
  Future<BackupSnapshot> readBackup({
    required String sourcePath,
    required String password,
  }) async {
    if (sourcePath.isEmpty) {
      throw ArgumentError('sourcePath must not be empty');
    }
    if (password.isEmpty) {
      throw ArgumentError('password must not be empty');
    }

    final File file = File(sourcePath);
    if (!await file.exists()) {
      throw FileSystemException('backup file not found', sourcePath);
    }

    final Uint8List zipBytes = await file.readAsBytes();

    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes, password: password);
    } catch (error) {
      throw FormatException('unable to read backup archive: $error');
    }

    // Force decryption of at least one entry so a wrong password surfaces here
    // instead of during later access.
    try {
      for (final ArchiveFile entry in archive.files) {
        entry.content;
        break;
      }
    } catch (error) {
      throw FormatException('unable to decrypt backup archive: $error');
    }

    ArchiveFile entryOf(String name) {
      try {
        return archive.files.firstWhere((f) => f.name == name);
      } catch (_) {
        throw FormatException('missing archive entry: $name');
      }
    }

    // Manifest.
    final ArchiveFile manifestEntry = entryOf('manifest.json');
    BackupManifest manifest;
    try {
      manifest = BackupManifest.decode(
        utf8.decode(manifestEntry.content as List<int>),
      );
    } catch (error) {
      throw FormatException('invalid backup manifest: $error');
    }

    if (manifest.formatVersion != BackupManifest.currentFormatVersion) {
      throw UnsupportedError(
        'unsupported backup format version: ${manifest.formatVersion}',
      );
    }

    // Trees: read and deserialize every recorded tree before returning.
    final List<FamilyTree> trees = <FamilyTree>[];
    for (final String treeId in manifest.treeIds) {
      final String entryName = 'trees/$treeId.json';
      ArchiveFile treeEntry;
      try {
        treeEntry = entryOf(entryName);
      } catch (_) {
        throw FormatException('missing tree entry: $entryName');
      }
      Map<String, dynamic> json;
      try {
        json = jsonDecode(
          utf8.decode(treeEntry.content as List<int>),
        ) as Map<String, dynamic>;
      } catch (error) {
        throw FormatException('invalid tree payload for $treeId: $error');
      }
      FamilyTree tree;
      try {
        tree = _serializer.deserializeTree(json);
      } catch (error) {
        throw FormatException('unable to deserialize tree $treeId: $error');
      }
      trees.add(tree);
    }

    // Media: collect bytes and verify sizes.
    final Map<String, Uint8List> media = <String, Uint8List>{};
    for (final String ref in manifest.mediaRefs) {
      final String entryName = 'media/$ref.bin';
      ArchiveFile mediaEntry;
      try {
        mediaEntry = entryOf(entryName);
      } catch (_) {
        throw FormatException('missing media entry: $entryName');
      }
      final Uint8List bytes = Uint8List.fromList(
        mediaEntry.content as List<int>,
      );
      final int? expected = manifest.mediaSizes[ref];
      if (expected != null && expected != bytes.length) {
        throw FormatException(
          'media size mismatch for $ref: expected $expected, got ${bytes.length}',
        );
      }
      media[ref] = bytes;
    }

    return BackupSnapshot(
      formatVersion: manifest.formatVersion,
      treeIds: List<String>.from(manifest.treeIds),
      treeNames: Map<String, String>.from(manifest.treeNames),
      trees: trees,
      media: media,
      mediaSizes: Map<String, int>.from(manifest.mediaSizes),
    );
  }
}
