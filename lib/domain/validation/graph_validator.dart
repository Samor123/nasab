import '../family/breastfeeding_link.dart';
import '../family/claim.dart';
import '../family/duplicate_suspicion.dart';
import '../family/parent_link.dart';
import '../family/person.dart';
import '../family/union_period.dart';
import 'date_validator.dart';
import 'mahram_gate.dart';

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
  unknownBreastfeedingPerson,
  selfBreastfeedingLink,
  duplicateBreastfeedingLink,
  breastfeedingWetNurseSexMismatch,
  breastfeedingFatherSexMismatch,
}

/// One integrity issue with the identifiers involved.
class GraphIssue {
  const GraphIssue({
    required this.code,
    required this.message,
    this.personIds = const <PersonId>[],
    this.role,
    this.cycle = const <PersonId>[],
    this.reason,
  });

  final GraphIssueCode code;
  final String message;
  final List<PersonId> personIds;

  /// Parent role involved in a role conflict, when relevant.
  final ParentRole? role;

  /// Structured mahram reason when [code] is
  /// [GraphIssueCode.forbiddenUnion].
  final UnionForbiddenReason? reason;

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
    List<BreastfeedingLink> breastfeedingLinks = const <BreastfeedingLink>[],
    List<RelationClaim> claims = const <RelationClaim>[],
    List<DuplicateSuspicion> duplicateSuspicions = const <DuplicateSuspicion>[],
    bool enforceMahramGate = true,
    bool enforceParentSexRoles = true,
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

      if (parentKnown && enforceParentSexRoles) {
        final PersonSex? parentSex = peopleById[link.parentId]!.sex;
        if ((link.role == ParentRole.father && parentSex == PersonSex.female) ||
            (link.role == ParentRole.mother && parentSex == PersonSex.male)) {
          issues.add(
            GraphIssue(
              code: GraphIssueCode.parentSexMismatch,
              message:
                  'Person "${link.parentId.value}" cannot fill the '
                  '${link.role.name} role with recorded sex ${parentSex!.name}',
              personIds: <PersonId>[link.parentId, link.childId],
              role: link.role,
            ),
          );
        }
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
    }

    final Set<(PersonId, PersonId)> seenBreastfeedingPairs =
        <(PersonId, PersonId)>{};
    for (final BreastfeedingLink link in breastfeedingLinks) {
      final bool childKnown = peopleById.containsKey(link.childId);
      final bool nurseKnown = peopleById.containsKey(link.wetNurseId);
      final PersonId? fatherId = link.wetNurseHusbandId;
      final bool fatherKnown =
          fatherId == null || peopleById.containsKey(fatherId);
      if (!childKnown || !nurseKnown || !fatherKnown) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.unknownBreastfeedingPerson,
            message: 'Breastfeeding link references a person outside this tree',
            personIds: <PersonId>[link.childId, link.wetNurseId, ?fatherId],
          ),
        );
      }
      if (link.childId == link.wetNurseId ||
          (fatherId != null && fatherId == link.childId) ||
          (fatherId != null && fatherId == link.wetNurseId)) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.selfBreastfeedingLink,
            message: 'Breastfeeding link must reference distinct people',
            personIds: <PersonId>[link.childId, link.wetNurseId, ?fatherId],
          ),
        );
      }
      if (!seenBreastfeedingPairs.add((link.childId, link.wetNurseId))) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.duplicateBreastfeedingLink,
            message:
                'Duplicate breastfeeding link for "${link.childId.value}" and '
                '"${link.wetNurseId.value}"',
            personIds: <PersonId>[link.childId, link.wetNurseId],
          ),
        );
      }
      if (nurseKnown && peopleById[link.wetNurseId]!.sex == PersonSex.male) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.breastfeedingWetNurseSexMismatch,
            message: 'Wet nurse must not be recorded as male',
            personIds: <PersonId>[link.wetNurseId],
          ),
        );
      }
      if (fatherId != null &&
          fatherKnown &&
          peopleById[fatherId]!.sex == PersonSex.female) {
        issues.add(
          GraphIssue(
            code: GraphIssueCode.breastfeedingFatherSexMismatch,
            message: 'Milk father must not be recorded as female',
            personIds: <PersonId>[fatherId],
          ),
        );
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

    final bool hasAncestryCycle = issues.any(
      (GraphIssue issue) => issue.code == GraphIssueCode.ancestryCycle,
    );
    if (enforceMahramGate && !hasAncestryCycle) {
      issues.addAll(
        const MahramGate().audit(
          people: people,
          parentLinks: parentLinks,
          unions: unions,
          breastfeedingLinks: breastfeedingLinks,
          claims: claims,
        ),
      );
    }

    return GraphValidationResult(issues);
  }

  /// Returns all forbidden-union issues for one candidate [candidateUnion]
  /// using the single full [MahramGate] (no small-tree, life-status or
  /// ancestry-cycle bypass). Structural issues remain the caller's
  /// responsibility through [validate].
  List<GraphIssue> forbiddenUnionIssues({
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    required UnionPeriod candidateUnion,
    List<BreastfeedingLink> breastfeedingLinks = const <BreastfeedingLink>[],
    List<RelationClaim> claims = const <RelationClaim>[],
  }) {
    final MahramCheckResult result = const MahramGate().checkCandidate(
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      breastfeedingLinks: breastfeedingLinks,
      claims: claims,
      candidateUnion: candidateUnion,
    );
    return result.issues;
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
