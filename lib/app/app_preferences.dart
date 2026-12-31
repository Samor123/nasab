import 'package:material_ui/material_ui.dart';

import '../data/preferences/preferences_store.dart';
import '../shared/design/card_palette.dart';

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
    this.language = AppLanguage.arabic,
    this.themeMode = ThemeMode.system,
    this.cardPalette = CardColorPalette.auto,
  });

  final AppLanguage language;
  final ThemeMode themeMode;
  final CardColorPalette cardPalette;

  /// Explicit locale for `MaterialApp`, or `null` to follow the device.
  Locale? get locale => switch (language) {
    AppLanguage.system => null,
    AppLanguage.arabic => const Locale('ar'),
    AppLanguage.english => const Locale('en'),
  };

  AppPreferences copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    CardColorPalette? cardPalette,
  }) => AppPreferences(
    language: language ?? this.language,
    themeMode: themeMode ?? this.themeMode,
    cardPalette: cardPalette ?? this.cardPalette,
  );

  Map<String, String> toJson() => <String, String>{
    'language': language.name,
    'themeMode': themeMode.name,
    'cardPalette': cardPalette.name,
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
      cardPalette: _enumValue<CardColorPalette>(
        CardColorPalette.values,
        json['cardPalette'],
        CardColorPalette.auto,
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
          other.themeMode == themeMode &&
          other.cardPalette == cardPalette;

  @override
  int get hashCode => Object.hash(language, themeMode, cardPalette);

  @override
  String toString() =>
      'AppPreferences(language: $language, themeMode: $themeMode, '
      'cardPalette: $cardPalette)';
}

/// Notifies the app when the language, appearance or card palette changes.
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

  CardColorPalette get cardPalette => _value.cardPalette;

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

  void setCardPalette(CardColorPalette cardPalette) {
    if (cardPalette == _value.cardPalette) {
      return;
    }
    _apply(_value.copyWith(cardPalette: cardPalette));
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
