import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/data/preferences/preferences_store.dart';

void main() {
  group('AppPreferences', () {
    test('defaults to the device language and system theme', () {
      const AppPreferences preferences = AppPreferences();

      expect(preferences.language, AppLanguage.system);
      expect(preferences.themeMode, ThemeMode.system);
      expect(preferences.locale, isNull);
    });

    test('maps every language choice to its explicit or system locale', () {
      expect(const AppPreferences(language: AppLanguage.system).locale, isNull);
      expect(
        const AppPreferences(language: AppLanguage.arabic).locale,
        const Locale('ar'),
      );
      expect(
        const AppPreferences(language: AppLanguage.english).locale,
        const Locale('en'),
      );
    });

    test('is a value object with equality, hashCode and copyWith', () {
      const AppPreferences first = AppPreferences(
        language: AppLanguage.arabic,
        themeMode: ThemeMode.dark,
      );
      const AppPreferences same = AppPreferences(
        language: AppLanguage.arabic,
        themeMode: ThemeMode.dark,
      );
      final AppPreferences changed = first.copyWith(themeMode: ThemeMode.light);

      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(changed, isNot(first));
      expect(changed.language, AppLanguage.arabic);
      expect(changed.themeMode, ThemeMode.light);
      expect(first.copyWith().themeMode, ThemeMode.dark);
      expect(first.toString(), contains('AppLanguage.arabic'));
    });
  });

  group('AppPreferencesController', () {
    test('starts from the supplied preferences', () {
      const AppPreferences initial = AppPreferences(
        language: AppLanguage.english,
        themeMode: ThemeMode.dark,
      );
      final AppPreferencesController controller = AppPreferencesController(
        initial: initial,
      );
      addTearDown(controller.dispose);

      expect(controller.value, initial);
      expect(controller.language, AppLanguage.english);
      expect(controller.locale, const Locale('en'));
      expect(controller.themeMode, ThemeMode.dark);
    });

    test('notifies once when language changes and ignores the same value', () {
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.setLanguage(AppLanguage.arabic);
      controller.setLanguage(AppLanguage.arabic);

      expect(notifications, 1);
      expect(controller.language, AppLanguage.arabic);
      expect(controller.locale, const Locale('ar'));
    });

    test('notifies once when theme changes and ignores the same value', () {
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.setThemeMode(ThemeMode.dark);
      controller.setThemeMode(ThemeMode.dark);
      controller.setLanguage(AppLanguage.english);

      expect(notifications, 2);
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.locale, const Locale('en'));
    });

    test('persists changes through the store and reloads them', () async {
      final Directory directory = Directory.systemTemp.createTempSync(
        'nasab_preferences_',
      );
      addTearDown(() {
        if (directory.existsSync()) {
          directory.deleteSync(recursive: true);
        }
      });
      final AppPreferencesController first =
          await AppPreferencesController.load(
            storage: PreferencesStore.inDirectory(directory),
          );
      addTearDown(first.dispose);

      first.setLanguage(AppLanguage.english);
      first.setThemeMode(ThemeMode.dark);

      final AppPreferencesController second =
          await AppPreferencesController.load(
            storage: PreferencesStore.inDirectory(directory),
          );
      addTearDown(second.dispose);

      expect(second.language, AppLanguage.english);
      expect(second.themeMode, ThemeMode.dark);
    });
  });
}
