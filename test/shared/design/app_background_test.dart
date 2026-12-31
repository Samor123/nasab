import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/shared/design/app_design.dart';

Widget _wrap(
  Widget child, {
  required Brightness brightness,
  TextDirection direction = TextDirection.ltr,
}) {
  return MaterialApp(
    theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
    home: Directionality(
      textDirection: direction,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets(
    'AppBackground paints one solid plain light color without clouds or glow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrap(const AppBackground(), brightness: Brightness.light),
      );
      final DecoratedBox root = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey<String>('app-background')),
      );
      final BoxDecoration decoration = root.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFFEFEAE0));
      expect(decoration.gradient, isNull);
      expect(
        find.byKey(const ValueKey<String>('app-background-clouds')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('app-background-cloud-1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('app-background-cloud-2')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('app-background-glow-warm')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('app-background-glow-cool')),
        findsNothing,
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(AnimatedContainer), findsNothing);
      expect(find.byType(AnimatedOpacity), findsNothing);
    },
  );

  testWidgets(
    'AppBackground switches to the dark plain literal in both directions',
    (WidgetTester tester) async {
      for (final TextDirection direction in <TextDirection>[
        TextDirection.ltr,
        TextDirection.rtl,
      ]) {
        await tester.pumpWidget(
          _wrap(
            const AppBackground(),
            brightness: Brightness.dark,
            direction: direction,
          ),
        );
        final BoxDecoration decoration =
            tester
                    .widget<DecoratedBox>(
                      find.byKey(const ValueKey<String>('app-background')),
                    )
                    .decoration
                as BoxDecoration;
        expect(decoration.color, const Color(0xFF0B1220));
        expect(decoration.gradient, isNull);
      }
    },
  );
}
