import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';

/// Builds a rounded orthogonal/turn polyline path for [points].
///
/// Two-point segments stay straight. Interior corners are trimmed by up to
/// [radius] (clamped to half the adjacent segment length) and joined with a
/// quadratic curve. A radius of zero keeps sharp corners.
Path buildRoundedPolyline(List<LayoutPoint> points, double radius) {
  final Path path = Path();
  if (points.isEmpty) {
    return path;
  }
  path.moveTo(points.first.x, points.first.y);
  if (points.length == 2 || radius <= 0) {
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].x, points[i].y);
    }
    return path;
  }
  for (int i = 1; i < points.length - 1; i++) {
    final LayoutPoint previous = points[i - 1];
    final LayoutPoint corner = points[i];
    final LayoutPoint next = points[i + 1];
    final double inLength = _distance(previous, corner);
    final double outLength = _distance(corner, next);
    final double trim = math.min(radius, math.min(inLength, outLength) / 2);
    final LayoutPoint before = _toward(corner, previous, trim);
    final LayoutPoint after = _toward(corner, next, trim);
    path.lineTo(before.x, before.y);
    path.quadraticBezierTo(corner.x, corner.y, after.x, after.y);
  }
  path.lineTo(points.last.x, points.last.y);
  return path;
}

/// Converts [source] into a dashed path along its actual curves.
Path buildDashedRoundedPath(
  Path source, {
  double dashLength = 7,
  double gapLength = 5,
}) {
  final Path dashed = Path();
  if (dashLength <= 0) {
    return Path.from(source);
  }
  final double period = dashLength + gapLength;
  for (final ui.PathMetric metric in source.computeMetrics()) {
    double distance = 0;
    while (distance < metric.length) {
      final double end = math.min(distance + dashLength, metric.length);
      dashed.addPath(
        metric.extractPath(distance, end, startWithMoveTo: true),
        Offset.zero,
      );
      distance += period;
    }
  }
  return dashed;
}

double _distance(LayoutPoint a, LayoutPoint b) {
  final double dx = a.x - b.x;
  final double dy = a.y - b.y;
  return math.sqrt(dx * dx + dy * dy);
}

LayoutPoint _toward(LayoutPoint from, LayoutPoint to, double distance) {
  final double total = _distance(from, to);
  if (total <= 0) {
    return from;
  }
  final double t = distance / total;
  return LayoutPoint(
    from.x + (to.x - from.x) * t,
    from.y + (to.y - from.y) * t,
  );
}

/// Paints routed tree edges for one static [TreeLayout] (0042).
///
/// Lineage links use a solid 2.0 stroke, union lines use 2.5 with a midpoint
/// node (hollow for ended unions), non-lineage/provisional links and ended
/// unions are dashed along rounded bends, and highlighted paths redraw on top
/// with a 4.5 stroke. Rounded corners use [cornerRadius].
class TreeEdgePainter extends CustomPainter {
  const TreeEdgePainter({
    required this.edges,
    required this.parentColor,
    required this.unionColor,
    required this.nonLineageColor,
    this.strokeWidth = 2.0,
    this.unionStrokeWidth = 2.5,
    this.cornerRadius = 8.0,
    this.unionNodeRadius = 3.5,
    this.highlightedEdgeIds = const <LayoutEdgeId>{},
    this.highlightColor,
    this.highlightStrokeWidth = 4.5,
  });

  final List<LayoutEdgeRoute> edges;
  final Color parentColor;
  final Color unionColor;
  final Color nonLineageColor;

  /// Parenthood/lineage stroke width (2.0 by default).
  final double strokeWidth;
  final double unionStrokeWidth;
  final double cornerRadius;
  final double unionNodeRadius;
  final Set<LayoutEdgeId> highlightedEdgeIds;
  final Color? highlightColor;
  final double highlightStrokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    Paint strokePaint(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Neutral co-parent connectors and solid parent-child routes first.
    for (final LayoutEdgeRoute edge in edges) {
      if (edge is! CoParentConnectorRoute) {
        continue;
      }
      canvas.drawPath(
        buildRoundedPolyline(edge.points, cornerRadius),
        strokePaint(parentColor, strokeWidth),
      );
    }
    for (final LayoutEdgeRoute edge in edges) {
      if (edge is! ParentChildEdgeRoute) {
        continue;
      }
      if (!edge.parentLink.establishesBiologicalLineage) {
        continue;
      }
      canvas.drawPath(
        buildRoundedPolyline(edge.points, cornerRadius),
        strokePaint(parentColor, strokeWidth),
      );
    }

    // Solid union edges and midpoint nodes.
    for (final LayoutEdgeRoute edge in edges) {
      if (edge is! UnionEdgeRoute || edge.isEnded) {
        continue;
      }
      final Paint paint = strokePaint(unionColor, unionStrokeWidth);
      canvas.drawPath(buildRoundedPolyline(edge.points, cornerRadius), paint);
      final LayoutPoint midpoint = edge.midpoint;
      canvas.drawCircle(
        Offset(midpoint.x, midpoint.y),
        unionNodeRadius,
        Paint()
          ..color = unionColor
          ..style = PaintingStyle.fill,
      );
    }

    // Dashed parent-child routes are drawn after solid routes so a coincident
    // solid route can never hide the dashed pattern (0048).
    for (final LayoutEdgeRoute edge in edges) {
      if (edge is! ParentChildEdgeRoute) {
        continue;
      }
      if (edge.parentLink.establishesBiologicalLineage) {
        continue;
      }
      final Paint paint = strokePaint(nonLineageColor, strokeWidth);
      final Path path = buildRoundedPolyline(edge.points, cornerRadius);
      canvas.drawPath(buildDashedRoundedPath(path), paint);
    }

    // Dashed ended union routes and hollow midpoint nodes.
    for (final LayoutEdgeRoute edge in edges) {
      if (edge is! UnionEdgeRoute || !edge.isEnded) {
        continue;
      }
      final Color color = unionColor.withValues(alpha: 0.6);
      final Paint paint = strokePaint(color, unionStrokeWidth);
      final Path path = buildRoundedPolyline(edge.points, cornerRadius);
      canvas.drawPath(buildDashedRoundedPath(path), paint);
      final LayoutPoint midpoint = edge.midpoint;
      canvas.drawCircle(
        Offset(midpoint.x, midpoint.y),
        unionNodeRadius,
        strokePaint(color, 1.5),
      );
    }

    final Color? highlight = highlightColor;
    if (highlight == null || highlightedEdgeIds.isEmpty) {
      return;
    }
    final Paint highlightPaint = strokePaint(highlight, highlightStrokeWidth);
    final Paint highlightDashPaint = strokePaint(
      highlight,
      highlightStrokeWidth,
    )..strokeCap = StrokeCap.butt;
    for (final LayoutEdgeRoute edge in edges) {
      if (!highlightedEdgeIds.contains(edge.id)) {
        continue;
      }
      final Path path = buildRoundedPolyline(edge.points, cornerRadius);
      final bool dashed = switch (edge) {
        ParentChildEdgeRoute() => !edge.parentLink.establishesBiologicalLineage,
        UnionEdgeRoute() => edge.isEnded,
        CoParentConnectorRoute() => false,
      };
      if (dashed) {
        canvas.drawPath(buildDashedRoundedPath(path), highlightDashPaint);
      } else {
        canvas.drawPath(path, highlightPaint);
      }
      if (edge is UnionEdgeRoute) {
        final LayoutPoint midpoint = edge.midpoint;
        canvas.drawCircle(
          Offset(midpoint.x, midpoint.y),
          unionNodeRadius + 0.5,
          Paint()
            ..color = highlight
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant TreeEdgePainter oldDelegate) {
    if (!_listEquals(oldDelegate.edges, edges) ||
        oldDelegate.parentColor != parentColor ||
        oldDelegate.unionColor != unionColor ||
        oldDelegate.nonLineageColor != nonLineageColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.unionStrokeWidth != unionStrokeWidth ||
        oldDelegate.cornerRadius != cornerRadius ||
        oldDelegate.unionNodeRadius != unionNodeRadius ||
        !_setEquals(oldDelegate.highlightedEdgeIds, highlightedEdgeIds) ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.highlightStrokeWidth != highlightStrokeWidth) {
      return true;
    }
    return false;
  }
}

bool _listEquals<T>(List<T> first, List<T> second) {
  if (identical(first, second)) {
    return true;
  }
  if (first.length != second.length) {
    return false;
  }
  for (int index = 0; index < first.length; index++) {
    if (first[index] != second[index]) {
      return false;
    }
  }
  return true;
}

bool _setEquals<T>(Set<T> first, Set<T> second) {
  if (identical(first, second)) {
    return true;
  }
  if (first.length != second.length) {
    return false;
  }
  for (final T value in first) {
    if (!second.contains(value)) {
      return false;
    }
  }
  return true;
}
