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

List<Color> _stops(Brightness brightness) => brightness == Brightness.light
    ? const <Color>[Color(0xFFEEFAFF), Color(0xFFFFFAF0), Color(0xFFFFF0F5)]
    : const <Color>[Color(0xFF070B14), Color(0xFF0B1220), Color(0xFF111827)];

void main() {
  test('AppTheme light equals buildTheme for auto and matches literal token values', () {
    expect(
      AppTheme.light,
      AppTheme.buildTheme(Brightness.light, CardColorPalette.auto),
    );
    expect(
      AppTheme.dark,
      AppTheme.buildTheme(Brightness.dark, CardColorPalette.auto),
    );
    final ThemeData theme = AppTheme.light;
    final ColorScheme s = theme.colorScheme;
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(s.surface, const Color(0xFFFFFFFF));
    expect(s.onSurface, const Color(0xFF082F49));
    expect(s.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(s.surfaceContainerLow, const Color(0xFFF8FAFC));
    expect(s.surfaceContainer, const Color(0xFFF1F5F9));
    expect(s.surfaceContainerHigh, const Color(0xFFE2E8F0));
    expect(s.surfaceContainerHighest, const Color(0xFFF1F5F9));
    expect(s.onSurfaceVariant, const Color(0xFF475569));
    expect(s.outline, const Color(0xFF64748B));
    expect(s.outlineVariant, const Color(0xFFCBD5E1));
    expect(s.primary, const Color(0xFF4F46E5));
    expect(s.onPrimary, const Color(0xFFFFFFFF));
    expect(s.secondary, const Color(0xFF06B6D4));
    expect(s.onSecondary, const Color(0xFF082F49));
    expect(s.secondaryContainer, const Color(0xFFFFE08A));
    expect(s.onSecondaryContainer, const Color(0xFF102625));
    expect(s.tertiary, const Color(0xFF0E7490));
    expect(s.onTertiary, const Color(0xFFFFFFFF));
    expect(s.primaryContainer, const Color(0xFFEEF2FF));
    expect(s.onPrimaryContainer, const Color(0xFF3730A3));
    expect(s.tertiaryContainer, const Color(0xFFCCFBF1));
    expect(s.onTertiaryContainer, const Color(0xFF115E59));
    expect(s.error, const Color(0xFFB3261E));
    expect(s.onError, const Color(0xFFFFFFFF));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFEEFAFF));
    expect(theme.canvasColor, const Color(0xFFFFFFFF));
    expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFFA6D2EE)));
  });

  test(
    'dark theme equals buildTheme for auto and matches literal token values',
    () {
      final ThemeData theme = AppTheme.dark;
      final ColorScheme s = theme.colorScheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
      expect(s.surface, const Color(0xFF111827));
      expect(s.onSurface, const Color(0xFFF1F5F9));
      expect(s.surfaceContainerLowest, const Color(0xFF0B1220));
      expect(s.surfaceContainerLow, const Color(0xFF0B1220));
      expect(s.surfaceContainer, const Color(0xFF111827));
      expect(s.surfaceContainerHigh, const Color(0xFF1E293B));
      expect(s.surfaceContainerHighest, const Color(0xFF1E293B));
      expect(s.onSurfaceVariant, const Color(0xFFA9B7C9));
      expect(s.outline, const Color(0xFF94A3B8));
      expect(s.outlineVariant, const Color(0xFF475569));
      expect(s.primary, const Color(0xFFA5B4FC));
      expect(s.onPrimary, const Color(0xFF0B1220));
      expect(s.secondary, const Color(0xFF67E8F9));
      expect(s.onSecondary, const Color(0xFF0B1220));
      expect(s.secondaryContainer, const Color(0xFFFFE08A));
      expect(s.onSecondaryContainer, const Color(0xFF102625));
      expect(s.tertiary, const Color(0xFF2DD4BF));
      expect(s.onTertiary, const Color(0xFF0B1220));
      expect(s.primaryContainer, const Color(0xFF1E1B4B));
      expect(s.onPrimaryContainer, const Color(0xFFE0E7FF));
      expect(s.tertiaryContainer, const Color(0xFF0D2E2A));
      expect(s.onTertiaryContainer, const Color(0xFF5EEAD4));
      expect(s.error, const Color(0xFFFFB4AB));
      expect(s.onError, const Color(0xFF690005));
      expect(theme.scaffoldBackgroundColor, const Color(0xFF0B1220));
      expect(theme.canvasColor, const Color(0xFF111827));
      expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFF071A1A)));
    },
  );

  test('theme components follow the literal Vocas contract in both themes', () {
    for (final Brightness brightness in Brightness.values) {
      final bool isDark = brightness == Brightness.dark;
      final ThemeData theme = AppTheme.buildTheme(
        brightness,
        CardColorPalette.auto,
      );
      final Color ink = isDark
          ? const Color(0xFFF1F5F9)
          : const Color(0xFF082F49);
      final Color surface = isDark
          ? const Color(0xFF111827)
          : const Color(0xFFFFFFFF);
      final Color top = isDark
          ? const Color(0xFF0B1220)
          : const Color(0xFFEEFAFF);
      final Color cardBorder = isDark
          ? const Color(0xFF334155)
          : const Color(0xFFFFFFFF);
      final Color fieldFill = isDark
          ? const Color(0xFF0B1220)
          : const Color(0xFFF8FAFC);
      final Color primary = isDark
          ? const Color(0xFFA5B4FC)
          : const Color(0xFF4F46E5);
      final Color onPrimary = isDark
          ? const Color(0xFF0B1220)
          : const Color(0xFFFFFFFF);
      final Color outlineStrong = isDark
          ? const Color(0xFF94A3B8)
          : const Color(0xFF64748B);
      final Color borderStrong = isDark
          ? const Color(0xFF475569)
          : const Color(0xFFCBD5E1);

      expect(theme.scaffoldBackgroundColor, top);
      expect(theme.canvasColor, surface);
      expect(theme.appBarTheme.backgroundColor, surface);
      expect(theme.appBarTheme.foregroundColor, ink);
      expect(theme.appBarTheme.surfaceTintColor, Colors.transparent);
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.appBarTheme.centerTitle, isTrue);
      expect(theme.appBarTheme.titleTextStyle?.color, ink);
      expect(theme.appBarTheme.titleTextStyle?.fontWeight, FontWeight.w700);
      expect(theme.appBarTheme.titleTextStyle?.fontFamily, 'Tajawal');

      final CardThemeData card = theme.cardTheme;
      expect(
        card.color,
        isDark ? const Color(0xFF0F2E22) : const Color(0xFFDCFCE7),
      );
      expect(card.elevation, 0);
      expect(card.shadowColor, Colors.transparent);
      expect(card.surfaceTintColor, Colors.transparent);
      expect(card.margin, EdgeInsets.zero);
      final RoundedRectangleBorder shape =
          card.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(26));
      expect(shape.side, BorderSide(color: cardBorder, width: 2));

      expect(theme.dialogTheme.backgroundColor, Colors.transparent);
      expect(theme.dialogTheme.surfaceTintColor, Colors.transparent);
      expect(theme.dialogTheme.elevation, 0);
      expect(theme.bottomSheetTheme.backgroundColor, surface);
      expect(theme.bottomSheetTheme.modalBackgroundColor, surface);
      expect(theme.bottomSheetTheme.surfaceTintColor, Colors.transparent);
      expect(theme.bottomSheetTheme.elevation, 0);

      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(
        theme.snackBarTheme.backgroundColor,
        isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B),
      );
      expect(
        theme.snackBarTheme.actionTextColor,
        isDark ? const Color(0xFF3730A3) : const Color(0xFF67E8F9),
      );
      expect(theme.popupMenuTheme.color, surface);
      expect(theme.popupMenuTheme.surfaceTintColor, Colors.transparent);
      expect(
        theme.popupMenuTheme.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      );
      expect(theme.progressIndicatorTheme.color, primary);
      expect(
        theme.progressIndicatorTheme.linearTrackColor,
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
      );
      expect(theme.dividerTheme.color, borderStrong);
      expect(theme.dividerTheme.thickness, 1);
      expect(theme.dividerTheme.space, 1);
      expect(theme.iconTheme.color, ink);
      expect(
        theme.radioTheme.fillColor!.resolve(<WidgetState>{
          WidgetState.selected,
        }),
        primary,
      );
      expect(
        theme.radioTheme.fillColor!.resolve(<WidgetState>{}),
        isDark ? const Color(0xFFA9B7C9) : const Color(0xFF475569),
      );
      expect(
        theme.checkboxTheme.fillColor!.resolve(<WidgetState>{
          WidgetState.selected,
        }),
        primary,
      );

      final InputDecorationThemeData input = theme.inputDecorationTheme;
      expect(input.filled, isTrue);
      expect(input.fillColor, fieldFill);
      expect(
        input.labelStyle?.color,
        isDark ? const Color(0xFFA9B7C9) : const Color(0xFF475569),
      );
      expect(
        input.hintStyle?.color,
        isDark ? const Color(0xFF8B9AB0) : const Color(0xFF64748B),
      );
      expect(input.errorStyle?.color, theme.colorScheme.error);
      final OutlineInputBorder enabled =
          input.enabledBorder! as OutlineInputBorder;
      expect(enabled.borderRadius, BorderRadius.circular(14));
      expect(enabled.borderSide, BorderSide(color: outlineStrong, width: 1));
      final OutlineInputBorder focused =
          input.focusedBorder! as OutlineInputBorder;
      expect(focused.borderSide, BorderSide(color: primary, width: 2));

      final FilledButtonThemeData filled = theme.filledButtonTheme;
      final ButtonStyle filledStyle = filled.style!;
      expect(filledStyle.backgroundColor!.resolve(<WidgetState>{}), primary);
      expect(filledStyle.foregroundColor!.resolve(<WidgetState>{}), onPrimary);
      expect(
        filledStyle.minimumSize!.resolve(<WidgetState>{}),
        const Size(48, 48),
      );
      final OutlinedButtonThemeData outlined = theme.outlinedButtonTheme;
      expect(
        outlined.style!.side!.resolve(<WidgetState>{}),
        BorderSide(color: outlineStrong, width: 1.5),
      );
      expect(
        outlined.style!.foregroundColor!.resolve(<WidgetState>{}),
        primary,
      );
      expect(
        theme.textButtonTheme.style!.foregroundColor!.resolve(<WidgetState>{}),
        primary,
      );

      final NavigationBarThemeData nav = theme.navigationBarTheme;
      expect(nav.backgroundColor, Colors.transparent);
      expect(nav.indicatorColor, Colors.transparent);
      expect(nav.surfaceTintColor, Colors.transparent);
      expect(nav.elevation, 0);
      final TextStyle selectedLabel = nav.labelTextStyle!.resolve(<WidgetState>{
        WidgetState.selected,
      })!;
      final TextStyle unselectedLabel = nav.labelTextStyle!.resolve(
        <WidgetState>{},
      )!;
      expect(
        selectedLabel.color,
        isDark ? const Color(0xFFA5B4FC) : const Color(0xFF3730A3),
      );
      expect(selectedLabel.fontWeight, FontWeight.w800);
      expect(selectedLabel.fontSize, 12.5);
      expect(
        unselectedLabel.color,
        isDark ? const Color(0xFFA9B7C9) : const Color(0xFF475569),
      );
      expect(unselectedLabel.fontWeight, FontWeight.w600);
      expect(unselectedLabel.fontSize, 12);
      expect(selectedLabel.fontFamily, 'Tajawal');
      expect(unselectedLabel.fontFamily, 'Tajawal');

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

  test('all eleven card styles pass the contrast matrix in both themes', () {
    for (final Brightness brightness in Brightness.values) {
      for (final CardColorPalette palette in CardColorPalette.values) {
        final ThemeData theme = AppTheme.buildTheme(brightness, palette);
        final AppDesignColors colors = theme.extension<AppDesignColors>()!;
        expect(colors.palette, palette);
        expect(
          colors.cardFill(personIdValue: 'sara'),
          colors.paletteFill(
            CardPaletteResolver.resolveIndex(
              palette: palette,
              personIdValue: 'sara',
            ),
          ),
        );
        for (int index = 0; index < 10; index++) {
          final Color fill = colors.paletteFill(index);
          final Color content = colors.paletteContent(index);
          expect(_contrast(content, fill), greaterThanOrEqualTo(4.5));
          expect(_contrast(colors.ink, fill), greaterThanOrEqualTo(4.5));
          expect(_contrast(colors.slate, fill), greaterThanOrEqualTo(4.5));
          expect(
            _contrast(content, colors.iconChipSurface),
            greaterThanOrEqualTo(3),
          );
        }
      }
    }
  });

  test(
    'semantic cards, brand accents and tree tokens meet contrast and literals',
    () {
      for (final Brightness brightness in Brightness.values) {
        final bool isDark = brightness == Brightness.dark;
        final ThemeData theme = AppTheme.buildTheme(
          brightness,
          CardColorPalette.auto,
        );
        final AppDesignColors c = theme.extension<AppDesignColors>()!;
        final Color ink = isDark
            ? const Color(0xFFF1F5F9)
            : const Color(0xFF082F49);
        final Color slate = isDark
            ? const Color(0xFFA9B7C9)
            : const Color(0xFF475569);
        final List<(String, Color, Color)> semantic = <(String, Color, Color)>[
          ('neutral', c.semanticNeutralFill, c.semanticNeutralBorder),
          ('green', c.semanticGreenFill, c.semanticGreenBorder),
          ('red', c.semanticRedFill, c.semanticRedBorder),
          ('blue', c.semanticBlueFill, c.semanticBlueBorder),
          ('amber', c.semanticAmberFill, c.semanticAmberBorder),
          ('indigo', c.semanticIndigoFill, c.semanticIndigoBorder),
          ('mint', c.semanticMintFill, c.semanticMintBorder),
        ];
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
        expect(
          c.semanticIndigoFill,
          isDark ? const Color(0xFF1C1B3A) : const Color(0x124F46E5),
        );
        expect(
          c.semanticIndigoBorder,
          isDark ? const Color(0xFF818CF8) : const Color(0xFF4338CA),
        );
        expect(
          c.semanticMintFill,
          isDark ? const Color(0xFF0F2A21) : const Color(0xFFF0FDF4),
        );
        expect(
          c.semanticMintBorder,
          isDark ? const Color(0xFF2E7D57) : const Color(0xFF15803D),
        );
        final List<Color> fills = isDark
            ? <Color>[
                const Color(0xFF1E293B),
                const Color(0xFF0F2A21),
                const Color(0xFF2C1416),
                const Color(0xFF101F36),
                const Color(0xFF2A2111),
                const Color(0xFF1C1B3A),
                const Color(0xFF0F2A21),
              ]
            : <Color>[
                const Color(0xB3FFFFFF),
                const Color(0xFFECFDF5),
                const Color(0xFFFEF2F2),
                const Color(0xFFEFF6FF),
                const Color(0xFFFFFBEB),
                const Color(0x124F46E5),
                const Color(0xFFF0FDF4),
              ];
        for (int i = 0; i < semantic.length; i++) {
          final (String name, Color fillToken, Color border) = semantic[i];
          final Color fillLiteral = fills[i];
          expect(fillToken, fillLiteral, reason: '$brightness $name fill');
          final List<Color> backgrounds = fillLiteral.a < 1.0
              ? _stops(brightness)
                    .map((Color stop) => Color.alphaBlend(fillLiteral, stop))
                    .toList()
              : <Color>[fillLiteral];
          for (final Color background in backgrounds) {
            expect(
              _contrast(border, background),
              greaterThanOrEqualTo(3),
              reason: '$brightness $name border',
            );
            expect(
              _contrast(ink, background),
              greaterThanOrEqualTo(4.5),
              reason: '$brightness $name ink',
            );
            expect(
              _contrast(slate, background),
              greaterThanOrEqualTo(4.5),
              reason: '$brightness $name slate',
            );
          }
        }
        expect(
          _contrast(
            c.brandNavy,
            isDark ? const Color(0xFF111827) : const Color(0xFFFFFFFF),
          ),
          greaterThanOrEqualTo(4.5),
        );
        expect(c.brandNavyFill, const Color(0xFF1E3A8A));
        expect(
          _contrast(Colors.white, c.brandNavyFill),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          c.translationGreen,
          isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
        );
        expect(
          c.expressionTint,
          isDark ? const Color(0xFF3A1529) : const Color(0xFFFCE7F3),
        );
        expect(
          c.expressionText,
          isDark ? const Color(0xFFF9A8D4) : const Color(0xFF9D174D),
        );
        expect(
          _contrast(c.expressionText, c.expressionTint),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          c.readerActiveTint,
          isDark ? const Color(0xFF1E3A5F) : const Color(0xFFBBDEFB),
        );
        expect(
          c.keyTermChip,
          isDark ? const Color(0xFF262A5C) : const Color(0x144F46E5),
        );

        // Tree card literals and contrast.
        expect(
          c.treeHighlightedFill,
          isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
        );
        expect(
          c.treeHighlightedBorder,
          isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5),
        );
        expect(
          c.treeCenterFill,
          isDark ? const Color(0xFF4F46E5) : const Color(0xFF1E3A8A),
        );
        expect(
          c.treeCenterBorder,
          isDark ? const Color(0xFFFDE68A) : const Color(0xFFB5840A),
        );
        expect(c.treeCenterLifespan, const Color(0xFFD8ECF5));
        expect(c.treeSamePersonFill, const Color(0xFFFFE08A));
        expect(c.treeSamePersonText, const Color(0xFF102625));
        expect(
          c.treeRegularShadow,
          isDark
              ? const BoxShadow(
                  color: Color(0x40000000),
                  offset: Offset(0, 4),
                  blurRadius: 12,
                )
              : const BoxShadow(
                  color: Color(0x1A325E91),
                  offset: Offset(0, 4),
                  blurRadius: 12,
                ),
        );
        expect(c.treeHighlightedShadow, c.treeRegularShadow);
        expect(
          c.treeCenterShadow,
          isDark
              ? const BoxShadow(
                  color: Color(0x66000000),
                  offset: Offset(0, 5),
                  blurRadius: 14,
                )
              : const BoxShadow(
                  color: Color(0x26325E91),
                  offset: Offset(0, 5),
                  blurRadius: 14,
                ),
        );
        for (final Color fill in <Color>[
          c.treeHighlightedFill,
          c.treeCenterFill,
          ...List<Color>.generate(10, c.paletteFill),
        ]) {
          final List<Color> backgrounds = fill.a < 1.0
              ? _stops(brightness)
                    .map((Color stop) => Color.alphaBlend(fill, stop))
                    .toList()
              : <Color>[fill];
          for (final Color background in backgrounds) {
            final Color nameColor = fill == c.treeCenterFill
                ? Colors.white
                : c.ink;
            final Color detailColor = fill == c.treeCenterFill
                ? const Color(0xFFD8ECF5)
                : c.slate;
            expect(_contrast(nameColor, background), greaterThanOrEqualTo(4.5));
            expect(
              _contrast(detailColor, background),
              greaterThanOrEqualTo(4.5),
            );
          }
        }
        expect(
          _contrast(c.treeSamePersonText, c.treeSamePersonFill),
          greaterThanOrEqualTo(4.5),
        );
        for (final bool center in <bool>[false, true]) {
          final Color collapse = c.treeBranchCollapse(isCenter: center);
          final Color expand = c.treeBranchExpand(isCenter: center);
          final Color indicatorBg = c.treeBranchIndicatorBackground(
            isCenter: center,
          );
          final Color indicatorFg = c.treeBranchIndicatorForeground(
            isCenter: center,
          );
          final Color surface = center
              ? c.treeCenterFill
              : c.treeHighlightedFill;
          expect(_contrast(collapse, surface), greaterThanOrEqualTo(3));
          expect(_contrast(expand, surface), greaterThanOrEqualTo(3));
          expect(_contrast(indicatorFg, indicatorBg), greaterThanOrEqualTo(3));
        }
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
          c.treeBranchExpand(isCenter: true),
          isDark ? const Color(0xFFFFFFFF) : const Color(0xFFFFE08A),
        );
        expect(
          c.treeBranchIndicatorBackground(isCenter: false),
          isDark ? const Color(0xFFF2C230) : const Color(0xFF7A5200),
        );
        expect(
          c.treeBranchIndicatorForeground(isCenter: false),
          isDark ? const Color(0xFF102625) : const Color(0xFFFFE08A),
        );
        expect(
          c.treeBranchIndicatorForeground(isCenter: true),
          const Color(0xFF102625),
        );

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
        expect(c.unionEdge, isNot(const Color(0xFF7A5A00)));
        expect(c.nonLineageEdge, isNot(theme.colorScheme.outline));
      }
    },
  );

  test('appCardDecoration and icon chips keep the Vocas contract', () {
    final AppDesignColors light = AppDesignColors.light(CardColorPalette.auto);
    final BoxDecoration decoration = appCardDecoration(
      const Color(0xFFDCFCE7),
      colors: light,
    );
    expect(decoration.color, const Color(0xFFDCFCE7));
    expect(decoration.borderRadius, BorderRadius.circular(26));
    expect(
      decoration.border,
      Border.all(color: const Color(0xFFFFFFFF), width: 2),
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

  testWidgets('AppIconChip and AppDecoCircle keep their literal sizes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Stack(
            children: <Widget>[
              AppIconChip(
                key: ValueKey<String>('chip-default'),
                icon: Icons.star,
                color: Color(0xFF166534),
              ),
              AppIconChip(
                key: ValueKey<String>('chip-wide'),
                icon: Icons.star,
                color: Color(0xFF166534),
                size: 64,
                iconSize: 32,
              ),
              AppDecoCircle(key: ValueKey<String>('deco-96')),
              AppDecoCircle(key: ValueKey<String>('deco-80'), size: 80),
              AppDecoCircle(key: ValueKey<String>('deco-72'), size: 72),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('chip-default'))),
      const Size(56, 56),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('chip-wide'))),
      const Size(64, 64),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('deco-96'))),
      const Size(96, 96),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('deco-80'))),
      const Size(80, 80),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('deco-72'))),
      const Size(72, 72),
    );
  });
}
