import '../family/claim.dart';
import '../family/duplicate_suspicion.dart';
import '../family/parent_link.dart';
import '../family/person.dart';
import '../family/union_period.dart';
import 'date_validator.dart';

/// Machine-readable integrity issues for a family graph.
enum GraphIssueCode {
  duplicatePersonId,
  unknownPerson,
  unknownOwner,
  duplicateParentLink,
  selfParentLink,
  conflictingBiologicalParent,
  parentRoleAmbiguous,
  ancestryCycle,
  duplicateUnionId,
  selfUnion,
  unionEndBeforeStart,
  currentUnionHasEndDate,
  forbiddenUnion,
  parentSexMismatch,
  selfMerge,
  duplicateClaimId,
  duplicateClaim,
  claimSelfReference,
  duplicateSuspicionId,
  duplicateSuspicion,
  selfDuplicateSuspicion,
  unknownParentLink,
  unknownClaim,
  unknownUnion,
  deathBeforeBirth,
}

/// One integrity issue with the identifiers involved.
class GraphIssue {
  const GraphIssue({
    required this.code,
    required this.message,
    this.personIds = const <PersonId>[],
    this.role,
    this.cycle = const <PersonId>[],
  });

  final GraphIssueCode code;
  final String message;
  final List<PersonId> personIds;

  /// Parent role involved in a role conflict, when relevant.
  final ParentRole? role;

  /// Closed ancestry cycle `[a, b, ..., a]` when [code] is
  /// [GraphIssueCode.ancestryCycle].
  final List<PersonId> cycle;

  @override
  String toString() => 'GraphIssue(${code.name}): $message';
}

class GraphValidationResult {
  GraphValidationResult(List<GraphIssue> issues)
    : issues = List<GraphIssue>.unmodifiable(issues);

  final List<GraphIssue> issues;

  bool get isValid => issues.isEmpty;

  List<GraphIssue> issuesWithCode(GraphIssueCode code) => issues
      .where((GraphIssue issue) => issue.code == code)
      .toList(growable: false);
}

/// Thrown when a complete tree is built from invalid parts.
class FamilyGraphException implements Exception {
  FamilyGraphException(List<GraphIssue> issues)
    : issues = List<GraphIssue>.unmodifiable(issues);

  final List<GraphIssue> issues;

  @override
  String toString() =>
      'FamilyGraphException: ${issues.map((GraphIssue issue) => issue.code.name).join(', ')}';
}

/// Validates the identity, parenthood and union graph of one family tree.
///
/// Rules:
/// - Person ids are unique inside the tree and every reference resolves to a
///   person in the same tree. An id from another tree is an unknown person.
/// - A parent link cannot point a person to themselves and one (parent, child,
///   role, type) link is recorded only once.
/// - A child has at most one confirmed biological father and at most one
///   confirmed biological mother. A conflicting second biological parent can
///   only be stored as `underReview`, which is never used for lineage.
/// - The parenthood graph must be acyclic over all parent links, in any type
///   or status. Shared ancestors, pedigree collapse and cousin marriages are
///   legal and never form a directed parenthood cycle.
/// - A union needs two different people in the tree, a unique id and a
///   coherent date range.
/// - Relation claims and duplicate suspicions reference people in the same
///   tree only, have unique ids and never repeat the same fact or pair.
class GraphValidator {
  const GraphValidator();

  GraphValidationResult validate({
    required PersonId? ownerId,
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    List<RelationClaim> claims = const <RelationClaim>[],
    List<DuplicateSuspicion> duplicateSuspicions = const <DuplicateSuspicion>[],
  }) {
    final List<GraphIssue> issues = <GraphIssue>[];
    final Map<PersonId, Person> peopleById = <PersonId, Person>{};
    final Set<PersonId> reportedDuplicatePeople = <PersonId>{};
    for (final Person person in people) {
      if (peopleById.containsKey(person.id)) {
        if (reportedDuplicatePeople.add(person.id)) {
          issues.add(
            GraphIssue(
              code: GraphIssueCode.duplicatePersonId,
              message: 'Duplicate person id "${person.id.value}"',
              personIds: <PersonId>[person.id],
            ),
          );
        }
      } else {
        peopleById[person.id] = person;
      }
      for (final DateIssue dateIssue in const DateValidator().validateRange(
        person.birthDate,
        person.deathDate,
      )) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.deathBeforeBirth,
            message: 'Person "${person.id.value}": ${dateIssue.message}',
            personIds: <PersonId>[person.id],
          ),
        );
      }
    }

    if (ownerId != null && !peopleById.containsKey(ownerId)) {
      issues.add(
        GraphIssue(
          code: GraphIssueCode.unknownOwner,
          message: 'Tree owner "${ownerId.value}" is not a person in this tree',
          personIds: <PersonId>[ownerId],
        ),
      );
    }

    final Set<(PersonId, PersonId, ParentRole, ParentLinkType)> seenLinks =
        <(PersonId, PersonId, ParentRole, ParentLinkType)>{};
    final Map<(PersonId, ParentRole), Set<PersonId>> confirmedBiologicalByRole =
        <(PersonId, ParentRole), Set<PersonId>>{};
    final Map<(PersonId, PersonId), Set<ParentRole>> rolesByChildParent =
        <(PersonId, PersonId), Set<ParentRole>>{};
    final Map<PersonId, Set<PersonId>> parentsByChild =
        <PersonId, Set<PersonId>>{};

    for (final ParentLink link in parentLinks) {
      final bool parentKnown = peopleById.containsKey(link.parentId);
      final bool childKnown = peopleById.containsKey(link.childId);
      if (!parentKnown) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Parent "${link.parentId.value}" of "${link.childId.value}" '
                'is not a person in this tree',
            personIds: <PersonId>[link.parentId],
          ),
        );
      }
      if (!childKnown) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Child "${link.childId.value}" of "${link.parentId.value}" '
                'is not a person in this tree',
            personIds: <PersonId>[link.childId],
          ),
        );
      }

      final bool selfLink = link.parentId == link.childId;
      if (selfLink) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.selfParentLink,
            message:
                'Person "${link.childId.value}" cannot be their own '
                '${link.role.name}',
            personIds: <PersonId>[link.childId],
            role: link.role,
          ),
        );
      }

      final (PersonId, PersonId, ParentRole, ParentLinkType) linkKey = (
        link.parentId,
        link.childId,
        link.role,
        link.type,
      );
      if (!seenLinks.add(linkKey)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.duplicateParentLink,
            message:
                'Duplicate ${link.role.name} link (${link.type.name}) from '
                '"${link.parentId.value}" to "${link.childId.value}"',
            personIds: <PersonId>[link.parentId, link.childId],
            role: link.role,
          ),
        );
      }

      if (!selfLink && parentKnown && childKnown) {
        rolesByChildParent
            .putIfAbsent((link.childId, link.parentId), () => <ParentRole>{})
            .add(link.role);
        if (link.type == ParentLinkType.biological &&
            link.status == ParentLinkStatus.confirmed) {
          confirmedBiologicalByRole
              .putIfAbsent((link.childId, link.role), () => <PersonId>{})
              .add(link.parentId);
        }
        parentsByChild
            .putIfAbsent(link.childId, () => <PersonId>{})
            .add(link.parentId);
      }
    }

    for (final MapEntry<(PersonId, PersonId), Set<ParentRole>> entry
        in rolesByChildParent.entries) {
      if (entry.value.length > 1) {
        final PersonId childId = entry.key.$1;
        final PersonId parentId = entry.key.$2;
        issues.add(
          GraphIssue(
            code: GraphIssueCode.parentRoleAmbiguous,
            message:
                'Person "${parentId.value}" is recorded as both father and '
                'mother of "${childId.value}"',
            personIds: <PersonId>[childId, parentId],
          ),
        );
      }
    }

    final List<MapEntry<(PersonId, ParentRole), Set<PersonId>>> roleEntries =
        confirmedBiologicalByRole.entries.toList()..sort((a, b) {
          final int childOrder = a.key.$1.value.compareTo(b.key.$1.value);
          return childOrder != 0
              ? childOrder
              : a.key.$2.index.compareTo(b.key.$2.index);
        });
    for (final MapEntry<(PersonId, ParentRole), Set<PersonId>> entry
        in roleEntries) {
      if (entry.value.length > 1) {
        final PersonId childId = entry.key.$1;
        final ParentRole role = entry.key.$2;
        final List<PersonId> parents = entry.value.toList()
          ..sort((a, b) => a.value.compareTo(b.value));
        issues.add(
          GraphIssue(
            code: GraphIssueCode.conflictingBiologicalParent,
            message:
                'Child "${childId.value}" has more than one confirmed '
                'biological ${role.name}: '
                '${parents.map((PersonId id) => id.value).join(', ')}',
            personIds: <PersonId>[childId, ...parents],
            role: role,
          ),
        );
      }
    }

    _validateAncestryCycles(
      personIds: peopleById.keys.toList()
        ..sort((a, b) => a.value.compareTo(b.value)),
      parentsByChild: parentsByChild,
      issues: issues,
    );

    final Set<UnionId> seenUnionIds = <UnionId>{};
    for (final UnionPeriod union in unions) {
      if (!seenUnionIds.add(union.id)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.duplicateUnionId,
            message: 'Duplicate union id "${union.id.value}"',
            personIds: <PersonId>[union.personAId, union.personBId],
          ),
        );
      }
      if (union.personAId == union.personBId) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.selfUnion,
            message:
                'Person "${union.personAId.value}" cannot form a union with '
                'themselves',
            personIds: <PersonId>[union.personAId],
          ),
        );
      }
      if (!peopleById.containsKey(union.personAId)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Union "${union.id.value}" references "${union.personAId.value}" '
                'who is not a person in this tree',
            personIds: <PersonId>[union.personAId],
          ),
        );
      }
      if (!peopleById.containsKey(union.personBId)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Union "${union.id.value}" references "${union.personBId.value}" '
                'who is not a person in this tree',
            personIds: <PersonId>[union.personBId],
          ),
        );
      }
      for (final DateIssue dateIssue
          in const DateValidator().validateUnionPeriod(union)) {
        issues.add(
          GraphIssue(
            code: dateIssue.code == DateIssueCode.endBeforeStart
                ? GraphIssueCode.unionEndBeforeStart
                : GraphIssueCode.currentUnionHasEndDate,
            message: 'Union "${union.id.value}": ${dateIssue.message}',
            personIds: <PersonId>[union.personAId, union.personBId],
          ),
        );
      }

      // Skip mahram checks when the parenthood graph already has a cycle;
      // the cycle issue is reported separately and ancestry is unreliable.
      final bool smallTree = peopleById.length <= 100;
      final bool acyclic = !_hasAncestryCycle(
        personIds: peopleById.keys.toList(),
        parentsByChild: parentsByChild,
      );
      final bool aKnown = peopleById.containsKey(union.personAId);
      final bool bKnown = peopleById.containsKey(union.personBId);
      if (smallTree &&
          acyclic &&
          aKnown &&
          bKnown &&
          union.personAId != union.personBId &&
          !(peopleById[union.personAId]!.lifeStatus ==
                  PersonLifeStatus.deceased ||
              peopleById[union.personBId]!.lifeStatus ==
                  PersonLifeStatus.deceased)) {
        final List<String> reasons = _unionForbiddenReasons(
          peopleById: peopleById,
          parentLinks: parentLinks,
          unions: unions,
          personAId: union.personAId,
          personBId: union.personBId,
          candidateUnion: union,
        );
        for (final String reason in reasons) {
          issues.add(
            GraphIssue(
              code: GraphIssueCode.forbiddenUnion,
              message:
                  'Union "${union.id.value}" between '
                  '"${union.personAId.value}" and "${union.personBId.value}" '
                  'is forbidden: $reason',
              personIds: <PersonId>[union.personAId, union.personBId],
            ),
          );
        }
      }
    }

    final Set<ClaimId> seenClaimIds = <ClaimId>{};
    final Set<(PersonId, PersonId, ClaimRelation)> seenClaimFacts =
        <(PersonId, PersonId, ClaimRelation)>{};
    for (final RelationClaim claim in claims) {
      if (!seenClaimIds.add(claim.id)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.duplicateClaimId,
            message: 'Duplicate claim id "${claim.id.value}"',
            personIds: <PersonId>[claim.subjectId, claim.relativeId],
          ),
        );
      }
      if (!peopleById.containsKey(claim.subjectId)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Claim "${claim.id.value}" references subject '
                '"${claim.subjectId.value}" who is not a person in this tree',
            personIds: <PersonId>[claim.subjectId],
          ),
        );
      }
      if (!peopleById.containsKey(claim.relativeId)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Claim "${claim.id.value}" references relative '
                '"${claim.relativeId.value}" who is not a person in this tree',
            personIds: <PersonId>[claim.relativeId],
          ),
        );
      }
      if (claim.subjectId == claim.relativeId) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.claimSelfReference,
            message:
                'Claim "${claim.id.value}" cannot relate person '
                '"${claim.subjectId.value}" to themselves',
            personIds: <PersonId>[claim.subjectId],
          ),
        );
      }
      final (PersonId, PersonId, ClaimRelation) factKey = (
        claim.subjectId,
        claim.relativeId,
        claim.relation,
      );
      if (!seenClaimFacts.add(factKey)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.duplicateClaim,
            message:
                'Duplicate claim of ${claim.relation.name} from '
                '"${claim.subjectId.value}" to "${claim.relativeId.value}"',
            personIds: <PersonId>[claim.subjectId, claim.relativeId],
          ),
        );
      }
    }

    final Set<SuspicionId> seenSuspicionIds = <SuspicionId>{};
    final Set<(String, String)> seenSuspicionPairs = <(String, String)>{};
    for (final DuplicateSuspicion suspicion in duplicateSuspicions) {
      if (!seenSuspicionIds.add(suspicion.id)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.duplicateSuspicionId,
            message: 'Duplicate duplicate-suspicion id "${suspicion.id.value}"',
            personIds: <PersonId>[
              suspicion.firstPersonId,
              suspicion.secondPersonId,
            ],
          ),
        );
      }
      if (!peopleById.containsKey(suspicion.firstPersonId)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Suspicion "${suspicion.id.value}" references '
                '"${suspicion.firstPersonId.value}" who is not a person in '
                'this tree',
            personIds: <PersonId>[suspicion.firstPersonId],
          ),
        );
      }
      if (!peopleById.containsKey(suspicion.secondPersonId)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message:
                'Suspicion "${suspicion.id.value}" references '
                '"${suspicion.secondPersonId.value}" who is not a person in '
                'this tree',
            personIds: <PersonId>[suspicion.secondPersonId],
          ),
        );
      }
      if (suspicion.firstPersonId == suspicion.secondPersonId) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.selfDuplicateSuspicion,
            message:
                'Suspicion "${suspicion.id.value}" cannot mark person '
                '"${suspicion.firstPersonId.value}" as a duplicate of '
                'themselves',
            personIds: <PersonId>[suspicion.firstPersonId],
          ),
        );
      }
      final String firstValue = suspicion.firstPersonId.value;
      final String secondValue = suspicion.secondPersonId.value;
      final (String, String) pairKey = firstValue.compareTo(secondValue) <= 0
          ? (firstValue, secondValue)
          : (secondValue, firstValue);
      if (!seenSuspicionPairs.add(pairKey)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.duplicateSuspicion,
            message:
                'Duplicate suspicion that "$firstValue" and '
                '"$secondValue" are the same person',
            personIds: <PersonId>[
              suspicion.firstPersonId,
              suspicion.secondPersonId,
            ],
          ),
        );
      }
    }

    return GraphValidationResult(issues);
  }

  /// Returns forbidden-union issues for one candidate [candidateUnion] without
  /// the small-tree cutoff used by [validate].
  ///
  /// This is a targeted check for flows that create a single explicit union in
  /// a large tree. It applies the same mahram/impossible rules as [validate]
  /// to the supplied graph (with [candidateUnion] already present in [unions]
  /// or supplied separately) and returns only [GraphIssueCode.forbiddenUnion]
  /// issues. Ancestry cycles, duplicate ids, self unions and date ranges remain
  /// the caller's responsibility through [validate] or explicit checks.
  List<GraphIssue> forbiddenUnionIssues({
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    required UnionPeriod candidateUnion,
  }) {
    final Map<PersonId, Person> peopleById = <PersonId, Person>{
      for (final Person person in people) person.id: person,
    };
    final Person? personA = peopleById[candidateUnion.personAId];
    final Person? personB = peopleById[candidateUnion.personBId];
    if (personA == null ||
        personB == null ||
        candidateUnion.personAId == candidateUnion.personBId) {
      return const <GraphIssue>[];
    }
    if (personA.lifeStatus == PersonLifeStatus.deceased ||
        personB.lifeStatus == PersonLifeStatus.deceased) {
      return const <GraphIssue>[];
    }
    final Map<PersonId, Set<PersonId>> parentsByChild =
        <PersonId, Set<PersonId>>{};
    for (final ParentLink link in parentLinks) {
      parentsByChild
          .putIfAbsent(link.childId, () => <PersonId>{})
          .add(link.parentId);
    }
    final bool acyclic = !_hasAncestryCycle(
      personIds: peopleById.keys.toList(),
      parentsByChild: parentsByChild,
    );
    if (!acyclic) {
      return const <GraphIssue>[];
    }
    final List<UnionPeriod> effectiveUnions =
        unions.any((UnionPeriod union) => union.id == candidateUnion.id)
        ? unions
        : <UnionPeriod>[...unions, candidateUnion];
    final List<String> reasons = _unionForbiddenReasons(
      peopleById: peopleById,
      parentLinks: parentLinks,
      unions: effectiveUnions,
      personAId: candidateUnion.personAId,
      personBId: candidateUnion.personBId,
      candidateUnion: candidateUnion,
    );
    return <GraphIssue>[
      for (final String reason in reasons)
        GraphIssue(
          code: GraphIssueCode.forbiddenUnion,
          message:
              'Union "${candidateUnion.id.value}" between '
              '"${candidateUnion.personAId.value}" and '
              '"${candidateUnion.personBId.value}" is forbidden: $reason',
          personIds: <PersonId>[
            candidateUnion.personAId,
            candidateUnion.personBId,
          ],
        ),
    ];
  }

  void _validateAncestryCycles({
    required List<PersonId> personIds,
    required Map<PersonId, Set<PersonId>> parentsByChild,
    required List<GraphIssue> issues,
  }) {
    final Map<PersonId, List<PersonId>> sortedParents =
        <PersonId, List<PersonId>>{
          for (final MapEntry<PersonId, Set<PersonId>> entry
              in parentsByChild.entries)
            entry.key: entry.value.toList()
              ..sort((a, b) => a.value.compareTo(b.value)),
        };
    final Map<PersonId, int> state = <PersonId, int>{};
    final Set<String> reportedCycles = <String>{};

    for (final PersonId root in personIds) {
      if (state.containsKey(root)) {
        continue;
      }
      final List<PersonId> path = <PersonId>[root];
      final List<_DfsFrame> stack = <_DfsFrame>[
        _DfsFrame(root, sortedParents[root] ?? const <PersonId>[]),
      ];
      state[root] = 1;
      while (stack.isNotEmpty) {
        final _DfsFrame frame = stack.last;
        if (frame.nextIndex < frame.parents.length) {
          final PersonId next = frame.parents[frame.nextIndex++];
          final int? nextState = state[next];
          if (nextState == 1) {
            final int cycleStart = path.indexOf(next);
            final List<PersonId> cycle = <PersonId>[
              ...path.sublist(cycleStart),
              next,
            ];
            final String key = _canonicalCycleKey(cycle);
            if (reportedCycles.add(key)) {
              issues.add(
                GraphIssue(
                  code: GraphIssueCode.ancestryCycle,
                  message:
                      'Ancestry cycle: '
                      '${cycle.map((PersonId id) => id.value).join(' -> ')}',
                  personIds: List<PersonId>.unmodifiable(cycle),
                  cycle: List<PersonId>.unmodifiable(cycle),
                ),
              );
            }
          } else if (nextState == null) {
            state[next] = 1;
            path.add(next);
            stack.add(
              _DfsFrame(next, sortedParents[next] ?? const <PersonId>[]),
            );
          }
        } else {
          stack.removeLast();
          path.removeLast();
          state[frame.node] = 2;
        }
      }
    }
  }
}

class _DfsFrame {
  _DfsFrame(this.node, this.parents);

  final PersonId node;
  final List<PersonId> parents;
  int nextIndex = 0;
}

/// Rotates the closed cycle to start at its smallest identifier so the same
/// cycle found from another entry point is reported only once, while distinct
/// cycles that happen to share a node set keep separate keys.
String _canonicalCycleKey(List<PersonId> cycle) {
  final List<PersonId> body = cycle.sublist(0, cycle.length - 1);
  int firstIndex = 0;
  for (int index = 1; index < body.length; index++) {
    if (body[index].value.compareTo(body[firstIndex].value) < 0) {
      firstIndex = index;
    }
  }
  final List<String> ids = <String>[
    for (int offset = 0; offset < body.length; offset++)
      body[(firstIndex + offset) % body.length].value,
  ];
  return ids.join('\u0000');
}

/// Returns the reasons a union between [personAId] and [personBId] is forbidden
/// (mahram or impossible) in [peopleById], or an empty list when allowed.
List<String> _unionForbiddenReasons({
  required Map<PersonId, Person> peopleById,
  required List<ParentLink> parentLinks,
  required List<UnionPeriod> unions,
  required PersonId personAId,
  required PersonId personBId,
  required UnionPeriod candidateUnion,
}) {
  final List<String> reasons = <String>[];

  if (_isAncestor(peopleById, parentLinks, personAId, personBId) ||
      _isAncestor(peopleById, parentLinks, personBId, personAId)) {
    reasons.add('direct ancestry (mahram)');
  }

  if (_shareParent(parentLinks, personAId, personBId)) {
    reasons.add('siblings (mahram)');
  }

  // Stepchild (in-law) mahram: consummated union makes spouse's child mahram.
  for (final UnionPeriod u in unions.where(
    (UnionPeriod u) => u.involves(personAId),
  )) {
    final PersonId spouse = u.partnerOf(personAId)!;
    if (spouse == personBId) continue;
    final bool consummated = u.state != UnionState.contracted;
    if (consummated &&
        parentLinks.any(
          (ParentLink l) => l.parentId == spouse && l.childId == personBId,
        )) {
      reasons.add('stepchild (mahram)');
    }
  }
  for (final UnionPeriod u in unions.where(
    (UnionPeriod u) => u.involves(personBId),
  )) {
    final PersonId spouse = u.partnerOf(personBId)!;
    if (spouse == personAId) continue;
    final bool consummated = u.state != UnionState.contracted;
    if (consummated &&
        parentLinks.any(
          (ParentLink l) => l.parentId == spouse && l.childId == personAId,
        )) {
      reasons.add('stepchild (mahram)');
    }
  }

  final Set<String> unique = <String>{...reasons};
  return unique.toList();
}

bool _isAncestor(
  Map<PersonId, Person> peopleById,
  List<ParentLink> parentLinks,
  PersonId ancestor,
  PersonId descendant,
) {
  final Set<PersonId> visited = <PersonId>{};
  final List<PersonId> queue = <PersonId>[descendant];
  while (queue.isNotEmpty) {
    final PersonId cur = queue.removeAt(0);
    if (cur == ancestor && cur != descendant) return true;
    if (!visited.add(cur)) continue;
    for (final ParentLink l in parentLinks) {
      if (l.childId == cur &&
          l.type == ParentLinkType.biological &&
          l.status == ParentLinkStatus.confirmed) {
        if (!visited.contains(l.parentId)) queue.add(l.parentId);
      }
    }
  }
  return false;
}

bool _shareParent(List<ParentLink> parentLinks, PersonId a, PersonId b) {
  final Set<PersonId> parentsA = <PersonId>{};
  final Set<PersonId> parentsB = <PersonId>{};
  for (final ParentLink l in parentLinks) {
    if (l.childId == a &&
        l.type == ParentLinkType.biological &&
        l.status == ParentLinkStatus.confirmed) {
      parentsA.add(l.parentId);
    }
    if (l.childId == b &&
        l.type == ParentLinkType.biological &&
        l.status == ParentLinkStatus.confirmed) {
      parentsB.add(l.parentId);
    }
  }
  return parentsA.intersection(parentsB).isNotEmpty;
}

bool _hasAncestryCycle({
  required List<PersonId> personIds,
  required Map<PersonId, Set<PersonId>> parentsByChild,
}) {
  final Map<PersonId, List<PersonId>> sortedParents =
      <PersonId, List<PersonId>>{
        for (final MapEntry<PersonId, Set<PersonId>> entry
            in parentsByChild.entries)
          entry.key: entry.value.toList()
            ..sort((a, b) => a.value.compareTo(b.value)),
      };
  final Map<PersonId, int> state = <PersonId, int>{};
  for (final PersonId root in personIds) {
    if (state.containsKey(root)) continue;
    final List<PersonId> path = <PersonId>[root];
    final List<_DfsFrame> stack = <_DfsFrame>[
      _DfsFrame(root, sortedParents[root] ?? const <PersonId>[]),
    ];
    state[root] = 1;
    while (stack.isNotEmpty) {
      final _DfsFrame frame = stack.last;
      if (frame.nextIndex < frame.parents.length) {
        final PersonId next = frame.parents[frame.nextIndex++];
        final int? nextState = state[next];
        if (nextState == 1) return true;
        if (nextState == null) {
          state[next] = 1;
          path.add(next);
          stack.add(_DfsFrame(next, sortedParents[next] ?? const <PersonId>[]));
        }
      } else {
        stack.removeLast();
        path.removeLast();
        state[frame.node] = 2;
      }
    }
  }
  return false;
}
