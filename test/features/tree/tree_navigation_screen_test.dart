import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/layout_fixtures.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
  bool disableAnimations = false,
  bool accessibleNavigation = false,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    builder: (BuildContext context, Widget? widget) {
      final MediaQueryData data = MediaQuery.of(context);
      return MediaQuery(
        data: data.copyWith(
          disableAnimations: disableAnimations,
          accessibleNavigation: accessibleNavigation,
        ),
        child: widget!,
      );
    },
    home: Scaffold(body: child),
  );
}

FamilyTree _withOwner(FamilyTree source, PersonId? ownerId) =>
    FamilyTree.fromParts(
      id: source.id,
      name: source.name,
      ownerId: ownerId,
      people: source.people,
      parentLinks: source.parentLinks,
      unions: source.unions,
      claims: source.claims,
      duplicateSuspicions: source.duplicateSuspicions,
    );

TreeScreen _explainable({
  required FamilyTree tree,
  PersonId? initialCenterId,
  TreeController? controller,
}) => TreeScreen(
  tree: tree,
  initialCenterId: initialCenterId,
  controller: controller,
  explanationPanelBuilder: (
    BuildContext context,
    RelationExplanationViewData data,
  ) => RelationshipExplanationPanel(data: data),
);

NodePosition _primary(TreeLayout layout, String personId) =>
    layout.registry.primaryOccurrenceOf(PersonId(personId))!;

Finder _cardFinder(TreeLayout layout, String personId) => find.byKey(
  ValueKey<String>(
    'tree-card-${_primary(layout, personId).occurrenceId.value}',
  ),
);

Finder _relationFinder(NodePosition node) => find.byKey(
  ValueKey<String>('tree-card-relation-${node.occurrenceId.value}'),
);

String _relationText(WidgetTester tester, NodePosition node) =>
    tester.widget<Text>(_relationFinder(node)).data ?? '';

String _title(WidgetTester tester) =>
    tester
        .widget<Text>(
          find.byKey(const ValueKey<String>('tree-perspective-title')),
        )
        .data ??
    '';

String _zoomText(WidgetTester tester) =>
    tester
        .widget<Text>(find.byKey(const ValueKey<String>('tree-zoom-level')))
        .data ??
    '';

TreeEdgePainter _edgePainter(WidgetTester tester) {
  final CustomPaint paint = tester.widget<CustomPaint>(
    find.byKey(const ValueKey<String>('tree-edges')),
  );
  return paint.painter! as TreeEdgePainter;
}

Offset _cardPanelOffset(WidgetTester tester, NodePosition node) =>
    tester.getTopLeft(
      find.byKey(ValueKey<String>('tree-card-${node.occurrenceId.value}')),
    ) -
    tester.getTopLeft(find.byKey(const ValueKey<String>('tree-panel')));

Future<void> _tapPerson(
  WidgetTester tester,
  TreeLayout layout,
  String personId,
) async {
  final Finder card = _cardFinder(layout, personId);
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

Future<void> _tapCollapse(WidgetTester tester, NodePosition node) async {
  final Finder control = find.byKey(
    ValueKey<String>('tree-card-collapse-${node.occurrenceId.value}'),
  );
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  await tester.tap(control);
  await tester.pumpAndSettle();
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

Offset _focusInPanel(WidgetTester tester, double zoom) {
  final Rect horizontal = tester.getRect(
    find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
  );
  final Rect vertical = tester.getRect(
    find.byKey(const ValueKey<String>('tree-vertical-scroll')),
  );
  final Rect panel = tester.getRect(
    find.byKey(const ValueKey<String>('tree-panel')),
  );
  return Offset(
    (horizontal.center.dx - panel.left) / zoom,
    (vertical.center.dy - panel.top) / zoom,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FamilyTree base;
  late FamilyTree ownedBase;

  setUpAll(() {
    base = domainTreeFromFixture(QaFamilyDataset.load().treeById('base')!);
    ownedBase = _withOwner(base, PersonId('p3'));
  });

  testWidgets(
    'N18 A11 collapse a branch, change center, expand with fresh labels, then back and home restore labels',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(
        ownedBase,
        centerId: PersonId('p3'),
      );
      final NodePosition ahmad = _primary(layout, 'p3');
      final NodePosition omar = _primary(layout, 'p7');
      final NodePosition layan = _primary(layout, 'p8');
      final NodePosition khalid = _primary(layout, 'p4');
      final NodePosition mariam = _primary(layout, 'p6');
      final NodePosition sara = _primary(layout, 'p5');
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p3'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_title(tester), 'القرابة من منظور أحمد');
      expect(_relationText(tester, khalid), 'أخي الشقيق');
      final Offset khalidOffsetBefore = _cardPanelOffset(tester, khalid);
      expect(khalidOffsetBefore.dx, closeTo(khalid.bounds.left, 1e-6));
      expect(khalidOffsetBefore.dy, closeTo(khalid.bounds.top, 1e-6));

      // Collapse Ahmad's branch: Omar and Layan disappear, the indicator shows
      // and the remaining cards keep their exact layout coordinates.
      await _tapCollapse(tester, ahmad);
      expect(
        find.byKey(ValueKey<String>('tree-card-${omar.occurrenceId.value}')),
        findsNothing,
      );
      expect(
        find.byKey(ValueKey<String>('tree-card-${layan.occurrenceId.value}')),
        findsNothing,
      );
      expect(
        find.byKey(
          ValueKey<String>(
            'tree-collapsed-indicator-${ahmad.occurrenceId.value}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          ValueKey<String>('tree-card-collapse-${ahmad.occurrenceId.value}'),
        ),
        findsOneWidget,
      );
      // T05 collapses reflow the displayed layout with hidden people excluded,
      // so the painter receives the reflowed layout edges directly.
      final TreeLayout collapsedLayout = controller.layout;
      expect(identical(collapsedLayout, layout), isFalse);
      expect(collapsedLayout.nodes.length, lessThan(layout.nodes.length));
      expect(collapsedLayout.edges.length, lessThan(layout.edges.length));
      final TreeEdgePainter collapsedPainter = _edgePainter(tester);
      expect(collapsedPainter.edges, collapsedLayout.edges);
      expect(
        _cardPanelOffset(tester, _primary(collapsedLayout, 'p4')).dx,
        closeTo(_primary(collapsedLayout, 'p4').bounds.left, 1e-6),
      );

      // Change center while the branch is collapsed.
      await _tapPerson(tester, layout, 'p5');
      expect(_title(tester), 'القرابة من منظور سارة');
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
      expect(
        find.byKey(ValueKey<String>('tree-card-${omar.occurrenceId.value}')),
        findsNothing,
      );

      // Expanding after the center change shows Omar and Layan with labels
      // computed from Sara's perspective.
      await _tapCollapse(tester, ahmad);
      expect(
        find.byKey(ValueKey<String>('tree-card-${omar.occurrenceId.value}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey<String>('tree-card-${layan.occurrenceId.value}')),
        findsOneWidget,
      );
      expect(_relationText(tester, omar), 'ابن أخي');
      expect(_relationText(tester, layan), 'ابنة أخي');
      expect(_relationText(tester, sara), 'المركز الحالي');
      expect(_relationText(tester, mariam), 'زوجة أخي');
      expect(
        find.byKey(
          ValueKey<String>(
            'tree-collapsed-indicator-${ahmad.occurrenceId.value}',
          ),
        ),
        findsNothing,
      );
      expect(_edgePainter(tester).edges, controller.layout.edges);
      expect(controller.layout.edges.length, layout.edges.length);

      // Back restores the previous scene (Ahmad, branch collapsed again) with
      // Ahmad's labels and no Sara label left under him.
      await tester.tap(find.byKey(const ValueKey<String>('tree-back')));
      await tester.pumpAndSettle();
      expect(_title(tester), 'القرابة من منظور أحمد');
      expect(_relationText(tester, khalid), 'أخي الشقيق');
      expect(_relationText(tester, mariam), 'زوجتي');
      expect(
        find.byKey(ValueKey<String>('tree-card-${omar.occurrenceId.value}')),
        findsNothing,
      );
      expect(
        find.byKey(
          ValueKey<String>(
            'tree-collapsed-indicator-${ahmad.occurrenceId.value}',
          ),
        ),
        findsOneWidget,
      );
      final IconButton backButton = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('tree-back')),
      );
      expect(backButton.onPressed, isNull);

      // Expand and go home from another center.
      await _tapCollapse(tester, ahmad);
      expect(_relationText(tester, omar), 'ابني');
      expect(_relationText(tester, layan), 'ابنتي');
      await _tapPerson(tester, layout, 'p4');
      expect(_title(tester), 'القرابة من منظور خالد');
      expect(_relationText(tester, omar), 'ابن أخي');
      expect(
        find.byKey(ValueKey<String>('tree-card-${omar.occurrenceId.value}')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey<String>('tree-return-to-me')));
      await tester.pumpAndSettle();
      expect(_title(tester), 'القرابة من منظور أحمد');
      expect(_relationText(tester, ahmad), 'المركز الحالي');
      expect(_relationText(tester, khalid), 'أخي الشقيق');
      expect(_relationText(tester, mariam), 'زوجتي');
      expect(_relationText(tester, omar), 'ابني');
      expect(_relationText(tester, layan), 'ابنتي');
      expect(_edgePainter(tester).edges, controller.layout.edges);
      expect(controller.layout.edges.length, layout.edges.length);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 U05 explains Khalid from Omar, closes, taps Khalid and drags without a tap',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 320);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(ownedBase);
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p7'),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p7'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_title(tester), 'القرابة من منظور عمر');

      await _tapExplain(tester, layout, 'p4');
      expect(controller.centerId, PersonId('p7'));
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(_title(tester), 'القرابة من منظور عمر');
      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-close')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p7'));

      await _tapPerson(tester, layout, 'p4');
      expect(_title(tester), 'القرابة من منظور خالد');
      expect(controller.centerId, PersonId('p4'));
      expect(_relationText(tester, _primary(layout, 'p7')), 'ابن أخي');
      expect(_relationText(tester, _primary(layout, 'p3')), 'أخي الشقيق');

      // Dragging a card scrolls the viewport without selecting or opening the
      // explanation.
      final Finder card = _cardFinder(layout, 'p4');
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final ScrollableState scrollable = Scrollable.of(tester.element(card));
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      final double beforeDrag = scrollable.position.pixels;
      final double direction =
          beforeDrag > scrollable.position.maxScrollExtent / 2 ? 1 : -1;
      await tester.drag(card, Offset(0, 120 * direction));
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('p4'));
      expect(_title(tester), 'القرابة من منظور خالد');
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(scrollable.position.pixels, isNot(closeTo(beforeDrag, 0.5)));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 reduced motion jumps the camera immediately while normal motion animates',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 320);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(ownedBase);
      final TreeController reduced = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
        initialZoom: 1.0,
      );
      addTearDown(reduced.dispose);

      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p3'),
            controller: reduced,
          ),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      final Finder target = _cardFinder(layout, 'p4');
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      // Two zero-duration frames apply the rebuild and the immediate jump.
      await tester.pump();
      await tester.pump();
      expect(reduced.centerId, PersonId('p4'));
      final Rect horizontal = tester.getRect(
        find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
      );
      final Rect vertical = tester.getRect(
        find.byKey(const ValueKey<String>('tree-vertical-scroll')),
      );
      final Rect targetRect = tester.getRect(_cardFinder(layout, 'p4'));
      expect(
        targetRect.center.dx,
        closeTo(horizontal.center.dx, 2.0),
        reason: 'reduced motion horizontal jump',
      );
      expect(
        targetRect.center.dy,
        closeTo(vertical.center.dy, 2.0),
        reason: 'reduced motion vertical jump',
      );

      // Normal motion is still animating one zero-duration frame after the tap
      // and only reaches the centered target once the animation settles.
      final TreeController animated = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
        initialZoom: 1.0,
      );
      addTearDown(animated.dispose);
      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p3'),
            controller: animated,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Finder animatedTarget = _cardFinder(layout, 'p4');
      await tester.ensureVisible(animatedTarget);
      await tester.pumpAndSettle();
      await tester.tap(animatedTarget);
      await tester.pump();
      await tester.pump();
      final Rect animatedBefore = tester.getRect(_cardFinder(layout, 'p4'));
      expect(
        animatedBefore.center.dx,
        isNot(closeTo(horizontal.center.dx, 2.0)),
      );
      await tester.pumpAndSettle();
      final Rect animatedAfter = tester.getRect(_cardFinder(layout, 'p4'));
      expect(animatedAfter.center.dx, closeTo(horizontal.center.dx, 2.0));
      expect(animatedAfter.center.dy, closeTo(vertical.center.dy, 2.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 zoom buttons and pinch keep geometry, anchor the viewport center and preserve zoom across navigation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 440);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(
        ownedBase,
        centerId: PersonId('p3'),
      );
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);
      final TreeLayout layoutBefore = controller.layout;

      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p3'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_zoomText(tester), '١٠٠٪');

      // Center on a middle card first so zoom anchoring is not clamped.
      await _tapPerson(tester, layout, 'p3');
      final Offset focusBefore = _focusInPanel(tester, 1.0);
      await tester.tap(find.byKey(const ValueKey<String>('tree-zoom-in')));
      await tester.pump();
      await tester.pump();
      expect(controller.zoom, 1.6);
      expect(_zoomText(tester), '١٦٠٪');
      final Offset focusAfter = _focusInPanel(tester, controller.zoom);
      expect(focusAfter.dx, closeTo(focusBefore.dx, 2.0));
      expect(focusAfter.dy, closeTo(focusBefore.dy, 2.0));
      expect(identical(controller.layout, layoutBefore), isTrue);
      final NodePosition ahmad = _primary(layout, 'p3');
      final Offset ahmadOffset = _cardPanelOffset(tester, ahmad);
      expect(ahmadOffset.dx, closeTo(ahmad.bounds.left * 1.6, 1e-3));
      expect(ahmadOffset.dy, closeTo(ahmad.bounds.top * 1.6, 1e-3));

      // Tapping a middle card at zoom centers the tapped occurrence and keeps
      // zoom; cards at the canvas edge remain clamped inside the viewport.
      await _tapPerson(tester, layout, 'p4');
      expect(controller.centerId, PersonId('p4'));
      expect(controller.zoom, 1.6);
      expect(_title(tester), 'القرابة من منظور خالد');
      final Rect horizontal = tester.getRect(
        find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
      );
      final Rect vertical = tester.getRect(
        find.byKey(const ValueKey<String>('tree-vertical-scroll')),
      );
      final Rect khalidRect = tester.getRect(_cardFinder(layout, 'p4'));
      expect(khalidRect.center.dx, closeTo(horizontal.center.dx, 2.0));
      expect(khalidRect.center.dy, closeTo(vertical.center.dy, 2.0));
      expect(identical(controller.layout, layoutBefore), isFalse);
      expect(controller.layout.centerId, PersonId('p4'));
      final TreeLayout layoutAfterCenter = controller.layout;

      // Two-finger pinch changes zoom without changing the center or layout.
      final Offset center = horizontal.center;
      final TestGesture first = await tester.startGesture(
        center - const Offset(50, 0),
        pointer: 1,
      );
      final TestGesture second = await tester.startGesture(
        center + const Offset(50, 0),
        pointer: 2,
      );
      await first.moveTo(center - const Offset(64, 0));
      await second.moveTo(center + const Offset(64, 0));
      await tester.pump();
      await tester.pump();
      expect(controller.zoom, greaterThan(1.25));
      expect(controller.zoom, lessThanOrEqualTo(controller.maxZoom));
      expect(controller.centerId, PersonId('p4'));
      expect(identical(controller.layout, layoutAfterCenter), isTrue);
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      final double pinchedZoom = controller.zoom;
      expect(
        _zoomText(tester),
        '${(pinchedZoom * 100).round().toString().replaceAll('0', '٠').replaceAll('1', '١').replaceAll('2', '٢').replaceAll('3', '٣').replaceAll('4', '٤').replaceAll('5', '٥').replaceAll('6', '٦').replaceAll('7', '٧').replaceAll('8', '٨').replaceAll('9', '٩')}٪',
      );

      // Collapse, back and home keep zoom and restore correct labels.
      await _tapCollapse(tester, ahmad);
      expect(controller.zoom, pinchedZoom);
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
      await _tapPerson(tester, layout, 'p5');
      expect(controller.zoom, pinchedZoom);
      expect(_title(tester), 'القرابة من منظور سارة');
      expect(_relationText(tester, _primary(layout, 'p4')), 'أخي الشقيق');
      await tester.tap(find.byKey(const ValueKey<String>('tree-back')));
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('p4'));
      expect(controller.zoom, pinchedZoom);
      expect(_title(tester), 'القرابة من منظور خالد');
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
      expect(
        find.byKey(
          ValueKey<String>(
            'tree-card-${_primary(layout, 'p7').occurrenceId.value}',
          ),
        ),
        findsNothing,
      );
      final Finder returnButton = find.byKey(
        const ValueKey<String>('tree-return-to-me'),
      );
      await tester.ensureVisible(returnButton);
      await tester.pumpAndSettle();
      await tester.tap(returnButton);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('p3'));
      expect(controller.zoom, pinchedZoom);
      expect(_title(tester), 'القرابة من منظور أحمد');
      expect(_relationText(tester, ahmad), 'المركز الحالي');
      // The collapsed branch stays collapsed when returning to its own root.
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
      expect(identical(controller.layout, layoutBefore), isFalse);
      expect(
        controller.layout.nodes.length,
        lessThan(layoutBefore.nodes.length),
      );
      expect(
        find.byKey(
          ValueKey<String>(
            'tree-card-${_primary(layout, 'p7').occurrenceId.value}',
          ),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 back closes an open explanation before restoring the previous scene',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(ownedBase);
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p7'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p7'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tapExplain(tester, layout, 'p4');
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      IconButton back = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('tree-back')),
      );
      expect(back.onPressed, isNotNull);
      await tester.tap(find.byKey(const ValueKey<String>('tree-back')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p7'));
      expect(controller.canGoBack, isFalse);
      back = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('tree-back')),
      );
      expect(back.onPressed, isNull);

      await _tapPerson(tester, layout, 'p4');
      expect(_title(tester), 'القرابة من منظور خالد');
      await _tapExplain(tester, layout, 'p7');
      await tester.tap(find.byKey(const ValueKey<String>('tree-back')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p4'));
      expect(_title(tester), 'القرابة من منظور خالد');
      await tester.tap(find.byKey(const ValueKey<String>('tree-back')));
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('p7'));
      expect(_title(tester), 'القرابة من منظور عمر');
      expect(_relationText(tester, _primary(layout, 'p4')), 'عمي');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 repeated occurrences of one person share center state, labels and branch controls',
    (WidgetTester tester) async {
      final FamilyTree tree = multiMarriageTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      final List<NodePosition> fahdOccurrences = layout.registry.occurrencesOf(
        PersonId('f1'),
      );
      expect(fahdOccurrences.length, greaterThanOrEqualTo(2));
      await tester.pumpWidget(
        _wrap(_explainable(tree: tree, initialCenterId: PersonId('g1'))),
      );
      await tester.pumpAndSettle();
      for (final NodePosition occurrence in fahdOccurrences) {
        expect(
          find.byKey(
            ValueKey<String>('tree-card-${occurrence.occurrenceId.value}'),
          ),
          findsOneWidget,
        );
      }
      // A tree without an owner shows the disabled "set my card" action and
      // keeps the valid center.
      final TextButton returnButton = tester.widget<TextButton>(
        find.byKey(const ValueKey<String>('tree-return-to-me')),
      );
      expect(returnButton.onPressed, isNull);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tree-return-to-me')),
          matching: find.text('حدّد بطاقتي'),
        ),
        findsOneWidget,
      );

      await _tapPerson(tester, layout, 'f1');
      expect(_title(tester), 'القرابة من منظور فهد');
      for (final NodePosition occurrence in fahdOccurrences) {
        expect(_relationText(tester, occurrence), 'المركز الحالي');
      }

      await _tapPerson(tester, layout, 'w2');
      final List<String> fahdLabels = <String>[
        for (final NodePosition occurrence in fahdOccurrences)
          _relationText(tester, occurrence),
      ];
      expect(
        fahdLabels.every((String label) => label.trim().isNotEmpty),
        isTrue,
      );
      expect(fahdLabels.toSet(), hasLength(1));
      expect(fahdLabels.first, isNot('المركز الحالي'));

      // Collapsing through one occurrence hides descendants and marks both
      // occurrences of Fahd as collapsed roots.
      await _tapCollapse(tester, fahdOccurrences.first);
      for (final NodePosition occurrence in fahdOccurrences) {
        expect(
          find.byKey(
            ValueKey<String>(
              'tree-collapsed-indicator-${occurrence.occurrenceId.value}',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            ValueKey<String>(
              'tree-card-collapse-${occurrence.occurrenceId.value}',
            ),
          ),
          findsOneWidget,
        );
      }
      for (final String childId in <String>['c1', 'c2', 'c3', 'c4']) {
        expect(_cardFinder(layout, childId), findsNothing, reason: childId);
      }
      await _tapCollapse(tester, fahdOccurrences.last);
      for (final String childId in <String>['c1', 'c2', 'c3', 'c4']) {
        expect(_cardFinder(layout, childId), findsOneWidget, reason: childId);
      }
      for (final NodePosition occurrence in fahdOccurrences) {
        expect(
          find.byKey(
            ValueKey<String>(
              'tree-collapsed-indicator-${occurrence.occurrenceId.value}',
            ),
          ),
          findsNothing,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 removing the owner card keeps the center and switches the action to set my card',
    (WidgetTester tester) async {
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p3'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tree-return-to-me')),
          matching: find.text('العودة إليّ'),
        ),
        findsOneWidget,
      );
      controller.selectCenter(PersonId('p4'));
      controller.editTree(_withOwner(ownedBase, null));
      await tester.pumpAndSettle();
      expect(_title(tester), 'القرابة من منظور خالد');
      final TextButton returnButton = tester.widget<TextButton>(
        find.byKey(const ValueKey<String>('tree-return-to-me')),
      );
      expect(returnButton.onPressed, isNull);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tree-return-to-me')),
          matching: find.text('حدّد بطاقتي'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 system back closes an explanation first and then restores the previous scene',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(ownedBase);
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p7'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p7'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tapPerson(tester, layout, 'p4');
      expect(controller.centerId, PersonId('p4'));
      await _tapExplain(tester, layout, 'p7');
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p4'));

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('p7'));
      expect(_title(tester), 'القرابة من منظور عمر');
      expect(_relationText(tester, _primary(layout, 'p4')), 'عمي');
      expect(controller.canGoBack, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 back closes an explanation on a narrow screen before the panel can cover it',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final TreeLayout layout = TreeLayout.compute(ownedBase);
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p7'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p7'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tapExplain(tester, layout, 'p4');
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey<String>('tree-back')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p7'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 secondary card details keep a 0.9 overview floor and return to full opacity at standard zoom',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 440);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(ownedBase);
      final NodePosition khalid = _primary(layout, 'p4');
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
      );
      addTearDown(controller.dispose);
      final TreeLayout layoutBefore = controller.layout;
      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: ownedBase,
            initialCenterId: PersonId('p3'),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Finder detailFinder = find.byKey(
        ValueKey<String>('tree-card-detail-${khalid.occurrenceId.value}'),
      );
      expect(tester.widget<Opacity>(detailFinder).opacity, 1.0);

      // 0.75 is still the standard level (three lines, opacity 1.0).
      controller.setZoom(0.75);
      await tester.pump();
      expect(tester.widget<Opacity>(detailFinder).opacity, 1.0);

      // Below 0.75 the title stays legible with a 0.9 opacity floor.
      controller.setZoom(0.74);
      await tester.pump();
      expect(tester.widget<Opacity>(detailFinder).opacity, closeTo(0.9, 1e-9));

      controller.setZoom(controller.minZoom);
      await tester.pump();
      expect(tester.widget<Opacity>(detailFinder).opacity, closeTo(0.9, 1e-9));
      expect(
        find.byKey(
          ValueKey<String>('tree-card-name-${khalid.occurrenceId.value}'),
        ),
        findsOneWidget,
      );
      expect(identical(controller.layout, layoutBefore), isTrue);

      controller.setZoom(1.0);
      await tester.pump();
      expect(tester.widget<Opacity>(detailFinder).opacity, 1.0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'N18 navigation toolbar fits a narrow screen at 200 percent text in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final ThemeMode mode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        for (final Locale locale in <Locale>[
          const Locale('ar'),
          const Locale('en'),
        ]) {
          final TreeController toolbarController = TreeController(
            tree: ownedBase,
            initialCenterId: PersonId('p3'),
            initialZoom: 1.0,
          );
          addTearDown(toolbarController.dispose);
          await tester.pumpWidget(
            _wrap(
              TreeScreen(
                tree: ownedBase,
                initialCenterId: PersonId('p3'),
                controller: toolbarController,
              ),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$locale $mode');
          for (final String key in <String>[
            'tree-back',
            'tree-zoom-out',
            'tree-zoom-level',
            'tree-zoom-in',
            'tree-return-to-me',
          ]) {
            expect(
              find.byKey(ValueKey<String>(key)),
              findsOneWidget,
              reason: '$locale $mode $key',
            );
          }
          expect(
            find.descendant(
              of: find.byKey(const ValueKey<String>('tree-return-to-me')),
              matching: find.text(
                locale.languageCode == 'ar' ? 'العودة إليّ' : 'Return to me',
              ),
            ),
            findsOneWidget,
          );
          expect(
            _zoomText(tester),
            locale.languageCode == 'ar' ? '١٠٠٪' : '100%',
          );
        }
      }
    },
  );
}
