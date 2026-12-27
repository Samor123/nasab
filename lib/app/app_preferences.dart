import 'package:material_ui/material_ui.dart';

/// Language choice exposed by the app shell.
///
/// [system] follows the device language when Arabic or English is available.
/// An explicit choice overrides the device language immediately.
enum AppLanguage { system, arabic, english }

/// Session-level preferences owned by the app shell.
///
/// N14 covers language and appearance only. Persisting these choices belongs
/// to the storage items (N24–N28); until then they live for the session.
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
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController({AppPreferences initial = const AppPreferences()})
    : _value = initial;

  AppPreferences _value;

  AppPreferences get value => _value;

  AppLanguage get language => _value.language;

  ThemeMode get themeMode => _value.themeMode;

  Locale? get locale => _value.locale;

  void setLanguage(AppLanguage language) {
    if (language == _value.language) {
      return;
    }
    _value = _value.copyWith(language: language);
    notifyListeners();
  }

  void setThemeMode(ThemeMode themeMode) {
    if (themeMode == _value.themeMode) {
      return;
    }
    _value = _value.copyWith(themeMode: themeMode);
    notifyListeners();
  }
}
