import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../domain/ports/device_key_store.dart';
import 'app_database.dart';
import 'migrations/migration_registry.dart';

/// Legacy passphrase that older Nasab builds published in their source code.
///
/// SECURITY DISCLOSURE: this value is not a secret. Any database copy that was
/// leaked, copied or left the device before the T02 fix remains openable with
/// this legacy passphrase forever and cannot be revoked or re-encrypted by
/// this app. This constant is used ONLY to migrate an existing production
/// `nasab.db` in place on the current device; it is never used for new
/// databases or development databases.
const String legacyDevicePassphrase = 'nasab-local-device-passphrase';

const String productionDatabaseFileName = 'nasab.db';
const String developmentDatabaseFileName = 'nasab_dev.db';

/// Points where a migration test may inject an interruption.
enum DatabaseMigrationTestPoint {
  afterCheckpoint,
  afterCopy,
  afterRekey,
  beforeRename,
  afterRename,
  afterCleanup,
}

/// Optional hooks used by tests to simulate crashes mid-migration.
class DatabaseMigrationTestHooks {
  const DatabaseMigrationTestHooks({this.onPoint});

  final void Function(DatabaseMigrationTestPoint point)? onPoint;
}

final RegExp _deviceKeyPattern = RegExp(r'^[0-9a-f]{64}$');
final RegExp _ownMigrationTempPattern = RegExp(
  r'^nasab(_dev)?\.db\.migrate-.*\.tmp(-wal|-shm|-journal)?$',
);

int _uniqueCounter = 0;

String _nextUniqueId() {
  _uniqueCounter += 1;
  return '${DateTime.now().microsecondsSinceEpoch}-$_uniqueCounter';
}

enum _ProbeOutcome { opened, newerSchema, wrongKeyOrCorrupt, transient, corrupt }

class _ProbeResult {
  const _ProbeResult(this.outcome, {this.userVersion});

  final _ProbeOutcome outcome;
  final int? userVersion;
}

class _LegacySnapshot {
  const _LegacySnapshot({
    required this.userVersion,
    required this.objects,
    required this.counts,
  });

  final int userVersion;
  final String objects;
  final Map<String, int> counts;
}

void _deleteFileQuietly(String path) {
  try {
    final File file = File(path);
    if (file.existsSync()) {
      file.deleteSync();
    }
  } catch (_) {
    // Best effort cleanup of our own temp/sidecar file only.
  }
}

void _deleteDirectoryQuietly(Directory directory) {
  try {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  } catch (_) {
    // Best effort cleanup of our own shadow probe directory only.
  }
}

void _cleanOwnResidue(Directory directory) {
  if (!directory.existsSync()) {
    return;
  }
  for (final FileSystemEntity entity in directory.listSync(
    followLinks: false,
  )) {
    final String name = p.basename(entity.path);
    final bool isOwnProbe =
        entity is Directory && name.startsWith('.nasab-probe-');
    final bool isOwnTemp =
        (entity is File &&
            name.startsWith('.nasab-migrate-') &&
            name.endsWith('.tmp')) ||
        (entity is File && _ownMigrationTempPattern.hasMatch(name));
    if (isOwnProbe) {
      _deleteDirectoryQuietly(entity);
    } else if (isOwnTemp) {
      _deleteFileQuietly(entity.path);
    }
  }
}

Directory _createProbeDirectory(Directory directory) {
  final Directory probe = Directory(
    p.join(directory.path, '.nasab-probe-${_nextUniqueId()}'),
  );
  probe.createSync(recursive: true);
  return probe;
}

File _copyToShadow(Directory probeDirectory, String sourcePath) {
  final String baseName = p.basename(sourcePath);
  final File shadow = File(p.join(probeDirectory.path, baseName));
  File(sourcePath).copySync(shadow.path);
  for (final String suffix in const <String>['-wal', '-shm', '-journal']) {
    final File sidecar = File('$sourcePath$suffix');
    if (sidecar.existsSync()) {
      sidecar.copySync('${shadow.path}$suffix');
    }
  }
  return shadow;
}

_ProbeResult _probeWithKey(
  String path,
  String key, {
  required bool readOnly,
}) {
  Database? raw;
  try {
    raw = sqlite3.open(path, mode: readOnly ? OpenMode.readOnly : OpenMode.readWrite);
    raw.execute("PRAGMA key = '${escapeSqlitePassphrase(key)}';");
    final ResultSet cipher = raw.select('PRAGMA cipher;');
    final Object? cipherValue = cipher.isEmpty
        ? null
        : cipher.first.values.first;
    if (cipherValue == null || cipherValue.toString().trim().isEmpty) {
      return const _ProbeResult(_ProbeOutcome.corrupt);
    }
    raw.select('SELECT count(*) AS count FROM sqlite_master;').first;
    final Object? rawVersion = raw
        .select('PRAGMA user_version;')
        .first
        .values
        .first;
    final int userVersion = rawVersion is int ? rawVersion : 0;
    if (userVersion > MigrationRegistry.currentVersion) {
      return _ProbeResult(
        _ProbeOutcome.newerSchema,
        userVersion: userVersion,
      );
    }
    return _ProbeResult(_ProbeOutcome.opened, userVersion: userVersion);
  } on SqliteException catch (error) {
    final int code = error.resultCode;
    if (code == 26) {
      return const _ProbeResult(_ProbeOutcome.wrongKeyOrCorrupt);
    }
    if (code == 11) {
      return const _ProbeResult(_ProbeOutcome.corrupt);
    }
    return const _ProbeResult(_ProbeOutcome.transient);
  } catch (_) {
    return const _ProbeResult(_ProbeOutcome.transient);
  } finally {
    raw?.dispose();
  }
}

_ProbeResult _probeTarget(Directory directory, File target, String key) {
  final bool hasSidecars =
      File('${target.path}-wal').existsSync() ||
      File('${target.path}-shm').existsSync() ||
      File('${target.path}-journal').existsSync();
  if (!hasSidecars) {
    return _probeWithKey(target.path, key, readOnly: true);
  }
  final Directory probe = _createProbeDirectory(directory);
  try {
    final File shadow = _copyToShadow(probe, target.path);
    return _probeWithKey(shadow.path, key, readOnly: false);
  } finally {
    _deleteDirectoryQuietly(probe);
  }
}

_ProbeResult _probeLegacyShadow(Directory directory, File target) {
  final Directory probe = _createProbeDirectory(directory);
  Database? raw;
  try {
    final File shadow = _copyToShadow(probe, target.path);
    raw = sqlite3.open(shadow.path);
    raw.execute(
      "PRAGMA key = '${escapeSqlitePassphrase(legacyDevicePassphrase)}';",
    );
    final ResultSet cipher = raw.select('PRAGMA cipher;');
    final Object? cipherValue = cipher.isEmpty
        ? null
        : cipher.first.values.first;
    if (cipherValue == null || cipherValue.toString().trim().isEmpty) {
      return const _ProbeResult(_ProbeOutcome.corrupt);
    }
    raw.select('SELECT count(*) AS count FROM sqlite_master;').first;
    final ResultSet integrity = raw.select('PRAGMA integrity_check;');
    if (integrity.length != 1 ||
        integrity.first.values.first.toString().toLowerCase() != 'ok') {
      return const _ProbeResult(_ProbeOutcome.corrupt);
    }
    final Object? rawVersion = raw
        .select('PRAGMA user_version;')
        .first
        .values
        .first;
    final int userVersion = rawVersion is int ? rawVersion : 0;
    if (userVersion > MigrationRegistry.currentVersion) {
      return _ProbeResult(
        _ProbeOutcome.newerSchema,
        userVersion: userVersion,
      );
    }
    if (userVersion < 1) {
      return const _ProbeResult(_ProbeOutcome.corrupt);
    }
    return _ProbeResult(_ProbeOutcome.opened, userVersion: userVersion);
  } on SqliteException catch (error) {
    final int code = error.resultCode;
    if (code == 26 || code == 11) {
      return const _ProbeResult(_ProbeOutcome.corrupt);
    }
    return const _ProbeResult(_ProbeOutcome.transient);
  } catch (_) {
    return const _ProbeResult(_ProbeOutcome.transient);
  } finally {
    raw?.dispose();
    _deleteDirectoryQuietly(probe);
  }
}

_LegacySnapshot _readSnapshot(Database raw) {
  final Object? rawVersion = raw.select('PRAGMA user_version;').first.values.first;
  final int userVersion = rawVersion is int ? rawVersion : 0;
  final List<String> objects = raw
      .select(
        "SELECT type, name, tbl_name, COALESCE(sql, '') AS sql "
        "FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' "
        'ORDER BY type, name;',
      )
      .map(
        (Row row) =>
            '${row['type']}|${row['name']}|${row['tbl_name']}|${row['sql']}',
      )
      .toList();
  final List<String> tables = raw
      .select(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name;",
      )
      .map((Row row) => row['name'] as String)
      .toList();
  final Map<String, int> counts = <String, int>{};
  for (final String table in tables) {
    final String quoted = table.replaceAll('"', '""');
    counts[table] =
        raw.select('SELECT count(*) AS count FROM "$quoted";').first['count']
            as int;
  }
  return _LegacySnapshot(
    userVersion: userVersion,
    objects: objects.join('\n'),
    counts: counts,
  );
}

bool _sameCounts(Map<String, int> first, Map<String, int> second) {
  if (first.length != second.length) {
    return false;
  }
  for (final MapEntry<String, int> entry in first.entries) {
    if (second[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

void _verifyRekeyedTemp(
  String tempPath,
  String deviceKey,
  _LegacySnapshot expected,
) {
  Database? raw;
  try {
    raw = sqlite3.open(tempPath, mode: OpenMode.readOnly);
    raw.execute("PRAGMA key = '${escapeSqlitePassphrase(deviceKey)}';");
    final ResultSet cipher = raw.select('PRAGMA cipher;');
    final Object? cipherValue = cipher.isEmpty
        ? null
        : cipher.first.values.first;
    if (cipherValue == null || cipherValue.toString().trim().isEmpty) {
      throw const DatabaseOpenException(DatabaseOpenFailure.migrationFailed);
    }
    raw.select('SELECT count(*) AS count FROM sqlite_master;').first;
    final ResultSet integrity = raw.select('PRAGMA integrity_check;');
    if (integrity.length != 1 ||
        integrity.first.values.first.toString().toLowerCase() != 'ok') {
      throw const DatabaseOpenException(DatabaseOpenFailure.migrationFailed);
    }
    final _LegacySnapshot actual = _readSnapshot(raw);
    if (actual.userVersion != expected.userVersion ||
        actual.objects != expected.objects ||
        !_sameCounts(actual.counts, expected.counts)) {
      throw const DatabaseOpenException(DatabaseOpenFailure.migrationFailed);
    }
  } on DatabaseOpenException {
    rethrow;
  } catch (error) {
    throw DatabaseOpenException(
      DatabaseOpenFailure.migrationFailed,
      cause: error,
    );
  } finally {
    raw?.dispose();
  }

  bool legacyStillOpens = true;
  Database? legacyConnection;
  try {
    legacyConnection = sqlite3.open(tempPath, mode: OpenMode.readOnly);
    legacyConnection.execute(
      "PRAGMA key = '${escapeSqlitePassphrase(legacyDevicePassphrase)}';",
    );
    legacyConnection
        .select('SELECT count(*) AS count FROM sqlite_master;')
        .first;
  } catch (_) {
    legacyStillOpens = false;
  } finally {
    legacyConnection?.dispose();
  }
  if (legacyStillOpens) {
    throw const DatabaseOpenException(DatabaseOpenFailure.migrationFailed);
  }
}

void _runHook(
  DatabaseMigrationTestHooks? hooks,
  DatabaseMigrationTestPoint point,
) {
  final void Function(DatabaseMigrationTestPoint point)? callback =
      hooks?.onPoint;
  if (callback != null) {
    callback(point);
  }
}

void _deleteTempSidecars(String tempPath) {
  for (final String suffix in const <String>['-wal', '-shm', '-journal']) {
    _deleteFileQuietly('$tempPath$suffix');
  }
}

void _deleteOldSidecars(String targetPath) {
  for (final String suffix in const <String>['-wal', '-shm', '-journal']) {
    _deleteFileQuietly('$targetPath$suffix');
  }
}

Future<AppDatabase> _migrateLegacyProduction({
  required Directory directory,
  required File target,
  required String deviceKey,
  required DatabaseMigrationTestHooks? hooks,
}) async {
  final _ProbeResult legacyProbe = _probeLegacyShadow(directory, target);
  switch (legacyProbe.outcome) {
    case _ProbeOutcome.opened:
      break;
    case _ProbeOutcome.newerSchema:
      throw DatabaseSchemaVersionException(
        legacyProbe.userVersion!,
        MigrationRegistry.currentVersion,
      );
    case _ProbeOutcome.transient:
      throw const DatabaseOpenException(DatabaseOpenFailure.transient);
    case _ProbeOutcome.wrongKeyOrCorrupt:
    case _ProbeOutcome.corrupt:
      throw const DatabaseOpenException(
        DatabaseOpenFailure.legacyUnreadable,
      );
  }
  final int legacyVersion = legacyProbe.userVersion!;
  final String targetPath = target.path;
  String? tempPath;
  bool renamed = false;

  void cleanup() {
    if (tempPath != null) {
      _deleteFileQuietly(tempPath!);
      _deleteTempSidecars(tempPath!);
    }
    if (renamed) {
      _deleteOldSidecars(targetPath);
    }
  }

  try {
    final _LegacySnapshot snapshot;
    Database? raw;
    try {
      raw = sqlite3.open(targetPath);
      raw.execute(
        "PRAGMA key = '${escapeSqlitePassphrase(legacyDevicePassphrase)}';",
      );
      final ResultSet checkpoint = raw.select('PRAGMA wal_checkpoint(TRUNCATE);');
      if (checkpoint.isEmpty || checkpoint.first.values.first != 0) {
        throw const DatabaseOpenException(DatabaseOpenFailure.migrationFailed);
      }
      raw.execute('PRAGMA journal_mode = DELETE;');
      final ResultSet modeRows = raw.select('PRAGMA journal_mode;');
      final String mode = modeRows.isEmpty
          ? ''
          : modeRows.first.values.first.toString().toLowerCase();
      if (mode != 'delete') {
        throw const DatabaseOpenException(DatabaseOpenFailure.migrationFailed);
      }
      snapshot = _readSnapshot(raw);
      if (snapshot.userVersion != legacyVersion) {
        throw const DatabaseOpenException(DatabaseOpenFailure.migrationFailed);
      }
    } on DatabaseOpenException {
      rethrow;
    } on DatabaseSchemaVersionException {
      rethrow;
    } catch (error) {
      throw DatabaseOpenException(
        DatabaseOpenFailure.migrationFailed,
        cause: error,
      );
    } finally {
      raw?.dispose();
    }

    _runHook(hooks, DatabaseMigrationTestPoint.afterCheckpoint);

    tempPath = p.join(
      directory.path,
      '$productionDatabaseFileName.migrate-${_nextUniqueId()}.tmp',
    );
    File(targetPath).copySync(tempPath!);
    _runHook(hooks, DatabaseMigrationTestPoint.afterCopy);

    Database? tempConnection;
    try {
      tempConnection = sqlite3.open(tempPath!);
      tempConnection.execute(
        "PRAGMA key = '${escapeSqlitePassphrase(legacyDevicePassphrase)}';",
      );
      tempConnection.execute('PRAGMA synchronous = FULL;');
      tempConnection.execute(
        "PRAGMA rekey = '${escapeSqlitePassphrase(deviceKey)}';",
      );
    } on DatabaseOpenException {
      rethrow;
    } catch (error) {
      throw DatabaseOpenException(
        DatabaseOpenFailure.migrationFailed,
        cause: error,
      );
    } finally {
      tempConnection?.dispose();
    }
    _runHook(hooks, DatabaseMigrationTestPoint.afterRekey);

    _verifyRekeyedTemp(tempPath!, deviceKey, snapshot);
    _runHook(hooks, DatabaseMigrationTestPoint.beforeRename);

    File(tempPath!).renameSync(targetPath);
    renamed = true;
    _runHook(hooks, DatabaseMigrationTestPoint.afterRename);

    _deleteOldSidecars(targetPath);
    _deleteFileQuietly(tempPath!);
    _deleteTempSidecars(tempPath!);
    _runHook(hooks, DatabaseMigrationTestPoint.afterCleanup);
  } on DatabaseSchemaVersionException {
    cleanup();
    rethrow;
  } on DatabaseOpenException {
    cleanup();
    rethrow;
  } catch (error) {
    cleanup();
    throw DatabaseOpenException(
      DatabaseOpenFailure.migrationFailed,
      cause: error,
    );
  }

  _cleanOwnResidue(directory);
  return openAppDatabase(
    fileName: productionDatabaseFileName,
    passphrase: deviceKey,
    directory: directory,
  );
}

/// Opens the device database for [namespace] using a random key from
/// [keyStore].
///
/// Production uses `nasab.db` and migrates an existing legacy-encrypted file
/// atomically without loss. Development uses `nasab_dev.db` and never reads,
/// migrates or touches `nasab.db` or a legacy development database.
Future<AppDatabase> openDeviceDatabase({
  required DeviceKeyStore keyStore,
  required DeviceKeyNamespace namespace,
  required String directoryPath,
  DatabaseMigrationTestHooks? migrationHooks,
}) async {
  final String deviceKey;
  try {
    deviceKey = await keyStore.getOrCreateDatabaseKey(namespace: namespace);
  } on DeviceKeyStoreException {
    rethrow;
  } catch (error) {
    throw DatabaseOpenException(
      DatabaseOpenFailure.keyUnavailable,
      cause: error,
    );
  }
  if (!_deviceKeyPattern.hasMatch(deviceKey)) {
    throw const DeviceKeyStoreException(DeviceKeyStoreFailureCode.keyInvalid);
  }

  final Directory directory = Directory(directoryPath);
  final bool isProduction = namespace == DeviceKeyNamespace.production;
  final String fileName = isProduction
      ? productionDatabaseFileName
      : developmentDatabaseFileName;
  if (!directory.existsSync()) {
    directory.createSync(recursive: true);
  }
  _cleanOwnResidue(directory);
  final File target = File(p.join(directory.path, fileName));

  if (!target.existsSync()) {
    return openAppDatabase(
      fileName: fileName,
      passphrase: deviceKey,
      directory: directory,
    );
  }

  final _ProbeResult probe = _probeTarget(directory, target, deviceKey);
  switch (probe.outcome) {
    case _ProbeOutcome.opened:
      return openAppDatabase(
        fileName: fileName,
        passphrase: deviceKey,
        directory: directory,
      );
    case _ProbeOutcome.newerSchema:
      throw DatabaseSchemaVersionException(
        probe.userVersion!,
        MigrationRegistry.currentVersion,
      );
    case _ProbeOutcome.transient:
      throw const DatabaseOpenException(DatabaseOpenFailure.transient);
    case _ProbeOutcome.corrupt:
      if (isProduction) {
        throw const DatabaseOpenException(
          DatabaseOpenFailure.legacyUnreadable,
        );
      }
      throw const DatabaseOpenException(
        DatabaseOpenFailure.wrongKeyOrCorrupt,
      );
    case _ProbeOutcome.wrongKeyOrCorrupt:
      if (!isProduction) {
        throw const DatabaseOpenException(
          DatabaseOpenFailure.wrongKeyOrCorrupt,
        );
      }
      return _migrateLegacyProduction(
        directory: directory,
        target: target,
        deviceKey: deviceKey,
        hooks: migrationHooks,
      );
  }
}
