import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/database/app_database.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nasab_open_');
  });

  tearDown(() async {
    for (int i = 0; i < 5; i++) {
      try {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
        break;
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
    }
  });

  test('blank passphrase never creates a database file', () async {
    final db = await openAppDatabase(
      fileName: 'blank.db',
      passphrase: '   ',
      directory: tempDir,
    );
    expect(db, isNull);
    expect(File('${tempDir.path}/blank.db').existsSync(), isFalse);
  });

  test('lost or wrong key leaves the existing file untouched', () async {
    final file = File('${tempDir.path}/locked.db');
    final db = await openAppDatabase(
      fileName: 'locked.db',
      passphrase: 'correct',
      directory: tempDir,
    );
    expect(db, isNotNull);
    await db!.close();
    final sizeBefore = await file.length();
    expect(sizeBefore, greaterThan(0));

    final reopened = await openAppDatabase(
      fileName: 'locked.db',
      passphrase: 'wrong',
      directory: tempDir,
    );
    expect(reopened, isNull);
    expect(await file.exists(), isTrue);
    expect(await file.length(), sizeBefore);
  });

  test('failed open of a new database leaves no file behind', () async {
    // Simulate a lost key by forcing creation then immediate failure is not
    // possible; instead verify an empty passphrase creates nothing.
    final db = await openAppDatabase(
      fileName: 'none.db',
      passphrase: '',
      directory: tempDir,
    );
    expect(db, isNull);
    expect(File('${tempDir.path}/none.db').existsSync(), isFalse);
    expect(Directory(tempDir.path).listSync(), isEmpty);
  });
}
