import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../application/backup/restore_backup.dart';
import '../data/backup/archive_reader.dart';
import '../data/backup/archive_store.dart';
import '../data/backup/local_restore_journal.dart';
import '../data/media/local_media_store.dart';
import '../domain/ports/family_repository.dart';
import '../features/backup/state/restore_controller.dart';
import '../features/backup/view/restore_screen.dart';
import '../features/trees/state/trees_controller.dart';
import '../l10n/app_localizations.dart';

/// Opens the staged restore flow for [trees] in a modal bottom sheet.
///
/// Shared by the tree options menu and the start screen so restoring is
/// available before any local tree exists. When the restore succeeds the
/// catalog is reloaded from the repository and the first restored tree becomes
/// active.
Future<void> showRestoreBackupFlow(
  BuildContext context, {
  required LocalTreesController trees,
}) async {
  try {
    await trees.flush();
  } catch (_) {
    if (context.mounted && trees.writeError == null) {
      final AppLocalizations localizations = AppLocalizations.of(context);
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(localizations.treesSaveError)));
    }
    return;
  }
  final FamilyRepository? repository = trees.repository;
  if (repository == null) {
    if (context.mounted) {
      final AppLocalizations localizations = AppLocalizations.of(context);
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(localizations.restoreError)));
    }
    return;
  }
  final docs = await getApplicationDocumentsDirectory();
  final LocalMediaStore mediaStore = LocalMediaStore(
    p.join(docs.path, 'nasab_media'),
  );
  final RestoreBackup restoreBackup = RestoreBackup(
    backupReader: LocalBackupArchiveReader(),
    repository: repository,
    mediaStore: mediaStore,
    journal: LocalRestoreJournal(docs),
    backupStore: LocalBackupArchiveStore(),
    preRestoreDirectoryPath: p.join(docs.path, 'nasab_pre_restore'),
  );
  if (!context.mounted) {
    return;
  }
  final RestoreController restoreController = RestoreController(
    restoreBackup: restoreBackup,
    suggestSourcePath: () => '',
  );
  RestoreBackupResult? result;
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (BuildContext sheetContext) {
        return SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.85,
          child: RestoreScreen(controller: restoreController),
        );
      },
    );
    result = restoreController.result;
  } finally {
    restoreController.dispose();
  }
  if (result != null && result.restoredTreeIds.isNotEmpty) {
    try {
      await trees.flush();
    } catch (_) {
      if (context.mounted) {
        final AppLocalizations localizations = AppLocalizations.of(context);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(localizations.treesSaveError)),
        );
      }
      return;
    }
    try {
      await trees.reloadFromRepository();
    } catch (_) {
      if (context.mounted) {
        final AppLocalizations localizations = AppLocalizations.of(context);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(localizations.restoreError)),
        );
      }
      return;
    }
    try {
      trees.selectTree(result.restoredTreeIds.first);
    } catch (_) {
      // The restored tree stays listed even if selecting it fails.
    }
  }
}
