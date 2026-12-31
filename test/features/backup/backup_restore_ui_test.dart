import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/backup/create_backup.dart';
import 'package:nasab/application/backup/restore_backup.dart';
import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/data/backup/local_backup_temp_storage.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/backup/state/backup_controller.dart';
import 'package:nasab/features/backup/state/restore_controller.dart';
import 'package:nasab/features/backup/view/backup_screen.dart';
import 'package:nasab/features/backup/view/restore_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../data/backup/backup_test_helpers.dart';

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

/// Runs a tap that triggers real file I/O outside the fake-async zone and
/// waits until [isBusy] reports completion, then settles widget frames.
Future<void> _tapAndWait(
  WidgetTester tester,
  Finder finder,
  bool Function() isBusy,
) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(finder);
    final Stopwatch timeout = Stopwatch()..start();
    while (isBusy()) {
      if (timeout.elapsed > const Duration(seconds: 10)) {
        fail('Timed out waiting for async widget action');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  late Directory root;
  late String outDir;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_backup_ui_');
    outDir = '${root.path}${Platform.pathSeparator}out';
    await Directory(outDir).create(recursive: true);
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  FamilyTree tree(String id, String name, {String? photoRef}) =>
      FamilyTree.fromParts(
        id: FamilyTreeId(id),
        name: name,
        people: <Person>[
          Person(
            id: PersonId('${id}_p'),
            displayName: 'Person $id',
            photoRef: photoRef,
          ),
        ],
      );

  testWidgets('backup screen has no password UI and deletes temp after share', (
    WidgetTester tester,
  ) async {
    final FamilyTree t1 = tree('t1', 'One');
    final FamilyTree t2 = tree('t2', 'Two');
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository(<FamilyTree>[
      t1,
      t2,
    ]);
    final InMemoryMediaStore media = InMemoryMediaStore();
    final Directory tempRoot = Directory(
      '${root.path}${Platform.pathSeparator}nasab_backup_temp',
    );
    final LocalBackupTempStorage temp = LocalBackupTempStorage(tempRoot);
    final BackupController controller = BackupController(
      createBackup: CreateBackup(
        repository: repo,
        mediaStore: media,
        backupStore: LocalBackupArchiveStore(),
      ),
      suggestDestinationPath: () =>
          '${tempRoot.path}${Platform.pathSeparator}backup.zip',
      tempStorage: temp,
      availableTrees: <FamilyTree>[t1, t2],
      initialTreeId: 't1',
    );
    addTearDown(controller.dispose);
    String? sharedPath;
    await tester.pumpWidget(
      _wrap(
        BackupScreen(
          controller: controller,
          onShare: (String path) async {
            sharedPath = path;
          },
          onSaveToFiles: (String path, Uint8List bytes) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('backup-password')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('backup-password-confirm')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('backup-tree-t1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('backup-tree-t2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('backup-all-trees')),
      findsOneWidget,
    );
    expect(controller.selectedTreeIds, <String>{'t1'});

    await _tapAndWait(
      tester,
      find.byKey(const ValueKey<String>('backup-create')),
      () => controller.isCreating,
    );

    expect(
      find.byKey(const ValueKey<String>('backup-success')),
      findsOneWidget,
    );
    final String path = '${tempRoot.path}${Platform.pathSeparator}backup.zip';
    expect(File(path).existsSync(), isTrue);
    final snapshot = (await tester.runAsync(
      () => LocalBackupArchiveReader().readBackup(sourcePath: path),
    ))!;
    expect(snapshot.trees.single.id.value, 't1');

    await _tapAndWait(
      tester,
      find.byKey(const ValueKey<String>('backup-share')),
      () => controller.result != null || File(path).existsSync(),
    );
    expect(sharedPath, path);
    expect(File(path).existsSync(), isFalse);
  });

  testWidgets('backup screen deletes temp after save and after cancel', (
    WidgetTester tester,
  ) async {
    final FamilyTree t1 = tree('t1', 'One');
    final InMemoryFamilyRepository repo = InMemoryFamilyRepository(<FamilyTree>[
      t1,
    ]);
    final Directory tempRoot = Directory(
      '${root.path}${Platform.pathSeparator}nasab_backup_temp',
    );
    final LocalBackupTempStorage temp = LocalBackupTempStorage(tempRoot);
    final BackupController controller = BackupController(
      createBackup: CreateBackup(
        repository: repo,
        mediaStore: InMemoryMediaStore(),
        backupStore: LocalBackupArchiveStore(),
      ),
      suggestDestinationPath: () =>
          '${tempRoot.path}${Platform.pathSeparator}backup.zip',
      tempStorage: temp,
      availableTrees: <FamilyTree>[t1],
      initialTreeId: 't1',
    );
    addTearDown(controller.dispose);
    bool saved = false;
    await tester.pumpWidget(
      _wrap(
        BackupScreen(
          controller: controller,
          onShare: (String path) async {},
          onSaveToFiles: (String path, Uint8List bytes) async {
            saved = true;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final String path = '${tempRoot.path}${Platform.pathSeparator}backup.zip';
    await _tapAndWait(
      tester,
      find.byKey(const ValueKey<String>('backup-create')),
      () => controller.isCreating,
    );
    expect(File(path).existsSync(), isTrue);
    await _tapAndWait(
      tester,
      find.byKey(const ValueKey<String>('backup-save-to-files')),
      () => controller.result != null || File(path).existsSync(),
    );
    expect(saved, isTrue);
    expect(File(path).existsSync(), isFalse);

    await _tapAndWait(
      tester,
      find.byKey(const ValueKey<String>('backup-create')),
      () => controller.isCreating,
    );
    expect(File(path).existsSync(), isTrue);
    await _tapAndWait(
      tester,
      find.byKey(const ValueKey<String>('backup-cancel')),
      () => controller.result != null || File(path).existsSync(),
    );
    expect(File(path).existsSync(), isFalse);
  });

  testWidgets(
    'restore screen asks for password only for legacy encrypted archives',
    (WidgetTester tester) async {
      final FamilyTree imported = tree('t1', 'Imported', photoRef: 'r1');
      final InMemoryFamilyRepository repo = InMemoryFamilyRepository();
      final InMemoryMediaStore media = InMemoryMediaStore();
      final RestoreBackup restore = RestoreBackup(
        backupReader: LocalBackupArchiveReader(),
        repository: repo,
        mediaStore: media,
        journal: MemoryRestoreJournal(),
      );
      final RestoreController controller = RestoreController(
        restoreBackup: restore,
        suggestSourcePath: () => '',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(_wrap(RestoreScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('restore-password')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-inspect')),
        findsOneWidget,
      );
      for (final String alias in <String>[
        'restore-restore',
        'restore-button',
        'restore-create',
        'restore-do',
      ]) {
        expect(
          find.byKey(ValueKey<String>(alias)),
          findsNothing,
          reason: alias,
        );
      }

      final String v2Path = '$outDir${Platform.pathSeparator}v2.zip';
      await tester.runAsync(
        () => LocalBackupArchiveStore().writeBackup(
          trees: <FamilyTree>[imported],
          media: <String, Uint8List>{'r1': patternBytes(1, 4)},
          destinationPath: v2Path,
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-file-path')),
        v2Path,
      );
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-inspect')),
        () => controller.isInspecting,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-password')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-preview')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-tree-t1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-all-trees')),
        findsOneWidget,
      );

      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-submit')),
        () => controller.isRestoring,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-success')),
        findsOneWidget,
      );
      expect(repo.trees, hasLength(1));

      // Legacy encrypted archive prompts for a password and needs it.
      final String legacyPath = (await tester.runAsync(
        () => writeLegacyV1Archive(
          path: '$outDir${Platform.pathSeparator}legacy.zip',
          password: 'secret',
          trees: <FamilyTree>[tree('t2', 'Legacy')],
        ),
      ))!;
      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-file-path')),
        legacyPath,
      );
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-inspect')),
        () => controller.isInspecting,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-password')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-password')),
        'wrong',
      );
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-inspect')),
        () => controller.isInspecting,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-error')),
        findsOneWidget,
      );
      final Text errorText = tester.widget<Text>(
        find.byKey(const ValueKey<String>('restore-error')),
      );
      expect(errorText.data, contains('كلمة السر'));
      expect(
        find.byKey(const ValueKey<String>('restore-preview')),
        findsNothing,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-password')),
        'secret',
      );
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-inspect')),
        () => controller.isInspecting,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-preview')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-tree-t2')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'restore preview handles collisions, replace confirmation and new-id default',
    (WidgetTester tester) async {
      final FamilyTree imported = tree('t1', 'Imported');
      final FamilyTree existing = tree('t1', 'Existing');
      final InMemoryFamilyRepository repo = InMemoryFamilyRepository(
        <FamilyTree>[existing],
      );
      final RestoreBackup restore = RestoreBackup(
        backupReader: LocalBackupArchiveReader(),
        repository: repo,
        mediaStore: InMemoryMediaStore(),
        journal: MemoryRestoreJournal(),
        backupStore: LocalBackupArchiveStore(),
        preRestoreDirectoryPath: '${root.path}${Platform.pathSeparator}pre',
      );
      final RestoreController controller = RestoreController(
        restoreBackup: restore,
        suggestSourcePath: () => '',
      );
      addTearDown(controller.dispose);
      final String path = '$outDir${Platform.pathSeparator}collision.zip';
      await tester.runAsync(
        () => LocalBackupArchiveStore().writeBackup(
          trees: <FamilyTree>[imported],
          media: const <String, Uint8List>{},
          destinationPath: path,
        ),
      );
      await tester.pumpWidget(_wrap(RestoreScreen(controller: controller)));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-file-path')),
        path,
      );
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-inspect')),
        () => controller.isInspecting,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-mode-new-id')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-mode-replace')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-confirm-name-t1')),
        findsNothing,
      );
      // Default mode is restore as new id: original stays untouched.
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-submit')),
        () => controller.isRestoring,
      );
      expect(repo.trees['t1']!.name, 'Existing');
      expect(repo.trees.length, 2);

      // Re-inspect and choose replace.
      repo.trees.removeWhere((String key, FamilyTree value) => key != 't1');
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-inspect')),
        () => controller.isInspecting,
      );
      final Finder replaceMode = find.byKey(
        const ValueKey<String>('restore-mode-replace'),
      );
      await tester.ensureVisible(replaceMode);
      await tester.pumpAndSettle();
      await tester.tap(replaceMode);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('restore-confirm-name-t1')),
        findsOneWidget,
      );
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-submit')),
        () => controller.isRestoring,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-error')),
        findsOneWidget,
      );
      expect(repo.trees['t1']!.name, 'Existing');

      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-confirm-name-t1')),
        'Existing',
      );
      await _tapAndWait(
        tester,
        find.byKey(const ValueKey<String>('restore-submit')),
        () => controller.isRestoring,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-success')),
        findsOneWidget,
      );
      expect(repo.trees['t1']!.name, 'Imported');
    },
  );

  testWidgets('restore error is localized and exposed as live region', (
    WidgetTester tester,
  ) async {
    final RestoreController controller = RestoreController(
      restoreBackup: RestoreBackup(
        backupReader: LocalBackupArchiveReader(),
        repository: InMemoryFamilyRepository(),
        mediaStore: InMemoryMediaStore(),
      ),
      suggestSourcePath: () => '',
    );
    addTearDown(controller.dispose);
    final String corrupt = '$outDir${Platform.pathSeparator}corrupt.zip';
    await tester.runAsync(() => File(corrupt).writeAsBytes(<int>[1, 2, 3, 4]));
    await tester.pumpWidget(_wrap(RestoreScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('restore-file-path')),
      corrupt,
    );
    await _tapAndWait(
      tester,
      find.byKey(const ValueKey<String>('restore-inspect')),
      () => controller.isInspecting,
    );
    final Finder error = find.byKey(const ValueKey<String>('restore-error'));
    expect(error, findsOneWidget);
    final Semantics semantics = tester.widget<Semantics>(
      find.ancestor(of: error, matching: find.byType(Semantics)).first,
    );
    expect(semantics.properties.liveRegion, isTrue);
    final Text text = tester.widget<Text>(error);
    expect(text.data, contains('تالف'));
  });

  testWidgets(
    'backup and restore states render at 320x640 200% in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final FamilyTree imported = tree('t1', 'Imported');
      final String path = '$outDir${Platform.pathSeparator}layout.zip';
      await tester.runAsync(
        () => LocalBackupArchiveStore().writeBackup(
          trees: <FamilyTree>[imported],
          media: const <String, Uint8List>{},
          destinationPath: path,
        ),
      );

      for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          final FamilyTree t1 = tree('t1', 'One');
          final LocalBackupTempStorage temp = LocalBackupTempStorage(
            Directory('${root.path}${Platform.pathSeparator}temp_layout'),
          );
          final BackupController backup = BackupController(
            createBackup: CreateBackup(
              repository: InMemoryFamilyRepository(<FamilyTree>[t1]),
              mediaStore: InMemoryMediaStore(),
              backupStore: LocalBackupArchiveStore(),
            ),
            suggestDestinationPath: () =>
                '${root.path}${Platform.pathSeparator}temp_layout'
                '${Platform.pathSeparator}backup.zip',
            tempStorage: temp,
            availableTrees: <FamilyTree>[t1],
            initialTreeId: 't1',
          );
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

          final RestoreController restore = RestoreController(
            restoreBackup: RestoreBackup(
              backupReader: LocalBackupArchiveReader(),
              repository: InMemoryFamilyRepository(<FamilyTree>[
                tree('t1', 'Local'),
              ]),
              mediaStore: InMemoryMediaStore(),
              journal: MemoryRestoreJournal(),
              backupStore: LocalBackupArchiveStore(),
              preRestoreDirectoryPath:
                  '${root.path}${Platform.pathSeparator}pre_layout',
            ),
            suggestSourcePath: () => '',
          );
          addTearDown(restore.dispose);
          await tester.pumpWidget(
            _wrap(
              RestoreScreen(controller: restore),
              locale: locale,
              mode: mode,
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey<String>('restore-file-path')),
            path,
          );
          await _tapAndWait(
            tester,
            find.byKey(const ValueKey<String>('restore-inspect')),
            () => restore.isInspecting,
          );
          final Finder replaceMode = find.byKey(
            const ValueKey<String>('restore-mode-replace'),
          );
          await tester.ensureVisible(replaceMode);
          await tester.pumpAndSettle();
          await tester.tap(replaceMode);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'restore preview $locale $mode',
          );
        }
      }
    },
  );
}
