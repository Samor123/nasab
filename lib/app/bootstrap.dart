import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../data/database/app_database.dart';
import '../data/preferences/preferences_store.dart';
import '../data/repositories/local_family_repository.dart';
import '../domain/ports/family_repository.dart';
import 'app_preferences.dart';
import 'nasab_app.dart';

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
  FamilyRepository? repository;
  AppPreferencesController? preferences;
  try {
    final db = await openAppDatabase(
      fileName: 'nasab.db',
      passphrase: 'nasab-local-device-passphrase',
    );
    repository = db == null ? null : LocalFamilyRepository(db);
    final directory = await getApplicationDocumentsDirectory();
    preferences = await AppPreferencesController.load(
      storage: PreferencesStore.inDirectory(directory),
    );
  } catch (_) {
    repository = null;
    preferences = null;
  }
  runApp(NasabApp(preferences: preferences, repository: repository));
}
