/// Injectable safety limits applied to a backup archive before any write.
///
/// Every limit is checked while reading or inspecting the archive, never after
/// local data has been modified.
class BackupLimits {
  const BackupLimits({
    this.maxFileBytes = 32 * 1024 * 1024,
    this.maxEntries = 512,
    this.maxEntryBytes = 16 * 1024 * 1024,
    this.maxTotalUncompressedBytes = 64 * 1024 * 1024,
    this.maxTrees = 64,
    this.maxMedia = 256,
    this.maxManifestBytes = 1024 * 1024,
    this.maxTreeJsonBytes = 8 * 1024 * 1024,
    this.maxJsonDepth = 64,
    this.maxPeoplePerTree = 20000,
    this.maxTotalPeople = 50000,
  });

  static const BackupLimits defaults = BackupLimits();

  final int maxFileBytes;
  final int maxEntries;
  final int maxEntryBytes;
  final int maxTotalUncompressedBytes;
  final int maxTrees;
  final int maxMedia;
  final int maxManifestBytes;
  final int maxTreeJsonBytes;
  final int maxJsonDepth;
  final int maxPeoplePerTree;
  final int maxTotalPeople;
}
