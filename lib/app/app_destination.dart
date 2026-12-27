import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Top-level sections reachable from the shell navigation bar.
///
/// Order follows the product decision in `docs/Nasab-Audit.md`: tree, people,
/// trees and settings. No empty memories tab is exposed in the first release.
enum AppDestination { tree, people, trees, settings }

extension AppDestinationPresentation on AppDestination {
  IconData get icon => switch (this) {
    AppDestination.tree => Icons.account_tree_outlined,
    AppDestination.people => Icons.people_alt_outlined,
    AppDestination.trees => Icons.park_outlined,
    AppDestination.settings => Icons.settings_outlined,
  };

  IconData get selectedIcon => switch (this) {
    AppDestination.tree => Icons.account_tree_rounded,
    AppDestination.people => Icons.people_alt_rounded,
    AppDestination.trees => Icons.park_rounded,
    AppDestination.settings => Icons.settings_rounded,
  };

  String navigationLabel(AppLocalizations localizations) => switch (this) {
    AppDestination.tree => localizations.navTree,
    AppDestination.people => localizations.navPeople,
    AppDestination.trees => localizations.navTrees,
    AppDestination.settings => localizations.navSettings,
  };

  String shellTitle(AppLocalizations localizations) => switch (this) {
    AppDestination.tree => localizations.treeShellTitle,
    AppDestination.people => localizations.peopleShellTitle,
    AppDestination.trees => localizations.treesShellTitle,
    AppDestination.settings => localizations.navSettings,
  };

  String shellBody(AppLocalizations localizations) => switch (this) {
    AppDestination.tree => localizations.treeShellBody,
    AppDestination.people => localizations.peopleShellBody,
    AppDestination.trees => localizations.treesShellBody,
    AppDestination.settings => localizations.settingsAppearanceNote,
  };
}
