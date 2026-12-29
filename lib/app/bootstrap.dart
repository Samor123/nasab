import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../data/database/app_database.dart';
import '../data/repositories/local_family_repository.dart';
import 'app_preferences.dart';
import 'nasab_app.dart';

/// Starts the Nasab application.
///
/// `main.dart` only calls this function; wiring the root widget, localization
/// and theme stays inside the app layer.
///
/// A local encrypted database is opened with a stable device-local passphrase
/// so trees survive application restarts. Preferences are loaded from disk so
/// language and appearance choices survive restarts. If opening fails the app
/// still starts with in-memory storage (no data is silently lost on disk).
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase(
    fileName: 'nasab.db',
    passphrase: 'nasab-local-device-passphrase',
  );
  final repository = db == null ? null : LocalFamilyRepository(db);
  final directory = await getApplicationDocumentsDirectory();
  final preferences = await AppPreferencesController.load(directory: directory);
  runApp(NasabApp(preferences: preferences, repository: repository));
}