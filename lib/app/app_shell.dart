import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'app_destination.dart';
import 'app_preferences.dart';
import 'routing/app_router.dart';

/// Application frame with the branded top bar and the four-section navigation.
///
/// The selected destination is view state owned by the shell. Feature state
/// stays in each section and is preserved by the [IndexedStack].
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.preferences,
    this.router = const AppRouter(),
  });

  final AppPreferencesController preferences;
  final AppRouter router;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppDestination _destination = AppDestination.tree;

  void _selectDestination(int index) {
    final AppDestination next = widget.router.destinations[index];
    if (next == _destination) {
      return;
    }
    setState(() {
      _destination = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final List<AppDestination> destinations = widget.router.destinations;
    final int selectedIndex = destinations.indexOf(_destination);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          localizations.appTitle,
          key: const ValueKey<String>('app-bar-title'),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: selectedIndex,
          children: <Widget>[
            for (final AppDestination destination in destinations)
              widget.router.buildPage(
                destination: destination,
                preferences: widget.preferences,
              ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        key: const ValueKey<String>('app-navigation'),
        selectedIndex: selectedIndex,
        onDestinationSelected: _selectDestination,
        destinations: <NavigationDestination>[
          for (final AppDestination destination in destinations)
            NavigationDestination(
              key: ValueKey<String>('nav-${destination.name}'),
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: destination.navigationLabel(localizations),
            ),
        ],
      ),
    );
  }
}
