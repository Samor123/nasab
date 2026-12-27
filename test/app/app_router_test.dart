import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_destination.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/routing/app_router.dart';
import 'package:nasab/app/section_placeholder.dart';
import 'package:nasab/app/settings_page.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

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

  test(
    'router builds the vertical tree view, remaining placeholders and settings',
    () {
      const AppRouter router = AppRouter();
      final AppPreferencesController preferences = AppPreferencesController();
      addTearDown(preferences.dispose);

      final Widget treePage = router.buildPage(
        destination: AppDestination.tree,
        preferences: preferences,
      );
      expect(treePage, isA<TreeScreen>());
      final TreeScreen treeScreen = treePage as TreeScreen;
      expect(treeScreen.explanationPanelBuilder, isNotNull);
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

      for (final AppDestination destination in <AppDestination>[
        AppDestination.people,
        AppDestination.trees,
      ]) {
        final Widget page = router.buildPage(
          destination: destination,
          preferences: preferences,
        );
        expect(page, isA<SectionPlaceholder>());
        expect((page as SectionPlaceholder).destination, destination);
      }

      final Widget settings = router.buildPage(
        destination: AppDestination.settings,
        preferences: preferences,
      );
      expect(settings, isA<SettingsPage>());
      expect((settings as SettingsPage).preferences, same(preferences));
    },
  );
}
