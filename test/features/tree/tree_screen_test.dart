import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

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

Finder _cardFinder(TreeLayout layout, String personId) {
  final NodePosition occurrence = layout.registry.primaryOccurrenceOf(
    PersonId(personId),
  )!;
  return find.byKey(
    ValueKey<String>('tree-card-${occurrence.occurrenceId.value}'),
  );
}

String _relationTextOf(
  WidgetTester tester,
  TreeLayout layout,
  String personId,
) {
  final NodePosition occurrence = layout.registry.primaryOccurrenceOf(
    PersonId(personId),
  )!;
  final Finder relation = find.byKey(
    ValueKey<String>('tree-card-relation-${occurrence.occurrenceId.value}'),
  );
  expect(relation, findsOneWidget, reason: personId);
  return tester.widget<Text>(relation).data ?? '';
}

const Map<String, String> _ahmadLabels = <String, String>{
  'p1': 'أبي',
  'p2': 'أمي',
  'p4': 'أخي الشقيق',
  'p5': 'أختي الشقيقة',
  'p6': 'زوجتي',
  'p7': 'ابني',
  'p8': 'ابنتي',
};

const Map<String, String> _omarLabels = <String, String>{
  'p1': 'جدي لأب',
  'p2': 'جدتي لأب',
  'p3': 'أبي',
  'p4': 'عمي',
  'p5': 'عمتي',
  'p6': 'أمي',
  'p8': 'أختي الشقيقة',
};

const Map<String, String> _khalidLabels = <String, String>{
  'p1': 'أبي',
  'p2': 'أمي',
  'p3': 'أخي الشقيق',
  'p5': 'أختي الشقيقة',
  'p6': 'زوجة أخي',
  'p7': 'ابن أخي',
  'p8': 'ابنة أخي',
};

void _expectPerspective({
  required WidgetTester tester,
  required FamilyTree tree,
  required TreeLayout layout,
  required String centerId,
  required String expectedTitle,
  required String centerBadge,
  required Map<String, String> labels,
  bool expectPending = false,
}) {
  final Text title = tester.widget<Text>(
    find.byKey(const ValueKey<String>('tree-perspective-title')),
  );
  expect(title.data, expectedTitle);
  if (expectPending) {
    expect(
      find.byKey(const ValueKey<String>('tree-perspective-pending')),
      findsOneWidget,
    );
  } else {
    expect(
      find.byKey(const ValueKey<String>('tree-perspective-pending')),
      findsNothing,
    );
  }
  for (final Person person in tree.people) {
    if (person.id == PersonId(centerId)) {
      expect(
        _relationTextOf(tester, layout, centerId),
        centerBadge,
        reason: 'center ${person.id.value}',
      );
      continue;
    }
    final String? expected = labels[person.id.value];
    expect(
      expected,
      isNotNull,
      reason: 'missing expected label for ${person.id.value}',
    );
    expect(
      _relationTextOf(tester, layout, person.id.value),
      expected,
      reason: person.id.value,
    );
  }
}

Future<void> _tapPerson(
  WidgetTester tester,
  TreeLayout layout,
  String personId,
) async {
  final Finder finder = _cardFinder(layout, personId);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

TreeScreen _explainableScreen({
  required FamilyTree tree,
  PersonId? initialCenterId,
  PerspectiveResolver? resolver,
  TreeController? controller,
}) {
  return TreeScreen(
    tree: tree,
    initialCenterId: initialCenterId,
    resolver: resolver,
    controller: controller,
    explanationPanelBuilder: (
      BuildContext context,
      RelationExplanationViewData data,
    ) => RelationshipExplanationPanel(data: data),
  );
}

TreeEdgePainter _edgePainter(WidgetTester tester) {
  final CustomPaint customPaint = tester.widget<CustomPaint>(
    find.byKey(const ValueKey<String>('tree-edges')),
  );
  return customPaint.painter! as TreeEdgePainter;
}

Future<void> _tapExplain(
  WidgetTester tester,
  TreeLayout layout,
  String personId,
) async {
  final Finder button = find.byKey(const ValueKey<String>('tree-explain'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  final Finder row = find.byKey(
    ValueKey<String>('tree-explain-target-$personId'),
  );
  await tester.scrollUntilVisible(
    row,
    120,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey<String>('tree-explain-targets')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

void _expectHighlight(
  WidgetTester tester,
  TreeLayout layout,
  RelationPathHighlight expected,
) {
  final TreeEdgePainter painter = _edgePainter(tester);
  expect(
    painter.highlightedEdgeIds.length,
    expected.edgeIds.length,
    reason: 'highlighted edge count',
  );
  expect(
    painter.highlightedEdgeIds,
    containsAll(expected.edgeIds),
    reason: 'highlighted edge ids',
  );
  for (final NodePosition node in layout.nodes) {
    final TreePersonCard card = tester.widget<TreePersonCard>(
      find.byKey(ValueKey<String>('tree-card-${node.occurrenceId.value}')),
    );
    expect(
      card.isHighlighted,
      expected.personIds.contains(node.personId),
      reason: '${node.occurrenceId.value} ${node.personId.value}',
    );
  }
}

void main() {
  late FamilyTree base;
  late FamilyTree affinity;

  setUpAll(() {
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
  });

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
        expect(tester.getSize(card), const Size(136, 76));
        final Person person = tree.personById(node.personId)!;
        expect(
          find.descendant(of: card, matching: find.text(person.displayName)),
          findsOneWidget,
          reason: '${node.occurrenceId.value} ${person.id.value}',
        );
        expect(
          find.descendant(
            of: card,
            matching: find.byKey(
              ValueKey<String>('tree-card-name-${node.occurrenceId.value}'),
            ),
          ),
          findsOneWidget,
          reason: '${node.occurrenceId.value} name',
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
        find.byKey(const ValueKey<String>('same-person-w2')),
        findsNWidgets(2),
      );
      expect(
        find.byKey(const ValueKey<String>('same-person-g1')),
        findsNothing,
      );
      // T05 repeats are corner badges (+M) with semantics only; no fourth
      // textual "same person" line is drawn on the card.
      expect(find.text('نفس الشخص'), findsNothing);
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
    expect(find.text('Same person'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('same-person-f1')),
      findsNWidgets(2),
    );
    expect(
      find.byKey(const ValueKey<String>('same-person-w2')),
      findsNWidgets(2),
    );
    for (final Element element
        in find.byKey(const ValueKey<String>('same-person-f1')).evaluate()) {
      final Finder text = find.descendant(
        of: find.byElementPredicate(
          (Element candidate) => candidate == element,
        ),
        matching: find.byType(Text),
      );
      expect(tester.widget<Text>(text).data, '+1');
    }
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
      final TreeLayout expected = TreeLayout.compute(
        tree,
        centerId: PersonId('c1'),
      );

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
            strokeWidth: painter.strokeWidth,
            unionStrokeWidth: painter.unionStrokeWidth,
            cornerRadius: painter.cornerRadius,
            unionNodeRadius: painter.unionNodeRadius,
            highlightedEdgeIds: painter.highlightedEdgeIds,
            highlightColor: painter.highlightColor,
            highlightStrokeWidth: painter.highlightStrokeWidth,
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

  testWidgets(
    'A01 selecting Ahmad labels every relative from his perspective',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(base);

      await tester.pumpWidget(
        _wrap(TreeScreen(tree: base, initialCenterId: PersonId('p3'))),
      );
      await tester.pumpAndSettle();

      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p3',
        expectedTitle: 'القرابة من منظور أحمد',
        centerBadge: 'المركز الحالي',
        labels: _ahmadLabels,
      );
      expect(_relationTextOf(tester, layout, 'p4'), contains('أخي'));
      expect(_relationTextOf(tester, layout, 'p5'), contains('أختي'));
      expect(
        find.descendant(
          of: find.byType(TreePersonCard),
          matching: find.byType(InkWell),
        ),
        findsNWidgets(layout.nodes.length),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A02 tapping Omar updates every label immediately and clears Ahmad labels',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(base);

      await tester.pumpWidget(
        _wrap(TreeScreen(tree: base, initialCenterId: PersonId('p3'))),
      );
      await tester.pumpAndSettle();
      await _tapPerson(tester, layout, 'p7');

      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p7',
        expectedTitle: 'القرابة من منظور عمر',
        centerBadge: 'المركز الحالي',
        labels: _omarLabels,
      );
      expect(_relationTextOf(tester, layout, 'p8'), contains('أختي'));
      expect(find.text('ابني'), findsNothing);
      expect(find.text('زوجتي'), findsNothing);
      expect(find.text('ابنتي'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('A03 tapping Khalid replaces every Omar perspective label', (
    WidgetTester tester,
  ) async {
    final TreeLayout layout = TreeLayout.compute(base);

    await tester.pumpWidget(
      _wrap(TreeScreen(tree: base, initialCenterId: PersonId('p7'))),
    );
    await tester.pumpAndSettle();
    final Map<String, String> before = <String, String>{
      for (final Person person in base.people)
        person.id.value: _relationTextOf(tester, layout, person.id.value),
    };
    expect(before['p7'], 'المركز الحالي');
    expect(before['p6'], 'أمي');
    expect(before['p4'], 'عمي');

    await _tapPerson(tester, layout, 'p4');

    _expectPerspective(
      tester: tester,
      tree: base,
      layout: layout,
      centerId: 'p4',
      expectedTitle: 'القرابة من منظور خالد',
      centerBadge: 'المركز الحالي',
      labels: _khalidLabels,
    );
    expect(_relationTextOf(tester, layout, 'p6'), 'زوجة أخي');
    expect(_relationTextOf(tester, layout, 'p7'), 'ابن أخي');
    expect(_relationTextOf(tester, layout, 'p8'), 'ابنة أخي');
    for (final Person person in base.people) {
      expect(
        _relationTextOf(tester, layout, person.id.value),
        isNot(before[person.id.value]),
        reason: 'old Omar label must not remain for ${person.id.value}',
      );
    }
    for (final String oldLabel in <String>[
      'جدي لأب',
      'جدتي لأب',
      'عمي',
      'عمتي',
    ]) {
      expect(find.text(oldLabel), findsNothing, reason: oldLabel);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'A04 Sara and Omar toggle relations and rapid taps end on the last person',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(base);

      await tester.pumpWidget(
        _wrap(TreeScreen(tree: base, initialCenterId: PersonId('p3'))),
      );
      await tester.pumpAndSettle();
      await _tapPerson(tester, layout, 'p5');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سارة',
      );
      expect(_relationTextOf(tester, layout, 'p7'), 'ابن أخي');

      await _tapPerson(tester, layout, 'p7');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور عمر',
      );
      expect(_relationTextOf(tester, layout, 'p5'), 'عمتي');
      expect(find.text('ابن أخي'), findsNothing);

      for (int index = 0; index < 10; index++) {
        final String target = index.isEven ? 'p5' : 'p7';
        await tester.tap(_cardFinder(layout, target));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p7',
        expectedTitle: 'القرابة من منظور عمر',
        centerBadge: 'المركز الحالي',
        labels: _omarLabels,
      );
      expect(_relationTextOf(tester, layout, 'p5'), 'عمتي');
      expect(find.text('ابن أخي'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'U02 pending center change hides old labels in the first frame and ignores stale responses',
    (WidgetTester tester) async {
      final List<
        ({
          FamilyTree tree,
          PerspectiveRequest request,
          Completer<PerspectiveSnapshot> completer,
        })
      >
      pending =
          <
            ({
              FamilyTree tree,
              PerspectiveRequest request,
              Completer<PerspectiveSnapshot> completer,
            })
          >[];
      FutureOr<PerspectiveSnapshot> resolver(
        FamilyTree tree,
        PerspectiveRequest request,
      ) {
        if (request.requestSequence == 1) {
          return const PerspectiveComputer().compute(tree, request);
        }
        final Completer<PerspectiveSnapshot> completer =
            Completer<PerspectiveSnapshot>();
        pending.add((tree: tree, request: request, completer: completer));
        return completer.future;
      }

      final TreeLayout layout = TreeLayout.compute(base);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: base,
            initialCenterId: PersonId('p3'),
            resolver: resolver,
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p3',
        expectedTitle: 'القرابة من منظور أحمد',
        centerBadge: 'المركز الحالي',
        labels: _ahmadLabels,
      );
      expect(pending, isEmpty);

      await tester.tap(_cardFinder(layout, 'p7'));
      await tester.pump();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور عمر',
      );
      expect(
        find.byKey(const ValueKey<String>('tree-perspective-pending')),
        findsOneWidget,
      );
      expect(pending, hasLength(1));
      for (final Person person in base.people) {
        final String text = _relationTextOf(tester, layout, person.id.value);
        if (person.id == PersonId('p7')) {
          expect(text, 'المركز الحالي');
        } else {
          expect(text, isEmpty, reason: person.id.value);
        }
      }
      expect(find.text('ابني'), findsNothing);
      expect(find.text('أبي'), findsNothing);
      expect(find.text('زوجتي'), findsNothing);

      pending[0].completer.complete(
        const PerspectiveComputer().compute(
          pending[0].tree,
          pending[0].request,
        ),
      );
      await tester.pumpAndSettle();
      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p7',
        expectedTitle: 'القرابة من منظور عمر',
        centerBadge: 'المركز الحالي',
        labels: _omarLabels,
      );

      await tester.tap(_cardFinder(layout, 'p4'));
      await tester.pump();
      await tester.tap(_cardFinder(layout, 'p7'));
      await tester.pump();
      expect(pending, hasLength(3));
      expect(pending[1].request.centerId, PersonId('p4'));
      expect(pending[2].request.centerId, PersonId('p7'));
      pending[1].completer.complete(
        const PerspectiveComputer().compute(
          pending[1].tree,
          pending[1].request,
        ),
      );
      await tester.pump();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور عمر',
      );
      expect(
        find.byKey(const ValueKey<String>('tree-perspective-pending')),
        findsOneWidget,
      );
      expect(_relationTextOf(tester, layout, 'p6'), isEmpty);
      expect(find.text('زوجة أخي'), findsNothing);

      pending[2].completer.complete(
        const PerspectiveComputer().compute(
          pending[2].tree,
          pending[2].request,
        ),
      );
      await tester.pumpAndSettle();
      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p7',
        expectedTitle: 'القرابة من منظور عمر',
        centerBadge: 'المركز الحالي',
        labels: _omarLabels,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'U02 edit during the first request ignores the old result and renders the edited tree',
    (WidgetTester tester) async {
      final List<
        ({
          FamilyTree tree,
          PerspectiveRequest request,
          Completer<PerspectiveSnapshot> completer,
        })
      >
      pending =
          <
            ({
              FamilyTree tree,
              PerspectiveRequest request,
              Completer<PerspectiveSnapshot> completer,
            })
          >[];
      FutureOr<PerspectiveSnapshot> resolver(
        FamilyTree tree,
        PerspectiveRequest request,
      ) {
        if (request.requestSequence == 1) {
          return const PerspectiveComputer().compute(tree, request);
        }
        final Completer<PerspectiveSnapshot> completer =
            Completer<PerspectiveSnapshot>();
        pending.add((tree: tree, request: request, completer: completer));
        return completer.future;
      }

      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p3'),
        resolver: resolver,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(TreeScreen(tree: base, controller: controller)),
      );
      await tester.pumpAndSettle();
      final TreeLayout initialLayout = controller.layout;
      await tester.tap(_cardFinder(initialLayout, 'p7'));
      await tester.pump();
      expect(pending, hasLength(1));
      expect(controller.centerId, PersonId('p7'));
      expect(controller.isPending, isTrue);

      final FamilyTree edited = acceptedTree(
        base.tryAddPerson(testPerson('p9', sex: PersonSex.male, name: 'محمود')),
      );
      controller.editTree(edited);
      await tester.pump();
      expect(pending, hasLength(2));
      expect(pending[1].request.dataRevision, 1);
      expect(pending[1].request.centerId, PersonId('p7'));
      expect(controller.layout.nodes, hasLength(9));
      expect(find.byType(TreePersonCard), findsNWidgets(9));
      final TreeLayout editedLayout = controller.layout;
      expect(_relationTextOf(tester, editedLayout, 'p3'), isEmpty);
      expect(find.text('أبي'), findsNothing);

      pending[0].completer.complete(
        const PerspectiveComputer().compute(
          pending[0].tree,
          pending[0].request,
        ),
      );
      await tester.pump();
      expect(controller.snapshot, isNull);
      expect(
        find.byKey(const ValueKey<String>('tree-perspective-pending')),
        findsOneWidget,
      );
      expect(_relationTextOf(tester, editedLayout, 'p3'), isEmpty);
      expect(find.text('أبي'), findsNothing);

      pending[1].completer.complete(
        const PerspectiveComputer().compute(
          pending[1].tree,
          pending[1].request,
        ),
      );
      await tester.pumpAndSettle();
      final Map<String, String> expected = <String, String>{
        ..._omarLabels,
        'p9': 'لم تتحدد القرابة من البيانات المتاحة',
      };
      _expectPerspective(
        tester: tester,
        tree: edited,
        layout: editedLayout,
        centerId: 'p7',
        expectedTitle: 'القرابة من منظور عمر',
        centerBadge: 'المركز الحالي',
        labels: expected,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'one tap on relation text centers the card in LTR and RTL and keeps branch geometry',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 440);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(base);
      // Keep standard zoom with an external controller so the canvas stays
      // scrollable enough to verify horizontal centering in both directions;
      // auto fit-core on open is covered by the T05 navigation tests.
      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p3'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);

      for (final (Locale locale, String target, String expectedTitle)
          in <(Locale, String, String)>[
            (const Locale('en'), 'p6', "Kinship from مريم's perspective"),
            (const Locale('ar'), 'p4', 'القرابة من منظور خالد'),
          ]) {
        await tester.pumpWidget(
          _wrap(
            TreeScreen(
              tree: base,
              initialCenterId: PersonId('p3'),
              controller: controller,
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        final Finder viewportFinder = find.byKey(
          const ValueKey<String>('tree-horizontal-scroll'),
        );
        final Rect viewportBefore = tester.getRect(viewportFinder);
        final Finder targetCard = _cardFinder(layout, target);
        await tester.ensureVisible(targetCard);
        await tester.pumpAndSettle();
        final Rect targetBefore = tester.getRect(targetCard);
        expect(
          viewportBefore.contains(targetBefore.center),
          isTrue,
          reason: '$locale $target must be initially visible',
        );
        final Offset relativeBefore =
            tester.getTopLeft(_cardFinder(layout, 'p1')) -
            tester.getTopLeft(_cardFinder(layout, 'p2'));
        final NodePosition occurrence = layout.registry.primaryOccurrenceOf(
          PersonId(target),
        )!;
        final Finder relation = find.byKey(
          ValueKey<String>(
            'tree-card-relation-${occurrence.occurrenceId.value}',
          ),
        );
        await tester.tap(relation);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('tree-perspective-title')),
              )
              .data,
          expectedTitle,
        );
        final Rect viewportAfter = tester.getRect(viewportFinder);
        final Rect verticalAfter = tester.getRect(
          find.byKey(const ValueKey<String>('tree-vertical-scroll')),
        );
        final Rect targetAfter = tester.getRect(targetCard);
        expect(
          targetAfter.center.dx,
          closeTo(viewportAfter.center.dx, 1.5),
          reason: '$locale horizontal center',
        );
        expect(
          targetAfter.center.dy,
          closeTo(verticalAfter.center.dy, 1.5),
          reason: '$locale vertical center',
        );
        final Offset relativeAfter =
            tester.getTopLeft(_cardFinder(layout, 'p1')) -
            tester.getTopLeft(_cardFinder(layout, 'p2'));
        expect((relativeAfter - relativeBefore).distance, lessThan(1e-6));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'localizes the perspective title, center badge and relation labels in English',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(base);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(tree: base, initialCenterId: PersonId('p3')),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p3',
        expectedTitle: "Kinship from أحمد's perspective",
        centerBadge: 'Current center',
        labels: const <String, String>{
          'p1': 'My father',
          'p2': 'My mother',
          'p4': 'My full brother',
          'p5': 'My full sister',
          'p6': 'My wife',
          'p7': 'My son',
          'p8': 'My daughter',
        },
      );
      expect(find.text('Updating labels…'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'shows the additional-relation badge on a card with several meanings',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(affinity);
      await tester.pumpWidget(
        _wrap(TreeScreen(tree: affinity, initialCenterId: PersonId('p1'))),
      );
      await tester.pumpAndSettle();

      expect(_relationTextOf(tester, layout, 'p1'), 'المركز الحالي');
      expect(_relationTextOf(tester, layout, 'p5'), 'صهري (زوج أختي) +١');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N17 U05 explains Khalid from Omar, closes, then taps Khalid without changing center early',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(base);
      final KinshipResolution resolution = KinshipEngine(base)
          .resolve(centerId: PersonId('p7'), targetId: PersonId('p4'));
      final RelationPathHighlight firstPath =
          RelationPathHighlight.forExplanation(
            layout,
            resolution.explanations[0],
          );
      final RelationPathHighlight secondPath =
          RelationPathHighlight.forExplanation(
            layout,
            resolution.explanations[1],
          );

      await tester.pumpWidget(
        _wrap(_explainableScreen(tree: base, initialCenterId: PersonId('p7'))),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          ValueKey<String>(
            'tree-card-explain-${layout.registry.primaryOccurrenceOf(PersonId('p7'))!.occurrenceId.value}',
          ),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('tree-explain')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.hub_outlined), findsOneWidget);
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      final Map<String, Offset> positionsBefore = <String, Offset>{
        for (final NodePosition node in layout.nodes)
          node.occurrenceId.value: tester.getTopLeft(
            find.byKey(
              ValueKey<String>('tree-card-${node.occurrenceId.value}'),
            ),
          ),
      };

      await _tapExplain(tester, layout, 'p4');

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور عمر',
      );
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-subtitle'),
              ),
            )
            .data,
        'خالد من منظور عمر',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'أبي أحمد، أبوه محمد، ابنه خالد. إذن خالد عمي.',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-1'),
              ),
            )
            .data,
        'أبي أحمد، أمه فاطمة، ابنها خالد. إذن خالد عمي.',
      );
      expect(_relationTextOf(tester, layout, 'p4'), 'عمي');
      expect(_relationTextOf(tester, layout, 'p7'), 'المركز الحالي');
      expect(_relationTextOf(tester, layout, 'p2'), 'جدتي لأب');
      _expectHighlight(tester, layout, firstPath);
      expect(
        tester.widget<TreePersonCard>(_cardFinder(layout, 'p1')).isHighlighted,
        isTrue,
      );
      expect(
        tester.widget<TreePersonCard>(_cardFinder(layout, 'p2')).isHighlighted,
        isFalse,
      );
      final Map<String, Offset> positionsAfterOpen = <String, Offset>{
        for (final NodePosition node in layout.nodes)
          node.occurrenceId.value: tester.getTopLeft(
            find.byKey(
              ValueKey<String>('tree-card-${node.occurrenceId.value}'),
            ),
          ),
      };
      expect(positionsAfterOpen, positionsBefore);

      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-path-1')),
      );
      await tester.pumpAndSettle();
      _expectHighlight(tester, layout, secondPath);
      expect(
        tester.widget<TreePersonCard>(_cardFinder(layout, 'p1')).isHighlighted,
        isFalse,
      );
      expect(
        tester.widget<TreePersonCard>(_cardFinder(layout, 'p2')).isHighlighted,
        isTrue,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور عمر',
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-close')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      _expectHighlight(tester, layout, RelationPathHighlight.empty());
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور عمر',
      );
      expect(_relationTextOf(tester, layout, 'p4'), 'عمي');

      await tester.tap(_cardFinder(layout, 'p4'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور خالد',
      );
      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p4',
        expectedTitle: 'القرابة من منظور خالد',
        centerBadge: 'المركز الحالي',
        labels: _khalidLabels,
      );
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      _expectHighlight(tester, layout, RelationPathHighlight.empty());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N17 B02 reveals both affinity relations with independent highlights',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(affinity);
      final KinshipResolution resolution = KinshipEngine(affinity)
          .resolve(centerId: PersonId('p1'), targetId: PersonId('p5'));
      final RelationPathHighlight firstPath =
          RelationPathHighlight.forExplanation(
            layout,
            resolution.explanations[0],
          );
      final RelationPathHighlight secondPath =
          RelationPathHighlight.forExplanation(
            layout,
            resolution.explanations[1],
          );

      await tester.pumpWidget(
        _wrap(
          _explainableScreen(tree: affinity, initialCenterId: PersonId('p1')),
        ),
      );
      await tester.pumpAndSettle();
      expect(_relationTextOf(tester, layout, 'p5'), 'صهري (زوج أختي) +١');

      await _tapExplain(tester, layout, 'p5');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور أحمد',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('relation-explanation-panel')),
          matching: find.text('صهري (زوج أختي)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('relation-explanation-panel')),
          matching: find.text('عديلي (زوج أخت زوجتي)'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'أبي عادل، ابنته ندى، زوجها باسل. إذن باسل صهري (زوج أختي).',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-1'),
              ),
            )
            .data,
        'زوجتي مريم، أبوها حسن، ابنته هدى، زوجها باسل. إذن باسل عديلي (زوج أخت زوجتي).',
      );
      _expectHighlight(tester, layout, firstPath);
      expect(_edgePainter(tester).highlightedEdgeIds, isNotEmpty);

      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-path-1')),
      );
      await tester.pumpAndSettle();
      _expectHighlight(tester, layout, secondPath);
      expect(secondPath.edgeIds, isNot(firstPath.edgeIds));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور أحمد',
      );
      expect(_relationTextOf(tester, layout, 'p5'), 'صهري (زوج أختي) +١');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N17 ending one affinity marriage removes only its explanation after reopening',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeController controller = TreeController(
        tree: affinity,
        initialCenterId: PersonId('p1'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(_explainableScreen(tree: affinity, controller: controller)),
      );
      await tester.pumpAndSettle();
      final TreeLayout layout = controller.layout;

      await _tapExplain(tester, layout, 'p5');
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-path-1')),
      );
      await tester.pumpAndSettle();

      final UnionPeriod hudaBasel = affinity.unions.singleWhere(
        (UnionPeriod union) =>
            union.involves(PersonId('p4')) && union.involves(PersonId('p5')),
      );
      final FamilyTree endedHuda = FamilyTree.fromParts(
        id: affinity.id,
        name: affinity.name,
        people: affinity.people,
        parentLinks: affinity.parentLinks,
        unions: <UnionPeriod>[
          for (final UnionPeriod union in affinity.unions)
            if (union.id == hudaBasel.id)
              UnionPeriod(
                id: union.id,
                personAId: union.personAId,
                personBId: union.personBId,
                state: UnionState.revocablyDivorced,
              )
            else
              union,
        ],
      );
      controller.editTree(endedHuda);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      final TreeLayout editedLayout = controller.layout;
      _expectHighlight(tester, editedLayout, RelationPathHighlight.empty());
      expect(_relationTextOf(tester, editedLayout, 'p5'), 'صهري (زوج أختي)');

      await _tapExplain(tester, editedLayout, 'p5');
      expect(
        find.byKey(
          const ValueKey<String>(
            'relation-explanation-meaning-sisters_husband',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'relation-explanation-meaning-wifes_sisters_husband',
          ),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'أبي عادل، ابنته ندى، زوجها باسل. إذن باسل صهري (زوج أختي).',
      );
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-sentence-1')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N17 center change clears explanation and highlight before async labels arrive',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final List<
        ({
          FamilyTree tree,
          PerspectiveRequest request,
          Completer<PerspectiveSnapshot> completer,
        })
      >
      pending =
          <
            ({
              FamilyTree tree,
              PerspectiveRequest request,
              Completer<PerspectiveSnapshot> completer,
            })
          >[];
      FutureOr<PerspectiveSnapshot> resolver(
        FamilyTree tree,
        PerspectiveRequest request,
      ) {
        if (request.requestSequence == 1) {
          return const PerspectiveComputer().compute(tree, request);
        }
        final Completer<PerspectiveSnapshot> completer =
            Completer<PerspectiveSnapshot>();
        pending.add((tree: tree, request: request, completer: completer));
        return completer.future;
      }

      final TreeLayout layout = TreeLayout.compute(base);
      await tester.pumpWidget(
        _wrap(
          _explainableScreen(
            tree: base,
            initialCenterId: PersonId('p7'),
            resolver: resolver,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tapExplain(tester, layout, 'p4');
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(_edgePainter(tester).highlightedEdgeIds, isNotEmpty);

      await tester.tap(_cardFinder(layout, 'p5'));
      await tester.pump();

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سارة',
      );
      expect(
        find.byKey(const ValueKey<String>('tree-perspective-pending')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey<String>('tree-explain')),
            )
            .onPressed,
        isNull,
      );
      _expectHighlight(tester, layout, RelationPathHighlight.empty());
      expect(_relationTextOf(tester, layout, 'p4'), isEmpty);

      pending.single.completer.complete(
        const PerspectiveComputer().compute(
          pending.single.tree,
          pending.single.request,
        ),
      );
      await tester.pumpAndSettle();
      _expectPerspective(
        tester: tester,
        tree: base,
        layout: layout,
        centerId: 'p5',
        expectedTitle: 'القرابة من منظور سارة',
        centerBadge: 'المركز الحالي',
        labels: const <String, String>{
          'p1': 'أبي',
          'p2': 'أمي',
          'p3': 'أخي الشقيق',
          'p4': 'أخي الشقيق',
          'p6': 'زوجة أخي',
          'p7': 'ابن أخي',
          'p8': 'ابنة أخي',
        },
      );
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      _expectHighlight(tester, layout, RelationPathHighlight.empty());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N17 dragging a card scrolls without centering or opening the explanation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 320);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(base);
      await tester.pumpWidget(
        _wrap(_explainableScreen(tree: base, initialCenterId: PersonId('p7'))),
      );
      await tester.pumpAndSettle();
      final Finder card = _cardFinder(layout, 'p4');
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final ScrollableState scrollable = Scrollable.of(tester.element(card));
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      final double before = scrollable.position.pixels;
      final double direction = before > scrollable.position.maxScrollExtent / 2
          ? 1
          : -1;

      await tester.drag(card, Offset(0, 120 * direction));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور عمر',
      );
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(scrollable.position.pixels, isNot(closeTo(before, 0.5)));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N17 explanation panel fits a narrow screen at 200 percent text in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final TreeLayout layout = TreeLayout.compute(base);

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
              _explainableScreen(tree: base, initialCenterId: PersonId('p7')),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          await _tapExplain(tester, layout, 'p4');
          expect(tester.takeException(), isNull, reason: '$locale $mode');
          expect(
            find.byKey(const ValueKey<String>('relation-explanation-panel')),
            findsOneWidget,
            reason: '$locale $mode',
          );
          expect(
            Directionality.of(
              tester.element(
                find.byKey(
                  const ValueKey<String>('relation-explanation-panel'),
                ),
              ),
            ),
            locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
          await tester.tap(
            find.byKey(const ValueKey<String>('relation-explanation-close')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('relation-explanation-panel')),
            findsNothing,
          );
        }
      }
    },
  );
}
