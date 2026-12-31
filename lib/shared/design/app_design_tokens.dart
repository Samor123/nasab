import 'package:material_ui/material_ui.dart';

/// Literal Vocas-derived design tokens for Nasab (decision 0036).
///
/// This file is the single source for theme colors, surfaces, semantic cards,
/// tree card/edge tokens, radii and spacing constants. Feature widgets read
/// [AppDesignColors] from the theme extension instead of importing the app
/// layer.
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

  // Shared surface and chrome tokens.
  static const Color lightTopSurface = Color(0xFFEEFAFF);
  static const Color darkTopSurface = Color(0xFF0B1220);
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
  static const Color lightCardBorder = Color(0xFFFFFFFF);
  static const Color darkCardBorder = Color(0xFF334155);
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

  // Background gradient, glows, clouds and decoration circle.
  static const List<Color> lightPageGradient = <Color>[
    Color(0xFFEEFAFF),
    Color(0xFFFFFAF0),
    Color(0xFFFFF0F5),
  ];
  static const List<Color> darkPageGradient = <Color>[
    Color(0xFF070B14),
    Color(0xFF0B1220),
    Color(0xFF111827),
  ];
  static const Color lightGlowWarm = Color(0x6BFFDD5C);
  static const Color darkGlowWarm = Color(0x2EFFDD5C);
  static const Color lightGlowCool = Color(0x5963E1D6);
  static const Color darkGlowCool = Color(0x2463E1D6);
  static const Color lightCloudColor = Color(0xA8FFFFFF);
  static const Color darkCloudColor = Color(0x0DFFFFFF);
  static const Color lightDecoColor = Color(0x73FFFFFF);
  static const Color darkDecoColor = Color(0x14FFFFFF);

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

  // Semantic content cards (do not follow the chosen card palette).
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

  // Tree card state literals.
  static const Color lightTreeHighlightedFill = Color(0xFFCBD5E1);
  static const Color lightTreeHighlightedBorder = Color(0xFF4F46E5);
  static const Color darkTreeHighlightedFill = Color(0xFF334155);
  static const Color darkTreeHighlightedBorder = Color(0xFFA5B4FC);
  static const Color lightTreeCenterFill = Color(0xFF1E3A8A);
  static const Color lightTreeCenterBorder = Color(0xFFB5840A);
  static const Color darkTreeCenterFill = Color(0xFF4F46E5);
  static const Color darkTreeCenterBorder = Color(0xFFFDE68A);
  static const Color treeCenterLifespan = Color(0xFFD8ECF5);
  static const Color treeSamePersonFill = Color(0xFFFFE08A);
  static const Color treeSamePersonText = Color(0xFF102625);
  static const Color lightTreeRegularShadow = Color(0x1A325E91);
  static const Color darkTreeRegularShadow = Color(0x40000000);
  static const Color lightTreeCenterShadow = Color(0x26325E91);
  static const Color darkTreeCenterShadow = Color(0x66000000);

  // Branch icon literals (from decision 0034, validated in 0036).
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

  // Tree edge literals.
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
