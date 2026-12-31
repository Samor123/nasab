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
  testWidgets('AppBackground paints the literal gradient, glows and clouds', (
    WidgetTester tester,
  ) async {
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
    final LinearGradient gradient = decoration.gradient! as LinearGradient;
    expect(gradient.begin, Alignment.topLeft);
    expect(gradient.end, Alignment.bottomRight);
    expect(gradient.stops, const <double>[0.0, 0.52, 1.0]);
    expect(gradient.colors, const <Color>[
      Color(0xFFEEFAFF),
      Color(0xFFFFFAF0),
      Color(0xFFFFF0F5),
    ]);

    final Finder warm = find.byKey(
      const ValueKey<String>('app-background-glow-warm'),
    );
    final Finder cool = find.byKey(
      const ValueKey<String>('app-background-glow-cool'),
    );
    expect(warm, findsOneWidget);
    expect(cool, findsOneWidget);
    expect(tester.getSize(warm), const Size(300, 300));
    final Offset warmTopLeft = tester.getTopLeft(warm);
    expect(warmTopLeft.dx, closeTo(360 * 0.08 - 150, 0.01));
    expect(warmTopLeft.dy, closeTo(800 * 0.08 - 150, 0.01));
    final Offset coolTopLeft = tester.getTopLeft(cool);
    expect(coolTopLeft.dx, closeTo(360 - 300 - (-300 * 0.45), 0.01));
    expect(coolTopLeft.dy, closeTo(800 * 0.28 - 150, 0.01));
    final BoxDecoration warmDecoration =
        tester
                .widget<DecoratedBox>(
                  find.descendant(
                    of: warm,
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .decoration
            as BoxDecoration;
    final RadialGradient warmGradient =
        warmDecoration.gradient! as RadialGradient;
    expect(warmGradient.colors.first, const Color(0x6BFFDD5C));
    expect(warmGradient.colors.last.a, 0);
    final BoxDecoration coolDecoration =
        tester
                .widget<DecoratedBox>(
                  find.descendant(
                    of: cool,
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .decoration
            as BoxDecoration;
    expect(
      (coolDecoration.gradient! as RadialGradient).colors.first,
      const Color(0x5963E1D6),
    );

    final double s = (360 / 430).clamp(0.8, 1.4);
    final Finder cloud1 = find.byKey(
      const ValueKey<String>('app-background-cloud-1'),
    );
    final Finder cloud2 = find.byKey(
      const ValueKey<String>('app-background-cloud-2'),
    );
    expect(tester.getSize(cloud1), Size(176 * s, 56 * s));
    expect(tester.getSize(cloud2), Size(160 * s, 48 * s));
    expect(tester.getTopLeft(cloud1).dx, closeTo(-40 * s, 0.01));
    expect(tester.getTopLeft(cloud1).dy, closeTo(112 * s, 0.01));
    expect(tester.getTopLeft(cloud2).dy, closeTo(240 * s, 0.01));
    final Color cloudColor = const Color(0xA8FFFFFF);
    for (final Finder cloud in <Finder>[cloud1, cloud2]) {
      final Iterable<Container> containers = tester.widgetList<Container>(
        find.descendant(of: cloud, matching: find.byType(Container)),
      );
      expect(containers, isNotEmpty);
      for (final Container container in containers) {
        final BoxDecoration d = container.decoration! as BoxDecoration;
        expect(d.color, cloudColor);
      }
    }
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(AnimatedContainer), findsNothing);
    expect(find.byType(AnimatedOpacity), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('app-background-clouds')),
        matching: find.byType(IgnorePointer),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'AppBackground switches to dark literals and scales glow at 800 width',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrap(const AppBackground(), brightness: Brightness.dark),
      );
      final LinearGradient gradient =
          (tester
                          .widget<DecoratedBox>(
                            find.byKey(
                              const ValueKey<String>('app-background'),
                            ),
                          )
                          .decoration
                      as BoxDecoration)
                  .gradient!
              as LinearGradient;
      expect(gradient.colors, const <Color>[
        Color(0xFF070B14),
        Color(0xFF0B1220),
        Color(0xFF111827),
      ]);
      final Finder warm = find.byKey(
        const ValueKey<String>('app-background-glow-warm'),
      );
      expect(tester.getSize(warm), const Size(400, 400));
      final BoxDecoration warmDecoration =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: warm,
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      expect(
        (warmDecoration.gradient! as RadialGradient).colors.first,
        const Color(0x2EFFDD5C),
      );
      final Finder cloud1 = find.byKey(
        const ValueKey<String>('app-background-cloud-1'),
      );
      expect(tester.getSize(cloud1), const Size(176 * 1.4, 56 * 1.4));
    },
  );

  testWidgets('AppBackground glows and clouds mirror between RTL and LTR', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _wrap(
        const AppBackground(),
        brightness: Brightness.light,
        direction: TextDirection.ltr,
      ),
    );
    final double ltrWarmX = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-glow-warm')),
        )
        .dx;
    final double ltrCoolX = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-glow-cool')),
        )
        .dx;
    final double ltrCloud1X = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-cloud-1')),
        )
        .dx;
    final double ltrCloud2X = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-cloud-2')),
        )
        .dx;
    await tester.pumpWidget(
      _wrap(
        const AppBackground(),
        brightness: Brightness.light,
        direction: TextDirection.rtl,
      ),
    );
    final double rtlWarmX = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-glow-warm')),
        )
        .dx;
    final double rtlCoolX = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-glow-cool')),
        )
        .dx;
    final double rtlCloud1X = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-cloud-1')),
        )
        .dx;
    final double rtlCloud2X = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('app-background-cloud-2')),
        )
        .dx;
    expect(rtlWarmX, closeTo(400 - ltrWarmX - 300, 0.01));
    expect(rtlCoolX, closeTo(400 - ltrCoolX - 300, 0.01));
    final double s = (400 / 430).clamp(0.8, 1.4);
    expect(rtlCloud1X, closeTo(400 - ltrCloud1X - 176 * s, 0.01));
    expect(rtlCloud2X, closeTo(400 - ltrCloud2X - 160 * s, 0.01));
  });
}
