import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/shared/design/app_design.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/features/backup/view/restore_screen.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';
import 'package:nasab/features/trees/view/start_screen.dart';
import 'package:nasab/main.dart' as entrypoint;

import '../support/local_tree_fixtures.dart';

class _DelayedRepository implements FamilyRepository {
  _DelayedRepository(this.ids);

  final Future<List<FamilyTreeId>> ids;

  @override
  Future<void> deleteTree(FamilyTreeId id) async {}

  @override
  Future<List<FamilyTreeId>> listTreeIds() => ids;

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async => null;

  @override
  Future<void> saveTree(FamilyTree tree) async {}
}

class _EmptyRepository implements FamilyRepository {
  @override
  Future<void> deleteTree(FamilyTreeId id) async {}

  @override
  Future<List<FamilyTreeId>> listTreeIds() async => const <FamilyTreeId>[];

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async => null;

  @override
  Future<void> saveTree(FamilyTree tree) async {}
}

const List<String> _fontAssets = <String>[
  'assets/fonts/Tajawal-Regular.ttf',
  'assets/fonts/Tajawal-Medium.ttf',
  'assets/fonts/Tajawal-Bold.ttf',
];

AppPreferencesController _controller({
  AppLanguage language = AppLanguage.arabic,
  ThemeMode themeMode = ThemeMode.light,
}) {
  final AppPreferencesController controller = AppPreferencesController(
    initial: AppPreferences(language: language, themeMode: themeMode),
  );
  addTearDown(controller.dispose);
  return controller;
}

LocalTreesController _seededTrees() {
  final LocalTreesController controller = LocalTreesController(
    initial: LocalTreeCatalog.fromTrees(<FamilyTree>[syntheticDemoTree()]),
  );
  addTearDown(controller.dispose);
  return controller;
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required AppPreferencesController controller,
  LocalTreesController? trees,
}) async {
  await tester.pumpWidget(
    NasabApp(preferences: controller, trees: trees ?? _seededTrees()),
  );
  await tester.pumpAndSettle();
}

Finder _navDestination(String name) =>
    find.byKey(ValueKey<String>('nav-$name'));

Finder _navLabel(String label) => find.descendant(
  of: find.byKey(const ValueKey<String>('app-navigation')),
  matching: find.text(label),
);

Future<void> _tapSetting(WidgetTester tester, String key) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

TextDirection _pageDirection(WidgetTester tester, String pageName) =>
    Directionality.of(
      tester.element(find.byKey(ValueKey<String>('page-$pageName'))),
    );

void _expectNoOverflow(WidgetTester tester, String context) {
  expect(tester.takeException(), isNull, reason: context);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader loader = FontLoader('Tajawal');
    for (final String asset in _fontAssets) {
      final ByteData data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(50000), reason: asset);
      loader.addFont(Future<ByteData>.value(data));
    }
    await loader.load();
  });

  testWidgets('boots on the tree section in Arabic with four destinations', (
    WidgetTester tester,
  ) async {
    final AppPreferencesController controller = _controller();

    await _pumpApp(tester, controller: controller);

    expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('page-title-tree')),
      findsOneWidget,
    );
    expect(find.text('شجرة العائلة'), findsOneWidget);
    expect(_pageDirection(tester, 'tree'), TextDirection.rtl);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('app-bar-title')))
          .data,
      'نَسَب',
    );

    final NavigationBar navigation = tester.widget<NavigationBar>(
      find.byKey(const ValueKey<String>('app-navigation')),
    );
    expect(navigation.selectedIndex, 0);
    expect(navigation.destinations, hasLength(4));
    for (final String label in <String>[
      'الشجرة',
      'الأفراد',
      'أشجاري',
      'الإعدادات',
    ]) {
      expect(_navLabel(label), findsOneWidget, reason: label);
    }
    expect(find.text('الذكريات'), findsNothing);
    expect(find.text('Memories'), findsNothing);
    _expectNoOverflow(tester, 'Arabic tree shell');
  });

  testWidgets('defaults to Arabic even on an English device locale', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localesTestValue = <Locale>[
      const Locale('en', 'US'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      NasabApp(preferences: controller, trees: _seededTrees()),
    );
    await tester.pumpAndSettle();

    expect(controller.language, AppLanguage.arabic);
    expect(controller.locale, const Locale('ar'));
    expect(find.text('شجرة العائلة'), findsOneWidget);
    expect(find.text('Family tree'), findsNothing);
    expect(_pageDirection(tester, 'tree'), TextDirection.rtl);
    expect(_navLabel('الشجرة'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
      const Locale('ar'),
    );
    _expectNoOverflow(tester, 'Arabic default');
  });

  testWidgets('follows an English device locale when language is system', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localesTestValue = <Locale>[
      const Locale('en', 'US'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final AppPreferencesController controller = _controller(
      language: AppLanguage.system,
    );

    await _pumpApp(tester, controller: controller);

    expect(find.text('Family tree'), findsOneWidget);
    expect(_pageDirection(tester, 'tree'), TextDirection.ltr);
    expect(_navLabel('Tree'), findsOneWidget);
    expect(_navLabel('People'), findsOneWidget);
    expect(_navLabel('My trees'), findsOneWidget);
    expect(_navLabel('Settings'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('app-bar-title')))
          .data,
      'Nasab',
    );
    _expectNoOverflow(tester, 'English system locale');
  });

  testWidgets('falls back to Arabic when the device locale is unsupported', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localesTestValue = <Locale>[
      const Locale('fr', 'FR'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final AppPreferencesController controller = _controller(
      language: AppLanguage.system,
    );

    await _pumpApp(tester, controller: controller);

    expect(find.text('شجرة العائلة'), findsOneWidget);
    expect(_pageDirection(tester, 'tree'), TextDirection.rtl);
    expect(_navLabel('الشجرة'), findsOneWidget);
    _expectNoOverflow(tester, 'unsupported locale fallback');
  });

  testWidgets('navigates across the four sections and back to the tree', (
    WidgetTester tester,
  ) async {
    final AppPreferencesController controller = _controller();
    await _pumpApp(tester, controller: controller);

    await tester.tap(_navDestination('people'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('page-people')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('page-tree')), findsNothing);
    expect(find.text('أفراد العائلة'), findsOneWidget);
    expect(
      tester
          .widget<NavigationBar>(
            find.byKey(const ValueKey<String>('app-navigation')),
          )
          .selectedIndex,
      1,
    );

    await tester.tap(_navDestination('trees'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('page-trees')), findsOneWidget);
    expect(find.text('أشجار العائلة'), findsOneWidget);

    await tester.tap(_navDestination('settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('page-settings')), findsOneWidget);
    expect(find.text('المظهر'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('theme-system')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('theme-light')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('theme-dark')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('language-system')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('language-arabic')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('language-english')),
      findsOneWidget,
    );

    await tester.tap(_navDestination('tree'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
    expect(find.text('شجرة العائلة'), findsOneWidget);
    expect(
      tester
          .widget<NavigationBar>(
            find.byKey(const ValueKey<String>('app-navigation')),
          )
          .selectedIndex,
      0,
    );
    _expectNoOverflow(tester, 'section navigation');
  });

  testWidgets('mirrors navigation order for RTL and LTR layouts', (
    WidgetTester tester,
  ) async {
    final AppPreferencesController controller = _controller();
    await _pumpApp(tester, controller: controller);

    final double arabicTree = tester.getCenter(_navDestination('tree')).dx;
    final double arabicSettings = tester
        .getCenter(_navDestination('settings'))
        .dx;
    expect(arabicTree, greaterThan(arabicSettings));

    await tester.tap(_navDestination('settings'));
    await tester.pumpAndSettle();
    await _tapSetting(tester, 'language-english');

    expect(_pageDirection(tester, 'settings'), TextDirection.ltr);
    final double englishTree = tester.getCenter(_navDestination('tree')).dx;
    final double englishSettings = tester
        .getCenter(_navDestination('settings'))
        .dx;
    expect(englishTree, lessThan(englishSettings));
    _expectNoOverflow(tester, 'direction mirroring');
  });

  testWidgets(
    'switches language from settings and updates all labels at once',
    (WidgetTester tester) async {
      tester.platformDispatcher.localesTestValue = <Locale>[
        const Locale('en', 'US'),
      ];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final AppPreferencesController controller = _controller();
      await _pumpApp(tester, controller: controller);

      expect(_pageDirection(tester, 'tree'), TextDirection.rtl);
      await tester.tap(_navDestination('settings'));
      await tester.pumpAndSettle();

      await _tapSetting(tester, 'language-english');

      expect(controller.language, AppLanguage.english);
      expect(controller.locale, const Locale('en'));
      expect(_pageDirection(tester, 'settings'), TextDirection.ltr);
      expect(_navLabel('Tree'), findsOneWidget);
      expect(_navLabel('Settings'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Device language'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('page-settings')),
        findsOneWidget,
      );
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
        const Locale('en'),
      );

      await _tapSetting(tester, 'language-arabic');

      expect(controller.language, AppLanguage.arabic);
      expect(_pageDirection(tester, 'settings'), TextDirection.rtl);
      expect(_navLabel('الشجرة'), findsOneWidget);
      expect(find.text('المظهر'), findsOneWidget);
      expect(find.text('اللغة'), findsOneWidget);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
        const Locale('ar'),
      );

      await _tapSetting(tester, 'language-system');

      expect(controller.language, AppLanguage.system);
      expect(controller.locale, isNull);
      expect(_pageDirection(tester, 'settings'), TextDirection.ltr);
      expect(find.text('Appearance'), findsOneWidget);
      expect(_navLabel('Settings'), findsOneWidget);
      _expectNoOverflow(tester, 'language switching');
    },
  );

  testWidgets('switches theme mode and follows system brightness', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final AppPreferencesController controller = _controller(
      themeMode: ThemeMode.system,
    );
    await _pumpApp(tester, controller: controller);

    BuildContext page = tester.element(
      find.byKey(const ValueKey<String>('page-tree')),
    );
    expect(Theme.of(page).brightness, Brightness.dark);
    expect(Theme.of(page).colorScheme.surface, const Color(0xFF111827));
    expect(Theme.of(page).scaffoldBackgroundColor, const Color(0xFF0B1220));

    await tester.tap(_navDestination('settings'));
    await tester.pumpAndSettle();
    await _tapSetting(tester, 'theme-light');

    page = tester.element(find.byKey(const ValueKey<String>('page-settings')));
    expect(controller.themeMode, ThemeMode.light);
    expect(Theme.of(page).brightness, Brightness.light);
    expect(Theme.of(page).colorScheme.surface, const Color(0xFFFFFFFF));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await _tapSetting(tester, 'theme-dark');

    page = tester.element(find.byKey(const ValueKey<String>('page-settings')));
    expect(controller.themeMode, ThemeMode.dark);
    expect(Theme.of(page).brightness, Brightness.dark);
    expect(Theme.of(page).colorScheme.surface, const Color(0xFF111827));

    await _tapSetting(tester, 'theme-system');
    expect(controller.themeMode, ThemeMode.system);
    expect(
      Theme.of(
        tester.element(find.byKey(const ValueKey<String>('page-settings'))),
      ).brightness,
      Brightness.dark,
    );

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    page = tester.element(find.byKey(const ValueKey<String>('page-settings')));
    expect(Theme.of(page).brightness, Brightness.light);
    expect(Theme.of(page).colorScheme.surface, const Color(0xFFFFFFFF));
    _expectNoOverflow(tester, 'theme switching');
  });

  testWidgets(
    'loading screen carries theme, locale, background and primary spinner',
    (WidgetTester tester) async {
      final Completer<List<FamilyTreeId>> completer =
          Completer<List<FamilyTreeId>>();
      final _DelayedRepository repository = _DelayedRepository(
        completer.future,
      );
      final AppPreferencesController controller = AppPreferencesController(
        initial: const AppPreferences(
          language: AppLanguage.arabic,
          themeMode: ThemeMode.dark,
          cardPalette: CardColorPalette.purple,
        ),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        NasabApp(preferences: controller, repository: repository),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('nasab-loading')),
        findsOneWidget,
      );
      expect(find.byType(AppBackground), findsOneWidget);
      final CircularProgressIndicator spinner = tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          );
      expect(
        spinner.color ??
            Theme.of(tester.element(find.byType(CircularProgressIndicator)))
                .progressIndicatorTheme
                .color,
        const Color(0xFFA5B4FC),
      );
      final MaterialApp app = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(
        app.theme,
        AppTheme.buildTheme(Brightness.light, CardColorPalette.purple),
      );
      expect(
        app.darkTheme,
        AppTheme.buildTheme(Brightness.dark, CardColorPalette.purple),
      );
      expect(app.themeMode, ThemeMode.dark);
      expect(app.locale, const Locale('ar'));
      _expectNoOverflow(tester, 'loading screen');

      completer.complete(const <FamilyTreeId>[]);
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('nasab-loading')), findsNothing);
    },
  );

  testWidgets(
    'navigation bar shell uses the Vocas gradient, border, shadows and selected pill',
    (WidgetTester tester) async {
      final AppPreferencesController controller = _controller();
      await _pumpApp(tester, controller: controller);

      final DecoratedBox shell = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey<String>('app-navigation-shell')),
      );
      final BoxDecoration decoration = shell.decoration as BoxDecoration;
      final LinearGradient gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors, const <Color>[
        Color(0xFFFFFFFF),
        Color(0xFFF1F5F9),
      ]);
      expect(
        decoration.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(28)),
      );
      expect(
        decoration.border,
        const Border(top: BorderSide(color: Color(0xFFFFFFFF), width: 2)),
      );
      expect(decoration.boxShadow, const <BoxShadow>[
        BoxShadow(
          color: Color(0x21325E91),
          offset: Offset(0, -8),
          blurRadius: 24,
        ),
        BoxShadow(
          color: Color(0x1722577C),
          offset: Offset(0, -1),
          blurRadius: 4,
        ),
      ]);
      final NavigationBar bar = tester.widget<NavigationBar>(
        find.byKey(const ValueKey<String>('app-navigation')),
      );
      expect(bar.backgroundColor, Colors.transparent);
      expect(bar.indicatorColor, Colors.transparent);
      expect(bar.elevation, 0);

      final Finder pill = find.byKey(const ValueKey<String>('nav-pill-tree'));
      expect(pill, findsOneWidget);
      expect(tester.getSize(pill), const Size(52, 32));
      final Container pillContainer = tester.widget<Container>(pill);
      final BoxDecoration pillDecoration =
          pillContainer.decoration! as BoxDecoration;
      expect((pillDecoration.gradient! as LinearGradient).colors, const <Color>[
        Color(0xFF4F46E5),
        Color(0xFF0E7490),
      ]);
      expect(pillDecoration.borderRadius, BorderRadius.circular(16));
      expect(
        pillDecoration.border,
        Border.all(color: const Color(0xFFFFFFFF), width: 1.5),
      );
      expect(pillDecoration.boxShadow, const <BoxShadow>[
        BoxShadow(
          color: Color(0x404F46E5),
          offset: Offset(0, 6),
          blurRadius: 14,
        ),
        BoxShadow(
          color: Color(0x1722577C),
          offset: Offset(0, 2),
          blurRadius: 5,
        ),
      ]);
      final Icon pillIcon = tester.widget<Icon>(
        find.descendant(of: pill, matching: find.byType(Icon)),
      );
      expect(pillIcon.size, 24);
      expect(pillIcon.color, Colors.white);
      _expectNoOverflow(tester, 'navigation shell');
    },
  );

  testWidgets(
    'shell paints one background across tabs and palette changes preserve tab and scroll',
    (WidgetTester tester) async {
      final AppPreferencesController controller = _controller();
      await _pumpApp(tester, controller: controller);
      expect(find.byType(AppBackground), findsOneWidget);

      for (final String destination in <String>[
        'people',
        'trees',
        'settings',
      ]) {
        await tester.tap(_navDestination(destination));
        await tester.pumpAndSettle();
        expect(find.byType(AppBackground), findsOneWidget, reason: destination);
      }

      final Finder settingsScroll = find.descendant(
        of: find.byKey(const ValueKey<String>('page-settings')),
        matching: find.byType(Scrollable),
      );
      final Finder paletteGreen = find.byKey(
        const ValueKey<String>('card-palette-0'),
      );
      await tester.ensureVisible(paletteGreen);
      await tester.pumpAndSettle();
      final double offsetBefore = tester
          .state<ScrollableState>(settingsScroll)
          .position
          .pixels;
      expect(offsetBefore, greaterThan(0));

      await tester.tap(paletteGreen);
      await tester.pumpAndSettle();

      expect(controller.cardPalette, CardColorPalette.green);
      expect(
        find.byKey(const ValueKey<String>('page-settings')),
        findsOneWidget,
      );
      final BuildContext page = tester.element(
        find.byKey(const ValueKey<String>('page-settings')),
      );
      expect(
        Theme.of(page).extension<AppDesignColors>()!.palette,
        CardColorPalette.green,
      );
      expect(
        tester
            .widget<NavigationBar>(
              find.byKey(const ValueKey<String>('app-navigation')),
            )
            .selectedIndex,
        3,
      );
      expect(
        tester.state<ScrollableState>(settingsScroll).position.pixels,
        offsetBefore,
      );
      expect(find.byType(AppBackground), findsOneWidget);
      _expectNoOverflow(tester, 'palette change in shell');
    },
  );

  testWidgets('new tree dialog uses the AppDialogShell gradient', (
    WidgetTester tester,
  ) async {
    final LocalTreesController trees = _seededTrees();
    final AppPreferencesController controller = _controller();
    await _pumpApp(tester, controller: controller, trees: trees);

    await tester.tap(_navDestination('trees'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('trees-create-new')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('new-tree-dialog')),
      findsOneWidget,
    );
    final AppDialogShell shell = tester.widget<AppDialogShell>(
      find.byType(AppDialogShell),
    );
    expect(shell.title, isNotNull);
    final DecoratedBox box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AppDialogShell),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final BoxDecoration decoration = box.decoration as BoxDecoration;
    expect((decoration.gradient! as LinearGradient).colors, const <Color>[
      Color(0xFFFFFFFF),
      Color(0xFFF1F5F9),
    ]);
    expect(
      decoration.border,
      Border.all(color: const Color(0xFF475569), width: 2),
    );
    await tester.tap(find.byKey(const ValueKey<String>('new-tree-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('new-tree-dialog')), findsNothing);
  });

  testWidgets('applies the bundled Tajawal font in rendered text', (
    WidgetTester tester,
  ) async {
    final AppPreferencesController controller = _controller();
    await _pumpApp(tester, controller: controller);

    final BuildContext page = tester.element(
      find.byKey(const ValueKey<String>('page-tree')),
    );
    expect(Theme.of(page).textTheme.bodyLarge?.fontFamily, 'Tajawal');
    expect(
      DefaultTextStyle.of(
        tester.element(find.byKey(const ValueKey<String>('app-bar-title'))),
      ).style.fontFamily,
      'Tajawal',
    );
    final Text title = tester.widget<Text>(
      find.byKey(const ValueKey<String>('page-title-tree')),
    );
    expect(title.style?.fontFamily, 'Tajawal');
    final Text navLabel = tester.widget<Text>(_navLabel('الشجرة'));
    expect(navLabel.style?.fontFamily, 'Tajawal');
    for (final String asset in _fontAssets) {
      expect(await rootBundle.load(asset), isNotNull, reason: asset);
    }
    _expectNoOverflow(tester, 'Tajawal rendering');
  });

  testWidgets(
    'renders all sections in Arabic and English on a narrow screen at 200% text',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final AppPreferencesController controller = _controller();
      await _pumpApp(tester, controller: controller);

      for (final String destination in <String>[
        'tree',
        'people',
        'trees',
        'settings',
      ]) {
        final Size size = tester.getSize(_navDestination(destination));
        expect(
          size.width,
          greaterThanOrEqualTo(48),
          reason: '$destination touch width',
        );
        expect(
          size.height,
          greaterThanOrEqualTo(48),
          reason: '$destination touch height',
        );
        await tester.tap(_navDestination(destination));
        await tester.pumpAndSettle();
        expect(
          find.byKey(ValueKey<String>('page-$destination')),
          findsOneWidget,
        );
        _expectNoOverflow(tester, 'narrow Arabic $destination');
      }

      await _tapSetting(tester, 'language-english');
      for (final String destination in <String>[
        'tree',
        'people',
        'trees',
        'settings',
      ]) {
        await tester.tap(_navDestination(destination));
        await tester.pumpAndSettle();
        expect(
          find.byKey(ValueKey<String>('page-$destination')),
          findsOneWidget,
        );
        expect(_pageDirection(tester, destination), TextDirection.ltr);
        _expectNoOverflow(tester, 'narrow English $destination');
      }

      await tester.tap(_navDestination('settings'));
      await tester.pumpAndSettle();
      await _tapSetting(tester, 'theme-dark');
      expect(
        Theme.of(
          tester.element(find.byKey(const ValueKey<String>('page-settings'))),
        ).brightness,
        Brightness.dark,
      );
      _expectNoOverflow(tester, 'narrow dark settings');
    },
  );

  testWidgets('application entrypoint starts on the start screen', (
    WidgetTester tester,
  ) async {
    final Directory docs = Directory.systemTemp.createTempSync(
      'nasab_entrypoint_',
    );
    const MethodChannel pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    const MethodChannel keyChannel = MethodChannel(
      'nasab/device_key_store',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (
          MethodCall call,
        ) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return docs.path;
          }
          return null;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(keyChannel, (MethodCall call) async {
          expect(call.method, 'getOrCreateDatabaseKey');
          final Map<Object?, Object?> arguments =
              call.arguments as Map<Object?, Object?>;
          expect(arguments['namespace'], 'development');
          return 'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(keyChannel, null);
      try {
        if (docs.existsSync()) {
          docs.deleteSync(recursive: true);
        }
      } catch (_) {
        // Windows may keep the database handle open for the test process.
      }
    });

    await tester.pumpWidget(const SizedBox.shrink());
    entrypoint.main();
    final Finder startPage = find.byKey(const ValueKey<String>('page-start'));
    for (int i = 0; i < 600; i++) {
      if (startPage.evaluate().isNotEmpty) {
        break;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.byType(NasabApp), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('page-start')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('start-create-tree')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('app-navigation')), findsNothing);
    expect(
      File('${docs.path}${Platform.pathSeparator}nasab_dev.db').existsSync(),
      isTrue,
    );
    expect(
      File('${docs.path}${Platform.pathSeparator}nasab.db').existsSync(),
      isFalse,
    );
    _expectNoOverflow(tester, 'entrypoint boot');
  });

  testWidgets(
    'production tree wiring opens how are we related without changing center',
    (WidgetTester tester) async {
      final AppPreferencesController controller = _controller();
      await _pumpApp(tester, controller: controller);

      final TreeScreen screen = tester.widget<TreeScreen>(
        find.byType(TreeScreen),
      );
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      final Finder explainButton = find.byKey(
        const ValueKey<String>('tree-explain'),
      );
      expect(explainButton, findsOneWidget);
      await tester.tap(explainButton);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-explain-targets')),
        findsOneWidget,
      );
      final Finder targetRow = find.byKey(
        const ValueKey<String>('tree-explain-target-s4'),
      );
      await tester.scrollUntilVisible(
        targetRow,
        120,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey<String>('tree-explain-targets')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(targetRow);
      await tester.pumpAndSettle();
      expect(screen.tree.people, isNotEmpty);

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سالم',
      );
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(find.text('ابني فهد. إذن فهد ابني.'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-close')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سالم',
      );
      _expectNoOverflow(tester, 'production explanation panel');
    },
  );

  testWidgets(
    'starts on the start screen and creates the first tree by name only',
    (WidgetTester tester) async {
      final AppPreferencesController controller = _controller();
      final LocalTreesController trees = LocalTreesController();
      addTearDown(trees.dispose);
      await _pumpApp(tester, controller: controller, trees: trees);

      expect(find.byKey(const ValueKey<String>('page-start')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('app-navigation')),
        findsNothing,
      );
      expect(find.byType(TextFormField), findsOneWidget);
      final OutlinedButton restore = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey<String>('start-restore-backup')),
      );
      expect(restore.onPressed, isNotNull);

      await tester.enterText(
        find.byKey(const ValueKey<String>('start-tree-name-field')),
        '  عائلة الاختبار  ',
      );
      await tester.tap(find.byKey(const ValueKey<String>('start-create-tree')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('page-start')), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('app-navigation')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
      expect(trees.hasTrees, isTrue);
      expect(trees.trees, hasLength(1));
      final FamilyTree created = trees.activeTree!;
      expect(created.name, 'عائلة الاختبار');
      expect(created.people, isEmpty);
      expect(created.ownerId, isNull);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-active-name')),
            )
            .data,
        'عائلة الاختبار',
      );
      expect(
        find.byKey(const ValueKey<String>('tree-demo-notice')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey<String>('tree-panel')), findsOneWidget);
      expect(find.byType(TreeScreen), findsOneWidget);
      _expectNoOverflow(tester, 'first local tree');
    },
  );

  testWidgets(
    'start screen restore button is enabled and opens the restore screen',
    (WidgetTester tester) async {
      final Directory docs = Directory.systemTemp.createTempSync(
        'nasab_start_restore_',
      );
      const MethodChannel pathProviderChannel = MethodChannel(
        'plugins.flutter.io/path_provider',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, (
            MethodCall call,
          ) async {
            if (call.method == 'getApplicationDocumentsDirectory') {
              return docs.path;
            }
            return null;
          });
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(pathProviderChannel, null);
        if (docs.existsSync()) {
          docs.deleteSync(recursive: true);
        }
      });
      final LocalTreesController trees = LocalTreesController(
        repository: _EmptyRepository(),
      );
      addTearDown(trees.dispose);
      final AppPreferencesController controller = _controller();
      await _pumpApp(tester, controller: controller, trees: trees);

      final Finder restoreFinder = find.byKey(
        const ValueKey<String>('start-restore-backup'),
      );
      final OutlinedButton restore = tester.widget<OutlinedButton>(
        restoreFinder,
      );
      expect(restore.onPressed, isNotNull);

      await tester.tap(restoreFinder);
      await tester.pumpAndSettle();

      expect(find.byType(RestoreScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('restore-pick-file')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-file-path')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-inspect')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-password')),
        findsNothing,
      );
      _expectNoOverflow(tester, 'start screen restore sheet');
    },
  );

  testWidgets(
    'switches two identically named local trees without mixing people or perspective',
    (WidgetTester tester) async {
      final FamilyTree treeA = treeFromPeople(
        id: 'a',
        name: 'عائلة واحدة',
        ownerId: 'p1',
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
          Person(id: PersonId('p2'), displayName: 'سالم', sex: PersonSex.male),
        ],
      );
      final FamilyTree treeB = treeFromPeople(
        id: 'b',
        name: 'عائلة واحدة',
        ownerId: 'p1',
        people: <Person>[
          Person(
            id: PersonId('p1'),
            displayName: 'نورة',
            sex: PersonSex.female,
          ),
          Person(id: PersonId('p2'), displayName: 'خالد', sex: PersonSex.male),
        ],
      );
      final LocalTreesController trees = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[
          treeA,
          treeB,
        ], activeTreeId: treeA.id),
      );
      addTearDown(trees.dispose);
      final AppPreferencesController controller = _controller();
      await _pumpApp(tester, controller: controller, trees: trees);

      expect(find.text('أحمد'), findsOneWidget);
      expect(find.text('نورة'), findsNothing);
      expect(find.text('القرابة من منظور أحمد'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-active-name')),
            )
            .data,
        'عائلة واحدة',
      );

      final NodePosition salemOccurrence = TreeLayout.compute(treeA).registry
          .primaryOccurrenceOf(PersonId('p2'))!;
      final Finder salemCard = find.byKey(
        ValueKey<String>('tree-card-${salemOccurrence.occurrenceId.value}'),
      );
      await tester.ensureVisible(salemCard);
      await tester.pumpAndSettle();
      await tester.tap(salemCard);
      await tester.pumpAndSettle();
      expect(find.text('القرابة من منظور سالم'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('nav-trees')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('page-trees')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tree-item-a')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tree-item-b')), findsOneWidget);
      expect(find.text('عائلة واحدة'), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey<String>('tree-active-badge-a')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tree-active-badge-b')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey<String>('tree-item-tap-b')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
      expect(trees.activeTreeId, FamilyTreeId('b'));
      expect(find.text('نورة'), findsOneWidget);
      expect(find.text('أحمد'), findsNothing);
      expect(find.text('القرابة من منظور نورة'), findsOneWidget);
      expect(find.text('القرابة من منظور سالم'), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('nav-trees')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-item-tap-a')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
      expect(trees.activeTreeId, FamilyTreeId('a'));
      expect(find.text('أحمد'), findsOneWidget);
      expect(find.text('نورة'), findsNothing);
      expect(find.text('القرابة من منظور سالم'), findsOneWidget);
      _expectNoOverflow(tester, 'two identically named local trees');
    },
  );

  testWidgets('creates a second same-named tree from the trees section', (
    WidgetTester tester,
  ) async {
    final FamilyTree first = treeFromPeople(
      id: 'a',
      name: 'عائلة مكررة',
      people: <Person>[
        Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
      ],
    );
    final LocalTreesController trees = LocalTreesController(
      initial: LocalTreeCatalog.fromTrees(<FamilyTree>[first]),
    );
    addTearDown(trees.dispose);
    final AppPreferencesController controller = _controller();
    await _pumpApp(tester, controller: controller, trees: trees);

    await tester.tap(find.byKey(const ValueKey<String>('nav-trees')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('trees-create-new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('new-tree-name-field')),
      'عائلة مكررة',
    );
    await tester.tap(find.byKey(const ValueKey<String>('new-tree-confirm')));
    await tester.pumpAndSettle();

    expect(trees.trees, hasLength(2));
    final FamilyTree second = trees.trees.last;
    expect(second.name, 'عائلة مكررة');
    expect(second.id, isNot(first.id));
    expect(second.people, isEmpty);
    expect(trees.activeTreeId, second.id);
    expect(find.byKey(const ValueKey<String>('page-trees')), findsOneWidget);
    expect(find.text('عائلة مكررة'), findsNWidgets(2));
    expect(
      find.byKey(const ValueKey<String>('tree-active-badge-tree-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('tree-active-badge-a')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('tree-item-tap-a')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
    expect(trees.activeTreeId, first.id);
    expect(find.text('أحمد'), findsOneWidget);
    _expectNoOverflow(tester, 'second same-named tree');
  });
}
