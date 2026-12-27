import '../family/person.dart';

/// Identifier of one drawn card occurrence inside a tree layout.
///
/// A person may be drawn more than once to keep multi-marriage families
/// readable. Every drawn copy gets its own [OccurrenceId] while
/// [NodePosition.personId] ties it back to the single person identity.
class OccurrenceId {
  OccurrenceId(String value)
    : value = _validateIdentifier(value, 'occurrence id');

  final String value;

  @override
  bool operator ==(Object other) =>
      other is OccurrenceId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'OccurrenceId($value)';
}

/// A point in abstract layout coordinates, independent of Flutter.
class LayoutPoint {
  const LayoutPoint(this.x, this.y);

  final double x;
  final double y;

  bool get isFinite => x.isFinite && y.isFinite;

  @override
  bool operator ==(Object other) =>
      other is LayoutPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'LayoutPoint($x, $y)';
}

/// An axis-aligned rectangle in abstract layout coordinates.
class LayoutRect {
  const LayoutRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  }) : assert(width >= 0),
       assert(height >= 0);

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;
  double get centerX => left + width / 2;
  double get centerY => top + height / 2;

  LayoutPoint get center => LayoutPoint(centerX, centerY);
  LayoutPoint get topCenter => LayoutPoint(centerX, top);
  LayoutPoint get bottomCenter => LayoutPoint(centerX, bottom);
  LayoutPoint get leftCenter => LayoutPoint(left, centerY);
  LayoutPoint get rightCenter => LayoutPoint(right, centerY);

  /// Whether this rectangle and [other] share any interior area.
  ///
  /// Rectangles that only touch at an edge or corner do not overlap.
  bool overlaps(LayoutRect other) =>
      left < other.right &&
      other.left < right &&
      top < other.bottom &&
      other.top < bottom;

  bool containsPoint(LayoutPoint point) =>
      point.x >= left &&
      point.x <= right &&
      point.y >= top &&
      point.y <= bottom;

  LayoutRect inflate(double delta) => LayoutRect(
    left: left - delta,
    top: top - delta,
    width: width + delta * 2,
    height: height + delta * 2,
  );

  @override
  bool operator ==(Object other) =>
      other is LayoutRect &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(left, top, width, height);

  @override
  String toString() => 'LayoutRect($left, $top, $width x $height)';
}

/// The computed position of one drawn card occurrence.
///
/// [generation] is the row index, starting at zero for the top generation.
/// [isPrimary] marks the first occurrence of a person in deterministic layout
/// order. Repeated occurrences of the same [personId] remain separate cards
/// sharing one identity; see `OccurrenceRegistry` on the layout result.
class NodePosition {
  NodePosition({
    required this.occurrenceId,
    required this.personId,
    required this.generation,
    required this.bounds,
    required this.isPrimary,
  }) {
    if (generation < 0) {
      throw ArgumentError.value(
        generation,
        'generation',
        'generation must not be negative',
      );
    }
    if (!bounds.left.isFinite ||
        !bounds.top.isFinite ||
        !bounds.width.isFinite ||
        !bounds.height.isFinite) {
      throw ArgumentError.value(bounds, 'bounds', 'bounds must be finite');
    }
  }

  final OccurrenceId occurrenceId;
  final PersonId personId;
  final int generation;
  final LayoutRect bounds;

  /// Whether this is the primary occurrence of [personId].
  final bool isPrimary;

  @override
  bool operator ==(Object other) =>
      other is NodePosition &&
      other.occurrenceId == occurrenceId &&
      other.personId == personId &&
      other.generation == generation &&
      other.bounds == bounds &&
      other.isPrimary == isPrimary;

  @override
  int get hashCode =>
      Object.hash(occurrenceId, personId, generation, bounds, isPrimary);

  @override
  String toString() =>
      'NodePosition(${occurrenceId.value}, ${personId.value}, '
      'generation $generation, $bounds${isPrimary ? ', primary' : ''})';
}

String _validateIdentifier(String value, String name) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, 'value', '$name must not be blank');
  }
  if (value != value.trim()) {
    throw ArgumentError.value(
      value,
      'value',
      '$name must not have leading or trailing whitespace',
    );
  }
  return value;
}
