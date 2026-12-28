import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/spike_encrypted_database.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nasab_spike_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('save and reopen with same key reads the synthetic row', () async {
    const fileName = 'spike.db';
    final db1 = await openSpikeEncryptedDatabase(
      fileName: fileName,
      passphrase: 'correct-key',
      directory: tempDir,
    );
    expect(db1, isNotNull);
    await db1!
        .into(db1.spikeEntries)
        .insert(SpikeEntriesCompanion.insert(value: 'synthetic-1'));
    await db1.close();

    final db2 = await openSpikeEncryptedDatabase(
      fileName: fileName,
      passphrase: 'correct-key',
      directory: tempDir,
    );
    expect(db2, isNotNull);
    final rows = await db2!.select(db2.spikeEntries).get();
    expect(rows, hasLength(1));
    expect(rows.first.value, 'synthetic-1');
    await db2.close();
  });

  test('wrong key does not read data and does not destroy the file', () async {
    const fileName = 'spike.db';
    final db1 = await openSpikeEncryptedDatabase(
      fileName: fileName,
      passphrase: 'correct-key',
      directory: tempDir,
    );
    expect(db1, isNotNull);
    await db1!
        .into(db1.spikeEntries)
        .insert(SpikeEntriesCompanion.insert(value: 'secret'));
    await db1.close();

    final originalSize = await File('${tempDir.path}/$fileName').length();

    // Wrong key: open must not return a usable handle reading the data.
    final wrong = await openSpikeEncryptedDatabase(
      fileName: fileName,
      passphrase: 'wrong-key',
      directory: tempDir,
    );
    // Either null (safe failure) or unable to read rows.
    if (wrong != null) {
      try {
        await wrong.select(wrong.spikeEntries).get();
        fail('wrong key must not silently read data');
      } catch (_) {
        // expected
      }
      await wrong.close();
    }

    // Original file must still exist with its original size (no truncation).
    final file = File('${tempDir.path}/$fileName');
    expect(await file.exists(), isTrue);
    expect(await file.length(), originalSize);

    // Correct key still works afterwards.
    final good = await openSpikeEncryptedDatabase(
      fileName: fileName,
      passphrase: 'correct-key',
      directory: tempDir,
    );
    expect(good, isNotNull);
    final rows = await good!.select(good.spikeEntries).get();
    expect(rows, hasLength(1));
    expect(rows.first.value, 'secret');
    await good.close();
  });

  test('missing file creates a new empty encrypted database', () async {
    const fileName = 'missing.db';
    final db = await openSpikeEncryptedDatabase(
      fileName: fileName,
      passphrase: 'k',
      directory: tempDir,
    );
    expect(db, isNotNull);
    final rows = await db!.select(db.spikeEntries).get();
    expect(rows, isEmpty);
    await db.close();
    expect(await File('${tempDir.path}/$fileName').exists(), isTrue);
  });
}
