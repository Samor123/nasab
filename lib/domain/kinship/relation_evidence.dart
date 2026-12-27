import '../family/claim.dart';
import '../family/parent_link.dart';
import '../family/person.dart';
import '../family/union_period.dart';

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

/// Evidence for a direct spouse meaning: one current union record between the
/// center and the target.
final class SpouseEvidence extends RelationEvidence {
  const SpouseEvidence({required this.union});

  final UnionPeriod union;

  @override
  bool operator ==(Object other) =>
      other is SpouseEvidence && other.union == union;

  @override
  int get hashCode => union.hashCode;

  @override
  String toString() => 'SpouseEvidence(${union.id.value})';
}

/// Evidence that the target is the spouse of the center's sibling.
///
/// [siblingId] is the center's brother or sister, [siblingEvidence] is the
/// confirmed biological sibling proof and [union] is the current union between
/// that sibling and the target.
final class SiblingSpouseEvidence extends RelationEvidence {
  SiblingSpouseEvidence({
    required this.siblingId,
    required this.siblingEvidence,
    required this.union,
  });

  final PersonId siblingId;
  final SiblingEvidence siblingEvidence;
  final UnionPeriod union;

  @override
  bool operator ==(Object other) =>
      other is SiblingSpouseEvidence &&
      other.siblingId == siblingId &&
      other.siblingEvidence == siblingEvidence &&
      other.union == union;

  @override
  int get hashCode => Object.hash(siblingId, siblingEvidence, union);

  @override
  String toString() =>
      'SiblingSpouseEvidence(${siblingId.value}, ${union.id.value})';
}

/// Evidence that the target is the spouse of the center's child.
///
/// [childId] is the center's confirmed biological daughter or son and
/// [childLineage] is the direct lineage link proving that child. [union] is the
/// current union between the child and the target.
final class ChildSpouseEvidence extends RelationEvidence {
  ChildSpouseEvidence({
    required this.childId,
    required this.childLineage,
    required this.union,
  });

  final PersonId childId;
  final DirectLineageEvidence childLineage;
  final UnionPeriod union;

  @override
  bool operator ==(Object other) =>
      other is ChildSpouseEvidence &&
      other.childId == childId &&
      other.childLineage == childLineage &&
      other.union == union;

  @override
  int get hashCode => Object.hash(childId, childLineage, union);

  @override
  String toString() =>
      'ChildSpouseEvidence(${childId.value}, ${union.id.value})';
}

/// Evidence for an in-law reached through two marriages joined by a sibling.
///
/// [centerUnion] is the center's marriage to [spouseId],
/// [spouseSiblingEvidence] proves [spouseId] and [spouseSiblingId] are
/// confirmed biological siblings, and [siblingUnion] is the marriage between
/// [spouseSiblingId] and the target.
final class SpousesSiblingSpouseEvidence extends RelationEvidence {
  SpousesSiblingSpouseEvidence({
    required this.centerUnion,
    required this.spouseId,
    required this.spouseSiblingId,
    required this.spouseSiblingEvidence,
    required this.siblingUnion,
  });

  final UnionPeriod centerUnion;
  final PersonId spouseId;
  final PersonId spouseSiblingId;
  final SiblingEvidence spouseSiblingEvidence;
  final UnionPeriod siblingUnion;

  @override
  bool operator ==(Object other) =>
      other is SpousesSiblingSpouseEvidence &&
      other.centerUnion == centerUnion &&
      other.spouseId == spouseId &&
      other.spouseSiblingId == spouseSiblingId &&
      other.spouseSiblingEvidence == spouseSiblingEvidence &&
      other.siblingUnion == siblingUnion;

  @override
  int get hashCode => Object.hash(
    centerUnion,
    spouseId,
    spouseSiblingId,
    spouseSiblingEvidence,
    siblingUnion,
  );

  @override
  String toString() =>
      'SpousesSiblingSpouseEvidence(${centerUnion.id.value}, '
      '${spouseId.value} -> ${spouseSiblingId.value}, '
      '${siblingUnion.id.value})';
}

/// Evidence that the center and target are co-wives: both have a union with
/// the same [sharedSpouseId] and the two marriages definitely overlapped.
final class CoWifeEvidence extends RelationEvidence {
  CoWifeEvidence({
    required this.sharedSpouseId,
    required this.centerUnion,
    required this.targetUnion,
  });

  final PersonId sharedSpouseId;
  final UnionPeriod centerUnion;
  final UnionPeriod targetUnion;

  @override
  bool operator ==(Object other) =>
      other is CoWifeEvidence &&
      other.sharedSpouseId == sharedSpouseId &&
      other.centerUnion == centerUnion &&
      other.targetUnion == targetUnion;

  @override
  int get hashCode => Object.hash(sharedSpouseId, centerUnion, targetUnion);

  @override
  String toString() =>
      'CoWifeEvidence(${sharedSpouseId.value}, ${centerUnion.id.value}, '
      '${targetUnion.id.value})';
}

/// Evidence for a relation currently carried only by a user declaration.
///
/// The claim itself keeps the perspective owner, relative, relation type,
/// source and verification status. No intermediate person or path is invented;
/// when confirmed evidence later supports the claim the derived evidence is
/// kept and the claim is retained in [RelationMeaning.claims] as a source.
final class ClaimEvidence extends RelationEvidence {
  const ClaimEvidence({required this.claim});

  final RelationClaim claim;

  @override
  bool operator ==(Object other) =>
      other is ClaimEvidence && other.claim == claim;

  @override
  int get hashCode => claim.hashCode;

  @override
  String toString() =>
      'ClaimEvidence(${claim.id.value}, ${claim.relation.name})';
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
