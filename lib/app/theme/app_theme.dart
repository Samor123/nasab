import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Light and dark themes sharing the Tajawal font.
///
/// The light theme uses the F14 luxury sky palette and clean borderless cards.
/// The dark theme keeps its night teal and gold values unchanged.
abstract final class AppTheme {
  /// Font family declared under `flutter.fonts` in `pubspec.yaml`.
  ///
  /// Tajawal covers Arabic and Latin scripts and is distributed under the SIL
  /// Open Font License; the license text lives beside the font files.
  static const String fontFamily = 'Tajawal';

  static final ThemeData light = _buildLight();
  static final ThemeData dark = _buildDark();

  static ColorScheme _lightScheme() {
    return ColorScheme.fromSeed(
      seedColor: AppColors.dayPrimary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.dayPrimary,
      onPrimary: AppColors.dayOnPrimary,
      primaryContainer: AppColors.dayPrimaryContainer,
      onPrimaryContainer: AppColors.dayOnPrimaryContainer,
      secondary: AppColors.daySecondary,
      onSecondary: AppColors.dayOnSecondary,
      secondaryContainer: AppColors.daySecondaryContainer,
      onSecondaryContainer: AppColors.dayOnSecondaryContainer,
      tertiary: AppColors.dayTertiary,
      onTertiary: AppColors.dayOnTertiary,
      tertiaryContainer: AppColors.dayTertiaryContainer,
      onTertiaryContainer: AppColors.dayOnTertiaryContainer,
      surface: AppColors.daySky,
      onSurface: AppColors.dayOnSurface,
      surfaceContainerLowest: AppColors.daySurfaceContainerLowest,
      surfaceContainerLow: AppColors.daySurfaceContainerLow,
      surfaceContainer: AppColors.daySurfaceContainer,
      surfaceContainerHigh: AppColors.daySurfaceContainerHigh,
      surfaceContainerHighest: AppColors.daySurfaceContainerHighest,
      onSurfaceVariant: AppColors.dayOnSurfaceVariant,
      outline: AppColors.dayOutline,
      outlineVariant: AppColors.dayOutlineVariant,
      error: AppColors.dayError,
      onError: AppColors.dayOnError,
      errorContainer: AppColors.dayErrorContainer,
      onErrorContainer: AppColors.dayOnErrorContainer,
      inverseSurface: AppColors.dayInverseSurface,
      onInverseSurface: AppColors.dayOnInverseSurface,
      inversePrimary: AppColors.dayInversePrimary,
    );
  }

  static ColorScheme _darkScheme() {
    return ColorScheme.fromSeed(
      seedColor: AppColors.deepTeal,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.mint,
      onPrimary: AppColors.ink,
      primaryContainer: AppColors.deepTeal,
      onPrimaryContainer: AppColors.mintSoft,
      secondary: AppColors.gold,
      onSecondary: AppColors.ink,
      secondaryContainer: AppColors.goldInk,
      onSecondaryContainer: AppColors.goldSoft,
      tertiary: AppColors.mint,
      onTertiary: AppColors.ink,
      surface: AppColors.night,
      onSurface: AppColors.nightOnSurface,
      surfaceContainerLowest: AppColors.nightLowest,
      surfaceContainerLow: AppColors.nightLow,
      surfaceContainer: AppColors.nightContainer,
      surfaceContainerHigh: AppColors.nightHigh,
      surfaceContainerHighest: AppColors.nightHighest,
      onSurfaceVariant: AppColors.nightOnSurfaceVariant,
      outline: AppColors.nightOutline,
      outlineVariant: AppColors.nightOutlineVariant,
    );
  }

  static ThemeData _buildLight() {
    final ColorScheme scheme = _lightScheme();
    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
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
        backgroundColor: AppColors.dayNavBackground,
        indicatorColor: AppColors.dayNavIndicator,
        indicatorShape: const StadiumBorder(),
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shadowColor: AppColors.dayCardShadow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            height: 1.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? AppColors.dayNavSelectedLabel
                : AppColors.dayOnSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? AppColors.dayNavSelectedIcon
                : AppColors.dayOnSurfaceVariant,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: AppColors.dayCard,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: AppColors.dayCardShadow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide.none,
        ),
      ),
      dialogTheme: DialogThemeData(backgroundColor: scheme.surface),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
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
    return _withTextTheme(base, scheme);
  }

  static ThemeData _buildDark() {
    final ColorScheme scheme = _darkScheme();
    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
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
    return _withTextTheme(base, scheme);
  }

  static ThemeData _withTextTheme(ThemeData base, ColorScheme scheme) {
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
