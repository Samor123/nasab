import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/l02_layout_fixtures.dart';
import '../../support/l04_layout_fixtures.dart';

const double _eps = 1e-9;

class _HSeg {
  const _HSeg(this.x1, this.x2, this.y);
  final double x1;
  final double x2;
  final double y;
}

class _VSeg {
  const _VSeg(this.x, this.y1, this.y2);
  final double x;
  final double y1;
  final double y2;
}

List<List<_HSeg>> _horizontalByGap(TreeLayout layout) {
  final List<int> gens =
      layout.nodes.map((NodePosition n) => n.generation).toSet().toList()
        ..sort();
  final List<List<_HSeg>> result = <List<_HSeg>>[];
  for (int index = 0; index + 1 < gens.length; index++) {
    final int generation = gens[index];
    final Iterable<NodePosition> current = layout.nodes.where(
      (NodePosition n) => n.generation == generation,
    );
    final Iterable<NodePosition> next = layout.nodes.where(
      (NodePosition n) => n.generation == gens[index + 1],
    );
    final double gapTop = current
        .map((NodePosition n) => n.bounds.bottom)
        .reduce(math.max);
    final double gapBottom = next
        .map((NodePosition n) => n.bounds.top)
        .reduce(math.min);
    final List<_HSeg> raw = <_HSeg>[];
    for (final LayoutEdgeRoute edge in layout.edges) {
      for (int i = 1; i < edge.points.length; i++) {
        final LayoutPoint a = edge.points[i - 1];
        final LayoutPoint b = edge.points[i];
        if ((a.y - b.y).abs() <= _eps) {
          if (a.y > gapTop + _eps && a.y < gapBottom - _eps) {
            raw.add(_HSeg(math.min(a.x, b.x), math.max(a.x, b.x), a.y));
          }
        }
      }
    }
    raw.sort((_HSeg a, _HSeg b) {
      final int y = a.y.compareTo(b.y);
      if (y != 0) {
        return y;
      }
      final int x = a.x1.compareTo(b.x1);
      return x != 0 ? x : a.x2.compareTo(b.x2);
    });
    final List<_HSeg> merged = <_HSeg>[];
    for (final _HSeg seg in raw) {
      if (merged.isNotEmpty &&
          (merged.last.y - seg.y).abs() <= _eps &&
          seg.x1 <= merged.last.x2 + _eps) {
        final _HSeg last = merged.removeLast();
        merged.add(_HSeg(last.x1, math.max(last.x2, seg.x2), last.y));
      } else {
        merged.add(seg);
      }
    }
    result.add(merged);
  }
  return result;
}

List<List<_VSeg>> _verticalByGap(TreeLayout layout) {
  final List<int> gens =
      layout.nodes.map((NodePosition n) => n.generation).toSet().toList()
        ..sort();
  final List<List<_VSeg>> result = <List<_VSeg>>[];
  for (int index = 0; index + 1 < gens.length; index++) {
    final int generation = gens[index];
    final Iterable<NodePosition> current = layout.nodes.where(
      (NodePosition n) => n.generation == generation,
    );
    final Iterable<NodePosition> next = layout.nodes.where(
      (NodePosition n) => n.generation == gens[index + 1],
    );
    final double gapTop = current
        .map((NodePosition n) => n.bounds.bottom)
        .reduce(math.max);
    final double gapBottom = next
        .map((NodePosition n) => n.bounds.top)
        .reduce(math.min);
    final List<_VSeg> raw = <_VSeg>[];
    for (final LayoutEdgeRoute edge in layout.edges) {
      for (int i = 1; i < edge.points.length; i++) {
        final LayoutPoint a = edge.points[i - 1];
        final LayoutPoint b = edge.points[i];
        if ((a.x - b.x).abs() <= _eps) {
          final double lo = math.max(math.min(a.y, b.y), gapTop);
          final double hi = math.min(math.max(a.y, b.y), gapBottom);
          if (hi - lo > _eps) {
            raw.add(_VSeg(a.x, lo, hi));
          }
        }
      }
    }
    raw.sort((_VSeg a, _VSeg b) {
      final int x = a.x.compareTo(b.x);
      if (x != 0) {
        return x;
      }
      final int y = a.y1.compareTo(b.y1);
      return y != 0 ? y : a.y2.compareTo(b.y2);
    });
    final List<_VSeg> merged = <_VSeg>[];
    for (final _VSeg seg in raw) {
      if (merged.isNotEmpty &&
          (merged.last.x - seg.x).abs() <= _eps &&
          seg.y1 <= merged.last.y2 + _eps) {
        final _VSeg last = merged.removeLast();
        merged.add(_VSeg(last.x, last.y1, math.max(last.y2, seg.y2)));
      } else {
        merged.add(seg);
      }
    }
    result.add(merged);
  }
  return result;
}

int _independentVisibleCrossings(TreeLayout layout) {
  final List<List<_HSeg>> horizontal = _horizontalByGap(layout);
  final List<List<_VSeg>> vertical = _verticalByGap(layout);
  int total = 0;
  for (int gap = 0; gap < horizontal.length; gap++) {
    for (final _HSeg h in horizontal[gap]) {
      for (final _VSeg v in vertical[gap]) {
        if (h.x1 + _eps < v.x &&
            v.x < h.x2 - _eps &&
            v.y1 + _eps < h.y &&
            h.y < v.y2 - _eps) {
          total++;
        }
      }
    }
  }
  return total;
}

FamilyTree _reverse(FamilyTree tree) => FamilyTree.fromIllustrativeParts(
  id: tree.id,
  name: tree.name,
  ownerId: tree.ownerId,
  people: tree.people.reversed.toList(),
  parentLinks: tree.parentLinks.reversed.toList(),
  unions: tree.unions.reversed.toList(),
  claims: tree.claims.reversed.toList(),
  duplicateSuspicions: tree.duplicateSuspicions.reversed.toList(),
);

bool _segmentEntersInterior(
  LayoutPoint start,
  LayoutPoint end,
  LayoutRect rect,
) {
  if ((start.x - end.x).abs() <= _eps) {
    final double x = start.x;
    if (x <= rect.left + _eps || x >= rect.right - _eps) {
      return false;
    }
    final double low = math.min(start.y, end.y);
    final double high = math.max(start.y, end.y);
    return math.max(low, rect.top + _eps) < math.min(high, rect.bottom - _eps);
  }
  final double y = start.y;
  if (y <= rect.top + _eps || y >= rect.bottom - _eps) {
    return false;
  }
  final double low = math.min(start.x, end.x);
  final double high = math.max(start.x, end.x);
  return math.max(low, rect.left + _eps) < math.min(high, rect.right - _eps);
}

bool _segmentTouchesClosedRect(
  LayoutPoint start,
  LayoutPoint end,
  LayoutRect rect,
) {
  if ((start.y - end.y).abs() <= _eps) {
    if (start.y < rect.top - _eps || start.y > rect.bottom + _eps) {
      return false;
    }
    final double low = math.min(start.x, end.x);
    final double high = math.max(start.x, end.x);
    return math.max(low, rect.left - _eps) <=
        math.min(high, rect.right + _eps) + _eps;
  }
  if (start.x < rect.left - _eps || start.x > rect.right + _eps) {
    return false;
  }
  final double low = math.min(start.y, end.y);
  final double high = math.max(start.y, end.y);
  return math.max(low, rect.top - _eps) <=
      math.min(high, rect.bottom + _eps) + _eps;
}

bool _segmentRunsAlongBoundary(
  LayoutPoint start,
  LayoutPoint end,
  LayoutRect rect,
) {
  if ((start.y - end.y).abs() <= _eps) {
    final bool onBoundary =
        (start.y - rect.top).abs() <= _eps ||
        (start.y - rect.bottom).abs() <= _eps;
    if (!onBoundary) {
      return false;
    }
    final double low = math.max(math.min(start.x, end.x), rect.left);
    final double high = math.min(math.max(start.x, end.x), rect.right);
    return high - low > _eps;
  }
  final bool onBoundary =
      (start.x - rect.left).abs() <= _eps ||
      (start.x - rect.right).abs() <= _eps;
  if (!onBoundary) {
    return false;
  }
  final double low = math.max(math.min(start.y, end.y), rect.top);
  final double high = math.min(math.max(start.y, end.y), rect.bottom);
  return high - low > _eps;
}

void _expectMirror(TreeLayout rtl, TreeLayout ltr) {
  expect(ltr.canvasWidth, closeTo(rtl.canvasWidth, 1e-6));
  for (final NodePosition node in rtl.nodes) {
    final NodePosition other = ltr.registry.occurrenceById(node.occurrenceId)!;
    expect(
      other.bounds.left + node.bounds.right,
      closeTo(rtl.canvasWidth, 1e-6),
    );
    expect(other.bounds.top, closeTo(node.bounds.top, 1e-6));
  }
  final Map<String, LayoutEdgeRoute> ltrEdges = <String, LayoutEdgeRoute>{
    for (final LayoutEdgeRoute edge in ltr.edges) edge.id.value: edge,
  };
  for (final LayoutEdgeRoute edge in rtl.edges) {
    final LayoutEdgeRoute other = ltrEdges[edge.id.value]!;
    expect(other.points, hasLength(edge.points.length));
    for (int i = 0; i < edge.points.length; i++) {
      expect(
        other.points[i].x,
        closeTo(rtl.canvasWidth - edge.points[i].x, 1e-6),
      );
      expect(other.points[i].y, closeTo(edge.points[i].y, 1e-6));
    }
  }
}

void main() {
  test('visible crossing metric uses real gap segments and is separate from ordering crossings', () {
    expect(LayoutStats.empty.visibleCrossings, 0);
    expect(LayoutStats.empty.initialVisibleCrossings, 0);
    expect(LayoutStats.empty.laneSwapsAccepted, 0);
    expect(LayoutStats.empty.laneSwapsRejected, 0);
    expect(LayoutStats.empty.laneSwapCycleSkips, 0);

    final TreeLayout cross = TreeLayout.compute(l04CrossMarriedFamiliesTree());
    expect(cross.stats.crossings, 2);
    expect(cross.stats.visibleCrossings, 1);
    expect(_independentVisibleCrossings(cross), 1);
    expect(cross.stats.visibleCrossings, cross.stats.initialVisibleCrossings);

    final TreeLayout complaint = TreeLayout.compute(
      l02ComplaintTree(),
      centerId: PersonId('me'),
    );
    expect(
      complaint.stats.visibleCrossings,
      _independentVisibleCrossings(complaint),
    );
    expect(complaint.stats.visibleCrossings, 1);
    expect(
      complaint.stats.visibleCrossings,
      lessThanOrEqualTo(complaint.stats.initialVisibleCrossings),
    );
  });

  test('lane swap trial reduces visible crossings with fixed cards and exact mirror', () {
    final FamilyTree tree = l04LaneSwapTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(layout.stats.initialVisibleCrossings, 2);
    expect(layout.stats.visibleCrossings, 1);
    expect(layout.stats.laneSwapsAccepted, greaterThanOrEqualTo(1));
    expect(layout.stats.laneSwapCycleSkips, greaterThanOrEqualTo(1));
    expect(_independentVisibleCrossings(layout), 1);

    final TreeLayout reversed = TreeLayout.compute(_reverse(tree));
    expect(reversed.nodes, layout.nodes);
    expect(reversed.edges, layout.edges);
    expect(reversed.stats.visibleCrossings, layout.stats.visibleCrossings);
    expect(
      reversed.stats.initialVisibleCrossings,
      layout.stats.initialVisibleCrossings,
    );
    expect(reversed.stats.laneSwapsAccepted, layout.stats.laneSwapsAccepted);
    expect(reversed.stats.laneSwapsRejected, layout.stats.laneSwapsRejected);
    expect(reversed.stats.laneSwapCycleSkips, layout.stats.laneSwapCycleSkips);

    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    expect(ltr.stats.visibleCrossings, layout.stats.visibleCrossings);
    expect(ltr.stats.laneSwapsAccepted, layout.stats.laneSwapsAccepted);
    _expectMirror(layout, ltr);
  });

  test('lane swap rejection keeps original route and records rejection', () {
    final FamilyTree tree = l04CrossMarriedFamiliesTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(layout.stats.initialVisibleCrossings, 1);
    expect(layout.stats.visibleCrossings, 1);
    expect(layout.stats.laneSwapsAccepted, 0);
    expect(layout.stats.laneSwapsRejected, greaterThanOrEqualTo(1));
    expect(
      layout.stats.laneSwapsAccepted + layout.stats.laneSwapsRejected,
      lessThanOrEqualTo(8),
    );
    final ParentChildEdgeRoute bfToB1 = layout.parentChildEdges.singleWhere(
      (ParentChildEdgeRoute edge) =>
          edge.parentId == PersonId('bf') && edge.childId == PersonId('b1'),
    );
    // Group B owns the first greedy lane: gap 56 -> 100 + 56/3.
    expect(bfToB1.laneY, closeTo(100 + 56 / 3, 1e-6));
    final ParentChildEdgeRoute afToA1 = layout.parentChildEdges.singleWhere(
      (ParentChildEdgeRoute edge) =>
          edge.parentId == PersonId('af') && edge.childId == PersonId('a1'),
    );
    expect(afToA1.laneY, closeTo(100 + 112 / 3, 1e-6));
    expect(layout.stats.hardConstraintViolations, 0);
    expect(layout.stats.siblingSplits, 0);
  });

  test('co-parents without union use a neutral connector and never start from void', () {
    final TreeLayout layout = TreeLayout.compute(l04NoUnionParentsTree());
    expect(layout.unionEdges, isEmpty);
    final List<CoParentConnectorRoute> connectors = layout.edges
        .whereType<CoParentConnectorRoute>()
        .toList();
    expect(connectors, hasLength(1));
    final CoParentConnectorRoute connector = connectors.single;
    final NodePosition left = layout.registry.occurrenceById(
      connector.leftOccurrenceId,
    )!;
    final NodePosition right = layout.registry.occurrenceById(
      connector.rightOccurrenceId,
    )!;
    expect(left.bounds.centerX, lessThan(right.bounds.centerX));
    expect(left.generation, right.generation);
    expect(connector.kind, LayoutEdgeKind.coParentConnector);
    expect(connector.points, hasLength(4));
    expect(connector.points[0], left.bounds.bottomCenter);
    expect(connector.points[3], right.bounds.bottomCenter);
    final double connectorY = connector.points[1].y;
    expect(connectorY, closeTo(connector.points[2].y, 1e-9));
    expect(connectorY, greaterThan(left.bounds.bottom));
    expect(connectorY - left.bounds.bottom, lessThanOrEqualTo(8 + 1e-9));
    expect(connector.anchor.y, connectorY);
    expect(
      connector.anchor.x,
      closeTo((left.bounds.centerX + right.bounds.centerX) / 2, 1e-6),
    );

    expect(layout.parentChildEdges, hasLength(4));
    final double emptyMidX = (left.bounds.centerX + right.bounds.centerX) / 2;
    for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
      expect(edge.usesCoParentConnector, isTrue);
      expect(edge.isCoupleAnchor, isTrue);
      expect(edge.start, connector.anchor);
      expect(
        edge.start == LayoutPoint(emptyMidX, left.bounds.centerY),
        isFalse,
      );
      final NodePosition child = layout.registry.occurrenceById(
        edge.childOccurrenceId,
      )!;
      expect(edge.end, child.bounds.topCenter);
    }

    final TreeLayout reversed = TreeLayout.compute(
      _reverse(l04NoUnionParentsTree()),
    );
    expect(reversed.edges, layout.edges);
    expect(reversed.nodes, layout.nodes);
    final TreeLayout ltr = TreeLayout.compute(
      l04NoUnionParentsTree(),
      direction: LayoutDirection.ltr,
    );
    expect(ltr.unionEdges, isEmpty);
    expect(ltr.edges.whereType<CoParentConnectorRoute>(), hasLength(1));
    _expectMirror(layout, ltr);

    final TreeLayout withUnion = TreeLayout.compute(l04WithUnionParentsTree());
    expect(withUnion.edges.whereType<CoParentConnectorRoute>(), isEmpty);
    expect(withUnion.unionEdges, hasLength(1));
    final UnionEdgeRoute union = withUnion.unionEdges.single;
    for (final ParentChildEdgeRoute edge in withUnion.parentChildEdges) {
      expect(edge.usesCoParentConnector, isFalse);
      expect(edge.start.x, closeTo(union.midpoint.x, 1e-6));
      expect(edge.start.y, closeTo(union.midpoint.y, 1e-6));
    }
  });

  test('neutral connector drop and exits follow actual metrics', () {
    const TreeLayoutMetrics metrics = TreeLayoutMetrics(
      cardWidth: 120,
      cardHeight: 90,
      coupleGap: 8,
      unitGap: 20,
      rowGap: 44,
      padding: 16,
    );
    final TreeLayout layout = TreeLayout.compute(
      l04NoUnionParentsTree(),
      metrics: metrics,
    );
    final CoParentConnectorRoute connector = layout.edges
        .whereType<CoParentConnectorRoute>()
        .single;
    final NodePosition left = layout.registry.occurrenceById(
      connector.leftOccurrenceId,
    )!;
    expect(left.bounds.height, 90);
    expect(left.bounds.width, 120);
    final double drop = connector.points[1].y - left.bounds.bottom;
    expect(drop, closeTo(4, 1e-9));
    for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
      expect(edge.start, connector.anchor);
    }
  });

  test('parent-row violation return path never enters or touches foreign card boundaries', () {
    for (final TreeLayoutMetrics metrics in <TreeLayoutMetrics>[
      const TreeLayoutMetrics(),
      const TreeLayoutMetrics(
        cardWidth: 120,
        cardHeight: 90,
        coupleGap: 20,
        unitGap: 30,
        rowGap: 48,
        padding: 20,
      ),
    ]) {
      final TreeLayout layout = TreeLayout.compute(
        l04CycleReturnTree(),
        metrics: metrics,
      );
      expect(layout.stats.parentRowViolations, greaterThanOrEqualTo(1));
      final List<ParentChildEdgeRoute> violations = layout.parentChildEdges
          .where((ParentChildEdgeRoute edge) {
            final NodePosition parent = layout.registry.occurrenceById(
              edge.parentOccurrenceId,
            )!;
            final NodePosition child = layout.registry.occurrenceById(
              edge.childOccurrenceId,
            )!;
            return parent.generation >= child.generation;
          })
          .toList();
      expect(violations, isNotEmpty);
      for (final ParentChildEdgeRoute edge in violations) {
        expect(edge.points.length, greaterThanOrEqualTo(6));
        for (int i = 1; i < edge.points.length; i++) {
          final LayoutPoint start = edge.points[i - 1];
          final LayoutPoint end = edge.points[i];
          expect(
            (start.x == end.x) || (start.y == end.y),
            isTrue,
            reason: 'route must stay axis aligned: ${edge.points}',
          );
          for (final NodePosition node in layout.nodes) {
            expect(
              _segmentEntersInterior(start, end, node.bounds),
              isFalse,
              reason: 'segment $start->$end enters card ${node.personId.value}',
            );
            final bool isOwnCard =
                node.occurrenceId == edge.parentOccurrenceId ||
                node.occurrenceId == edge.childOccurrenceId;
            if (!isOwnCard) {
              expect(
                _segmentTouchesClosedRect(start, end, node.bounds),
                isFalse,
                reason:
                    'segment $start->$end touches foreign card '
                    '${node.personId.value}',
              );
            } else {
              expect(
                _segmentRunsAlongBoundary(start, end, node.bounds),
                isFalse,
                reason:
                    'segment $start->$end runs along own card boundary '
                    '${node.personId.value}',
              );
            }
          }
        }
        for (final LayoutPoint point in edge.points) {
          expect(point.x, greaterThanOrEqualTo(-_eps));
          expect(point.y, greaterThanOrEqualTo(-_eps));
          expect(point.x, lessThanOrEqualTo(layout.canvasWidth + _eps));
          expect(point.y, lessThanOrEqualTo(layout.canvasHeight + _eps));
        }
        final NodePosition parent = layout.registry.occurrenceById(
          edge.parentOccurrenceId,
        )!;
        final NodePosition child = layout.registry.occurrenceById(
          edge.childOccurrenceId,
        )!;
        final double parentRowBottom = parent.bounds.bottom;
        final double childRowTop = child.bounds.top;
        for (int i = 1; i < edge.points.length; i++) {
          final LayoutPoint a = edge.points[i - 1];
          final LayoutPoint b = edge.points[i];
          if ((a.y - b.y).abs() <= _eps &&
              (a.y - parentRowBottom).abs() <= _eps) {
            fail('return path runs along parent card boundary');
          }
          if ((a.y - b.y).abs() <= _eps && (a.y - childRowTop).abs() <= _eps) {
            fail('return path runs along child card boundary');
          }
        }
      }
    }
  });
}
