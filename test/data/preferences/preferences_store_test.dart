import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/data/preferences/preferences_store.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('nasab_prefs_store_');
  });

  tearDown(() {
    for (int i = 0; i < 5; i++) {
      try {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
        break;
      } catch (_) {
        // Retry briefly for Windows file handles.
      }
    }
  });

  test('missing file reads as null, valid UTF-8 map reads back', () async {
    final PreferencesStore store = PreferencesStore.inDirectory(tempDir);
    expect(await store.read(), isNull);

    store.write(<String, String>{
      'language': 'arabic',
      'note': 'إعدادات — فارسی',
    });
    expect(await store.read(), <String, dynamic>{
      'language': 'arabic',
      'note': 'إعدادات — فارسی',
    });
    expect(
      () => tempDir
          .listSync()
          .map(
            (FileSystemEntity e) => e.path.split(Platform.pathSeparator).last,
          )
          .toList(),
      isNotNull,
    );
    expect(tempDir.listSync(), hasLength(1), reason: 'no temp files left');
  });

  test(
    'corrupt JSON or wrong root/value types throw PreferencesLoadException',
    () async {
      final PreferencesStore store = PreferencesStore.inDirectory(tempDir);
      for (final String payload in <String>[
        '{broken',
        '',
        '[]',
        '"text"',
        '{"language": 7}',
      ]) {
        store.file.writeAsStringSync(payload);
        await expectLater(
          store.read(),
          throwsA(isA<PreferencesLoadException>()),
          reason: payload,
        );
      }
    },
  );

  test('read failure throws PreferencesLoadException', () async {
    // The path is a directory, so reading it as a file fails.
    final Directory blocking = Directory(
      '${tempDir.path}/nasab_preferences.json',
    )..createSync();
    final PreferencesStore store = PreferencesStore.inDirectory(tempDir);
    await expectLater(store.read(), throwsA(isA<PreferencesLoadException>()));
    blocking.deleteSync();
  });

  test(
    'write failure throws and preserves original bytes with no temp residue',
    () {
      final File target = File('${tempDir.path}/nasab_preferences.json')
        ..writeAsStringSync(
          jsonEncode(<String, String>{'language': 'english'}),
          encoding: utf8,
        );
      final List<int> original = target.readAsBytesSync();

      final PreferencesStore store = PreferencesStore(
        target,
        beforeReplace: (File temporary, File destination) {
          expect(temporary.existsSync(), isTrue);
          expect(destination.path, target.path);
          throw const FileSystemException('injected replace failure');
        },
      );

      expect(
        () => store.write(<String, String>{'language': 'arabic'}),
        throwsA(isA<PreferencesWriteException>()),
      );
      expect(target.readAsBytesSync(), original);
      expect(
        tempDir
            .listSync()
            .map(
              (FileSystemEntity e) => e.path.split(Platform.pathSeparator).last,
            )
            .toList(),
        <String>['nasab_preferences.json'],
      );
    },
  );

  test('repeated writes are serialized last-wins and leave no temp files', () {
    final PreferencesStore store = PreferencesStore.inDirectory(tempDir);
    for (int i = 0; i < 5; i++) {
      store.write(<String, String>{'language': 'v$i'});
    }
    expect(store.file.readAsStringSync(), '{"language":"v4"}');
    expect(tempDir.listSync(), hasLength(1));
  });
}
