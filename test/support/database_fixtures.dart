import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

const String syntheticTreeName = 'عائلة الاختبار — فارسی';
const String syntheticPersianName = 'پریسا';
const String syntheticArabicName = 'أحمد';
const String syntheticLatePersonName = 'زهرة';
const String syntheticClaimRelative = 'فاطمة';

Directory createTempDir(String prefix) {
  final Directory dir = Directory.systemTemp.createTempSync(prefix);
  addTearDown(() async {
    for (int i = 0; i < 8; i++) {
      try {
        if (dir.existsSync()) {
          dir.deleteSync(recursive: true);
        }
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    }
  });
  return dir;
}

/// Creates a synthetic encrypted database with rows in every table.
///
/// The database is built in a separate directory and copied into [directory]
/// so an uncheckpointed WAL can be preserved by copying main + sidecars while
/// the writer connection is still open, then closing the source only.
Future<void> createSyntheticEncryptedDatabase({
  required Directory directory,
  required String fileName,
  required String passphrase,
  int schemaVersion = 2,
  bool withUncheckpointedWal = false,
}) async {
  final Directory source = Directory.systemTemp.createTempSync(
    'nasab_seed_src_',
  );
  try {
    final db = await openAppDatabase(
      fileName: fileName,
      passphrase: passphrase,
      directory: source,
    );
    await db.close();

    final String sourcePath = p.join(source.path, fileName);
    final Database raw = sqlite3.open(sourcePath);
    try {
      raw.execute("PRAGMA key = '${passphrase.replaceAll("'", "''")}';");
      if (schemaVersion < 4) {
        raw.execute('DROP TABLE IF EXISTS merge_records;');
      }
      if (schemaVersion < 3) {
        // The fixture database was opened with the current v4 schema; strip
        // the v3/v4-only pieces so migration from v1/v2 is exercised for real.
        raw.execute('ALTER TABLE unions DROP COLUMN consummation;');
        raw.execute('ALTER TABLE unions DROP COLUMN acknowledged_claim_ids;');
        if (schemaVersion == 1) {
          raw.execute('DROP TABLE IF EXISTS breastfeeding_links;');
          raw.execute('PRAGMA user_version = 1;');
        } else {
          raw.execute(
            'ALTER TABLE breastfeeding_links DROP COLUMN wet_nurse_husband_id;',
          );
          raw.execute('PRAGMA user_version = 2;');
        }
      } else if (schemaVersion == 3) {
        raw.execute('PRAGMA user_version = 3;');
      } else {
        raw.execute('PRAGMA user_version = 4;');
      }

      raw.execute(
        'INSERT INTO trees (id, name, owner_id, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?);',
        <Object?>[
          'tree-1',
          syntheticTreeName,
          'p1',
          1700000000000,
          1700000000001,
        ],
      );
      raw.execute(
        'INSERT INTO people '
        '(tree_id, id, display_name, sex, life_status, birth_year, '
        'birth_calendar, birth_raw, birth_is_approximate, death_year, '
        'death_raw, death_is_approximate, notes) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          'tree-1',
          'p1',
          syntheticArabicName,
          'M',
          'living',
          1950,
          'hijri',
          '1370هـ تقريبًا',
          1,
          null,
          null,
          0,
          'ملاحظة عربية',
        ],
      );
      raw.execute(
        'INSERT INTO people '
        '(tree_id, id, display_name, sex, life_status, birth_year, '
        'birth_calendar, birth_raw, birth_is_approximate, death_raw, '
        'death_is_approximate) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          'tree-1',
          'p2',
          syntheticPersianName,
          'F',
          'unknown',
          1955,
          'gregorian',
          'about 1955',
          0,
          null,
          0,
        ],
      );
      raw.execute(
        'INSERT INTO parent_links '
        '(tree_id, parent_id, child_id, role, type, status) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>['tree-1', 'p1', 'p3', 'father', 'biological', 'confirmed'],
      );
      raw.execute(
        'INSERT INTO people '
        '(tree_id, id, display_name, sex, life_status, birth_is_approximate, '
        'death_is_approximate) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>['tree-1', 'p3', 'سالم', 'M', 'living', 0, 0],
      );
      raw.execute(
        'INSERT INTO unions '
        '(tree_id, id, person_a_id, person_b_id, state, start_year, '
        'start_calendar, start_raw, end_year, end_raw) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          'tree-1',
          'u1',
          'p1',
          'p2',
          'current',
          1975,
          'hijri',
          '1395هـ',
          null,
          null,
        ],
      );
      raw.execute(
        'INSERT INTO claims '
        '(tree_id, id, subject_id, relative_id, relation, source, status) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          'tree-1',
          'c1',
          'p1',
          'p3',
          'fullBrother',
          'userEntered',
          'declared',
        ],
      );
      raw.execute(
        'INSERT INTO duplicate_suspicions '
        '(tree_id, id, first_person_id, second_person_id, source) '
        'VALUES (?, ?, ?, ?, ?);',
        <Object?>['tree-1', 's1', 'p2', 'p3', 'userReported'],
      );
      if (schemaVersion >= 2) {
        raw.execute(
          'INSERT INTO breastfeeding_links (tree_id, child_id, wet_nurse_id) '
          'VALUES (?, ?, ?);',
          <Object?>['tree-1', 'p3', 'p2'],
        );
      }

      if (withUncheckpointedWal) {
        raw.execute('PRAGMA journal_mode = WAL;');
        raw.execute('PRAGMA wal_autocheckpoint = 0;');
        // The late row lives only in the -wal until a migration checkpoints.
        raw.execute(
          'INSERT INTO people '
          '(tree_id, id, display_name, sex, life_status, birth_is_approximate, '
          'death_is_approximate) '
          'VALUES (?, ?, ?, ?, ?, ?, ?);',
          <Object?>[
            'tree-1',
            'p4',
            syntheticLatePersonName,
            'F',
            'living',
            0,
            0,
          ],
        );
        if (!directory.existsSync()) {
          directory.createSync(recursive: true);
        }
        for (final String suffix in const <String>['', '-wal', '-shm']) {
          final File from = File('$sourcePath$suffix');
          if (from.existsSync()) {
            from.copySync(p.join(directory.path, '$fileName$suffix'));
          }
        }
        raw.close();
        expect(
          File(p.join(directory.path, '$fileName-wal')).existsSync(),
          isTrue,
          reason: 'WAL fixture must include a real non-empty -wal sidecar',
        );
        expect(
          File(p.join(directory.path, '$fileName-wal')).lengthSync(),
          greaterThan(0),
        );
        return;
      }

      raw.close();
      if (!directory.existsSync()) {
        directory.createSync(recursive: true);
      }
      File(sourcePath).copySync(p.join(directory.path, fileName));
    } catch (_) {
      try {
        raw.close();
      } catch (_) {}
      rethrow;
    }
  } finally {
    try {
      source.deleteSync(recursive: true);
    } catch (_) {}
  }
}

/// Returns whether [path] opens and reads with [key] without throwing.
bool opensWithKey(String path, String key) {
  Database? db;
  try {
    db = sqlite3.open(path, mode: OpenMode.readOnly);
    db.execute("PRAGMA key = '${key.replaceAll("'", "''")}';");
    db.select('SELECT count(*) FROM sqlite_master').first;
    return true;
  } catch (_) {
    return false;
  } finally {
    db?.close();
  }
}

/// Reads a compact, deterministic summary of synthetic data using [key].
Map<String, Object?> inspectSyntheticDatabase(String path, String key) {
  Database? db;
  try {
    db = sqlite3.open(path, mode: OpenMode.readOnly);
    db.execute("PRAGMA key = '${key.replaceAll("'", "''")}';");
    final List<String> tables = db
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
          db.select('SELECT count(*) AS c FROM "$quoted";').first['c'] as int;
    }
    final int userVersion =
        db.select('PRAGMA user_version;').first.values.first as int;
    final List<String> treeNames = db
        .select('SELECT name FROM trees ORDER BY id;')
        .map((Row row) => row['name'] as String)
        .toList();
    final List<String> personNames = db
        .select('SELECT display_name FROM people ORDER BY id;')
        .map((Row row) => row['display_name'] as String)
        .toList();
    final List<Map<String, Object?>> claims = db
        .select(
          'SELECT id, subject_id, relative_id, relation, source, status '
          'FROM claims ORDER BY id;',
        )
        .map((Row row) => Map<String, Object?>.from(row))
        .toList();
    final List<Map<String, Object?>> people = db
        .select(
          'SELECT id, display_name, sex, life_status, birth_year, '
          'birth_calendar, birth_raw, birth_is_approximate, notes '
          'FROM people ORDER BY id;',
        )
        .map((Row row) => Map<String, Object?>.from(row))
        .toList();
    final List<Map<String, Object?>> unions = db
        .select(
          'SELECT id, person_a_id, person_b_id, state, start_calendar, '
          'start_raw FROM unions ORDER BY id;',
        )
        .map((Row row) => Map<String, Object?>.from(row))
        .toList();
    final List<Map<String, Object?>> suspicions = db
        .select(
          'SELECT id, first_person_id, second_person_id, source '
          'FROM duplicate_suspicions ORDER BY id;',
        )
        .map((Row row) => Map<String, Object?>.from(row))
        .toList();
    final bool hasFeeding = tables.contains('breastfeeding_links');
    final List<Map<String, Object?>> feeding = hasFeeding
        ? db
              .select(
                'SELECT tree_id, child_id, wet_nurse_id '
                'FROM breastfeeding_links ORDER BY child_id;',
              )
              .map((Row row) => Map<String, Object?>.from(row))
              .toList()
        : const <Map<String, Object?>>[];
    return <String, Object?>{
      'userVersion': userVersion,
      'counts': counts,
      'treeNames': treeNames,
      'personNames': personNames,
      'people': people,
      'claims': claims,
      'unions': unions,
      'suspicions': suspicions,
      'feeding': feeding,
    };
  } finally {
    db?.close();
  }
}

/// Base64 snapshot of every regular file under [directory], by relative path.
Map<String, String> snapshotDirectoryFiles(Directory directory) {
  final Map<String, String> result = <String, String>{};
  if (!directory.existsSync()) {
    return result;
  }
  final String root = directory.absolute.path;
  for (final FileSystemEntity entity in directory.listSync(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File) {
      continue;
    }
    final String relative = entity.absolute.path
        .substring(root.length + 1)
        .replaceAll(r'\', '/');
    result[relative] = base64Encode(entity.readAsBytesSync());
  }
  final List<String> keys = result.keys.toList()..sort();
  return <String, String>{for (final String key in keys) key: result[key]!};
}

void expectNoOwnMigrationResidue(Directory directory) {
  for (final FileSystemEntity entity in directory.listSync()) {
    final String name = p.basename(entity.path);
    expect(
      name.startsWith('.nasab-probe-'),
      isFalse,
      reason: 'probe directory left behind: $name',
    );
    expect(
      name.startsWith('.nasab-migrate-') && name.endsWith('.tmp'),
      isFalse,
      reason: 'migration temp left behind: $name',
    );
    expect(
      RegExp(r'^nasab(_dev)?\.db\.migrate-.*\.tmp$').hasMatch(name),
      isFalse,
      reason: 'migration temp left behind: $name',
    );
  }
}
