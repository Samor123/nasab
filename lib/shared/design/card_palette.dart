import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Card palette choices exposed in settings.
///
/// [auto] varies normal cards deterministically by person identity (FNV-1a)
/// or by the local explicit index for non-person cards. Every other value
/// applies one uniform card color to all normal cards.
enum CardColorPalette {
  auto,
  green,
  purple,
  orange,
  pink,
  cyan,
  blue,
  indigo,
  amber,
  teal,
  lime,
}

/// Literal light and dark colors of one selectable palette.
@immutable
class CardPaletteSpec {
  const CardPaletteSpec({
    required this.palette,
    required this.lightFill,
    required this.lightAccent,
    required this.lightContent,
    required this.darkFill,
    required this.darkAccent,
    required this.darkContent,
  });

  final CardColorPalette palette;
  final Color lightFill;
  final Color lightAccent;
  final Color lightContent;
  final Color darkFill;
  final Color darkAccent;
  final Color darkContent;

  Color fill(Brightness brightness) =>
      brightness == Brightness.dark ? darkFill : lightFill;

  Color accent(Brightness brightness) =>
      brightness == Brightness.dark ? darkAccent : lightAccent;

  Color content(Brightness brightness) =>
      brightness == Brightness.dark ? darkContent : lightContent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardPaletteSpec &&
          other.palette == palette &&
          other.lightFill == lightFill &&
          other.lightAccent == lightAccent &&
          other.lightContent == lightContent &&
          other.darkFill == darkFill &&
          other.darkAccent == darkAccent &&
          other.darkContent == darkContent;

  @override
  int get hashCode => Object.hash(
    palette,
    lightFill,
    lightAccent,
    lightContent,
    darkFill,
    darkAccent,
    darkContent,
  );
}

/// Pure palette selection, literal palette table and deterministic FNV-1a.
abstract final class CardPaletteResolver {
  static const int paletteCount = 10;

  static const List<CardPaletteSpec> specs = <CardPaletteSpec>[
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

  /// FNV-1a 32-bit hash over the UTF-8 bytes of [value].
  static int fnv1a32(String value) {
    int hash = 0x811C9DC5;
    for (final int byte in utf8.encode(value)) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// Deterministic auto palette index 0..9 for one person id value.
  static int indexForPerson(String personIdValue) =>
      fnv1a32(personIdValue) % paletteCount;

  /// Resolves the active palette index: chosen palettes override everything,
  /// otherwise a person id uses FNV-1a and non-person cards use [index].
  static int resolveIndex({
    required CardColorPalette palette,
    String? personIdValue,
    int index = 0,
  }) {
    if (palette != CardColorPalette.auto) {
      return palette.index - 1;
    }
    if (personIdValue != null) {
      return indexForPerson(personIdValue);
    }
    return index % paletteCount;
  }

  static CardPaletteSpec specAt(int index) => specs[index % paletteCount];

  static Color fill(int index, Brightness brightness) =>
      specAt(index).fill(brightness);

  static Color accent(int index, Brightness brightness) =>
      specAt(index).accent(brightness);

  static Color content(int index, Brightness brightness) =>
      specAt(index).content(brightness);
}
