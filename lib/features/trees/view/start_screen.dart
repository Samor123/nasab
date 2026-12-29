import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../state/trees_controller.dart';
import '../widgets/tree_name_form.dart';

/// Opening screen shown when no local tree exists yet.
///
/// It offers creating the first tree from a name only and restoring a tree
/// from an encrypted backup archive before any local tree exists.
class StartScreen extends StatelessWidget {
  const StartScreen({
    super.key,
    required this.controller,
    required this.onRestoreBackup,
  });

  final LocalTreesController controller;

  /// Opens the restore flow when the user asks to restore from a backup.
  final Future<void> Function(BuildContext context) onRestoreBackup;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      key: const ValueKey<String>('page-start'),
      appBar: AppBar(
        title: Text(
          localizations.appTitle,
          key: const ValueKey<String>('start-app-bar-title'),
        ),
      ),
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Center(
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              color: colors.primaryContainer,
                              border: Border.all(
                                color: colors.tertiary,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.park_rounded,
                              size: 48,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          localizations.appTagline,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          localizations.startTitle,
                          key: const ValueKey<String>('start-title'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          localizations.startSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: TreeNameForm(
                              fieldKey: const ValueKey<String>(
                                'start-tree-name-field',
                              ),
                              submitKey: const ValueKey<String>(
                                'start-create-tree',
                              ),
                              submitLabel: localizations.startCreate,
                              onSubmit: (String name) {
                                controller.createTree(name);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          key: const ValueKey<String>('start-restore-backup'),
                          onPressed: () => onRestoreBackup(context),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.restore_rounded),
                          label: Text(localizations.startRestore),
                        ),
                      ],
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
