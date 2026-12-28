import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_destination.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/routing/app_router.dart';
import 'package:nasab/app/settings_page.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/people/view/people_screen.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';
import 'package:nasab/features/trees/view/trees_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../support/local_tree_fixtures.dart';

void main() {
  test('shell destinations follow the four-section order decision', () {
    const AppRouter router = AppRouter();

    expect(router.destinations, const <AppDestination>[
      AppDestination.tree,
      AppDestination.people,
      AppDestination.trees,
      AppDestination.settings,
    ]);
    expect(router.destinations, isNot(contains('memories')));
  });

  test(
    'destination labels and shell copy are localized in Arabic and English',
    () {
      final AppLocalizations arabic = lookupAppLocalizations(
        const Locale('ar'),
      );
      final AppLocalizations english = lookupAppLocalizations(
        const Locale('en'),
      );

      for (final AppLocalizations localizations in <AppLocalizations>[
        arabic,
        english,
      ]) {
        for (final AppDestination destination in AppDestination.values) {
          expect(destination.navigationLabel(localizations).trim(), isNotEmpty);
          expect(destination.shellTitle(localizations).trim(), isNotEmpty);
          expect(destination.shellBody(localizations).trim(), isNotEmpty);
          expect(destination.icon, isNotNull);
          expect(destination.selectedIcon, isNotNull);
          expect(destination.icon, isNot(destination.selectedIcon));
        }
      }
      expect(AppDestination.tree.navigationLabel(arabic), 'الشجرة');
      expect(AppDestination.tree.navigationLabel(english), 'Tree');
      expect(AppDestination.trees.navigationLabel(english), 'My trees');
      expect(AppDestination.settings.navigationLabel(english), 'Settings');
    },
  );

  testWidgets(
    'router builds the active local tree, people, trees management and settings',
    (WidgetTester tester) async {
      const AppRouter router = AppRouter();
      final AppPreferencesController preferences = AppPreferencesController();
      addTearDown(preferences.dispose);
      final FamilyTree sample = syntheticDemoTree();
      final LocalTreesController trees = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[sample]),
      );
      addTearDown(trees.dispose);
      final TreeController treeController = TreeController(tree: sample);
      addTearDown(treeController.dispose);
      final List<FamilyTreeId> opened = <FamilyTreeId>[];
      final List<PersonId> openedPeople = <PersonId>[];

      Widget buildPage(AppDestination destination) => router.buildPage(
        destination: destination,
        preferences: preferences,
        trees: trees,
        activeTree: sample,
        treeController: treeController,
        onOpenTree: opened.add,
        onOpenPerson: openedPeople.add,
        onAddRelative: (
          BuildContext context,
          TreeController controller,
          PersonId? subjectId,
        ) async {},
        onOpenPersonProfile: (
          BuildContext context,
          TreeController controller,
          PersonId personId,
        ) async {},
      );

      final Widget treePage = buildPage(AppDestination.tree);
      expect(treePage, isA<TreeScreen>());
      final TreeScreen treeScreen = treePage as TreeScreen;
      expect(treeScreen.explanationPanelBuilder, isNotNull);
      expect(treeScreen.onAddRelative, isNotNull);
      expect(treeScreen.onOpenPersonProfile, isNotNull);
      expect(treeScreen.controller, same(treeController));
      expect(treeScreen.showDemoNotice, isFalse);
      expect(treeScreen.showTreeName, isTrue);
      expect(treeScreen.tree.ownerId, PersonId('s1'));
      expect(treeScreen.tree.people, hasLength(8));
      final TreeLayout layout = TreeLayout.compute(treeScreen.tree);
      expect(layout.nodes, hasLength(9));
      expect(layout.registry.distinctPersonCount, 8);
      expect(layout.registry.repeatedPersonIds, hasLength(1));
      expect(layout.parentChildEdges, hasLength(8));
      expect(layout.unionEdges, hasLength(3));
      for (int first = 0; first < layout.nodes.length; first++) {
        for (int second = first + 1; second < layout.nodes.length; second++) {
          expect(
            layout.nodes[first].bounds.overlaps(layout.nodes[second].bounds),
            isFalse,
          );
        }
      }

      final Widget treesPage = buildPage(AppDestination.trees);
      expect(treesPage, isA<TreesScreen>());
      final TreesScreen treesScreen = treesPage as TreesScreen;
      expect(treesScreen.controller, same(trees));
      expect(treesScreen.onOpenTree, isNotNull);
      treesScreen.onOpenTree!(sample.id);
      expect(opened, <FamilyTreeId>[sample.id]);

      final Widget peoplePage = buildPage(AppDestination.people);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: peoplePage),
        ),
      );
      await tester.pumpAndSettle();
      final PeopleScreen peopleScreen = tester.widget<PeopleScreen>(
        find.byType(PeopleScreen),
      );
      expect(peopleScreen.tree, same(sample));
      expect(peopleScreen.onOpenPerson, isNotNull);
      peopleScreen.onOpenPerson!(PersonId('s4'));
      expect(openedPeople, <PersonId>[PersonId('s4')]);

      final Widget settings = buildPage(AppDestination.settings);
      expect(settings, isA<SettingsPage>());
      expect((settings as SettingsPage).preferences, same(preferences));
    },
  );
}
