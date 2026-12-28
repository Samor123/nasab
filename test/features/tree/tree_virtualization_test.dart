import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../../tool/perf_tree_generator.dart';

void main() {
  testWidgets('large tree builds only a visible window of cards', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final PerfTreeFixture fixture = PerfTreeFixture.generate(personCount: 320);
    final TreeLayout layout = TreeLayout.compute(fixture.tree);
    expect(layout.nodes.length, 320);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: TreeScreen(
            tree: fixture.tree,
            initialCenterId: fixture.tree.people[160].id,
            showDemoNotice: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final int builtCards = find.byType(TreePersonCard).evaluate().length;
    expect(builtCards, greaterThan(0));
    expect(builtCards, lessThan(layout.nodes.length));
    expect(find.byKey(const ValueKey<String>('tree-panel')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
