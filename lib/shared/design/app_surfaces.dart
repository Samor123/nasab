import 'package:material_ui/material_ui.dart';

import 'app_background.dart';
import 'app_design_colors.dart';
import 'app_design_tokens.dart';

/// Standard Vocas-style normal card shell.
///
/// In [CardColorPalette.auto] a [personIdValue] selects the fill by FNV-1a,
/// otherwise [index] is used; a chosen palette overrides both. Semantic and
/// tree-state cards pass explicit [tint]/[side]/[shadows] overrides instead.
BoxDecoration appCardDecoration(
  Color tint, {
  required AppDesignColors colors,
  BorderRadius? radius,
}) {
  return BoxDecoration(
    color: tint,
    borderRadius: radius ?? BorderRadius.circular(AppDesignTokens.radiusXl),
    border: Border.all(color: colors.cardBorder, width: 2),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: colors.cardShadowStrong,
        offset: const Offset(0, 18),
        blurRadius: 45,
      ),
      BoxShadow(
        color: colors.cardShadowSoft,
        offset: const Offset(0, 5),
        blurRadius: 0,
      ),
    ],
  );
}

/// Dialog shell with the Vocas gradient, border, radius and dual shadows.
BoxDecoration appDialogShellDecoration(AppDesignColors colors) {
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors.dialogGradient,
    ),
    borderRadius: const BorderRadius.all(
      Radius.circular(AppDesignTokens.radiusXl),
    ),
    border: Border.fromBorderSide(
      BorderSide(color: colors.dialogBorder, width: 2),
    ),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: colors.isDark
            ? colors.cardShadowStrong
            : AppDesignTokens.lightDialogShadowStrong,
        offset: const Offset(0, 8),
        blurRadius: 24,
      ),
      BoxShadow(
        color: colors.isDark
            ? colors.cardShadowSoft
            : AppDesignTokens.lightDialogShadowSoft,
        offset: const Offset(0, 1),
        blurRadius: 3,
      ),
    ],
  );
}

/// Page shell that paints the shared background once behind a transparent
/// [Scaffold]. Pass `paintBackground: false` for tabs inside [AppShell].
class AppPageShell extends StatelessWidget {
  const AppPageShell({
    super.key,
    this.scaffoldKey,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.paintBackground = true,
  });

  final Key? scaffoldKey;
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final bool paintBackground;

  @override
  Widget build(BuildContext context) {
    final Widget scaffold = Scaffold(
      key: scaffoldKey,
      backgroundColor: Colors.transparent,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
    );
    if (!paintBackground) {
      return scaffold;
    }
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: AppBackground()),
        Positioned.fill(child: scaffold),
      ],
    );
  }
}

/// Sheet surface for modal bottom sheets and full-screen flows: Vocas
/// background, top-rounded border and a soft upward shadow.
class AppSheetSurface extends StatelessWidget {
  const AppSheetSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppDesignColors colors = AppDesignColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusSheet),
        ),
        border: Border.all(color: colors.cardBorder, width: 2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.cardShadowSoft,
            offset: const Offset(0, -4),
            blurRadius: 16,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusSheet),
        ),
        child: Stack(
          children: <Widget>[
            const Positioned.fill(child: AppBackground()),
            Material(color: Colors.transparent, child: child),
          ],
        ),
      ),
    );
  }
}

/// Dialog shell replacing Material [AlertDialog] with the Vocas surface.
class AppDialogShell extends StatelessWidget {
  const AppDialogShell({
    super.key,
    this.title,
    this.subtitle,
    this.content,
    this.actions = const <Widget>[],
    this.scrollable = false,
  });

  final String? title;
  final String? subtitle;
  final Widget? content;
  final List<Widget> actions;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final AppDesignColors colors = AppDesignColors.of(context);
    final TextDirection direction = Directionality.of(context);
    final TextStyle titleStyle = TextStyle(
      color: colors.ink,
      fontSize: 20,
      fontWeight: FontWeight.w900,
      height: 1.25,
      fontFamily: 'Tajawal',
      letterSpacing: direction == TextDirection.ltr ? -0.5 : 0,
    );
    final TextStyle subtitleStyle = TextStyle(
      color: colors.slate,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.45,
      fontFamily: 'Tajawal',
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppDesignTokens.dialogMaxWidth,
        ),
        child: DecoratedBox(
          decoration: appDialogShellDecoration(colors),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(AppDesignTokens.dialogPadding),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (title != null) Text(title!, style: titleStyle),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(subtitle!, style: subtitleStyle),
                    ],
                    if (content != null) ...<Widget>[
                      if (title != null || subtitle != null)
                        const SizedBox(height: 12),
                      content!,
                    ],
                    if (actions.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 16),
                      OverflowBar(
                        alignment: MainAxisAlignment.end,
                        spacing: 8,
                        overflowSpacing: 8,
                        children: actions,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Normal card using the active card palette and Vocas decoration.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.index = 0,
    this.personIdValue,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppDesignTokens.radiusXl,
    this.showDeco = true,
    this.tint,
    this.side,
    this.shadows,
    this.borderWidth = 2,
    this.width,
    this.height,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final int index;
  final String? personIdValue;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool showDeco;

  /// Optional explicit fill (for semantic or state cards).
  final Color? tint;

  /// Optional explicit border side.
  final BorderSide? side;

  /// Optional explicit shadows; defaults to the standard Vocas dual shadow.
  final List<BoxShadow>? shadows;
  final double borderWidth;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final AppDesignColors colors = AppDesignColors.of(context);
    final Color fill =
        tint ?? colors.cardFill(index: index, personIdValue: personIdValue);
    final BorderSide resolvedSide =
        side ?? BorderSide(color: colors.cardBorder, width: borderWidth);
    final List<BoxShadow> resolvedShadows =
        shadows ??
        <BoxShadow>[
          BoxShadow(
            color: colors.cardShadowStrong,
            offset: const Offset(0, 18),
            blurRadius: 45,
          ),
          BoxShadow(color: colors.cardShadowSoft, offset: const Offset(0, 5)),
        ];
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final BoxDecoration decoration = BoxDecoration(
      color: fill,
      borderRadius: borderRadius,
      border: resolvedSide.style == BorderStyle.none
          ? null
          : Border.all(color: resolvedSide.color, width: resolvedSide.width),
      boxShadow: resolvedShadows,
    );
    return Padding(
      padding: margin,
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: decoration,
          child: ClipRRect(
            borderRadius: borderRadius,
            child: Stack(
              fit: StackFit.passthrough,
              children: <Widget>[
                if (showDeco) const AppDecoCircle(),
                Material(
                  color: Colors.transparent,
                  child: Padding(padding: padding, child: child),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Decorative translucent corner circle placed inside normal cards.
class AppDecoCircle extends StatelessWidget {
  const AppDecoCircle({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      top: -32,
      end: -28,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppDesignColors.of(context).decoColor,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Icon chip with a soft drop shadow used on normal cards.
class AppIconChip extends StatelessWidget {
  const AppIconChip({
    super.key,
    required this.icon,
    required this.color,
    this.size = 56,
    this.iconSize = 29,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final AppDesignColors colors = AppDesignColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.iconChipSurface,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusTile),
        boxShadow: <BoxShadow>[
          BoxShadow(color: colors.iconChipShadow, offset: const Offset(0, 5)),
        ],
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}
