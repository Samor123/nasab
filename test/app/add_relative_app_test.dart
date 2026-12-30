import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';

import '../support/kinship_builders.dart';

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

Future<void> _tapKey(WidgetTester tester, String key) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _selectKind(WidgetTester tester, AddRelativeKind kind) async {
  const Map<AddRelativeKind, String> direct = <AddRelativeKind, String>{
    AddRelativeKind.father: 'add-direct-kind-father',
    AddRelativeKind.mother: 'add-direct-kind-mother',
    AddRelativeKind.son: 'add-direct-kind-son',
    AddRelativeKind.daughter: 'add-direct-kind-daughter',
    AddRelativeKind.fullBrother: 'add-direct-kind-brother',
    AddRelativeKind.fullSister: 'add-direct-kind-sister',
  };
  final String? directKey = direct[kind];
  if (directKey != null) {
    await _tapKey(tester, directKey);
    return;
  }
  await _tapKey(tester, 'add-relation-other');
  await _tapKey(tester, 'add-relative-kind-${kind.name}');
}

Future<void> _enterName(WidgetTester tester, String name) async {
  final Finder field = find.byKey(
    const ValueKey<String>('add-relative-name-field'),
  );
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, name);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'U01 picks the second Ahmad, shows identity and cue, and saves only for him',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'unknown',
        people: <Person>[
          testPerson('p1', sex: null, name: 'نور'),
          testPerson('p2', sex: PersonSex.male, name: 'سامر'),
          testPerson('p3', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p4', sex: PersonSex.male, name: 'أحمد'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('p3', 'p1'),
          fatherLink('p3', 'p2'),
        ],
      );
      final LocalTreesController trees = await _pumpApp(tester, tree);
      final TreeController controller = _treeController(tester);

      await tester.tap(find.byKey(const ValueKey<String>('nav-people')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('person-row-tap-p4')),
        160,
        scrollable: _outerPeopleScrollable(),
      );
      await tester.pumpAndSettle();
      await _tapKey(tester, 'person-row-tap-p4');
      expect(controller.centerId, PersonId('p4'));
      expect(find.byKey(const ValueKey<String>('page-tree')), findsOneWidget);

      await _tapKey(tester, 'tree-add-relative');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-relative-subject-id')),
            )
            .data,
        'المعرّف: p4',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('add-relative-subject-similar'),
              ),
            )
            .data,
        contains('p3'),
      );

      await _selectKind(tester, AddRelativeKind.daughter);
      await _enterName(tester, 'هدى');
      await _tapKey(tester, 'add-relative-save');

      final FamilyTree updated = trees.activeTree!;
      expect(updated.people, hasLength(5));
      expect(
        updated.parentLinksOfChild(PersonId('p5')).map((link) => link.parentId),
        <PersonId>[PersonId('p4')],
      );
      expect(
        updated.parentLinksOfChild(PersonId('p1')).map((link) => link.parentId),
        <PersonId>[PersonId('p3')],
      );
      expect(
        updated.parentLinksOfChild(PersonId('p2')).map((link) => link.parentId),
        <PersonId>[PersonId('p3')],
      );
      expect(updated.parentLinksOfChild(PersonId('p4')), isEmpty);
      expect(controller.centerId, PersonId('p4'));
      expect(
        find.byKey(const ValueKey<String>('add-relative-saved')),
        findsOneWidget,
      );

      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور أحمد',
      );
      expect(controller.centerId, PersonId('p4'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'B05 adds three children to the father, keeps him centered and matches each mother',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'b05',
        ownerId: PersonId('f'),
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'جوهرة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
        ],
      );
      final LocalTreesController trees = await _pumpApp(tester, tree);
      final TreeController controller = _treeController(tester);
      expect(controller.centerId, PersonId('f'));

      await _tapKey(tester, 'tree-add-relative');
      await _selectKind(tester, AddRelativeKind.son);

      Future<void> addChild(String name, String? motherId) async {
        await _enterName(tester, name);
        if (motherId == null) {
          await _tapKey(tester, 'add-other-parent-unknown');
        } else {
          await _tapKey(tester, 'add-other-parent-existing');
          await _tapKey(tester, 'existing-picker-option-$motherId');
        }
        await _tapKey(tester, 'add-relative-save');
      }

      await addChild('فهد', 'm1');
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsOneWidget,
      );
      await addChild('لولوة', 'm2');
      await addChild('بدر', null);

      final FamilyTree updated = trees.activeTree!;
      expect(updated.people, hasLength(6));
      expect(updated.unions, isEmpty);
      expect(controller.centerId, PersonId('f'));

      List<(String, ParentRole)> links(String childId) => updated
          .parentLinksOfChild(PersonId(childId))
          .map((link) => (link.parentId.value, link.role))
          .toList(growable: false);
      expect(links('p1').toSet(), <(String, ParentRole)>{
        ('f', ParentRole.father),
        ('m1', ParentRole.mother),
      });
      expect(links('p2').toSet(), <(String, ParentRole)>{
        ('f', ParentRole.father),
        ('m2', ParentRole.mother),
      });
      expect(links('p3'), <(String, ParentRole)>[('f', ParentRole.father)]);
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );

      await _tapKey(tester, 'add-relative-close');
      expect(controller.centerId, PersonId('f'));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سالم',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'B04 adds a maternal uncle then mother and confirms siblinghood with one uncle relation',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'b04',
        ownerId: PersonId('p1'),
        people: <Person>[testPerson('p1', sex: PersonSex.male, name: 'أحمد')],
      );
      final LocalTreesController trees = await _pumpApp(tester, tree);
      final TreeController controller = _treeController(tester);

      await _tapKey(tester, 'tree-add-relative');
      await _selectKind(tester, AddRelativeKind.maternalUncle);
      await _enterName(tester, 'سعيد');
      await _tapKey(tester, 'add-relative-save');
      expect(trees.activeTree!.people, hasLength(2));
      expect(trees.activeTree!.parentLinks, isEmpty);

      await _selectKind(tester, AddRelativeKind.mother);
      await _enterName(tester, 'فاطمة');
      await _tapKey(tester, 'add-relative-save');
      expect(trees.activeTree!.people, hasLength(3));
      expect(trees.activeTree!.parentLinks, hasLength(1));
      expect(
        find.byKey(const ValueKey<String>('add-sibling-suggestion-p2')),
        findsOneWidget,
      );

      await _tapKey(tester, 'add-sibling-confirm-p2');
      final FamilyTree updated = trees.activeTree!;
      expect(updated.people, hasLength(3));
      expect(updated.claims, hasLength(2));
      expect(updated.claims.last.relation, ClaimRelation.brotherUnspecified);
      expect(
        find.byKey(const ValueKey<String>('add-sibling-suggestion-p2')),
        findsNothing,
      );
      final KinshipResolution resolution = KinshipEngine(updated)
          .resolve(centerId: PersonId('p1'), targetId: PersonId('p2'));
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primaryCode, RelationCode.maternalUncle);
      expect(controller.centerId, PersonId('p1'));

      await _tapKey(tester, 'add-relative-close');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور أحمد',
      );
      expect(controller.centerId, PersonId('p1'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'F10 saves a wife, adds a son via shortcut, suggests the same mother for a daughter, and never attributes an unselected child',
    (WidgetTester tester) async {
      final FamilyTree tree = testTree(
        id: 'f10-app',
        ownerId: PersonId('f'),
        people: <Person>[testPerson('f', sex: PersonSex.male, name: 'سالم')],
      );
      final LocalTreesController trees = await _pumpApp(tester, tree);
      final TreeController controller = _treeController(tester);
      expect(controller.centerId, PersonId('f'));

      await _tapKey(tester, 'tree-add-relative');
      await _selectKind(tester, AddRelativeKind.wife);
      await _enterName(tester, 'نورة');
      await _tapKey(tester, 'add-relative-save');
      expect(trees.activeTree!.people, hasLength(2));
      expect(trees.activeTree!.unions, hasLength(1));
      expect(trees.activeTree!.people.last.id, PersonId('p1'));
      expect(
        find.byKey(const ValueKey<String>('add-spouse-shortcut-son-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-spouse-shortcut-daughter-p1')),
        findsOneWidget,
      );

      // Shortcut starts the son flow with the saved wife visibly selected.
      await _tapKey(tester, 'add-spouse-shortcut-son-p1');
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-direct-kind-son')),
            )
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-other-parent-title')),
            )
            .data,
        'الأم',
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-partner-p1')),
            )
            .selected,
        isTrue,
      );
      await _enterName(tester, 'فهد');
      await _tapKey(tester, 'add-relative-save');
      expect(trees.activeTree!.people, hasLength(3));
      expect(
        trees.activeTree!
            .parentLinksOfChild(PersonId('p2'))
            .map((link) => (link.parentId.value, link.role))
            .toSet(),
        <(String, ParentRole)>{
          ('f', ParentRole.father),
          ('p1', ParentRole.mother),
        },
      );
      expect(trees.activeTree!.unions, hasLength(1));
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-use-p1')),
        findsOneWidget,
      );

      // Staying within child relations keeps the suggestion; explicit use
      // selects the same mother for the daughter.
      await _tapKey(tester, 'add-direct-kind-daughter');
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-same-other-parent-use-p1');
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsNothing,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-partner-p1')),
            )
            .selected,
        isTrue,
      );
      await _enterName(tester, 'لولوة');
      await _tapKey(tester, 'add-relative-save');
      expect(trees.activeTree!.people, hasLength(4));
      expect(
        trees.activeTree!
            .parentLinksOfChild(PersonId('p3'))
            .map((link) => (link.parentId.value, link.role))
            .toSet(),
        <(String, ParentRole)>{
          ('f', ParentRole.father),
          ('p1', ParentRole.mother),
        },
      );
      expect(trees.activeTree!.unions, hasLength(1));

      // Typing the next child without touching the suggestion must not
      // attribute any mother to that child.
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsOneWidget,
      );
      await _enterName(tester, 'بدر');
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey<String>('add-other-parent-unknown')),
            )
            .selected,
        isTrue,
      );
      await _tapKey(tester, 'add-relative-save');
      final FamilyTree updated = trees.activeTree!;
      expect(updated.people, hasLength(5));
      expect(updated.unions, hasLength(1));
      expect(updated.unions.single.involves(PersonId('f')), isTrue);
      expect(updated.unions.single.involves(PersonId('p1')), isTrue);
      expect(
        updated
            .parentLinksOfChild(PersonId('p4'))
            .map((link) => (link.parentId.value, link.role)),
        <(String, ParentRole)>[('f', ParentRole.father)],
      );
      // No child ended up with a mother that was not explicitly selected.
      for (final String childId in const <String>['p2', 'p3']) {
        expect(
          updated
              .parentLinksOfChild(PersonId(childId))
              .where((link) => link.parentId == PersonId('p1')),
          hasLength(1),
        );
      }
      expect(updated.parentLinksOfChild(PersonId('p4')), hasLength(1));
      expect(
        find.byKey(const ValueKey<String>('add-same-other-parent-suggestion')),
        findsNothing,
      );

      await _tapKey(tester, 'add-relative-close');
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      expect(controller.centerId, PersonId('f'));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سالم',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'creates the first person on an empty local tree from the add button',
    (WidgetTester tester) async {
      final AppPreferencesController preferences = AppPreferencesController(
        initial: const AppPreferences(
          language: AppLanguage.arabic,
          themeMode: ThemeMode.light,
        ),
      );
      addTearDown(preferences.dispose);
      final LocalTreesController trees = LocalTreesController();
      addTearDown(trees.dispose);
      await tester.pumpWidget(NasabApp(preferences: preferences, trees: trees));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('start-tree-name-field')),
        'عائلة الاختبار',
      );
      await tester.tap(find.byKey(const ValueKey<String>('start-create-tree')));
      await tester.pumpAndSettle();

      expect(find.text('أضف أول شخص'), findsOneWidget);
      await _tapKey(tester, 'tree-add-relative');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('add-relative-title')),
            )
            .data,
        'أضف أول شخص',
      );
      await _enterName(tester, 'سالم');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('add-relative-save')),
            )
            .onPressed,
        isNull,
      );
      expect(
        find.byKey(const ValueKey<String>('add-person-footer-hint')),
        findsOneWidget,
      );
      await _tapKey(tester, 'add-person-sex-unknown');
      await _tapKey(tester, 'add-relative-save');

      final FamilyTree updated = trees.activeTree!;
      expect(updated.people, hasLength(1));
      expect(updated.people.single.displayName, 'سالم');
      expect(updated.people.single.sex, isNull);
      expect(
        find.byKey(const ValueKey<String>('add-relative-sheet')),
        findsNothing,
      );
      final TreeController controller = _treeController(tester);
      expect(controller.centerId, PersonId('p1'));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور سالم',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
