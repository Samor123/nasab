import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/backup/backup_limits.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/ports/backup_store.dart';
import 'backup_checksum.dart';
import 'backup_manifest.dart';
import 'backup_serializer.dart';

/// Local implementation of [BackupStore] that writes a passwordless v2 zip
/// archive containing a manifest with checksum, serialized trees and media.
class LocalBackupArchiveStore implements BackupStore {
  LocalBackupArchiveStore({this._serializer = const BackupSerializer()});

  final BackupSerializer _serializer;

  static final RegExp _safeMediaRef = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');

  @override
  Future<void> writeBackup({
    required List<FamilyTree> trees,
    required Map<String, Uint8List> media,
    required String destinationPath,
  }) async {
    if (destinationPath.isEmpty) {
      throw ArgumentError('destinationPath must not be empty');
    }
    for (final String ref in media.keys) {
      if (!_safeMediaRef.hasMatch(ref) || ref.contains('..')) {
        throw ArgumentError.value(ref, 'media', 'unsafe media reference');
      }
    }

    final List<String> treeIds = trees.map((t) => t.id.value).toList();
    final Map<String, String> treeNames = <String, String>{
      for (final FamilyTree t in trees) t.id.value: t.name,
    };

    int personCount = 0;
    int linkCount = 0;
    int unionCount = 0;
    int claimCount = 0;
    int breastfeedingLinkCount = 0;
    for (final FamilyTree t in trees) {
      personCount += t.people.length;
      linkCount += t.parentLinks.length;
      unionCount += t.unions.length;
      claimCount += t.claims.length;
      breastfeedingLinkCount += t.breastfeedingLinks.length;
    }

    final BackupManifest unsigned = BackupManifest(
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
      breastfeedingLinkCount: breastfeedingLinkCount,
    );

    const BackupLimits limits = BackupLimits.defaults;
    int totalPayloadBytes = 0;
    final Map<String, List<int>> payloadEntries = <String, List<int>>{};
    for (final FamilyTree tree in trees) {
      final List<int> bytes = utf8.encode(
        jsonEncode(_serializer.serializeTree(tree)),
      );
      if (bytes.length > limits.maxTreeJsonBytes) {
        throw StateError(
          'Serialized tree "${tree.id.value}" exceeds the maximum tree JSON size',
        );
      }
      totalPayloadBytes += bytes.length;
      payloadEntries['trees/${tree.id.value}.json'] = bytes;
    }
    for (final MapEntry<String, Uint8List> entry in media.entries) {
      totalPayloadBytes += entry.value.length;
      payloadEntries['media/${entry.key}.bin'] = entry.value;
    }
    if (totalPayloadBytes > limits.maxTotalUncompressedBytes) {
      throw StateError('Backup payload exceeds the maximum uncompressed size');
    }

    final String checksum = computeBackupChecksum(
      manifestWithoutChecksum: unsigned.toJson(),
      entries: payloadEntries,
    );
    final BackupManifest manifest = BackupManifest(
      formatVersion: unsigned.formatVersion,
      createdAtIso: unsigned.createdAtIso,
      appVersion: unsigned.appVersion,
      treeIds: unsigned.treeIds,
      treeNames: unsigned.treeNames,
      mediaRefs: unsigned.mediaRefs,
      mediaSizes: unsigned.mediaSizes,
      personCount: unsigned.personCount,
      linkCount: unsigned.linkCount,
      unionCount: unsigned.unionCount,
      claimCount: unsigned.claimCount,
      breastfeedingLinkCount: unsigned.breastfeedingLinkCount,
      checksum: checksum,
    );

    final Archive archive = Archive();
    final List<int> manifestBytes = utf8.encode(manifest.encode());
    archive.addFile(
      ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
    );
    for (final MapEntry<String, List<int>> entry in payloadEntries.entries) {
      archive.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
    }

    final Uint8List zipBytes = ZipEncoder().encodeBytes(archive);

    final File destination = File(destinationPath);
    final Directory parent = destination.parent;
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }
    final File temp = File(
      '${destination.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await temp.writeAsBytes(zipBytes, flush: true);
      if (await destination.exists()) {
        await destination.delete();
      }
      await temp.rename(destination.path);
    } catch (_) {
      if (await temp.exists()) {
        await temp.delete();
      }
      rethrow;
    }
  }
}
