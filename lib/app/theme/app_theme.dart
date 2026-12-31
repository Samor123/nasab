import 'package:material_ui/material_ui.dart';

import '../../shared/design/app_design.dart';

/// Vocas-based light and dark themes for Nasab (decision 0036).
///
/// Both themes share the Tajawal font family and the palette-aware
/// [AppDesignColors] extension. [light] and [dark] are the automatic-palette
/// defaults; [buildTheme] rebuilds every component for a chosen card palette.
abstract final class AppTheme {
  /// Font family declared under `flutter.fonts` in `pubspec.yaml`.
  static const String fontFamily = 'Tajawal';

  static final ThemeData light = buildTheme(
    Brightness.light,
    CardColorPalette.auto,
  );
  static final ThemeData dark = buildTheme(
    Brightness.dark,
    CardColorPalette.auto,
  );

  static ColorScheme _scheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    return ColorScheme.fromSeed(
      seedColor: AppDesignTokens.seedColor,
      brightness: brightness,
    ).copyWith(
      surface: isDark
          ? AppDesignTokens.darkSurface
          : AppDesignTokens.lightSurface,
      onSurface: isDark
          ? AppDesignTokens.darkOnSurface
          : AppDesignTokens.lightOnSurface,
      surfaceContainerLowest: isDark
          ? AppDesignTokens.darkSurfaceContainerLowest
          : AppDesignTokens.lightSurfaceContainerLowest,
      surfaceContainerLow: isDark
          ? AppDesignTokens.darkSurfaceContainerLow
          : AppDesignTokens.lightSurfaceContainerLow,
      surfaceContainer: isDark
          ? AppDesignTokens.darkSurfaceContainer
          : AppDesignTokens.lightSurfaceContainer,
      surfaceContainerHigh: isDark
          ? AppDesignTokens.darkSurfaceContainerHigh
          : AppDesignTokens.lightSurfaceContainerHigh,
      surfaceContainerHighest: isDark
          ? AppDesignTokens.darkSurfaceContainerHighest
          : AppDesignTokens.lightSurfaceContainerHighest,
      onSurfaceVariant: isDark
          ? AppDesignTokens.darkOnSurfaceVariant
          : AppDesignTokens.lightOnSurfaceVariant,
      outline: isDark
          ? AppDesignTokens.darkOutline
          : AppDesignTokens.lightOutline,
      outlineVariant: isDark
          ? AppDesignTokens.darkOutlineVariant
          : AppDesignTokens.lightOutlineVariant,
      primary: isDark
          ? AppDesignTokens.darkPrimary
          : AppDesignTokens.lightPrimary,
      onPrimary: isDark
          ? AppDesignTokens.darkOnPrimary
          : AppDesignTokens.lightOnPrimary,
      secondary: isDark
          ? AppDesignTokens.darkSecondary
          : AppDesignTokens.lightSecondary,
      onSecondary: isDark
          ? AppDesignTokens.darkOnSecondary
          : AppDesignTokens.lightOnSecondary,
      secondaryContainer: isDark
          ? AppDesignTokens.darkSecondaryContainer
          : AppDesignTokens.lightSecondaryContainer,
      onSecondaryContainer: isDark
          ? AppDesignTokens.darkOnSecondaryContainer
          : AppDesignTokens.lightOnSecondaryContainer,
      tertiary: isDark
          ? AppDesignTokens.darkTertiary
          : AppDesignTokens.lightTertiary,
      onTertiary: isDark
          ? AppDesignTokens.darkOnTertiary
          : AppDesignTokens.lightOnTertiary,
      primaryContainer: isDark
          ? AppDesignTokens.darkPrimaryContainer
          : AppDesignTokens.lightPrimaryContainer,
      onPrimaryContainer: isDark
          ? AppDesignTokens.darkOnPrimaryContainer
          : AppDesignTokens.lightOnPrimaryContainer,
      tertiaryContainer: isDark
          ? AppDesignTokens.darkTertiaryContainer
          : AppDesignTokens.lightTertiaryContainer,
      onTertiaryContainer: isDark
          ? AppDesignTokens.darkOnTertiaryContainer
          : AppDesignTokens.lightOnTertiaryContainer,
      error: isDark ? AppDesignTokens.darkError : AppDesignTokens.lightError,
      onError: isDark
          ? AppDesignTokens.darkOnError
          : AppDesignTokens.lightOnError,
    );
  }

  static final Map<(Brightness, CardColorPalette), ThemeData> _cache =
      <(Brightness, CardColorPalette), ThemeData>{};

  /// Builds the complete theme for [brightness] and [palette].
  ///
  /// Results are cached per brightness/palette pair so the static defaults
  /// and repeated builds share one immutable value.
  static ThemeData buildTheme(Brightness brightness, CardColorPalette palette) {
    return _cache.putIfAbsent((
      brightness,
      palette,
    ), () => _buildTheme(brightness, palette));
  }

  static ThemeData _buildTheme(
    Brightness brightness,
    CardColorPalette palette,
  ) {
    final bool isDark = brightness == Brightness.dark;
    final ColorScheme scheme = _scheme(brightness);
    final AppDesignColors colors = isDark
        ? AppDesignColors.dark(palette)
        : AppDesignColors.light(palette);
    final Color topSurface = colors.topSurface;
    final Color fieldFill = colors.fieldFill;
    final Color border = colors.border;
    final Color borderStrong = colors.borderStrong;
    final Color cardBorder = colors.cardBorder;
    final Color ink = colors.ink;
    final Color slate = colors.slate;
    final Color primary = scheme.primary;
    final Color onPrimary = scheme.onPrimary;
    final Color outlineStrong = isDark
        ? AppDesignTokens.darkOutline
        : AppDesignTokens.lightOutline;
    final Color snackBackground = isDark
        ? const Color(0xFFF1F5F9)
        : const Color(0xFF1E293B);
    final Color snackForeground = isDark
        ? const Color(0xFF111827)
        : const Color(0xFFFFFFFF);
    final Color snackAction = isDark
        ? const Color(0xFF3730A3)
        : const Color(0xFF67E8F9);
    final Color cardColor = colors.cardFill(index: 0);

    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: topSurface,
      canvasColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      extensions: <ThemeExtension<dynamic>>[colors],
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.surface,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusXl),
          side: BorderSide(color: cardBorder, width: 2),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        modalBackgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDesignTokens.radiusSheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: snackBackground,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: snackForeground,
        ),
        actionTextColor: snackAction,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(fontFamily: fontFamily, color: ink),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: border,
        circularTrackColor: border,
      ),
      dividerTheme: DividerThemeData(
        color: borderStrong,
        thickness: 1,
        space: 1,
      ),
      iconTheme: IconThemeData(color: ink),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? primary : colors.slate,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? primary : colors.slate,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: fieldFill,
        labelStyle: TextStyle(fontFamily: fontFamily, color: slate),
        hintStyle: TextStyle(fontFamily: fontFamily, color: colors.muted),
        errorStyle: TextStyle(fontFamily: fontFamily, color: scheme.error),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
          borderSide: BorderSide(color: outlineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
          borderSide: BorderSide(color: outlineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
          borderSide: BorderSide(color: borderStrong),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(48, 48)),
          backgroundColor: WidgetStateProperty.resolveWith<Color?>(
            (Set<WidgetState> states) => states.contains(WidgetState.disabled)
                ? primary.withValues(alpha: 0.38)
                : primary,
          ),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>(
            (Set<WidgetState> states) => states.contains(WidgetState.disabled)
                ? onPrimary.withValues(alpha: 0.6)
                : onPrimary,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(48, 48)),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>(
            (Set<WidgetState> states) => states.contains(WidgetState.disabled)
                ? primary.withValues(alpha: 0.38)
                : primary,
          ),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: outlineStrong, width: 1.5),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(48, 48)),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>(
            (Set<WidgetState> states) => states.contains(WidgetState.disabled)
                ? primary.withValues(alpha: 0.38)
                : primary,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
            ),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: selected ? 12.5 : 12,
            height: 1.2,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? colors.navSelectedLabel : colors.navUnselected,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: selected ? 24 : 22,
            color: selected ? Colors.white : colors.navUnselected,
          );
        }),
      ),
    );

    final TextTheme textTheme = base.textTheme
        .apply(fontFamily: fontFamily, bodyColor: ink, displayColor: ink)
        .copyWith(
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w900,
            height: 1.25,
            color: ink,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            height: 1.25,
            color: ink,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w800,
            height: 1.3,
            color: ink,
          ),
          titleSmall: base.textTheme.titleSmall?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontFamily: fontFamily,
            height: 1.55,
            color: ink,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            fontFamily: fontFamily,
            height: 1.5,
            color: ink,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(
            fontFamily: fontFamily,
            color: slate,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
          labelMedium: base.textTheme.labelMedium?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
          labelSmall: base.textTheme.labelSmall?.copyWith(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            color: slate,
          ),
        );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: fontFamily,
        bodyColor: ink,
        displayColor: ink,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
