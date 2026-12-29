import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';
import 'package:nasab/features/trees/view/start_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    home: child,
  );
}

Future<void> _noopRestore(BuildContext context) async {}

void main() {
  testWidgets(
    'start screen asks only for a tree name and shows the restore option',
    (WidgetTester tester) async {
      final LocalTreesController controller = LocalTreesController();
      addTearDown(controller.dispose);
      bool restoreRequested = false;

      await tester.pumpWidget(
        _wrap(
          StartScreen(
            controller: controller,
            onRestoreBackup: (BuildContext context) async {
              restoreRequested = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('page-start')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('start-app-bar-title')),
        findsOneWidget,
      );
      expect(find.text('ابدأ شجرتك'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('start-tree-name-field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('start-create-tree')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('start-restore-backup')),
        findsOneWidget,
      );
      final OutlinedButton restore = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey<String>('start-restore-backup')),
      );
      expect(restore.onPressed, isNotNull);
      expect(find.text('استعادة من نسخة احتياطية'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('start-restore-backup')),
      );
      await tester.pump();
      expect(restoreRequested, isTrue);
      expect(
        find.byKey(const ValueKey<String>('app-navigation')),
        findsNothing,
      );
      expect(controller.isEmpty, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('rejects blank names and creates a tree from the entered name', (
    WidgetTester tester,
  ) async {
    final LocalTreesController controller = LocalTreesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(StartScreen(controller: controller, onRestoreBackup: _noopRestore)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('start-create-tree')));
    await tester.pumpAndSettle();
    expect(find.text('أدخل اسم الشجرة'), findsWidgets);
    expect(controller.isEmpty, isTrue);

    await tester.enterText(
      find.byKey(const ValueKey<String>('start-tree-name-field')),
      '   ',
    );
    await tester.tap(find.byKey(const ValueKey<String>('start-create-tree')));
    await tester.pumpAndSettle();
    expect(controller.isEmpty, isTrue);

    await tester.enterText(
      find.byKey(const ValueKey<String>('start-tree-name-field')),
      '  عائلة الاختبار  ',
    );
    await tester.tap(find.byKey(const ValueKey<String>('start-create-tree')));
    await tester.pumpAndSettle();

    expect(controller.hasTrees, isTrue);
    expect(controller.trees, hasLength(1));
    final FamilyTree tree = controller.activeTree!;
    expect(tree.name, 'عائلة الاختبار');
    expect(tree.people, isEmpty);
    expect(tree.id, FamilyTreeId('tree-1'));
    expect(tree.ownerId, isNull);
  });

  testWidgets(
    'renders in Arabic and English on a narrow screen at 200% text without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        final LocalTreesController controller = LocalTreesController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _wrap(
            StartScreen(controller: controller, onRestoreBackup: _noopRestore),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('page-start')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('start-tree-name-field')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: locale.languageCode);
      }
    },
  );
}
