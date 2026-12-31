import 'package:material_ui/material_ui.dart';

import '../domain/ports/family_repository.dart';
import '../features/trees/state/trees_controller.dart';
import '../features/trees/view/start_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/design/app_design.dart';
import 'app_preferences.dart';
import 'app_shell.dart';
import 'restore_flow.dart';
import 'theme/app_theme.dart';

/// Root widget wiring localization, light/dark themes and the app shell.
///
/// When [preferences] or [trees] are omitted the widget owns their controllers
/// and disposes them. Tests may inject controllers and dispose them
/// themselves. With no local tree the app shows the start screen; creating one
/// by name swaps in the shell on the tree section.
class NasabApp extends StatefulWidget {
  const NasabApp({super.key, this.preferences, this.trees, this.repository});

  final AppPreferencesController? preferences;
  final LocalTreesController? trees;
  final FamilyRepository? repository;

  @override
  State<NasabApp> createState() => _NasabAppState();
}

class _NasabAppState extends State<NasabApp> {
  late final AppPreferencesController _preferences;
  late final bool _ownsPreferences;
  LocalTreesController? _trees;
  late final bool _ownsTrees;
  Future<LocalTreesController>? _loadFuture;

  @override
  void initState() {
    super.initState();
    _ownsPreferences = widget.preferences == null;
    _preferences = widget.preferences ?? AppPreferencesController();
    if (widget.trees != null) {
      _trees = widget.trees;
      _ownsTrees = false;
    } else if (widget.repository != null) {
      _ownsTrees = true;
      _loadFuture = LocalTreesController.load(repository: widget.repository!);
    } else {
      _trees = LocalTreesController();
      _ownsTrees = true;
    }
  }

  @override
  void dispose() {
    if (_ownsPreferences) {
      _preferences.dispose();
    }
    if (_ownsTrees) {
      _trees?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadFuture != null && _trees == null) {
      return FutureBuilder<LocalTreesController>(
        future: _loadFuture,
        builder:
            (
              BuildContext context,
              AsyncSnapshot<LocalTreesController> snapshot,
            ) {
              if (snapshot.hasData) {
                _trees = snapshot.data;
                _loadFuture = null;
              }
              if (_trees == null) {
                return _buildLoading();
              }
              return _buildApp(context);
            },
      );
    }
    return _buildApp(context);
  }

  Widget _buildLoading() {
    return ListenableBuilder(
      listenable: _preferences,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(
            Brightness.light,
            _preferences.cardPalette,
          ),
          darkTheme: AppTheme.buildTheme(
            Brightness.dark,
            _preferences.cardPalette,
          ),
          themeMode: _preferences.themeMode,
          locale: _preferences.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const AppPageShell(
            scaffoldKey: ValueKey<String>('nasab-loading'),
            body: Center(child: CircularProgressIndicator()),
          ),
        );
      },
    );
  }

  Widget _buildApp(BuildContext context) {
    return ListenableBuilder(
      listenable: _preferences,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(
            Brightness.light,
            _preferences.cardPalette,
          ),
          darkTheme: AppTheme.buildTheme(
            Brightness.dark,
            _preferences.cardPalette,
          ),
          themeMode: _preferences.themeMode,
          locale: _preferences.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: _NasabHome(preferences: _preferences, trees: _trees!),
        );
      },
    );
  }
}

class _NasabHome extends StatelessWidget {
  const _NasabHome({required this.preferences, required this.trees});

  final AppPreferencesController preferences;
  final LocalTreesController trees;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: trees,
      builder: (BuildContext context, Widget? child) {
        if (!trees.hasTrees) {
          return StartScreen(
            controller: trees,
            onRestoreBackup: (BuildContext context) =>
                showRestoreBackupFlow(context, trees: trees),
          );
        }
        return AppShell(preferences: preferences, trees: trees);
      },
    );
  }
}
