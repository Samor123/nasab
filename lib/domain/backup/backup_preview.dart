/// A read-only summary of one tree offered by a backup preview.
class BackupTreePreview {
  const BackupTreePreview({
    required this.id,
    required this.name,
    required this.personCount,
    required this.linkCount,
    required this.unionCount,
    required this.claimCount,
    required this.existsLocally,
  });

  final String id;
  final String name;
  final int personCount;
  final int linkCount;
  final int unionCount;
  final int claimCount;
  final bool existsLocally;
}

/// A fully validated preview of a backup archive before any local write.
class BackupPreview {
  const BackupPreview({
    required this.formatVersion,
    required this.checksum,
    required this.trees,
    required this.mediaCount,
  });

  final int formatVersion;
  final String? checksum;
  final List<BackupTreePreview> trees;
  final int mediaCount;

  bool get isLegacy => formatVersion < 2;

  List<BackupTreePreview> get collidingTrees =>
      trees.where((BackupTreePreview tree) => tree.existsLocally).toList();
}
