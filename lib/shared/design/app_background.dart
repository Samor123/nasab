import 'package:material_ui/material_ui.dart';

import 'app_design_colors.dart';
import 'app_design_tokens.dart';

/// Static pastel page background with diagonal gradient, two soft radial
/// glows and two translucent clouds (Vocas design ported to Nasab).
///
/// Direction-aware positioning keeps the warm glow and clouds mirrored in RTL.
/// No animations, blur filters, stars or pearls are used.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDesignColors colors = AppDesignColors.of(context);
    return DecoratedBox(
      key: const ValueKey<String>('app-background'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors.pageGradient,
          stops: const <double>[0.0, 0.52, 1.0],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: _RadialGlows(colors: colors)),
          Positioned.fill(
            child: KeyedSubtree(
              key: const ValueKey<String>('app-background-clouds'),
              child: IgnorePointer(child: _FloatingClouds(colors: colors)),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialGlows extends StatelessWidget {
  const _RadialGlows({required this.colors});

  final AppDesignColors colors;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final double radius = w < 700 ? 300 : 400;
        return Stack(
          children: <Widget>[
            PositionedDirectional(
              start: w * 0.08 - radius / 2,
              top: h * 0.08 - radius / 2,
              width: radius,
              height: radius,
              child: SizedBox(
                key: const ValueKey<String>('app-background-glow-warm'),
                width: radius,
                height: radius,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        colors.glowWarm,
                        colors.glowWarm.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: -radius * 0.45,
              top: h * 0.28 - radius / 2,
              width: radius,
              height: radius,
              child: SizedBox(
                key: const ValueKey<String>('app-background-glow-cool'),
                width: radius,
                height: radius,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        colors.glowCool,
                        colors.glowCool.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FloatingClouds extends StatelessWidget {
  const _FloatingClouds({required this.colors});

  final AppDesignColors colors;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double w = constraints.maxWidth;
        final double s = (w / 430).clamp(0.8, 1.4);
        return Stack(
          children: <Widget>[
            PositionedDirectional(
              start: -40 * s,
              top: 112 * s,
              child: _CloudShape(
                key: const ValueKey<String>('app-background-cloud-1'),
                width: 176 * s,
                height: 56 * s,
                color: colors.cloudColor,
              ),
            ),
            PositionedDirectional(
              end: -55 * s,
              top: 240 * s,
              child: _CloudShape(
                key: const ValueKey<String>('app-background-cloud-2'),
                width: 160 * s,
                height: 48 * s,
                color: colors.cloudColor,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CloudShape extends StatelessWidget {
  const _CloudShape({
    super.key,
    required this.width,
    required this.height,
    required this.color,
  });

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: height * 0.68,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
              ),
            ),
          ),
          PositionedDirectional(
            start: width * 0.15,
            top: 0,
            width: width * 0.44,
            height: height * 0.72,
            child: Container(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          PositionedDirectional(
            end: width * 0.16,
            top: 0,
            width: width * 0.35,
            height: height * 0.58,
            child: Container(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
  }
}
