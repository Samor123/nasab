import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'migrations/migration_registry.dart';
import 'tables/breastfeeding_links_table.dart';
import 'tables/claims_table.dart';
import 'tables/merge_records_table.dart';
import 'tables/parent_links_table.dart';
import 'tables/people_table.dart';
import 'tables/suspicions_table.dart';
import 'tables/trees_table.dart';
import 'tables/unions_table.dart';

part 'app_database.g.dart';

/// Classified failures raised by [openAppDatabase].
enum DatabaseOpenFailure {
  invalidKey,
  wrongKeyOrCorrupt,
  transient,
  migrationFailed,
  keyUnavailable,
  legacyUnreadable,
}

/// Failure raised when an encrypted database cannot be opened safely.
///
/// [cause] is for diagnostics only and [toString] never surfaces it.
class DatabaseOpenException implements Exception {
  const DatabaseOpenException(this.kind, {this.cause});

  final DatabaseOpenFailure kind;
  final Object? cause;

  @override
  String toString() => 'DatabaseOpenException(${kind.name})';
}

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
    MergeRecords,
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

const int _maxPassphraseLength = 256;

/// Escapes a passphrase for use inside a single-quoted PRAGMA literal.
String escapeSqlitePassphrase(String passphrase) =>
    passphrase.replaceAll("'", "''");

/// Validates a database passphrase before touching the filesystem.
///
/// Empty/blank keys, keys with a single quote or NUL, and unreasonably long
/// keys are rejected without creating any file.
void validateDatabasePassphrase(String passphrase) {
  if (passphrase.trim().isEmpty ||
      passphrase.contains("'") ||
      passphrase.contains('\u0000') ||
      passphrase.length > _maxPassphraseLength) {
    throw const DatabaseOpenException(DatabaseOpenFailure.invalidKey);
  }
}

DatabaseOpenException _mapSqliteFailure(Object error) {
  if (error is SqliteException) {
    final int code = error.resultCode;
    if (code == 26 || error.extendedResultCode == 26) {
      return DatabaseOpenException(
        DatabaseOpenFailure.wrongKeyOrCorrupt,
        cause: error,
      );
    }
    return DatabaseOpenException(DatabaseOpenFailure.transient, cause: error);
  }
  return DatabaseOpenException(DatabaseOpenFailure.transient, cause: error);
}

int _probeCounter = 0;

void _probeRawFile(String path, String passphrase, {required bool readOnly}) {
  Database? raw;
  try {
    raw = sqlite3.open(
      path,
      mode: readOnly ? OpenMode.readOnly : OpenMode.readWrite,
    );
    raw.execute("PRAGMA key = '${escapeSqlitePassphrase(passphrase)}';");
    final ResultSet cipher = raw.select('PRAGMA cipher;');
    final Object? cipherValue = cipher.isEmpty
        ? null
        : cipher.first.values.first;
    if (cipherValue == null || cipherValue.toString().trim().isEmpty) {
      throw const DatabaseOpenException(DatabaseOpenFailure.wrongKeyOrCorrupt);
    }
    // A real read forces key verification and format checks.
    raw.select('SELECT count(*) AS count FROM sqlite_master;').first;
    final Object? version = raw
        .select('PRAGMA user_version;')
        .first
        .values
        .first;
    final int userVersion = version is int ? version : 0;
    if (userVersion > MigrationRegistry.currentVersion) {
      throw DatabaseSchemaVersionException(
        userVersion,
        MigrationRegistry.currentVersion,
      );
    }
  } on DatabaseOpenException {
    rethrow;
  } on DatabaseSchemaVersionException {
    rethrow;
  } catch (error) {
    throw _mapSqliteFailure(error);
  } finally {
    raw?.close();
  }
}

/// Verifies an existing encrypted database with [passphrase] without writing.
///
/// When sidecars exist the probe runs on a disposable shadow copy so SQLite
/// can never create or modify sidecars of the real file during a failed open.
void _probeExistingDatabase(Directory directory, File file, String passphrase) {
  final bool hasSidecars =
      File('${file.path}-wal').existsSync() ||
      File('${file.path}-shm').existsSync() ||
      File('${file.path}-journal').existsSync();
  if (!hasSidecars) {
    _probeRawFile(file.path, passphrase, readOnly: true);
    return;
  }
  _probeCounter += 1;
  final Directory probe = Directory(
    p.join(
      directory.path,
      '.nasab-probe-${DateTime.now().microsecondsSinceEpoch}-$_probeCounter',
    ),
  );
  try {
    probe.createSync(recursive: true);
    final File shadow = File(p.join(probe.path, p.basename(file.path)));
    file.copySync(shadow.path);
    for (final String suffix in const <String>['-wal', '-shm', '-journal']) {
      final File sidecar = File('${file.path}$suffix');
      if (sidecar.existsSync()) {
        sidecar.copySync('${shadow.path}$suffix');
      }
    }
    _probeRawFile(shadow.path, passphrase, readOnly: false);
  } finally {
    try {
      if (probe.existsSync()) {
        probe.deleteSync(recursive: true);
      }
    } catch (_) {
      // Best effort cleanup of our own disposable probe directory.
    }
  }
}

Future<void> _deleteCreatedFiles(File file) async {
  for (final String suffix in const <String>['', '-wal', '-shm', '-journal']) {
    try {
      final File candidate = File('${file.path}$suffix');
      if (await candidate.exists()) {
        await candidate.delete();
      }
    } catch (_) {
      // Best effort cleanup of files created by the failed attempt only.
    }
  }
}

/// Opens (or creates) an encrypted database file at [fileName] under the app
/// documents directory (or [directory] when provided), using [passphrase] as
/// the SQLite3MultipleCiphers key.
///
/// Throws [DatabaseOpenException] with a classified [DatabaseOpenFailure] or
/// [DatabaseSchemaVersionException] for newer schemas. Existing files and
/// their sidecars are never overwritten or restored from memory; only files
/// created by a failed new-file attempt are removed.
Future<AppDatabase> openAppDatabase({
  required String fileName,
  required String passphrase,
  Directory? directory,
}) async {
  validateDatabasePassphrase(passphrase);

  final Directory dir;
  try {
    dir = directory ?? await getApplicationDocumentsDirectory();
  } catch (error) {
    throw DatabaseOpenException(DatabaseOpenFailure.transient, cause: error);
  }
  final File file = File(p.join(dir.path, fileName));
  final bool existedBefore = await file.exists();

  if (existedBefore) {
    _probeExistingDatabase(dir, file, passphrase);
  }

  AppDatabase? db;
  try {
    db = AppDatabase(
      NativeDatabase.createInBackground(
        file,
        setup: (rawDb) {
          rawDb.execute(
            "PRAGMA key = '${escapeSqlitePassphrase(passphrase)}';",
          );
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
    final List<QueryRow> cipherRows = await db
        .customSelect('PRAGMA cipher;')
        .get();
    final Object? cipherValue = cipherRows.isEmpty
        ? null
        : cipherRows.first.data.values.first;
    if (cipherValue == null || cipherValue.toString().trim().isEmpty) {
      throw const DatabaseOpenException(DatabaseOpenFailure.wrongKeyOrCorrupt);
    }
    await db.customSelect('SELECT 1;').get();
    return db;
  } on DatabaseOpenException {
    try {
      await db?.close();
    } catch (_) {}
    if (!existedBefore) {
      await _deleteCreatedFiles(file);
    }
    rethrow;
  } on DatabaseSchemaVersionException {
    try {
      await db?.close();
    } catch (_) {}
    if (!existedBefore) {
      await _deleteCreatedFiles(file);
    }
    rethrow;
  } catch (error) {
    try {
      await db?.close();
    } catch (_) {}
    if (!existedBefore) {
      await _deleteCreatedFiles(file);
    }
    throw _mapSqliteFailure(error);
  }
}
