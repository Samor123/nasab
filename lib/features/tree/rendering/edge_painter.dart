import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';

/// Paints routed tree edges for one static [TreeLayout].
///
/// Confirmed biological parenthood links use [parentColor], union records use
/// [unionColor], and non-lineage links (adoptive, foster, provisional or under
/// review) use [nonLineageColor] with a dashed stroke. Edges whose ids are in
/// [highlightedEdgeIds] are painted again on top with [highlightColor] and
/// [highlightStrokeWidth] so one explained path stands out. The painter only
/// draws the abstract routes supplied by the domain layout; it never computes
/// positions or relationships.
class TreeEdgePainter extends CustomPainter {
  const TreeEdgePainter({
    required this.edges,
    required this.parentColor,
    required this.unionColor,
    required this.nonLineageColor,
    this.strokeWidth = 2,
    this.highlightedEdgeIds = const <LayoutEdgeId>{},
    this.highlightColor,
    this.highlightStrokeWidth = 4.5,
  });

  final List<LayoutEdgeRoute> edges;
  final Color parentColor;
  final Color unionColor;
  final Color nonLineageColor;
  final double strokeWidth;
  final Set<LayoutEdgeId> highlightedEdgeIds;
  final Color? highlightColor;
  final double highlightStrokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    Paint paintWith(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint parentPaint = paintWith(parentColor);
    final Paint unionPaint = paintWith(unionColor);
    final Paint endedUnionPaint = paintWith(unionColor.withValues(alpha: 0.6));
    final Paint nonLineagePaint = paintWith(nonLineageColor);
    for (final LayoutEdgeRoute edge in edges) {
      final Paint paint = switch (edge) {
        UnionEdgeRoute(:final union) =>
          union.isCurrent ? unionPaint : endedUnionPaint,
        ParentChildEdgeRoute(:final parentLink) =>
          parentLink.establishesBiologicalLineage
              ? parentPaint
              : nonLineagePaint,
      };
      if (_isDashed(edge)) {
        _drawDashedPolyline(canvas, edge.points, paint);
      } else {
        _drawSolidPolyline(canvas, edge.points, paint);
      }
    }
    final Color? highlight = highlightColor;
    if (highlight == null || highlightedEdgeIds.isEmpty) {
      return;
    }
    final Paint highlightPaint = Paint()
      ..color = highlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlightStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final LayoutEdgeRoute edge in edges) {
      if (highlightedEdgeIds.contains(edge.id)) {
        _drawSolidPolyline(canvas, edge.points, highlightPaint);
      }
    }
  }

  bool _isDashed(LayoutEdgeRoute edge) {
    return switch (edge) {
      UnionEdgeRoute(:final union) => !union.isCurrent,
      ParentChildEdgeRoute(:final parentLink) =>
        !parentLink.establishesBiologicalLineage,
    };
  }

  @override
  bool shouldRepaint(covariant TreeEdgePainter oldDelegate) {
    if (!identical(oldDelegate.edges, edges) ||
        oldDelegate.parentColor != parentColor ||
        oldDelegate.unionColor != unionColor ||
        oldDelegate.nonLineageColor != nonLineageColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        !_setEquals(oldDelegate.highlightedEdgeIds, highlightedEdgeIds)) {
      return true;
    }
    if (highlightedEdgeIds.isEmpty) {
      return false;
    }
    return oldDelegate.highlightColor != highlightColor ||
        oldDelegate.highlightStrokeWidth != highlightStrokeWidth;
  }
}

void _drawSolidPolyline(Canvas canvas, List<LayoutPoint> points, Paint paint) {
  if (points.length == 2) {
    canvas.drawLine(
      Offset(points.first.x, points.first.y),
      Offset(points.last.x, points.last.y),
      paint,
    );
    return;
  }
  final Path path = Path()..moveTo(points.first.x, points.first.y);
  for (int index = 1; index < points.length; index++) {
    path.lineTo(points[index].x, points[index].y);
  }
  canvas.drawPath(path, paint);
}

void _drawDashedPolyline(Canvas canvas, List<LayoutPoint> points, Paint paint) {
  const double dashLength = 7;
  const double gapLength = 5;
  for (int index = 1; index < points.length; index++) {
    final LayoutPoint start = points[index - 1];
    final LayoutPoint end = points[index];
    final double dx = end.x - start.x;
    final double dy = end.y - start.y;
    final double distance = math.sqrt(dx * dx + dy * dy);
    if (distance <= 0) {
      continue;
    }
    final double stepX = dx / distance;
    final double stepY = dy / distance;
    double progress = 0;
    while (progress < distance) {
      final double dashEnd = math.min(progress + dashLength, distance);
      canvas.drawLine(
        Offset(start.x + stepX * progress, start.y + stepY * progress),
        Offset(start.x + stepX * dashEnd, start.y + stepY * dashEnd),
        paint,
      );
      progress += dashLength + gapLength;
    }
  }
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
