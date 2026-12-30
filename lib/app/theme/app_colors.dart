import 'package:material_ui/material_ui.dart';

/// Brand and theme palette for Nasab.
///
/// The light theme uses the luxury sky palette (`day*` constants) while the
/// dark theme keeps its night teal/gold values unchanged. Shared brand colors
/// stay available for the dark theme and brand emblem.
abstract final class AppColors {
  // Shared brand colors used by the dark theme and brand emblem.
  static const Color deepTeal = Color(0xFF014242);
  static const Color tealShadow = Color(0xFF002F30);
  static const Color emerald = Color(0xFF187A4D);
  static const Color mint = Color(0xFFA6E2B2);
  static const Color mintSoft = Color(0xFFD8F1DE);
  static const Color gold = Color(0xFFF2C230);
  static const Color goldSoft = Color(0xFFFFE08A);
  static const Color goldInk = Color(0xFF7A5A00);
  static const Color ivory = Color(0xFFFDF3DC);
  static const Color ink = Color(0xFF102625);

  // Legacy paper roles kept for compatibility; not used by the day theme.
  static const Color paper = Color(0xFFFBF7EE);
  static const Color paperLow = Color(0xFFF7F2E7);
  static const Color paperContainer = Color(0xFFF1EAD9);
  static const Color paperHigh = Color(0xFFEAE2CF);
  static const Color paperHighest = Color(0xFFE3DAC5);

  // Day (light) palette — F14 luxury sky theme.
  static const Color daySky = Color(0xFFA6D2EE);
  static const Color dayOnSurface = Color(0xFF102625);
  static const Color dayOnSurfaceVariant = Color(0xFF3A4F4B);
  static const Color daySurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color daySurfaceContainerLow = Color(0xFFE8F4FB);
  static const Color daySurfaceContainer = Color(0xFFDDF0FA);
  static const Color daySurfaceContainerHigh = Color(0xFFD2EAF6);
  static const Color daySurfaceContainerHighest = Color(0xFFC7E4F2);
  static const Color dayPrimary = Color(0xFF014242);
  static const Color dayOnPrimary = Color(0xFFFFFFFF);
  static const Color dayPrimaryContainer = Color(0xFFCDEAF3);
  static const Color dayOnPrimaryContainer = Color(0xFF073C4A);
  static const Color daySecondary = Color(0xFF7A5A00);
  static const Color dayOnSecondary = Color(0xFFFFFFFF);
  static const Color daySecondaryContainer = Color(0xFFFFE08A);
  static const Color dayOnSecondaryContainer = Color(0xFF102625);
  static const Color dayTertiary = Color(0xFF0B5E73);
  static const Color dayOnTertiary = Color(0xFFFFFFFF);
  static const Color dayTertiaryContainer = Color(0xFFD5EEF2);
  static const Color dayOnTertiaryContainer = Color(0xFF0B4C5C);
  static const Color dayOutline = Color(0xFF456B7E);
  static const Color dayOutlineVariant = Color(0xFF5E8AA3);
  static const Color dayError = Color(0xFFB3261E);
  static const Color dayOnError = Color(0xFFFFFFFF);
  static const Color dayErrorContainer = Color(0xFFF9DEDC);
  static const Color dayOnErrorContainer = Color(0xFF410E0B);
  static const Color dayInverseSurface = Color(0xFF0B4C5C);
  static const Color dayOnInverseSurface = Color(0xFFF4FBFF);
  static const Color dayInversePrimary = Color(0xFFFFE08A);

  // Day bottom navigation and tree toolbar.
  static const Color dayNavBackground = Color(0xFFEAF5FC);
  static const Color dayNavIndicator = Color(0xFF014242);
  static const Color dayNavSelectedLabel = Color(0xFF0B4C5C);
  static const Color dayNavSelectedIcon = Color(0xFFFFE08A);
  static const Color dayToolbarTop = Color(0xFFF7FCFF);
  static const Color dayToolbarBottom = Color(0xFFDDEFFA);
  static const Color dayToolbarShadow = Color(0x1F0B2A3A);
  static const Color dayToolbarActive = Color(0xFF014242);
  static const Color dayToolbarDisabled = Color(0xFF58717F);

  // Day cards: clean very light grey surface, light shadow and center accent.
  static const Color dayCard = Color(0xFFF7F8FA);
  static const Color dayCardShadow = Color(0x140B2A3A);
  static const Color dayHighlighted = Color(0xFFD5EEF2);
  static const Color dayCenter = Color(0xFF0B4C5C);
  static const Color dayCenterBorder = Color(0xFFD4A83C);
  static const Color dayCenterShadow = Color(0x260B2A3A);
  static const Color dayCenterLifespan = Color(0xFFD8ECF5);

  // Branch icon colors (table in decision 0034 §3).
  static const Color branchLightCollapse = Color(0xFF0B5E73);
  static const Color branchLightExpand = Color(0xFF7A5200);
  static const Color branchLightIndicatorBackground = Color(0xFF7A5200);
  static const Color branchLightIndicatorForeground = Color(0xFFFFE08A);
  static const Color branchLightCenterCollapse = Color(0xFFA6E2B2);
  static const Color branchLightCenterExpand = Color(0xFFFFE08A);
  static const Color branchLightCenterIndicatorBackground = Color(0xFFFFE08A);
  static const Color branchLightCenterIndicatorForeground = Color(0xFF102625);
  static const Color branchDarkCollapse = Color(0xFFF2C230);
  static const Color branchDarkExpand = Color(0xFFFFE08A);
  static const Color branchDarkIndicatorBackground = Color(0xFFF2C230);
  static const Color branchDarkIndicatorForeground = Color(0xFF102625);
  static const Color branchDarkCenterCollapse = Color(0xFFA6E2B2);
  static const Color branchDarkCenterExpand = Color(0xFFFFFFFF);
  static const Color branchDarkCenterIndicatorBackground = Color(0xFFF2C230);
  static const Color branchDarkCenterIndicatorForeground = Color(0xFF102625);

  // Night (dark) palette — values stay literally unchanged.
  static const Color night = Color(0xFF071A1A);
  static const Color nightLowest = Color(0xFF041111);
  static const Color nightLow = Color(0xFF0B2221);
  static const Color nightContainer = Color(0xFF102A29);
  static const Color nightHigh = Color(0xFF153331);
  static const Color nightHighest = Color(0xFF1B3D3A);
  static const Color nightOnSurface = Color(0xFFEAF4EF);
  static const Color nightOnSurfaceVariant = Color(0xFFA9C3BC);
  static const Color nightOutline = Color(0xFF8CA7A1);
  static const Color nightOutlineVariant = Color(0xFF365350);
}
