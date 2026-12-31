import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart';
import 'package:nasab/data/database/device_database.dart';
import 'package:nasab/domain/ports/device_key_store.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/database_fixtures.dart';
import '../../support/fake_device_key_store.dart';

void _expectLosslessSyntheticData(
  Map<String, Object?> summary, {
  required int expectedPeople,
  required bool expectV2,
  int expectedUserVersion = 3,
}) {
  expect(summary['treeNames'], <String>[syntheticTreeName]);
  expect(summary['userVersion'], expectedUserVersion);
  final Map<String, int> counts = summary['counts']! as Map<String, int>;
  expect(counts['trees'], 1);
  expect(counts['people'], expectedPeople);
  expect(counts['parent_links'], 1);
  expect(counts['unions'], 1);
  expect(counts['claims'], 1);
  expect(counts['duplicate_suspicions'], 1);
  if (expectV2) {
    expect(counts['breastfeeding_links'], 1);
  }
  final List<Object?> names = summary['personNames']! as List<Object?>;
  expect(names, contains(syntheticArabicName));
  expect(names, contains(syntheticPersianName));
  if (expectedPeople >= 4) {
    expect(names, contains(syntheticLatePersonName));
  }
  final Map<String, Object?> firstPerson =
      (summary['people']! as List<Object?>).first! as Map<String, Object?>;
  expect(firstPerson['display_name'], syntheticArabicName);
  expect(firstPerson['birth_calendar'], 'hijri');
  expect(firstPerson['birth_is_approximate'], 1);
  expect(firstPerson['notes'], 'ملاحظة عربية');
  expect(
    (summary['claims']! as List<Object?>).first,
    containsPair('relation', 'fullBrother'),
  );
  expect(
    (summary['unions']! as List<Object?>).first,
    containsPair('start_raw', '1395هـ'),
  );
  if (expectV2) {
    expect((summary['feeding']! as List<Object?>).first, <String, Object?>{
      'tree_id': 'tree-1',
      'child_id': 'p3',
      'wet_nurse_id': 'p2',
    });
  }
}

void main() {
  test(
    'migrates v2 legacy DB with real WAL losslessly and rejects old key',
    () async {
      final Directory dir = createTempDir('nasab_migrate_wal_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
        schemaVersion: 2,
        withUncheckpointedWal: true,
      );
      final String path = p.join(dir.path, 'nasab.db');
      expect(File('$path-wal').existsSync(), isTrue);
      final File unrelated = File(p.join(dir.path, 'unrelated.txt'))
        ..writeAsStringSync('do not touch');
      final FakeDeviceKeyStore keys = FakeDeviceKeyStore();

      final AppDatabase db = await openDeviceDatabase(
        keyStore: keys,
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await db.close();

      expect(keys.calls, <DeviceKeyNamespace>[DeviceKeyNamespace.production]);
      expect(opensWithKey(path, legacyDevicePassphrase), isFalse);
      expect(opensWithKey(path, deviceKeyA), isTrue);
      _expectLosslessSyntheticData(
        inspectSyntheticDatabase(path, deviceKeyA),
        expectedPeople: 4,
        expectV2: true,
      );
      expect(unrelated.readAsStringSync(), 'do not touch');
      expect(File('$path-wal').existsSync(), isFalse);
      expect(File('$path-shm').existsSync(), isFalse);
      expect(File('$path-journal').existsSync(), isFalse);
      expect(File('$path.bak').existsSync(), isFalse);
      expectNoOwnMigrationResidue(dir);

      // Reopening is idempotent and still does not need the legacy key.
      final AppDatabase again = await openDeviceDatabase(
        keyStore: keys,
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await again.close();
      expect(keys.calls, <DeviceKeyNamespace>[
        DeviceKeyNamespace.production,
        DeviceKeyNamespace.production,
      ]);
    },
  );

  test(
    'migrates legacy v1 and lets drift create the v2 table losslessly',
    () async {
      final Directory dir = createTempDir('nasab_migrate_v1_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
        schemaVersion: 1,
      );
      final String path = p.join(dir.path, 'nasab.db');

      final AppDatabase db = await openDeviceDatabase(
        keyStore: FakeDeviceKeyStore(),
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await db.close();

      expect(opensWithKey(path, legacyDevicePassphrase), isFalse);
      expect(opensWithKey(path, deviceKeyA), isTrue);
      final Map<String, Object?> summary = inspectSyntheticDatabase(
        path,
        deviceKeyA,
      );
      _expectLosslessSyntheticData(summary, expectedPeople: 3, expectV2: false);
      expect(
        (summary['counts']! as Map<String, int>)['breastfeeding_links'],
        0,
      );
      expectNoOwnMigrationResidue(dir);
    },
  );

  test(
    'leaked legacy copy remains openable with the old key forever',
    () async {
      final Directory dir = createTempDir('nasab_migrate_leak_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
        schemaVersion: 2,
      );
      final File leaked = File(p.join(dir.path, 'leaked.db'));
      File(p.join(dir.path, 'nasab.db')).copySync(leaked.path);
      expect(opensWithKey(leaked.path, legacyDevicePassphrase), isTrue);

      final AppDatabase db = await openDeviceDatabase(
        keyStore: FakeDeviceKeyStore(),
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await db.close();

      // Original migrated; leaked copy is still legacy-openable and never opens
      // with the device key.
      expect(
        opensWithKey(p.join(dir.path, 'nasab.db'), legacyDevicePassphrase),
        isFalse,
      );
      expect(opensWithKey(leaked.path, legacyDevicePassphrase), isTrue);
      expect(opensWithKey(leaked.path, deviceKeyA), isFalse);
      _expectLosslessSyntheticData(
        inspectSyntheticDatabase(leaked.path, legacyDevicePassphrase),
        expectedPeople: 3,
        expectV2: true,
        expectedUserVersion: 2,
      );
    },
  );

  test(
    'migration cleans own residues and leaves unrelated files untouched',
    () async {
      final Directory dir = createTempDir('nasab_migrate_residue_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
        schemaVersion: 2,
        withUncheckpointedWal: true,
      );
      File(p.join(dir.path, '.nasab-migrate-stale.tmp')).writeAsStringSync('x');
      File(p.join(dir.path, 'nasab.db.migrate-9-9.tmp')).writeAsStringSync('x');
      final Directory probe = Directory(p.join(dir.path, '.nasab-probe-stale'))
        ..createSync();
      File(p.join(probe.path, 'a.db')).writeAsStringSync('x');
      final File keep = File(p.join(dir.path, 'keep.txt'))
        ..writeAsStringSync('keep');

      final AppDatabase db = await openDeviceDatabase(
        keyStore: FakeDeviceKeyStore(),
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await db.close();

      expect(
        File(p.join(dir.path, '.nasab-migrate-stale.tmp')).existsSync(),
        isFalse,
      );
      expect(
        File(p.join(dir.path, 'nasab.db.migrate-9-9.tmp')).existsSync(),
        isFalse,
      );
      expect(probe.existsSync(), isFalse);
      expect(keep.readAsStringSync(), 'keep');
      expectNoOwnMigrationResidue(dir);
    },
  );

  test(
    'legacy newer schema version is rejected without touching bytes',
    () async {
      final Directory dir = createTempDir('nasab_migrate_newer_legacy_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
        schemaVersion: 2,
      );
      final String path = p.join(dir.path, 'nasab.db');
      final Database raw = sqlite3.open(path);
      raw.execute("PRAGMA key = '$legacyDevicePassphrase';");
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
      expect(opensWithKey(path, legacyDevicePassphrase), isTrue);
      expectNoOwnMigrationResidue(dir);
    },
  );

  for (final DatabaseMigrationTestPoint failPoint
      in DatabaseMigrationTestPoint.values) {
    test(
      'injected failure at ${failPoint.name} leaves a valid database and retries',
      () async {
        final Directory dir = createTempDir('nasab_migrate_hook_');
        await createSyntheticEncryptedDatabase(
          directory: dir,
          fileName: 'nasab.db',
          passphrase: legacyDevicePassphrase,
          schemaVersion: 2,
          withUncheckpointedWal:
              failPoint == DatabaseMigrationTestPoint.afterCheckpoint,
        );
        final String path = p.join(dir.path, 'nasab.db');
        final bool renamed =
            failPoint == DatabaseMigrationTestPoint.afterRename ||
            failPoint == DatabaseMigrationTestPoint.afterCleanup;

        await expectLater(
          openDeviceDatabase(
            keyStore: FakeDeviceKeyStore(),
            namespace: DeviceKeyNamespace.production,
            directoryPath: dir.path,
            migrationHooks: DatabaseMigrationTestHooks(
              onPoint: (DatabaseMigrationTestPoint point) {
                if (point == failPoint) {
                  throw StateError('injected failure at ${point.name}');
                }
              },
            ),
          ),
          throwsA(
            isA<DatabaseOpenException>().having(
              (DatabaseOpenException e) => e.kind,
              'kind',
              DatabaseOpenFailure.migrationFailed,
            ),
          ),
        );

        expectNoOwnMigrationResidue(dir);
        if (renamed) {
          expect(opensWithKey(path, deviceKeyA), isTrue);
          expect(opensWithKey(path, legacyDevicePassphrase), isFalse);
        } else {
          expect(opensWithKey(path, legacyDevicePassphrase), isTrue);
          expect(opensWithKey(path, deviceKeyA), isFalse);
        }

        // Retry must succeed idempotently and preserve all data.
        final AppDatabase db = await openDeviceDatabase(
          keyStore: FakeDeviceKeyStore(),
          namespace: DeviceKeyNamespace.production,
          directoryPath: dir.path,
        );
        await db.close();
        expect(opensWithKey(path, deviceKeyA), isTrue);
        expect(opensWithKey(path, legacyDevicePassphrase), isFalse);
        _expectLosslessSyntheticData(
          inspectSyntheticDatabase(path, deviceKeyA),
          expectedPeople:
              failPoint == DatabaseMigrationTestPoint.afterCheckpoint ? 4 : 3,
          expectV2: true,
        );
        expectNoOwnMigrationResidue(dir);
      },
    );
  }

  test(
    'busy checkpoint aborts migration and preserves legacy data and WAL',
    () async {
      final Directory dir = createTempDir('nasab_migrate_busy_');
      await createSyntheticEncryptedDatabase(
        directory: dir,
        fileName: 'nasab.db',
        passphrase: legacyDevicePassphrase,
        schemaVersion: 2,
      );
      final String path = p.join(dir.path, 'nasab.db');
      final File unrelated = File(p.join(dir.path, 'keep.txt'))
        ..writeAsStringSync('k');
      final Database locker = sqlite3.open(path);
      try {
        locker.execute("PRAGMA key = '$legacyDevicePassphrase';");
        locker.execute('BEGIN IMMEDIATE;');
        await expectLater(
          openDeviceDatabase(
            keyStore: FakeDeviceKeyStore(),
            namespace: DeviceKeyNamespace.production,
            directoryPath: dir.path,
          ),
          throwsA(isA<DatabaseOpenException>()),
        );
      } finally {
        try {
          locker.execute('ROLLBACK;');
        } catch (_) {}
        locker.close();
      }
      expect(opensWithKey(path, legacyDevicePassphrase), isTrue);
      expect(opensWithKey(path, deviceKeyA), isFalse);
      expect(unrelated.readAsStringSync(), 'k');
      expectNoOwnMigrationResidue(dir);

      final AppDatabase db = await openDeviceDatabase(
        keyStore: FakeDeviceKeyStore(),
        namespace: DeviceKeyNamespace.production,
        directoryPath: dir.path,
      );
      await db.close();
      expect(opensWithKey(path, deviceKeyA), isTrue);
      _expectLosslessSyntheticData(
        inspectSyntheticDatabase(path, deviceKeyA),
        expectedPeople: 3,
        expectV2: true,
      );
    },
  );
}
