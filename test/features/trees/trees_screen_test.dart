import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';
import 'package:nasab/features/trees/view/trees_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

import '../../support/local_tree_fixtures.dart';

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
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
    'lists two identically named trees and switches them by identity',
    (WidgetTester tester) async {
      final FamilyTree first = treeFromPeople(
        id: 'tree-a',
        name: 'عائلة واحدة',
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
          Person(id: PersonId('p2'), displayName: 'سالم', sex: PersonSex.male),
        ],
      );
      final FamilyTree second = treeFromPeople(
        id: 'tree-b',
        name: 'عائلة واحدة',
        people: <Person>[
          Person(
            id: PersonId('p1'),
            displayName: 'نورة',
            sex: PersonSex.female,
          ),
        ],
      );
      final LocalTreesController controller = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[
          first,
          second,
        ], activeTreeId: first.id),
      );
      addTearDown(controller.dispose);
      final List<FamilyTreeId> opened = <FamilyTreeId>[];

      await tester.pumpWidget(
        _wrap(
          TreesScreen(
            controller: controller,
            onOpenTree: (FamilyTreeId id) => opened.add(id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('page-trees')), findsOneWidget);
      expect(find.text('أشجار العائلة'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('tree-item-tree-a')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tree-item-tree-b')),
        findsOneWidget,
      );
      expect(find.text('عائلة واحدة'), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey<String>('tree-active-badge-tree-a')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tree-active-badge-tree-b')),
        findsNothing,
      );
      expect(find.text('الأفراد: ٢'), findsOneWidget);
      expect(find.text('الأفراد: ١'), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(find.text('١'), findsOneWidget);
      expect(find.text('٢'), findsOneWidget);
      final AppCard activeTreeCard = tester.widget<AppCard>(
        find.byKey(const ValueKey<String>('tree-item-tree-a')),
      );
      final AppCard inactiveTreeCard = tester.widget<AppCard>(
        find.byKey(const ValueKey<String>('tree-item-tree-b')),
      );
      expect(
        activeTreeCard.side,
        BorderSide(color: AppTheme.light.colorScheme.primary, width: 2),
      );
      expect(
        inactiveTreeCard.side,
        const BorderSide(color: Color(0xFFE2D8C4), width: 2),
      );
      expect(activeTreeCard.tint, const Color(0xFFEEF2FF));

      await tester.tap(
        find.byKey(const ValueKey<String>('tree-item-tap-tree-b')),
      );
      await tester.pumpAndSettle();

      expect(controller.activeTreeId, second.id);
      expect(controller.activeTree, same(second));
      expect(controller.treeById(first.id), same(first));
      expect(opened, <FamilyTreeId>[second.id]);
      expect(
        find.byKey(const ValueKey<String>('tree-active-badge-tree-b')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tree-active-badge-tree-a')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('tree-item-tap-tree-a')),
      );
      await tester.pumpAndSettle();

      expect(controller.activeTreeId, first.id);
      expect(controller.activeTree, same(first));
      expect(controller.activeTree!.people, hasLength(2));
      expect(opened, <FamilyTreeId>[second.id, first.id]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('creates a new tree from the list dialog with a name only', (
    WidgetTester tester,
  ) async {
    final LocalTreesController controller = LocalTreesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrap(TreesScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('trees-empty')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('tree-item-tree-1')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('trees-create-new')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('new-tree-dialog')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('new-tree-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('أدخل اسم الشجرة'), findsWidgets);
    expect(controller.isEmpty, isTrue);
    expect(
      find.byKey(const ValueKey<String>('new-tree-dialog')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('new-tree-name-field')),
      'عائلة مكررة',
    );
    await tester.tap(find.byKey(const ValueKey<String>('new-tree-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('new-tree-dialog')), findsNothing);
    expect(controller.trees, hasLength(1));
    final FamilyTree first = controller.trees.single;
    expect(first.name, 'عائلة مكررة');
    expect(first.id, FamilyTreeId('tree-1'));
    expect(controller.activeTreeId, first.id);
    expect(find.byKey(const ValueKey<String>('trees-empty')), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('trees-create-new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('new-tree-name-field')),
      'عائلة مكررة',
    );
    await tester.tap(find.byKey(const ValueKey<String>('new-tree-confirm')));
    await tester.pumpAndSettle();

    expect(controller.trees, hasLength(2));
    final FamilyTree second = controller.trees.last;
    expect(second.name, 'عائلة مكررة');
    expect(second.id, FamilyTreeId('tree-2'));
    expect(second.id, isNot(first.id));
    expect(controller.activeTreeId, second.id);
    expect(
      find.byKey(const ValueKey<String>('tree-item-tree-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('tree-item-tree-2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('tree-active-badge-tree-2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('tree-active-badge-tree-1')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('trees-create-new')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('new-tree-cancel')));
    await tester.pumpAndSettle();
    expect(controller.trees, hasLength(2));
    expect(find.byKey(const ValueKey<String>('new-tree-dialog')), findsNothing);
  });

  testWidgets(
    'renders duplicate long names in both languages on a narrow screen at 200% text',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const String longName = 'عائلة الأحمد الكريمة الممتدة عبر الأجيال';
      final LocalTreesController controller = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[
          treeFromPeople(id: 'a', name: longName, people: const <Person>[]),
          treeFromPeople(id: 'b', name: longName, people: const <Person>[]),
        ]),
      );
      addTearDown(controller.dispose);

      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        await tester.pumpWidget(
          _wrap(
            TreesScreen(
              key: ValueKey<String>(locale.languageCode),
              controller: controller,
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('page-trees')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('tree-item-a')),
          findsOneWidget,
        );
        expect(find.text(longName), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('tree-item-b')),
          100,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('tree-item-b')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: locale.languageCode);
      }
    },
  );
}
