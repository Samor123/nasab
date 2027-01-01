import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/app_shell.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../../tool/perf_tree_generator.dart';
import '../../support/kinship_builders.dart';
import '../../support/t05_layout_fixtures.dart';

const double _coreFitZoom = 336 / 368;

Widget _wrapTree(
  TreeScreen screen, {
  Locale locale = const Locale('ar'),
  Size size = const Size(420, 520),
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(body: screen),
    ),
  );
}

Finder _card(TreeLayout layout, String personId) => find.byKey(
  ValueKey<String>(
    'tree-card-${layout.primaryOccurrenceOf(PersonId(personId))!.occurrenceId.value}',
  ),
);

Finder _cardForNode(NodePosition node) =>
    find.byKey(ValueKey<String>('tree-card-${node.occurrenceId.value}'));

void _setView(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

bool _overlaps(Rect first, Rect second) =>
    first.left <= second.right &&
    first.right >= second.left &&
    first.top <= second.bottom &&
    first.bottom >= second.top;

Rect _layoutRect(LayoutRect rect) =>
    Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'production AppShell opens ownerCore with fitCore at 360x800',
    (WidgetTester tester) async {
      _setView(tester, const Size(360, 800));
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      final AppPreferencesController preferences = AppPreferencesController();
      addTearDown(preferences.dispose);
      final LocalTreesController trees = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[tree]),
      );
      addTearDown(trees.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light,
          home: AppShell(preferences: preferences, trees: trees),
        ),
      );
      await tester.pumpAndSettle();

      final Rect toolbar = tester.getRect(
        find.byKey(const ValueKey<String>('tree-toolbar')),
      );
      final Rect vertical = tester.getRect(
        find.byKey(const ValueKey<String>('tree-vertical-scroll')),
      );
      final Rect horizontal = tester.getRect(
        find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
      );
      for (final String id in <String>[
        'me',
        'wife',
        'father',
        'mother',
        'son',
        'daughter',
      ]) {
        final Finder card = _card(layout, id);
        expect(card, findsOneWidget, reason: id);
        final Rect rect = tester.getRect(card);
        expect(
          rect.width,
          closeTo(136 * _coreFitZoom, 0.5),
          reason: '$id width from production fitCore',
        );
        expect(
          rect.height,
          closeTo(76 * _coreFitZoom, 0.5),
          reason: '$id height from production fitCore',
        );
        expect(rect.left, greaterThanOrEqualTo(horizontal.left - 0.5));
        expect(rect.right, lessThanOrEqualTo(horizontal.right + 0.5));
        expect(rect.top, greaterThanOrEqualTo(vertical.top - 0.5));
        expect(rect.bottom, lessThanOrEqualTo(toolbar.top + 0.5));
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'explicit initialZoom is an opt-out while default external and owned controllers fitCore',
    (WidgetTester tester) async {
      _setView(tester, const Size(360, 800));
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeLayout layout = TreeLayout.compute(tree);

      final TreeController explicit = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 1.0,
      );
      addTearDown(explicit.dispose);
      await tester.pumpWidget(
        _wrapTree(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: explicit,
            showDemoNotice: false,
            showTreeName: true,
          ),
          size: const Size(360, 800),
        ),
      );
      await tester.pumpAndSettle();
      expect(explicit.zoom, 1.0);
      expect(tester.getRect(_card(layout, 'me')).width, closeTo(136, 0.5));

      final TreeController automatic = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
      );
      addTearDown(automatic.dispose);
      await tester.pumpWidget(
        _wrapTree(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: automatic,
            showDemoNotice: false,
            showTreeName: true,
          ),
          size: const Size(360, 800),
        ),
      );
      await tester.pumpAndSettle();
      expect(automatic.zoom, closeTo(_coreFitZoom, 1e-6));
      expect(
        tester.getRect(_card(layout, 'me')).width,
        closeTo(136 * _coreFitZoom, 0.5),
      );

      await tester.pumpWidget(
        _wrapTree(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            showDemoNotice: false,
            showTreeName: true,
          ),
          size: const Size(360, 800),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(_card(layout, 'me')).width,
        closeTo(136 * _coreFitZoom, 0.5),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'camera stays fixed on center after collapse, expand, edit and direction change',
    (WidgetTester tester) async {
      _setView(tester, const Size(420, 520));
      final FamilyTree tree = ownerInLawScenarioTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);

      Widget screen({Locale locale = const Locale('ar')}) => _wrapTree(
        TreeScreen(
          tree: controller.tree,
          initialCenterId: PersonId('me'),
          controller: controller,
          showDemoNotice: false,
          showTreeName: true,
        ),
        locale: locale,
        size: const Size(420, 520),
      );

      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();

      Future<void> centerByTappingCurrentCard() async {
        final NodePosition node = controller.layout
            .primaryOccurrenceOf(PersonId('me'))!;
        final Finder card = _cardForNode(node);
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(card);
        await tester.pumpAndSettle();
      }

      void expectCenterCentered(String reason) {
        final NodePosition node = controller.layout
            .primaryOccurrenceOf(PersonId('me'))!;
        final Finder card = _cardForNode(node);
        expect(card, findsOneWidget, reason: reason);
        final Rect cardRect = tester.getRect(card);
        final Rect horizontal = tester.getRect(
          find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
        );
        final Rect vertical = tester.getRect(
          find.byKey(const ValueKey<String>('tree-vertical-scroll')),
        );
        expect(
          cardRect.center.dx,
          closeTo(horizontal.center.dx, 2.0),
          reason: '$reason dx',
        );
        expect(
          cardRect.center.dy,
          closeTo(vertical.center.dy, 2.0),
          reason: '$reason dy',
        );
      }

      await centerByTappingCurrentCard();
      expectCenterCentered('initial center');

      final NodePosition centerNode = controller.layout
          .primaryOccurrenceOf(PersonId('me'))!;
      final Finder collapseButton = find.byKey(
        ValueKey<String>(
          'tree-card-collapse-${centerNode.occurrenceId.value}',
        ),
      );
      final TreeLayout beforeCollapse = controller.layout;
      await tester.tap(collapseButton);
      await tester.pumpAndSettle();
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('me')});
      expect(identical(controller.layout, beforeCollapse), isFalse);
      expectCenterCentered('after collapsing center branch');

      final NodePosition collapsedCenter = controller.layout
          .primaryOccurrenceOf(PersonId('me'))!;
      await tester.tap(
        find.byKey(
          ValueKey<String>(
            'tree-card-collapse-${collapsedCenter.occurrenceId.value}',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.collapsedPersonIds, isEmpty);
      expectCenterCentered('after expanding center branch');

      FamilyTree edited = acceptedTree(
        controller.tree.tryAddPerson(
          testPerson('baby', sex: PersonSex.female, name: 'طفلة'),
        ),
      );
      edited = acceptedTree(edited.tryAddParentLink(fatherLink('me', 'baby')));
      edited = acceptedTree(
        edited.tryAddParentLink(motherLink('wife', 'baby')),
      );
      final TreeLayout beforeEdit = controller.layout;
      controller.editTree(edited);
      await tester.pumpAndSettle();
      expect(identical(controller.layout, beforeEdit), isFalse);
      expectCenterCentered('after edit reflow');

      await tester.pumpWidget(screen(locale: const Locale('en')));
      await tester.pumpAndSettle();
      expect(controller.direction, LayoutDirection.ltr);
      expectCenterCentered('after direction change');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'virtualization keeps cards and edges built after a 250px drag at zoom 0.5',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        _setView(tester, const Size(420, 800));
        final PerfTreeFixture fixture = PerfTreeFixture.generate(
          personCount: 320,
        );
        final TreeController controller = TreeController(
          tree: fixture.tree,
          initialCenterId: fixture.tree.people[160].id,
          initialZoom: 0.5,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTree(
            TreeScreen(
              tree: fixture.tree,
              initialCenterId: fixture.tree.people[160].id,
              controller: controller,
              showDemoNotice: false,
              showTreeName: true,
            ),
            locale: locale,
            size: const Size(420, 800),
          ),
        );
        await tester.pumpAndSettle();
        expect(controller.layout.nodes, hasLength(320));

        final Finder horizontalFinder = find.byKey(
          const ValueKey<String>('tree-horizontal-scroll'),
        );
        final Finder verticalFinder = find.byKey(
          const ValueKey<String>('tree-vertical-scroll'),
        );
        final Finder toolbarFinder = find.byKey(
          const ValueKey<String>('tree-toolbar'),
        );
        final ScrollableState horizontal = tester.state<ScrollableState>(
          find
              .descendant(
                of: horizontalFinder,
                matching: find.byType(Scrollable),
              )
              .first,
        );

        void expectVisibleCardsAndEdgesBuilt(String phase) {
          const double zoom = 0.5;
          final Rect horizontalRect = tester.getRect(horizontalFinder);
          final Rect verticalRect = tester.getRect(verticalFinder);
          final Rect toolbar = tester.getRect(toolbarFinder);
          final Rect panel = tester.getRect(
            find.byKey(const ValueKey<String>('tree-panel')),
          );
          final Rect viewport = Rect.fromLTRB(
            horizontalRect.left,
            verticalRect.top,
            horizontalRect.right,
            toolbar.top,
          );
          final Rect visibleLayout = Rect.fromLTRB(
            (viewport.left - panel.left) / zoom,
            (viewport.top - panel.top) / zoom,
            (viewport.right - panel.left) / zoom,
            (viewport.bottom - panel.top) / zoom,
          );

          for (final NodePosition node in controller.layout.nodes) {
            if (!_overlaps(_layoutRect(node.bounds), visibleLayout)) {
              continue;
            }
            expect(
              _cardForNode(node),
              findsOneWidget,
              reason:
                  '${locale.languageCode} $phase missing visible card ${node.occurrenceId.value}',
            );
          }

          final CustomPaint paint = tester.widget<CustomPaint>(
            find.byKey(const ValueKey<String>('tree-edges')),
          );
          final TreeEdgePainter painter = paint.painter! as TreeEdgePainter;
          final Set<LayoutEdgeId> painted = <LayoutEdgeId>{
            for (final LayoutEdgeRoute edge in painter.edges) edge.id,
          };
          for (final LayoutEdgeRoute edge in controller.layout.edges) {
            if (!_overlaps(_layoutRect(edge.bounds), visibleLayout)) {
              continue;
            }
            expect(
              painted,
              contains(edge.id),
              reason:
                  '${locale.languageCode} $phase missing visible edge ${edge.id.value}',
            );
          }
        }

        expectVisibleCardsAndEdgesBuilt('initial');
        final bool reversed =
            horizontal.position.axisDirection == AxisDirection.left;
        final double pixelsBefore = horizontal.position.pixels;

        await tester.dragFrom(
          tester.getRect(horizontalFinder).center,
          Offset(reversed ? 250 : -250, 0),
        );
        await tester.pump();
        expect(
          (horizontal.position.pixels - pixelsBefore).abs(),
          greaterThan(180),
          reason: '${locale.languageCode} horizontal drag moved pixels',
        );
        expectVisibleCardsAndEdgesBuilt('after horizontal drag');

        await tester.dragFrom(
          tester.getRect(verticalFinder).center,
          const Offset(0, -250),
        );
        await tester.pump();
        expectVisibleCardsAndEdgesBuilt('after vertical drag');
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'tester.fling keeps scrolling pixels after release in RTL and LTR',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        _setView(tester, const Size(420, 520));
        final FamilyTree tree = ownerCoreScenarioTree();
        final TreeController controller = TreeController(
          tree: tree,
          initialCenterId: PersonId('me'),
          initialZoom: 1.6,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTree(
            TreeScreen(
              tree: tree,
              initialCenterId: PersonId('me'),
              controller: controller,
              showDemoNotice: false,
              showTreeName: true,
            ),
            locale: locale,
            size: const Size(420, 520),
          ),
        );
        await tester.pumpAndSettle();

        final Finder viewportFinder = find.byKey(
          const ValueKey<String>('tree-horizontal-scroll'),
        );
        final ScrollableState horizontal = tester.state<ScrollableState>(
          find
              .descendant(
                of: viewportFinder,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final TreeLayout layoutBefore = controller.layout;
        final bool reversed =
            horizontal.position.axisDirection == AxisDirection.left;
        final Offset dragOffset = Offset(reversed ? 80 : -80, 0);
        final double speed = 900;
        final double pixelsBefore = horizontal.position.pixels;

        await tester.flingFrom(
          tester.getRect(viewportFinder).center,
          dragOffset,
          speed,
        );
        final double pixelsAfterRelease = horizontal.position.pixels;
        expect(
          pixelsAfterRelease,
          greaterThan(pixelsBefore + 10),
          reason: '${locale.languageCode} drag moved pixels',
        );

        await tester.pump(const Duration(milliseconds: 120));
        final double pixelsLater = horizontal.position.pixels;
        expect(
          pixelsLater,
          greaterThan(pixelsAfterRelease + 5),
          reason: '${locale.languageCode} fling continues after release',
        );
        await tester.pumpAndSettle();
        expect(
          horizontal.position.pixels,
          greaterThanOrEqualTo(pixelsLater - 1e-6),
          reason: '${locale.languageCode} fling settles forward',
        );
        expect(controller.centerId, PersonId('me'));
        expect(identical(controller.layout, layoutBefore), isTrue);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'zoom keeps the viewport anchor fixed in every pumped frame',
    (WidgetTester tester) async {
      _setView(tester, const Size(420, 520));
      final FamilyTree tree = ownerInLawScenarioTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapTree(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: controller,
            showDemoNotice: false,
            showTreeName: true,
          ),
          size: const Size(420, 520),
        ),
      );
      await tester.pumpAndSettle();

      final Finder card = _card(controller.layout, 'me');
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();

      final Rect horizontal = tester.getRect(
        find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
      );
      final Rect vertical = tester.getRect(
        find.byKey(const ValueKey<String>('tree-vertical-scroll')),
      );
      Offset viewportCenter() => Offset(
        tester
            .getRect(find.byKey(const ValueKey<String>('tree-horizontal-scroll')))
            .center
            .dx,
        tester
            .getRect(find.byKey(const ValueKey<String>('tree-vertical-scroll')))
            .center
            .dy,
      );

      expect(tester.getRect(card).center.dx, closeTo(horizontal.center.dx, 2));
      expect(tester.getRect(card).center.dy, closeTo(vertical.center.dy, 2));

      Rect? frameBeforeCorrection;
      Offset? viewportBeforeCorrection;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        frameBeforeCorrection = tester.getRect(card);
        viewportBeforeCorrection = viewportCenter();
      });

      await tester.tap(find.byKey(const ValueKey<String>('tree-zoom-in')));
      await tester.pump();
      expect(frameBeforeCorrection, isNotNull);
      expect(viewportBeforeCorrection, isNotNull);
      final bool keptOldZoom =
          (frameBeforeCorrection!.width - 136).abs() < 0.5;
      final bool keptAnchor =
          (frameBeforeCorrection!.center - viewportBeforeCorrection!).distance <
          2.0;
      expect(
        keptOldZoom || keptAnchor,
        isTrue,
        reason:
            'first frame must use a zoom consistent with the painted scroll '
            '(width=${frameBeforeCorrection!.width}, center=${frameBeforeCorrection!.center}, viewport=$viewportBeforeCorrection)',
      );

      await tester.pump();
      final Rect secondFrame = tester.getRect(card);
      final Offset centerAfterSecond = viewportCenter();
      expect(
        secondFrame.center.dx,
        closeTo(centerAfterSecond.dx, 2.0),
        reason: 'second pumped frame keeps horizontal anchor',
      );
      expect(
        secondFrame.center.dy,
        closeTo(centerAfterSecond.dy, 2.0),
        reason: 'second pumped frame keeps vertical anchor',
      );

      await tester.pumpAndSettle();
      expect(controller.zoom, 1.6);
      final Rect settled = tester.getRect(card);
      final Offset centerAfterSettle = viewportCenter();
      expect(settled.center.dx, closeTo(centerAfterSettle.dx, 2.0));
      expect(settled.center.dy, closeTo(centerAfterSettle.dy, 2.0));
      expect(tester.takeException(), isNull);
    },
  );
}
