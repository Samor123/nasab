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
/// choices survive application restarts. The removed legacy `cardPalette`
/// key is tolerated on read and dropped on the next write (0042).
@immutable
class AppPreferences {
  const AppPreferences({
    this.language = AppLanguage.arabic,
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
    return AppPreferences(
      language: _enumValue<AppLanguage>(
        AppLanguage.values,
        json['language'],
        AppLanguage.arabic,
      ),
      themeMode: _enumValue<ThemeMode>(
        ThemeMode.values,
        json['themeMode'],
        ThemeMode.system,
      ),
    );
  }

  /// Tolerant enum lookup: any non-string, missing, null or unknown value
  /// falls back to [fallback] without affecting the other fields.
  static T _enumValue<T extends Enum>(List<T> values, Object? raw, T fallback) {
    if (raw is! String) {
      return fallback;
    }
    for (final T candidate in values) {
      if (candidate.name == raw) {
        return candidate;
      }
    }
    return fallback;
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

/// Notifies the app when the language or appearance changes.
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
  PreferencesWriteException? _persistenceError;

  AppPreferences get value => _value;

  /// Last persistence failure, or `null` when the latest change was saved.
  PreferencesWriteException? get persistenceError => _persistenceError;

  bool get hasPersistenceError => _persistenceError != null;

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
    _apply(_value.copyWith(language: language));
  }

  void setThemeMode(ThemeMode themeMode) {
    if (themeMode == _value.themeMode) {
      return;
    }
    _apply(_value.copyWith(themeMode: themeMode));
  }

  void _apply(AppPreferences next) {
    final PreferencesStore? store = storage;
    if (store != null) {
      try {
        store.write(next.toJson());
      } on PreferencesWriteException catch (error) {
        _persistenceError = error;
        notifyListeners();
        return;
      } catch (error) {
        _persistenceError = PreferencesWriteException(
          'could not write preferences',
          cause: error,
        );
        notifyListeners();
        return;
      }
    }
    _value = next;
    _persistenceError = null;
    notifyListeners();
  }
}
