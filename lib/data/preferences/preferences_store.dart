import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Raised when stored preferences cannot be read or decoded.
class PreferencesLoadException implements Exception {
  const PreferencesLoadException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'PreferencesLoadException($message)';
}

/// Raised when preferences cannot be written atomically.
class PreferencesWriteException implements Exception {
  const PreferencesWriteException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'PreferencesWriteException($message)';
}

/// File-backed store for app preferences in a data-layer location.
///
/// Reads treat a missing file as defaults, but corrupt or unreadable files
/// raise [PreferencesLoadException] instead of silently falling back. Writes
/// go to a unique temp file in the same directory, are flushed and then
/// atomically renamed over the destination; failures raise
/// [PreferencesWriteException] and remove the temp file without altering the
/// previous destination bytes.
class PreferencesStore {
  PreferencesStore(this.file, {this._beforeReplace});

  factory PreferencesStore.inDirectory(Directory directory) {
    return PreferencesStore.atDirectoryPath(directory.path);
  }

  factory PreferencesStore.atDirectoryPath(String directoryPath) {
    return PreferencesStore(
      File(p.join(directoryPath, 'nasab_preferences.json')),
    );
  }

  final File file;
  final void Function(File temporary, File destination)? _beforeReplace;

  int _tempCounter = 0;

  /// Reads the stored preferences object, or `null` when the file is missing.
  ///
  /// Throws [PreferencesLoadException] for corrupt JSON, wrong root/value
  /// types or any filesystem read failure.
  Future<Map<String, dynamic>?> read() async {
    try {
      final FileSystemEntityType type = FileSystemEntity.typeSync(
        file.path,
        followLinks: true,
      );
      if (type == FileSystemEntityType.notFound) {
        return null;
      }
      final String content = file.readAsStringSync(encoding: utf8);
      final Object? decoded = jsonDecode(content);
      if (decoded is! Map<String, dynamic>) {
        throw const PreferencesLoadException(
          'preferences root must be a JSON object',
        );
      }
      for (final MapEntry<String, dynamic> entry in decoded.entries) {
        if (entry.value is! String) {
          throw PreferencesLoadException(
            'preference value for ${entry.key} must be a string',
          );
        }
      }
      return decoded;
    } on PreferencesLoadException {
      rethrow;
    } catch (error) {
      throw PreferencesLoadException(
        'could not read preferences',
        cause: error,
      );
    }
  }

  /// Atomically writes [values] as UTF-8 JSON, replacing any previous file.
  ///
  /// Throws [PreferencesWriteException] on failure and leaves no temp files.
  void write(Map<String, String> values) {
    _tempCounter += 1;
    final File temporary = File(
      p.join(
        file.parent.path,
        '.${p.basename(file.path)}.$pid.${DateTime.now().microsecondsSinceEpoch}.'
        '$_tempCounter.tmp',
      ),
    );
    try {
      file.parent.createSync(recursive: true);
      temporary.writeAsStringSync(
        jsonEncode(values),
        encoding: utf8,
        flush: true,
      );
      _beforeReplace?.call(temporary, file);
      temporary.renameSync(file.path);
    } on PreferencesWriteException {
      _deleteTemp(temporary);
      rethrow;
    } catch (error) {
      _deleteTemp(temporary);
      throw PreferencesWriteException(
        'could not write preferences',
        cause: error,
      );
    }
  }

  void _deleteTemp(File temporary) {
    try {
      if (temporary.existsSync()) {
        temporary.deleteSync();
      }
    } catch (_) {
      // Best effort cleanup of our own temp file only.
    }
  }
}
