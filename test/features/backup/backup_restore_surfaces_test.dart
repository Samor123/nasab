import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/backup/create_backup.dart';
import 'package:nasab/application/backup/restore_backup.dart';
import 'package:nasab/data/backup/archive_reader.dart';
import 'package:nasab/data/backup/archive_store.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/features/backup/state/backup_controller.dart';
import 'package:nasab/features/backup/state/restore_controller.dart';
import 'package:nasab/features/backup/view/backup_screen.dart';
import 'package:nasab/features/backup/view/restore_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

import '../../data/backup/backup_test_helpers.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: AppTheme.light,
  home: child,
);

void main() {
  testWidgets(
    'backup screen uses AppSheetSurface, transparent scaffold/app bar and no password keys',
    (WidgetTester tester) async {
      final FamilyTree t1 = FamilyTree.fromParts(
        id: FamilyTreeId('t1'),
        name: 'عائلة',
      );
      final BackupController controller = BackupController(
        createBackup: CreateBackup(
          repository: InMemoryFamilyRepository(<FamilyTree>[t1]),
          mediaStore: InMemoryMediaStore(),
          backupStore: LocalBackupArchiveStore(),
        ),
        suggestDestinationPath: () => 'backup.zip',
        availableTrees: <FamilyTree>[t1],
        initialTreeId: 't1',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(_wrap(BackupScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetSurface), findsOneWidget);
      expect(find.byType(AppBackground), findsOneWidget);
      final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.transparent);
      final AppBar appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, Colors.transparent);
      expect(
        find.byKey(const ValueKey<String>('backup-password')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('backup-tree-t1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('backup-all-trees')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('backup-create')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'restore screen uses AppSheetSurface, transparent scaffold/app bar and no password initially',
    (WidgetTester tester) async {
      final RestoreController controller = RestoreController(
        restoreBackup: RestoreBackup(
          backupReader: LocalBackupArchiveReader(),
          repository: InMemoryFamilyRepository(),
          mediaStore: InMemoryMediaStore(),
        ),
        suggestSourcePath: () => '',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(_wrap(RestoreScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetSurface), findsOneWidget);
      expect(find.byType(AppBackground), findsOneWidget);
      final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.transparent);
      final AppBar appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, Colors.transparent);
      expect(
        find.byKey(const ValueKey<String>('restore-pick-file')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-file-path')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-inspect')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('restore-password')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
