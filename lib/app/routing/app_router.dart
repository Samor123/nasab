import 'package:material_ui/material_ui.dart';

import '../../application/perspective/relation_explanation.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';
import '../../features/people/view/people_screen.dart';
import '../../features/relationships/widgets/relationship_explanation_panel.dart';
import '../../features/tree/state/tree_controller.dart';
import '../../features/tree/view/tree_screen.dart';
import '../../features/trees/state/trees_controller.dart';
import '../../features/trees/view/trees_screen.dart';
import '../app_destination.dart';
import '../app_preferences.dart';
import '../settings_page.dart';

/// Maps shell destinations to their pages.
///
/// The tree section shows the active local tree with its own controller and
/// name, the people section lists and searches the active tree and opens a
/// selected identity in the tree through [onOpenPerson], the trees section
/// manages creation and switching by tree identity, and settings controls
/// appearance and language. Cross-feature navigation stays in this app layer.
class AppRouter {
  const AppRouter();

  List<AppDestination> get destinations => AppDestination.values;

  Widget buildPage({
    required AppDestination destination,
    required AppPreferencesController preferences,
    required LocalTreesController trees,
    required FamilyTree activeTree,
    required TreeController treeController,
    required ValueChanged<FamilyTreeId> onOpenTree,
    required ValueChanged<PersonId> onOpenPerson,
    Future<void> Function(
      BuildContext context,
      TreeController controller,
      PersonId? subjectId,
    )?
    onAddRelative,
    Future<void> Function(
      BuildContext context,
      TreeController controller,
      PersonId personId,
    )?
    onOpenPersonProfile,
  }) {
    return switch (destination) {
      AppDestination.tree => TreeScreen(
        key: ValueKey<String>('tree-screen-${activeTree.id.value}'),
        tree: activeTree,
        controller: treeController,
        showDemoNotice: false,
        showTreeName: true,
        explanationPanelBuilder: (
          BuildContext context,
          RelationExplanationViewData data,
        ) => RelationshipExplanationPanel(data: data),
        onAddRelative: onAddRelative == null
            ? null
            : (BuildContext context, PersonId? subjectId) =>
                  onAddRelative(context, treeController, subjectId),
        onOpenPersonProfile: onOpenPersonProfile == null
            ? null
            : (BuildContext context, PersonId personId) =>
                  onOpenPersonProfile(context, treeController, personId),
      ),
      AppDestination.people => _PeoplePage(
        controller: treeController,
        treeId: activeTree.id,
        onOpenPerson: onOpenPerson,
      ),
      AppDestination.trees => TreesScreen(
        controller: trees,
        onOpenTree: onOpenTree,
      ),
      AppDestination.settings => SettingsPage(preferences: preferences),
    };
  }
}

/// Keeps the people section in sync with the active tree's perspective,
/// collapsed-branch visibility and data edits without importing the tree
/// feature from the people feature.
class _PeoplePage extends StatelessWidget {
  const _PeoplePage({
    required this.controller,
    required this.treeId,
    required this.onOpenPerson,
  });

  final TreeController controller;
  final FamilyTreeId treeId;
  final ValueChanged<PersonId> onOpenPerson;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        return PeopleScreen(
          key: ValueKey<String>('people-screen-${treeId.value}'),
          tree: controller.tree,
          anchorId: controller.centerId,
          snapshot: controller.snapshot,
          centerId: controller.centerId,
          hiddenPersonIds: controller.visibility.hiddenPersonIds,
          onOpenPerson: onOpenPerson,
        );
      },
    );
  }
}
