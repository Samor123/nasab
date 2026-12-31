import 'package:material_ui/material_ui.dart';

import 'app_design_tokens.dart';

/// Theme-aware design tokens exposed through the theme extension.
///
/// Features read `AppDesignColors.of(context)` so they never import the app
/// theme layer. Normal cards use one unified neutral fill (0042 removed the
/// selectable ten-color palette); semantic and tree-state tokens stay fixed per
/// brightness.
@immutable
class AppDesignColors extends ThemeExtension<AppDesignColors> {
  const AppDesignColors({required this.brightness});

  final Brightness brightness;

  static AppDesignColors light() =>
      const AppDesignColors(brightness: Brightness.light);
  static AppDesignColors dark() =>
      const AppDesignColors(brightness: Brightness.dark);

  static AppDesignColors of(BuildContext context) {
    return Theme.of(context).extension<AppDesignColors>() ??
        const AppDesignColors(brightness: Brightness.light);
  }

  bool get isDark => brightness == Brightness.dark;

  Color get ink =>
      isDark ? AppDesignTokens.darkOnSurface : AppDesignTokens.lightOnSurface;
  Color get slate => isDark
      ? AppDesignTokens.darkOnSurfaceVariant
      : AppDesignTokens.lightOnSurfaceVariant;
  Color get muted =>
      isDark ? AppDesignTokens.darkMuted : AppDesignTokens.lightMuted;
  Color get plainBackground => isDark
      ? AppDesignTokens.darkPlainBackground
      : AppDesignTokens.lightPlainBackground;
  Color get surface =>
      isDark ? AppDesignTokens.darkSurface : AppDesignTokens.lightSurface;
  Color get topSurface => plainBackground;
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

  // Unified normal cards (compatibility helpers ignore palette index/person).
  Color cardFill({int index = 0, String? personIdValue}) =>
      isDark ? AppDesignTokens.darkCardFill : AppDesignTokens.lightCardFill;
  Color cardContent({int index = 0, String? personIdValue}) => ink;
  Color cardAccent({int index = 0, String? personIdValue}) => brandNavy;

  // Tree card tokens (0042).
  Color get treeCardFill => isDark
      ? AppDesignTokens.darkTreeCardFill
      : AppDesignTokens.lightTreeCardFill;
  Color get treeCardBorder => isDark
      ? AppDesignTokens.darkTreeCardBorder
      : AppDesignTokens.lightTreeCardBorder;
  Color get treeCardYears => isDark
      ? AppDesignTokens.darkTreeCardYears
      : AppDesignTokens.lightTreeCardYears;
  Color get treeCenterFill => isDark
      ? AppDesignTokens.darkTreeCenterFill
      : AppDesignTokens.lightTreeCenterFill;
  Color get treeCenterBorder => isDark
      ? AppDesignTokens.darkTreeCenterBorder
      : AppDesignTokens.lightTreeCenterBorder;
  Color get treeCenterLifespan => isDark
      ? AppDesignTokens.darkTreeCenterLifespan
      : AppDesignTokens.lightTreeCenterLifespan;
  Color get treeSpouseFill => isDark
      ? AppDesignTokens.darkTreeSpouseFill
      : AppDesignTokens.lightTreeSpouseFill;
  Color get treeSpouseBorder => isDark
      ? AppDesignTokens.darkTreeSpouseBorder
      : AppDesignTokens.lightTreeSpouseBorder;
  Color get treeSpouseYears => isDark
      ? AppDesignTokens.darkTreeSpouseYears
      : AppDesignTokens.lightTreeSpouseYears;
  Color get treeDeceasedFill => isDark
      ? AppDesignTokens.darkTreeDeceasedFill
      : AppDesignTokens.lightTreeDeceasedFill;
  Color get treeDeceasedBorder => isDark
      ? AppDesignTokens.darkTreeDeceasedBorder
      : AppDesignTokens.lightTreeDeceasedBorder;
  Color get treeDeceasedYears => isDark
      ? AppDesignTokens.darkTreeDeceasedYears
      : AppDesignTokens.lightTreeDeceasedYears;
  Color get treeHighlightRing => isDark
      ? AppDesignTokens.darkTreeHighlightRing
      : AppDesignTokens.lightTreeHighlightRing;
  Color get treeSearchRing => isDark
      ? AppDesignTokens.darkTreeSearchRing
      : AppDesignTokens.lightTreeSearchRing;
  Color get treeRepeatBadgeFill => isDark
      ? AppDesignTokens.darkTreeRepeatBadgeFill
      : AppDesignTokens.lightTreeRepeatBadgeFill;
  Color get treeRepeatBadgeForeground => isDark
      ? AppDesignTokens.darkTreeRepeatBadgeForeground
      : AppDesignTokens.lightTreeRepeatBadgeForeground;
  Color get treeRepeatBadgeOutline => isDark
      ? AppDesignTokens.darkTreeRepeatBadgeOutline
      : AppDesignTokens.lightTreeRepeatBadgeOutline;

  // Compatibility aliases for older callers; semantic values follow 0042.
  Color get treeSamePersonFill => treeRepeatBadgeFill;
  Color get treeSamePersonText => treeRepeatBadgeForeground;
  Color get treeHighlightedFill => treeCardFill;
  Color get treeHighlightedBorder => treeHighlightRing;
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
  AppDesignColors copyWith({Brightness? brightness}) {
    return AppDesignColors(brightness: brightness ?? this.brightness);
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
      other is AppDesignColors && other.brightness == brightness;

  @override
  int get hashCode => brightness.hashCode;
}

extension AppDesignColorsContext on BuildContext {
  AppDesignColors get appDesignColors => AppDesignColors.of(this);
}
