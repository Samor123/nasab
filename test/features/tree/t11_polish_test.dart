import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/features/tree/widgets/tree_search_sheet.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../../tool/perf_tree_generator.dart';
import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/t05_layout_fixtures.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
  bool disableAnimations = false,
  bool accessibleNavigation = false,
  double viewInsetsBottom = 0,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    builder: (BuildContext context, Widget? child) {
      final MediaQueryData data = MediaQuery.of(context);
      return MediaQuery(
        data: data.copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
          accessibleNavigation: accessibleNavigation,
          viewInsets: EdgeInsets.only(bottom: viewInsetsBottom),
        ),
        child: child!,
      );
    },
    home: Scaffold(body: child),
  );
}

void _setSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _card(TreeLayout layout, String personId) => find.byKey(
  ValueKey<String>(
    'tree-card-${layout.primaryOccurrenceOf(PersonId(personId))!.occurrenceId.value}',
  ),
);

Finder _occurrenceCard(TreeLayout layout, NodePosition node) =>
    find.byKey(ValueKey<String>('tree-card-${node.occurrenceId.value}'));

String _arabicDigits(String value) {
  const List<String> digits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];
  return value.split('').map((String c) {
    final int code = c.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39 ? digits[code - 0x30] : c;
  }).join();
}

String _zoomPercentText(double zoom, {bool arabic = true}) {
  final int percent = (zoom * 100).round();
  final String raw = '$percent';
  return arabic ? '${_arabicDigits(raw)}٪' : '$raw%';
}

void main() {
  testWidgets(
    'collapse target covers 12px inside the card edge and 36px in the gap, does not steal card taps and stays 48dp at low zoom',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        _setSurface(tester, const Size(900, 900));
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
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        final TreeLayout layout = controller.layout;
        final NodePosition wife = layout.primaryOccurrenceOf(PersonId('wife'))!;
        final Finder wifeCard = _occurrenceCard(layout, wife);
        await tester.ensureVisible(wifeCard);
        await tester.pumpAndSettle();
        final Rect cardRect = tester.getRect(wifeCard);
        final Finder collapse = find.byKey(
          ValueKey<String>('tree-card-collapse-${wife.occurrenceId.value}'),
        );
        expect(collapse, findsOneWidget);
        final Rect collapseRect = tester.getRect(collapse);
        expect(collapseRect.width, 48);
        expect(collapseRect.height, 48);
        expect(collapseRect.top, closeTo(cardRect.bottom - 12, 0.5));
        expect(collapseRect.bottom, closeTo(cardRect.bottom + 36, 0.5));

        // Tapping inside the card, outside the 12px bottom strip, changes the
        // center and never collapses the branch.
        await tester.tapAt(
          Offset(cardRect.center.dx, cardRect.top + cardRect.height / 3),
        );
        await tester.pumpAndSettle();
        expect(controller.centerId, PersonId('wife'), reason: '$locale');
        expect(controller.collapsedPersonIds, isEmpty, reason: '$locale');

        // Tapping the collapse control itself collapses the branch.
        final NodePosition wifeNow = controller.layout.primaryOccurrenceOf(
          PersonId('wife'),
        )!;
        final Finder collapseNow = find.byKey(
          ValueKey<String>('tree-card-collapse-${wifeNow.occurrenceId.value}'),
        );
        await tester.ensureVisible(collapseNow);
        await tester.pumpAndSettle();
        await tester.tap(collapseNow);
        await tester.pumpAndSettle();
        expect(controller.collapsedPersonIds, <PersonId>{
          PersonId('wife'),
        }, reason: '$locale');
        expect(tester.takeException(), isNull);
      }

      // Low zoom keeps an actual 48dp screen-space touch target.
      _setSurface(tester, const Size(900, 900));
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeController lowZoom = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 0.5,
      );
      addTearDown(lowZoom.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: lowZoom,
            showDemoNotice: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final NodePosition wife = lowZoom.layout.primaryOccurrenceOf(
        PersonId('wife'),
      )!;
      final Finder collapse = find.byKey(
        ValueKey<String>('tree-card-collapse-${wife.occurrenceId.value}'),
      );
      final Rect lowRect = tester.getRect(collapse);
      expect(lowRect.width, greaterThanOrEqualTo(48));
      expect(lowRect.height, greaterThanOrEqualTo(48));
      await tester.tap(collapse);
      await tester.pumpAndSettle();
      expect(lowZoom.collapsedPersonIds, <PersonId>{PersonId('wife')});
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'card clamps all text including repeat badge and collapsed indicator to 1.2, wraps keys per 0042, and drops the plus sign from the count',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(1400, 1400));
      final FamilyTree tree = multiMarriageTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('g1'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('g1'),
            controller: controller,
            showDemoNotice: false,
          ),
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      final TreeLayout layout = controller.layout;
      for (final NodePosition occurrence in layout.registry.occurrencesOf(
        PersonId('f1'),
      )) {
        final Finder repeat = find.byKey(
          ValueKey<String>('tree-card-repeat-${occurrence.occurrenceId.value}'),
        );
        expect(repeat, findsOneWidget);
        expect(
          find.ancestor(
            of: repeat,
            matching: find.byKey(const ValueKey<String>('same-person-f1')),
          ),
          findsOneWidget,
          reason: 'same-person wraps tree-card-repeat per 0042',
        );
        final RenderParagraph count = tester.renderObject<RenderParagraph>(
          find.descendant(of: repeat, matching: find.byType(Text)).first,
        );
        expect(count.textScaler.scale(10), lessThanOrEqualTo(12.001));
      }
      expect(tester.takeException(), isNull);

      controller.collapseBranch(PersonId('g1'));
      await tester.pumpAndSettle();
      final NodePosition g1 = controller.layout.primaryOccurrenceOf(
        PersonId('g1'),
      )!;
      final Finder indicator = find.byKey(
        ValueKey<String>('tree-collapsed-indicator-${g1.occurrenceId.value}'),
      );
      expect(indicator, findsOneWidget);
      final Text indicatorText = tester.widget<Text>(
        find.descendant(of: indicator, matching: find.byType(Text)).first,
      );
      expect(indicatorText.data, isNot(contains('+')));
      final RenderParagraph indicatorParagraph = tester
          .renderObject<RenderParagraph>(
            find.descendant(of: indicator, matching: find.byType(Text)).first,
          );
      expect(
        indicatorParagraph.textScaler.scale(10),
        lessThanOrEqualTo(12.001),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'collapse labels include the person name and the collapsed count is not announced twice',
    (WidgetTester tester) async {
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        _setSurface(tester, const Size(1200, 1200));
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
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        final TreeLayout layout = controller.layout;
        final NodePosition me = layout.primaryOccurrenceOf(PersonId('me'))!;
        final String name = 'أحمد محمد عبد الرحمن الطويل';
        final Finder collapse = find.byKey(
          ValueKey<String>('tree-card-collapse-${me.occurrenceId.value}'),
        );
        final List<Semantics> collapseSemantics = tester
            .widgetList<Semantics>(
              find.ancestor(of: collapse, matching: find.byType(Semantics)),
            )
            .toList();
        expect(
          collapseSemantics.any(
            (Semantics semantics) =>
                semantics.properties.label != null &&
                semantics.properties.label!.contains(name),
          ),
          isTrue,
          reason: 'collapse label contains name in $locale',
        );

        await tester.tap(collapse);
        await tester.pumpAndSettle();
        final Finder collapsed = find.byKey(
          ValueKey<String>('tree-card-collapse-${me.occurrenceId.value}'),
        );
        final List<Semantics> expandedSemantics = tester
            .widgetList<Semantics>(
              find.ancestor(of: collapsed, matching: find.byType(Semantics)),
            )
            .toList();
        expect(
          expandedSemantics.any(
            (Semantics semantics) =>
                semantics.properties.label != null &&
                semantics.properties.label!.contains(name),
          ),
          isTrue,
          reason: 'expand label contains name in $locale',
        );

        // The collapsed card's own tap semantics must not repeat the count;
        // only the collapsed indicator announces it once.
        final String countDigit = locale.languageCode == 'ar' ? '٢' : '2';
        final Finder card = _occurrenceCard(controller.layout, me);
        final List<Semantics> cardSemantics = tester
            .widgetList<Semantics>(
              find.descendant(of: card, matching: find.byType(Semantics)),
            )
            .toList();
        expect(
          cardSemantics.any(
            (Semantics semantics) =>
                semantics.properties.button == true &&
                (semantics.properties.label?.contains(countDigit) ?? false),
          ),
          isFalse,
          reason: 'card semantics must not duplicate collapsed count',
        );
        final Finder indicator = find.byKey(
          ValueKey<String>('tree-collapsed-indicator-${me.occurrenceId.value}'),
        );
        expect(indicator, findsOneWidget);
        final List<Semantics> indicatorSemantics = tester
            .widgetList<Semantics>(
              find.ancestor(of: indicator, matching: find.byType(Semantics)),
            )
            .toList();
        expect(
          indicatorSemantics.any(
            (Semantics semantics) =>
                (semantics.properties.label?.contains(countDigit) ?? false),
          ),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'zoom shows percentage plus semantic level label and Semantics across stops and thresholds',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(500, 700));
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
          ),
        ),
      );
      await tester.pumpAndSettle();
      const List<(double, String)> cases = <(double, String)>[
        (0.5, 'نظرة عامة'),
        (1.0, 'عرض قياسي'),
        (1.6, 'عرض تفصيلي'),
        (0.74, 'نظرة عامة'),
        (0.75, 'عرض قياسي'),
        (1.34, 'عرض قياسي'),
        (1.35, 'عرض تفصيلي'),
      ];
      for (final (double zoom, String label) in cases) {
        controller.setZoom(zoom);
        await tester.pump();
        final String percent = _zoomPercentText(zoom);
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('tree-zoom-level')),
              )
              .data,
          percent,
          reason: 'percent at $zoom',
        );
        final Finder levelFinder = find.byKey(
          const ValueKey<String>('tree-zoom-level-label'),
        );
        expect(levelFinder, findsOneWidget, reason: 'level label at $zoom');
        expect(tester.widget<Text>(levelFinder).data, label);
        final Finder semanticsFinder = find.byKey(
          const ValueKey<String>('tree-zoom-semantics'),
        );
        expect(semanticsFinder, findsOneWidget);
        final String? semanticLabel = tester
            .widget<Semantics>(semanticsFinder)
            .properties
            .label;
        expect(semanticLabel, isNotNull);
        expect(semanticLabel, contains(percent));
        expect(semanticLabel, contains(label));
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'accessibleNavigation also makes card and collapse animations zero duration',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(900, 900));
      final FamilyTree tree = ownerCoreScenarioTree();
      for (final bool accessible in <bool>[true, false]) {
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
            ),
            accessibleNavigation: accessible,
          ),
        );
        await tester.pumpAndSettle();
        final List<AnimatedPositioned> animations = tester
            .widgetList<AnimatedPositioned>(find.byType(AnimatedPositioned))
            .toList();
        expect(animations, isNotEmpty);
        for (final AnimatedPositioned animation in animations) {
          expect(
            animation.duration,
            accessible ? Duration.zero : const Duration(milliseconds: 220),
            reason: 'accessible=$accessible',
          );
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'header text never overlaps search and options buttons at 320x640 200% in both languages and themes',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(320, 640));
      final FamilyTree tree = ownerCoreScenarioTree();
      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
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
                showTreeName: true,
              ),
              locale: locale,
              themeMode: mode,
              textScale: 2.0,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final Finder search = find.byKey(
            const ValueKey<String>('tree-search-open'),
          );
          final Finder options = find.byKey(
            const ValueKey<String>('tree-options'),
          );
          final Rect searchRect = tester.getRect(search);
          final Rect optionsRect = tester.getRect(options);
          expect(searchRect.size, const Size(48, 48));
          expect(optionsRect.width, greaterThanOrEqualTo(48));
          expect(optionsRect.height, greaterThanOrEqualTo(48));
          for (final String key in <String>[
            'page-title-tree',
            'tree-active-name',
            'tree-perspective-title',
            'tree-demo-notice',
          ]) {
            final Finder text = find.byKey(ValueKey<String>(key));
            if (text.evaluate().isEmpty) {
              continue;
            }
            final Rect textRect = tester.getRect(text);
            expect(
              textRect.overlaps(searchRect),
              isFalse,
              reason: '$locale $mode $key vs search: $textRect $searchRect',
            );
            expect(
              textRect.overlaps(optionsRect),
              isFalse,
              reason: '$locale $mode $key vs options: $textRect $optionsRect',
            );
          }
        }
      }
    },
  );

  testWidgets(
    'search handles empty, whitespace and diacritics-only queries, clear, Escape and Semantics tap per result',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(400, 700));
      final SemanticsHandle semantics = tester.ensureSemantics();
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
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      final Finder sheet = find.byKey(
        const ValueKey<String>('tree-search-sheet'),
      );
      final Finder field = find.byKey(
        const ValueKey<String>('tree-search-field'),
      );
      expect(sheet, findsOneWidget);

      // Empty query matches nobody and Enter does not select.
      expect(
        find.byKey(const ValueKey<String>('tree-search-result-me')),
        findsNothing,
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);

      for (final String query in <String>[
        '   ',
        '\u064E\u064F\u0650',
        '\u0640\u0640',
      ]) {
        await tester.enterText(field, query);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('tree-search-result-me')),
          findsNothing,
          reason: 'query "$query" must not match everyone',
        );
        expect(
          find.byKey(const ValueKey<String>('tree-search-result-daughter')),
          findsNothing,
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget, reason: 'Enter on "$query"');
      }

      await tester.enterText(field, 'سارة');
      await tester.pumpAndSettle();
      final Finder daughterResult = find.byKey(
        const ValueKey<String>('tree-search-result-daughter'),
      );
      expect(daughterResult, findsOneWidget);
      expect(
        tester
            .getSemantics(daughterResult)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );

      await tester.tap(find.byKey(const ValueKey<String>('tree-search-clear')));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(tester.widget<TextField>(field).controller?.text, isEmpty);
      expect(daughterResult, findsNothing);

      await tester.enterText(field, 'سارة');
      await tester.pumpAndSettle();
      expect(daughterResult, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(controller.centerId, PersonId('me'));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets(
    'search sheet respects viewInsets and results stay above the keyboard and tappable',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(400, 700));
      const double keyboard = 220;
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
          ),
          viewInsetsBottom: keyboard,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('tree-search-field')),
        'سارة',
      );
      await tester.pumpAndSettle();
      final double keyboardTop = 700 - keyboard;
      final Rect sheetRect = tester.getRect(
        find.byKey(const ValueKey<String>('tree-search-sheet')),
      );
      expect(sheetRect.bottom, lessThanOrEqualTo(keyboardTop + 0.5));
      final Finder result = find.byKey(
        const ValueKey<String>('tree-search-result-daughter'),
      );
      final Rect resultRect = tester.getRect(result);
      expect(resultRect.bottom, lessThanOrEqualTo(keyboardTop + 0.5));
      await tester.tap(result);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-search-sheet')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('me'));
      expect(tester.takeException(), isNull);
    },
  );

  test('search normalization unifies Persian yeh and kaf and drops ZWNJ, ZWJ, diacritics and tatweel', () {
    expect(normalizeTreeSearchText('علی'), normalizeTreeSearchText('علي'));
    expect(normalizeTreeSearchText('کتاب'), normalizeTreeSearchText('كتاب'));
    expect(
      normalizeTreeSearchText('م\u200cحمد'),
      normalizeTreeSearchText('محمد'),
    );
    expect(
      normalizeTreeSearchText('م\u200dحمد'),
      normalizeTreeSearchText('محمد'),
    );
    expect(
      normalizeTreeSearchText('فَـــاطِمَة'),
      normalizeTreeSearchText('فاطمه'),
    );
  });

  testWidgets(
    'search finds Persian-normalized names, orders deterministically and highlights every repeated occurrence with a real-size live announcement',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(700, 1000));
      final FamilyTree custom = testTree(
        id: 't11-search-order',
        people: <Person>[
          testPerson('p2', sex: PersonSex.female, name: 'علی'),
          testPerson('p1', sex: PersonSex.male, name: 'علي'),
          testPerson('p3', sex: PersonSex.male, name: 'کتاب'),
          testPerson('p4', sex: PersonSex.female, name: 'كتاب'),
        ],
      );
      final TreeController controller = TreeController(
        tree: custom,
        initialCenterId: PersonId('p1'),
        initialZoom: 1.0,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: custom,
            initialCenterId: PersonId('p1'),
            controller: controller,
            showDemoNotice: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      final Finder field = find.byKey(
        const ValueKey<String>('tree-search-field'),
      );
      await tester.enterText(field, 'علي');
      await tester.pumpAndSettle();
      final Finder r1 = find.byKey(
        const ValueKey<String>('tree-search-result-p1'),
      );
      final Finder r2 = find.byKey(
        const ValueKey<String>('tree-search-result-p2'),
      );
      expect(r1, findsOneWidget);
      expect(r2, findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('tree-search-result-p3')),
        findsNothing,
      );
      expect(tester.getTopLeft(r1).dy, lessThan(tester.getTopLeft(r2).dy));

      await tester.enterText(field, 'کتاب');
      await tester.pumpAndSettle();
      final Finder r3 = find.byKey(
        const ValueKey<String>('tree-search-result-p3'),
      );
      final Finder r4 = find.byKey(
        const ValueKey<String>('tree-search-result-p4'),
      );
      expect(r3, findsOneWidget);
      expect(r4, findsOneWidget);
      expect(tester.getTopLeft(r3).dy, lessThan(tester.getTopLeft(r4).dy));
      Navigator.of(
        tester.element(find.byKey(const ValueKey<String>('tree-search-sheet'))),
      ).pop();
      await tester.pumpAndSettle();

      // Repeated occurrences all get the search highlight and the live
      // announcement node has real laid-out size.
      final FamilyTree repeated = multiMarriageTree();
      final TreeController repeatedController = TreeController(
        tree: repeated,
        initialCenterId: PersonId('g1'),
        initialZoom: 1.0,
      );
      addTearDown(repeatedController.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: repeated,
            initialCenterId: PersonId('g1'),
            controller: repeatedController,
            showDemoNotice: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('tree-search-field')),
        'فهد',
      );
      await tester.pumpAndSettle();
      final Finder fahdResult = find.byKey(
        const ValueKey<String>('tree-search-result-f1'),
      );
      await tester.tap(fahdResult);
      await tester.pumpAndSettle();
      final List<NodePosition> occurrences = repeatedController.layout.registry
          .occurrencesOf(PersonId('f1'));
      expect(occurrences.length, greaterThanOrEqualTo(2));
      for (final NodePosition occurrence in occurrences) {
        final TreePersonCard card = tester.widget<TreePersonCard>(
          _occurrenceCard(repeatedController.layout, occurrence),
        );
        expect(card.isSearchResult, isTrue);
      }
      final Finder announcement = find.byKey(
        const ValueKey<String>('tree-search-announcement'),
      );
      expect(announcement, findsOneWidget);
      final Size announcementSize = tester.getSize(announcement);
      expect(announcementSize.width, greaterThan(0));
      expect(announcementSize.height, greaterThan(0));
      expect(
        find.descendant(
          of: announcement,
          matching: find.text('انتقلت العارضة إلى فهد'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search sheet labels update when the perspective snapshot arrives',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(500, 800));
      final FamilyTree tree = ownerCoreScenarioTree();
      final Completer<PerspectiveSnapshot> completer =
          Completer<PerspectiveSnapshot>();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        resolver: (FamilyTree ignored, PerspectiveRequest request) =>
            completer.future,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: controller,
            showDemoNotice: false,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('tree-search-field')),
        'سارة',
      );
      await tester.pumpAndSettle();
      final Finder result = find.byKey(
        const ValueKey<String>('tree-search-result-daughter'),
      );
      expect(result, findsOneWidget);
      expect(
        find
            .descendant(of: result, matching: find.byType(Text))
            .evaluate()
            .length,
        1,
      );
      completer.complete(
        const PerspectiveComputer().compute(tree, controller.currentRequest!),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('tree-search-sheet')),
        findsOneWidget,
      );
      expect(
        find
            .descendant(of: result, matching: find.byType(Text))
            .evaluate()
            .length,
        2,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search sheet types on 10k people without re-normalizing inside comparisons on every keystroke',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(400, 700));
      final PerfTreeFixture fixture = PerfTreeFixture.generate();
      await tester.pumpWidget(
        _wrap(
          TreeSearchSheet(
            tree: fixture.tree,
            relationLabelOf: (PersonId personId) => null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Finder field = find.byKey(
        const ValueKey<String>('tree-search-field'),
      );
      for (final String query in <String>['ال', 'ال ', 'فهد']) {
        final Stopwatch stopwatch = Stopwatch()..start();
        await tester.enterText(field, query);
        await tester.pump();
        stopwatch.stop();
        expect(
          stopwatch.elapsedMilliseconds,
          lessThan(1000),
          reason: 'query "$query" took ${stopwatch.elapsedMilliseconds}ms',
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'accessible list disables or hides the center explain action without throwing and explanation rows are at least 48dp',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(800, 1200));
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
            explanationPanelBuilder: (
              BuildContext context,
              RelationExplanationViewData data,
            ) => RelationshipExplanationPanel(data: data),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tree-accessible-list-toggle')),
      );
      await tester.pumpAndSettle();
      final Finder centerExplain = find.byKey(
        const ValueKey<String>('tree-accessible-explain-me'),
      );
      if (centerExplain.evaluate().isNotEmpty) {
        final IconButton button = tester.widget<IconButton>(centerExplain);
        expect(button.onPressed, isNull);
        await tester.tap(centerExplain, warnIfMissed: false);
        await tester.pumpAndSettle();
      } else {
        expect(centerExplain, findsNothing);
      }
      expect(tester.takeException(), isNull);

      // Explanation panel path rows meet the 48dp minimum at 100% and 200%.
      for (final double scale in <double>[1.0, 2.0]) {
        final KinshipResolution resolution = KinshipEngine(tree)
            .resolve(centerId: PersonId('me'), targetId: PersonId('daughter'));
        final RelationExplanationViewData data = RelationExplanationViewData(
          tree: tree,
          centerId: PersonId('me'),
          targetId: PersonId('daughter'),
          resolution: resolution,
          selectedExplanationIndex: 0,
          onSelectExplanation: (int index) {},
          onClose: () {},
        );
        await tester.pumpWidget(
          _wrap(
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 360,
                  maxHeight: 460,
                ),
                child: RelationshipExplanationPanel(data: data),
              ),
            ),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        final Finder row = find.byKey(
          const ValueKey<String>('relation-explanation-path-0'),
        );
        expect(row, findsOneWidget);
        expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'overview and fit-all show a fixed-size readable names ribbon with 48dp chips',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(420, 520));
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
          ),
        ),
      );
      await tester.pumpAndSettle();
      const ValueKey<String> ribbonKey = ValueKey<String>(
        'tree-readable-names-ribbon',
      );
      expect(find.byKey(ribbonKey), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('tree-fit-all')));
      await tester.pumpAndSettle();
      expect(controller.zoom, lessThan(10 / 13));
      expect(find.byKey(ribbonKey), findsOneWidget);
      final Finder meChip = find.byKey(
        const ValueKey<String>('tree-readable-name-me'),
      );
      expect(meChip, findsOneWidget);
      expect(tester.getSize(meChip).height, greaterThanOrEqualTo(48));
      final Finder meText = find.descendant(
        of: meChip,
        matching: find.byType(Text),
      );
      expect(meText, findsOneWidget);
      final Text text = tester.widget<Text>(meText);
      expect(text.style?.fontSize, greaterThanOrEqualTo(10));
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
        meText,
      );
      expect(
        paragraph.textScaler.scale(text.style!.fontSize!),
        greaterThanOrEqualTo(10),
      );
      await tester.tap(meChip);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('me'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('English first frame is LTR for owned and external controllers', (
    WidgetTester tester,
  ) async {
    _setSurface(tester, const Size(420, 520));
    final FamilyTree tree = ownerCoreScenarioTree();
    for (final bool external in <bool>[false, true]) {
      final TreeController? controller = external
          ? TreeController(
              tree: tree,
              initialCenterId: PersonId('me'),
              initialZoom: 1.0,
            )
          : null;
      if (controller != null) {
        addTearDown(controller.dispose);
      }
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: controller,
            showDemoNotice: false,
          ),
          locale: const Locale('en'),
        ),
      );
      final TreePanel panel = tester.widget<TreePanel>(find.byType(TreePanel));
      expect(
        panel.layout.direction,
        LayoutDirection.ltr,
        reason: 'external=$external first frame',
      );
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'switching the controller clears stale search highlight and announcement',
    (WidgetTester tester) async {
      _setSurface(tester, const Size(500, 800));
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeController first = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 1.0,
      );
      addTearDown(first.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: first,
            showDemoNotice: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-search-open')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('tree-search-field')),
        'سارة',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('tree-search-result-daughter')),
      );
      await tester.pumpAndSettle();
      final NodePosition daughter = first.layout.primaryOccurrenceOf(
        PersonId('daughter'),
      )!;
      expect(
        tester
            .widget<TreePersonCard>(_occurrenceCard(first.layout, daughter))
            .isSearchResult,
        isTrue,
      );
      expect(
        find.byKey(const ValueKey<String>('tree-search-announcement')),
        findsOneWidget,
      );

      final TreeController second = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
        initialZoom: 1.0,
      );
      addTearDown(second.dispose);
      await tester.pumpWidget(
        _wrap(
          TreeScreen(
            tree: tree,
            initialCenterId: PersonId('me'),
            controller: second,
            showDemoNotice: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final NodePosition daughterAfter = second.layout.primaryOccurrenceOf(
        PersonId('daughter'),
      )!;
      expect(
        tester
            .widget<TreePersonCard>(
              _occurrenceCard(second.layout, daughterAfter),
            )
            .isSearchResult,
        isFalse,
      );
      expect(
        find.byKey(const ValueKey<String>('tree-search-announcement')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty tree runs fitCore after the first person is added', (
    WidgetTester tester,
  ) async {
    _setSurface(tester, const Size(400, 200));
    final FamilyTree empty = testTree(
      id: 't11-empty-fit',
      people: const <Person>[],
    );
    final TreeController controller = TreeController(tree: empty);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(
        TreeScreen(tree: empty, controller: controller, showDemoNotice: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.centerId, isNull);
    final FamilyTree edited = acceptedTree(
      empty.tryAddPerson(testPerson('first', sex: PersonSex.male, name: 'أول')),
    );
    controller.editTree(edited);
    await tester.pumpAndSettle();
    expect(controller.centerId, PersonId('first'));
    expect(controller.zoom, lessThan(1.0));
    expect(_card(controller.layout, 'first'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
