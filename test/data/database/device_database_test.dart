import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart';
import 'package:nasab/data/database/device_database.dart';
import 'package:nasab/domain/ports/device_key_store.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/database_fixtures.dart';
import '../../support/fake_device_key_store.dart';

void main() {
  test('fresh production database uses only the device key', () async {
    final Directory dir = createTempDir('nasab_device_fresh_');
    final FakeDeviceKeyStore keys = FakeDeviceKeyStore();

    final AppDatabase db = await openDeviceDatabase(
      keyStore: keys,
      namespace: DeviceKeyNamespace.production,
      directoryPath: dir.path,
    );
    await db.close();

    expect(keys.calls, <DeviceKeyNamespace>[DeviceKeyNamespace.production]);
    final File file = File(p.join(dir.path, 'nasab.db'));
    expect(file.existsSync(), isTrue);
    expect(opensWithKey(file.path, deviceKeyA), isTrue);
    expect(opensWithKey(file.path, legacyDevicePassphrase), isFalse);
    expectNoOwnMigrationResidue(dir);
  });

  test(
    'development database is separate and never touches production file',
    () async {
      final Directory dir = createTempDir('nasab_device_dev_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
        withUncheckpointedWal: true,
      );
      final String productionBefore = snapshotDirectoryFiles(dir)['nasab.db']!;
      final String walBefore = snapshotDirectoryFiles(dir)['nasab.db-wal']!;
      final FakeDeviceKeyStore keys = FakeDeviceKeyStore();

      final AppDatabase db = await openDeviceDatabase(
        keyStore: keys,
        namespace: DeviceKeyNamespace.development,
        directoryPath: dir.path,
      );
      await db.close();

      expect(keys.calls, <DeviceKeyNamespace>[DeviceKeyNamespace.development]);
      final Map<String, String> after = snapshotDirectoryFiles(dir);
      expect(after['nasab.db'], productionBefore);
      expect(after['nasab.db-wal'], walBefore);
      final String devPath = p.join(dir.path, 'nasab_dev.db');
      expect(File(devPath).existsSync(), isTrue);
      expect(opensWithKey(devPath, deviceKeyB), isTrue);
      expect(opensWithKey(devPath, legacyDevicePassphrase), isFalse);
      // The legacy production DB is still untouched and openable with its key.
      expect(
        opensWithKey(p.join(dir.path, 'nasab.db'), legacyDevicePassphrase),
        isTrue,
      );
    },
  );

  test('development never migrates a legacy-encrypted dev file', () async {
    final Directory dir = createTempDir('nasab_device_dev_legacy_');
    await createSyntheticEncryptedDatabase(
      directory: dir,
      fileName: 'nasab_dev.db',
      passphrase: legacyDevicePassphrase,
    );
    final Map<String, String> before = snapshotDirectoryFiles(dir);

    await expectLater(
      openDeviceDatabase(
        keyStore: FakeDeviceKeyStore(),
        namespace: DeviceKeyNamespace.development,
        directoryPath: dir.path,
      ),
      throwsA(
        isA<DatabaseOpenException>().having(
          (DatabaseOpenException e) => e.kind,
          'kind',
          DatabaseOpenFailure.wrongKeyOrCorrupt,
        ),
      ),
    );
    expect(snapshotDirectoryFiles(dir), before);
    expect(
      opensWithKey(p.join(dir.path, 'nasab_dev.db'), legacyDevicePassphrase),
      isTrue,
    );
    expectNoOwnMigrationResidue(dir);
  });

  test(
    'device key failure touches no file and does not create a database',
    () async {
      final Directory dir = createTempDir('nasab_device_key_fail_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
      );
      final Map<String, String> before = snapshotDirectoryFiles(dir);
      final FakeDeviceKeyStore keys = FakeDeviceKeyStore(
        error: const DeviceKeyStoreException(
          DeviceKeyStoreFailureCode.keyStoreUnavailable,
        ),
      );

      await expectLater(
        openDeviceDatabase(
          keyStore: keys,
          namespace: DeviceKeyNamespace.production,
          directoryPath: dir.path,
        ),
        throwsA(isA<DeviceKeyStoreException>()),
      );
      expect(snapshotDirectoryFiles(dir), before);

      final Directory emptyDir = createTempDir('nasab_device_key_empty_');
      await expectLater(
        openDeviceDatabase(
          keyStore: keys,
          namespace: DeviceKeyNamespace.production,
          directoryPath: emptyDir.path,
        ),
        throwsA(isA<DeviceKeyStoreException>()),
      );
      expect(emptyDir.listSync(), isEmpty);
    },
  );

  test(
    'malformed device key is rejected before touching the directory',
    () async {
      final Directory dir = createTempDir('nasab_device_bad_key_');
      final FakeDeviceKeyStore keys = FakeDeviceKeyStore(
        keys: <DeviceKeyNamespace, String>{
          DeviceKeyNamespace.production: 'not-a-hex-key',
        },
      );
      await expectLater(
        openDeviceDatabase(
          keyStore: keys,
          namespace: DeviceKeyNamespace.production,
          directoryPath: dir.path,
        ),
        throwsA(
          isA<DeviceKeyStoreException>().having(
            (DeviceKeyStoreException e) => e.code,
            'code',
            DeviceKeyStoreFailureCode.keyInvalid,
          ),
        ),
      );
      expect(dir.listSync(), isEmpty);
    },
  );

  test(
    'existing device-key database opens again and rejects legacy key',
    () async {
      final Directory dir = createTempDir('nasab_device_reopen_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: deviceKeyA,
      );
      final FakeDeviceKeyStore keys = FakeDeviceKeyStore();

      final AppDatabase db = await openDeviceDatabase(
        keyStore: keys,
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await db.close();

      expect(keys.calls, <DeviceKeyNamespace>[DeviceKeyNamespace.production]);
      expect(opensWithKey(p.join(dir.path, 'nasab.db'), deviceKeyA), isTrue);
      expect(
        opensWithKey(p.join(dir.path, 'nasab.db'), legacyDevicePassphrase),
        isFalse,
      );
      expectNoOwnMigrationResidue(dir);
    },
  );

  test(
    'unreadable production file fails explicitly without modification',
    () async {
      final Directory dir = createTempDir('nasab_device_corrupt_');
      final File file = File(p.join(dir.path, 'nasab.db'))
        ..writeAsBytesSync(List<int>.generate(4096, (int i) => (i * 31) % 251));
      final Map<String, String> before = snapshotDirectoryFiles(dir);

      await expectLater(
        openDeviceDatabase(
          keyStore: FakeDeviceKeyStore(),
          namespace: DeviceKeyNamespace.production,
          directoryPath: dir.path,
        ),
        throwsA(
          isA<DatabaseOpenException>().having(
            (DatabaseOpenException e) => e.kind,
            'kind',
            DatabaseOpenFailure.legacyUnreadable,
          ),
        ),
      );
      expect(snapshotDirectoryFiles(dir), before);
      expect(file.existsSync(), isTrue);
      expectNoOwnMigrationResidue(dir);
    },
  );

  test('newer device-key schema is rejected before any write', () async {
    final Directory dir = createTempDir('nasab_device_newer_');
    final File file = File(p.join(dir.path, 'nasab.db'));
    final AppDatabase created = await openAppDatabase(
      fileName: 'nasab.db',
      passphrase: deviceKeyA,
      directory: dir,
    );
    await created.close();
    final Database raw = sqlite3.open(file.path);
    raw.execute("PRAGMA key = '$deviceKeyA';");
    raw.execute('PRAGMA user_version = 99;');
    raw.close();
    final Map<String, String> before = snapshotDirectoryFiles(dir);

    await expectLater(
      openDeviceDatabase(
        keyStore: FakeDeviceKeyStore(),
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      ),
      throwsA(
        isA<DatabaseSchemaVersionException>().having(
          (DatabaseSchemaVersionException e) => e.found,
          'found',
          99,
        ),
      ),
    );
    expect(snapshotDirectoryFiles(dir), before);
    expectNoOwnMigrationResidue(dir);
  });

  test(
    'stale own residues are cleaned but unrelated files are preserved',
    () async {
      final Directory dir = createTempDir('nasab_device_cleanup_');
      File(p.join(dir.path, '.nasab-migrate-old.tmp'))
          .writeAsStringSync('stale');
      File(p.join(dir.path, 'nasab.db.migrate-1-1.tmp'))
          .writeAsStringSync('stale');
      final Directory probe = Directory(p.join(dir.path, '.nasab-probe-old'))
        ..createSync();
      File(p.join(probe.path, 'shadow.db')).writeAsStringSync('stale');
      final File unrelated = File(p.join(dir.path, 'keep-me.txt'))
        ..writeAsStringSync('user file');

      final AppDatabase db = await openDeviceDatabase(
        keyStore: FakeDeviceKeyStore(),
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await db.close();

      expect(
        File(p.join(dir.path, '.nasab-migrate-old.tmp')).existsSync(),
        isFalse,
      );
      expect(
        File(p.join(dir.path, 'nasab.db.migrate-1-1.tmp')).existsSync(),
        isFalse,
      );
      expect(probe.existsSync(), isFalse);
      expect(unrelated.existsSync(), isTrue);
      expect(unrelated.readAsStringSync(), 'user file');
      expectNoOwnMigrationResidue(dir);
    },
  );

  test(
    'locked device-key database reports transient and skips legacy',
    () async {
      final Directory dir = createTempDir('nasab_device_locked_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: deviceKeyA,
      );
      final String path = p.join(dir.path, 'nasab.db');
      final Database locker = sqlite3.open(path);
      try {
        locker.execute("PRAGMA key = '$deviceKeyA';");
        locker.execute('BEGIN EXCLUSIVE;');
        await expectLater(
          openDeviceDatabase(
            keyStore: FakeDeviceKeyStore(),
            namespace: DeviceKeyNamespace.production,
            directoryPath: dir.path,
          ),
          throwsA(
            isA<DatabaseOpenException>().having(
              (DatabaseOpenException e) => e.kind,
              'kind',
              DatabaseOpenFailure.transient,
            ),
          ),
        );
        expectNoOwnMigrationResidue(dir);
      } finally {
        try {
          locker.execute('ROLLBACK;');
        } catch (_) {}
        locker.close();
      }
    },
  );
}
