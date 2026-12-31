import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/shared/design/app_design.dart';

double _contrast(Color first, Color second) {
  final double a = first.computeLuminance();
  final double b = second.computeLuminance();
  final double hi = a > b ? a : b;
  final double lo = a > b ? b : a;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('AppTheme light and dark equal buildTheme and match literal values', () {
    expect(AppTheme.light, AppTheme.buildTheme(Brightness.light));
    expect(AppTheme.dark, AppTheme.buildTheme(Brightness.dark));

    final ThemeData light = AppTheme.light;
    expect(light.useMaterial3, isTrue);
    expect(light.brightness, Brightness.light);
    expect(light.scaffoldBackgroundColor, const Color(0xFFEFEAE0));
    expect(light.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(light.colorScheme.onSurface, const Color(0xFF082F49));
    expect(light.colorScheme.primary, const Color(0xFF4F46E5));
    expect(light.colorScheme.secondary, const Color(0xFF06B6D4));
    expect(light.colorScheme.tertiary, const Color(0xFF0E7490));
    expect(light.colorScheme.error, const Color(0xFFB3261E));
    final CardThemeData lightCard = light.cardTheme;
    expect(lightCard.color, const Color(0xFFFFFCF5));
    expect(lightCard.elevation, 0);
    expect(lightCard.surfaceTintColor, Colors.transparent);
    expect(lightCard.margin, EdgeInsets.zero);
    final RoundedRectangleBorder lightShape =
        lightCard.shape! as RoundedRectangleBorder;
    expect(lightShape.borderRadius, BorderRadius.circular(26));
    expect(
      lightShape.side,
      const BorderSide(color: Color(0xFFE2D8C4), width: 2),
    );

    final ThemeData dark = AppTheme.dark;
    expect(dark.brightness, Brightness.dark);
    expect(dark.scaffoldBackgroundColor, const Color(0xFF0B1220));
    expect(dark.colorScheme.surface, const Color(0xFF111827));
    expect(dark.colorScheme.onSurface, const Color(0xFFF1F5F9));
    expect(dark.colorScheme.primary, const Color(0xFFA5B4FC));
    expect(dark.cardTheme.color, const Color(0xFF1E293B));
    final RoundedRectangleBorder darkShape =
        dark.cardTheme.shape! as RoundedRectangleBorder;
    expect(
      darkShape.side,
      const BorderSide(color: Color(0xFF334155), width: 2),
    );
    expect(dark.appBarTheme.backgroundColor, const Color(0xFF111827));
    expect(dark.appBarTheme.foregroundColor, const Color(0xFFF1F5F9));
    expect(dark.dividerTheme.color, const Color(0xFF475569));
  });

  test('theme components keep literal defaults and Tajawal typography', () {
    for (final Brightness brightness in Brightness.values) {
      final ThemeData theme = AppTheme.buildTheme(brightness);
      final bool isDark = brightness == Brightness.dark;
      final Color ink = isDark
          ? const Color(0xFFF1F5F9)
          : const Color(0xFF082F49);
      expect(theme.textTheme.bodyLarge?.fontFamily, 'Tajawal');
      expect(theme.textTheme.headlineSmall?.fontFamily, 'Tajawal');
      expect(theme.appBarTheme.titleTextStyle?.fontFamily, 'Tajawal');
      expect(theme.appBarTheme.titleTextStyle?.color, ink);
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.centerTitle, isTrue);
      expect(theme.dialogTheme.backgroundColor, Colors.transparent);
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(theme.popupMenuTheme.surfaceTintColor, Colors.transparent);
      expect(theme.dividerTheme.thickness, 1);
      expect(theme.iconTheme.color, ink);
      final FilledButtonThemeData filled = theme.filledButtonTheme;
      expect(
        filled.style!.minimumSize!.resolve(<WidgetState>{}),
        const Size(48, 48),
      );
      final NavigationBarThemeData nav = theme.navigationBarTheme;
      expect(nav.backgroundColor, Colors.transparent);
      expect(nav.indicatorColor, Colors.transparent);
      expect(
        nav.labelTextStyle!.resolve(<WidgetState>{
          WidgetState.selected,
        })?.fontFamily,
        'Tajawal',
      );
      for (final TextStyle? style in <TextStyle?>[
        theme.textTheme.bodyLarge,
        theme.textTheme.bodyMedium,
        theme.textTheme.headlineSmall,
        theme.textTheme.titleLarge,
        theme.textTheme.titleMedium,
        theme.textTheme.labelLarge,
        theme.textTheme.labelMedium,
        theme.textTheme.labelSmall,
      ]) {
        expect(style?.fontFamily, 'Tajawal');
      }
    }
  });

  test('unified normal card fill and semantic cards pass contrast', () {
    for (final Brightness brightness in Brightness.values) {
      final ThemeData theme = AppTheme.buildTheme(brightness);
      final AppDesignColors c = theme.extension<AppDesignColors>()!;
      final bool isDark = brightness == Brightness.dark;
      final Color fill = isDark
          ? const Color(0xFF1E293B)
          : const Color(0xFFFFFCF5);
      for (final int index in <int>[0, 3, 7]) {
        expect(c.cardFill(index: index), fill);
        expect(c.cardFill(personIdValue: 'p$index'), fill);
      }
      expect(c.cardContent(index: 2), c.ink);
      expect(_contrast(c.ink, fill), greaterThanOrEqualTo(4.5));
      expect(_contrast(c.slate, fill), greaterThanOrEqualTo(4.5));
      expect(theme.cardTheme.color, fill);
      expect(
        c.plainBackground,
        isDark ? const Color(0xFF0B1220) : const Color(0xFFEFEAE0),
      );
      expect(theme.scaffoldBackgroundColor, c.plainBackground);

      expect(
        c.semanticGreenFill,
        isDark ? const Color(0xFF0F2A21) : const Color(0xFFECFDF5),
      );
      expect(
        c.semanticGreenBorder,
        isDark ? const Color(0xFF2E7D57) : const Color(0xFF047857),
      );
      expect(
        c.semanticRedFill,
        isDark ? const Color(0xFF2C1416) : const Color(0xFFFEF2F2),
      );
      expect(
        c.semanticRedBorder,
        isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
      );
      expect(
        c.semanticBlueFill,
        isDark ? const Color(0xFF101F36) : const Color(0xFFEFF6FF),
      );
      expect(
        c.semanticBlueBorder,
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
      );
      expect(
        c.semanticAmberFill,
        isDark ? const Color(0xFF2A2111) : const Color(0xFFFFFBEB),
      );
      expect(
        c.semanticAmberBorder,
        isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
      );
      final List<(String, Color, Color)> semantic = <(String, Color, Color)>[
        ('neutral', c.semanticNeutralFill, c.semanticNeutralBorder),
        ('green', c.semanticGreenFill, c.semanticGreenBorder),
        ('red', c.semanticRedFill, c.semanticRedBorder),
        ('blue', c.semanticBlueFill, c.semanticBlueBorder),
        ('amber', c.semanticAmberFill, c.semanticAmberBorder),
        ('indigo', c.semanticIndigoFill, c.semanticIndigoBorder),
        ('mint', c.semanticMintFill, c.semanticMintBorder),
      ];
      for (final (String name, Color semFill, Color semBorder) in semantic) {
        final Color background = semFill.a < 1
            ? Color.alphaBlend(semFill, c.plainBackground)
            : semFill;
        expect(
          _contrast(semBorder, background),
          greaterThanOrEqualTo(3),
          reason: '$brightness $name border',
        );
        expect(
          _contrast(c.ink, background),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness $name ink',
        );
        expect(
          _contrast(c.slate, background),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness $name slate',
        );
      }
    }
  });

  test('tree card tokens match the 0042 literal table with valid contrast', () {
    for (final Brightness brightness in Brightness.values) {
      final bool isDark = brightness == Brightness.dark;
      final ThemeData theme = AppTheme.buildTheme(brightness);
      final AppDesignColors c = theme.extension<AppDesignColors>()!;
      final Color ivory = isDark
          ? const Color(0xFF1E293B)
          : const Color(0xFFFFFCF5);
      final Color navy = const Color(0xFF1E3A8A);
      final Color goldFill = isDark
          ? const Color(0xFF3B3118)
          : const Color(0xFFF7E7B4);
      final Color gray = isDark
          ? const Color(0xFF2A2F36)
          : const Color(0xFFE4E1DA);
      expect(c.treeCardFill, ivory);
      expect(c.treeCenterFill, navy);
      expect(c.treeSpouseFill, goldFill);
      expect(c.treeDeceasedFill, gray);
      expect(
        c.treeCardBorder,
        isDark ? const Color(0xFF64748B) : const Color(0xFF7C7260),
      );
      expect(
        c.treeCenterBorder,
        isDark ? const Color(0xFFF2C230) : const Color(0xFFB5840A),
      );
      expect(
        c.treeSpouseBorder,
        isDark ? const Color(0xFFF2C230) : const Color(0xFF8A6A12),
      );
      expect(
        c.treeDeceasedBorder,
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF7C7260),
      );
      expect(
        c.treeHighlightRing,
        isDark ? const Color(0xFFFDE68A) : const Color(0xFF3730A3),
      );
      expect(
        c.treeSearchRing,
        isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
      );

      // Borders against fills and text/years against fills.
      expect(_contrast(c.treeCardBorder, ivory), greaterThanOrEqualTo(3));
      expect(_contrast(c.treeCenterBorder, navy), greaterThanOrEqualTo(3));
      expect(_contrast(c.treeSpouseBorder, goldFill), greaterThanOrEqualTo(3));
      expect(_contrast(c.treeDeceasedBorder, gray), greaterThanOrEqualTo(3));
      for (final (Color fill, Color name, Color years)
          in <(Color, Color, Color)>[
            (ivory, c.ink, c.treeCardYears),
            (navy, Colors.white, c.treeCenterLifespan),
            (goldFill, c.ink, c.treeSpouseYears),
            (gray, c.ink, c.treeDeceasedYears),
          ]) {
        expect(
          _contrast(name, fill),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness name',
        );
        expect(
          _contrast(years, fill),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness years',
        );
      }
      // Branch icons remain legible on every tree fill: non-center icons on
      // non-center fills, and center icons on the navy center fill.
      for (final Color fill in <Color>[ivory, goldFill, gray]) {
        expect(
          _contrast(c.treeBranchCollapse(isCenter: false), fill),
          greaterThanOrEqualTo(3),
          reason: '$brightness collapse on $fill',
        );
        expect(
          _contrast(c.treeBranchExpand(isCenter: false), fill),
          greaterThanOrEqualTo(3),
          reason: '$brightness expand on $fill',
        );
      }
      expect(
        _contrast(c.treeBranchCollapse(isCenter: true), navy),
        greaterThanOrEqualTo(3),
        reason: '$brightness center collapse on $navy',
      );
      expect(
        _contrast(c.treeBranchExpand(isCenter: true), navy),
        greaterThanOrEqualTo(3),
        reason: '$brightness center expand on $navy',
      );
      expect(
        c.treeBranchCollapse(isCenter: false),
        isDark ? const Color(0xFFF2C230) : const Color(0xFF0B5E73),
      );
      expect(
        c.treeBranchExpand(isCenter: false),
        isDark ? const Color(0xFFFFE08A) : const Color(0xFF7A5200),
      );
      expect(c.treeBranchCollapse(isCenter: true), const Color(0xFFA6E2B2));
      expect(
        c.treeBranchIndicatorBackground(isCenter: false),
        isDark ? const Color(0xFFF2C230) : const Color(0xFF7A5200),
      );
      expect(
        c.treeBranchIndicatorForeground(isCenter: false),
        isDark ? const Color(0xFF102625) : const Color(0xFFFFE08A),
      );

      // Edge colors keep literal 0036 values and contrast the plain page.
      expect(
        c.parentEdge,
        isDark ? const Color(0xFFA6E2B2) : const Color(0xFF014242),
      );
      expect(
        c.unionEdge,
        isDark ? const Color(0xFFFFE08A) : const Color(0xFF4F3B00),
      );
      expect(
        c.nonLineageEdge,
        isDark ? const Color(0xFFA9C3BC) : const Color(0xFF475569),
      );
      expect(
        c.highlightEdge,
        isDark ? const Color(0xFFFDE68A) : const Color(0xFF3730A3),
      );
      for (final Color edge in <Color>[
        c.parentEdge,
        c.unionEdge,
        c.nonLineageEdge,
        c.highlightEdge,
      ]) {
        expect(_contrast(edge, c.plainBackground), greaterThanOrEqualTo(3));
      }
      final Color endedUnion = Color.alphaBlend(
        c.unionEdge.withValues(alpha: 0.6),
        c.plainBackground,
      );
      expect(_contrast(endedUnion, c.plainBackground), greaterThanOrEqualTo(3));
    }
  });

  test('appCardDecoration, AppIconChip and AppCard stay literal', () {
    final AppDesignColors light = AppDesignColors.light();
    final BoxDecoration decoration = appCardDecoration(
      const Color(0xFFFFFCF5),
      colors: light,
    );
    expect(decoration.color, const Color(0xFFFFFCF5));
    expect(decoration.borderRadius, BorderRadius.circular(26));
    expect(
      decoration.border,
      Border.all(color: const Color(0xFFE2D8C4), width: 2),
    );
    expect(decoration.boxShadow, const <BoxShadow>[
      BoxShadow(
        color: Color(0x21325E91),
        offset: Offset(0, 18),
        blurRadius: 45,
      ),
      BoxShadow(color: Color(0x1722577C), offset: Offset(0, 5)),
    ]);
    expect(AppDesignTokens.choiceSelectedBorderWidth, 1.5);
    expect(AppDesignTokens.choiceUnselectedBorderWidth, 1);
  });

  testWidgets('AppCard uses unified ivory fill and has no deco circle', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Column(
            children: <Widget>[
              AppCard(
                key: ValueKey<String>('card-a'),
                index: 0,
                child: Text('a'),
              ),
              AppCard(
                key: ValueKey<String>('card-b'),
                index: 7,
                personIdValue: 'p1',
                child: Text('b'),
              ),
              AppIconChip(
                key: ValueKey<String>('chip'),
                icon: Icons.star,
                color: Color(0xFF166534),
              ),
            ],
          ),
        ),
      ),
    );
    for (final String key in <String>['card-a', 'card-b']) {
      final Finder card = find.byKey(ValueKey<String>(key));
      final DecoratedBox box = tester.widget<DecoratedBox>(
        find.descendant(of: card, matching: find.byType(DecoratedBox)).first,
      );
      expect((box.decoration as BoxDecoration).color, const Color(0xFFFFFCF5));
    }
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('chip'))),
      const Size(56, 56),
    );
  });
}
