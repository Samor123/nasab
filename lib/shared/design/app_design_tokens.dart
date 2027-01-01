import 'package:material_ui/material_ui.dart';

/// Shared design tokens for Nasab (0036 + 0042 plain surface and tree card
/// palette).
///
/// This file is the single source for theme colors, surfaces, semantic cards,
/// tree card/edge tokens, radii and spacing constants. Feature widgets read
/// [AppDesignColors] from the theme extension instead of importing the app
/// layer. Normal cards use one unified ivory (light) or neutral (dark) fill;
/// there is no selectable card color palette (removed by 0042).
abstract final class AppDesignTokens {
  // Seed and radius scale.
  static const Color seedColor = Color(0xFF4F46E5);
  static const double radiusXs = 6;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusTile = 14;
  static const double radiusLg = 16;
  static const double radiusChip = 20;
  static const double radiusXl = 26;
  static const double radiusSheet = 28;
  static const double radiusPill = 999;
  static const double treeCardRadius = 14;
  static const double dialogMaxWidth = 420;
  static const double dialogPadding = 20;
  static const double choiceSelectedBorderWidth = 1.5;
  static const double choiceUnselectedBorderWidth = 1;
  static const Color dangerButtonBackground = Color(0xFF991B1B);

  // Light ColorScheme roles.
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF082F49);
  static const Color lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFF8FAFC);
  static const Color lightSurfaceContainer = Color(0xFFF1F5F9);
  static const Color lightSurfaceContainerHigh = Color(0xFFE2E8F0);
  static const Color lightSurfaceContainerHighest = Color(0xFFF1F5F9);
  static const Color lightOnSurfaceVariant = Color(0xFF475569);
  static const Color lightOutline = Color(0xFF64748B);
  static const Color lightOutlineVariant = Color(0xFFCBD5E1);
  static const Color lightPrimary = Color(0xFF4F46E5);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightSecondary = Color(0xFF06B6D4);
  static const Color lightOnSecondary = Color(0xFF082F49);
  static const Color lightSecondaryContainer = Color(0xFFFFE08A);
  static const Color lightOnSecondaryContainer = Color(0xFF102625);
  static const Color lightTertiary = Color(0xFF0E7490);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFEEF2FF);
  static const Color lightOnPrimaryContainer = Color(0xFF3730A3);
  static const Color lightTertiaryContainer = Color(0xFFCCFBF1);
  static const Color lightOnTertiaryContainer = Color(0xFF115E59);
  static const Color lightError = Color(0xFFB3261E);
  static const Color lightOnError = Color(0xFFFFFFFF);

  // Dark ColorScheme roles.
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkOnSurface = Color(0xFFF1F5F9);
  static const Color darkSurfaceContainerLowest = Color(0xFF0B1220);
  static const Color darkSurfaceContainerLow = Color(0xFF0B1220);
  static const Color darkSurfaceContainer = Color(0xFF111827);
  static const Color darkSurfaceContainerHigh = Color(0xFF1E293B);
  static const Color darkSurfaceContainerHighest = Color(0xFF1E293B);
  static const Color darkOnSurfaceVariant = Color(0xFFA9B7C9);
  static const Color darkOutline = Color(0xFF94A3B8);
  static const Color darkOutlineVariant = Color(0xFF475569);
  static const Color darkPrimary = Color(0xFFA5B4FC);
  static const Color darkOnPrimary = Color(0xFF0B1220);
  static const Color darkSecondary = Color(0xFF67E8F9);
  static const Color darkOnSecondary = Color(0xFF0B1220);
  static const Color darkSecondaryContainer = Color(0xFFFFE08A);
  static const Color darkOnSecondaryContainer = Color(0xFF102625);
  static const Color darkTertiary = Color(0xFF2DD4BF);
  static const Color darkOnTertiary = Color(0xFF0B1220);
  static const Color darkPrimaryContainer = Color(0xFF1E1B4B);
  static const Color darkOnPrimaryContainer = Color(0xFFE0E7FF);
  static const Color darkTertiaryContainer = Color(0xFF0D2E2A);
  static const Color darkOnTertiaryContainer = Color(0xFF5EEAD4);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);

  // Shared surface and chrome tokens (updated by 0042 to plain surfaces).
  static const Color lightPlainBackground = Color(0xFFEFEAE0);
  static const Color darkPlainBackground = Color(0xFF0B1220);
  static const Color lightTopSurface = lightPlainBackground;
  static const Color darkTopSurface = darkPlainBackground;
  static const Color lightCardFill = Color(0xFFFFFCF5);
  static const Color darkCardFill = Color(0xFF1E293B);
  static const Color lightCardBorder = Color(0xFFFFFFFF);
  static const Color darkCardBorder = Color(0xFF334155);
  static const Color lightFieldFill = Color(0xFFF8FAFC);
  static const Color darkFieldFill = Color(0xFF0B1220);
  static const Color lightSlateTint = Color(0xFFF1F5F9);
  static const Color darkSlateTint = Color(0xFF1E293B);
  static const Color lightSelectedTint = Color(0xFFEEF2FF);
  static const Color darkSelectedTint = Color(0xFF1E1B4B);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color darkBorder = Color(0xFF334155);
  static const Color lightBorderStrong = Color(0xFFCBD5E1);
  static const Color darkBorderStrong = Color(0xFF475569);
  static const Color lightCardShadowStrong = Color(0x21325E91);
  static const Color darkCardShadowStrong = Color(0x66000000);
  static const Color lightCardShadowSoft = Color(0x1722577C);
  static const Color darkCardShadowSoft = Color(0x40000000);
  static const Color lightIconChipSurface = Color(0xFFFFFFFF);
  static const Color darkIconChipSurface = Color(0xFF1E293B);
  static const Color lightIconChipShadow = Color(0x1A1B405C);
  static const Color darkIconChipShadow = Color(0x66000000);
  static const Color lightMuted = Color(0xFF64748B);
  static const Color darkMuted = Color(0xFF8B9AB0);

  // Dialog shell.
  static const List<Color> lightDialogGradient = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFF1F5F9),
  ];
  static const List<Color> darkDialogGradient = <Color>[
    Color(0xFF1B2436),
    Color(0xFF0F172A),
  ];
  static const Color lightDialogBorder = Color(0xFF475569);
  static const Color darkDialogBorder = Color(0xFFA5B4FC);
  static const Color lightDialogShadowStrong = Color(0x261B405C);
  static const Color lightDialogShadowSoft = Color(0x0F1B405C);

  // Semantic content cards (do not follow any palette; fixed semantics).
  static const Color lightSemanticNeutralFill = Color(0xB3FFFFFF);
  static const Color lightSemanticNeutralBorder = Color(0xFF475569);
  static const Color darkSemanticNeutralFill = Color(0xFF1E293B);
  static const Color darkSemanticNeutralBorder = Color(0xFF94A3B8);
  static const Color lightSemanticGreenFill = Color(0xFFECFDF5);
  static const Color lightSemanticGreenBorder = Color(0xFF047857);
  static const Color darkSemanticGreenFill = Color(0xFF0F2A21);
  static const Color darkSemanticGreenBorder = Color(0xFF2E7D57);
  static const Color lightSemanticRedFill = Color(0xFFFEF2F2);
  static const Color lightSemanticRedBorder = Color(0xFFB91C1C);
  static const Color darkSemanticRedFill = Color(0xFF2C1416);
  static const Color darkSemanticRedBorder = Color(0xFFF87171);
  static const Color lightSemanticBlueFill = Color(0xFFEFF6FF);
  static const Color lightSemanticBlueBorder = Color(0xFF1D4ED8);
  static const Color darkSemanticBlueFill = Color(0xFF101F36);
  static const Color darkSemanticBlueBorder = Color(0xFF60A5FA);
  static const Color lightSemanticAmberFill = Color(0xFFFFFBEB);
  static const Color lightSemanticAmberBorder = Color(0xFFB45309);
  static const Color darkSemanticAmberFill = Color(0xFF2A2111);
  static const Color darkSemanticAmberBorder = Color(0xFFF59E0B);
  static const Color lightSemanticIndigoFill = Color(0x124F46E5);
  static const Color lightSemanticIndigoBorder = Color(0xFF4338CA);
  static const Color darkSemanticIndigoFill = Color(0xFF1C1B3A);
  static const Color darkSemanticIndigoBorder = Color(0xFF818CF8);
  static const Color lightSemanticMintFill = Color(0xFFF0FDF4);
  static const Color lightSemanticMintBorder = Color(0xFF15803D);
  static const Color darkSemanticMintFill = Color(0xFF0F2A21);
  static const Color darkSemanticMintBorder = Color(0xFF2E7D57);

  // Brand and secondary accents.
  static const Color lightBrandNavy = Color(0xFF1E3A8A);
  static const Color darkBrandNavy = Color(0xFF93C5FD);
  static const Color brandNavyFill = Color(0xFF1E3A8A);
  static const Color lightTranslationGreen = Color(0xFF166534);
  static const Color darkTranslationGreen = Color(0xFF86EFAC);
  static const Color lightReaderActiveTint = Color(0xFFBBDEFB);
  static const Color darkReaderActiveTint = Color(0xFF1E3A5F);
  static const Color lightExpressionTint = Color(0xFFFCE7F3);
  static const Color darkExpressionTint = Color(0xFF3A1529);
  static const Color lightExpressionText = Color(0xFF9D174D);
  static const Color darkExpressionText = Color(0xFFF9A8D4);
  static const Color lightKeyTermChip = Color(0x144F46E5);
  static const Color darkKeyTermChip = Color(0xFF262A5C);

  // Tree card tokens (0042 literal table).
  static const Color lightTreeCardFill = Color(0xFFFFFCF5);
  static const Color darkTreeCardFill = Color(0xFF1E293B);
  static const Color lightTreeCardBorder = Color(0xFF7C7260);
  static const Color darkTreeCardBorder = Color(0xFF64748B);
  static const Color lightTreeCardYears = Color(0xFF5B6472);
  static const Color darkTreeCardYears = Color(0xFF94A3B8);
  static const Color lightTreeCenterFill = Color(0xFF1E3A8A);
  static const Color darkTreeCenterFill = Color(0xFF1E3A8A);
  static const Color lightTreeCenterBorder = Color(0xFFB5840A);
  static const Color darkTreeCenterBorder = Color(0xFFF2C230);
  static const Color lightTreeCenterLifespan = Color(0xFFD8ECF5);
  static const Color darkTreeCenterLifespan = Color(0xFFD8ECF5);
  static const Color lightTreeSpouseFill = Color(0xFFF7E7B4);
  static const Color darkTreeSpouseFill = Color(0xFF3B3118);
  static const Color lightTreeSpouseBorder = Color(0xFF8A6A12);
  static const Color darkTreeSpouseBorder = Color(0xFFF2C230);
  static const Color lightTreeSpouseYears = Color(0xFF5B6472);
  static const Color darkTreeSpouseYears = Color(0xFFE7D9A8);
  static const Color lightTreeDeceasedFill = Color(0xFFE4E1DA);
  static const Color darkTreeDeceasedFill = Color(0xFF2A2F36);
  static const Color lightTreeDeceasedBorder = Color(0xFF7C7260);
  static const Color darkTreeDeceasedBorder = Color(0xFF94A3B8);
  static const Color lightTreeDeceasedYears = Color(0xFF4B5563);
  static const Color darkTreeDeceasedYears = Color(0xFFCBD5E1);
  static const Color lightTreeHighlightRing = Color(0xFF3730A3);
  static const Color darkTreeHighlightRing = Color(0xFFFDE68A);
  static const Color lightTreeSearchRing = Color(0xFF0F766E);
  static const Color darkTreeSearchRing = Color(0xFF5EEAD4);
  static const Color lightTreeRepeatBadgeFill = Color(0xFF082F49);
  static const Color darkTreeRepeatBadgeFill = Color(0xFFF1F5F9);
  static const Color lightTreeRepeatBadgeForeground = Color(0xFFFFFFFF);
  static const Color darkTreeRepeatBadgeForeground = Color(0xFF0B1220);
  static const Color lightTreeRepeatBadgeOutline = Color(0xFFFFFCF5);
  static const Color darkTreeRepeatBadgeOutline = Color(0xFF0B1220);
  static const Color lightTreeCenterShadow = Color(0x260B2A3A);
  static const Color darkTreeCenterShadow = Color(0x66000000);
  static const Color lightTreeRegularShadow = Color(0x140B2A3A);
  static const Color darkTreeRegularShadow = Color(0x40000000);

  // Branch icon literals (from decision 0034/0036, kept by 0042).
  static const Color lightBranchCollapse = Color(0xFF0B5E73);
  static const Color lightBranchExpand = Color(0xFF7A5200);
  static const Color lightBranchCenterCollapse = Color(0xFFA6E2B2);
  static const Color lightBranchCenterExpand = Color(0xFFFFE08A);
  static const Color lightBranchIndicatorForeground = Color(0xFFFFE08A);
  static const Color darkBranchCollapse = Color(0xFFF2C230);
  static const Color darkBranchExpand = Color(0xFFFFE08A);
  static const Color darkBranchCenterCollapse = Color(0xFFA6E2B2);
  static const Color darkBranchCenterExpand = Color(0xFFFFFFFF);
  static const Color branchCenterIndicatorBackground = Color(0xFFFFE08A);
  static const Color branchDarkIndicatorBackground = Color(0xFFF2C230);
  static const Color branchIndicatorForeground = Color(0xFF102625);

  // Tree edge literals (from 0036, kept by 0042).
  static const Color lightParentEdge = Color(0xFF014242);
  static const Color darkParentEdge = Color(0xFFA6E2B2);
  static const Color lightUnionEdge = Color(0xFF4F3B00);
  static const Color darkUnionEdge = Color(0xFFFFE08A);
  static const Color lightNonLineageEdge = Color(0xFF475569);
  static const Color darkNonLineageEdge = Color(0xFFA9C3BC);
  static const Color lightHighlightEdge = Color(0xFF3730A3);
  static const Color darkHighlightEdge = Color(0xFFFDE68A);

  // Navigation bar and tree toolbar.
  static const Color navPillStart = Color(0xFF4F46E5);
  static const Color navPillEnd = Color(0xFF0E7490);
  static const Color navPillBorder = Color(0xFFFFFFFF);
  static const Color navPillShadow = Color(0x404F46E5);
  static const Color lightNavSelectedLabel = Color(0xFF3730A3);
  static const Color darkNavSelectedLabel = Color(0xFFA5B4FC);
  static const Color lightNavUnselected = Color(0xFF475569);
  static const Color darkNavUnselected = Color(0xFFA9B7C9);
  static const Color lightToolbarActive = Color(0xFF082F49);
  static const Color darkToolbarActive = Color(0xFFF1F5F9);
  static const Color lightToolbarDisabled = Color(0xFF475569);
  static const Color darkToolbarDisabled = Color(0xFFA9B7C9);
}
