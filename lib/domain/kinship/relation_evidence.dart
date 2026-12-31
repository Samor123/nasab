import '../family/claim.dart';
import '../family/parent_link.dart';
import '../family/partial_date.dart';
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

/// One unordered declared-sibling bridge between two real people.
///
/// The bridge is an in-memory inference edge derived from qualified recorded
/// sibling declarations (`declared`, `verified` or `needsConfirmation`). It
/// never creates a person, parent link or placeholder parent. [firstPersonId]
/// and [secondPersonId] are kept in canonical identifier order while the path
/// evidence keeps its own oriented bridge start/end. [claimIds] are sorted and
/// unique. The bridge never depends on input claim order or declaration
/// direction.
final class DeclaredSiblingBridge {
  DeclaredSiblingBridge({
    required this.firstPersonId,
    required this.secondPersonId,
    required this.kind,
    required Iterable<ClaimId> claimIds,
  }) : claimIds = _sortedUniqueClaimIds(claimIds) {
    if (firstPersonId == secondPersonId) {
      throw ArgumentError.value(
        firstPersonId.value,
        'secondPersonId',
        'a declared sibling bridge needs two different people',
      );
    }
    if (firstPersonId.value.compareTo(secondPersonId.value) > 0) {
      throw ArgumentError.value(
        secondPersonId.value,
        'secondPersonId',
        'bridge endpoints must be in canonical identifier order',
      );
    }
    if (this.claimIds.isEmpty) {
      throw ArgumentError.value(
        claimIds,
        'claimIds',
        'a declared sibling bridge needs at least one claim source',
      );
    }
  }

  final PersonId firstPersonId;
  final PersonId secondPersonId;
  final SiblingKind kind;
  final List<ClaimId> claimIds;

  /// Whether [personId] is one of the two endpoints.
  bool connects(PersonId personId) =>
      personId == firstPersonId || personId == secondPersonId;

  /// Returns the endpoint opposite to [personId], or `null` when it is not an
  /// endpoint of this bridge.
  PersonId? otherSide(PersonId personId) {
    if (personId == firstPersonId) {
      return secondPersonId;
    }
    if (personId == secondPersonId) {
      return firstPersonId;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is DeclaredSiblingBridge &&
      other.firstPersonId == firstPersonId &&
      other.secondPersonId == secondPersonId &&
      other.kind == kind &&
      _listEquals(other.claimIds, claimIds);

  @override
  int get hashCode => Object.hash(
    firstPersonId,
    secondPersonId,
    kind,
    Object.hashAll(claimIds),
  );

  @override
  String toString() =>
      'DeclaredSiblingBridge(${firstPersonId.value} <-> '
      '${secondPersonId.value}, ${kind.name}, '
      '[${claimIds.map((ClaimId id) => id.value).join(', ')}])';
}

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

/// Evidence for a blood relation derived through one declared-sibling bridge.
///
/// The canonical path is a simple chain of real confirmed biological steps:
/// [ascendingSteps] climb from the center to [bridgeFromPersonId] (side A),
/// the unordered [bridge] crosses to [bridgeToPersonId] (side B), then
/// [descendingSteps] descend to the target. No placeholder person, parent link
/// or symbolic identifier exists; the bridge carries only a canonical pair of
/// real people, the structural sibling kind and the sorted source claim ids.
/// No display name or localized phrase is stored here.
final class ClaimDerivedLineageEvidence extends RelationEvidence {
  ClaimDerivedLineageEvidence({
    required Iterable<LineageStep> ascendingSteps,
    required this.bridgeFromPersonId,
    required this.bridgeToPersonId,
    required this.bridge,
    required Iterable<LineageStep> descendingSteps,
  }) : ascendingSteps = List<LineageStep>.unmodifiable(ascendingSteps),
       descendingSteps = List<LineageStep>.unmodifiable(descendingSteps) {
    _validate();
  }

  final List<LineageStep> ascendingSteps;
  final PersonId bridgeFromPersonId;
  final PersonId bridgeToPersonId;
  final DeclaredSiblingBridge bridge;
  final List<LineageStep> descendingSteps;

  SiblingKind get bridgeKind => bridge.kind;

  List<ClaimId> get bridgeClaimIds => bridge.claimIds;

  int get realAscentLength => ascendingSteps.length;

  int get realDescentLength => descendingSteps.length;

  /// Lineage distance where the bridge counts as two generation steps.
  int get distance => realAscentLength + 2 + realDescentLength;

  void _validate() {
    if (bridgeFromPersonId == bridgeToPersonId) {
      throw ArgumentError.value(
        bridgeToPersonId.value,
        'bridgeToPersonId',
        'bridge endpoints must be different people',
      );
    }
    final bool sameEndpoints =
        (bridgeFromPersonId == bridge.firstPersonId &&
            bridgeToPersonId == bridge.secondPersonId) ||
        (bridgeFromPersonId == bridge.secondPersonId &&
            bridgeToPersonId == bridge.firstPersonId);
    if (!sameEndpoints) {
      throw ArgumentError.value(
        '${bridgeFromPersonId.value}->${bridgeToPersonId.value}',
        'bridge',
        'oriented bridge endpoints must match the bridge pair',
      );
    }
    final List<PersonId> ascentPeople = <PersonId>[];
    for (int index = 0; index < ascendingSteps.length; index++) {
      final LineageStep step = ascendingSteps[index];
      if (step.direction != LineageStepDirection.toParent) {
        throw ArgumentError.value(
          step,
          'ascendingSteps',
          'ascending steps must move to a parent',
        );
      }
      if (index == 0) {
        ascentPeople.add(step.link.childId);
      } else if (ascendingSteps[index - 1].link.parentId != step.link.childId) {
        throw ArgumentError.value(
          step,
          'ascendingSteps',
          'ascending steps must connect end to end',
        );
      }
      ascentPeople.add(step.link.parentId);
    }
    if (ascendingSteps.isNotEmpty &&
        ascendingSteps.last.link.parentId != bridgeFromPersonId) {
      throw ArgumentError.value(
        bridgeFromPersonId.value,
        'bridgeFromPersonId',
        'ascending steps must end at the bridge start person',
      );
    }
    _requireDistinct(ascentPeople, 'ascendingSteps');

    final List<PersonId> descentPeople = <PersonId>[bridgeToPersonId];
    for (int index = 0; index < descendingSteps.length; index++) {
      final LineageStep step = descendingSteps[index];
      if (step.direction != LineageStepDirection.toChild) {
        throw ArgumentError.value(
          step,
          'descendingSteps',
          'descending steps must move to a child',
        );
      }
      final PersonId expectedParent = index == 0
          ? bridgeToPersonId
          : descendingSteps[index - 1].link.childId;
      if (step.link.parentId != expectedParent) {
        throw ArgumentError.value(
          step,
          'descendingSteps',
          'descending steps must connect end to end from the bridge end',
        );
      }
      descentPeople.add(step.link.childId);
    }
    _requireDistinct(descentPeople, 'descendingSteps');

    final List<PersonId> ascentChain = ascendingSteps.isEmpty
        ? <PersonId>[bridgeFromPersonId]
        : ascentPeople;
    final Set<PersonId> overlap = ascentChain.toSet()
      ..retainAll(descentPeople.toSet());
    if (overlap.isNotEmpty) {
      throw ArgumentError.value(
        overlap.map((PersonId id) => id.value).join(', '),
        'descendingSteps',
        'a claim-derived path must not repeat a person',
      );
    }
  }

  static void _requireDistinct(List<PersonId> people, String name) {
    final Set<PersonId> seen = <PersonId>{};
    for (final PersonId personId in people) {
      if (!seen.add(personId)) {
        throw ArgumentError.value(
          personId.value,
          name,
          'a claim-derived path must not repeat a person',
        );
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ClaimDerivedLineageEvidence &&
      _listEquals(other.ascendingSteps, ascendingSteps) &&
      other.bridgeFromPersonId == bridgeFromPersonId &&
      other.bridgeToPersonId == bridgeToPersonId &&
      other.bridge == bridge &&
      _listEquals(other.descendingSteps, descendingSteps);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(ascendingSteps),
    bridgeFromPersonId,
    bridgeToPersonId,
    bridge,
    Object.hashAll(descendingSteps),
  );

  @override
  String toString() {
    final String up = ascendingSteps
        .map((LineageStep step) => step.toString())
        .join(' -> ');
    final String down = descendingSteps
        .map((LineageStep step) => step.toString())
        .join(' -> ');
    return 'ClaimDerivedLineageEvidence(up: [$up], '
        '${bridgeFromPersonId.value} ~ ${bridgeToPersonId.value} '
        '${bridge.kind.name} [${bridge.claimIds.map((ClaimId id) => id.value).join(', ')}], '
        'down: [$down])';
  }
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

/// Evidence that the target is the spouse's parent (father or mother): a
/// current union between the center and the spouse, plus the confirmed
/// biological link proving the spouse's parent is the target.
final class SpouseParentEvidence extends RelationEvidence {
  SpouseParentEvidence({
    required this.spouseId,
    required this.union,
    required this.parentLink,
  });

  final PersonId spouseId;
  final UnionPeriod union;
  final ParentLink parentLink;

  @override
  bool operator ==(Object other) =>
      other is SpouseParentEvidence &&
      other.spouseId == spouseId &&
      other.union == union &&
      other.parentLink == parentLink;

  @override
  int get hashCode => Object.hash(spouseId, union, parentLink);

  @override
  String toString() =>
      'SpouseParentEvidence(${spouseId.value}, ${union.id.value})';
}

/// Evidence that the target is a confirmed biological sibling of the center's
/// spouse: a current union between the center and the spouse, plus the sibling
/// proof between the spouse and the target.
final class SpouseSiblingEvidence extends RelationEvidence {
  SpouseSiblingEvidence({
    required this.spouseId,
    required this.union,
    required this.siblingId,
    required this.siblingEvidence,
  });

  final PersonId spouseId;
  final UnionPeriod union;
  final PersonId siblingId;
  final SiblingEvidence siblingEvidence;

  @override
  bool operator ==(Object other) =>
      other is SpouseSiblingEvidence &&
      other.spouseId == spouseId &&
      other.union == union &&
      other.siblingId == siblingId &&
      other.siblingEvidence == siblingEvidence;

  @override
  int get hashCode => Object.hash(spouseId, union, siblingId, siblingEvidence);

  @override
  String toString() =>
      'SpouseSiblingEvidence(${spouseId.value}, ${siblingId.value}, ${union.id.value})';
}

/// Evidence that the target is the spouse of the center's confirmed parent: the
/// parent link proving the center's parent, plus the union between that parent
/// and the target.
final class ParentSpouseEvidence extends RelationEvidence {
  ParentSpouseEvidence({
    required this.parentId,
    required this.parentLink,
    required this.union,
  });

  final PersonId parentId;
  final ParentLink parentLink;
  final UnionPeriod union;

  @override
  bool operator ==(Object other) =>
      other is ParentSpouseEvidence &&
      other.parentId == parentId &&
      other.parentLink == parentLink &&
      other.union == union;

  @override
  int get hashCode => Object.hash(parentId, parentLink, union);

  @override
  String toString() =>
      'ParentSpouseEvidence(${parentId.value}, ${union.id.value})';
}

/// Evidence that the target is a step-child of the center: the center's current
/// union with the target's confirmed parent, plus the parent link proving that
/// parent-child tie.
final class StepChildEvidence extends RelationEvidence {
  StepChildEvidence({
    required this.spouseId,
    required this.union,
    required this.childLink,
  });

  final PersonId spouseId;
  final UnionPeriod union;
  final ParentLink childLink;

  @override
  bool operator ==(Object other) =>
      other is StepChildEvidence &&
      other.spouseId == spouseId &&
      other.union == union &&
      other.childLink == childLink;

  @override
  int get hashCode => Object.hash(spouseId, union, childLink);

  @override
  String toString() =>
      'StepChildEvidence(${spouseId.value}, ${union.id.value})';
}

/// Evidence that the target is the spouse of the center's grandchild: the
/// lineage path proving the grandchild, plus the current union between that
/// grandchild and the target.
final class GrandchildSpouseEvidence extends RelationEvidence {
  GrandchildSpouseEvidence({
    required this.grandchildId,
    required this.lineage,
    required this.union,
  });

  final PersonId grandchildId;
  final LineagePathEvidence lineage;
  final UnionPeriod union;

  @override
  bool operator ==(Object other) =>
      other is GrandchildSpouseEvidence &&
      other.grandchildId == grandchildId &&
      other.lineage == lineage &&
      other.union == union;

  @override
  int get hashCode => Object.hash(grandchildId, lineage, union);

  @override
  String toString() =>
      'GrandchildSpouseEvidence(${grandchildId.value}, ${union.id.value})';
}

/// Evidence that the target is a grandparent of the center's spouse: the
/// center's union with the spouse, the spouse's parent link, and the parent
/// link from that parent to the target.
final class SpouseGrandparentEvidence extends RelationEvidence {
  SpouseGrandparentEvidence({
    required this.spouseId,
    required this.union,
    required this.parentLink,
    required this.grandparentLink,
  });

  final PersonId spouseId;
  final UnionPeriod union;
  final ParentLink parentLink;
  final ParentLink grandparentLink;

  @override
  bool operator ==(Object other) =>
      other is SpouseGrandparentEvidence &&
      other.spouseId == spouseId &&
      other.union == union &&
      other.parentLink == parentLink &&
      other.grandparentLink == grandparentLink;

  @override
  int get hashCode => Object.hash(spouseId, union, parentLink, grandparentLink);

  @override
  String toString() =>
      'SpouseGrandparentEvidence(${spouseId.value}, ${union.id.value})';
}

/// Evidence that two people share at least one confirmed biological child and
/// had an irrevocably ended marriage (T04 mother/father of my children).
final class SharedChildrenEvidence extends RelationEvidence {
  SharedChildrenEvidence({
    required this.union,
    required Iterable<ParentLink> centerChildLinks,
    required Iterable<ParentLink> targetChildLinks,
  }) : centerChildLinks = List<ParentLink>.unmodifiable(
         centerChildLinks.toList()..sort(_compareParentLinks),
       ),
       targetChildLinks = List<ParentLink>.unmodifiable(
         targetChildLinks.toList()..sort(_compareParentLinks),
       );

  final UnionPeriod union;
  final List<ParentLink> centerChildLinks;
  final List<ParentLink> targetChildLinks;

  List<PersonId> get childIds {
    final Set<PersonId> ids = <PersonId>{
      for (final ParentLink link in centerChildLinks) link.childId,
    };
    final List<PersonId> sorted = ids.toList()
      ..sort((PersonId a, PersonId b) => a.value.compareTo(b.value));
    return List<PersonId>.unmodifiable(sorted);
  }

  @override
  bool operator ==(Object other) =>
      other is SharedChildrenEvidence &&
      other.union == union &&
      _listEquals(other.centerChildLinks, centerChildLinks) &&
      _listEquals(other.targetChildLinks, targetChildLinks);

  @override
  int get hashCode => Object.hash(
    union,
    Object.hashAll(centerChildLinks),
    Object.hashAll(targetChildLinks),
  );

  @override
  String toString() =>
      'SharedChildrenEvidence(${union.id.value}, ${childIds.length} children)';
}

/// Direction of a confirmed foster parent link.
enum FosterLinkDirection {
  targetIsFosterParentOfCenter,
  centerIsFosterParentOfTarget,
}

/// Evidence of a confirmed foster parent link. It never establishes lineage,
/// siblinghood, mahram status or a composed lineage path.
final class FosterLinkEvidence extends RelationEvidence {
  const FosterLinkEvidence({required this.link, required this.direction});

  final ParentLink link;
  final FosterLinkDirection direction;

  @override
  bool operator ==(Object other) =>
      other is FosterLinkEvidence &&
      other.link == link &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(link, direction);

  @override
  String toString() =>
      'FosterLinkEvidence(${link.parentId.value} -> ${link.childId.value})';
}

/// Kind of one logical step in a composed confirmed path.
enum ComposedPathStepKind {
  /// Moves from a child up to one of their parents.
  toParent,

  /// Moves from a parent down to one of their children.
  toChild,

  /// Moves across an explicit current union between two spouses.
  spouse,

  /// Moves between two confirmed biological siblings through a shared parent.
  sibling,
}

/// One logical step of a [ComposedPathEvidence].
///
/// The step stores identifiers and record references only, never display names
/// or formatted phrases. Parent steps keep their [ParentLink], spouse steps
/// keep their current [UnionPeriod], and sibling steps keep the verified
/// [SiblingEvidence] built from the two consecutive parent edges.
final class ComposedPathStep {
  const ComposedPathStep({
    required this.kind,
    required this.fromPersonId,
    required this.toPersonId,
    this.parentLink,
    this.union,
    this.siblingEvidence,
  }) : assert(
         kind == ComposedPathStepKind.sibling || fromPersonId != toPersonId,
         'a step may not loop to the same person',
       );

  final ComposedPathStepKind kind;
  final PersonId fromPersonId;
  final PersonId toPersonId;
  final ParentLink? parentLink;
  final UnionPeriod? union;
  final SiblingEvidence? siblingEvidence;

  @override
  bool operator ==(Object other) =>
      other is ComposedPathStep &&
      other.kind == kind &&
      other.fromPersonId == fromPersonId &&
      other.toPersonId == toPersonId &&
      other.parentLink == parentLink &&
      other.union == union &&
      other.siblingEvidence == siblingEvidence;

  @override
  int get hashCode => Object.hash(
    kind,
    fromPersonId,
    toPersonId,
    parentLink,
    union,
    siblingEvidence,
  );

  @override
  String toString() {
    final String support = switch (kind) {
      ComposedPathStepKind.toParent || ComposedPathStepKind.toChild =>
        parentLink == null
            ? 'no-link'
            : '${parentLink!.role.name}:${parentLink!.parentId.value}->'
                  '${parentLink!.childId.value}',
      ComposedPathStepKind.spouse =>
        union == null ? 'no-union' : union!.id.value,
      ComposedPathStepKind.sibling =>
        siblingEvidence == null
            ? 'no-sibling'
            : '${siblingEvidence!.kind.name}:'
                  '${siblingEvidence!.sharedParentIds.map((PersonId id) => id.value).join(',')}',
    };
    return 'ComposedPathStep(${kind.name}, ${fromPersonId.value} -> '
        '${toPersonId.value}, $support)';
  }
}

/// Evidence for [RelationCode.composedPath]: one deterministic confirmed route
/// composed from biological parentage and current explicit unions.
///
/// The route never uses claims, adoptive/foster/provisional/under-review links
/// or non-current marriages. Its logical steps may collapse two consecutive
/// biological parent steps through one shared parent into a verified sibling
/// step. No display name or localized phrase is stored here.
final class ComposedPathEvidence extends RelationEvidence {
  ComposedPathEvidence({required Iterable<ComposedPathStep> steps})
    : steps = List<ComposedPathStep>.unmodifiable(steps) {
    if (this.steps.isEmpty) {
      throw ArgumentError.value(
        steps,
        'steps',
        'a composed path needs at least one step',
      );
    }
    for (int index = 1; index < this.steps.length; index++) {
      if (this.steps[index - 1].toPersonId != this.steps[index].fromPersonId) {
        throw ArgumentError.value(
          steps,
          'steps',
          'composed path steps must connect end to end',
        );
      }
    }
  }

  final List<ComposedPathStep> steps;

  PersonId get centerId => steps.first.fromPersonId;
  PersonId get targetId => steps.last.toPersonId;

  @override
  bool operator ==(Object other) =>
      other is ComposedPathEvidence && _listEquals(other.steps, steps);

  @override
  int get hashCode => Object.hashAll(steps);

  @override
  String toString() {
    final String stepsText = steps
        .map((ComposedPathStep step) => step.toString())
        .join(' | ');
    return 'ComposedPathEvidence(${centerId.value} -> ${targetId.value}, '
        '$stepsText)';
  }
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

/// Deterministic canonical order of relation evidences.
///
/// Evidences are grouped by kind first (direct lineage, sibling, lineage path,
/// spouse, sibling spouse, child spouse, compound affinity, co-wife, claim).
/// Within one kind the underlying records are compared field by field, so
/// sorting never depends on input order of people, links, unions or claims.
/// This is the order used to merge repeated proofs of one meaning and to pick
/// its primary evidence.
int compareRelationEvidence(RelationEvidence first, RelationEvidence second) {
  if (identical(first, second) || first == second) {
    return 0;
  }
  final int typeOrder = _evidenceTypeOrder(first)
      .compareTo(_evidenceTypeOrder(second));
  if (typeOrder != 0) {
    return typeOrder;
  }
  if (first is DirectLineageEvidence && second is DirectLineageEvidence) {
    final int order = first.direction.index.compareTo(second.direction.index);
    if (order != 0) {
      return order;
    }
    return _compareParentLinks(first.link, second.link);
  }
  if (first is SiblingEvidence && second is SiblingEvidence) {
    int order = first.kind.index.compareTo(second.kind.index);
    if (order != 0) {
      return order;
    }
    order = _comparePersonIdLists(
      first.sharedParentIds,
      second.sharedParentIds,
    );
    if (order != 0) {
      return order;
    }
    order = _compareParentLinkLists(
      first.centerParentLinks,
      second.centerParentLinks,
    );
    if (order != 0) {
      return order;
    }
    return _compareParentLinkLists(
      first.targetParentLinks,
      second.targetParentLinks,
    );
  }
  if (first is LineagePathEvidence && second is LineagePathEvidence) {
    return _compareStepLists(first.steps, second.steps);
  }
  if (first is ClaimDerivedLineageEvidence &&
      second is ClaimDerivedLineageEvidence) {
    int order = _compareStepLists(first.ascendingSteps, second.ascendingSteps);
    if (order != 0) {
      return order;
    }
    order = _comparePersonIds(
      first.bridgeFromPersonId,
      second.bridgeFromPersonId,
    );
    if (order != 0) {
      return order;
    }
    order = _comparePersonIds(first.bridgeToPersonId, second.bridgeToPersonId);
    if (order != 0) {
      return order;
    }
    order = _compareDeclaredSiblingBridges(first.bridge, second.bridge);
    if (order != 0) {
      return order;
    }
    return _compareStepLists(first.descendingSteps, second.descendingSteps);
  }
  if (first is SpouseEvidence && second is SpouseEvidence) {
    return _compareUnions(first.union, second.union);
  }
  if (first is SiblingSpouseEvidence && second is SiblingSpouseEvidence) {
    int order = _compareUnions(first.union, second.union);
    if (order != 0) {
      return order;
    }
    order = _comparePersonIds(first.siblingId, second.siblingId);
    if (order != 0) {
      return order;
    }
    return compareRelationEvidence(
      first.siblingEvidence,
      second.siblingEvidence,
    );
  }
  if (first is ChildSpouseEvidence && second is ChildSpouseEvidence) {
    int order = _compareUnions(first.union, second.union);
    if (order != 0) {
      return order;
    }
    order = _comparePersonIds(first.childId, second.childId);
    if (order != 0) {
      return order;
    }
    return compareRelationEvidence(first.childLineage, second.childLineage);
  }
  if (first is SpousesSiblingSpouseEvidence &&
      second is SpousesSiblingSpouseEvidence) {
    int order = _compareUnions(first.centerUnion, second.centerUnion);
    if (order != 0) {
      return order;
    }
    order = _compareUnions(first.siblingUnion, second.siblingUnion);
    if (order != 0) {
      return order;
    }
    order = _comparePersonIds(first.spouseId, second.spouseId);
    if (order != 0) {
      return order;
    }
    order = _comparePersonIds(first.spouseSiblingId, second.spouseSiblingId);
    if (order != 0) {
      return order;
    }
    return compareRelationEvidence(
      first.spouseSiblingEvidence,
      second.spouseSiblingEvidence,
    );
  }
  if (first is CoWifeEvidence && second is CoWifeEvidence) {
    int order = _compareUnions(first.centerUnion, second.centerUnion);
    if (order != 0) {
      return order;
    }
    order = _compareUnions(first.targetUnion, second.targetUnion);
    if (order != 0) {
      return order;
    }
    return _comparePersonIds(first.sharedSpouseId, second.sharedSpouseId);
  }
  if (first is SpouseParentEvidence && second is SpouseParentEvidence) {
    int order = _comparePersonIds(first.spouseId, second.spouseId);
    if (order != 0) return order;
    order = _compareUnions(first.union, second.union);
    if (order != 0) return order;
    return _compareParentLinks(first.parentLink, second.parentLink);
  }
  if (first is SpouseSiblingEvidence && second is SpouseSiblingEvidence) {
    int order = _comparePersonIds(first.spouseId, second.spouseId);
    if (order != 0) return order;
    order = _comparePersonIds(first.siblingId, second.siblingId);
    if (order != 0) return order;
    order = _compareUnions(first.union, second.union);
    if (order != 0) return order;
    return compareRelationEvidence(
      first.siblingEvidence,
      second.siblingEvidence,
    );
  }
  if (first is ParentSpouseEvidence && second is ParentSpouseEvidence) {
    int order = _comparePersonIds(first.parentId, second.parentId);
    if (order != 0) return order;
    order = _compareParentLinks(first.parentLink, second.parentLink);
    if (order != 0) return order;
    return _compareUnions(first.union, second.union);
  }
  if (first is StepChildEvidence && second is StepChildEvidence) {
    int order = _comparePersonIds(first.spouseId, second.spouseId);
    if (order != 0) return order;
    order = _compareUnions(first.union, second.union);
    if (order != 0) return order;
    return _compareParentLinks(first.childLink, second.childLink);
  }
  if (first is GrandchildSpouseEvidence && second is GrandchildSpouseEvidence) {
    int order = _comparePersonIds(first.grandchildId, second.grandchildId);
    if (order != 0) return order;
    order = _compareUnions(first.union, second.union);
    if (order != 0) return order;
    return _compareStepLists(first.lineage.steps, second.lineage.steps);
  }
  if (first is SpouseGrandparentEvidence &&
      second is SpouseGrandparentEvidence) {
    int order = _comparePersonIds(first.spouseId, second.spouseId);
    if (order != 0) return order;
    order = _compareUnions(first.union, second.union);
    if (order != 0) return order;
    order = _compareParentLinks(first.parentLink, second.parentLink);
    if (order != 0) return order;
    return _compareParentLinks(first.grandparentLink, second.grandparentLink);
  }
  if (first is SharedChildrenEvidence && second is SharedChildrenEvidence) {
    int order = _compareUnions(first.union, second.union);
    if (order != 0) return order;
    order = _compareParentLinkLists(
      first.centerChildLinks,
      second.centerChildLinks,
    );
    if (order != 0) return order;
    return _compareParentLinkLists(
      first.targetChildLinks,
      second.targetChildLinks,
    );
  }
  if (first is FosterLinkEvidence && second is FosterLinkEvidence) {
    int order = first.direction.index.compareTo(second.direction.index);
    if (order != 0) return order;
    return _compareParentLinks(first.link, second.link);
  }
  if (first is ClaimEvidence && second is ClaimEvidence) {
    return _compareClaims(first.claim, second.claim);
  }
  if (first is ComposedPathEvidence && second is ComposedPathEvidence) {
    return _compareComposedStepLists(first.steps, second.steps);
  }
  return 0;
}

int _evidenceTypeOrder(RelationEvidence evidence) => switch (evidence) {
  DirectLineageEvidence() => 0,
  SiblingEvidence() => 1,
  LineagePathEvidence() => 2,
  ClaimDerivedLineageEvidence() => 3,
  SpouseEvidence() => 4,
  SiblingSpouseEvidence() => 5,
  ChildSpouseEvidence() => 6,
  SpousesSiblingSpouseEvidence() => 7,
  CoWifeEvidence() => 8,
  SpouseParentEvidence() => 9,
  SpouseSiblingEvidence() => 10,
  ParentSpouseEvidence() => 11,
  StepChildEvidence() => 12,
  GrandchildSpouseEvidence() => 13,
  SpouseGrandparentEvidence() => 14,
  SharedChildrenEvidence() => 15,
  FosterLinkEvidence() => 16,
  ClaimEvidence() => 17,
  ComposedPathEvidence() => 18,
};

int _comparePersonIds(PersonId first, PersonId second) =>
    first.value.compareTo(second.value);

int _compareClaimIds(ClaimId first, ClaimId second) =>
    first.value.compareTo(second.value);

int _compareClaimIdLists(List<ClaimId> first, List<ClaimId> second) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = _compareClaimIds(first[index], second[index]);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}

int _compareDeclaredSiblingBridges(
  DeclaredSiblingBridge first,
  DeclaredSiblingBridge second,
) {
  int order = _comparePersonIds(first.firstPersonId, second.firstPersonId);
  if (order != 0) {
    return order;
  }
  order = _comparePersonIds(first.secondPersonId, second.secondPersonId);
  if (order != 0) {
    return order;
  }
  order = first.kind.index.compareTo(second.kind.index);
  if (order != 0) {
    return order;
  }
  return _compareClaimIdLists(first.claimIds, second.claimIds);
}

List<ClaimId> _sortedUniqueClaimIds(Iterable<ClaimId> claimIds) {
  final List<ClaimId> sorted = claimIds.toSet().toList()
    ..sort(_compareClaimIds);
  return List<ClaimId>.unmodifiable(sorted);
}

int _comparePersonIdLists(List<PersonId> first, List<PersonId> second) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = _comparePersonIds(first[index], second[index]);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}

int _compareParentLinks(ParentLink first, ParentLink second) {
  int order = first.role.index.compareTo(second.role.index);
  if (order != 0) {
    return order;
  }
  order = _comparePersonIds(first.parentId, second.parentId);
  if (order != 0) {
    return order;
  }
  order = _comparePersonIds(first.childId, second.childId);
  if (order != 0) {
    return order;
  }
  order = first.type.index.compareTo(second.type.index);
  if (order != 0) {
    return order;
  }
  return first.status.index.compareTo(second.status.index);
}

int _compareParentLinkLists(List<ParentLink> first, List<ParentLink> second) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = _compareParentLinks(first[index], second[index]);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}

int _compareSteps(LineageStep first, LineageStep second) {
  int order = first.direction.index.compareTo(second.direction.index);
  if (order != 0) {
    return order;
  }
  return _compareParentLinks(first.link, second.link);
}

int _compareStepLists(List<LineageStep> first, List<LineageStep> second) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = _compareSteps(first[index], second[index]);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}

int _compareUnions(UnionPeriod first, UnionPeriod second) {
  int order = first.id.value.compareTo(second.id.value);
  if (order != 0) {
    return order;
  }
  order = _comparePersonIds(first.personAId, second.personAId);
  if (order != 0) {
    return order;
  }
  order = _comparePersonIds(first.personBId, second.personBId);
  if (order != 0) {
    return order;
  }
  order = first.state.index.compareTo(second.state.index);
  if (order != 0) {
    return order;
  }
  order = _compareDates(first.start, second.start);
  if (order != 0) {
    return order;
  }
  return _compareDates(first.end, second.end);
}

int _compareDates(PartialDate? first, PartialDate? second) {
  if (first == null && second == null) {
    return 0;
  }
  if (first == null) {
    return -1;
  }
  if (second == null) {
    return 1;
  }
  int order = first.calendar.index.compareTo(second.calendar.index);
  if (order != 0) {
    return order;
  }
  order = first.year.compareTo(second.year);
  if (order != 0) {
    return order;
  }
  order = (first.month ?? 0).compareTo(second.month ?? 0);
  if (order != 0) {
    return order;
  }
  order = (first.day ?? 0).compareTo(second.day ?? 0);
  if (order != 0) {
    return order;
  }
  order = (first.isApproximate ? 1 : 0).compareTo(second.isApproximate ? 1 : 0);
  if (order != 0) {
    return order;
  }
  return (first.rawValue ?? '').compareTo(second.rawValue ?? '');
}

int _compareComposedSteps(ComposedPathStep first, ComposedPathStep second) {
  int order = first.kind.index.compareTo(second.kind.index);
  if (order != 0) return order;
  order = _comparePersonIds(first.fromPersonId, second.fromPersonId);
  if (order != 0) return order;
  order = _comparePersonIds(first.toPersonId, second.toPersonId);
  if (order != 0) return order;
  final ParentLink? firstLink = first.parentLink;
  final ParentLink? secondLink = second.parentLink;
  if (firstLink != null && secondLink != null) {
    order = _compareParentLinks(firstLink, secondLink);
    if (order != 0) return order;
  } else if (firstLink != null) {
    return 1;
  } else if (secondLink != null) {
    return -1;
  }
  final UnionPeriod? firstUnion = first.union;
  final UnionPeriod? secondUnion = second.union;
  if (firstUnion != null && secondUnion != null) {
    order = _compareUnions(firstUnion, secondUnion);
    if (order != 0) return order;
  } else if (firstUnion != null) {
    return 1;
  } else if (secondUnion != null) {
    return -1;
  }
  final SiblingEvidence? firstSibling = first.siblingEvidence;
  final SiblingEvidence? secondSibling = second.siblingEvidence;
  if (firstSibling != null && secondSibling != null) {
    return compareRelationEvidence(firstSibling, secondSibling);
  }
  if (firstSibling != null) return 1;
  if (secondSibling != null) return -1;
  return 0;
}

int _compareComposedStepLists(
  List<ComposedPathStep> first,
  List<ComposedPathStep> second,
) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = _compareComposedSteps(first[index], second[index]);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}

int _compareClaims(RelationClaim first, RelationClaim second) {
  int order = first.id.value.compareTo(second.id.value);
  if (order != 0) {
    return order;
  }
  order = _comparePersonIds(first.subjectId, second.subjectId);
  if (order != 0) {
    return order;
  }
  order = _comparePersonIds(first.relativeId, second.relativeId);
  if (order != 0) {
    return order;
  }
  order = first.relation.index.compareTo(second.relation.index);
  if (order != 0) {
    return order;
  }
  order = first.source.index.compareTo(second.source.index);
  if (order != 0) {
    return order;
  }
  return first.status.index.compareTo(second.status.index);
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
