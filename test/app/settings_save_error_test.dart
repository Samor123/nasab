import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/settings_page.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/data/preferences/preferences_store.dart';
import 'package:nasab/l10n/app_localizations.dart';

const String _settingsSaveErrorArabic =
    'تعذّر حفظ الإعدادات. تمت استعادة القيمة السابقة.';

Widget _settingsApp(AppPreferencesController controller) {
  return ListenableBuilder(
    listenable: controller,
    builder: (BuildContext context, Widget? child) {
      return MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.buildTheme(Brightness.light, controller.cardPalette),
        home: SettingsPage(preferences: controller),
      );
    },
  );
}

void main() {
  testWidgets(
    'settings shows an Arabic live error and clears it on later success',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final Directory directory = Directory.systemTemp.createTempSync(
        'nasab_settings_error_',
      );
      addTearDown(() {
        if (directory.existsSync()) {
          directory.deleteSync(recursive: true);
        }
      });
      bool fail = true;
      final PreferencesStore store = PreferencesStore(
        File('${directory.path}/nasab_preferences.json'),
        beforeReplace: (File temporary, File destination) {
          if (fail) {
            throw const FileSystemException('synthetic failure');
          }
        },
      );
      final AppPreferencesController controller =
          await AppPreferencesController.load(storage: store);
      addTearDown(controller.dispose);

      await tester.pumpWidget(_settingsApp(controller));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('settings-save-error')),
        findsNothing,
      );

      final Finder darkChoice = find.byKey(
        const ValueKey<String>('theme-dark'),
      );
      await tester.ensureVisible(darkChoice);
      await tester.pumpAndSettle();
      await tester.tap(darkChoice);
      await tester.pumpAndSettle();

      final Finder banner = find.byKey(
        const ValueKey<String>('settings-save-error'),
      );
      expect(banner, findsOneWidget);
      expect(find.text(_settingsSaveErrorArabic), findsOneWidget);
      final Semantics semantics = tester.widget<Semantics>(banner);
      expect(semantics.properties.liveRegion, isTrue);
      expect(controller.themeMode, ThemeMode.system);
      expect(tester.takeException(), isNull);

      fail = false;
      await tester.tap(darkChoice);
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      expect(controller.themeMode, ThemeMode.dark);
      expect(tester.takeException(), isNull);
    },
  );
}
