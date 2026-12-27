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

/// Whether a route draws a parenthood link or a union record.
enum LayoutEdgeKind { parentChild, union }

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

/// A parenthood route for one parent link and one child card occurrence.
///
/// Non-biological, provisional and under-review links are still routed so the
/// renderer can style them distinctly; they are never treated as lineage by
/// this layout layer.
final class ParentChildEdgeRoute extends LayoutEdgeRoute {
  ParentChildEdgeRoute({
    required super.id,
    required super.points,
    required this.parentLink,
    required this.parentOccurrenceId,
    required this.childOccurrenceId,
  });

  final ParentLink parentLink;
  final OccurrenceId parentOccurrenceId;
  final OccurrenceId childOccurrenceId;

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
      _pointsEqual(other.points, points);

  @override
  int get hashCode => Object.hash(
    id,
    parentLink,
    parentOccurrenceId,
    childOccurrenceId,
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
