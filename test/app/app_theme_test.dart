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
  test('light theme uses the emerald, gold and ivory palette', () {
    final ThemeData theme = AppTheme.light;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, AppColors.deepTeal);
    expect(theme.colorScheme.onPrimary, Colors.white);
    expect(theme.colorScheme.secondary, AppColors.goldInk);
    expect(theme.colorScheme.secondaryContainer, AppColors.goldSoft);
    expect(theme.colorScheme.surface, AppColors.paper);
    expect(theme.colorScheme.onSurface, AppColors.ink);
    expect(theme.scaffoldBackgroundColor, AppColors.paper);
    expect(theme.colorScheme.outlineVariant, AppColors.dayOutlineVariant);
  });

  test('dark theme inverts surface and accent roles for night reading', () {
    final ThemeData theme = AppTheme.dark;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppColors.mint);
    expect(theme.colorScheme.onPrimary, AppColors.ink);
    expect(theme.colorScheme.secondary, AppColors.gold);
    expect(theme.colorScheme.surface, AppColors.night);
    expect(theme.colorScheme.onSurface, AppColors.nightOnSurface);
    expect(theme.scaffoldBackgroundColor, AppColors.night);
    expect(theme.colorScheme.surfaceContainerLow, AppColors.nightLow);
    expect(theme.colorScheme.outlineVariant, AppColors.nightOutlineVariant);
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
        expect(selectedLabel?.color, theme.colorScheme.onSurface);
        expect(unselectedLabel?.fontFamily, AppTheme.fontFamily);
        expect(unselectedLabel?.fontWeight, FontWeight.w500);
        expect(unselectedLabel?.color, theme.colorScheme.onSurfaceVariant);
        expect(
          theme.navigationBarTheme.indicatorColor,
          theme.colorScheme.secondaryContainer,
        );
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
