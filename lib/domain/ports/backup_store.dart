import 'dart:typed_data';

import '../family/family_tree.dart';

/// Contract for writing a portable, passwordless backup archive.
///
/// Implementations live in the data layer. The domain only describes the
/// snapshot contents (trees + already-captured media bytes).
abstract class BackupStore {
  Future<void> writeBackup({
    required List<FamilyTree> trees,
    required Map<String, Uint8List> media,
    required String destinationPath,
  });
}
