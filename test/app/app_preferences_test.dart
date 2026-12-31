import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/data/preferences/preferences_store.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';

void main() {
  group('AppPreferences', () {
    test('defaults to Arabic and system theme without a card palette', () {
      const AppPreferences preferences = AppPreferences();

      expect(preferences.language, AppLanguage.arabic);
      expect(preferences.themeMode, ThemeMode.system);
      expect(preferences.locale, const Locale('ar'));
      expect(preferences.toJson(), <String, String>{
        'language': 'arabic',
        'themeMode': 'system',
      });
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

    test('toJson writes exactly the two preference keys', () {
      const AppPreferences preferences = AppPreferences(
        language: AppLanguage.english,
        themeMode: ThemeMode.light,
      );
      expect(preferences.toJson(), <String, String>{
        'language': 'english',
        'themeMode': 'light',
      });
    });

    test('fromJson is tolerant per field and ignores legacy cardPalette', () {
      expect(
        AppPreferences.fromJson(<String, dynamic>{
          'language': 'english',
          'themeMode': 'light',
          'cardPalette': 42,
        }),
        const AppPreferences(
          language: AppLanguage.english,
          themeMode: ThemeMode.light,
        ),
      );
      expect(
        AppPreferences.fromJson(<String, dynamic>{
          'language': <dynamic>[],
          'themeMode': <String, dynamic>{'x': 1},
          'cardPalette': null,
        }),
        const AppPreferences(language: AppLanguage.arabic),
      );
      expect(
        AppPreferences.fromJson(<String, dynamic>{
          'language': 'english',
          'themeMode': 'dark',
          'cardPalette': 'teal',
        }),
        const AppPreferences(
          language: AppLanguage.english,
          themeMode: ThemeMode.dark,
        ),
      );
      expect(
        AppPreferences.fromJson(<String, dynamic>{
          'language': 'arabic',
          'themeMode': 7,
          'cardPalette': 'lime',
        }),
        const AppPreferences(
          language: AppLanguage.arabic,
          themeMode: ThemeMode.system,
        ),
      );
      expect(
        AppPreferences.fromJson(<String, dynamic>{
          'language': null,
          'themeMode': 'dark',
        }),
        const AppPreferences(
          language: AppLanguage.arabic,
          themeMode: ThemeMode.dark,
        ),
      );
      expect(
        AppPreferences.fromJson(<String, dynamic>{}),
        const AppPreferences(language: AppLanguage.arabic),
      );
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

      controller.setLanguage(AppLanguage.english);
      controller.setLanguage(AppLanguage.english);

      expect(notifications, 1);
      expect(controller.language, AppLanguage.english);
      expect(controller.locale, const Locale('en'));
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

    test(
      'persists changes and drops legacy cardPalette on next write',
      () async {
        final Directory directory = Directory.systemTemp.createTempSync(
          'nasab_preferences_',
        );
        addTearDown(() {
          if (directory.existsSync()) {
            directory.deleteSync(recursive: true);
          }
        });
        final PreferencesStore store = PreferencesStore.inDirectory(directory);
        store.file.writeAsStringSync(
          jsonEncode(<String, dynamic>{
            'language': 'english',
            'themeMode': 'dark',
            'cardPalette': 'teal',
          }),
        );
        final AppPreferencesController first =
            await AppPreferencesController.load(storage: store);
        addTearDown(first.dispose);
        expect(first.language, AppLanguage.english);
        expect(first.themeMode, ThemeMode.dark);

        first.setThemeMode(ThemeMode.light);
        final Map<String, dynamic> written =
            jsonDecode(store.file.readAsStringSync()) as Map<String, dynamic>;
        expect(written.keys.toSet(), <String>{'language', 'themeMode'});
        expect(written['language'], 'english');
        expect(written['themeMode'], 'light');

        final AppPreferencesController second =
            await AppPreferencesController.load(storage: store);
        addTearDown(second.dispose);
        expect(second.language, AppLanguage.english);
        expect(second.themeMode, ThemeMode.light);
      },
    );

    test(
      'tree creation and deletion do not change stored preferences',
      () async {
        final Directory directory = Directory.systemTemp.createTempSync(
          'nasab_preferences_trees_',
        );
        addTearDown(() {
          if (directory.existsSync()) {
            directory.deleteSync(recursive: true);
          }
        });
        final PreferencesStore store = PreferencesStore.inDirectory(directory);
        final AppPreferencesController first =
            await AppPreferencesController.load(storage: store);
        addTearDown(first.dispose);
        first.setThemeMode(ThemeMode.dark);
        final String saved = store.file.readAsStringSync();

        final LocalTreesController trees = LocalTreesController();
        addTearDown(trees.dispose);
        final tree = trees.createTree('عائلة مؤقتة');
        await trees.deleteTree(tree.id);
        expect(trees.hasTrees, isFalse);
        expect(store.file.readAsStringSync(), saved);

        final AppPreferencesController reloaded =
            await AppPreferencesController.load(storage: store);
        addTearDown(reloaded.dispose);
        expect(reloaded.themeMode, ThemeMode.dark);
      },
    );
  });
}
