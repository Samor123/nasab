import '../backup/backup_snapshot.dart';

/// Contract for reading and validating a portable, password-protected backup
/// archive into an in-memory [BackupSnapshot].
///
/// Implementations live in the data layer. The domain never sees file paths,
/// encryption or archive details beyond the opaque [sourcePath].
abstract class BackupReader {
  /// Reads and fully validates the archive at [sourcePath] protected by
  /// [password], returning a frozen snapshot.
  ///
  /// Throws when the password is wrong, the archive is corrupt, the format
  /// version is unsupported, or any referenced tree or media is missing or
  /// inconsistent. No partial snapshot is ever returned.
  Future<BackupSnapshot> readBackup({
    required String sourcePath,
    required String password,
  });
}
