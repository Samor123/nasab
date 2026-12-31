import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/shared/design/app_design.dart';
import 'package:nasab/app/theme/app_theme.dart';

double _contrast(Color first, Color second) {
  final double a = first.computeLuminance();
  final double b = second.computeLuminance();
  final double hi = a > b ? a : b;
  final double lo = a > b ? b : a;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('CardColorPalette exposes auto followed by the ten palettes', () {
    expect(CardColorPalette.values, <CardColorPalette>[
      CardColorPalette.auto,
      CardColorPalette.green,
      CardColorPalette.purple,
      CardColorPalette.orange,
      CardColorPalette.pink,
      CardColorPalette.cyan,
      CardColorPalette.blue,
      CardColorPalette.indigo,
      CardColorPalette.amber,
      CardColorPalette.teal,
      CardColorPalette.lime,
    ]);
    expect(CardColorPalette.values.map((CardColorPalette p) => p.name), <String>[
      'auto',
      'green',
      'purple',
      'orange',
      'pink',
      'cyan',
      'blue',
      'indigo',
      'amber',
      'teal',
      'lime',
    ]);
  });

  test('FNV-1a 32-bit vectors stay stable for every required id', () {
    const Map<String, int> vectors = <String, int>{
      'p1': 4,
      'p2': 5,
      'p3': 6,
      'p4': 7,
      'p5': 8,
      'p10': 0,
      'person-1': 4,
      'nour': 3,
      'سارة': 3,
    };
    for (final MapEntry<String, int> entry in vectors.entries) {
      expect(
        CardPaletteResolver.indexForPerson(entry.key),
        entry.value,
        reason: entry.key,
      );
    }
    expect(CardPaletteResolver.fnv1a32(''), 0x811C9DC5);
    expect(CardPaletteResolver.indexForPerson(''), 0x811C9DC5 % 10);
  });

  test('auto resolves person ids deterministically regardless of order', () {
    const List<String> ids = <String>[
      'p1',
      'p2',
      'p3',
      'p4',
      'p5',
      'p10',
      'person-1',
      'nour',
      'سارة',
    ];
    final Map<String, int> forward = <String, int>{
      for (final String id in ids)
        id: CardPaletteResolver.resolveIndex(
          palette: CardColorPalette.auto,
          personIdValue: id,
        ),
    };
    final Map<String, int> reversed = <String, int>{
      for (final String id in ids.reversed)
        id: CardPaletteResolver.resolveIndex(
          palette: CardColorPalette.auto,
          personIdValue: id,
        ),
    };
    expect(reversed, forward);
    for (final String id in ids) {
      expect(
        CardPaletteResolver.resolveIndex(
          palette: CardColorPalette.auto,
          personIdValue: id,
        ),
        CardPaletteResolver.indexForPerson(id),
      );
    }
    expect(
      CardPaletteResolver.resolveIndex(
        palette: CardColorPalette.auto,
        personIdValue: 'p1',
        index: 9,
      ),
      CardPaletteResolver.indexForPerson('p1'),
    );
  });

  test('non-person cards use a local index or zero in auto', () {
    expect(
      CardPaletteResolver.resolveIndex(
        palette: CardColorPalette.auto,
        index: 3,
      ),
      3,
    );
    expect(
      CardPaletteResolver.resolveIndex(
        palette: CardColorPalette.auto,
        index: 13,
      ),
      3,
    );
    expect(
      CardPaletteResolver.resolveIndex(palette: CardColorPalette.auto),
      0,
    );
  });

  test('a chosen palette overrides every index and person id', () {
    for (final CardColorPalette palette in CardColorPalette.values) {
      if (palette == CardColorPalette.auto) {
        continue;
      }
      final int expected = palette.index - 1;
      for (final String? id in <String?>[null, 'p1', 'p2', 'سارة']) {
        for (final int index in <int>[0, 3, 9]) {
          expect(
            CardPaletteResolver.resolveIndex(
              palette: palette,
              personIdValue: id,
              index: index,
            ),
            expected,
          );
        }
      }
    }
  });

  test('ten palettes expose literal Vocas fills, accents and safe content', () {
    const List<CardPaletteSpec> expected = <CardPaletteSpec>[
      CardPaletteSpec(
        palette: CardColorPalette.green,
        lightFill: Color(0xFFDCFCE7),
        lightAccent: Color(0xFF16A34A),
        lightContent: Color(0xFF166534),
        darkFill: Color(0xFF0F2E22),
        darkAccent: Color(0xFF4ADE80),
        darkContent: Color(0xFF4ADE80),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.purple,
        lightFill: Color(0xFFEDE9FE),
        lightAccent: Color(0xFF7C3AED),
        lightContent: Color(0xFF5B21B6),
        darkFill: Color(0xFF251A45),
        darkAccent: Color(0xFFA78BFA),
        darkContent: Color(0xFFA78BFA),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.orange,
        lightFill: Color(0xFFFFEDD5),
        lightAccent: Color(0xFFEA580C),
        lightContent: Color(0xFF9A3412),
        darkFill: Color(0xFF3A2413),
        darkAccent: Color(0xFFFB923C),
        darkContent: Color(0xFFFB923C),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.pink,
        lightFill: Color(0xFFFCE7F3),
        lightAccent: Color(0xFFDB2777),
        lightContent: Color(0xFF9D174D),
        darkFill: Color(0xFF3A1529),
        darkAccent: Color(0xFFF472B6),
        darkContent: Color(0xFFF472B6),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.cyan,
        lightFill: Color(0xFFCFFAFE),
        lightAccent: Color(0xFF0891B2),
        lightContent: Color(0xFF155E75),
        darkFill: Color(0xFF0D2F36),
        darkAccent: Color(0xFF22D3EE),
        darkContent: Color(0xFF22D3EE),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.blue,
        lightFill: Color(0xFFE0F2FE),
        lightAccent: Color(0xFF0369A1),
        lightContent: Color(0xFF075985),
        darkFill: Color(0xFF10243D),
        darkAccent: Color(0xFF38BDF8),
        darkContent: Color(0xFF38BDF8),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.indigo,
        lightFill: Color(0xFFE0E7FF),
        lightAccent: Color(0xFF4F46E5),
        lightContent: Color(0xFF3730A3),
        darkFill: Color(0xFF1E1B4B),
        darkAccent: Color(0xFF818CF8),
        darkContent: Color(0xFFA5B4FC),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.amber,
        lightFill: Color(0xFFFEF3C7),
        lightAccent: Color(0xFFD97706),
        lightContent: Color(0xFF92400E),
        darkFill: Color(0xFF3A2C10),
        darkAccent: Color(0xFFFBBF24),
        darkContent: Color(0xFFFBBF24),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.teal,
        lightFill: Color(0xFFCCFBF1),
        lightAccent: Color(0xFF0D9488),
        lightContent: Color(0xFF115E59),
        darkFill: Color(0xFF0D2E2A),
        darkAccent: Color(0xFF2DD4BF),
        darkContent: Color(0xFF2DD4BF),
      ),
      CardPaletteSpec(
        palette: CardColorPalette.lime,
        lightFill: Color(0xFFECFCCB),
        lightAccent: Color(0xFF65A30D),
        lightContent: Color(0xFF3F6212),
        darkFill: Color(0xFF2A3412),
        darkAccent: Color(0xFFA3E635),
        darkContent: Color(0xFFA3E635),
      ),
    ];
    expect(CardPaletteResolver.specs, expected);
    for (final CardPaletteSpec spec in CardPaletteResolver.specs) {
      expect(spec.fill(Brightness.light), spec.lightFill);
      expect(spec.accent(Brightness.light), spec.lightAccent);
      expect(spec.content(Brightness.light), spec.lightContent);
      expect(spec.fill(Brightness.dark), spec.darkFill);
      expect(spec.accent(Brightness.dark), spec.darkAccent);
      expect(spec.content(Brightness.dark), spec.darkContent);
    }
  });

  test('chosen palettes and every auto palette meet contrast requirements', () {
    for (final Brightness brightness in Brightness.values) {
      final ThemeData theme = AppTheme.buildTheme(
        brightness,
        CardColorPalette.auto,
      );
      final AppDesignColors colors =
          theme.extension<AppDesignColors>() ??
          (brightness == Brightness.light
              ? AppDesignColors.light(CardColorPalette.auto)
              : AppDesignColors.dark(CardColorPalette.auto));
      for (int index = 0; index < 10; index++) {
        final Color fill = colors.paletteFill(index);
        final Color content = colors.paletteContent(index);
        expect(
          _contrast(content, fill),
          greaterThanOrEqualTo(4.5),
          reason: 'content $brightness $index',
        );
        expect(
          _contrast(colors.ink, fill),
          greaterThanOrEqualTo(4.5),
          reason: 'ink $brightness $index',
        );
        expect(
          _contrast(colors.slate, fill),
          greaterThanOrEqualTo(4.5),
          reason: 'slate $brightness $index',
        );
        expect(
          _contrast(content, colors.iconChipSurface),
          greaterThanOrEqualTo(3),
          reason: 'chip $brightness $index',
        );
      }
      for (final CardColorPalette choice in CardColorPalette.values) {
        final ThemeData chosen = AppTheme.buildTheme(brightness, choice);
        final AppDesignColors chosenColors =
            chosen.extension<AppDesignColors>()!;
        final int index = CardPaletteResolver.resolveIndex(
          palette: choice,
          personIdValue: 'p1',
        );
        final Color fill = chosenColors.cardFill(personIdValue: 'p1');
        final Color content = chosenColors.cardContent(personIdValue: 'p1');
        expect(fill, chosenColors.paletteFill(index));
        expect(_contrast(content, fill), greaterThanOrEqualTo(4.5));
        expect(_contrast(chosenColors.ink, fill), greaterThanOrEqualTo(4.5));
        expect(_contrast(chosenColors.slate, fill), greaterThanOrEqualTo(4.5));
      }
      for (int first = 0; first < 10; first++) {
        for (int second = first + 1; second < 10; second++) {
          expect(
            colors.paletteFill(first),
            isNot(colors.paletteFill(second)),
          );
        }
      }
    }
  });

  test('auto styles keep a person on the same palette across lists', () {
    final AppDesignColors colors = AppDesignColors.light(
      CardColorPalette.auto,
    );
    final List<String> forward = <String>['p1', 'p2', 'p3', 'p4', 'p5'];
    final Map<String, Color> before = <String, Color>{
      for (final String id in forward)
        id: colors.cardFill(personIdValue: id),
    };
    final Map<String, Color> after = <String, Color>{
      for (final String id in forward.reversed)
        id: colors.cardFill(personIdValue: id),
    };
    expect(after, before);
    expect(
      colors.cardFill(personIdValue: 'p1', index: 7),
      colors.cardFill(personIdValue: 'p1', index: 0),
    );
    expect(
      colors.cardFill(personIdValue: 'p1', index: 3),
      colors.cardFill(personIdValue: 'p1', index: 3),
    );
  });
}
