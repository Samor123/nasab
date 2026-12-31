import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/core/app_failure.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/features/trees/view/start_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../support/fake_family_repository.dart';

void _expectNoOverflow(WidgetTester tester, String label) {
  final Object? error = tester.takeException();
  expect(error, isNull, reason: '$label: $error');
}

String _messageFor(AppLocalizations l10n, AppFailureKind kind) {
  return switch (kind) {
    AppFailureKind.keyStore => l10n.startupErrorKeyStore,
    AppFailureKind.database => l10n.startupErrorDatabase,
    AppFailureKind.preferences => l10n.startupErrorPreferences,
    AppFailureKind.trees => l10n.startupErrorTrees,
    AppFailureKind.unexpected => l10n.startupErrorUnexpected,
  };
}

class _ThrowingRepository implements FamilyRepository {
  @override
  Future<void> deleteTree(FamilyTreeId id) async {
    throw StateError('delete failed');
  }

  @override
  Future<List<FamilyTreeId>> listTreeIds() async {
    throw StateError('secret detail listTreeIds failure');
  }

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async => null;

  @override
  Future<void> saveTree(FamilyTree tree) async {}
}

class _NullTreeRepository implements FamilyRepository {
  @override
  Future<void> deleteTree(FamilyTreeId id) async {}

  @override
  Future<List<FamilyTreeId>> listTreeIds() async => <FamilyTreeId>[
    FamilyTreeId('tree-9'),
  ];

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async => null;

  @override
  Future<void> saveTree(FamilyTree tree) async {}
}

void main() {
  for (final AppFailureKind kind in AppFailureKind.values) {
    testWidgets(
      'startup failure screen shows ${kind.name} message and retries',
      (WidgetTester tester) async {
        int retries = 0;
        final AppPreferencesController controller = AppPreferencesController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          NasabApp(
            preferences: controller,
            failure: AppFailure(
              kind,
              cause: StateError('secret platform detail /private/path'),
            ),
            onRetry: () => retries += 1,
          ),
        );
        await tester.pumpAndSettle();

        final Finder errorFinder = find.byKey(
          const ValueKey<String>('nasab-startup-error'),
        );
        expect(errorFinder, findsOneWidget);
        expect(
          tester.widget<Semantics>(errorFinder).properties.liveRegion,
          isTrue,
        );
        final BuildContext context = tester.element(errorFinder);
        final AppLocalizations l10n = AppLocalizations.of(context);
        expect(find.text(l10n.startupErrorTitle), findsOneWidget);
        expect(find.text(_messageFor(l10n, kind)), findsOneWidget);
        expect(find.textContaining('secret'), findsNothing);
        expect(find.textContaining('/private/path'), findsNothing);
        expect(find.byType(StartScreen), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('app-navigation')),
          findsNothing,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);

        final Finder retry = find.byKey(
          const ValueKey<String>('nasab-startup-retry'),
        );
        expect(retry, findsOneWidget);
        expect(find.text(l10n.startupRetry), findsOneWidget);
        await tester.tap(retry);
        await tester.pump();
        expect(retries, 1);
      },
    );
  }

  testWidgets('startup error defaults to Arabic RTL light theme', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const NasabApp(failure: AppFailure(AppFailureKind.database)),
    );
    await tester.pumpAndSettle();

    final BuildContext context = tester.element(
      find.byKey(const ValueKey<String>('nasab-startup-error')),
    );
    expect(Directionality.of(context), TextDirection.rtl);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).theme,
      AppTheme.light,
    );
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
      const Locale('ar'),
    );
    _expectNoOverflow(tester, 'startup error defaults');
  });

  testWidgets(
    'startup error renders at 320x640 200% in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final List<AppPreferencesController> controllers =
          <AppPreferencesController>[];
      addTearDown(() {
        for (final AppPreferencesController controller in controllers) {
          controller.dispose();
        }
      });

      for (final AppLanguage language in AppLanguage.values) {
        for (final ThemeMode theme in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          for (final AppFailureKind kind in AppFailureKind.values) {
            final AppPreferencesController controller =
                AppPreferencesController(
                  initial: AppPreferences(language: language, themeMode: theme),
                );
            controllers.add(controller);
            await tester.pumpWidget(
              NasabApp(
                key: ValueKey<String>(
                  '${language.name}-${theme.name}-${kind.name}',
                ),
                preferences: controller,
                failure: AppFailure(kind),
                onRetry: () {},
              ),
            );
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey<String>('nasab-startup-error')),
              findsOneWidget,
            );
            _expectNoOverflow(tester, '$language $theme ${kind.name}');
          }
        }
      }
    },
  );

  testWidgets('tree listing failure becomes a trees startup failure', (
    WidgetTester tester,
  ) async {
    int retries = 0;
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      NasabApp(
        preferences: controller,
        repository: _ThrowingRepository(),
        onRetry: () => retries += 1,
      ),
    );
    await tester.pumpAndSettle();

    final Finder errorFinder = find.byKey(
      const ValueKey<String>('nasab-startup-error'),
    );
    expect(errorFinder, findsOneWidget);
    final AppLocalizations l10n = AppLocalizations.of(
      tester.element(errorFinder),
    );
    expect(find.text(l10n.startupErrorTrees), findsOneWidget);
    expect(find.textContaining('secret detail'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byKey(const ValueKey<String>('nasab-startup-retry')));
    await tester.pump();
    expect(retries, 1);
  });

  testWidgets('listed tree returning null becomes a trees startup failure', (
    WidgetTester tester,
  ) async {
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      NasabApp(
        preferences: controller,
        repository: _NullTreeRepository(),
        onRetry: () {},
      ),
    );
    await tester.pumpAndSettle();

    final Finder errorFinder = find.byKey(
      const ValueKey<String>('nasab-startup-error'),
    );
    expect(errorFinder, findsOneWidget);
    final AppLocalizations l10n = AppLocalizations.of(
      tester.element(errorFinder),
    );
    expect(find.text(l10n.startupErrorTrees), findsOneWidget);
  });

  testWidgets('trees load failure retry reloads after repository recovers', (
    WidgetTester tester,
  ) async {
    final FakeFamilyRepository failing = FakeFamilyRepository()
      ..failList = true;
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);
    int attempts = 0;

    Widget buildApp() {
      return NasabApp(
        key: ValueKey<String>('attempt-$attempts'),
        preferences: controller,
        repository: attempts == 0 ? failing : FakeFamilyRepository(),
        onRetry: () => attempts += 1,
      );
    }

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('nasab-startup-error')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('nasab-startup-retry')));
    await tester.pump();
    expect(attempts, 1);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    _expectNoOverflow(tester, 'retried trees load');
  });
}
