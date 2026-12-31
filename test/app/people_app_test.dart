import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';

import '../support/local_tree_fixtures.dart';

Future<LocalTreesController> _pumpApp(
  WidgetTester tester,
  FamilyTree tree,
) async {
  final AppPreferencesController preferences = AppPreferencesController(
    initial: const AppPreferences(
      language: AppLanguage.arabic,
      themeMode: ThemeMode.light,
    ),
  );
  addTearDown(preferences.dispose);
  final LocalTreesController trees = LocalTreesController(
    initial: LocalTreeCatalog.fromTrees(<FamilyTree>[tree]),
  );
  addTearDown(trees.dispose);
  await tester.pumpWidget(NasabApp(preferences: preferences, trees: trees));
  await tester.pumpAndSettle();
  return trees;
}

TreeController _treeController(WidgetTester tester) {
  final TreeScreen screen = tester.widget<TreeScreen>(find.byType(TreeScreen));
  return screen.controller!;
}

Finder _outerPeopleScrollable() => find
    .descendant(
      of: find.byKey(const ValueKey<String>('page-people')),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  testWidgets(
    'B06 searches inside a collapsed branch, opens the person, and back restores zoom and branches',
    (WidgetTester tester) async {
      final FamilyTree tree = syntheticDemoTree();
      await _pumpApp(tester, tree);
      final TreeController controller = _treeController(tester);

      await tester.tap(find.byKey(const ValueKey<String>('tree-zoom-in')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-zoom-in')));
      await tester.pumpAndSettle();
      expect(controller.zoom, 1.6);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('tree-zoom-level')))
            .data,
        '١٦٠٪',
      );

      final NodePosition jewel = controller.layout.registry.primaryOccurrenceOf(
        PersonId('s2'),
      )!;
      final Finder collapse = find.byKey(
        ValueKey<String>('tree-card-collapse-${jewel.occurrenceId.value}'),
      );
      await tester.ensureVisible(collapse);
      await tester.pumpAndSettle();
      await tester.tap(collapse);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('s1'));
      expect(controller.collapsedPersonIds, contains(PersonId('s2')));
      expect(controller.visibility.isPersonVisible(PersonId('s4')), isFalse);

      await tester.tap(find.byKey(const ValueKey<String>('nav-people')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('page-people')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('person-row-s4')),
        160,
        scrollable: _outerPeopleScrollable(),
      );
      expect(
        find.byKey(const ValueKey<String>('person-collapsed-s4')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('people-search-field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('people-search-field')),
        'فهد',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('people-results-count')),
            )
            .data,
        'النتائج: ١',
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-s4')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('person-row-s1')), findsNothing);

      final Finder resultRow = find.byKey(
        const ValueKey<String>('person-row-tap-s4'),
      );
      await tester.ensureVisible(resultRow);
      await tester.pumpAndSettle();
      await tester.tap(resultRow);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
      expect(controller.centerId, PersonId('s4'));
      expect(controller.visibility.isPersonVisible(PersonId('s4')), isTrue);
      expect(controller.collapsedPersonIds, isNot(contains(PersonId('s2'))));
      expect(controller.zoom, 1.6);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور فهد',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('tree-zoom-level')))
            .data,
        '١٦٠٪',
      );

      final Finder back = find.byKey(const ValueKey<String>('tree-back'));
      await tester.ensureVisible(back);
      await tester.pumpAndSettle();
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('s1'));
      expect(controller.collapsedPersonIds, contains(PersonId('s2')));
      expect(controller.visibility.isPersonVisible(PersonId('s4')), isFalse);
      expect(controller.zoom, 1.6);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سالم',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('tree-zoom-level')))
            .data,
        '١٦٠٪',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'similar names stay separate and open the exact tapped identity',
    (WidgetTester tester) async {
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('same-names'),
        name: 'same names',
        ownerId: PersonId('p1'),
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
          Person(id: PersonId('p2'), displayName: 'أحمد', sex: PersonSex.male),
          Person(id: PersonId('p3'), displayName: 'محمد', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          ParentLink(
            parentId: PersonId('p3'),
            childId: PersonId('p2'),
            role: ParentRole.father,
            type: ParentLinkType.biological,
            status: ParentLinkStatus.confirmed,
          ),
        ],
        duplicateSuspicions: <DuplicateSuspicion>[
          DuplicateSuspicion(
            id: SuspicionId('s1'),
            firstPersonId: PersonId('p1'),
            secondPersonId: PersonId('p2'),
          ),
        ],
      );
      await _pumpApp(tester, tree);
      final TreeController controller = _treeController(tester);

      await tester.tap(find.byKey(const ValueKey<String>('nav-people')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('person-row-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-p2')),
        findsOneWidget,
      );
      expect(find.text('المعرّف: p1'), findsOneWidget);
      expect(find.text('المعرّف: p2'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('person-similar-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-similar-p2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-duplicate-p2')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-row-father-p2')),
            )
            .data,
        'الأب: محمد',
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-father-p1')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey<String>('person-row-tap-p2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);
      expect(controller.centerId, PersonId('p2'));
      expect(controller.tree.people, hasLength(3));
      expect(controller.tree.personById(PersonId('p1'))!.displayName, 'أحمد');
      expect(controller.tree.personById(PersonId('p2'))!.displayName, 'أحمد');

      await tester.tap(find.byKey(const ValueKey<String>('nav-people')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-row-relation-p3')),
            )
            .data,
        'القرابة من المركز: أبي',
      );
      expect(
        find.byKey(const ValueKey<String>('person-row-relation-p1')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'separated people stay visible and searchable in the people section',
    (WidgetTester tester) async {
      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('separated'),
        name: 'separated',
        ownerId: PersonId('p1'),
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'أحمد'),
          Person(id: PersonId('p2'), displayName: 'سارة'),
          Person(id: PersonId('p3'), displayName: 'باسل منفصل'),
          Person(id: PersonId('p4'), displayName: 'هدى منفصلة'),
        ],
        parentLinks: <ParentLink>[
          ParentLink(
            parentId: PersonId('p1'),
            childId: PersonId('p2'),
            role: ParentRole.father,
            type: ParentLinkType.biological,
            status: ParentLinkStatus.confirmed,
          ),
        ],
      );
      await _pumpApp(tester, tree);

      await tester.tap(find.byKey(const ValueKey<String>('nav-people')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('people-separated-count')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('people-separated-count')),
          matching: find.text('المنفصلون: ٢'),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('person-row-p4')),
        160,
        scrollable: _outerPeopleScrollable(),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('person-separated-p3')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-separated-p4')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('person-separated-p2')),
        findsNothing,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('people-search-field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('people-search-field')),
        'منفصلة',
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('person-row-p4')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('person-row-p1')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
