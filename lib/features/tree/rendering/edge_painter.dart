import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';

/// Paints routed tree edges for one static [TreeLayout].
///
/// Confirmed biological parenthood links use [parentColor], union records use
/// [unionColor], and non-lineage links (adoptive, foster, provisional or under
/// review) use [nonLineageColor] with a dashed stroke. The painter only draws
/// the abstract routes supplied by the domain layout; it never computes
/// positions or relationships.
class TreeEdgePainter extends CustomPainter {
  const TreeEdgePainter({
    required this.edges,
    required this.parentColor,
    required this.unionColor,
    required this.nonLineageColor,
    this.strokeWidth = 2,
  });

  final List<LayoutEdgeRoute> edges;
  final Color parentColor;
  final Color unionColor;
  final Color nonLineageColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    for (final LayoutEdgeRoute edge in edges) {
      final Paint paint = Paint()
        ..color = _colorFor(edge)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (_isDashed(edge)) {
        _drawDashedPolyline(canvas, edge.points, paint);
      } else {
        final Path path = Path()
          ..moveTo(edge.points.first.x, edge.points.first.y);
        for (int index = 1; index < edge.points.length; index++) {
          path.lineTo(edge.points[index].x, edge.points[index].y);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  Color _colorFor(LayoutEdgeRoute edge) {
    return switch (edge) {
      UnionEdgeRoute(:final union) =>
        union.isCurrent ? unionColor : unionColor.withValues(alpha: 0.6),
      ParentChildEdgeRoute(:final parentLink) =>
        parentLink.establishesBiologicalLineage ? parentColor : nonLineageColor,
    };
  }

  bool _isDashed(LayoutEdgeRoute edge) {
    return switch (edge) {
      UnionEdgeRoute(:final union) => !union.isCurrent,
      ParentChildEdgeRoute(:final parentLink) =>
        !parentLink.establishesBiologicalLineage,
    };
  }

  @override
  bool shouldRepaint(covariant TreeEdgePainter oldDelegate) =>
      !identical(oldDelegate.edges, edges) ||
      oldDelegate.parentColor != parentColor ||
      oldDelegate.unionColor != unionColor ||
      oldDelegate.nonLineageColor != nonLineageColor ||
      oldDelegate.strokeWidth != strokeWidth;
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
