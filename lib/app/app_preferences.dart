import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Language choice exposed by the app shell.
///
/// [system] follows the device language when Arabic or English is available.
/// An explicit choice overrides the device language immediately.
enum AppLanguage { system, arabic, english }

/// Session-level preferences owned by the app shell.
///
/// Persisted to a small JSON file in the application documents directory so
/// choices survive application restarts.
@immutable
class AppPreferences {
  const AppPreferences({
    this.language = AppLanguage.system,
    this.themeMode = ThemeMode.system,
  });

  final AppLanguage language;
  final ThemeMode themeMode;

  /// Explicit locale for `MaterialApp`, or `null` to follow the device.
  Locale? get locale => switch (language) {
    AppLanguage.system => null,
    AppLanguage.arabic => const Locale('ar'),
    AppLanguage.english => const Locale('en'),
  };

  AppPreferences copyWith({AppLanguage? language, ThemeMode? themeMode}) =>
      AppPreferences(
        language: language ?? this.language,
        themeMode: themeMode ?? this.themeMode,
      );

  Map<String, String> toJson() => <String, String>{
    'language': language.name,
    'themeMode': themeMode.name,
  };

  static AppPreferences fromJson(Map<String, dynamic> json) {
    AppLanguage language = AppLanguage.system;
    final String? languageName = json['language'] as String?;
    if (languageName != null) {
      for (final AppLanguage candidate in AppLanguage.values) {
        if (candidate.name == languageName) {
          language = candidate;
          break;
        }
      }
    }
    ThemeMode themeMode = ThemeMode.system;
    final String? themeModeName = json['themeMode'] as String?;
    if (themeModeName != null) {
      for (final ThemeMode candidate in ThemeMode.values) {
        if (candidate.name == themeModeName) {
          themeMode = candidate;
          break;
        }
      }
    }
    return AppPreferences(language: language, themeMode: themeMode);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppPreferences &&
          other.language == language &&
          other.themeMode == themeMode;

  @override
  int get hashCode => Object.hash(language, themeMode);

  @override
  String toString() =>
      'AppPreferences(language: $language, themeMode: $themeMode)';
}

/// Notifies the app when the language or appearance preference changes.
///
/// When a [storageFile] is provided, every change is written to that file so
/// the choice survives restarts.
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController({
    AppPreferences initial = const AppPreferences(),
    this.storageFile,
  })  : _value = initial;

  AppPreferences _value;
  final File? storageFile;

  AppPreferences get value => _value;

  AppLanguage get language => _value.language;

  ThemeMode get themeMode => _value.themeMode;

  Locale? get locale => _value.locale;

  /// Loads preferences from [directory], returning a controller backed by the
  /// `nasab_preferences.json` file in that directory.
  static Future<AppPreferencesController> load({
    required Directory directory,
  }) async {
    final File file = File(p.join(directory.path, 'nasab_preferences.json'));
    AppPreferences initial = const AppPreferences();
    if (await file.exists()) {
      try {
        final String raw = await file.readAsString();
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          initial = AppPreferences.fromJson(decoded);
        }
      } catch (_) {
        // Corrupt preferences fall back to defaults; the file is overwritten
        // on the next change.
      }
    }
    return AppPreferencesController(initial: initial, storageFile: file);
  }

  void setLanguage(AppLanguage language) {
    if (language == _value.language) {
      return;
    }
    _value = _value.copyWith(language: language);
    notifyListeners();
    _persist();
  }

  void setThemeMode(ThemeMode themeMode) {
    if (themeMode == _value.themeMode) {
      return;
    }
    _value = _value.copyWith(themeMode: themeMode);
    notifyListeners();
    _persist();
  }

  void _persist() {
    final File? file = storageFile;
    if (file == null) {
      return;
    }
    try {
      file.writeAsStringSync(jsonEncode(_value.toJson()));
    } catch (_) {
      // Persistence failure must not crash the UI.
    }
  }
}