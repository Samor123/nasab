import 'dart:typed_data';

import '../family/family_tree.dart';

/// Contract for writing a portable, password-protected backup archive.
///
/// Implementations live in the data layer. The domain only describes the
/// snapshot contents (trees + already-captured media bytes) and never sees
/// file paths, encryption or archive details.
abstract class BackupStore {
  /// Writes a consistent snapshot of [trees] and [media] (ref -> bytes) into
  /// [destinationPath], protected by [password].
  ///
  /// Implementations must not mutate or re-read the source data while writing;
  /// the snapshot is considered frozen at call time.
  Future<void> writeBackup({
    required List<FamilyTree> trees,
    required Map<String, Uint8List> media,
    required String password,
    required String destinationPath,
  });
}
