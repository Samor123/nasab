import 'package:material_ui/material_ui.dart';

import '../core/app_failure.dart';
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
/// themselves. A startup [failure] shows an explicit localized error screen
/// with retry; when no repository is available the app never falls back to an
/// in-memory tree catalog.
class NasabApp extends StatefulWidget {
  const NasabApp({
    super.key,
    this.preferences,
    this.trees,
    this.repository,
    this.failure,
    this.onRetry,
  });

  final AppPreferencesController? preferences;
  final LocalTreesController? trees;
  final FamilyRepository? repository;
  final AppFailure? failure;
  final VoidCallback? onRetry;

  @override
  State<NasabApp> createState() => _NasabAppState();
}

class _NasabAppState extends State<NasabApp> {
  late final AppPreferencesController _preferences;
  late final bool _ownsPreferences;
  LocalTreesController? _trees;
  late final bool _ownsTrees;
  Future<LocalTreesController>? _loadFuture;
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    _ownsPreferences = widget.preferences == null;
    _preferences = widget.preferences ?? AppPreferencesController();
    _failure = widget.failure;
    if (widget.trees != null) {
      _trees = widget.trees;
      _ownsTrees = false;
    } else if (widget.repository != null) {
      _ownsTrees = true;
      if (_failure == null) {
        _loadFuture = LocalTreesController.load(repository: widget.repository!);
      }
    } else {
      _ownsTrees = false;
      _failure ??= const AppFailure(AppFailureKind.unexpected);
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
    final AppFailure? failure = _failure;
    if (failure != null) {
      return _buildError(failure);
    }
    if (_loadFuture != null && _trees == null) {
      return FutureBuilder<LocalTreesController>(
        future: _loadFuture,
        builder:
            (
              BuildContext context,
              AsyncSnapshot<LocalTreesController> snapshot,
            ) {
              if (snapshot.hasError) {
                return _buildError(
                  AppFailure(AppFailureKind.trees, cause: snapshot.error),
                );
              }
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
    final LocalTreesController? trees = _trees;
    if (trees == null) {
      return _buildError(const AppFailure(AppFailureKind.unexpected));
    }
    return _buildApp(context);
  }

  MaterialApp _materialApp({required Widget home}) {
    return MaterialApp(
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(Brightness.light, _preferences.cardPalette),
      darkTheme: AppTheme.buildTheme(Brightness.dark, _preferences.cardPalette),
      themeMode: _preferences.themeMode,
      locale: _preferences.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: home,
    );
  }

  Widget _buildLoading() {
    return ListenableBuilder(
      listenable: _preferences,
      builder: (BuildContext context, Widget? child) {
        return _materialApp(
          home: const AppPageShell(
            scaffoldKey: ValueKey<String>('nasab-loading'),
            body: Center(child: CircularProgressIndicator()),
          ),
        );
      },
    );
  }

  Widget _buildError(AppFailure failure) {
    return ListenableBuilder(
      listenable: _preferences,
      builder: (BuildContext context, Widget? child) {
        return _materialApp(
          home: _StartupErrorScreen(
            kind: failure.kind,
            onRetry: widget.onRetry,
          ),
        );
      },
    );
  }

  Widget _buildApp(BuildContext context) {
    return ListenableBuilder(
      listenable: _preferences,
      builder: (BuildContext context, Widget? child) {
        return _materialApp(
          home: _NasabHome(preferences: _preferences, trees: _trees!),
        );
      },
    );
  }
}

class _NasabHome extends StatefulWidget {
  const _NasabHome({required this.preferences, required this.trees});

  final AppPreferencesController preferences;
  final LocalTreesController trees;

  @override
  State<_NasabHome> createState() => _NasabHomeState();
}

class _NasabHomeState extends State<_NasabHome> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _flushQuietly();
    }
  }

  Future<void> _flushQuietly() async {
    try {
      await widget.trees.flush();
    } catch (_) {
      // The controller records writeError and the banner reflects it.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.trees,
      builder: (BuildContext context, Widget? child) {
        final LocalTreesController trees = widget.trees;
        final Widget content = !trees.hasTrees
            ? StartScreen(
                controller: trees,
                onRestoreBackup: (BuildContext context) =>
                    showRestoreBackupFlow(context, trees: trees),
              )
            : AppShell(preferences: widget.preferences, trees: trees);
        if (trees.writeError == null) {
          return content;
        }
        return Column(
          children: <Widget>[
            _SaveErrorBanner(trees: trees),
            Expanded(child: content),
          ],
        );
      },
    );
  }
}

class _SaveErrorBanner extends StatelessWidget {
  const _SaveErrorBanner({required this.trees});

  final LocalTreesController trees;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Semantics(
      key: const ValueKey<String>('nasab-save-error'),
      liveRegion: true,
      child: Material(
        color: colors.errorContainer,
        elevation: 4,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.error_outline_rounded,
                  color: colors.onErrorContainer,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.treesSaveError,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('nasab-save-error-dismiss'),
                  onPressed: trees.clearWriteError,
                  icon: Icon(
                    Icons.close_rounded,
                    color: colors.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.kind, this.onRetry});

  final AppFailureKind kind;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final String message = switch (kind) {
      AppFailureKind.keyStore => l10n.startupErrorKeyStore,
      AppFailureKind.database => l10n.startupErrorDatabase,
      AppFailureKind.preferences => l10n.startupErrorPreferences,
      AppFailureKind.trees => l10n.startupErrorTrees,
      AppFailureKind.unexpected => l10n.startupErrorUnexpected,
    };
    return AppPageShell(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double minimumHeight = constraints.maxHeight > 32
                ? constraints.maxHeight - 32
                : 0;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minimumHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Semantics(
                      key: const ValueKey<String>('nasab-startup-error'),
                      liveRegion: true,
                      child: AppCard(
                        index: 0,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Center(
                              child: AppIconChip(
                                icon: Icons.error_outline_rounded,
                                color: theme.colorScheme.error,
                                size: 72,
                                iconSize: 36,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.startupErrorTitle,
                              key: const ValueKey<String>(
                                'nasab-startup-error-title',
                              ),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              message,
                              key: const ValueKey<String>(
                                'nasab-startup-error-message',
                              ),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: design.slate,
                              ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              key: const ValueKey<String>(
                                'nasab-startup-retry',
                              ),
                              onPressed: onRetry,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 48),
                              ),
                              child: Text(
                                l10n.startupRetry,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
