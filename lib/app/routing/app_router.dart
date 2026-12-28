import 'package:material_ui/material_ui.dart';

import '../../application/perspective/relation_explanation.dart';
import '../../domain/family/family_tree.dart';
import '../../features/relationships/widgets/relationship_explanation_panel.dart';
import '../../features/tree/state/tree_controller.dart';
import '../../features/tree/view/tree_screen.dart';
import '../../features/trees/state/trees_controller.dart';
import '../../features/trees/view/trees_screen.dart';
import '../app_destination.dart';
import '../app_preferences.dart';
import '../section_placeholder.dart';
import '../settings_page.dart';

/// Maps shell destinations to their pages.
///
/// N19 connects the shell to the local tree catalog: the tree section shows
/// the active local tree with its own controller and name, and the trees
/// section manages creation and switching by tree identity. People stays a
/// placeholder until N20; the shell navigation contract is unchanged.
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
      ),
      AppDestination.trees => TreesScreen(
        controller: trees,
        onOpenTree: onOpenTree,
      ),
      AppDestination.settings => SettingsPage(preferences: preferences),
      _ => SectionPlaceholder(destination: destination),
    };
  }
}
