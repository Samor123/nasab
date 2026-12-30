import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_colors.dart';
import 'package:nasab/app/theme/app_theme.dart';

double _contrastRatio(Color first, Color second) {
  final double lighter = first.computeLuminance() > second.computeLuminance()
      ? first.computeLuminance()
      : second.computeLuminance();
  final double darker = first.computeLuminance() > second.computeLuminance()
      ? second.computeLuminance()
      : first.computeLuminance();
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test(
    'light theme uses the luxury sky palette and clean borderless cards',
    () {
      final ThemeData theme = AppTheme.light;
      final ColorScheme scheme = theme.colorScheme;

      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(AppColors.daySky, const Color(0xFFA6D2EE));
      expect(scheme.surface, const Color(0xFFA6D2EE));
      expect(theme.scaffoldBackgroundColor, const Color(0xFFA6D2EE));
      expect(theme.appBarTheme.backgroundColor, const Color(0xFFA6D2EE));
      expect(scheme.onSurface, const Color(0xFF102625));
      expect(scheme.onSurfaceVariant, const Color(0xFF3A4F4B));
      expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(scheme.surfaceContainerLow, const Color(0xFFE8F4FB));
      expect(scheme.surfaceContainer, const Color(0xFFDDF0FA));
      expect(scheme.surfaceContainerHigh, const Color(0xFFD2EAF6));
      expect(scheme.surfaceContainerHighest, const Color(0xFFC7E4F2));
      expect(scheme.primary, const Color(0xFF014242));
      expect(scheme.onPrimary, const Color(0xFFFFFFFF));
      expect(scheme.primaryContainer, const Color(0xFFCDEAF3));
      expect(scheme.onPrimaryContainer, const Color(0xFF073C4A));
      expect(scheme.secondary, const Color(0xFF7A5A00));
      expect(scheme.onSecondary, const Color(0xFFFFFFFF));
      expect(scheme.secondaryContainer, const Color(0xFFFFE08A));
      expect(scheme.onSecondaryContainer, const Color(0xFF102625));
      expect(scheme.tertiary, const Color(0xFF0B5E73));
      expect(scheme.onTertiary, const Color(0xFFFFFFFF));
      expect(scheme.tertiaryContainer, const Color(0xFFD5EEF2));
      expect(scheme.onTertiaryContainer, const Color(0xFF0B4C5C));
      expect(scheme.outline, const Color(0xFF456B7E));
      expect(scheme.outlineVariant, const Color(0xFF5E8AA3));
      expect(scheme.error, const Color(0xFFB3261E));
      expect(scheme.onError, const Color(0xFFFFFFFF));
      expect(scheme.errorContainer, const Color(0xFFF9DEDC));
      expect(scheme.onErrorContainer, const Color(0xFF410E0B));
      expect(scheme.inverseSurface, const Color(0xFF0B4C5C));
      expect(scheme.onInverseSurface, const Color(0xFFF4FBFF));
      expect(scheme.inversePrimary, const Color(0xFFFFE08A));

      final CardThemeData card = theme.cardTheme;
      expect(card.color, const Color(0xFFF7F8FA));
      expect(card.elevation, 1);
      expect(card.shadowColor, const Color(0x140B2A3A));
      expect(card.surfaceTintColor, Colors.transparent);
      expect(card.margin, EdgeInsets.zero);
      final RoundedRectangleBorder shape =
          card.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(20));
      expect(shape.side, BorderSide.none);

      final NavigationBarThemeData nav = theme.navigationBarTheme;
      expect(nav.backgroundColor, const Color(0xFFEAF5FC));
      expect(nav.indicatorColor, const Color(0xFF014242));
      expect(nav.indicatorShape, const StadiumBorder());
      expect(nav.surfaceTintColor, Colors.transparent);
      expect(nav.elevation, 3);
      expect(nav.shadowColor, const Color(0x140B2A3A));
      final TextStyle selectedLabel = nav.labelTextStyle!.resolve(<WidgetState>{
        WidgetState.selected,
      })!;
      expect(selectedLabel.color, const Color(0xFF0B4C5C));
      expect(selectedLabel.fontWeight, FontWeight.w700);
      expect(selectedLabel.fontFamily, AppTheme.fontFamily);
      final TextStyle unselectedLabel = nav.labelTextStyle!.resolve(
        <WidgetState>{},
      )!;
      expect(unselectedLabel.color, const Color(0xFF3A4F4B));
      expect(unselectedLabel.fontWeight, FontWeight.w500);
      expect(
        nav.iconTheme!.resolve(<WidgetState>{WidgetState.selected})!.color,
        const Color(0xFFFFE08A),
      );
      expect(
        nav.iconTheme!.resolve(<WidgetState>{})!.color,
        const Color(0xFF3A4F4B),
      );
    },
  );

  test('dark theme keeps its complete literal night snapshot', () {
    final ThemeData theme = AppTheme.dark;
    final ColorScheme s = theme.colorScheme;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(s.primary, const Color(0xFFA6E2B2));
    expect(s.onPrimary, const Color(0xFF102625));
    expect(s.primaryContainer, const Color(0xFF014242));
    expect(s.onPrimaryContainer, const Color(0xFFD8F1DE));
    expect(s.secondary, const Color(0xFFF2C230));
    expect(s.onSecondary, const Color(0xFF102625));
    expect(s.secondaryContainer, const Color(0xFF7A5A00));
    expect(s.onSecondaryContainer, const Color(0xFFFFE08A));
    expect(s.tertiary, const Color(0xFFA6E2B2));
    expect(s.onTertiary, const Color(0xFF102625));
    expect(s.tertiaryContainer, const Color(0xFF334863));
    expect(s.onTertiaryContainer, const Color(0xFFD3E4FF));
    expect(s.error, const Color(0xFFFFB4AB));
    expect(s.onError, const Color(0xFF690005));
    expect(s.errorContainer, const Color(0xFF93000A));
    expect(s.onErrorContainer, const Color(0xFFFFDAD6));
    expect(s.surface, const Color(0xFF071A1A));
    expect(s.onSurface, const Color(0xFFEAF4EF));
    expect(s.onSurfaceVariant, const Color(0xFFA9C3BC));
    expect(s.surfaceDim, const Color(0xFF0E1514));
    expect(s.surfaceBright, const Color(0xFF343A3A));
    expect(s.surfaceContainerLowest, const Color(0xFF041111));
    expect(s.surfaceContainerLow, const Color(0xFF0B2221));
    expect(s.surfaceContainer, const Color(0xFF102A29));
    expect(s.surfaceContainerHigh, const Color(0xFF153331));
    expect(s.surfaceContainerHighest, const Color(0xFF1B3D3A));
    expect(s.outline, const Color(0xFF8CA7A1));
    expect(s.outlineVariant, const Color(0xFF365350));
    expect(s.shadow, const Color(0xFF000000));
    expect(s.scrim, const Color(0xFF000000));
    expect(s.inverseSurface, const Color(0xFFDDE4E3));
    expect(s.onInverseSurface, const Color(0xFF2B3231));
    expect(s.inversePrimary, const Color(0xFF006A6A));
    expect(s.surfaceTint, const Color(0xFF80D5D4));
    expect(theme.scaffoldBackgroundColor, const Color(0xFF071A1A));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFF071A1A));
    expect(theme.appBarTheme.foregroundColor, const Color(0xFFEAF4EF));
    expect(theme.appBarTheme.titleTextStyle?.color, const Color(0xFFEAF4EF));
    expect(theme.appBarTheme.elevation, 0);
    expect(theme.appBarTheme.centerTitle, isTrue);

    final NavigationBarThemeData nav = theme.navigationBarTheme;
    expect(nav.backgroundColor, const Color(0xFF0B2221));
    expect(nav.indicatorColor, const Color(0xFF7A5A00));
    expect(nav.indicatorShape, isNull);
    expect(nav.elevation, 0);
    expect(nav.shadowColor, isNull);
    final TextStyle selected = nav.labelTextStyle!.resolve(<WidgetState>{
      WidgetState.selected,
    })!;
    final TextStyle unselected = nav.labelTextStyle!.resolve(<WidgetState>{})!;
    expect(selected.color, const Color(0xFFEAF4EF));
    expect(selected.fontWeight, FontWeight.w700);
    expect(unselected.color, const Color(0xFFA9C3BC));
    expect(unselected.fontWeight, FontWeight.w500);
    expect(
      nav.iconTheme!.resolve(<WidgetState>{WidgetState.selected})!.color,
      const Color(0xFFFFE08A),
    );
    expect(
      nav.iconTheme!.resolve(<WidgetState>{})!.color,
      const Color(0xFFA9C3BC),
    );

    final CardThemeData card = theme.cardTheme;
    expect(card.color, const Color(0xFF0B2221));
    expect(card.elevation, 0);
    expect(card.shadowColor, isNull);
    expect(card.surfaceTintColor, const Color(0x00000000));
    final RoundedRectangleBorder shape = card.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(20));
    expect(shape.side, const BorderSide(color: Color(0xFF365350)));
    expect(theme.dividerTheme.color, const Color(0xFF365350));
    expect(
      theme.radioTheme.fillColor!.resolve(<WidgetState>{WidgetState.selected}),
      const Color(0xFFA6E2B2),
    );
    expect(
      theme.radioTheme.fillColor!.resolve(<WidgetState>{}),
      const Color(0xFFA9C3BC),
    );
  });

  test(
    'applies Tajawal to text, app bar and navigation labels in both themes',
    () {
      for (final ThemeData theme in <ThemeData>[
        AppTheme.light,
        AppTheme.dark,
      ]) {
        expect(theme.textTheme.bodyLarge?.fontFamily, AppTheme.fontFamily);
        expect(theme.textTheme.headlineSmall?.fontFamily, AppTheme.fontFamily);
        expect(theme.textTheme.bodyLarge?.fontFamily, 'Tajawal');
        expect(
          theme.appBarTheme.titleTextStyle?.fontFamily,
          AppTheme.fontFamily,
        );

        final TextStyle? selectedLabel = theme.navigationBarTheme.labelTextStyle
            ?.resolve(<WidgetState>{WidgetState.selected});
        final TextStyle? unselectedLabel = theme
            .navigationBarTheme
            .labelTextStyle
            ?.resolve(<WidgetState>{});
        expect(selectedLabel?.fontFamily, AppTheme.fontFamily);
        expect(selectedLabel?.fontWeight, FontWeight.w700);
        expect(unselectedLabel?.fontFamily, AppTheme.fontFamily);
        expect(unselectedLabel?.fontWeight, FontWeight.w500);
        if (theme.brightness == Brightness.dark) {
          expect(selectedLabel?.color, const Color(0xFFEAF4EF));
          expect(unselectedLabel?.color, const Color(0xFFA9C3BC));
          expect(
            theme.navigationBarTheme.indicatorColor,
            const Color(0xFF7A5A00),
          );
        } else {
          expect(selectedLabel?.color, const Color(0xFF0B4C5C));
          expect(unselectedLabel?.color, const Color(0xFF3A4F4B));
          expect(
            theme.navigationBarTheme.indicatorColor,
            const Color(0xFF014242),
          );
        }
      }
    },
  );

  test('key text pairs meet WCAG AA contrast in both themes', () {
    final List<(String, ColorScheme, List<(String, Color, Color)>)> cases =
        <(String, ColorScheme, List<(String, Color, Color)>)>[
          (
            'light',
            AppTheme.light.colorScheme,
            <(String, Color, Color)>[
              (
                'primary',
                AppTheme.light.colorScheme.primary,
                AppTheme.light.colorScheme.onPrimary,
              ),
              (
                'secondary',
                AppTheme.light.colorScheme.secondary,
                AppTheme.light.colorScheme.onSecondary,
              ),
              (
                'secondaryContainer',
                AppTheme.light.colorScheme.secondaryContainer,
                AppTheme.light.colorScheme.onSecondaryContainer,
              ),
              (
                'primaryContainer',
                AppTheme.light.colorScheme.primaryContainer,
                AppTheme.light.colorScheme.onPrimaryContainer,
              ),
              (
                'surface',
                AppTheme.light.colorScheme.surface,
                AppTheme.light.colorScheme.onSurface,
              ),
              (
                'surfaceContainerLow',
                AppTheme.light.colorScheme.surfaceContainerLow,
                AppTheme.light.colorScheme.onSurface,
              ),
              (
                'tertiary',
                AppTheme.light.colorScheme.tertiary,
                AppTheme.light.colorScheme.onTertiary,
              ),
            ],
          ),
          (
            'dark',
            AppTheme.dark.colorScheme,
            <(String, Color, Color)>[
              (
                'primary',
                AppTheme.dark.colorScheme.primary,
                AppTheme.dark.colorScheme.onPrimary,
              ),
              (
                'secondary',
                AppTheme.dark.colorScheme.secondary,
                AppTheme.dark.colorScheme.onSecondary,
              ),
              (
                'secondaryContainer',
                AppTheme.dark.colorScheme.secondaryContainer,
                AppTheme.dark.colorScheme.onSecondaryContainer,
              ),
              (
                'primaryContainer',
                AppTheme.dark.colorScheme.primaryContainer,
                AppTheme.dark.colorScheme.onPrimaryContainer,
              ),
              (
                'surface',
                AppTheme.dark.colorScheme.surface,
                AppTheme.dark.colorScheme.onSurface,
              ),
              (
                'surfaceContainerLow',
                AppTheme.dark.colorScheme.surfaceContainerLow,
                AppTheme.dark.colorScheme.onSurface,
              ),
              (
                'tertiary',
                AppTheme.dark.colorScheme.tertiary,
                AppTheme.dark.colorScheme.onTertiary,
              ),
            ],
          ),
        ];

    for (final (
          String themeName,
          ColorScheme scheme,
          List<(String, Color, Color)> pairs,
        )
        in cases) {
      expect(scheme.brightness.name, themeName);
      for (final (String role, Color background, Color foreground) in pairs) {
        expect(
          _contrastRatio(background, foreground),
          greaterThanOrEqualTo(4.5),
          reason: '$themeName $role contrast',
        );
      }
    }
  });
}
