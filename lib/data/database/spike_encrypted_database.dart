// Experimental compatibility spike for N24.
// Proves that encrypted local storage (SQLite3MultipleCiphers via drift) works
// on the supported toolchain before adopting it in N25. This file is intentionally
// isolated and may be removed once the real schema lands.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'spike_encrypted_database.g.dart';

class SpikeEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get value => text()();
}

@DriftDatabase(tables: [SpikeEntries])
class SpikeEncryptedDatabase extends _$SpikeEncryptedDatabase {
  SpikeEncryptedDatabase(super.e);

  @override
  int get schemaVersion => 1;
}

/// Opens (or creates) an encrypted database file at [fileName] under the app
/// documents directory, using [passphrase] as the SQLCipher key.
///
/// Returns null and leaves the existing file untouched when opening fails
/// (wrong key, corrupt file, IO error) so a failed open never overwrites or
/// truncates the original database.
Future<SpikeEncryptedDatabase?> openSpikeEncryptedDatabase({
  required String fileName,
  required String passphrase,
  Directory? directory,
}) async {
  final dir = directory ?? await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, fileName));

  SpikeEncryptedDatabase? db;
  try {
    db = SpikeEncryptedDatabase(
      NativeDatabase.createInBackground(
        file,
        setup: (rawDb) {
          rawDb.execute("PRAGMA key = '$passphrase';");
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
    // Verify the encrypted cipher is actually active (not plain SQLite).
    final cipherRows = await db.customSelect('PRAGMA cipher;').get();
    if (cipherRows.isEmpty ||
        (cipherRows.first.data.values.isEmpty) ||
        (cipherRows.first.data.values.first?.toString().isEmpty ?? true)) {
      await db.close();
      return null;
    }
    // Force a read to surface wrong-key / corrupt-file failures eagerly.
    await db.select(db.spikeEntries).get();
    return db;
  } catch (_) {
    try {
      await db?.close();
    } catch (_) {}
    return null;
  }
}
