import 'package:material_ui/material_ui.dart';

import 'app_design_tokens.dart';
import 'card_palette.dart';

/// Theme-aware design tokens exposed through the theme extension.
///
/// Features read `AppDesignColors.of(context)` so they never import the app
/// theme layer. The active [palette] decides normal card colors; semantic
/// cards, tree states, dialog/sheet chrome and navigation stay fixed per
/// brightness.
@immutable
class AppDesignColors extends ThemeExtension<AppDesignColors> {
  const AppDesignColors({
    required this.brightness,
    this.palette = CardColorPalette.auto,
  });

  final Brightness brightness;
  final CardColorPalette palette;

  static AppDesignColors light(CardColorPalette palette) =>
      AppDesignColors(brightness: Brightness.light, palette: palette);

  static AppDesignColors dark(CardColorPalette palette) =>
      AppDesignColors(brightness: Brightness.dark, palette: palette);

  static AppDesignColors of(BuildContext context) {
    return Theme.of(context).extension<AppDesignColors>() ??
        AppDesignColors.light(CardColorPalette.auto);
  }

  bool get isDark => brightness == Brightness.dark;

  Color get ink =>
      isDark ? AppDesignTokens.darkOnSurface : AppDesignTokens.lightOnSurface;
  Color get slate => isDark
      ? AppDesignTokens.darkOnSurfaceVariant
      : AppDesignTokens.lightOnSurfaceVariant;
  Color get muted =>
      isDark ? AppDesignTokens.darkMuted : AppDesignTokens.lightMuted;
  Color get surface =>
      isDark ? AppDesignTokens.darkSurface : AppDesignTokens.lightSurface;
  Color get topSurface =>
      isDark ? AppDesignTokens.darkTopSurface : AppDesignTokens.lightTopSurface;
  Color get fieldFill =>
      isDark ? AppDesignTokens.darkFieldFill : AppDesignTokens.lightFieldFill;
  Color get slateTint =>
      isDark ? AppDesignTokens.darkSlateTint : AppDesignTokens.lightSlateTint;
  Color get selectedTint => isDark
      ? AppDesignTokens.darkSelectedTint
      : AppDesignTokens.lightSelectedTint;
  Color get border =>
      isDark ? AppDesignTokens.darkBorder : AppDesignTokens.lightBorder;
  Color get borderStrong => isDark
      ? AppDesignTokens.darkBorderStrong
      : AppDesignTokens.lightBorderStrong;
  Color get cardBorder =>
      isDark ? AppDesignTokens.darkCardBorder : AppDesignTokens.lightCardBorder;
  Color get cardShadowStrong => isDark
      ? AppDesignTokens.darkCardShadowStrong
      : AppDesignTokens.lightCardShadowStrong;
  Color get cardShadowSoft => isDark
      ? AppDesignTokens.darkCardShadowSoft
      : AppDesignTokens.lightCardShadowSoft;
  Color get iconChipSurface => isDark
      ? AppDesignTokens.darkIconChipSurface
      : AppDesignTokens.lightIconChipSurface;
  Color get iconChipShadow => isDark
      ? AppDesignTokens.darkIconChipShadow
      : AppDesignTokens.lightIconChipShadow;
  Color get decoColor =>
      isDark ? AppDesignTokens.darkDecoColor : AppDesignTokens.lightDecoColor;
  Color get cloudColor =>
      isDark ? AppDesignTokens.darkCloudColor : AppDesignTokens.lightCloudColor;
  List<Color> get pageGradient => isDark
      ? AppDesignTokens.darkPageGradient
      : AppDesignTokens.lightPageGradient;
  Color get glowWarm =>
      isDark ? AppDesignTokens.darkGlowWarm : AppDesignTokens.lightGlowWarm;
  Color get glowCool =>
      isDark ? AppDesignTokens.darkGlowCool : AppDesignTokens.lightGlowCool;
  List<Color> get dialogGradient => isDark
      ? AppDesignTokens.darkDialogGradient
      : AppDesignTokens.lightDialogGradient;
  Color get dialogBorder => isDark
      ? AppDesignTokens.darkDialogBorder
      : AppDesignTokens.lightDialogBorder;

  // Semantic cards.
  Color get semanticNeutralFill => isDark
      ? AppDesignTokens.darkSemanticNeutralFill
      : AppDesignTokens.lightSemanticNeutralFill;
  Color get semanticNeutralBorder => isDark
      ? AppDesignTokens.darkSemanticNeutralBorder
      : AppDesignTokens.lightSemanticNeutralBorder;
  Color get semanticGreenFill => isDark
      ? AppDesignTokens.darkSemanticGreenFill
      : AppDesignTokens.lightSemanticGreenFill;
  Color get semanticGreenBorder => isDark
      ? AppDesignTokens.darkSemanticGreenBorder
      : AppDesignTokens.lightSemanticGreenBorder;
  Color get semanticRedFill => isDark
      ? AppDesignTokens.darkSemanticRedFill
      : AppDesignTokens.lightSemanticRedFill;
  Color get semanticRedBorder => isDark
      ? AppDesignTokens.darkSemanticRedBorder
      : AppDesignTokens.lightSemanticRedBorder;
  Color get semanticBlueFill => isDark
      ? AppDesignTokens.darkSemanticBlueFill
      : AppDesignTokens.lightSemanticBlueFill;
  Color get semanticBlueBorder => isDark
      ? AppDesignTokens.darkSemanticBlueBorder
      : AppDesignTokens.lightSemanticBlueBorder;
  Color get semanticAmberFill => isDark
      ? AppDesignTokens.darkSemanticAmberFill
      : AppDesignTokens.lightSemanticAmberFill;
  Color get semanticAmberBorder => isDark
      ? AppDesignTokens.darkSemanticAmberBorder
      : AppDesignTokens.lightSemanticAmberBorder;
  Color get semanticIndigoFill => isDark
      ? AppDesignTokens.darkSemanticIndigoFill
      : AppDesignTokens.lightSemanticIndigoFill;
  Color get semanticIndigoBorder => isDark
      ? AppDesignTokens.darkSemanticIndigoBorder
      : AppDesignTokens.lightSemanticIndigoBorder;
  Color get semanticMintFill => isDark
      ? AppDesignTokens.darkSemanticMintFill
      : AppDesignTokens.lightSemanticMintFill;
  Color get semanticMintBorder => isDark
      ? AppDesignTokens.darkSemanticMintBorder
      : AppDesignTokens.lightSemanticMintBorder;

  // Brand and secondary accents.
  Color get brandNavy =>
      isDark ? AppDesignTokens.darkBrandNavy : AppDesignTokens.lightBrandNavy;
  Color get brandNavyFill => AppDesignTokens.brandNavyFill;
  Color get translationGreen => isDark
      ? AppDesignTokens.darkTranslationGreen
      : AppDesignTokens.lightTranslationGreen;
  Color get readerActiveTint => isDark
      ? AppDesignTokens.darkReaderActiveTint
      : AppDesignTokens.lightReaderActiveTint;
  Color get expressionTint => isDark
      ? AppDesignTokens.darkExpressionTint
      : AppDesignTokens.lightExpressionTint;
  Color get expressionText => isDark
      ? AppDesignTokens.darkExpressionText
      : AppDesignTokens.lightExpressionText;
  Color get keyTermChip => isDark
      ? AppDesignTokens.darkKeyTermChip
      : AppDesignTokens.lightKeyTermChip;

  // Palette resolution.
  int resolvePaletteIndex({int index = 0, String? personIdValue}) {
    return CardPaletteResolver.resolveIndex(
      palette: palette,
      personIdValue: personIdValue,
      index: index,
    );
  }

  Color paletteFill(int index) => CardPaletteResolver.fill(index, brightness);
  Color paletteContent(int index) =>
      CardPaletteResolver.content(index, brightness);
  Color paletteAccent(int index) =>
      CardPaletteResolver.accent(index, brightness);

  Color cardFill({int index = 0, String? personIdValue}) => paletteFill(
    resolvePaletteIndex(index: index, personIdValue: personIdValue),
  );
  Color cardContent({int index = 0, String? personIdValue}) => paletteContent(
    resolvePaletteIndex(index: index, personIdValue: personIdValue),
  );
  Color cardAccent({int index = 0, String? personIdValue}) => paletteAccent(
    resolvePaletteIndex(index: index, personIdValue: personIdValue),
  );

  // Tree card tokens.
  Color get treeHighlightedFill => isDark
      ? AppDesignTokens.darkTreeHighlightedFill
      : AppDesignTokens.lightTreeHighlightedFill;
  Color get treeHighlightedBorder => isDark
      ? AppDesignTokens.darkTreeHighlightedBorder
      : AppDesignTokens.lightTreeHighlightedBorder;
  Color get treeCenterFill => isDark
      ? AppDesignTokens.darkTreeCenterFill
      : AppDesignTokens.lightTreeCenterFill;
  Color get treeCenterBorder => isDark
      ? AppDesignTokens.darkTreeCenterBorder
      : AppDesignTokens.lightTreeCenterBorder;
  Color get treeCenterLifespan => AppDesignTokens.treeCenterLifespan;
  Color get treeSamePersonFill => AppDesignTokens.treeSamePersonFill;
  Color get treeSamePersonText => AppDesignTokens.treeSamePersonText;
  BoxShadow get treeRegularShadow => BoxShadow(
    color: isDark
        ? AppDesignTokens.darkTreeRegularShadow
        : AppDesignTokens.lightTreeRegularShadow,
    offset: const Offset(0, 4),
    blurRadius: 12,
  );
  BoxShadow get treeHighlightedShadow => treeRegularShadow;
  BoxShadow get treeCenterShadow => BoxShadow(
    color: isDark
        ? AppDesignTokens.darkTreeCenterShadow
        : AppDesignTokens.lightTreeCenterShadow,
    offset: const Offset(0, 5),
    blurRadius: 14,
  );

  Color treeBranchCollapse({required bool isCenter}) {
    if (isDark) {
      return isCenter
          ? AppDesignTokens.darkBranchCenterCollapse
          : AppDesignTokens.darkBranchCollapse;
    }
    return isCenter
        ? AppDesignTokens.lightBranchCenterCollapse
        : AppDesignTokens.lightBranchCollapse;
  }

  Color treeBranchExpand({required bool isCenter}) {
    if (isDark) {
      return isCenter
          ? AppDesignTokens.darkBranchCenterExpand
          : AppDesignTokens.darkBranchExpand;
    }
    return isCenter
        ? AppDesignTokens.lightBranchCenterExpand
        : AppDesignTokens.lightBranchExpand;
  }

  Color treeBranchIndicatorBackground({required bool isCenter}) {
    if (isDark) {
      return AppDesignTokens.branchDarkIndicatorBackground;
    }
    return isCenter
        ? AppDesignTokens.branchCenterIndicatorBackground
        : AppDesignTokens.lightBranchExpand;
  }

  Color treeBranchIndicatorForeground({required bool isCenter}) {
    if (isDark || isCenter) {
      return AppDesignTokens.branchIndicatorForeground;
    }
    return AppDesignTokens.lightBranchIndicatorForeground;
  }

  // Tree edge tokens.
  Color get parentEdge =>
      isDark ? AppDesignTokens.darkParentEdge : AppDesignTokens.lightParentEdge;
  Color get unionEdge =>
      isDark ? AppDesignTokens.darkUnionEdge : AppDesignTokens.lightUnionEdge;
  Color get nonLineageEdge => isDark
      ? AppDesignTokens.darkNonLineageEdge
      : AppDesignTokens.lightNonLineageEdge;
  Color get highlightEdge => isDark
      ? AppDesignTokens.darkHighlightEdge
      : AppDesignTokens.lightHighlightEdge;

  // Navigation bar and toolbar tokens.
  Color get navPillStart => AppDesignTokens.navPillStart;
  Color get navPillEnd => AppDesignTokens.navPillEnd;
  Color get navPillBorder => AppDesignTokens.navPillBorder;
  Color get navPillShadow => AppDesignTokens.navPillShadow;
  Color get navSelectedLabel => isDark
      ? AppDesignTokens.darkNavSelectedLabel
      : AppDesignTokens.lightNavSelectedLabel;
  Color get navUnselected => isDark
      ? AppDesignTokens.darkNavUnselected
      : AppDesignTokens.lightNavUnselected;
  Color get toolbarActive => isDark
      ? AppDesignTokens.darkToolbarActive
      : AppDesignTokens.lightToolbarActive;
  Color get toolbarDisabled => isDark
      ? AppDesignTokens.darkToolbarDisabled
      : AppDesignTokens.lightToolbarDisabled;
  Color get dangerButtonBackground => AppDesignTokens.dangerButtonBackground;

  @override
  AppDesignColors copyWith({
    Brightness? brightness,
    CardColorPalette? palette,
  }) {
    return AppDesignColors(
      brightness: brightness ?? this.brightness,
      palette: palette ?? this.palette,
    );
  }

  @override
  AppDesignColors lerp(ThemeExtension<AppDesignColors>? other, double t) {
    if (other is! AppDesignColors) {
      return this;
    }
    if (t <= 0) {
      return this;
    }
    if (t >= 1) {
      return other;
    }
    return t < 0.5 ? this : other;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppDesignColors &&
          other.brightness == brightness &&
          other.palette == palette;

  @override
  int get hashCode => Object.hash(brightness, palette);
}

extension AppDesignColorsContext on BuildContext {
  AppDesignColors get appDesignColors => AppDesignColors.of(this);
}
