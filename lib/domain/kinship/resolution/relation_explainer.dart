import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../../family/union_period.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';

/// Kind of one directed step along a relation explanation chain.
enum RelationExplanationStepKind {
  /// Moves from a child up to one of their parents.
  toParent,

  /// Moves from a parent down to one of their children.
  toChild,

  /// Moves across an explicit union record between two spouses.
  spouse,

  /// Fallback direct sibling edge when no shared parent link is available.
  sibling,

  /// Crosses a declared-sibling bridge between two real people without a
  /// confirmed shared parent. No placeholder person or fake edge is created.
  claimSibling,
}

/// One directed step of a relation explanation from [fromPersonId] to
/// [toPersonId], carrying the record that proves the step.
///
/// Parent-child steps keep their [parentLink], spouse steps keep their
/// [union], and a sibling fallback keeps its [siblingEvidence]. No Arabic or
/// English label is stored here; formatting belongs to a later layer.
class RelationExplanationStep {
  const RelationExplanationStep({
    required this.fromPersonId,
    required this.toPersonId,
    required this.kind,
    this.parentLink,
    this.union,
    this.siblingEvidence,
  });

  final PersonId fromPersonId;
  final PersonId toPersonId;
  final RelationExplanationStepKind kind;
  final ParentLink? parentLink;
  final UnionPeriod? union;
  final SiblingEvidence? siblingEvidence;

  @override
  bool operator ==(Object other) =>
      other is RelationExplanationStep &&
      other.fromPersonId == fromPersonId &&
      other.toPersonId == toPersonId &&
      other.kind == kind &&
      other.parentLink == parentLink &&
      other.union == union &&
      other.siblingEvidence == siblingEvidence;

  @override
  int get hashCode => Object.hash(
    fromPersonId,
    toPersonId,
    kind,
    parentLink,
    union,
    siblingEvidence,
  );

  @override
  String toString() =>
      'RelationExplanationStep(${fromPersonId.value} -${kind.name}-> '
      '${toPersonId.value})';
}

/// One independent explanation path for a proven relation meaning.
///
/// [evidence] is the proof this explanation was built from. [steps] is the
/// ordered chain from [centerId] to [targetId]; it is empty for a
/// declaration-only [ClaimEvidence] because no intermediate path may be
/// invented for a claim. Each merged evidence of a meaning keeps its own
/// explanation, so two distinct proofs remain independently inspectable even
/// when they collapse into one meaning.
class RelationExplanation {
  RelationExplanation({
    required this.centerId,
    required this.targetId,
    required this.code,
    required this.evidence,
    Iterable<RelationExplanationStep> steps = const <RelationExplanationStep>[],
  }) : steps = List<RelationExplanationStep>.unmodifiable(steps);

  final PersonId centerId;
  final PersonId targetId;
  final RelationCode code;
  final RelationEvidence evidence;
  final List<RelationExplanationStep> steps;

  /// Whether this explanation carries a traced chain of steps.
  bool get hasSteps => steps.isNotEmpty;

  /// Whether the relation rests on a user declaration alone.
  bool get isClaimOnly => evidence is ClaimEvidence;

  /// Whether this explanation uses a declared-sibling bridge in memory.
  bool get isClaimDerived => evidence is ClaimDerivedLineageEvidence;

  @override
  bool operator ==(Object other) =>
      other is RelationExplanation &&
      other.centerId == centerId &&
      other.targetId == targetId &&
      other.code == code &&
      other.evidence == evidence &&
      _listEquals(other.steps, steps);

  @override
  int get hashCode =>
      Object.hash(centerId, targetId, code, evidence, Object.hashAll(steps));

  @override
  String toString() =>
      'RelationExplanation(${code.code}: ${centerId.value} -> '
      '${targetId.value}, ${steps.length} steps)';
}

/// Builds independent structured explanation chains from relation evidences.
class RelationExplainer {
  const RelationExplainer();

  /// Returns one explanation per evidence of [meaning], in the meaning's
  /// deterministic evidence order. Unproven meanings have no explanations.
  List<RelationExplanation> explain({
    required RelationMeaning meaning,
    required PersonId centerId,
    required PersonId targetId,
  }) {
    if (!meaning.isProven) {
      return const <RelationExplanation>[];
    }
    return List<RelationExplanation>.unmodifiable(<RelationExplanation>[
      for (final RelationEvidence evidence in meaning.evidences)
        RelationExplanation(
          centerId: centerId,
          targetId: targetId,
          code: meaning.code,
          evidence: evidence,
          steps: _stepsFor(centerId, targetId, evidence),
        ),
    ]);
  }
}

List<RelationExplanationStep> _stepsFor(
  PersonId centerId,
  PersonId targetId,
  RelationEvidence evidence,
) {
  if (evidence is ClaimEvidence) {
    return const <RelationExplanationStep>[];
  }
  if (evidence is DirectLineageEvidence) {
    return <RelationExplanationStep>[_directStep(centerId, evidence)];
  }
  if (evidence is SiblingEvidence) {
    return _siblingSteps(centerId, targetId, evidence);
  }
  if (evidence is LineagePathEvidence) {
    final List<RelationExplanationStep> steps = <RelationExplanationStep>[];
    PersonId current = centerId;
    for (final LineageStep step in evidence.steps) {
      final ParentLink link = step.link;
      if (step.direction == LineageStepDirection.toParent) {
        steps.add(
          RelationExplanationStep(
            fromPersonId: current,
            toPersonId: link.parentId,
            kind: RelationExplanationStepKind.toParent,
            parentLink: link,
          ),
        );
        current = link.parentId;
      } else {
        steps.add(
          RelationExplanationStep(
            fromPersonId: current,
            toPersonId: link.childId,
            kind: RelationExplanationStepKind.toChild,
            parentLink: link,
          ),
        );
        current = link.childId;
      }
    }
    return steps;
  }
  if (evidence is ClaimDerivedLineageEvidence) {
    final List<RelationExplanationStep> steps = <RelationExplanationStep>[];
    PersonId current = centerId;
    for (final LineageStep step in evidence.ascendingSteps) {
      final ParentLink link = step.link;
      steps.add(
        RelationExplanationStep(
          fromPersonId: current,
          toPersonId: link.parentId,
          kind: RelationExplanationStepKind.toParent,
          parentLink: link,
        ),
      );
      current = link.parentId;
    }
    steps.add(
      RelationExplanationStep(
        fromPersonId: evidence.bridgeFromPersonId,
        toPersonId: evidence.bridgeToPersonId,
        kind: RelationExplanationStepKind.claimSibling,
        siblingEvidence: SiblingEvidence(
          kind: evidence.bridge.kind,
          sharedParentIds: const <PersonId>[],
          centerParentLinks: const <ParentLink>[],
          targetParentLinks: const <ParentLink>[],
        ),
      ),
    );
    current = evidence.bridgeToPersonId;
    for (final LineageStep step in evidence.descendingSteps) {
      final ParentLink link = step.link;
      steps.add(
        RelationExplanationStep(
          fromPersonId: current,
          toPersonId: link.childId,
          kind: RelationExplanationStepKind.toChild,
          parentLink: link,
        ),
      );
      current = link.childId;
    }
    return steps;
  }
  if (evidence is SpouseEvidence) {
    return <RelationExplanationStep>[
      _spouseStep(centerId, targetId, evidence.union),
    ];
  }
  if (evidence is SiblingSpouseEvidence) {
    return <RelationExplanationStep>[
      ..._siblingSteps(centerId, evidence.siblingId, evidence.siblingEvidence),
      _spouseStep(evidence.siblingId, targetId, evidence.union),
    ];
  }
  if (evidence is ChildSpouseEvidence) {
    return <RelationExplanationStep>[
      _directStep(centerId, evidence.childLineage),
      _spouseStep(evidence.childId, targetId, evidence.union),
    ];
  }
  if (evidence is SpouseParentEvidence) {
    final PersonId parentId = evidence.parentLink.parentId;
    return <RelationExplanationStep>[
      _spouseStep(centerId, evidence.spouseId, evidence.union),
      RelationExplanationStep(
        fromPersonId: evidence.spouseId,
        toPersonId: parentId,
        kind: RelationExplanationStepKind.toParent,
        parentLink: evidence.parentLink,
      ),
    ];
  }
  if (evidence is SpouseGrandparentEvidence) {
    final PersonId parentId = evidence.parentLink.parentId;
    final PersonId grandparentId = evidence.grandparentLink.parentId;
    return <RelationExplanationStep>[
      _spouseStep(centerId, evidence.spouseId, evidence.union),
      RelationExplanationStep(
        fromPersonId: evidence.spouseId,
        toPersonId: parentId,
        kind: RelationExplanationStepKind.toParent,
        parentLink: evidence.parentLink,
      ),
      RelationExplanationStep(
        fromPersonId: parentId,
        toPersonId: grandparentId,
        kind: RelationExplanationStepKind.toParent,
        parentLink: evidence.grandparentLink,
      ),
    ];
  }
  if (evidence is SpouseSiblingEvidence) {
    return <RelationExplanationStep>[
      _spouseStep(centerId, evidence.spouseId, evidence.union),
      ..._siblingSteps(
        evidence.spouseId,
        evidence.siblingId,
        evidence.siblingEvidence,
      ),
    ];
  }
  if (evidence is ParentSpouseEvidence) {
    return <RelationExplanationStep>[
      RelationExplanationStep(
        fromPersonId: centerId,
        toPersonId: evidence.parentId,
        kind: RelationExplanationStepKind.toParent,
        parentLink: evidence.parentLink,
      ),
      _spouseStep(evidence.parentId, targetId, evidence.union),
    ];
  }
  if (evidence is StepChildEvidence) {
    final PersonId childId = evidence.childLink.childId;
    return <RelationExplanationStep>[
      _spouseStep(centerId, evidence.spouseId, evidence.union),
      RelationExplanationStep(
        fromPersonId: evidence.spouseId,
        toPersonId: childId,
        kind: RelationExplanationStepKind.toChild,
        parentLink: evidence.childLink,
      ),
    ];
  }
  if (evidence is GrandchildSpouseEvidence) {
    final List<RelationExplanationStep> steps = <RelationExplanationStep>[];
    PersonId current = centerId;
    for (final LineageStep step in evidence.lineage.steps) {
      final ParentLink link = step.link;
      if (step.direction == LineageStepDirection.toParent) {
        steps.add(
          RelationExplanationStep(
            fromPersonId: current,
            toPersonId: link.parentId,
            kind: RelationExplanationStepKind.toParent,
            parentLink: link,
          ),
        );
        current = link.parentId;
      } else {
        steps.add(
          RelationExplanationStep(
            fromPersonId: current,
            toPersonId: link.childId,
            kind: RelationExplanationStepKind.toChild,
            parentLink: link,
          ),
        );
        current = link.childId;
      }
    }
    steps.add(_spouseStep(evidence.grandchildId, targetId, evidence.union));
    return steps;
  }
  if (evidence is SharedChildrenEvidence) {
    final List<RelationExplanationStep> steps = <RelationExplanationStep>[];
    final Map<PersonId, ParentLink> targetByChild = <PersonId, ParentLink>{
      for (final ParentLink link in evidence.targetChildLinks)
        link.childId: link,
    };
    for (final ParentLink centerLink in evidence.centerChildLinks) {
      final ParentLink? targetLink = targetByChild[centerLink.childId];
      if (targetLink == null) continue;
      steps.add(
        RelationExplanationStep(
          fromPersonId: centerId,
          toPersonId: centerLink.childId,
          kind: RelationExplanationStepKind.toChild,
          parentLink: centerLink,
        ),
      );
      steps.add(
        RelationExplanationStep(
          fromPersonId: centerLink.childId,
          toPersonId: targetId,
          kind: RelationExplanationStepKind.toParent,
          parentLink: targetLink,
        ),
      );
    }
    return steps;
  }
  if (evidence is FosterLinkEvidence) {
    final ParentLink link = evidence.link;
    if (evidence.direction ==
        FosterLinkDirection.targetIsFosterParentOfCenter) {
      return <RelationExplanationStep>[
        RelationExplanationStep(
          fromPersonId: centerId,
          toPersonId: link.parentId,
          kind: RelationExplanationStepKind.toParent,
          parentLink: link,
        ),
      ];
    }
    return <RelationExplanationStep>[
      RelationExplanationStep(
        fromPersonId: centerId,
        toPersonId: link.childId,
        kind: RelationExplanationStepKind.toChild,
        parentLink: link,
      ),
    ];
  }
  if (evidence is SpousesSiblingSpouseEvidence) {
    return <RelationExplanationStep>[
      _spouseStep(centerId, evidence.spouseId, evidence.centerUnion),
      ..._siblingSteps(
        evidence.spouseId,
        evidence.spouseSiblingId,
        evidence.spouseSiblingEvidence,
      ),
      _spouseStep(evidence.spouseSiblingId, targetId, evidence.siblingUnion),
    ];
  }
  if (evidence is CoWifeEvidence) {
    return <RelationExplanationStep>[
      _spouseStep(centerId, evidence.sharedSpouseId, evidence.centerUnion),
      _spouseStep(evidence.sharedSpouseId, targetId, evidence.targetUnion),
    ];
  }
  if (evidence is ComposedPathEvidence) {
    return <RelationExplanationStep>[
      for (final ComposedPathStep step in evidence.steps)
        RelationExplanationStep(
          fromPersonId: step.fromPersonId,
          toPersonId: step.toPersonId,
          kind: switch (step.kind) {
            ComposedPathStepKind.toParent =>
              RelationExplanationStepKind.toParent,
            ComposedPathStepKind.toChild => RelationExplanationStepKind.toChild,
            ComposedPathStepKind.spouse => RelationExplanationStepKind.spouse,
            ComposedPathStepKind.sibling => RelationExplanationStepKind.sibling,
          },
          parentLink: step.parentLink,
          union: step.union,
          siblingEvidence: step.siblingEvidence,
        ),
    ];
  }
  return const <RelationExplanationStep>[];
}

RelationExplanationStep _directStep(
  PersonId centerId,
  DirectLineageEvidence evidence,
) {
  final ParentLink link = evidence.link;
  if (evidence.direction == LineageDirection.targetIsParentOfCenter) {
    return RelationExplanationStep(
      fromPersonId: centerId,
      toPersonId: link.parentId,
      kind: RelationExplanationStepKind.toParent,
      parentLink: link,
    );
  }
  return RelationExplanationStep(
    fromPersonId: centerId,
    toPersonId: link.childId,
    kind: RelationExplanationStepKind.toChild,
    parentLink: link,
  );
}

List<RelationExplanationStep> _siblingSteps(
  PersonId fromPersonId,
  PersonId toPersonId,
  SiblingEvidence evidence,
) {
  if (evidence.sharedParentIds.isNotEmpty) {
    final PersonId sharedParentId = evidence.sharedParentIds.first;
    ParentLink? fromLink;
    for (final ParentLink link in evidence.centerParentLinks) {
      if (link.parentId == sharedParentId) {
        fromLink = link;
        break;
      }
    }
    ParentLink? toLink;
    for (final ParentLink link in evidence.targetParentLinks) {
      if (link.parentId == sharedParentId) {
        toLink = link;
        break;
      }
    }
    if (fromLink != null && toLink != null) {
      return <RelationExplanationStep>[
        RelationExplanationStep(
          fromPersonId: fromPersonId,
          toPersonId: sharedParentId,
          kind: RelationExplanationStepKind.toParent,
          parentLink: fromLink,
        ),
        RelationExplanationStep(
          fromPersonId: sharedParentId,
          toPersonId: toPersonId,
          kind: RelationExplanationStepKind.toChild,
          parentLink: toLink,
        ),
      ];
    }
  }
  return <RelationExplanationStep>[
    RelationExplanationStep(
      fromPersonId: fromPersonId,
      toPersonId: toPersonId,
      kind: RelationExplanationStepKind.sibling,
      siblingEvidence: evidence,
    ),
  ];
}

RelationExplanationStep _spouseStep(
  PersonId fromPersonId,
  PersonId toPersonId,
  UnionPeriod union,
) => RelationExplanationStep(
  fromPersonId: fromPersonId,
  toPersonId: toPersonId,
  kind: RelationExplanationStepKind.spouse,
  union: union,
);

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
