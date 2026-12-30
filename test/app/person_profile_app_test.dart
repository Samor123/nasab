import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/partial_date.dart';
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

Future<void> _tapKey(WidgetTester tester, String key) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterKey(WidgetTester tester, String key, String text) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'updating a repeated person refreshes every occurrence immediately and keeps center, zoom and collapsed branches',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree initial = syntheticDemoTree();
      final LocalTreesController trees = await _pumpApp(tester, initial);
      final TreeController controller = _treeController(tester);
      expect(controller.centerId, PersonId('s1'));
      final int occurrencesOfS1 = controller.layout.registry
          .occurrencesOf(PersonId('s1'))
          .length;
      expect(occurrencesOfS1, 2);
      final Map<PersonId, Person> othersBefore = <PersonId, Person>{
        for (final Person person in initial.people)
          if (person.id != PersonId('s1')) person.id: person,
      };

      await _tapKey(tester, 'tree-zoom-in');
      expect(controller.zoom, greaterThan(1.0));
      final double zoomBefore = controller.zoom;
      final NodePosition s5Occurrence = controller.layout.registry
          .primaryOccurrenceOf(PersonId('s5'))!;
      await _tapKey(
        tester,
        'tree-card-collapse-${s5Occurrence.occurrenceId.value}',
      );
      expect(controller.collapsedPersonIds, contains(PersonId('s5')));
      expect(controller.visibility.isPersonVisible(PersonId('s7')), isFalse);

      final Finder profileButton = find.byKey(
        const ValueKey<String>('tree-open-profile'),
      );
      await tester.ensureVisible(profileButton);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: profileButton, matching: find.text('ملف سالم')),
        findsOneWidget,
      );
      await tester.tap(profileButton);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('person-profile-sheet')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-profile-title')),
            )
            .data,
        'ملف سالم',
      );

      await _enterKey(tester, 'person-profile-name-field', 'سالم المحدّث');
      await _tapKey(tester, 'person-profile-birth-none');
      await _enterKey(tester, 'person-profile-birth-year-field', '١٩٤٠');
      await _tapKey(tester, 'person-profile-birth-approximate');
      await _enterKey(
        tester,
        'person-profile-birth-raw-field',
        'أوائل الأربعينيات',
      );
      await _tapKey(tester, 'person-profile-photo-set');
      await _tapKey(tester, 'person-profile-save');

      final FamilyTree updated = trees.activeTree!;
      final Person saved = updated.personById(PersonId('s1'))!;
      expect(saved.displayName, 'سالم المحدّث');
      expect(saved.sex, PersonSex.male);
      expect(
        saved.birthDate,
        PartialDate.year(
          1940,
          isApproximate: true,
          rawValue: 'أوائل الأربعينيات',
        ),
      );
      expect(saved.photoRef, 'synthetic-photo');
      expect(updated.parentLinks, initial.parentLinks);
      expect(updated.unions, initial.unions);
      expect(updated.claims, initial.claims);
      expect(updated.people, hasLength(initial.people.length));
      for (final MapEntry<PersonId, Person> entry in othersBefore.entries) {
        expect(
          updated.personById(entry.key),
          entry.value,
          reason: entry.key.value,
        );
      }

      expect(controller.centerId, PersonId('s1'));
      expect(controller.zoom, zoomBefore);
      expect(controller.collapsedPersonIds, contains(PersonId('s5')));
      expect(controller.visibility.isPersonVisible(PersonId('s7')), isFalse);
      expect(
        controller.layout.registry.occurrencesOf(PersonId('s1')),
        hasLength(occurrencesOfS1),
      );
      for (final NodePosition node in controller.layout.nodes.where(
        (NodePosition node) => node.personId == PersonId('s1'),
      )) {
        final Text name = tester.widget<Text>(
          find.byKey(
            ValueKey<String>('tree-card-name-${node.occurrenceId.value}'),
          ),
        );
        expect(name.data, 'سالم المحدّث');
        final Text lifespan = tester.widget<Text>(
          find.byKey(
            ValueKey<String>('tree-card-lifespan-${node.occurrenceId.value}'),
          ),
        );
        expect(lifespan.data, 'أوائل الأربعينيات');
      }
      expect(
        find.byKey(const ValueKey<String>('person-avatar-photo-s1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tree-panel')),
          matching: find.byKey(
            const ValueKey<String>('person-avatar-photo-s1'),
          ),
        ),
        findsNothing,
      );
      expect(find.text('جوهرة'), findsWidgets);

      await _tapKey(tester, 'person-profile-close');
      expect(
        find.byKey(const ValueKey<String>('person-profile-sheet')),
        findsNothing,
      );
      await _tapKey(tester, 'tree-accessible-list-toggle');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tree-accessible-list')),
          matching: find.byKey(
            const ValueKey<String>('person-avatar-photo-s1'),
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'profile validates reversed dates without changing the tree and never infers sex from a name',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree initial = treeFromPeople(
        id: 'unknown-sex',
        name: 'شجرة تجريبية',
        ownerId: 'p1',
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'نور'),
          Person(id: PersonId('p2'), displayName: 'سامر'),
        ],
      );
      final LocalTreesController trees = await _pumpApp(tester, initial);
      final TreeController controller = _treeController(tester);
      expect(controller.centerId, PersonId('p1'));

      await _tapKey(tester, 'tree-open-profile');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-profile-title')),
            )
            .data,
        'ملف نور',
      );
      await _enterKey(tester, 'person-profile-name-field', 'فاطمة');
      await _tapKey(tester, 'person-profile-birth-none');
      await _enterKey(tester, 'person-profile-birth-year-field', '2000');
      await _tapKey(tester, 'person-profile-death-none');
      await _enterKey(tester, 'person-profile-death-year-field', '1990');
      await _tapKey(tester, 'person-profile-save');
      expect(trees.activeTree, same(initial));
      expect(
        find.byKey(const ValueKey<String>('person-profile-problems')),
        findsOneWidget,
      );
      expect(find.textContaining('يسبق'), findsOneWidget);

      await _enterKey(tester, 'person-profile-death-year-field', '2010');
      await _tapKey(tester, 'person-profile-save');
      final Person saved = trees.activeTree!.personById(PersonId('p1'))!;
      expect(saved.displayName, 'فاطمة');
      expect(saved.sex, isNull);
      expect(saved.birthDate, PartialDate.year(2000));
      expect(saved.deathDate, PartialDate.year(2010));
      expect(
        trees.activeTree!.personById(PersonId('p2')),
        initial.personById(PersonId('p2')),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'stops without redirect when the pinned person disappears from the stored tree',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final FamilyTree initial = syntheticDemoTree();
      final LocalTreesController trees = await _pumpApp(tester, initial);
      final TreeController controller = _treeController(tester);
      expect(controller.centerId, PersonId('s1'));
      await _tapKey(tester, 'tree-open-profile');
      await _enterKey(tester, 'person-profile-name-field', 'اسم غير محفوظ');

      final FamilyTree withoutOwner = FamilyTree.fromParts(
        id: initial.id,
        name: initial.name,
        ownerId: PersonId('s2'),
        people: <Person>[initial.personById(PersonId('s2'))!],
      );
      trees.updateTree(withoutOwner);
      await tester.pumpAndSettle();

      await _tapKey(tester, 'person-profile-save');
      expect(trees.activeTree, same(withoutOwner));
      expect(
        find.text('الشخص لم يعد في الشجرة؛ توقف التعديل ولم يُعد توجيهه.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('person-profile-id')),
            )
            .data,
        'المعرّف: s1',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
