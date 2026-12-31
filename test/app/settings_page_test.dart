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
        theme: AppTheme.buildTheme(Brightness.light, controller.cardPalette),
        darkTheme: AppTheme.buildTheme(Brightness.dark, controller.cardPalette),
        themeMode: themeMode,
        home: SettingsPage(preferences: controller),
      );
    },
  );
}

Semantics _optionSemantics(WidgetTester tester, String key) {
  final Iterable<Semantics> semantics = tester
      .widgetList<Semantics>(
        find.ancestor(
          of: find.byKey(ValueKey<String>(key)),
          matching: find.byType(Semantics),
        ),
      )
      .where((Semantics s) => s.properties.label != null);
  return semantics.first;
}

Color _cardFill(WidgetTester tester, Key key) {
  final DecoratedBox box = tester.widget<DecoratedBox>(
    find
        .descendant(of: find.byKey(key), matching: find.byType(DecoratedBox))
        .first,
  );
  return (box.decoration as BoxDecoration).color!;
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
  testWidgets('shows appearance, card palette and language in order', (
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
      findsOneWidget,
    );
    expect(find.text('Card colors'), findsOneWidget);
    expect(
      find.text('Pick one color for normal cards or keep Auto to vary them.'),
      findsOneWidget,
    );
    final double appearanceY = tester
        .getTopLeft(find.byKey(const ValueKey<String>('theme-system')))
        .dy;
    final double paletteY = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('settingsCardPaletteSection')),
        )
        .dy;
    final double languageY = tester
        .getTopLeft(find.byKey(const ValueKey<String>('language-system')))
        .dy;
    expect(appearanceY, lessThan(paletteY));
    expect(paletteY, lessThan(languageY));

    expect(
      find.byKey(const ValueKey<String>('card-palette-auto')),
      findsOneWidget,
    );
    for (int index = 0; index < 10; index++) {
      expect(
        find.byKey(ValueKey<String>('card-palette-$index')),
        findsOneWidget,
      );
    }
    for (final String label in <String>[
      'Auto',
      'Green',
      'Purple',
      'Orange',
      'Pink',
      'Cyan',
      'Blue',
      'Indigo',
      'Amber',
      'Teal',
      'Lime',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(
      find.byKey(const ValueKey<String>('card-palette-check-auto')),
      findsOneWidget,
    );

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
  });

  testWidgets('Arabic settings palette section renders real Arabic labels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _settingsApp(controller, locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    for (final String label in <String>[
      'ألوان البطاقات',
      'اختر لونًا موحدًا للبطاقات العادية أو اتركه تلقائيًا لتنويعها.',
      'تلقائي',
      'أخضر',
      'بنفسجي',
      'برتقالي',
      'وردي',
      'سماوي',
      'أزرق',
      'نيلي',
      'كهرماني',
      'فيروزي',
      'ليموني',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    for (final Text text in tester.widgetList<Text>(find.byType(Text))) {
      expect(text.data ?? '', isNot(contains('???')));
    }
    final Semantics green = _optionSemantics(tester, 'card-palette-0');
    expect(green.properties.label, 'أخضر');
    expect(tester.takeException(), isNull);
  });

  testWidgets('one tap selects a palette, updates semantics and persists it', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final Directory directory = Directory.systemTemp.createTempSync(
      'nasab_palette_prefs_',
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

    final Semantics autoBefore = _optionSemantics(tester, 'card-palette-auto');
    expect(autoBefore.properties.button, isTrue);
    expect(autoBefore.properties.selected, isTrue);
    expect(autoBefore.properties.label, 'Auto');
    final Semantics greenBefore = _optionSemantics(tester, 'card-palette-0');
    expect(greenBefore.properties.selected, isFalse);
    expect(greenBefore.properties.label, 'Green');
    final Size greenSize = tester.getSize(
      find.byKey(const ValueKey<String>('card-palette-0')),
    );
    expect(greenSize.width, greaterThanOrEqualTo(48));
    expect(greenSize.height, greaterThanOrEqualTo(48));

    await tester.tap(find.byKey(const ValueKey<String>('card-palette-0')));
    await tester.pumpAndSettle();

    expect(controller.cardPalette, CardColorPalette.green);
    expect(notifications, 1);
    final Semantics greenAfter = _optionSemantics(tester, 'card-palette-0');
    expect(greenAfter.properties.selected, isTrue);
    expect(
      _optionSemantics(tester, 'card-palette-auto').properties.selected,
      isFalse,
    );
    expect(
      find.byKey(const ValueKey<String>('card-palette-check-green')),
      findsOneWidget,
    );

    // Tapping the same option again is a no-op: no notify, same file.
    await tester.tap(find.byKey(const ValueKey<String>('card-palette-0')));
    await tester.pumpAndSettle();
    expect(notifications, 1);

    final Map<String, dynamic> written =
        jsonDecode(store.file.readAsStringSync()) as Map<String, dynamic>;
    expect(written.keys.toSet(), <String>{
      'language',
      'themeMode',
      'cardPalette',
    });
    expect(written['cardPalette'], 'green');
    final AppPreferencesController reloaded = (await tester.runAsync(
      () => AppPreferencesController.load(storage: store),
    ))!;
    addTearDown(reloaded.dispose);
    expect(reloaded.cardPalette, CardColorPalette.green);
    expect(reloaded.language, AppLanguage.arabic);
    expect(reloaded.themeMode, ThemeMode.system);
  });

  testWidgets(
    'palette changes normal cards only, not center, semantic, sheet or dialog',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: controller,
          builder: (BuildContext context, Widget? child) {
            return MaterialApp(
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.buildTheme(
                Brightness.light,
                controller.cardPalette,
              ),
              home: Scaffold(
                body: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 520,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: <Widget>[
                          const AppCard(
                            key: ValueKey<String>('normal-card'),
                            index: 0,
                            child: Text('normal'),
                          ),
                          const SizedBox(height: 8),
                          const AppCard(
                            key: ValueKey<String>('center-card'),
                            tint: Color(0xFF1E3A8A),
                            side: BorderSide(
                              color: Color(0xFFB5840A),
                              width: 2.4,
                            ),
                            shadows: <BoxShadow>[
                              BoxShadow(
                                color: Color(0x26325E91),
                                offset: Offset(0, 5),
                                blurRadius: 14,
                              ),
                            ],
                            showDeco: false,
                            child: Text('center'),
                          ),
                          const SizedBox(height: 8),
                          const AppCard(
                            key: ValueKey<String>('semantic-card'),
                            tint: Color(0xFFFEF2F2),
                            side: BorderSide(color: Color(0xFFB91C1C)),
                            shadows: <BoxShadow>[],
                            showDeco: false,
                            child: Text('semantic'),
                          ),
                          const SizedBox(height: 8),
                          const SizedBox(
                            height: 120,
                            child: AppSheetSurface(
                              key: ValueKey<String>('sheet-surface'),
                              child: Center(child: Text('sheet')),
                            ),
                          ),
                          Builder(
                            builder: (BuildContext context) {
                              return TextButton(
                                key: const ValueKey<String>('open-dialog'),
                                onPressed: () {
                                  showDialog<void>(
                                    context: context,
                                    builder: (BuildContext dialogContext) {
                                      return const AppDialogShell(
                                        key: ValueKey<String>('dialog-shell'),
                                        title: 'Dialog',
                                        content: Text('body'),
                                      );
                                    },
                                  );
                                },
                                child: const Text('open dialog'),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: SettingsPage(preferences: controller)),
                  ],
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        _cardFill(tester, const ValueKey<String>('normal-card')),
        const Color(0xFFDCFCE7),
      );
      final Color centerBefore = _cardFill(
        tester,
        const ValueKey<String>('center-card'),
      );
      final Color semanticBefore = _cardFill(
        tester,
        const ValueKey<String>('semantic-card'),
      );
      final BoxDecoration sheetBefore = _outerDecoration(
        tester,
        const ValueKey<String>('sheet-surface'),
      );

      await tester.tap(find.byKey(const ValueKey<String>('open-dialog')));
      await tester.pumpAndSettle();
      final BoxDecoration dialogBefore = _outerDecoration(
        tester,
        const ValueKey<String>('dialog-shell'),
      );
      final List<Color> dialogGradient =
          (dialogBefore.gradient! as LinearGradient).colors;
      Navigator.of(
        tester.element(find.byKey(const ValueKey<String>('dialog-shell'))),
      ).pop();
      await tester.pumpAndSettle();

      final Finder cyan = find.byKey(const ValueKey<String>('card-palette-4'));
      await tester.ensureVisible(cyan);
      await tester.pumpAndSettle();
      await tester.tap(cyan);
      await tester.pumpAndSettle();

      expect(controller.cardPalette, CardColorPalette.cyan);
      expect(
        _cardFill(tester, const ValueKey<String>('normal-card')),
        const Color(0xFFCFFAFE),
      );
      expect(
        _cardFill(tester, const ValueKey<String>('center-card')),
        centerBefore,
      );
      expect(
        _cardFill(tester, const ValueKey<String>('semantic-card')),
        semanticBefore,
      );
      expect(
        _outerDecoration(tester, const ValueKey<String>('sheet-surface')),
        sheetBefore,
      );

      await tester.tap(find.byKey(const ValueKey<String>('open-dialog')));
      await tester.pumpAndSettle();
      final BoxDecoration dialogAfter = _outerDecoration(
        tester,
        const ValueKey<String>('dialog-shell'),
      );
      expect((dialogAfter.gradient! as LinearGradient).colors, dialogGradient);
      Navigator.of(
        tester.element(find.byKey(const ValueKey<String>('dialog-shell'))),
      ).pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('palette options wrap in reading order for RTL and LTR', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _settingsApp(controller, locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();
    double dx(String key) =>
        tester.getCenter(find.byKey(ValueKey<String>(key))).dx;
    expect(dx('card-palette-auto'), greaterThan(dx('card-palette-0')));
    expect(dx('card-palette-0'), greaterThan(dx('card-palette-1')));

    await tester.pumpWidget(
      _settingsApp(controller, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(dx('card-palette-auto'), lessThan(dx('card-palette-0')));
    expect(dx('card-palette-0'), lessThan(dx('card-palette-1')));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'palette controls render cleanly at 320x640 200% in both directions and themes',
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
          final Finder lime = find.byKey(
            const ValueKey<String>('card-palette-9'),
          );
          final ScrollableState scrollable = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          for (
            double offset = 0;
            offset <= 4000 && lime.evaluate().isEmpty;
            offset += 200
          ) {
            final double maxNow = scrollable.position.maxScrollExtent;
            scrollable.position.jumpTo(offset.clamp(0, maxNow));
            await tester.pumpAndSettle();
          }
          expect(lime, findsOneWidget);
          await tester.ensureVisible(lime);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(lime);
          await tester.pumpAndSettle();
          expect(controller.cardPalette, CardColorPalette.lime);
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
              theme: AppTheme.buildTheme(brightness, CardColorPalette.pink),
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
