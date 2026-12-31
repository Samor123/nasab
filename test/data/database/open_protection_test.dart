import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nasab_open_');
  });

  tearDown(() async {
    for (int i = 0; i < 8; i++) {
      try {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
        break;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    }
  });

  test('invalid keys are rejected before creating any file', () async {
    for (final String key in <String>[
      '',
      '   ',
      "has'quote",
      'has\u0000nul',
      'x' * 4096,
    ]) {
      await expectLater(
        openAppDatabase(
          fileName: 'blank.db',
          passphrase: key,
          directory: tempDir,
        ),
        throwsA(
          isA<DatabaseOpenException>().having(
            (DatabaseOpenException e) => e.kind,
            'kind',
            DatabaseOpenFailure.invalidKey,
          ),
        ),
        reason: 'key length=${key.length}',
      );
      expect(File('${tempDir.path}/blank.db').existsSync(), isFalse);
      expect(tempDir.listSync(), isEmpty);
    }
  });

  test('wrong key throws typed error and preserves file and sidecars bytes', () async {
    final db = await openAppDatabase(
      fileName: 'locked.db',
      passphrase: 'correct',
      directory: tempDir,
    );
    await db.close();
    final File file = File('${tempDir.path}/locked.db');
    final String beforeMain = base64Encode(file.readAsBytesSync());
    expect(file.lengthSync(), greaterThan(0));

    // Add synthetic sidecar bytes to ensure a failed open does not touch them.
    final File dummyWal = File('${file.path}-wal')
      ..writeAsBytesSync(<int>[1, 2, 3, 4]);
    final String beforeWal = base64Encode(dummyWal.readAsBytesSync());

    await expectLater(
      openAppDatabase(
        fileName: 'locked.db',
        passphrase: 'wrong',
        directory: tempDir,
      ),
      throwsA(
        isA<DatabaseOpenException>().having(
          (DatabaseOpenException e) => e.kind,
          'kind',
          DatabaseOpenFailure.wrongKeyOrCorrupt,
        ),
      ),
    );
    expect(base64Encode(file.readAsBytesSync()), beforeMain);
    expect(base64Encode(dummyWal.readAsBytesSync()), beforeWal);
    expect(
      Directory(tempDir.path).listSync().map((e) => p.basename(e.path)).toSet(),
      <String>{'locked.db', 'locked.db-wal'},
    );

    // Correct key still opens the untouched database.
    final reopened = await openAppDatabase(
      fileName: 'locked.db',
      passphrase: 'correct',
      directory: tempDir,
    );
    await reopened.close();
    // Remove the synthetic invalid sidecar only after the checks above; a
    // successful reopen may legitimately recover and remove it.
    if (dummyWal.existsSync()) {
      dummyWal.deleteSync();
    }
  });

  test(
    'newer schema version throws typed version error without touching bytes',
    () async {
      final db = await openAppDatabase(
        fileName: 'newer.db',
        passphrase: 'k',
        directory: tempDir,
      );
      await db.customStatement('PRAGMA user_version = 99;');
      await db.close();
      final File file = File('${tempDir.path}/newer.db');
      final String before = base64Encode(file.readAsBytesSync());

      await expectLater(
        openAppDatabase(
          fileName: 'newer.db',
          passphrase: 'k',
          directory: tempDir,
        ),
        throwsA(
          isA<DatabaseSchemaVersionException>()
              .having(
                (DatabaseSchemaVersionException e) => e.found,
                'found',
                99,
              )
              .having(
                (DatabaseSchemaVersionException e) => e.supported,
                'supported',
                4,
              ),
        ),
      );
      expect(base64Encode(file.readAsBytesSync()), before);
      expect(Directory(tempDir.path).listSync(), hasLength(1));
    },
  );

  test('a quote in a key cannot inject PRAGMA syntax', () async {
    final db = await openAppDatabase(
      fileName: 'quoted.db',
      passphrase: 'abc',
      directory: tempDir,
    );
    await db.close();
    await expectLater(
      openAppDatabase(
        fileName: 'quoted.db',
        passphrase: "abc'; DROP TABLE trees; --",
        directory: tempDir,
      ),
      throwsA(
        isA<DatabaseOpenException>().having(
          (DatabaseOpenException e) => e.kind,
          'kind',
          DatabaseOpenFailure.invalidKey,
        ),
      ),
    );
    final raw = sqlite3.open(
      '${tempDir.path}/quoted.db',
      mode: OpenMode.readOnly,
    );
    raw.execute("PRAGMA key = 'abc';");
    expect(
      raw.select("SELECT name FROM sqlite_master WHERE name = 'trees';"),
      isNotEmpty,
    );
    raw.close();
  });

  test('failed open of a new database leaves no file behind', () async {
    final File blockingFile = File('${tempDir.path}/not_a_directory')
      ..writeAsStringSync('x');
    await expectLater(
      openAppDatabase(
        fileName: 'none.db',
        passphrase: 'k',
        directory: Directory(blockingFile.path),
      ),
      throwsA(isA<DatabaseOpenException>()),
    );
    expect(
      Directory(tempDir.path).listSync().map((e) => p.basename(e.path)),
      <String>['not_a_directory'],
    );
  });
}
