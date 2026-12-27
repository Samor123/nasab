import 'package:material_ui/material_ui.dart';

import '../app_destination.dart';
import '../app_preferences.dart';
import '../section_placeholder.dart';
import '../settings_page.dart';

/// Maps shell destinations to their pages.
///
/// N14 supplies placeholders for the tree, people and trees sections and the
/// working language/appearance page. Later items replace each placeholder
/// without changing the shell navigation contract.
class AppRouter {
  const AppRouter();

  List<AppDestination> get destinations => AppDestination.values;

  Widget buildPage({
    required AppDestination destination,
    required AppPreferencesController preferences,
  }) {
    return switch (destination) {
      AppDestination.settings => SettingsPage(preferences: preferences),
      _ => SectionPlaceholder(destination: destination),
    };
  }
}
