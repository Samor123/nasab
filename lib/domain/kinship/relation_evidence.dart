import '../family/parent_link.dart';
import '../family/person.dart';

/// Direction of one confirmed biological parent-child link from the center.
enum LineageDirection { targetIsParentOfCenter, targetIsChildOfCenter }

/// Proof kept with a derived meaning so the UI can explain and verify it.
///
/// Evidence always references records that exist in the same [FamilyTree] the
/// calculation ran on. It never stores an Arabic label.
sealed class RelationEvidence {
  const RelationEvidence();
}

/// Evidence for a direct parent-child meaning: one confirmed biological link.
final class DirectLineageEvidence extends RelationEvidence {
  const DirectLineageEvidence({required this.link, required this.direction});

  final ParentLink link;
  final LineageDirection direction;

  @override
  bool operator ==(Object other) =>
      other is DirectLineageEvidence &&
      other.link == link &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(link, direction);

  @override
  String toString() => 'DirectLineageEvidence(${direction.name}, $link)';
}

/// Strength of the sibling evidence available for a pair.
///
/// [paternal] means a shared confirmed father with two different confirmed
/// mothers; [maternal] means a shared confirmed mother with two different
/// confirmed fathers. A known shared parent with the other parent missing on
/// either side is only [unspecified], never guessed to be full or half.
enum SiblingKind { full, paternal, maternal, unspecified }

/// Evidence for a sibling meaning.
///
/// [centerParentLinks] and [targetParentLinks] hold every confirmed biological
/// parent link of each side, sorted by role and parent id. [sharedParentIds]
/// holds the confirmed parents shared by both sides in that same order.
/// Including the non-shared links keeps a full, paternal, maternal or
/// unspecified classification auditable.
final class SiblingEvidence extends RelationEvidence {
  SiblingEvidence({
    required this.kind,
    required Iterable<PersonId> sharedParentIds,
    required Iterable<ParentLink> centerParentLinks,
    required Iterable<ParentLink> targetParentLinks,
  }) : sharedParentIds = List<PersonId>.unmodifiable(sharedParentIds),
       centerParentLinks = List<ParentLink>.unmodifiable(centerParentLinks),
       targetParentLinks = List<ParentLink>.unmodifiable(targetParentLinks);

  final SiblingKind kind;
  final List<PersonId> sharedParentIds;
  final List<ParentLink> centerParentLinks;
  final List<ParentLink> targetParentLinks;

  @override
  bool operator ==(Object other) =>
      other is SiblingEvidence &&
      other.kind == kind &&
      _listEquals(other.sharedParentIds, sharedParentIds) &&
      _listEquals(other.centerParentLinks, centerParentLinks) &&
      _listEquals(other.targetParentLinks, targetParentLinks);

  @override
  int get hashCode => Object.hash(
    kind,
    Object.hashAll(sharedParentIds),
    Object.hashAll(centerParentLinks),
    Object.hashAll(targetParentLinks),
  );

  @override
  String toString() =>
      'SiblingEvidence(${kind.name}, shared: '
      '${sharedParentIds.map((PersonId id) => id.value).join(', ')})';
}

/// Direction of one step along a lineage path, from the center to the target.
enum LineageStepDirection {
  /// The step moves from a child up to one of their parents.
  toParent,

  /// The step moves from a parent down to one of their children.
  toChild,
}

/// One confirmed biological link traversed along a [LineagePathEvidence].
///
/// [link] carries the parent role (father or mother) that gives the role
/// evidence for the step; [direction] tells whether the path climbs from the
/// child to the parent or descends from the parent to the child.
final class LineageStep {
  const LineageStep({required this.link, required this.direction});

  final ParentLink link;
  final LineageStepDirection direction;

  @override
  bool operator ==(Object other) =>
      other is LineageStep &&
      other.link == link &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(link, direction);

  @override
  String toString() => 'LineageStep(${direction.name}, $link)';
}

/// Evidence for a blood relation derived from a chain of confirmed biological
/// links across generations.
///
/// [steps] is ordered from the center to the target. Ascent steps (to a
/// parent) always come before descent steps (to a child), so the path records
/// the joining ancestor where it turns: a pure ancestor path ascends only, a
/// pure descendant path descends only, and a collateral path climbs to the
/// shared ancestor and then descends through the other branch. Every step
/// keeps its [ParentLink] with the parent role, so the exact role chain stays
/// auditable and does not depend on input order.
final class LineagePathEvidence extends RelationEvidence {
  LineagePathEvidence({required Iterable<LineageStep> steps})
    : steps = List<LineageStep>.unmodifiable(steps) {
    if (this.steps.isEmpty) {
      throw ArgumentError.value(
        steps,
        'steps',
        'a lineage path needs at least one confirmed biological link',
      );
    }
  }

  final List<LineageStep> steps;

  /// Steps that climb from a child up to a parent, in path order.
  Iterable<LineageStep> get ascendingSteps => steps.takeWhile(
    (LineageStep step) => step.direction == LineageStepDirection.toParent,
  );

  /// Steps that descend from a parent down to a child, in path order.
  Iterable<LineageStep> get descendingSteps => steps.where(
    (LineageStep step) => step.direction == LineageStepDirection.toChild,
  );

  /// Number of generations climbed from the center to the joining ancestor.
  int get ascentLength => ascendingSteps.length;

  /// Number of generations descended from the joining ancestor to the target.
  int get descentLength => descendingSteps.length;

  @override
  bool operator ==(Object other) =>
      other is LineagePathEvidence && _listEquals(other.steps, steps);

  @override
  int get hashCode => Object.hashAll(steps);

  @override
  String toString() =>
      'LineagePathEvidence(${steps.map((LineageStep step) => step.toString()).join(' -> ')})';
}

bool _listEquals<T>(List<T> first, List<T> second) {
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
