import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/data/preferences/preferences_store.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';
import 'package:nasab/shared/design/app_design.dart';

void main() {
  group('AppPreferences', () {
    test('defaults to Arabic, system theme and auto palette', () {
      const AppPreferences preferences = AppPreferences();

      expect(preferences.language, AppLanguage.arabic);
      expect(preferences.themeMode, ThemeMode.system);
      expect(preferences.cardPalette, CardColorPalette.auto);
      expect(preferences.locale, const Locale('ar'));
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
        cardPalette: CardColorPalette.teal,
      );
      const AppPreferences same = AppPreferences(
        language: AppLanguage.arabic,
        themeMode: ThemeMode.dark,
        cardPalette: CardColorPalette.teal,
      );
      final AppPreferences changed = first.copyWith(themeMode: ThemeMode.light);
      final AppPreferences paletteChanged = first.copyWith(
        cardPalette: CardColorPalette.lime,
      );

      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(changed, isNot(first));
      expect(changed.language, AppLanguage.arabic);
      expect(changed.themeMode, ThemeMode.light);
      expect(changed.cardPalette, CardColorPalette.teal);
      expect(paletteChanged.cardPalette, CardColorPalette.lime);
      expect(first.copyWith().themeMode, ThemeMode.dark);
      expect(first.copyWith().cardPalette, CardColorPalette.teal);
      expect(first.toString(), contains('AppLanguage.arabic'));
      expect(first.toString(), contains('CardColorPalette.teal'));
    });

    test('toJson writes exactly the three preference keys', () {
      const AppPreferences preferences = AppPreferences(
        language: AppLanguage.english,
        themeMode: ThemeMode.light,
        cardPalette: CardColorPalette.amber,
      );
      expect(preferences.toJson(), <String, String>{
        'language': 'english',
        'themeMode': 'light',
        'cardPalette': 'amber',
      });
    });

    test('fromJson is tolerant per field and preserves valid siblings', () {
      expect(
        AppPreferences.fromJson(<String, dynamic>{
          'language': 'english',
          'themeMode': 'light',
          'cardPalette': 42,
        }),
        const AppPreferences(
          language: AppLanguage.english,
          themeMode: ThemeMode.light,
          cardPalette: CardColorPalette.auto,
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
          cardPalette: CardColorPalette.teal,
        ),
      );
      expect(
        AppPreferences.fromJson(<String, dynamic>{'cardPalette': 'unknown'})
            .cardPalette,
        CardColorPalette.auto,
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
          cardPalette: CardColorPalette.lime,
        ),
      );
      expect(
        AppPreferences.fromJson(<String, dynamic>{
          'language': null,
          'themeMode': 'dark',
          'cardPalette': 'green',
        }),
        const AppPreferences(
          language: AppLanguage.arabic,
          themeMode: ThemeMode.dark,
          cardPalette: CardColorPalette.green,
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
        cardPalette: CardColorPalette.indigo,
      );
      final AppPreferencesController controller = AppPreferencesController(
        initial: initial,
      );
      addTearDown(controller.dispose);

      expect(controller.value, initial);
      expect(controller.language, AppLanguage.english);
      expect(controller.locale, const Locale('en'));
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.cardPalette, CardColorPalette.indigo);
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

    test('setCardPalette notifies once and ignores the same value', () {
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.setCardPalette(CardColorPalette.blue);
      controller.setCardPalette(CardColorPalette.blue);
      controller.setCardPalette(CardColorPalette.pink);

      expect(notifications, 2);
      expect(controller.cardPalette, CardColorPalette.pink);
      expect(controller.language, AppLanguage.arabic);
      expect(controller.themeMode, ThemeMode.system);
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
      first.setCardPalette(CardColorPalette.lime);

      final File file = PreferencesStore.inDirectory(directory).file;
      final Map<String, dynamic> stored =
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      expect(stored['cardPalette'], 'lime');

      final AppPreferencesController second =
          await AppPreferencesController.load(
            storage: PreferencesStore.inDirectory(directory),
          );
      addTearDown(second.dispose);

      expect(second.language, AppLanguage.english);
      expect(second.themeMode, ThemeMode.dark);
      expect(second.cardPalette, CardColorPalette.lime);
    });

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
        first.setCardPalette(CardColorPalette.amber);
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
        expect(reloaded.cardPalette, CardColorPalette.amber);
      },
    );
  });
}
