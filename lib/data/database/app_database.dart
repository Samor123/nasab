import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'migrations/migration_registry.dart';
import 'tables/breastfeeding_links_table.dart';
import 'tables/claims_table.dart';
import 'tables/parent_links_table.dart';
import 'tables/people_table.dart';
import 'tables/suspicions_table.dart';
import 'tables/trees_table.dart';
import 'tables/unions_table.dart';

part 'app_database.g.dart';

/// Exception raised when an existing database file uses a newer schema version
/// than this build supports. Raised before any write so the original file is
/// left untouched.
class DatabaseSchemaVersionException implements Exception {
  const DatabaseSchemaVersionException(this.found, this.supported);

  final int found;
  final int supported;

  @override
  String toString() =>
      'Database schema version $found is newer than supported $supported';
}

@DriftDatabase(
  tables: [
    Trees,
    People,
    ParentLinks,
    Unions,
    Claims,
    DuplicateSuspicions,
    BreastfeedingLinks,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => MigrationRegistry.currentVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      await const MigrationRegistry().migrate(m, from, to);
    },
    beforeOpen: (details) async {
      if (details.versionBefore != null &&
          details.versionBefore! > schemaVersion) {
        throw DatabaseSchemaVersionException(
          details.versionBefore!,
          schemaVersion,
        );
      }
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );
}

/// Opens (or creates) an encrypted database file at [fileName] under the app
/// documents directory (or [directory] when provided), using [passphrase] as
/// the SQLite3MultipleCiphers key.
///
/// Returns null and leaves the existing file untouched when opening fails for
/// any reason other than a newer schema version, which is rethrown so callers
/// can react without silently treating the file as unusable.
Future<AppDatabase?> openAppDatabase({
  required String fileName,
  required String passphrase,
  Directory? directory,
}) async {
  // A missing/blank device key must never create or open an empty database.
  if (passphrase.trim().isEmpty) {
    return null;
  }

  final dir = directory ?? await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, fileName));
  final existedBefore = await file.exists();
  final sizeBefore = existedBefore ? await file.length() : 0;

  AppDatabase? db;
  try {
    db = AppDatabase(
      NativeDatabase.createInBackground(
        file,
        setup: (rawDb) {
          rawDb.execute("PRAGMA key = '$passphrase';");
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
    // Force a read to surface wrong-key / corrupt-file / version failures.
    await db.customSelect('SELECT 1').get();
    return db;
  } on DatabaseSchemaVersionException {
    try {
      await db?.close();
    } catch (_) {}
    rethrow;
  } catch (_) {
    try {
      await db?.close();
    } catch (_) {}
    // Remove a database file that this failed attempt created so a lost or
    // wrong key never leaves an empty/truncated database behind. Pre-existing
    // files are preserved untouched.
    if (!existedBefore) {
      for (final suffix in const ['', '-wal', '-shm', '-journal']) {
        try {
          final candidate = File('${file.path}$suffix');
          if (await candidate.exists()) {
            await candidate.delete();
          }
        } catch (_) {}
      }
    } else {
      try {
        if (await file.exists() && await file.length() != sizeBefore) {
          await file.writeAsBytes(
            await file.readAsBytes(),
            mode: FileMode.write,
          );
        }
      } catch (_) {}
    }
    return null;
  }
}
