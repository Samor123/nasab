import '../backup/backup_snapshot.dart';

/// Contract for reading and validating a portable backup archive into an
/// in-memory [BackupSnapshot].
///
/// Implementations live in the data layer. The password is optional and is
/// only needed for legacy encrypted v1 archives.
abstract class BackupReader {
  Future<BackupSnapshot> readBackup({
    required String sourcePath,
    String? password,
  });
}
