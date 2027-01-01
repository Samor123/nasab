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

bool _isTranslucent(Color color) => color.a < 1.0;

void main() {
  test('AppTheme light and dark equal buildTheme and match literal values', () {
    expect(AppTheme.light, AppTheme.buildTheme(Brightness.light));
    expect(AppTheme.dark, AppTheme.buildTheme(Brightness.dark));

    final ThemeData light = AppTheme.light;
    final ColorScheme s = light.colorScheme;
    expect(light.useMaterial3, isTrue);
    expect(light.brightness, Brightness.light);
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
    expect(light.scaffoldBackgroundColor, const Color(0xFFEFEAE0));
    expect(light.scaffoldBackgroundColor, isNot(const Color(0xFFA6D2EE)));
    expect(light.canvasColor, const Color(0xFFFFFFFF));

    final CardThemeData lightCard = light.cardTheme;
    expect(lightCard.color, const Color(0xFFFFFCF5));
    expect(lightCard.elevation, 0);
    expect(lightCard.shadowColor, Colors.transparent);
    expect(lightCard.surfaceTintColor, Colors.transparent);
    expect(lightCard.margin, EdgeInsets.zero);
    final RoundedRectangleBorder lightShape =
        lightCard.shape! as RoundedRectangleBorder;
    expect(lightShape.borderRadius, BorderRadius.circular(26));
    expect(
      lightShape.side,
      const BorderSide(color: Color(0xFFFFFFFF), width: 2),
    );

    final ThemeData dark = AppTheme.dark;
    final ColorScheme ds = dark.colorScheme;
    expect(dark.useMaterial3, isTrue);
    expect(dark.brightness, Brightness.dark);
    expect(ds.surface, const Color(0xFF111827));
    expect(ds.onSurface, const Color(0xFFF1F5F9));
    expect(ds.surfaceContainerLowest, const Color(0xFF0B1220));
    expect(ds.surfaceContainerLow, const Color(0xFF0B1220));
    expect(ds.surfaceContainer, const Color(0xFF111827));
    expect(ds.surfaceContainerHigh, const Color(0xFF1E293B));
    expect(ds.surfaceContainerHighest, const Color(0xFF1E293B));
    expect(ds.onSurfaceVariant, const Color(0xFFA9B7C9));
    expect(ds.outline, const Color(0xFF94A3B8));
    expect(ds.outlineVariant, const Color(0xFF475569));
    expect(ds.primary, const Color(0xFFA5B4FC));
    expect(ds.onPrimary, const Color(0xFF0B1220));
    expect(ds.secondary, const Color(0xFF67E8F9));
    expect(ds.onSecondary, const Color(0xFF0B1220));
    expect(ds.secondaryContainer, const Color(0xFFFFE08A));
    expect(ds.onSecondaryContainer, const Color(0xFF102625));
    expect(ds.tertiary, const Color(0xFF2DD4BF));
    expect(ds.onTertiary, const Color(0xFF0B1220));
    expect(ds.primaryContainer, const Color(0xFF1E1B4B));
    expect(ds.onPrimaryContainer, const Color(0xFFE0E7FF));
    expect(ds.tertiaryContainer, const Color(0xFF0D2E2A));
    expect(ds.onTertiaryContainer, const Color(0xFF5EEAD4));
    expect(ds.error, const Color(0xFFFFB4AB));
    expect(ds.onError, const Color(0xFF690005));
    expect(dark.scaffoldBackgroundColor, const Color(0xFF0B1220));
    expect(dark.scaffoldBackgroundColor, isNot(const Color(0xFF071A1A)));
    expect(dark.canvasColor, const Color(0xFF111827));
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
      final bool isDark = brightness == Brightness.dark;
      final ThemeData theme = AppTheme.buildTheme(brightness);
      final Color ink = isDark
          ? const Color(0xFFF1F5F9)
          : const Color(0xFF082F49);
      final Color surface = isDark
          ? const Color(0xFF111827)
          : const Color(0xFFFFFFFF);
      final Color top = isDark
          ? const Color(0xFF0B1220)
          : const Color(0xFFEFEAE0);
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
        isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFCF5),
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
      expect(c.cardFill(personIdValue: 'sara'), fill);
      expect(c.cardContent(index: 2), c.ink);
      expect(_contrast(c.ink, fill), greaterThanOrEqualTo(4.5));
      expect(_contrast(c.slate, fill), greaterThanOrEqualTo(4.5));
      expect(theme.cardTheme.color, fill);
      expect(
        c.plainBackground,
        isDark ? const Color(0xFF0B1220) : const Color(0xFFEFEAE0),
      );
      expect(theme.scaffoldBackgroundColor, c.plainBackground);

      final Color ink = isDark
          ? const Color(0xFFF1F5F9)
          : const Color(0xFF082F49);
      final Color slate = isDark
          ? const Color(0xFFA9B7C9)
          : const Color(0xFF475569);
      final List<(String, Color, Color, Color)> semantic =
          <(String, Color, Color, Color)>[
            (
              'neutral',
              c.semanticNeutralFill,
              c.semanticNeutralBorder,
              isDark ? const Color(0xFF1E293B) : const Color(0xB3FFFFFF),
            ),
            (
              'green',
              c.semanticGreenFill,
              c.semanticGreenBorder,
              isDark ? const Color(0xFF0F2A21) : const Color(0xFFECFDF5),
            ),
            (
              'red',
              c.semanticRedFill,
              c.semanticRedBorder,
              isDark ? const Color(0xFF2C1416) : const Color(0xFFFEF2F2),
            ),
            (
              'blue',
              c.semanticBlueFill,
              c.semanticBlueBorder,
              isDark ? const Color(0xFF101F36) : const Color(0xFFEFF6FF),
            ),
            (
              'amber',
              c.semanticAmberFill,
              c.semanticAmberBorder,
              isDark ? const Color(0xFF2A2111) : const Color(0xFFFFFBEB),
            ),
            (
              'indigo',
              c.semanticIndigoFill,
              c.semanticIndigoBorder,
              isDark ? const Color(0xFF1C1B3A) : const Color(0x124F46E5),
            ),
            (
              'mint',
              c.semanticMintFill,
              c.semanticMintBorder,
              isDark ? const Color(0xFF0F2A21) : const Color(0xFFF0FDF4),
            ),
          ];
      expect(
        c.semanticGreenBorder,
        isDark ? const Color(0xFF2E7D57) : const Color(0xFF047857),
      );
      expect(
        c.semanticRedBorder,
        isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
      );
      expect(
        c.semanticBlueBorder,
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
      );
      expect(
        c.semanticAmberBorder,
        isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
      );
      expect(
        c.semanticIndigoBorder,
        isDark ? const Color(0xFF818CF8) : const Color(0xFF4338CA),
      );
      expect(
        c.semanticMintBorder,
        isDark ? const Color(0xFF2E7D57) : const Color(0xFF15803D),
      );
      for (final (String name, Color semFill, Color semBorder, Color literal)
          in semantic) {
        expect(semFill, literal, reason: '$brightness $name fill');
        final Color background = _isTranslucent(semFill)
            ? Color.alphaBlend(semFill, c.plainBackground)
            : semFill;
        expect(
          _contrast(semBorder, background),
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
      expect(
        c.treeCardYears,
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF5B6472),
      );
      expect(
        c.treeSpouseYears,
        isDark ? const Color(0xFFE7D9A8) : const Color(0xFF5B6472),
      );
      expect(
        c.treeDeceasedYears,
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF4B5563),
      );
      expect(c.treeCenterLifespan, const Color(0xFFD8ECF5));
      expect(
        c.treeRepeatBadgeFill,
        isDark ? const Color(0xFFF1F5F9) : const Color(0xFF082F49),
      );
      expect(
        c.treeRepeatBadgeForeground,
        isDark ? const Color(0xFF0B1220) : const Color(0xFFFFFFFF),
      );
      expect(
        c.treeRepeatBadgeOutline,
        isDark ? const Color(0xFF0B1220) : const Color(0xFFFFFCF5),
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
      expect(
        _contrast(c.treeRepeatBadgeForeground, c.treeRepeatBadgeFill),
        greaterThanOrEqualTo(4.5),
      );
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

  testWidgets('AppCard uses unified ivory fill and chips keep their sizes', (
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
      expect(
        (box.decoration as BoxDecoration).border,
        Border.all(color: const Color(0xFFFFFFFF), width: 2),
      );
    }
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('chip-default'))),
      const Size(56, 56),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('chip-wide'))),
      const Size(64, 64),
    );
  });
}
