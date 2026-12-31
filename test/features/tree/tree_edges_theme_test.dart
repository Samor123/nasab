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
  test('tree edges use literal explicit colors and pass contrast after opacity', () {
    for (final Brightness brightness in Brightness.values) {
      final bool isDark = brightness == Brightness.dark;
      final ThemeData theme = AppTheme.buildTheme(brightness, CardColorPalette.auto);
      final AppDesignColors c = theme.extension<AppDesignColors>()!;
      expect(c.parentEdge, isDark ? const Color(0xFFA6E2B2) : const Color(0xFF014242));
      expect(c.unionEdge, isDark ? const Color(0xFFFFE08A) : const Color(0xFF4F3B00));
      expect(c.nonLineageEdge, isDark ? const Color(0xFFA9C3BC) : const Color(0xFF475569));
      expect(c.highlightEdge, isDark ? const Color(0xFFFDE68A) : const Color(0xFF3730A3));
      expect(c.nonLineageEdge, isNot(theme.colorScheme.outline));
      final List<Color> backgrounds = <Color>[
        ...c.pageGradient,
        ...List<Color>.generate(10, c.paletteFill),
      ];
      for (final Color background in backgrounds) {
        for (final (String name, Color color, double alpha) in <(String, Color, double)>[
          ('parent', c.parentEdge, 1),
          ('union', c.unionEdge, 1),
          ('ended union', c.unionEdge, 0.6),
          ('nonLineage', c.nonLineageEdge, 1),
          ('highlight', c.highlightEdge, 1),
        ]) {
          final Color effective = alpha == 1
              ? color
              : Color.alphaBlend(color.withValues(alpha: alpha), background);
          expect(
            _contrast(effective, background),
            greaterThanOrEqualTo(3),
            reason: '$brightness $name on $background',
          );
        }
      }
    }
    // The rejected F14 light union color fails after 0.6 opacity.
    expect(
      _contrast(
        Color.alphaBlend(const Color(0xFF7A5A00).withValues(alpha: 0.6), const Color(0xFFE0E7FF)),
        const Color(0xFFE0E7FF),
      ),
      lessThan(3),
    );
  });
}
