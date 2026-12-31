import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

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

TreeScreen _explainable({
  required FamilyTree tree,
  PersonId? centerId,
  TreeController? controller,
  PerspectiveResolver? resolver,
}) => TreeScreen(
  tree: tree,
  initialCenterId: centerId,
  controller: controller,
  resolver: resolver,
  explanationPanelBuilder: (
    BuildContext context,
    RelationExplanationViewData data,
  ) => RelationshipExplanationPanel(data: data),
);

Finder _explainButton() => find.byKey(const ValueKey<String>('tree-explain'));
Finder _picker() => find.byKey(const ValueKey<String>('tree-explain-targets'));
Finder _targetRow(String personId) =>
    find.byKey(ValueKey<String>('tree-explain-target-$personId'));

Future<void> _openPicker(WidgetTester tester) async {
  await tester.tap(_explainButton());
  await tester.pumpAndSettle();
  expect(_picker(), findsOneWidget);
}

Future<void> _selectTarget(WidgetTester tester, String personId) async {
  await _openPicker(tester);
  final Finder row = _targetRow(personId);
  await tester.scrollUntilVisible(
    row,
    120,
    scrollable: find.descendant(
      of: _picker(),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

FamilyTree _singlePersonTree() => testTree(
  id: 'solo-tree',
  people: <Person>[testPerson('solo', sex: PersonSex.male, name: 'وحيد')],
);

FamilyTree _emptyTree() => testTree(id: 'empty-tree', people: <Person>[]);

FamilyTree _orderTree({bool reversed = false}) {
  final List<Person> people = <Person>[
    testPerson('p0', sex: PersonSex.male, name: 'Center'),
    testPerson('p3', sex: PersonSex.male, name: 'beta'),
    testPerson('p1', sex: PersonSex.male, name: 'Alpha'),
    testPerson('p2', sex: PersonSex.male, name: ' alpha '),
    testPerson('p4', sex: PersonSex.male, name: 'ALPHA'),
    testPerson('p5', sex: PersonSex.male, name: 'Gamma'),
  ];
  return testTree(
    id: reversed ? 'order-reversed' : 'order-forward',
    people: reversed ? people.reversed.toList() : people,
  );
}

List<String> _visibleTargetOrder(WidgetTester tester) {
  final List<(String, double)> rows = <(String, double)>[];
  for (final Element element
      in find
          .byWidgetPredicate(
            (Widget widget) =>
                widget is Semantics &&
                widget.key is ValueKey<String> &&
                (widget.key! as ValueKey<String>).value.startsWith(
                  'tree-explain-target-',
                ),
          )
          .evaluate()) {
    final ValueKey<String> key = element.widget.key! as ValueKey<String>;
    final String id = key.value.substring('tree-explain-target-'.length);
    rows.add((id, tester.getTopLeft(find.byKey(key)).dy));
  }
  rows.sort(((String, double) a, (String, double) b) => a.$2.compareTo(b.$2));
  return <String>[for (final (String id, double _) in rows) id];
}

void main() {
  late FamilyTree base;

  setUpAll(() {
    base = domainTreeFromFixture(QaFamilyDataset.load().treeById('base')!);
  });

  testWidgets(
    'pinned tree-explain button is visible at 320x640 200% and opens the picker without covering close',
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
        for (final Locale locale in const <Locale>[
          Locale('ar'),
          Locale('en'),
        ]) {
          await tester.pumpWidget(
            _wrap(
              _explainable(tree: base, centerId: PersonId('p7')),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final AppLocalizations l10n = AppLocalizations.of(
            tester.element(find.byType(TreeScreen)),
          );

          expect(_explainButton(), findsOneWidget);
          expect(
            find.descendant(
              of: _explainButton(),
              matching: find.byIcon(Icons.hub_outlined),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: _explainButton(),
              matching: find.byIcon(Icons.help_outline_rounded),
            ),
            findsNothing,
          );
          final Size buttonSize = tester.getSize(_explainButton());
          expect(buttonSize.width, greaterThanOrEqualTo(48));
          expect(buttonSize.height, greaterThanOrEqualTo(48));
          final Rect buttonRect = tester.getRect(_explainButton());
          expect(buttonRect.left, greaterThanOrEqualTo(0));
          expect(buttonRect.top, greaterThanOrEqualTo(0));
          expect(buttonRect.right, lessThanOrEqualTo(320));
          expect(buttonRect.bottom, lessThanOrEqualTo(640));
          expect(
            find.descendant(
              of: find.byKey(const ValueKey<String>('tree-horizontal-scroll')),
              matching: _explainButton(),
            ),
            findsNothing,
          );
          final Tooltip tooltip = tester.widget<Tooltip>(
            find
                .ancestor(of: _explainButton(), matching: find.byType(Tooltip))
                .first,
          );
          expect(tooltip.message, l10n.relationExplanationButton);
          final Semantics semantics = tester.widget<Semantics>(
            find
                .ancestor(
                  of: _explainButton(),
                  matching: find.byType(Semantics),
                )
                .first,
          );
          expect(semantics.properties.button, isTrue);
          expect(semantics.properties.enabled, isTrue);
          expect(semantics.properties.label, l10n.relationExplanationButton);
          expect(
            find.byKey(
              ValueKey<String>(
                'tree-card-explain-${TreeLayout.compute(base).registry.primaryOccurrenceOf(PersonId('p7'))!.occurrenceId.value}',
              ),
            ),
            findsNothing,
          );
          expect(find.byIcon(Icons.help_outline_rounded), findsNothing);

          await _openPicker(tester);
          expect(tester.takeException(), isNull);
          expect(tester.widget(_picker()), isA<AppSheetSurface>());
          expect(
            find.descendant(
              of: _picker(),
              matching: find.byType(AppBackground),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(of: _picker(), matching: find.byType(AppCard)),
            findsWidgets,
          );
          expect(
            find.text(
              locale.languageCode == 'ar'
                  ? 'اختر شخصًا لشرح القرابة'
                  : 'Choose a person to explain',
            ),
            findsOneWidget,
          );
          final Finder row = _targetRow('p4');
          expect(row, findsOneWidget);
          expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.tap(row);
          await tester.pumpAndSettle();
          expect(_picker(), findsNothing);
          expect(
            find.byKey(const ValueKey<String>('relation-explanation-panel')),
            findsOneWidget,
          );
          final Rect closeRect = tester.getRect(
            find.byKey(const ValueKey<String>('relation-explanation-close')),
          );
          final Rect toolbarRect = tester.getRect(
            find.byKey(const ValueKey<String>('tree-toolbar')),
          );
          expect(closeRect.overlaps(toolbarRect), isFalse);
          expect(closeRect.top, greaterThanOrEqualTo(0));
          expect(closeRect.bottom, lessThanOrEqualTo(640));
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'tree-explain is absent without builder and disabled when unusable',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(TreeScreen(tree: base, initialCenterId: PersonId('p7'))),
      );
      await tester.pumpAndSettle();
      expect(_explainButton(), findsNothing);

      // Only center (no non-center person) -> disabled.
      final TreeController solo = TreeController(
        tree: _singlePersonTree(),
        initialCenterId: PersonId('solo'),
      );
      addTearDown(solo.dispose);
      await tester.pumpWidget(
        _wrap(_explainable(tree: solo.tree, controller: solo)),
      );
      await tester.pumpAndSettle();
      expect(_explainButton(), findsOneWidget);
      expect(tester.widget<IconButton>(_explainButton()).onPressed, isNull);
      expect(
        tester
            .widget<Semantics>(
              find
                  .ancestor(
                    of: _explainButton(),
                    matching: find.byType(Semantics),
                  )
                  .first,
            )
            .properties
            .enabled,
        isFalse,
      );
      await tester.tap(_explainButton(), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_picker(), findsNothing);

      // Empty tree (no snapshot) -> disabled.
      final TreeController empty = TreeController(tree: _emptyTree());
      addTearDown(empty.dispose);
      await tester.pumpWidget(
        _wrap(_explainable(tree: empty.tree, controller: empty)),
      );
      await tester.pumpAndSettle();
      expect(_explainButton(), findsOneWidget);
      expect(tester.widget<IconButton>(_explainButton()).onPressed, isNull);

      // Pending perspective -> disabled.
      final List<Completer<PerspectiveSnapshot>> pending =
          <Completer<PerspectiveSnapshot>>[];
      FutureOr<PerspectiveSnapshot> resolver(
        FamilyTree tree,
        PerspectiveRequest request,
      ) {
        if (request.requestSequence == 1) {
          return const PerspectiveComputer().compute(tree, request);
        }
        final Completer<PerspectiveSnapshot> completer =
            Completer<PerspectiveSnapshot>();
        pending.add(completer);
        return completer.future;
      }

      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p7'),
        resolver: resolver,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(_explainable(tree: base, controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(_explainButton()).onPressed, isNotNull);
      controller.selectCenter(PersonId('p5'));
      await tester.pump();
      expect(tester.widget<IconButton>(_explainButton()).onPressed, isNull);
      expect(
        tester
            .widget<Semantics>(
              find
                  .ancestor(
                    of: _explainButton(),
                    matching: find.byType(Semantics),
                  )
                  .first,
            )
            .properties
            .enabled,
        isFalse,
      );
      await tester.tap(_explainButton(), warnIfMissed: false);
      await tester.pump();
      expect(_picker(), findsNothing);
      pending.single.complete(
        const PerspectiveComputer().compute(
          base,
          PerspectiveRequest(
            treeId: base.id,
            restoreGeneration: 0,
            dataRevision: 0,
            centerId: PersonId('p5'),
            requestSequence: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'picker lists each non-center person once in deterministic normalized order',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree multi = multiMarriageTree();
      final TreeController controller = TreeController(
        tree: multi,
        initialCenterId: PersonId('g1'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(_explainable(tree: multi, controller: controller)),
      );
      await tester.pumpAndSettle();
      await _openPicker(tester);
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(TreeScreen)),
      );
      expect(
        find.descendant(of: _picker(), matching: find.byType(ListTile)),
        findsNWidgets(multi.people.length - 1),
      );
      for (final Person person in multi.people) {
        if (person.id == PersonId('g1')) {
          expect(_targetRow(person.id.value), findsNothing);
        } else {
          expect(
            _targetRow(person.id.value),
            findsOneWidget,
            reason: person.id.value,
          );
        }
      }
      final Semantics fahdRow = tester.widget<Semantics>(_targetRow('f1'));
      expect(fahdRow.properties.label, contains('فهد'));
      expect(
        fahdRow.properties.label,
        contains(l10n.relationExplanationButtonFor('فهد')),
      );
      expect(tester.getSize(_targetRow('f1')).height, greaterThanOrEqualTo(48));

      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(_picker(), findsNothing);

      await tester.pumpWidget(
        _wrap(
          _explainable(tree: _orderTree(), centerId: PersonId('p0')),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await _openPicker(tester);
      expect(find.text('Choose a person to explain'), findsOneWidget);
      final List<String> forward = _visibleTargetOrder(tester);
      expect(forward, <String>['p1', 'p2', 'p4', 'p3', 'p5']);

      await tester.pumpWidget(
        _wrap(
          _explainable(
            tree: _orderTree(reversed: true),
            centerId: PersonId('p0'),
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await _openPicker(tester);
      expect(_visibleTargetOrder(tester), forward);
    },
  );

  testWidgets(
    'choosing Khalid from Omar opens the explanation and changes nothing else',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeLayout layout = TreeLayout.compute(base);
      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p7'),
      );
      addTearDown(controller.dispose);
      final TreeLayout layoutBefore = controller.layout;
      await tester.pumpWidget(
        _wrap(_explainable(tree: base, controller: controller)),
      );
      await tester.pumpAndSettle();
      final Map<String, Offset> positionsBefore = <String, Offset>{
        for (final NodePosition node in layout.nodes)
          node.occurrenceId.value: tester.getTopLeft(
            find.byKey(
              ValueKey<String>('tree-card-${node.occurrenceId.value}'),
            ),
          ),
      };

      await _selectTarget(tester, 'p4');
      expect(_picker(), findsNothing);
      expect(controller.centerId, PersonId('p7'));
      expect(controller.requestSequence, 1);
      expect(identical(controller.layout, layoutBefore), isTrue);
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
      final Map<String, Offset> positionsAfter = <String, Offset>{
        for (final NodePosition node in layout.nodes)
          node.occurrenceId.value: tester.getTopLeft(
            find.byKey(
              ValueKey<String>('tree-card-${node.occurrenceId.value}'),
            ),
          ),
      };
      expect(positionsAfter, positionsBefore);

      // Selecting the second path works while keeping the center.
      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-path-1')),
      );
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('p7'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancelling the picker and changing center or tree close it without stale explanation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p7'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(_explainable(tree: base, controller: controller)),
      );
      await tester.pumpAndSettle();

      await _openPicker(tester);
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(_picker(), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p7'));

      await _openPicker(tester);
      controller.selectCenter(PersonId('p5'));
      await tester.pumpAndSettle();
      expect(_picker(), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p5'));

      await _openPicker(tester);
      controller.replaceTree(multiMarriageTree());
      await tester.pumpAndSettle();
      expect(_picker(), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('c1'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'stale pending perspective closes the picker and never opens an old explanation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final List<Completer<PerspectiveSnapshot>> pending =
          <Completer<PerspectiveSnapshot>>[];
      FutureOr<PerspectiveSnapshot> resolver(
        FamilyTree tree,
        PerspectiveRequest request,
      ) {
        if (request.requestSequence == 1) {
          return const PerspectiveComputer().compute(tree, request);
        }
        final Completer<PerspectiveSnapshot> completer =
            Completer<PerspectiveSnapshot>();
        pending.add(completer);
        return completer.future;
      }

      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p7'),
        resolver: resolver,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(_explainable(tree: base, controller: controller)),
      );
      await tester.pumpAndSettle();
      await _openPicker(tester);
      controller.selectCenter(PersonId('p5'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(_picker(), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.isPending, isTrue);

      pending.single.complete(
        const PerspectiveComputer().compute(
          base,
          PerspectiveRequest(
            treeId: base.id,
            restoreGeneration: 0,
            dataRevision: 0,
            centerId: PersonId('p5'),
            requestSequence: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('p5'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('picker and tree-explain work with the accessible list view', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final TreeController controller = TreeController(
      tree: base,
      initialCenterId: PersonId('p7'),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(_explainable(tree: base, controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('tree-accessible-list-toggle')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('tree-accessible-list')),
      findsOneWidget,
    );
    expect(_explainButton(), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('tree-accessible-explain-p4')),
      findsOneWidget,
    );

    await _selectTarget(tester, 'p4');
    expect(controller.centerId, PersonId('p7'));
    expect(
      find.byKey(const ValueKey<String>('relation-explanation-panel')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('relation-explanation-close')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('tree-accessible-explain-p4')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('relation-explanation-panel')),
      findsOneWidget,
    );
    expect(controller.centerId, PersonId('p7'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('explanation panel still closes before back on a narrow screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final TreeController controller = TreeController(
      tree: base,
      initialCenterId: PersonId('p7'),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(_explainable(tree: base, controller: controller)),
    );
    await tester.pumpAndSettle();
    await _selectTarget(tester, 'p4');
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
  });
}
