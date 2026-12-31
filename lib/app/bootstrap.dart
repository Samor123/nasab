import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/backup/local_backup_temp_storage.dart';
import '../data/backup/local_restore_journal.dart';
import '../data/database/app_database.dart';
import '../data/media/local_media_store.dart';
import '../data/preferences/preferences_store.dart';
import '../data/repositories/local_family_repository.dart';
import '../domain/ports/family_repository.dart';
import 'app_preferences.dart';
import 'nasab_app.dart';

/// Services resolved independently during application bootstrap.
@immutable
class AppBootstrapServices {
  const AppBootstrapServices({this.repository, this.preferences});

  final FamilyRepository? repository;
  final AppPreferencesController? preferences;
}

Future<FamilyRepository?> _openDefaultRepository() async {
  final db = await openAppDatabase(
    fileName: 'nasab.db',
    passphrase: 'nasab-local-device-passphrase',
  );
  return db == null ? null : LocalFamilyRepository(db);
}

Future<AppPreferencesController?> _loadDefaultPreferences() async {
  final directory = await getApplicationDocumentsDirectory();
  return AppPreferencesController.load(
    storage: PreferencesStore.inDirectory(directory),
  );
}

Future<void> _clearDefaultTempBackups() async {
  final docs = await getApplicationDocumentsDirectory();
  final LocalBackupTempStorage temp = LocalBackupTempStorage.atPath(
    p.join(docs.path, 'nasab_backup_temp'),
  );
  await temp.clear();
}

Future<void> _recoverDefaultInterruptedRestore(
  FamilyRepository repository,
) async {
  final docs = await getApplicationDocumentsDirectory();
  final LocalRestoreJournal journal = LocalRestoreJournal.atPath(docs.path);
  final LocalMediaStore mediaStore = LocalMediaStore(
    p.join(docs.path, 'nasab_media'),
  );
  await journal.recover(repository: repository, mediaStore: mediaStore);
}

/// Loads repository and preferences independently so a failure in one never
/// discards the other. The injectable callbacks make this contract testable
/// without platform channels.
Future<AppBootstrapServices> initializeAppServices({
  Future<FamilyRepository?> Function()? openRepository,
  Future<AppPreferencesController?> Function()? loadPreferences,
  Future<void> Function()? clearTempBackups,
  Future<void> Function(FamilyRepository repository)? recoverInterruptedRestore,
}) async {
  FamilyRepository? repository;
  AppPreferencesController? preferences;
  try {
    repository = await (openRepository ?? _openDefaultRepository)();
  } catch (_) {
    repository = null;
  }
  try {
    preferences = await (loadPreferences ?? _loadDefaultPreferences)();
  } catch (_) {
    preferences = null;
  }
  try {
    await (clearTempBackups ?? _clearDefaultTempBackups)();
  } catch (_) {
    // A failed temp sweep must not hide repository/preferences.
  }
  if (repository != null) {
    try {
      await (recoverInterruptedRestore ?? _recoverDefaultInterruptedRestore)(
        repository,
      );
    } catch (_) {
      // A failed/corrupt journal must not hide repository/preferences.
    }
  }
  return AppBootstrapServices(repository: repository, preferences: preferences);
}

/// Starts the Nasab application.
///
/// Persistence (encrypted database + preferences) is initialised in release
/// builds so trees and settings survive restarts. In debug/test builds this
/// platform-channel-backed initialization is skipped to keep widget tests fast
/// and deterministic.
Future<void> bootstrap() async {
  if (kDebugMode) {
    runApp(const NasabApp());
    return;
  }
  WidgetsFlutterBinding.ensureInitialized();
  final AppBootstrapServices services = await initializeAppServices();
  runApp(
    NasabApp(
      preferences: services.preferences,
      repository: services.repository,
    ),
  );
}
