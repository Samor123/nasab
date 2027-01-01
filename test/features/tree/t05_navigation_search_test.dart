import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/navigation/camera_controller.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/features/tree/widgets/tree_search_sheet.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';
import '../../support/t05_layout_fixtures.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
  Size? physicalSize,
  double textScale = 1.0,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    home: MediaQuery(
      data: MediaQueryData(
        size: physicalSize ?? const Size(800, 600),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(body: child),
    ),
  );
}

Finder _card(TreeLayout layout, String id) => find.byKey(
  ValueKey<String>(
    'tree-card-${layout.primaryOccurrenceOf(PersonId(id))!.occurrenceId.value}',
  ),
);

Finder _occurrenceCard(TreeLayout layout, NodePosition node) =>
    find.byKey(ValueKey<String>('tree-card-${node.occurrenceId.value}'));

void main() {
  test('semantic zoom levels and normalization helpers are deterministic', () {
    expect(treeSemanticZoomLevelFor(0.5), TreeSemanticZoomLevel.overview);
    expect(treeSemanticZoomLevelFor(0.75), TreeSemanticZoomLevel.standard);
    expect(treeSemanticZoomLevelFor(1.0), TreeSemanticZoomLevel.standard);
    expect(treeSemanticZoomLevelFor(1.35), TreeSemanticZoomLevel.detail);
    expect(treeSemanticZoomLevelFor(1.6), TreeSemanticZoomLevel.detail);

    expect(normalizeTreeSearchText('أَحْمَد'), normalizeTreeSearchText('احمد'));
    expect(
      normalizeTreeSearchText('إبراهيم'),
      normalizeTreeSearchText('ابراهيم'),
    );
    expect(
      normalizeTreeSearchText('  فَاطِمَة  '),
      normalizeTreeSearchText('فاطمه'),
    );
    // Arabic tatweel is ignored.
    expect(normalizeTreeSearchText('مـــحمد'), normalizeTreeSearchText('محمد'));
  });

  test('camera uses three zoom stops within the wide fit bounds', () {
    final CameraController camera = CameraController();
    expect(CameraController.minZoom, 0.05);
    expect(CameraController.maxZoom, 2.0);
    expect(CameraController.standardZoom, 1.0);
    expect(CameraController.overviewZoom, 0.5);
    expect(CameraController.detailZoom, 1.6);
    expect(camera.zoom, 1.0);
    expect(camera.zoomIn(), 1.6);
    expect(camera.zoomIn(), 1.6);
    expect(camera.zoomOut(), 1.0);
    expect(camera.zoomOut(), 0.5);
    expect(camera.zoomOut(), 0.5);
    camera.setZoom(0.2);
    expect(camera.zoomOut(), 0.2);
    expect(camera.zoomIn(), 0.5);
    camera.setZoom(1.2);
    expect(camera.zoomIn(), 1.6);
    expect(camera.zoomOut(), 1.0);
  });

  testWidgets(
    '360x800 open shows center, spouse, parents and children fully above the toolbar',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(tree: tree, initialCenterId: PersonId('me')),
          physicalSize: const Size(360, 800),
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
        final Rect rect = tester.getRect(_card(layout, id));
        // The six core cards span 368px; at 360x800 fit-core resolves to
        // (360-24)/368 = 336/368 and keeps every core card fully visible.
        const double fitZoom = 336 / 368;
        expect(rect.width, closeTo(136 * fitZoom, 0.5), reason: '$id zoom');
        expect(rect.height, closeTo(76 * fitZoom, 0.5), reason: '$id height');
        expect(
          rect.left,
          greaterThanOrEqualTo(horizontal.left - 0.5),
          reason: id,
        );
        expect(
          rect.right,
          lessThanOrEqualTo(horizontal.right + 0.5),
          reason: id,
        );
        expect(rect.top, greaterThanOrEqualTo(vertical.top - 0.5), reason: id);
        expect(rect.bottom, lessThanOrEqualTo(toolbar.top + 0.5), reason: id);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'small tree is centered with no bottom gap and zero scroll extent',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = testTree(
        id: 'tiny',
        people: <Person>[testPerson('only', sex: PersonSex.male, name: 'وحيد')],
      );
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('only'),
            showDemoNotice: false,
            showTreeName: true,
          ),
          physicalSize: const Size(360, 800),
        ),
      );
      await tester.pumpAndSettle();
      final Rect horizontal = tester.getRect(
        find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
      );
      final Rect vertical = tester.getRect(
        find.byKey(const ValueKey<String>('tree-vertical-scroll')),
      );
      final Rect panel = tester.getRect(
        find.byKey(const ValueKey<String>('tree-panel')),
      );
      final Rect card = tester.getRect(find.byType(TreePersonCard));
      expect(
        (panel.center.dx - horizontal.center.dx).abs(),
        lessThanOrEqualTo(2),
      );
      final double topGap = card.top - vertical.top;
      final double bottomGap = vertical.bottom - card.bottom;
      expect(topGap, greaterThanOrEqualTo(0));
      expect(bottomGap, greaterThanOrEqualTo(0));
      expect((topGap - bottomGap).abs(), lessThanOrEqualTo(56));
      final ScrollableState hState = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final ScrollableState vState = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey<String>('tree-vertical-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(hState.position.maxScrollExtent, 0);
      expect(vState.position.maxScrollExtent, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'fit-all, fit-core and zoom stop buttons keep all cards reachable',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 520);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = ownerInLawScenarioTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: controller,
            showDemoNotice: false,
            showTreeName: true,
          ),
          physicalSize: const Size(420, 520),
        ),
      );
      await tester.pumpAndSettle();
      for (final String key in <String>[
        'tree-explain',
        'tree-fit-all',
        'tree-fit-core',
        'tree-zoom-out',
        'tree-zoom-in',
        'tree-search-open',
      ]) {
        if (key == 'tree-explain') {
          continue;
        }
        expect(find.byKey(ValueKey<String>(key)), findsOneWidget, reason: key);
      }

      await tester.tap(find.byKey(const ValueKey<String>('tree-zoom-in')));
      await tester.pumpAndSettle();
      expect(controller.zoom, CameraController.detailZoom);
      await tester.tap(find.byKey(const ValueKey<String>('tree-zoom-out')));
      await tester.pumpAndSettle();
      expect(controller.zoom, CameraController.standardZoom);
      await tester.tap(find.byKey(const ValueKey<String>('tree-zoom-out')));
      await tester.pumpAndSettle();
      expect(controller.zoom, CameraController.overviewZoom);

      await tester.tap(find.byKey(const ValueKey<String>('tree-fit-core')));
      await tester.pumpAndSettle();
      final double coreZoom = controller.zoom;
      await tester.tap(find.byKey(const ValueKey<String>('tree-fit-all')));
      await tester.pumpAndSettle();
      expect(controller.zoom, lessThanOrEqualTo(coreZoom));
      final Rect vertical = tester.getRect(
        find.byKey(const ValueKey<String>('tree-vertical-scroll')),
      );
      final Rect horizontal = tester.getRect(
        find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
      );
      final Rect toolbar = tester.getRect(
        find.byKey(const ValueKey<String>('tree-toolbar')),
      );
      for (final NodePosition node in controller.layout.nodes) {
        if (!controller.visibility.isOccurrenceVisible(node.occurrenceId)) {
          continue;
        }
        // ignore: avoid_print
        final Finder finder = _occurrenceCard(controller.layout, node);
        expect(finder, findsOneWidget);
        final Rect rect = tester.getRect(finder);
        expect(rect.left, greaterThanOrEqualTo(horizontal.left - 1));
        expect(rect.right, lessThanOrEqualTo(horizontal.right + 1));
        expect(rect.top, greaterThanOrEqualTo(vertical.top - 1));
        expect(rect.bottom, lessThanOrEqualTo(toolbar.top + 1));
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'pinch keeps the content point under the two fingers in RTL and LTR',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        tester.view.physicalSize = const Size(420, 520);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final FamilyTree tree = ownerCoreScenarioTree();
        final TreeController controller = TreeController(
          tree: tree,
          initialCenterId: PersonId('me'),
          initialZoom: 1.0,
        );
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _wrap(
            TreeScreen(
              tree: tree,
              initialCenterId: PersonId('me'),
              controller: controller,
              showDemoNotice: false,
              showTreeName: true,
            ),
            locale: locale,
            physicalSize: const Size(420, 520),
          ),
        );
        await tester.pumpAndSettle();
        final Finder card = _card(controller.layout, 'me');
        final Rect before = tester.getRect(card);
        final Offset focal = before.center + const Offset(24, 0);
        final TestGesture first = await tester.startGesture(
          focal - const Offset(30, 0),
          pointer: 11,
        );
        final TestGesture second = await tester.startGesture(
          focal + const Offset(30, 0),
          pointer: 12,
        );
        await first.moveTo(focal - const Offset(45, 0));
        await second.moveTo(focal + const Offset(45, 0));
        await tester.pump();
        await tester.pump();
        await first.up();
        await second.up();
        await tester.pumpAndSettle();
        expect(
          controller.zoom,
          closeTo(1.5, 0.02),
          reason: locale.languageCode,
        );
        final Offset after = tester.getRect(card).center;
        final Offset expected = focal + (before.center - focal) * 1.5;
        expect(
          after.dx,
          closeTo(expected.dx, 2.5),
          reason: '${locale.languageCode} dx',
        );
        expect(
          after.dy,
          closeTo(expected.dy, 2.5),
          reason: '${locale.languageCode} dy',
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('one-finger horizontal drag follows the finger in RTL and LTR', (
    WidgetTester tester,
  ) async {
    for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
      tester.view.physicalSize = const Size(420, 520);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 1.6,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: controller,
            showDemoNotice: false,
            showTreeName: true,
          ),
          locale: locale,
          physicalSize: const Size(420, 520),
        ),
      );
      await tester.pumpAndSettle();
      final Finder viewport = find.byKey(
        const ValueKey<String>('tree-horizontal-scroll'),
      );
      final ScrollableState horizontal = tester.state<ScrollableState>(
        find.descendant(of: viewport, matching: find.byType(Scrollable)).first,
      );
      final Finder card = _card(controller.layout, 'me');
      final double pixelsBefore = horizontal.position.pixels;
      final double leftBefore = tester.getRect(card).left;

      await tester.dragFrom(
        tester.getRect(viewport).center,
        const Offset(60, 0),
      );
      await tester.pumpAndSettle();

      final double pixelsAfter = horizontal.position.pixels;
      final double leftAfter = tester.getRect(card).left;
      expect(
        leftAfter,
        greaterThan(leftBefore + 10),
        reason: '${locale.languageCode} content follows finger right',
      );
      if (locale.languageCode == 'ar') {
        expect(pixelsAfter, greaterThan(pixelsBefore));
      } else {
        expect(pixelsAfter, lessThan(pixelsBefore));
      }

      // Dragging left moves the content back left in both directions.
      final double pixelsBeforeLeft = horizontal.position.pixels;
      await tester.dragFrom(
        tester.getRect(viewport).center,
        const Offset(-60, 0),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(card).left,
        lessThan(leftAfter - 10),
        reason: '${locale.languageCode} content follows finger left',
      );
      if (locale.languageCode == 'ar') {
        expect(horizontal.position.pixels, lessThan(pixelsBeforeLeft));
      } else {
        expect(horizontal.position.pixels, greaterThan(pixelsBeforeLeft));
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'search normalizes Arabic names, jumps, highlights, keeps center and clears',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(500, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = ownerInLawScenarioTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: controller,
            showDemoNotice: false,
            showTreeName: true,
          ),
          physicalSize: const Size(500, 700),
        ),
      );
      await tester.pumpAndSettle();
      final TreeLayout layoutBefore = controller.layout;

      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-search-sheet')),
        findsOneWidget,
      );
      final Finder field = find.byKey(
        const ValueKey<String>('tree-search-field'),
      );
      expect(field, findsOneWidget);
      await tester.enterText(field, 'فاطمه');
      await tester.pumpAndSettle();
      final Finder wifeResult = find.byKey(
        const ValueKey<String>('tree-search-result-wife'),
      );
      expect(wifeResult, findsOneWidget);
      await tester.tap(wifeResult);
      await tester.pumpAndSettle();

      expect(controller.centerId, PersonId('me'));
      expect(identical(controller.layout, layoutBefore), isTrue);
      final NodePosition wife = layoutBefore.primaryOccurrenceOf(
        PersonId('wife'),
      )!;
      final TreePersonCard wifeCard = tester.widget<TreePersonCard>(
        _occurrenceCard(layoutBefore, wife),
      );
      expect(wifeCard.isSearchResult, isTrue);
      expect(
        find.byKey(const ValueKey<String>('tree-search-announcement')),
        findsOneWidget,
      );
      final Rect horizontal = tester.getRect(
        find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
      );
      final Rect cardRect = tester.getRect(_occurrenceCard(layoutBefore, wife));
      expect(cardRect.center.dx, closeTo(horizontal.center.dx, 4.0));

      // Tapping any card clears the search highlight and changes center.
      await tester.tap(_card(layoutBefore, 'wife'));
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('wife'));
      final TreePersonCard motherCard = tester.widget<TreePersonCard>(
        _occurrenceCard(
          layoutBefore,
          layoutBefore.primaryOccurrenceOf(PersonId('mother'))!,
        ),
      );
      expect(motherCard.isSearchResult, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search expands a collapsed branch hiding the target and handles empty results',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(500, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
      );
      addTearDown(controller.dispose);
      controller.collapseBranch(PersonId('me'));
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: controller,
            showDemoNotice: false,
            showTreeName: true,
          ),
          physicalSize: const Size(500, 700),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('me')});
      expect(
        controller.layout.registry.containsPerson(PersonId('son')),
        isFalse,
      );

      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('tree-search-field')),
        'zzzz',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-search-empty')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('tree-search-field')),
        'سارة',
      );
      await tester.pumpAndSettle();
      final Finder daughterResult = find.byKey(
        const ValueKey<String>('tree-search-result-daughter'),
      );
      expect(daughterResult, findsOneWidget);
      await tester.tap(daughterResult);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('me'));
      expect(controller.collapsedPersonIds, isEmpty);
      expect(
        controller.layout.registry.containsPerson(PersonId('daughter')),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search sheet fits 320x640 at 200 percent in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = ownerCoreScenarioTree();
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          final TreeController controller = TreeController(
            tree: tree,
            initialCenterId: PersonId('me'),
          );
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            _wrap(
              TreeScreen(
                tree: tree,
                initialCenterId: PersonId('me'),
                controller: controller,
                showDemoNotice: false,
                showTreeName: true,
              ),
              locale: locale,
              themeMode: mode,
              physicalSize: const Size(320, 640),
              textScale: 2.0,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(
            find.byKey(const ValueKey<String>('tree-search-open')),
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey<String>('tree-search-field')),
            'سارة',
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$locale $mode');
          expect(
            find.byKey(const ValueKey<String>('tree-search-sheet')),
            findsOneWidget,
          );
          Navigator.of(
            tester.element(
              find.byKey(const ValueKey<String>('tree-search-sheet')),
            ),
          ).pop();
          await tester.pumpAndSettle();
        }
      }
    },
  );
}
