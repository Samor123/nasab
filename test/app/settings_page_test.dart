import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/settings_page.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/data/preferences/preferences_store.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

Widget _settingsApp(
  AppPreferencesController controller, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return ListenableBuilder(
    listenable: controller,
    builder: (BuildContext context, Widget? child) {
      return MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: SettingsPage(preferences: controller),
      );
    },
  );
}

BoxDecoration _outerDecoration(WidgetTester tester, Key key) {
  final DecoratedBox box = tester.widget<DecoratedBox>(
    find
        .descendant(of: find.byKey(key), matching: find.byType(DecoratedBox))
        .first,
  );
  return box.decoration as BoxDecoration;
}

void main() {
  testWidgets('shows appearance then language and no card palette section', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _settingsApp(controller, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('settingsCardPaletteSection')),
      findsNothing,
    );
    expect(find.text('Card colors'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('card-palette-options')),
      findsNothing,
    );
    final double appearanceY = tester
        .getTopLeft(find.byKey(const ValueKey<String>('theme-system')))
        .dy;
    final double languageY = tester
        .getTopLeft(find.byKey(const ValueKey<String>('language-system')))
        .dy;
    expect(appearanceY, lessThan(languageY));

    BoxDecoration choiceDecoration(String key) {
      final Container tile = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(ValueKey<String>(key)),
              matching: find.byType(Container),
            )
            .first,
      );
      return tile.decoration! as BoxDecoration;
    }

    final BoxDecoration selectedChoice = choiceDecoration('theme-system');
    expect(selectedChoice.color, const Color(0xFFEEF2FF));
    expect(selectedChoice.borderRadius, BorderRadius.circular(16));
    expect(
      selectedChoice.border,
      Border.all(color: const Color(0xFF4F46E5), width: 1.5),
    );
    final BoxDecoration unselectedChoice = choiceDecoration('theme-light');
    expect(unselectedChoice.color, const Color(0xFFF8FAFC));
    expect(
      unselectedChoice.border,
      Border.all(color: const Color(0xFFE2E8F0), width: 1),
    );
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
  });

  testWidgets('theme and language choices notify and persist two keys only', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final Directory directory = Directory.systemTemp.createTempSync(
      'nasab_settings_prefs_',
    );
    addTearDown(() {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });
    final PreferencesStore store = PreferencesStore.inDirectory(directory);
    late final AppPreferencesController controller;
    await tester.runAsync(() async {
      controller = await AppPreferencesController.load(storage: store);
    });
    addTearDown(controller.dispose);
    int notifications = 0;
    controller.addListener(() => notifications++);

    await tester.pumpWidget(
      _settingsApp(controller, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('theme-dark')));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.dark);
    expect(notifications, 1);
    await tester.tap(find.byKey(const ValueKey<String>('language-english')));
    await tester.pumpAndSettle();
    expect(controller.language, AppLanguage.english);
    expect(notifications, 2);

    final Map<String, dynamic> written =
        jsonDecode(store.file.readAsStringSync()) as Map<String, dynamic>;
    expect(written.keys.toSet(), <String>{'language', 'themeMode'});
    expect(written['language'], 'english');
    expect(written['themeMode'], 'dark');
    final AppPreferencesController reloaded = (await tester.runAsync(
      () => AppPreferencesController.load(storage: store),
    ))!;
    addTearDown(reloaded.dispose);
    expect(reloaded.language, AppLanguage.english);
    expect(reloaded.themeMode, ThemeMode.dark);
  });

  testWidgets(
    'settings page renders cleanly at 320x640 200% in both directions and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          final AppPreferencesController controller =
              AppPreferencesController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            _settingsApp(controller, locale: locale, themeMode: mode),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('page-settings')),
            findsOneWidget,
          );
          final Finder language = find.byKey(
            const ValueKey<String>('language-arabic'),
          );
          final ScrollableState scrollable = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          for (
            double offset = 0;
            offset <= 4000 && language.evaluate().isEmpty;
            offset += 200
          ) {
            scrollable.position.jumpTo(
              offset.clamp(0, scrollable.position.maxScrollExtent),
            );
            await tester.pumpAndSettle();
          }
          expect(language, findsOneWidget);
          await tester.ensureVisible(language);
          await tester.pumpAndSettle();
          await tester.tap(language);
          await tester.pumpAndSettle();
          expect(controller.language, AppLanguage.arabic);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'AppDialogShell renders cleanly at 320x640 200% in both directions and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final Brightness brightness in Brightness.values) {
          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.buildTheme(brightness),
              home: Scaffold(
                body: AppDialogShell(
                  key: const ValueKey<String>('test-dialog-shell'),
                  title: locale.languageCode == 'ar'
                      ? 'حذف الشجرة نهائيًا'
                      : 'Delete tree permanently',
                  subtitle: locale.languageCode == 'ar'
                      ? 'اكتب اسم الشجرة للتأكيد'
                      : 'Type the tree name to confirm',
                  content: TextField(
                    decoration: InputDecoration(
                      labelText: locale.languageCode == 'ar'
                          ? 'اسم الشجرة'
                          : 'Tree name',
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () {},
                      child: Text(
                        locale.languageCode == 'ar' ? 'إلغاء' : 'Cancel',
                      ),
                    ),
                    FilledButton(
                      onPressed: () {},
                      child: Text(
                        locale.languageCode == 'ar' ? 'حذف' : 'Delete',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$locale $brightness');
          final BoxDecoration decoration = _outerDecoration(
            tester,
            const ValueKey<String>('test-dialog-shell'),
          );
          expect(
            (decoration.gradient! as LinearGradient).colors,
            brightness == Brightness.dark
                ? const <Color>[Color(0xFF1B2436), Color(0xFF0F172A)]
                : const <Color>[Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
          );
        }
      }
    },
  );
}
