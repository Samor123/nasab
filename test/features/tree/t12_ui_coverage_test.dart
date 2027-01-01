import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

import '../../../tool/perf_tree_generator.dart';
import '../../support/kinship_builders.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    builder: (BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(body: child),
  );
}

void _setSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

FamilyTree _wideCoreTree() => testTree(
  id: 't12-wide-core',
  ownerId: PersonId('me'),
  people: <Person>[
    testPerson('me', sex: PersonSex.male, name: 'أحمد'),
    testPerson('wife', sex: PersonSex.female, name: 'فاطمة'),
    testPerson('c1', sex: PersonSex.male, name: 'ابن أول'),
    testPerson('c2', sex: PersonSex.female, name: 'ابنة ثانية'),
    testPerson('c3', sex: PersonSex.male, name: 'ابن ثالث'),
    testPerson('c4', sex: PersonSex.female, name: 'ابنة رابعة'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('me', 'c1'),
    motherLink('wife', 'c1'),
    fatherLink('me', 'c2'),
    motherLink('wife', 'c2'),
    fatherLink('me', 'c3'),
    motherLink('wife', 'c3'),
    fatherLink('me', 'c4'),
    motherLink('wife', 'c4'),
  ],
  unions: <UnionPeriod>[testUnion('u-couple', 'me', 'wife')],
);

FamilyTree _searchTree() => testTree(
  id: 't12-search',
  ownerId: PersonId('b1'),
  people: <Person>[
    testPerson('a1', sex: PersonSex.male, name: 'أحمد ي'),
    testPerson('z1', sex: PersonSex.male, name: 'أحمد أ'),
    testPerson('m2', sex: PersonSex.female, name: 'سارة'),
    testPerson('a2', sex: PersonSex.female, name: 'سارة'),
    testPerson('b1', sex: PersonSex.male, name: 'بدر'),
  ],
);

Rect _layoutRect(LayoutRect rect) =>
    Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom);

bool _overlaps(Rect a, Rect b) =>
    a.left <= b.right &&
    a.right >= b.left &&
    a.top <= b.bottom &&
    a.bottom >= b.top;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'real open without external controller at 320x640 200% enters overview with readable ribbon',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        _setSurface(tester, const Size(320, 640));
        final FamilyTree tree = _wideCoreTree();
        await tester.pumpWidget(
          _wrap(
            TreeScreen(
              tree: tree,
              initialCenterId: PersonId('me'),
              showDemoNotice: false,
            ),
            locale: locale,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final Finder ribbon = find.byKey(
          const ValueKey<String>('tree-readable-names-ribbon'),
        );
        expect(
          ribbon,
          findsOneWidget,
          reason: '${locale.languageCode} overview ribbon',
        );
        final Finder chip = find.byKey(
          const ValueKey<String>('tree-readable-name-me'),
        );
        expect(chip, findsOneWidget);
        expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));
        final Finder textFinder = find.descendant(
          of: chip,
          matching: find.byType(Text),
        );
        final Text text = tester.widget<Text>(textFinder);
        final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
          textFinder,
        );
        expect(text.style?.fontSize, greaterThanOrEqualTo(10));
        expect(
          paragraph.textScaler.scale(text.style!.fontSize!),
          greaterThanOrEqualTo(10),
        );
        expect(find.byType(TreePersonCard), findsNWidgets(6));
        expect(
          Directionality.of(
            tester.element(find.byKey(const ValueKey<String>('page-tree'))),
          ),
          locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
      }
    },
  );

  testWidgets(
    'search Enter selects the first ordered non-empty match and clears stale rings/announcement',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(500, 700));
      final SemanticsHandle semantics = tester.ensureSemantics();
      final FamilyTree tree = _searchTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('b1'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('b1'),
            controller: controller,
            showDemoNotice: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Finder ringFor(String id) => find.byKey(
        ValueKey<String>(
          'tree-card-ring-${controller.layout.primaryOccurrenceOf(PersonId(id))!.occurrenceId.value}',
        ),
      );
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      final Finder field = find.byKey(
        const ValueKey<String>('tree-search-field'),
      );
      // Normalized name order ('أحمد أ' < 'أحمد ي') opposes id order
      // (a1 < z1), so the first result must be z1.
      await tester.enterText(field, 'أحمد');
      await tester.pumpAndSettle();
      final Finder first = find.byKey(
        const ValueKey<String>('tree-search-result-z1'),
      );
      final Finder second = find.byKey(
        const ValueKey<String>('tree-search-result-a1'),
      );
      expect(first, findsOneWidget);
      expect(second, findsOneWidget);
      expect(
        tester.getTopLeft(first).dy,
        lessThan(tester.getTopLeft(second).dy),
        reason: 'normalized name order precedes PersonId order',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-search-sheet')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('b1'));
      final Finder ring = ringFor('z1');
      expect(ring, findsOneWidget);
      final DecoratedBox box = tester.widget<DecoratedBox>(ring);
      final BoxDecoration decoration = box.decoration as BoxDecoration;
      expect(
        decoration.border,
        Border.all(color: AppDesignColors.light().treeSearchRing, width: 2.5),
      );
      expect(ringFor('a1'), findsNothing);
      final Finder announcement = find.byKey(
        const ValueKey<String>('tree-search-announcement'),
      );
      expect(announcement, findsOneWidget);
      expect(
        tester
            .getSemantics(announcement)
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
        reason: 'search announcement must be a live region for TalkBack',
      );

      // Equal normalized names fall back to PersonId order: a2 before m2.
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      expect(ringFor('z1'), findsNothing, reason: 'new search clears ring');
      expect(
        announcement,
        findsNothing,
        reason: 'new search clears stale announcement',
      );
      await tester.enterText(field, 'سارة');
      await tester.pumpAndSettle();
      final Finder sameFirst = find.byKey(
        const ValueKey<String>('tree-search-result-a2'),
      );
      final Finder sameSecond = find.byKey(
        const ValueKey<String>('tree-search-result-m2'),
      );
      expect(
        tester.getTopLeft(sameFirst).dy,
        lessThan(tester.getTopLeft(sameSecond).dy),
        reason: 'equal normalized names order by PersonId',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(ringFor('a2'), findsOneWidget);
      expect(controller.centerId, PersonId('b1'));

      // Clear and Escape after a selection never leave a stale ring or result.
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      expect(ringFor('a2'), findsNothing);
      await tester.enterText(field, 'سارة');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-clear')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-search-result-a2')),
        findsNothing,
      );
      expect(ringFor('a2'), findsNothing);
      expect(announcement, findsNothing);
      await tester.enterText(field, 'أحمد');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-search-sheet')),
        findsNothing,
      );
      expect(ringFor('z1'), findsNothing);
      expect(ringFor('a2'), findsNothing);
      expect(announcement, findsNothing);
      semantics.dispose();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'clipping keeps visible cards built while panning at 0.5 and zooming to 1.0',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        _setSurface(tester, const Size(420, 800));
        final PerfTreeFixture fixture = PerfTreeFixture.generate(
          personCount: 200,
        );
        final TreeController controller = TreeController(
          tree: fixture.tree,
          initialCenterId: fixture.tree.people[100].id,
          initialZoom: 0.5,
        );
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _wrap(
            TreeScreen(
              tree: fixture.tree,
              initialCenterId: fixture.tree.people[100].id,
              controller: controller,
              showDemoNotice: false,
              showTreeName: true,
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(controller.layout.nodes, hasLength(200));
        final Finder horizontalFinder = find.byKey(
          const ValueKey<String>('tree-horizontal-scroll'),
        );
        final Finder verticalFinder = find.byKey(
          const ValueKey<String>('tree-vertical-scroll'),
        );
        final Finder toolbarFinder = find.byKey(
          const ValueKey<String>('tree-toolbar'),
        );
        final Finder panelFinder = find.byKey(
          const ValueKey<String>('tree-panel'),
        );
        final ScrollableState horizontal = tester.state<ScrollableState>(
          find
              .descendant(
                of: horizontalFinder,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        void expectVisibleCardsBuilt(String phase, double zoom) {
          final Rect horizontalRect = tester.getRect(horizontalFinder);
          final Rect verticalRect = tester.getRect(verticalFinder);
          final Rect toolbar = tester.getRect(toolbarFinder);
          final Rect panel = tester.getRect(panelFinder);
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
              find.byKey(
                ValueKey<String>('tree-card-${node.occurrenceId.value}'),
              ),
              findsOneWidget,
              reason:
                  '${locale.languageCode} $phase missing card '
                  '${node.occurrenceId.value}',
            );
          }
          final CustomPaint paint = tester.widget<CustomPaint>(
            find.byKey(const ValueKey<String>('tree-edges')),
          );
          final TreeEdgePainter painter = paint.painter! as TreeEdgePainter;
          final Set<Object> painted = <Object>{
            for (final edge in painter.edges) edge.id,
          };
          for (final edge in controller.layout.edges) {
            if (!_overlaps(_layoutRect(edge.bounds), visibleLayout)) {
              continue;
            }
            expect(
              painted,
              contains(edge.id),
              reason: '${locale.languageCode} $phase missing edge',
            );
          }
        }

        expectVisibleCardsBuilt('pan0.5', 0.5);
        final bool reversed =
            horizontal.position.axisDirection == AxisDirection.left;
        await tester.dragFrom(
          tester.getRect(horizontalFinder).center,
          Offset(reversed ? 250 : -250, 0),
        );
        await tester.pump();
        expectVisibleCardsBuilt('after pan at 0.5', 0.5);
        controller.setZoom(1.0);
        await tester.pumpAndSettle();
        expect(controller.zoom, 1.0);
        expectVisibleCardsBuilt('after zoom to 1.0', 1.0);
        await tester.dragFrom(
          tester.getRect(horizontalFinder).center,
          Offset(reversed ? -180 : 180, 0),
        );
        await tester.pump();
        expectVisibleCardsBuilt('after pan at 1.0', 1.0);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
