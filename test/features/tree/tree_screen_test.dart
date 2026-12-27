import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/layout_fixtures.dart';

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

Iterable<Key> _cardKeys(TreeLayout layout) sync* {
  for (final NodePosition node in layout.nodes) {
    yield ValueKey<String>('tree-card-${node.occurrenceId.value}');
  }
}

void main() {
  testWidgets(
    'renders every card occurrence and repeated-position badges with one identity',
    (WidgetTester tester) async {
      final FamilyTree tree = multiMarriageTree();
      final TreeLayout layout = TreeLayout.compute(tree);

      await tester.pumpWidget(_wrap(TreeScreen(tree: tree)));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('page-title-tree')),
        findsOneWidget,
      );
      expect(find.text('شجرة العائلة'), findsOneWidget);
      expect(find.text('عرض تجريبي ببيانات اصطناعية'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tree-panel')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tree-edges')), findsOneWidget);
      expect(find.byType(TreePersonCard), findsNWidgets(layout.nodes.length));

      for (final NodePosition node in layout.nodes) {
        final Finder card = find.byKey(
          ValueKey<String>('tree-card-${node.occurrenceId.value}'),
        );
        expect(card, findsOneWidget, reason: node.occurrenceId.value);
        expect(tester.getSize(card), const Size(148, 88));
        final Person person = tree.personById(node.personId)!;
        expect(
          find.descendant(of: card, matching: find.text(person.displayName)),
          findsOneWidget,
          reason: '${node.occurrenceId.value} ${person.id.value}',
        );
        expect(
          find.descendant(of: card, matching: find.byType(FittedBox)),
          findsWidgets,
        );
      }

      // `f1` and `w2` each have two occurrences sharing one identity.
      expect(
        find.byKey(const ValueKey<String>('same-person-f1')),
        findsNWidgets(2),
      );
      expect(
        find.byKey(const ValueKey<String>('same-person-w2')),
        findsNWidgets(2),
      );
      expect(
        find.byKey(const ValueKey<String>('same-person-g1')),
        findsNothing,
      );
      expect(find.text('نفس الشخص'), findsNWidgets(4));
      expect(layout.registry.distinctPersonCount, tree.people.length);
      expect(layout.nodes.length, tree.people.length + 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('localizes the tree notice and repeated badge in English', (
    WidgetTester tester,
  ) async {
    final FamilyTree tree = multiMarriageTree();

    await tester.pumpWidget(
      _wrap(TreeScreen(tree: tree), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Family tree'), findsOneWidget);
    expect(find.text('Demo view with synthetic data'), findsOneWidget);
    expect(find.text('Same person'), findsNWidgets(4));
    expect(
      Directionality.of(
        tester.element(find.byKey(const ValueKey<String>('page-tree'))),
      ),
      TextDirection.ltr,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'edge painter receives all domain routes and repaints on change',
    (WidgetTester tester) async {
      final FamilyTree tree = multiMarriageTree();
      final TreeLayout expected = TreeLayout.compute(tree);

      await tester.pumpWidget(_wrap(TreeScreen(tree: tree)));
      await tester.pumpAndSettle();

      final CustomPaint customPaint = tester.widget<CustomPaint>(
        find.byKey(const ValueKey<String>('tree-edges')),
      );
      final TreeEdgePainter painter = customPaint.painter! as TreeEdgePainter;

      expect(painter.edges, expected.edges);
      expect(
        painter.edges.whereType<ParentChildEdgeRoute>().length,
        expected.parentChildEdges.length,
      );
      expect(
        painter.edges.whereType<UnionEdgeRoute>().length,
        expected.unionEdges.length,
      );
      expect(painter.edges, hasLength(expected.edges.length));

      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final ui.Canvas canvas = ui.Canvas(recorder);
      expect(
        () => painter.paint(
          canvas,
          Size(expected.canvasWidth, expected.canvasHeight),
        ),
        returnsNormally,
      );
      recorder.endRecording();

      expect(
        painter.shouldRepaint(
          TreeEdgePainter(
            edges: painter.edges,
            parentColor: painter.parentColor,
            unionColor: painter.unionColor,
            nonLineageColor: painter.nonLineageColor,
          ),
        ),
        isFalse,
      );
      expect(
        painter.shouldRepaint(
          TreeEdgePainter(
            edges: const <LayoutEdgeRoute>[],
            parentColor: painter.parentColor,
            unionColor: painter.unionColor,
            nonLineageColor: painter.nonLineageColor,
          ),
        ),
        isTrue,
      );
      expect(
        painter.shouldRepaint(
          TreeEdgePainter(
            edges: painter.edges,
            parentColor: painter.parentColor,
            unionColor: painter.unionColor,
            nonLineageColor: painter.nonLineageColor,
            strokeWidth: 4,
          ),
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'fits a narrow screen at 200 percent text in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final FamilyTree tree = multiMarriageTree();
      final TreeLayout layout = TreeLayout.compute(tree);

      for (final ThemeMode mode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        for (final Locale locale in <Locale>[
          const Locale('ar'),
          const Locale('en'),
        ]) {
          await tester.pumpWidget(
            _wrap(
              TreeScreen(tree: tree),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('page-tree')),
            findsOneWidget,
          );
          expect(
            Directionality.of(
              tester.element(find.byKey(const ValueKey<String>('page-tree'))),
            ),
            locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
          expect(
            find.byType(TreePersonCard),
            findsNWidgets(layout.nodes.length),
          );
        }
      }
    },
  );

  testWidgets('empty tree renders an empty panel without edges or cards', (
    WidgetTester tester,
  ) async {
    final FamilyTree tree = FamilyTree.create(
      id: FamilyTreeId('empty'),
      name: 'empty',
    );

    await tester.pumpWidget(_wrap(TreeScreen(tree: tree)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('tree-panel')), findsOneWidget);
    expect(find.byType(TreePersonCard), findsNothing);
    final CustomPaint customPaint = tester.widget<CustomPaint>(
      find.byKey(const ValueKey<String>('tree-edges')),
    );
    final TreeEdgePainter painter = customPaint.painter! as TreeEdgePainter;
    expect(painter.edges, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rebuilds the layout when a different tree is supplied', (
    WidgetTester tester,
  ) async {
    final FamilyTree empty = FamilyTree.create(
      id: FamilyTreeId('empty'),
      name: 'empty',
    );
    final FamilyTree populated = multiMarriageTree();
    final TreeLayout populatedLayout = TreeLayout.compute(populated);

    await tester.pumpWidget(_wrap(TreeScreen(tree: empty)));
    await tester.pumpAndSettle();
    expect(find.byType(TreePersonCard), findsNothing);

    await tester.pumpWidget(_wrap(TreeScreen(tree: populated)));
    await tester.pumpAndSettle();

    expect(
      find.byType(TreePersonCard),
      findsNWidgets(populatedLayout.nodes.length),
    );
    for (final Key key in _cardKeys(populatedLayout)) {
      expect(find.byKey(key), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
