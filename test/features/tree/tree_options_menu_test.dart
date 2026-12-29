import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/local_tree_fixtures.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('opens the tree options menu with four actions', (tester) async {
    await tester.pumpWidget(
      _wrap(TreeScreen(tree: syntheticDemoTree(), showDemoNotice: false)),
    );
    await tester.pumpAndSettle();
    final AppLocalizations localizations = AppLocalizations.of(
      tester.element(find.byType(TreeScreen)),
    );
    await tester.tap(find.byKey(const ValueKey<String>('tree-options')));
    await tester.pumpAndSettle();
    expect(find.text(localizations.treeMenuBackup), findsOneWidget);
    expect(find.text(localizations.treeMenuRestore), findsOneWidget);
    expect(find.text(localizations.treeMenuExport), findsOneWidget);
    expect(find.text(localizations.treeMenuDelete), findsOneWidget);
  });
}
