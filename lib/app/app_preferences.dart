import 'package:material_ui/material_ui.dart';

import '../data/preferences/preferences_store.dart';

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
/// When a [storage] store is provided, every change is written so the choice
/// survives restarts.
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController({
    AppPreferences initial = const AppPreferences(),
    this.storage,
  }) : _value = initial;

  AppPreferences _value;
  final PreferencesStore? storage;

  AppPreferences get value => _value;

  AppLanguage get language => _value.language;

  ThemeMode get themeMode => _value.themeMode;

  Locale? get locale => _value.locale;

  /// Loads preferences from [storage], returning a controller backed by the
  /// same store for later changes.
  static Future<AppPreferencesController> load({
    required PreferencesStore storage,
  }) async {
    final Map<String, dynamic>? stored = await storage.read();
    final AppPreferences initial = stored == null
        ? const AppPreferences()
        : AppPreferences.fromJson(stored);
    return AppPreferencesController(initial: initial, storage: storage);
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
    storage?.write(_value.toJson());
  }
}
