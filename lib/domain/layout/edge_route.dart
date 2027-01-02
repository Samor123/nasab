import 'dart:math' as math;

import '../family/parent_link.dart';
import '../family/person.dart';
import '../family/union_period.dart';
import 'node_position.dart';

/// Stable identifier of one edge route in a layout result.
class LayoutEdgeId {
  LayoutEdgeId(String value) : value = _validateIdentifier(value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is LayoutEdgeId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'LayoutEdgeId($value)';
}

/// Whether a route draws a parenthood link, a union record, or the neutral
/// co-parent connector for two biological parents without a union record.
enum LayoutEdgeKind { parentChild, union, coParentConnector }

/// One routed connection between two drawn card occurrences.
///
/// [points] is an unmodifiable polyline in layout coordinates starting at the
/// source card boundary and ending at the target card boundary. Domain layout
/// computes only abstract points; Flutter drawing happens in the feature layer.
sealed class LayoutEdgeRoute {
  LayoutEdgeRoute({required this.id, required List<LayoutPoint> points})
    : points = List<LayoutPoint>.unmodifiable(points) {
    if (this.points.length < 2) {
      throw ArgumentError.value(
        points.length,
        'points',
        'an edge route needs at least two points',
      );
    }
    for (final LayoutPoint point in this.points) {
      if (!point.isFinite) {
        throw ArgumentError.value(
          point,
          'points',
          'route points must be finite',
        );
      }
    }
  }

  final LayoutEdgeId id;
  final List<LayoutPoint> points;

  /// Axis-aligned bounding box of all polyline [points], computed once and
  /// reused for viewport culling on large trees.
  late final LayoutRect bounds = _boundsOfPoints(points);

  LayoutEdgeKind get kind;

  LayoutPoint get start => points.first;
  LayoutPoint get end => points.last;

  /// Total polyline length along [points].
  double get length {
    double total = 0;
    for (int index = 1; index < points.length; index++) {
      final double dx = points[index].x - points[index - 1].x;
      final double dy = points[index].y - points[index - 1].y;
      total += math.sqrt(dx * dx + dy * dy);
    }
    return total;
  }
}

/// A parenthood route for one parent link and the child's home occurrence.
///
/// The route starts at the union/co-parent midpoint (or the single parent's
/// bottom centre for secondary parents), travels through the sibling bus lane
/// when needed, and ends at the child's top centre.
final class ParentChildEdgeRoute extends LayoutEdgeRoute {
  ParentChildEdgeRoute({
    required super.id,
    required super.points,
    required this.parentLink,
    required this.parentOccurrenceId,
    required this.childOccurrenceId,
    this.isCoupleAnchor = false,
    this.laneY,
    this.usesCoParentConnector = false,
  });

  final ParentLink parentLink;
  final OccurrenceId parentOccurrenceId;
  final OccurrenceId childOccurrenceId;

  /// Whether this route starts at the two-parent midpoint anchor.
  final bool isCoupleAnchor;

  /// Whether this two-parent route starts at the neutral co-parent connector
  /// anchor under the two cards instead of a union midpoint (0048).
  final bool usesCoParentConnector;

  /// The sibling-bus lane Y used by this route, or `null` for a straight drop
  /// or a cross-generation side-channel route.
  final double? laneY;

  PersonId get parentId => parentLink.parentId;
  PersonId get childId => parentLink.childId;

  @override
  LayoutEdgeKind get kind => LayoutEdgeKind.parentChild;

  @override
  bool operator ==(Object other) =>
      other is ParentChildEdgeRoute &&
      other.id == id &&
      other.parentLink == parentLink &&
      other.parentOccurrenceId == parentOccurrenceId &&
      other.childOccurrenceId == childOccurrenceId &&
      other.isCoupleAnchor == isCoupleAnchor &&
      other.laneY == laneY &&
      other.usesCoParentConnector == usesCoParentConnector &&
      _pointsEqual(other.points, points);

  @override
  int get hashCode => Object.hash(
    id,
    parentLink,
    parentOccurrenceId,
    childOccurrenceId,
    isCoupleAnchor,
    laneY,
    usesCoParentConnector,
    Object.hashAll(points),
  );

  @override
  String toString() =>
      'ParentChildEdgeRoute(${id.value}, ${parentOccurrenceId.value} -> '
      '${childOccurrenceId.value})';
}

/// A straight route between the two occurrences paired by a union record.
final class UnionEdgeRoute extends LayoutEdgeRoute {
  UnionEdgeRoute({
    required super.id,
    required super.points,
    required this.union,
    required this.personAOccurrenceId,
    required this.personBOccurrenceId,
  });

  final UnionPeriod union;
  final OccurrenceId personAOccurrenceId;
  final OccurrenceId personBOccurrenceId;

  /// Midpoint of the marriage line where the union node and sibling-bus
  /// descents originate.
  LayoutPoint get midpoint =>
      LayoutPoint((start.x + end.x) / 2, (start.y + end.y) / 2);

  /// Whether the union line is drawn dashed: irrevocably dissolved or unknown.
  bool get isEnded => !union.preservesAffinityTitle;

  @override
  LayoutEdgeKind get kind => LayoutEdgeKind.union;

  @override
  bool operator ==(Object other) =>
      other is UnionEdgeRoute &&
      other.id == id &&
      other.union == union &&
      other.personAOccurrenceId == personAOccurrenceId &&
      other.personBOccurrenceId == personBOccurrenceId &&
      _pointsEqual(other.points, points);

  @override
  int get hashCode => Object.hash(
    id,
    union,
    personAOccurrenceId,
    personBOccurrenceId,
    Object.hashAll(points),
  );

  @override
  String toString() =>
      'UnionEdgeRoute(${id.value}, ${personAOccurrenceId.value} <-> '
      '${personBOccurrenceId.value})';
}

/// Neutral bracket connector under two confirmed biological co-parent cards
/// that have no union record (0048).
///
/// The polyline runs from the left card's bottom centre down to a neutral
/// height below both cards, across under both cards, and up to the right
/// card's bottom centre. [anchor] is the midpoint of the lower horizontal
/// span where child parenthood routes start; it carries no union node or
/// marriage semantics.
final class CoParentConnectorRoute extends LayoutEdgeRoute {
  CoParentConnectorRoute({
    required super.id,
    required super.points,
    required this.leftOccurrenceId,
    required this.rightOccurrenceId,
  });

  final OccurrenceId leftOccurrenceId;
  final OccurrenceId rightOccurrenceId;

  LayoutPoint get anchor {
    if (points.length >= 3) {
      return LayoutPoint((points[1].x + points[2].x) / 2, points[1].y);
    }
    return start;
  }

  @override
  LayoutEdgeKind get kind => LayoutEdgeKind.coParentConnector;

  @override
  bool operator ==(Object other) =>
      other is CoParentConnectorRoute &&
      other.id == id &&
      other.leftOccurrenceId == leftOccurrenceId &&
      other.rightOccurrenceId == rightOccurrenceId &&
      _pointsEqual(other.points, points);

  @override
  int get hashCode => Object.hash(
    id,
    leftOccurrenceId,
    rightOccurrenceId,
    Object.hashAll(points),
  );

  @override
  String toString() =>
      'CoParentConnectorRoute(${id.value}, ${leftOccurrenceId.value} <-> '
      '${rightOccurrenceId.value})';
}

LayoutRect _boundsOfPoints(List<LayoutPoint> points) {
  double minX = points.first.x;
  double maxX = points.first.x;
  double minY = points.first.y;
  double maxY = points.first.y;
  for (final LayoutPoint point in points) {
    if (point.x < minX) {
      minX = point.x;
    }
    if (point.x > maxX) {
      maxX = point.x;
    }
    if (point.y < minY) {
      minY = point.y;
    }
    if (point.y > maxY) {
      maxY = point.y;
    }
  }
  return LayoutRect(
    left: minX,
    top: minY,
    width: maxX - minX,
    height: maxY - minY,
  );
}

bool _pointsEqual(List<LayoutPoint> first, List<LayoutPoint> second) {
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

String _validateIdentifier(String value) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, 'value', 'edge id must not be blank');
  }
  if (value != value.trim()) {
    throw ArgumentError.value(
      value,
      'value',
      'edge id must not have leading or trailing whitespace',
    );
  }
  return value;
}
