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
    Future<void> Function(BuildContext context, TreeController controller)?
    onBackupTree,
    Future<void> Function(BuildContext context, TreeController controller)?
    onRestoreTree,
    Future<void> Function(BuildContext context, TreeController controller)?
    onExportTree,
    Future<void> Function(BuildContext context, TreeController controller)?
    onDeleteTree,
    bool paintBackground = true,
  }) {
    return switch (destination) {
      AppDestination.tree => TreeScreen(
        key: ValueKey<String>('tree-screen-${activeTree.id.value}'),
        tree: activeTree,
        controller: treeController,
        paintBackground: paintBackground,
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
        onBackupTree: onBackupTree == null
            ? null
            : (BuildContext context) => onBackupTree(context, treeController),
        onRestoreTree: onRestoreTree == null
            ? null
            : (BuildContext context) => onRestoreTree(context, treeController),
        onExportTree: onExportTree == null
            ? null
            : (BuildContext context) => onExportTree(context, treeController),
        onDeleteTree: onDeleteTree == null
            ? null
            : (BuildContext context) => onDeleteTree(context, treeController),
      ),
      AppDestination.people => _PeoplePage(
        controller: treeController,
        treeId: activeTree.id,
        paintBackground: paintBackground,
        onOpenPerson: onOpenPerson,
      ),
      AppDestination.trees => TreesScreen(
        controller: trees,
        onOpenTree: onOpenTree,
        paintBackground: paintBackground,
      ),
      AppDestination.settings => SettingsPage(
        preferences: preferences,
        paintBackground: paintBackground,
      ),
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
    this.paintBackground = true,
  });

  final TreeController controller;
  final FamilyTreeId treeId;
  final ValueChanged<PersonId> onOpenPerson;
  final bool paintBackground;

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
          paintBackground: paintBackground,
        );
      },
    );
  }
}
