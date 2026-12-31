import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/data/preferences/preferences_store.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('nasab_prefs_ctrl_');
  });

  tearDown(() {
    for (int i = 0; i < 5; i++) {
      try {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
        break;
      } catch (_) {}
    }
  });

  test(
    'load propagates corrupt preferences as PreferencesLoadException',
    () async {
      File('${tempDir.path}/nasab_preferences.json')
          .writeAsStringSync('{not-json');
      await expectLater(
        AppPreferencesController.load(
          storage: PreferencesStore.inDirectory(tempDir),
        ),
        throwsA(isA<PreferencesLoadException>()),
      );
    },
  );

  test(
    'failed write restores previous value, records error and notifies once',
    () async {
      bool fail = true;
      final PreferencesStore store = PreferencesStore(
        File('${tempDir.path}/nasab_preferences.json'),
        beforeReplace: (File temporary, File destination) {
          if (fail) {
            throw const FileSystemException('disk full synthetically');
          }
        },
      );
      final AppPreferencesController controller =
          await AppPreferencesController.load(storage: store);
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.setThemeMode(ThemeMode.dark);

      expect(controller.themeMode, ThemeMode.system);
      expect(controller.value, const AppPreferences());
      expect(controller.persistenceError, isA<PreferencesWriteException>());
      expect(controller.hasPersistenceError, isTrue);
      expect(notifications, 1);

      fail = false;
      controller.setThemeMode(ThemeMode.dark);

      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.persistenceError, isNull);
      expect(controller.hasPersistenceError, isFalse);
      expect(notifications, 2);
      final Map<String, dynamic> stored =
          jsonDecode(store.file.readAsStringSync()) as Map<String, dynamic>;
      expect(stored['themeMode'], 'dark');
      expect(tempDir.listSync(), hasLength(1));
    },
  );
}
