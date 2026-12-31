import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/ports/backup_temp_storage.dart';

/// Dedicated internal temporary directory for backup archives that are about
/// to be shared/saved or discarded. Only paths inside [root] are touched.
class LocalBackupTempStorage implements BackupTempStorage {
  LocalBackupTempStorage(this.root);

  LocalBackupTempStorage.atPath(String path) : root = Directory(path);

  final Directory root;

  @override
  Future<String> preparePath(String fileName) async {
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    final String safeName = p.basename(fileName.replaceAll('\\', '/'));
    if (safeName.isEmpty || safeName == '.' || safeName == '..') {
      throw ArgumentError.value(fileName, 'fileName', 'invalid file name');
    }
    return p.join(root.path, safeName);
  }

  @override
  Future<void> delete(String path) async {
    if (path.isEmpty) return;
    final String rootPath = p.normalize(root.absolute.path);
    final String targetPath = p.normalize(File(path).absolute.path);
    if (targetPath == rootPath || !p.isWithin(rootPath, targetPath)) {
      return;
    }
    final FileSystemEntityType type = await FileSystemEntity.type(
      targetPath,
      followLinks: false,
    );
    if (type == FileSystemEntityType.notFound) return;
    final FileSystemEntity entity = type == FileSystemEntityType.directory
        ? Directory(targetPath)
        : File(targetPath);
    try {
      await entity.delete(recursive: true);
    } on FileSystemException {
      // Best-effort cleanup: a missing/locked temp file must not break flow.
    }
  }

  @override
  Future<void> clear() async {
    if (!await root.exists()) return;
    await for (final FileSystemEntity entity in root.list(followLinks: false)) {
      try {
        await entity.delete(recursive: true);
      } on FileSystemException {
        // Continue sweeping remaining temp entries.
      }
    }
  }
}
