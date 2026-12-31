import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/export/state/export_controller.dart';
import 'package:nasab/features/export/view/export_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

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

FamilyTree _tree() => FamilyTree.fromParts(
  id: FamilyTreeId('export'),
  name: 'عائلة الاختبار',
  ownerId: PersonId('p1'),
  people: <Person>[
    Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
  ],
);

void main() {
  testWidgets(
    'export screen uses AppSheetSurface, transparent scaffold/app bar and palette preview card',
    (WidgetTester tester) async {
      final ExportController controller = ExportController(tree: _tree());
      addTearDown(controller.dispose);
      await tester.pumpWidget(_wrap(ExportScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetSurface), findsOneWidget);
      expect(find.byType(AppBackground), findsOneWidget);
      final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.transparent);
      final AppBar appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, Colors.transparent);
      expect(find.text('Export tree image'), findsOneWidget);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('Preview'), findsOneWidget);
      expect(controller.snapshot?.metadata.redactedPersonCount, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'export screen renders at 320x640 200% in both languages and themes',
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
          final ExportController controller = ExportController(tree: _tree());
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            _wrap(
              ExportScreen(controller: controller),
              locale: locale,
              mode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$locale $mode');
        }
      }
    },
  );
}
