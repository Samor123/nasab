import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// File-backed store for app preferences in a data-layer location.
class PreferencesStore {
  PreferencesStore(this.file);

  factory PreferencesStore.inDirectory(Directory directory) {
    return PreferencesStore(
      File(p.join(directory.path, 'nasab_preferences.json')),
    );
  }

  final File file;

  /// Reads the stored preferences object, or `null` when missing or corrupt.
  Future<Map<String, dynamic>?> read() async {
    if (!await file.exists()) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Corrupt preferences fall back to defaults.
    }
    return null;
  }

  /// Writes [values], ignoring persistence failures so the UI stays responsive.
  void write(Map<String, String> values) {
    try {
      file.writeAsStringSync(jsonEncode(values));
    } catch (_) {
      // Persistence failure must not crash the UI.
    }
  }
}
