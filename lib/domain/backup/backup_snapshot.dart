import 'dart:typed_data';

import '../family/family_tree.dart';

/// A fully validated, in-memory snapshot read from a portable backup archive.
///
/// All trees and media bytes have already been parsed before this object is
/// produced, so a [BackupReader] never returns a partially loaded snapshot.
class BackupSnapshot {
  const BackupSnapshot({
    required this.formatVersion,
    required this.treeIds,
    required this.treeNames,
    required this.trees,
    required this.media,
    required this.mediaSizes,
    this.checksum,
  });

  /// Format version recorded in the archive manifest.
  final int formatVersion;

  /// Verified SHA-256 checksum for v2 archives; null for legacy v1 archives.
  final String? checksum;

  /// Tree identifiers recorded in the archive, in archive order.
  final List<String> treeIds;

  /// Display names recorded for each tree id.
  final Map<String, String> treeNames;

  /// Deserialized family trees.
  final List<FamilyTree> trees;

  /// Captured media bytes keyed by their original reference.
  final Map<String, Uint8List> media;

  /// Expected byte sizes for each media reference.
  final Map<String, int> mediaSizes;
}
