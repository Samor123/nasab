import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/app_failure.dart';
import '../data/backup/local_backup_temp_storage.dart';
import '../data/backup/local_restore_journal.dart';
import '../data/database/app_database.dart';
import '../data/database/device_database.dart';
import '../data/media/local_media_store.dart';
import '../data/preferences/preferences_store.dart';
import '../data/repositories/local_family_repository.dart';
import '../domain/ports/device_key_store.dart';
import '../domain/ports/family_repository.dart';
import '../platform/security/device_key_store.dart';
import 'app_preferences.dart';
import 'nasab_app.dart';

/// Services resolved independently during application bootstrap.
@immutable
class AppBootstrapServices {
  const AppBootstrapServices({
    this.repository,
    this.preferences,
    this.failure,
  });

  final FamilyRepository? repository;
  final AppPreferencesController? preferences;
  final AppFailure? failure;

  bool get isReady =>
      repository != null && preferences != null && failure == null;
}

/// Loads repository and preferences independently so a failure in one never
/// discards the other, while classifying the first failure explicitly so the
/// app can show an Arabic error screen instead of silently falling back to
/// in-memory state.
///
/// Temp backup cleanup and interrupted-restore recovery are best effort and
/// never turn a ready app into a failed one.
Future<AppBootstrapServices> initializeAppServices({
  Future<FamilyRepository?> Function()? openRepository,
  Future<AppPreferencesController?> Function()? loadPreferences,
  Future<void> Function()? clearTempBackups,
  Future<void> Function(FamilyRepository repository)? recoverInterruptedRestore,
  DeviceKeyStore? deviceKeyStore,
  Directory? documentsDirectory,
  DeviceKeyNamespace? keyNamespace,
}) async {
  final DeviceKeyStore keyStore =
      deviceKeyStore ?? const MethodChannelDeviceKeyStore();
  final DeviceKeyNamespace namespace =
      keyNamespace ??
      (kDebugMode
          ? DeviceKeyNamespace.development
          : DeviceKeyNamespace.production);

  Future<Directory> resolveDocuments() async {
    final Directory? injected = documentsDirectory;
    if (injected != null) {
      return injected;
    }
    return getApplicationDocumentsDirectory();
  }

  FamilyRepository? repository;
  AppPreferencesController? preferences;
  AppFailure? failure;

  try {
    if (openRepository != null) {
      repository = await openRepository();
    } else {
      final Directory directory = await resolveDocuments();
      final AppDatabase database = await openDeviceDatabase(
        keyStore: keyStore,
        namespace: namespace,
        directoryPath: directory.path,
      );
      repository = LocalFamilyRepository(database);
    }
  } on DeviceKeyStoreException catch (error) {
    repository = null;
    failure ??= AppFailure(AppFailureKind.keyStore, cause: error);
  } on DatabaseOpenException catch (error) {
    repository = null;
    failure ??= AppFailure(AppFailureKind.database, cause: error);
  } on DatabaseSchemaVersionException catch (error) {
    repository = null;
    failure ??= AppFailure(AppFailureKind.database, cause: error);
  } catch (error) {
    repository = null;
    failure ??= AppFailure(AppFailureKind.unexpected, cause: error);
  }

  try {
    if (loadPreferences != null) {
      preferences = await loadPreferences();
    } else {
      final Directory directory = await resolveDocuments();
      preferences = await AppPreferencesController.load(
        storage: PreferencesStore.inDirectory(directory),
      );
    }
  } on PreferencesLoadException catch (error) {
    preferences = null;
    failure ??= AppFailure(AppFailureKind.preferences, cause: error);
  } catch (error) {
    preferences = null;
    failure ??= AppFailure(AppFailureKind.preferences, cause: error);
  }

  try {
    if (clearTempBackups != null) {
      await clearTempBackups();
    } else {
      final Directory docs = await resolveDocuments();
      final LocalBackupTempStorage temp = LocalBackupTempStorage.atPath(
        p.join(docs.path, 'nasab_backup_temp'),
      );
      await temp.clear();
    }
  } catch (_) {
    // A failed temp sweep must not hide repository/preferences.
  }

  if (repository != null) {
    try {
      if (recoverInterruptedRestore != null) {
        await recoverInterruptedRestore(repository);
      } else {
        final Directory docs = await resolveDocuments();
        final LocalRestoreJournal journal = LocalRestoreJournal.atPath(
          docs.path,
        );
        final LocalMediaStore mediaStore = LocalMediaStore(
          p.join(docs.path, 'nasab_media'),
        );
        await journal.recover(
          repository: repository,
          mediaStore: mediaStore,
        );
      }
    } catch (_) {
      // A failed/corrupt journal must not hide repository/preferences.
    }
  }

  return AppBootstrapServices(
    repository: repository,
    preferences: preferences,
    failure: failure,
  );
}

/// Starts the Nasab application.
///
/// Persistence is always initialized, including debug builds (which use the
/// separate `nasab_dev.db` development database and key namespace). When
/// initialization is not ready the app renders an explicit error screen with
/// a retry action instead of an in-memory fallback.
Future<void> bootstrap({
  Future<AppBootstrapServices> Function()? initializeServices,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final Future<AppBootstrapServices> Function() initializer =
      initializeServices ?? initializeAppServices;
  final AppBootstrapServices services = await initializer();
  runApp(
    NasabApp(
      preferences: services.preferences,
      repository: services.repository,
      failure: services.failure,
      onRetry: services.isReady
          ? null
          : () {
              unawaited(bootstrap(initializeServices: initializeServices));
            },
    ),
  );
}
