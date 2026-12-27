import 'package:material_ui/material_ui.dart';

/// Brand palette derived from the owner's square icon: deep emerald, gold and
/// ivory. Values are tuned so the primary text pairs reach WCAG AA contrast in
/// both light and dark themes.
abstract final class AppColors {
  static const Color deepTeal = Color(0xFF014242);
  static const Color tealShadow = Color(0xFF002F30);
  static const Color emerald = Color(0xFF187A4D);
  static const Color mint = Color(0xFFA6E2B2);
  static const Color mintSoft = Color(0xFFD8F1DE);
  static const Color gold = Color(0xFFF2C230);
  static const Color goldSoft = Color(0xFFFFE08A);
  static const Color goldInk = Color(0xFF7A5A00);
  static const Color ivory = Color(0xFFFDF3DC);

  static const Color paper = Color(0xFFFBF7EE);
  static const Color paperLow = Color(0xFFF7F2E7);
  static const Color paperContainer = Color(0xFFF1EAD9);
  static const Color paperHigh = Color(0xFFEAE2CF);
  static const Color paperHighest = Color(0xFFE3DAC5);
  static const Color ink = Color(0xFF102625);
  static const Color dayOnSurfaceVariant = Color(0xFF4A5E59);
  static const Color dayOutline = Color(0xFF6F817C);
  static const Color dayOutlineVariant = Color(0xFFC9D4CE);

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
