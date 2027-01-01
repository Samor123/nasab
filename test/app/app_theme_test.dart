import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_colors.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/shared/design/app_design.dart';

double _contrastRatio(Color first, Color second) {
  final double a = first.computeLuminance();
  final double b = second.computeLuminance();
  final double lighter = a > b ? a : b;
  final double darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('light theme uses the plain surface and unified card fill', () {
    final ThemeData theme = AppTheme.light;
    final ColorScheme scheme = theme.colorScheme;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFEFEAE0));
    expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFFA6D2EE)));
    expect(AppColors.daySky, const Color(0xFFA6D2EE));
    expect(scheme.surface, const Color(0xFFFFFFFF));
    expect(scheme.onSurface, const Color(0xFF082F49));
    expect(scheme.onSurfaceVariant, const Color(0xFF475569));
    expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(scheme.surfaceContainerLow, const Color(0xFFF8FAFC));
    expect(scheme.surfaceContainer, const Color(0xFFF1F5F9));
    expect(scheme.surfaceContainerHigh, const Color(0xFFE2E8F0));
    expect(scheme.surfaceContainerHighest, const Color(0xFFF1F5F9));
    expect(scheme.primary, const Color(0xFF4F46E5));
    expect(scheme.onPrimary, const Color(0xFFFFFFFF));
    expect(scheme.primaryContainer, const Color(0xFFEEF2FF));
    expect(scheme.onPrimaryContainer, const Color(0xFF3730A3));
    expect(scheme.secondary, const Color(0xFF06B6D4));
    expect(scheme.onSecondary, const Color(0xFF082F49));
    expect(scheme.secondaryContainer, const Color(0xFFFFE08A));
    expect(scheme.onSecondaryContainer, const Color(0xFF102625));
    expect(scheme.tertiary, const Color(0xFF0E7490));
    expect(scheme.onTertiary, const Color(0xFFFFFFFF));
    expect(scheme.tertiaryContainer, const Color(0xFFCCFBF1));
    expect(scheme.onTertiaryContainer, const Color(0xFF115E59));
    expect(scheme.outline, const Color(0xFF64748B));
    expect(scheme.outlineVariant, const Color(0xFFCBD5E1));
    expect(scheme.error, const Color(0xFFB3261E));
    expect(scheme.onError, const Color(0xFFFFFFFF));

    final CardThemeData card = theme.cardTheme;
    expect(card.color, const Color(0xFFFFFCF5));
    expect(card.elevation, 0);
    expect(card.shadowColor, Colors.transparent);
    expect(card.surfaceTintColor, Colors.transparent);
    expect(card.margin, EdgeInsets.zero);
    final RoundedRectangleBorder shape = card.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(26));
    expect(shape.side, const BorderSide(color: Color(0xFFFFFFFF), width: 2));

    expect(theme.dialogTheme.backgroundColor, Colors.transparent);
    expect(theme.bottomSheetTheme.backgroundColor, const Color(0xFFFFFFFF));
    expect(
      theme.bottomSheetTheme.modalBackgroundColor,
      const Color(0xFFFFFFFF),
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
    expect(selectedLabel.color, const Color(0xFF3730A3));
    expect(selectedLabel.fontWeight, FontWeight.w800);
    expect(selectedLabel.fontSize, 12.5);
    expect(unselectedLabel.color, const Color(0xFF475569));
    expect(unselectedLabel.fontWeight, FontWeight.w600);
    expect(unselectedLabel.fontSize, 12);
  });

  test('dark theme uses the Vocas dark palette and rejects the legacy night values', () {
    final ThemeData theme = AppTheme.dark;
    final ColorScheme s = theme.colorScheme;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0B1220));
    expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFF071A1A)));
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
    expect(s.primaryContainer, const Color(0xFF1E1B4B));
    expect(s.onPrimaryContainer, const Color(0xFFE0E7FF));
    expect(s.secondary, const Color(0xFF67E8F9));
    expect(s.onSecondary, const Color(0xFF0B1220));
    expect(s.secondaryContainer, const Color(0xFFFFE08A));
    expect(s.onSecondaryContainer, const Color(0xFF102625));
    expect(s.tertiary, const Color(0xFF2DD4BF));
    expect(s.onTertiary, const Color(0xFF0B1220));
    expect(s.tertiaryContainer, const Color(0xFF0D2E2A));
    expect(s.onTertiaryContainer, const Color(0xFF5EEAD4));
    expect(s.error, const Color(0xFFFFB4AB));
    expect(s.onError, const Color(0xFF690005));

    expect(theme.canvasColor, const Color(0xFF111827));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFF111827));
    expect(theme.appBarTheme.foregroundColor, const Color(0xFFF1F5F9));
    expect(theme.appBarTheme.titleTextStyle?.color, const Color(0xFFF1F5F9));
    expect(theme.appBarTheme.elevation, 0);
    expect(theme.appBarTheme.scrolledUnderElevation, 0);
    expect(theme.appBarTheme.centerTitle, isTrue);

    final CardThemeData card = theme.cardTheme;
    expect(card.color, const Color(0xFF1E293B));
    expect(card.elevation, 0);
    expect(card.shadowColor, Colors.transparent);
    expect(card.surfaceTintColor, Colors.transparent);
    final RoundedRectangleBorder shape = card.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(26));
    expect(shape.side, const BorderSide(color: Color(0xFF334155), width: 2));

    expect(theme.dividerTheme.color, const Color(0xFF475569));
    expect(
      theme.radioTheme.fillColor!.resolve(<WidgetState>{WidgetState.selected}),
      const Color(0xFFA5B4FC),
    );
    expect(
      theme.radioTheme.fillColor!.resolve(<WidgetState>{}),
      const Color(0xFFA9B7C9),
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
        expect(selectedLabel?.fontWeight, FontWeight.w800);
        expect(unselectedLabel?.fontFamily, AppTheme.fontFamily);
        expect(unselectedLabel?.fontWeight, FontWeight.w600);
        if (theme.brightness == Brightness.dark) {
          expect(selectedLabel?.color, const Color(0xFFA5B4FC));
          expect(unselectedLabel?.color, const Color(0xFFA9B7C9));
        } else {
          expect(selectedLabel?.color, const Color(0xFF3730A3));
          expect(unselectedLabel?.color, const Color(0xFF475569));
        }
      }
    },
  );

  test(
    'buildTheme uses one unified neutral card fill in both brightnesses',
    () {
      expect(AppTheme.light, AppTheme.buildTheme(Brightness.light));
      expect(AppTheme.dark, AppTheme.buildTheme(Brightness.dark));
      for (final Brightness brightness in Brightness.values) {
        final ThemeData theme = AppTheme.buildTheme(brightness);
        final AppDesignColors colors = theme.extension<AppDesignColors>()!;
        expect(
          theme.cardTheme.color,
          colors.cardFill(index: 4, personIdValue: 'p1'),
        );
        expect(
          colors.cardFill(personIdValue: 'p1'),
          colors.cardFill(personIdValue: 'p2'),
        );
        expect(colors.cardFill(index: 0), colors.cardFill(index: 7));
        expect(theme.scaffoldBackgroundColor, colors.plainBackground);
        expect(theme.colorScheme.surface, colors.surface);
      }
    },
  );

  test('key text pairs meet WCAG AA contrast in both themes', () {
    for (final ThemeData theme in <ThemeData>[AppTheme.light, AppTheme.dark]) {
      final ColorScheme s = theme.colorScheme;
      final List<(String, Color, Color)> pairs = <(String, Color, Color)>[
        ('primary', s.primary, s.onPrimary),
        ('secondary', s.secondary, s.onSecondary),
        ('secondaryContainer', s.secondaryContainer, s.onSecondaryContainer),
        ('primaryContainer', s.primaryContainer, s.onPrimaryContainer),
        ('tertiary', s.tertiary, s.onTertiary),
        ('tertiaryContainer', s.tertiaryContainer, s.onTertiaryContainer),
        ('surface', s.surface, s.onSurface),
        ('surfaceVariant', s.surface, s.onSurfaceVariant),
        ('surfaceContainerLow', s.surfaceContainerLow, s.onSurface),
        ('surfaceContainerHighest', s.surfaceContainerHighest, s.onSurface),
        ('error', s.error, s.onError),
      ];
      for (final (String role, Color background, Color foreground) in pairs) {
        expect(
          _contrastRatio(background, foreground),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness.name} $role contrast',
        );
      }
      expect(theme.extension<AppDesignColors>(), isNotNull);
    }
  });
}
