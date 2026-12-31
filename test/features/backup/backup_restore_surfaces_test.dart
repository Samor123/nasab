import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/backup/create_backup.dart';
import 'package:nasab/application/backup/restore_backup.dart';
import 'package:nasab/domain/backup/backup_snapshot.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/ports/backup_reader.dart';
import 'package:nasab/domain/ports/backup_store.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/domain/ports/media_store.dart';
import 'package:nasab/features/backup/state/backup_controller.dart';
import 'package:nasab/features/backup/state/restore_controller.dart';
import 'package:nasab/features/backup/view/backup_screen.dart';
import 'package:nasab/features/backup/view/restore_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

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

class _FakeMediaStore implements MediaStore {
  @override
  Future<void> delete(String ref) async {}

  @override
  Future<Uint8List?> load(String ref) async => null;

  @override
  Future<void> release(String ref) async {}

  @override
  Future<int> referenceCount(String ref) async => 0;

  @override
  Future<void> retain(String ref) async {}

  @override
  Future<String> store(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) async => 'ref';

  @override
  Future<Uint8List?> thumbnail(String ref, {int size = 128}) async => null;
}

class _FakeBackupStore implements BackupStore {
  @override
  Future<void> writeBackup({
    required List<FamilyTree> trees,
    required Map<String, Uint8List> media,
    required String password,
    required String destinationPath,
  }) async {}
}

class _FakeReader implements BackupReader {
  @override
  Future<BackupSnapshot> readBackup({
    required String sourcePath,
    required String password,
  }) async {
    throw UnimplementedError();
  }
}

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode mode = ThemeMode.light,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    home: child,
  );
}

BackupController _backupController() => BackupController(
  createBackup: CreateBackup(
    repository: _FakeRepository(),
    mediaStore: _FakeMediaStore(),
    backupStore: _FakeBackupStore(),
  ),
  suggestDestinationPath: () => 'backup.zip',
);

RestoreController _restoreController() => RestoreController(
  restoreBackup: RestoreBackup(
    backupReader: _FakeReader(),
    repository: _FakeRepository(),
    mediaStore: _FakeMediaStore(),
  ),
  suggestSourcePath: () => '',
);

void main() {
  testWidgets(
    'backup screen uses AppSheetSurface, transparent scaffold/app bar and keeps keys',
    (WidgetTester tester) async {
      final BackupController controller = _backupController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_wrap(BackupScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetSurface), findsOneWidget);
      expect(find.byType(AppBackground), findsOneWidget);
      final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.transparent);
      final AppBar appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, Colors.transparent);
      for (final String key in <String>[
        'backup-password',
        'backup-password-confirm',
        'backup-create',
      ]) {
        expect(find.byKey(ValueKey<String>(key)), findsOneWidget, reason: key);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'restore screen uses AppSheetSurface, transparent scaffold/app bar and keeps keys',
    (WidgetTester tester) async {
      final RestoreController controller = _restoreController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_wrap(RestoreScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetSurface), findsOneWidget);
      expect(find.byType(AppBackground), findsOneWidget);
      final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.transparent);
      final AppBar appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, Colors.transparent);
      for (final String key in <String>[
        'restore-pick-file',
        'restore-file-path',
        'restore-password',
        'restore-submit',
      ]) {
        expect(find.byKey(ValueKey<String>(key)), findsOneWidget, reason: key);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'backup and restore render at 320x640 200% in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          final BackupController backup = _backupController();
          addTearDown(backup.dispose);
          await tester.pumpWidget(
            _wrap(
              BackupScreen(controller: backup),
              locale: locale,
              mode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'backup $locale $mode',
          );

          final RestoreController restore = _restoreController();
          addTearDown(restore.dispose);
          await tester.pumpWidget(
            _wrap(
              RestoreScreen(controller: restore),
              locale: locale,
              mode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'restore $locale $mode',
          );
        }
      }
    },
  );
}
