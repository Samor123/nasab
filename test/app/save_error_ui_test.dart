import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/backup/view/backup_screen.dart';
import 'package:nasab/features/backup/view/restore_screen.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';
import 'package:nasab/features/trees/view/start_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../support/fake_family_repository.dart';
import '../support/local_tree_fixtures.dart';

class _RecordingTreesController extends LocalTreesController {
  _RecordingTreesController({super.initial, super.repository});

  int flushCalls = 0;

  @override
  Future<void> flush() async {
    flushCalls += 1;
    return super.flush();
  }
}

Future<void> _tick(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 10));
}

void _expectNoOverflow(WidgetTester tester, String label) {
  final Object? error = tester.takeException();
  expect(error, isNull, reason: '$label: $error');
}

FamilyTree _seedTree() => treeFromPeople(
  id: 'tree-1',
  name: 'عائلة محفوظة',
  people: <Person>[
    Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
  ],
);

void main() {
  testWidgets(
    'failed create shows an Arabic live save error that can be dismissed',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FakeFamilyRepository repository = FakeFamilyRepository()
        ..failSaves = true;
      final LocalTreesController trees = LocalTreesController(
        repository: repository,
      );
      addTearDown(trees.dispose);
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(NasabApp(preferences: controller, trees: trees));
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('nasab-save-error')),
        findsNothing,
      );

      trees.createTree('فاشلة');
      await _tick(tester);
      expect(trees.hasTrees, isFalse);
      expect(trees.writeError, isA<StateError>());

      final Finder banner = find.byKey(
        const ValueKey<String>('nasab-save-error'),
      );
      expect(banner, findsOneWidget);
      final AppLocalizations l10n = AppLocalizations.of(tester.element(banner));
      expect(find.text(l10n.treesSaveError), findsOneWidget);
      expect(tester.widget<Semantics>(banner).properties.liveRegion, isTrue);

      final Finder dismiss = find.byKey(
        const ValueKey<String>('nasab-save-error-dismiss'),
      );
      expect(dismiss, findsOneWidget);
      await tester.tap(dismiss);
      await tester.pump();
      expect(trees.writeError, isNull);
      expect(banner, findsNothing);
      _expectNoOverflow(tester, 'save error banner');
    },
  );

  testWidgets('failed update in the shell shows the save error banner', (
    WidgetTester tester,
  ) async {
    final FakeFamilyRepository repository = FakeFamilyRepository()
      ..failSaves = true;
    final FamilyTree seeded = _seedTree();
    final LocalTreesController trees = LocalTreesController(
      initial: LocalTreeCatalog.fromTrees(<FamilyTree>[seeded]),
      repository: repository,
    );
    addTearDown(trees.dispose);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(NasabApp(preferences: controller, trees: trees));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('app-navigation')),
      findsOneWidget,
    );

    trees.updateTree(
      treeFromPeople(
        id: seeded.id.value,
        name: 'تعديل فاشل',
        people: const <Person>[],
      ),
    );
    await _tick(tester);

    final Finder banner = find.byKey(
      const ValueKey<String>('nasab-save-error'),
    );
    expect(banner, findsOneWidget);
    expect(tester.widget<Semantics>(banner).properties.liveRegion, isTrue);
    expect(trees.treeById(seeded.id), same(seeded));
    _expectNoOverflow(tester, 'shell save error banner');
  });

  testWidgets('lifecycle pause triggers a guarded flush', (
    WidgetTester tester,
  ) async {
    final _RecordingTreesController trees = _RecordingTreesController(
      initial: LocalTreeCatalog.fromTrees(<FamilyTree>[_seedTree()]),
      repository: FakeFamilyRepository(),
    );
    addTearDown(trees.dispose);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(NasabApp(preferences: controller, trees: trees));
    await tester.pumpAndSettle();
    expect(trees.flushCalls, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(trees.flushCalls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(trees.flushCalls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(trees.flushCalls, 2);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(trees.flushCalls, 2);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(trees.flushCalls, 3);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(trees.flushCalls, 3);
  });

  testWidgets(
    'failed flush blocks restore from the tree menu and shows save error',
    (WidgetTester tester) async {
      final FakeFamilyRepository repository = FakeFamilyRepository()
        ..failSaves = true;
      final FamilyTree seeded = _seedTree();
      final LocalTreesController trees = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[seeded]),
        repository: repository,
      );
      addTearDown(trees.dispose);
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(NasabApp(preferences: controller, trees: trees));
      await tester.pumpAndSettle();

      trees.updateTree(
        treeFromPeople(
          id: seeded.id.value,
          name: 'تعديل معلق',
          people: const <Person>[],
        ),
      );
      await _tick(tester);
      expect(trees.writeError, isA<StateError>());

      await tester.tap(find.byKey(const ValueKey<String>('tree-options')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-menu-restore')));
      await tester.pumpAndSettle();

      expect(find.byType(RestoreScreen), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('nasab-save-error')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'failed flush blocks backup from the tree menu and shows save error',
    (WidgetTester tester) async {
      final FakeFamilyRepository repository = FakeFamilyRepository()
        ..failSaves = true;
      final FamilyTree seeded = _seedTree();
      final LocalTreesController trees = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[seeded]),
        repository: repository,
      );
      addTearDown(trees.dispose);
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(NasabApp(preferences: controller, trees: trees));
      await tester.pumpAndSettle();

      trees.updateTree(
        treeFromPeople(
          id: seeded.id.value,
          name: 'تعديل معلق',
          people: const <Person>[],
        ),
      );
      await _tick(tester);
      expect(trees.writeError, isA<StateError>());

      await tester.tap(find.byKey(const ValueKey<String>('tree-options')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tree-menu-backup')));
      await tester.pumpAndSettle();

      expect(find.byType(BackupScreen), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('nasab-save-error')),
        findsOneWidget,
      );
    },
  );

  testWidgets('failed flush blocks restore from the start screen', (
    WidgetTester tester,
  ) async {
    final FakeFamilyRepository repository = FakeFamilyRepository()
      ..failSaves = true;
    final LocalTreesController trees = LocalTreesController(
      repository: repository,
    );
    addTearDown(trees.dispose);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(NasabApp(preferences: controller, trees: trees));
    await tester.pumpAndSettle();
    trees.createTree('فاشلة');
    await _tick(tester);
    expect(trees.writeError, isA<StateError>());
    expect(find.byType(StartScreen), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('start-restore-backup')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RestoreScreen), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('nasab-save-error')),
      findsOneWidget,
    );
  });

  testWidgets('successful backup awaits pending saves before opening', (
    WidgetTester tester,
  ) async {
    final Directory docs = Directory.systemTemp.createTempSync(
      'nasab_backup_flush_',
    );
    const MethodChannel pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (MethodCall call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return docs.path;
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      if (docs.existsSync()) {
        docs.deleteSync(recursive: true);
      }
    });
    final _RecordingTreesController trees = _RecordingTreesController(
      initial: LocalTreeCatalog.fromTrees(<FamilyTree>[_seedTree()]),
      repository: FakeFamilyRepository(),
    );
    addTearDown(trees.dispose);
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(NasabApp(preferences: controller, trees: trees));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('tree-options')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('tree-menu-backup')));
    await tester.pumpAndSettle();
    expect(trees.flushCalls, 1);
    expect(find.byType(BackupScreen), findsOneWidget);
  });
}
