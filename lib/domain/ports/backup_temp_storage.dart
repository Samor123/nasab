/// Owns the dedicated internal temporary directory for backup archives.
abstract class BackupTempStorage {
  Future<String> preparePath(String fileName);

  Future<void> delete(String path);

  Future<void> clear();
}
