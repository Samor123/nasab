import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Light and dark themes sharing the Nasab palette and the Tajawal font.
abstract final class AppTheme {
  /// Font family declared under `flutter.fonts` in `pubspec.yaml`.
  ///
  /// Tajawal covers Arabic and Latin scripts and is distributed under the SIL
  /// Open Font License; the license text lives beside the font files.
  static const String fontFamily = 'Tajawal';

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.deepTeal,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? AppColors.mint : AppColors.deepTeal,
          onPrimary: isDark ? AppColors.ink : Colors.white,
          primaryContainer: isDark ? AppColors.deepTeal : AppColors.mintSoft,
          onPrimaryContainer: isDark ? AppColors.mintSoft : AppColors.deepTeal,
          secondary: isDark ? AppColors.gold : AppColors.goldInk,
          onSecondary: isDark ? AppColors.ink : Colors.white,
          secondaryContainer: isDark ? AppColors.goldInk : AppColors.goldSoft,
          onSecondaryContainer: isDark ? AppColors.goldSoft : AppColors.ink,
          tertiary: isDark ? AppColors.mint : AppColors.emerald,
          onTertiary: isDark ? AppColors.ink : Colors.white,
          surface: isDark ? AppColors.night : AppColors.paper,
          onSurface: isDark ? AppColors.nightOnSurface : AppColors.ink,
          surfaceContainerLowest: isDark ? AppColors.nightLowest : Colors.white,
          surfaceContainerLow: isDark ? AppColors.nightLow : AppColors.paperLow,
          surfaceContainer: isDark
              ? AppColors.nightContainer
              : AppColors.paperContainer,
          surfaceContainerHigh: isDark
              ? AppColors.nightHigh
              : AppColors.paperHigh,
          surfaceContainerHighest: isDark
              ? AppColors.nightHighest
              : AppColors.paperHighest,
          onSurfaceVariant: isDark
              ? AppColors.nightOnSurfaceVariant
              : AppColors.dayOnSurfaceVariant,
          outline: isDark ? AppColors.nightOutline : AppColors.dayOutline,
          outlineVariant: isDark
              ? AppColors.nightOutlineVariant
              : AppColors.dayOutlineVariant,
        );

    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.secondaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            height: 1.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          return states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant;
        }),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );

    final TextTheme textTheme = base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.55),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.5),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w500,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: fontFamily),
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
