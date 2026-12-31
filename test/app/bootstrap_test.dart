import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/bootstrap.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/core/app_failure.dart';
import 'package:nasab/data/database/app_database.dart';
import 'package:nasab/data/database/device_database.dart';
import 'package:nasab/data/preferences/preferences_store.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/ports/device_key_store.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/features/trees/view/start_screen.dart';
import 'package:path/path.dart' as p;

import '../support/database_fixtures.dart';
import '../support/fake_device_key_store.dart';

class _FakeRepository implements FamilyRepository {
  @override
  Future<void> deleteTree(FamilyTreeId id) async {}

  @override
  Future<List<FamilyTreeId>> listTreeIds() async => const <FamilyTreeId>[];

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async => null;

  @override
  Future<void> saveTree(FamilyTree tree) async {}
}

void main() {
  test('initializeAppServices is ready when both services succeed', () async {
    final _FakeRepository repository = _FakeRepository();
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    final AppBootstrapServices services = await initializeAppServices(
      openRepository: () async => repository,
      loadPreferences: () async => controller,
    );

    expect(services.repository, same(repository));
    expect(services.preferences, same(controller));
    expect(services.failure, isNull);
    expect(services.isReady, isTrue);
  });

  test(
    'key store failure is classified and keeps loaded preferences',
    () async {
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);

      final AppBootstrapServices services = await initializeAppServices(
        openRepository: () async => throw const DeviceKeyStoreException(
          DeviceKeyStoreFailureCode.keyStoreUnavailable,
        ),
        loadPreferences: () async => controller,
      );

      expect(services.repository, isNull);
      expect(services.preferences, same(controller));
      expect(services.failure?.kind, AppFailureKind.keyStore);
      expect(services.isReady, isFalse);
    },
  );

  test('database failure is classified and keeps loaded preferences', () async {
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    final AppBootstrapServices services = await initializeAppServices(
      openRepository: () async => throw const DatabaseOpenException(
        DatabaseOpenFailure.wrongKeyOrCorrupt,
      ),
      loadPreferences: () async => controller,
    );

    expect(services.repository, isNull);
    expect(services.preferences, same(controller));
    expect(services.failure?.kind, AppFailureKind.database);
    expect(services.isReady, isFalse);
  });

  test(
    'preferences failure is classified and keeps an opened repository',
    () async {
      final _FakeRepository repository = _FakeRepository();

      final AppBootstrapServices services = await initializeAppServices(
        openRepository: () async => repository,
        loadPreferences: () async =>
            throw const PreferencesLoadException('corrupt preferences'),
      );

      expect(services.repository, same(repository));
      expect(services.preferences, isNull);
      expect(services.failure?.kind, AppFailureKind.preferences);
      expect(services.isReady, isFalse);
    },
  );

  test('unknown failures are classified as unexpected', () async {
    final AppBootstrapServices services = await initializeAppServices(
      openRepository: () async => throw StateError('repository'),
      loadPreferences: () async => throw StateError('preferences'),
    );

    expect(services.repository, isNull);
    expect(services.preferences, isNull);
    expect(services.failure?.kind, AppFailureKind.unexpected);
    expect(services.isReady, isFalse);
  });

  test(
    'debug default repository persists to nasab_dev.db with development key',
    () async {
      final Directory dir = createTempDir('nasab_bootstrap_dev_');
      final FakeDeviceKeyStore keys = FakeDeviceKeyStore();
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);

      final AppBootstrapServices services = await initializeAppServices(
        loadPreferences: () async => controller,
        clearTempBackups: () async {},
        recoverInterruptedRestore: (FamilyRepository repository) async {},
        deviceKeyStore: keys,
        documentsDirectory: dir,
      );

      expect(services.failure, isNull);
      expect(services.isReady, isTrue);
      expect(services.repository, isNotNull);
      expect(services.preferences, same(controller));
      expect(keys.calls, <DeviceKeyNamespace>[DeviceKeyNamespace.development]);
      final String devPath = p.join(dir.path, 'nasab_dev.db');
      expect(File(devPath).existsSync(), isTrue);
      expect(File(p.join(dir.path, 'nasab.db')).existsSync(), isFalse);
      expect(opensWithKey(devPath, deviceKeyB), isTrue);
      expect(opensWithKey(devPath, deviceKeyA), isFalse);
      expect(opensWithKey(devPath, legacyDevicePassphrase), isFalse);
    },
  );

  testWidgets('bootstrap starts NasabApp with injected ready services', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await bootstrap(
      initializeServices: () async =>
          AppBootstrapServices(repository: repository, preferences: controller),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NasabApp), findsOneWidget);
    expect(find.byType(StartScreen), findsOneWidget);
    final BuildContext context = tester.element(find.byType(StartScreen));
    expect(Theme.of(context).colorScheme.surface, const Color(0xFFFFFFFF));
    final MaterialApp app = tester.widget<MaterialApp>(
      find.byType(MaterialApp),
    );
    expect(app.theme, AppTheme.light);
    expect(app.darkTheme, AppTheme.dark);
    expect(app.themeMode, ThemeMode.system);
    expect(app.locale, const Locale('ar'));
  });

  testWidgets(
    'bootstrap shows the startup error screen when initialization fails',
    (WidgetTester tester) async {
      await bootstrap(
        initializeServices: () async => const AppBootstrapServices(
          failure: AppFailure(AppFailureKind.database),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('nasab-startup-error')),
        findsOneWidget,
      );
      expect(find.byType(StartScreen), findsNothing);
    },
  );
}
