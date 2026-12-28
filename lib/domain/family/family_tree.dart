import '../kinship/rules/claim_rules.dart';
import '../validation/graph_validator.dart';
import 'claim.dart';
import 'duplicate_suspicion.dart';
import 'merge_record.dart';
import 'parent_link.dart';
import 'person.dart';
import 'union_period.dart';

/// Stable identifier of one family tree.
class FamilyTreeId {
  FamilyTreeId(String value) : value = _validateIdentifier(value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is FamilyTreeId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'FamilyTreeId($value)';
}

/// Result of an attempted immutable edit on a [FamilyTree].
sealed class FamilyTreeChange {
  const FamilyTreeChange();
}

/// Accepted edit returning the new tree. The previous tree is unchanged.
final class FamilyTreeChanged extends FamilyTreeChange {
  const FamilyTreeChanged(this.tree);

  final FamilyTree tree;
}

/// Rejected edit with the integrity issues found in the candidate graph.
final class FamilyTreeRejected extends FamilyTreeChange {
  FamilyTreeRejected(List<GraphIssue> issues)
    : issues = List<GraphIssue>.unmodifiable(issues);

  final List<GraphIssue> issues;
}

/// One family tree aggregate: local identities, parent links, unions, claims
/// and duplicate suspicions.
///
/// A [FamilyTree] is immutable and is always valid. Edits return a
/// [FamilyTreeChange]: either a new validated tree or the issues that rejected
/// the change, leaving this tree untouched. There is no cross-tree reference:
/// every [PersonId], [UnionId], [ClaimId] and [SuspicionId] is resolved inside
/// this tree only.
///
/// Claim verification states are reconciled against the confirmed facts after
/// every accepted edit: contradicting evidence moves a claim under review,
/// supporting evidence verifies it, and retracting evidence that previously
/// supported a claim retains it as a declaration awaiting user confirmation.
class FamilyTree {
  FamilyTree._({
    required this.id,
    required this.name,
    required this.ownerId,
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    required List<RelationClaim> claims,
    required List<DuplicateSuspicion> duplicateSuspicions,
    List<MergeRecord> mergeRecords = const <MergeRecord>[],
  }) : people = List<Person>.unmodifiable(people),
       parentLinks = List<ParentLink>.unmodifiable(parentLinks),
       unions = List<UnionPeriod>.unmodifiable(unions),
       claims = List<RelationClaim>.unmodifiable(claims),
       duplicateSuspicions = List<DuplicateSuspicion>.unmodifiable(
         duplicateSuspicions,
       ),
       mergeRecords = List<MergeRecord>.unmodifiable(mergeRecords),
       _peopleById = Map<PersonId, Person>.unmodifiable(<PersonId, Person>{
         for (final Person person in people) person.id: person,
       }),
       _parentLinksByChild = _groupParentLinksBy(
         parentLinks,
         (ParentLink link) => link.childId,
       ),
       _parentLinksByParent = _groupParentLinksBy(
         parentLinks,
         (ParentLink link) => link.parentId,
       ),
       _unionsByPerson = _groupUnionsByPerson(unions),
       _claimsByPair = _groupClaimsByPair(claims),
       _suspicionsByPerson = _groupSuspicionsByPerson(duplicateSuspicions);

  /// Builds a validated tree from stored parts.
  ///
  /// Throws [FamilyGraphException] when the parts violate any graph invariant.
  /// Claim statuses are reconciled against the supplied confirmed facts.
  factory FamilyTree.fromParts({
    required FamilyTreeId id,
    required String name,
    PersonId? ownerId,
    List<Person> people = const <Person>[],
    List<ParentLink> parentLinks = const <ParentLink>[],
    List<UnionPeriod> unions = const <UnionPeriod>[],
    List<RelationClaim> claims = const <RelationClaim>[],
    List<DuplicateSuspicion> duplicateSuspicions = const <DuplicateSuspicion>[],
    List<MergeRecord> mergeRecords = const <MergeRecord>[],
  }) {
    final String checkedName = _validateTreeName(name);
    final GraphValidationResult result = const GraphValidator().validate(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
    if (!result.isValid) {
      throw FamilyGraphException(result.issues);
    }
    final FamilyTree candidate = FamilyTree._(
      id: id,
      name: checkedName,
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
      mergeRecords: mergeRecords,
    );
    final List<RelationClaim> reconciled = const ClaimRules().reconcile(
      candidate,
    );
    return FamilyTree._(
      id: id,
      name: checkedName,
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: reconciled,
      duplicateSuspicions: duplicateSuspicions,
      mergeRecords: mergeRecords,
    );
  }

  /// Creates an empty tree with only its identity and name.
  factory FamilyTree.create({
    required FamilyTreeId id,
    required String name,
    PersonId? ownerId,
  }) {
    return FamilyTree.fromParts(id: id, name: name, ownerId: ownerId);
  }

  final FamilyTreeId id;

  /// Tree name exactly as entered.
  final String name;

  /// Owner person card when chosen; must be a person in this tree.
  final PersonId? ownerId;

  final List<Person> people;
  final List<ParentLink> parentLinks;
  final List<UnionPeriod> unions;
  final List<RelationClaim> claims;
  final List<DuplicateSuspicion> duplicateSuspicions;
  final List<MergeRecord> mergeRecords;
  final Map<PersonId, Person> _peopleById;
  final Map<PersonId, List<ParentLink>> _parentLinksByChild;
  final Map<PersonId, List<ParentLink>> _parentLinksByParent;
  final Map<PersonId, List<UnionPeriod>> _unionsByPerson;
  final Map<(PersonId, PersonId), List<RelationClaim>> _claimsByPair;
  final Map<PersonId, List<DuplicateSuspicion>> _suspicionsByPerson;

  /// All person identifiers sorted by their stable string value.
  late final List<PersonId> sortedPersonIds = List<PersonId>.unmodifiable(
    (people.map((Person person) => person.id).toList()..sort(
      (PersonId first, PersonId second) => first.value.compareTo(second.value),
    )),
  );

  Person? personById(PersonId personId) => _peopleById[personId];

  bool hasPerson(PersonId personId) => _peopleById.containsKey(personId);

  RelationClaim? claimById(ClaimId claimId) {
    for (final RelationClaim claim in claims) {
      if (claim.id == claimId) {
        return claim;
      }
    }
    return null;
  }

  /// Claims asserted by [subjectId] about [relativeId] in that direction.
  List<RelationClaim> claimsBetween(PersonId subjectId, PersonId relativeId) =>
      _claimsByPair[(subjectId, relativeId)] ?? const <RelationClaim>[];

  List<DuplicateSuspicion> suspicionsOf(PersonId personId) =>
      _suspicionsByPerson[personId] ?? const <DuplicateSuspicion>[];

  List<ParentLink> parentLinksOfChild(PersonId childId) =>
      _parentLinksByChild[childId] ?? const <ParentLink>[];

  List<ParentLink> parentLinksOfParent(PersonId parentId) =>
      _parentLinksByParent[parentId] ?? const <ParentLink>[];

  List<UnionPeriod> unionsOf(PersonId personId) =>
      _unionsByPerson[personId] ?? const <UnionPeriod>[];

  /// Adds a person if their id is not already used in this tree.
  FamilyTreeChange tryAddPerson(Person person) {
    return _apply(
      ownerId: ownerId,
      people: <Person>[...people, person],
      parentLinks: parentLinks,
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Replaces the stored profile of an existing person.
  ///
  /// The identity [Person.id] must already be in this tree; an id from another
  /// tree is rejected with [GraphIssueCode.unknownPerson]. Every other person,
  /// parent link, union, claim and duplicate suspicion stays unchanged and the
  /// candidate graph is revalidated afterwards. Reversed definite dates are
  /// rejected with [GraphIssueCode.deathBeforeBirth] while partial, approximate
  /// and cross-calendar ranges that may overlap are accepted.
  FamilyTreeChange tryUpdatePerson(Person updated) {
    if (!hasPerson(updated.id)) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.unknownPerson,
          message: 'Person "${updated.id.value}" is not in this tree',
          personIds: <PersonId>[updated.id],
        ),
      ]);
    }
    final List<Person> updatedPeople = <Person>[
      for (final Person person in people)
        if (person.id == updated.id) updated else person,
    ];
    return _apply(
      ownerId: ownerId,
      people: updatedPeople,
      parentLinks: parentLinks,
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Adds a parent link if it keeps the graph valid.
  ///
  /// A conflicting second confirmed biological parent for the same role is
  /// rejected; the same claim can be recorded with
  /// [ParentLinkStatus.underReview] and will not be used for lineage.
  FamilyTreeChange tryAddParentLink(ParentLink link) {
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: <ParentLink>[...parentLinks, link],
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Removes an existing parent link and reconciles dependent claims.
  ///
  /// Rejects with [GraphIssueCode.unknownParentLink] when [link] is not an
  /// exact link of this tree. Removing evidence never deletes a claim that
  /// depended on it; the claim stays as a declaration needing confirmation.
  FamilyTreeChange tryRemoveParentLink(ParentLink link) {
    final int index = parentLinks.indexWhere(
      (ParentLink existing) => existing == link,
    );
    if (index < 0) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.unknownParentLink,
          message:
              'No exact ${link.role.name} link from "${link.parentId.value}" '
              'to "${link.childId.value}" exists in this tree',
          personIds: <PersonId>[link.parentId, link.childId],
          role: link.role,
        ),
      ]);
    }
    final List<ParentLink> remaining = <ParentLink>[...parentLinks]
      ..removeAt(index);
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: remaining,
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Removes one person and every link, union, claim or suspicion that
  /// references them.
  ///
  /// The owner card becomes `null` when the removed person was the owner. A
  /// person that is not in this tree is rejected with
  /// [GraphIssueCode.unknownPerson] and the tree stays unchanged. The
  /// candidate graph is revalidated afterwards, so removing a person can never
  /// leave dangling references behind.
  FamilyTreeChange tryRemovePerson(PersonId personId) {
    if (!hasPerson(personId)) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.unknownPerson,
          message: 'Person "${personId.value}" is not in this tree',
          personIds: <PersonId>[personId],
        ),
      ]);
    }
    final List<Person> remainingPeople = <Person>[
      for (final Person person in people)
        if (person.id != personId) person,
    ];
    final List<ParentLink> remainingLinks = <ParentLink>[
      for (final ParentLink link in parentLinks)
        if (link.parentId != personId && link.childId != personId) link,
    ];
    final List<UnionPeriod> remainingUnions = <UnionPeriod>[
      for (final UnionPeriod union in unions)
        if (!union.involves(personId)) union,
    ];
    final List<RelationClaim> remainingClaims = <RelationClaim>[
      for (final RelationClaim claim in claims)
        if (claim.subjectId != personId && claim.relativeId != personId) claim,
    ];
    final List<DuplicateSuspicion> remainingSuspicions = <DuplicateSuspicion>[
      for (final DuplicateSuspicion suspicion in duplicateSuspicions)
        if (!suspicion.involves(personId)) suspicion,
    ];
    return _apply(
      ownerId: ownerId == personId ? null : ownerId,
      people: remainingPeople,
      parentLinks: remainingLinks,
      unions: remainingUnions,
      claims: remainingClaims,
      duplicateSuspicions: remainingSuspicions,
    );
  }

  /// Adds a union record if both parties are in this tree and it is valid.
  FamilyTreeChange tryAddUnion(UnionPeriod union) {
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: <UnionPeriod>[...unions, union],
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Removes an existing union record, leaving people and lineage intact.
  FamilyTreeChange tryRemoveUnion(UnionId unionId) {
    final int index = unions.indexWhere(
      (UnionPeriod union) => union.id == unionId,
    );
    if (index < 0) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.unknownUnion,
          message: 'No union "${unionId.value}" exists in this tree',
        ),
      ]);
    }
    final List<UnionPeriod> remaining = <UnionPeriod>[...unions]
      ..removeAt(index);
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: remaining,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Adds a relation claim without creating placeholder people.
  ///
  /// The stored status is reconciled immediately: a supported claim becomes
  /// verified, a contradicting one moves under review, and otherwise it stays
  /// declared.
  FamilyTreeChange tryAddClaim(RelationClaim claim) {
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: <RelationClaim>[...claims, claim],
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Withdraws a claim by removing it from the tree.
  FamilyTreeChange tryWithdrawClaim(ClaimId claimId) {
    final int index = claims.indexWhere(
      (RelationClaim claim) => claim.id == claimId,
    );
    if (index < 0) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.unknownClaim,
          message: 'No claim "${claimId.value}" exists in this tree',
        ),
      ]);
    }
    final List<RelationClaim> remaining = <RelationClaim>[...claims]
      ..removeAt(index);
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: remaining,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Confirms that a retained declaration is still true.
  ///
  /// A claim awaiting confirmation becomes a plain declaration again, or
  /// immediately verified when supporting evidence exists. Conflict still
  /// keeps it under review.
  FamilyTreeChange tryConfirmClaim(ClaimId claimId) {
    final int index = claims.indexWhere(
      (RelationClaim claim) => claim.id == claimId,
    );
    if (index < 0) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.unknownClaim,
          message: 'No claim "${claimId.value}" exists in this tree',
        ),
      ]);
    }
    final List<RelationClaim> confirmed = <RelationClaim>[
      for (final RelationClaim claim in claims)
        if (claim.id == claimId)
          claim.copyWith(status: ClaimStatus.declared)
        else
          claim,
    ];
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: confirmed,
      duplicateSuspicions: duplicateSuspicions,
    );
  }

  /// Records a suspicion that two person records are duplicates.
  ///
  /// The suspicion is only a review note: it never merges people or changes
  /// which links are used. A correct [tryMergePeople] call resolves it.
  FamilyTreeChange tryRaiseDuplicateSuspicion(DuplicateSuspicion suspicion) {
    return _apply(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: claims,
      duplicateSuspicions: <DuplicateSuspicion>[
        ...duplicateSuspicions,
        suspicion,
      ],
    );
  }

  /// Merges [duplicateId] into [keepId] without ever corrupting the graph.
  ///
  /// Links and unions that reference the duplicate are rewritten to the kept
  /// person, exact duplicate parent links are collapsed and the owner card is
  /// moved when needed. Claims are rewritten to the surviving identifiers:
  /// claims that become self-referential because both endpoints were the two
  /// merged records are removed and duplicate facts collapse to the smallest
  /// claim id. Duplicate suspicions touching the merged records are rewritten
  /// and a suspicion between the two records disappears because the merge
  /// resolves it. The candidate graph is validated afterwards, so merging an
  /// ancestor with a descendant, merging two parties of one union or
  /// introducing a parent role conflict is rejected and this tree stays
  /// unchanged. [mergedPerson] optionally supplies the surviving profile and
  /// must keep [keepId].
  FamilyTreeChange tryMergePeople({
    required PersonId keepId,
    required PersonId duplicateId,
    Person? mergedPerson,
  }) {
    if (mergedPerson != null && mergedPerson.id != keepId) {
      throw ArgumentError.value(
        mergedPerson.id.value,
        'mergedPerson',
        'Merged person must keep the id "${keepId.value}"',
      );
    }
    if (keepId == duplicateId) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.selfMerge,
          message: 'Cannot merge person "${keepId.value}" with themselves',
          personIds: <PersonId>[keepId],
        ),
      ]);
    }
    final Person? keepPerson = personById(keepId);
    final Person? duplicatePerson = personById(duplicateId);
    final List<PersonId> missing = <PersonId>[
      if (keepPerson == null) keepId,
      if (duplicatePerson == null) duplicateId,
    ];
    if (missing.isNotEmpty) {
      return FamilyTreeRejected(<GraphIssue>[
        for (final PersonId id in missing)
          GraphIssue(
            code: GraphIssueCode.unknownPerson,
            message: 'Person "${id.value}" is not in this tree',
            personIds: <PersonId>[id],
          ),
      ]);
    }

    final Person survivor = mergedPerson ?? keepPerson!;
    final List<Person> mergedPeople = <Person>[
      for (final Person person in people)
        if (person.id == keepId)
          survivor
        else if (person.id != duplicateId)
          person,
    ];

    final List<ParentLink> rewrittenLinks = <ParentLink>[];
    final Set<
      (PersonId, PersonId, ParentRole, ParentLinkType, ParentLinkStatus)
    >
    seenLinks =
        <(PersonId, PersonId, ParentRole, ParentLinkType, ParentLinkStatus)>{};
    for (final ParentLink link in parentLinks) {
      final ParentLink rewritten = ParentLink(
        parentId: link.parentId == duplicateId ? keepId : link.parentId,
        childId: link.childId == duplicateId ? keepId : link.childId,
        role: link.role,
        type: link.type,
        status: link.status,
      );
      final (PersonId, PersonId, ParentRole, ParentLinkType, ParentLinkStatus)
      key = (
        rewritten.parentId,
        rewritten.childId,
        rewritten.role,
        rewritten.type,
        rewritten.status,
      );
      if (seenLinks.add(key)) {
        rewrittenLinks.add(rewritten);
      }
    }

    final List<UnionPeriod> rewrittenUnions = <UnionPeriod>[
      for (final UnionPeriod union in unions)
        _rewriteUnion(union, keepId, duplicateId),
    ];

    final List<RelationClaim> rewrittenClaims = _rewriteClaims(
      claims,
      keepId: keepId,
      duplicateId: duplicateId,
    );

    final List<DuplicateSuspicion> rewrittenSuspicions = _rewriteSuspicions(
      duplicateSuspicions,
      keepId: keepId,
      duplicateId: duplicateId,
    );

    final MergeRecord record = MergeRecord(
      keptPersonId: keepId,
      duplicatePersonId: duplicateId,
      previousTree: this,
    );
    final List<MergeRecord> rewrittenRecords = <MergeRecord>[
      ...mergeRecords,
      record,
    ];

    return _apply(
      ownerId: ownerId == duplicateId ? keepId : ownerId,
      people: mergedPeople,
      parentLinks: rewrittenLinks,
      unions: rewrittenUnions,
      claims: rewrittenClaims,
      duplicateSuspicions: rewrittenSuspicions,
      mergeRecords: rewrittenRecords,
    );
  }

  /// Splits a previously merged person back into two records.
  ///
  /// The merge record created by [tryMergePeople] is used to restore the
  /// pre-merge tree state, so both original persons and all of their links,
  /// unions, claims, suspicions and the owner card return exactly as they were.
  /// Returns [FamilyTreeRejected] with [GraphIssueCode.unknownPerson] when no
  /// matching merge record exists.
  FamilyTreeChange _split({
    required PersonId keepId,
    PersonId? duplicateId,
  }) {
    MergeRecord? record;
    for (int i = mergeRecords.length - 1; i >= 0; i--) {
      final MergeRecord candidate = mergeRecords[i];
      if (candidate.keptPersonId == keepId &&
          (duplicateId == null ||
              candidate.duplicatePersonId == duplicateId)) {
        record = candidate;
        break;
      }
    }
    if (record == null) {
      return FamilyTreeRejected(<GraphIssue>[
        GraphIssue(
          code: GraphIssueCode.unknownPerson,
          message: duplicateId == null
              ? 'No merge record exists for person "${keepId.value}"'
              : 'No merge record exists for person "${keepId.value}" and "${duplicateId.value}"',
          personIds: duplicateId == null
              ? <PersonId>[keepId]
              : <PersonId>[keepId, duplicateId],
        ),
      ]);
    }
    // Restore the pre-merge tree, dropping this merge record.
    final FamilyTree restored = record.previousTree;
    return FamilyTreeChanged(restored);
  }

  /// Splits a previously merged person back into two records.
  FamilyTreeChange trySplitPerson({
    PersonId? keepId,
    PersonId? duplicateId,
    PersonId? personId,
    PersonId? mergedId,
  }) {
    final PersonId resolvedKeep = keepId ?? personId ?? mergedId ?? duplicateId!;
    return _split(keepId: resolvedKeep, duplicateId: duplicateId);
  }

  /// Alias of [trySplitPerson].
  FamilyTreeChange tryUnmergePeople({
    required PersonId keepId,
    required PersonId duplicateId,
  }) =>
      _split(keepId: keepId, duplicateId: duplicateId);

  /// Alias of [trySplitPerson].
  FamilyTreeChange tryUnmerge({
    required PersonId keepId,
    required PersonId duplicateId,
  }) =>
      _split(keepId: keepId, duplicateId: duplicateId);

  /// Alias of [trySplitPerson].
  FamilyTreeChange trySplitMergedPerson({
    required PersonId keepId,
    PersonId? duplicateId,
  }) =>
      _split(keepId: keepId, duplicateId: duplicateId);

  /// Alias of [trySplitPerson].
  FamilyTreeChange trySplitMerged({
    required PersonId keepId,
    PersonId? duplicateId,
  }) =>
      _split(keepId: keepId, duplicateId: duplicateId);

  /// Alias of [trySplitPerson].
  FamilyTreeChange unmergePerson({
    required PersonId keepId,
    PersonId? duplicateId,
  }) =>
      _split(keepId: keepId, duplicateId: duplicateId);

  /// Alias of [trySplitPerson].
  FamilyTreeChange splitPerson({
    required PersonId keepId,
    PersonId? duplicateId,
  }) =>
      _split(keepId: keepId, duplicateId: duplicateId);

  FamilyTreeChange _apply({
    required PersonId? ownerId,
    required List<Person> people,
    required List<ParentLink> parentLinks,
    required List<UnionPeriod> unions,
    required List<RelationClaim> claims,
    required List<DuplicateSuspicion> duplicateSuspicions,
    List<MergeRecord> mergeRecords = const <MergeRecord>[],
  }) {
    final GraphValidationResult result = const GraphValidator().validate(
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
    );
    if (!result.isValid) {
      return FamilyTreeRejected(result.issues);
    }
    final FamilyTree candidate = FamilyTree._(
      id: id,
      name: name,
      ownerId: ownerId,
      people: people,
      parentLinks: parentLinks,
      unions: unions,
      claims: claims,
      duplicateSuspicions: duplicateSuspicions,
      mergeRecords: mergeRecords,
    );
    final List<RelationClaim> reconciled = const ClaimRules().reconcile(
      candidate,
    );
    return FamilyTreeChanged(
      FamilyTree._(
        id: id,
        name: name,
        ownerId: ownerId,
        people: people,
        parentLinks: parentLinks,
        unions: unions,
        claims: reconciled,
        duplicateSuspicions: duplicateSuspicions,
        mergeRecords: mergeRecords,
      ),
    );
  }
}

UnionPeriod _rewriteUnion(
  UnionPeriod union,
  PersonId keepId,
  PersonId duplicateId,
) {
  final PersonId personAId = union.personAId == duplicateId
      ? keepId
      : union.personAId;
  final PersonId personBId = union.personBId == duplicateId
      ? keepId
      : union.personBId;
  if (personAId == union.personAId && personBId == union.personBId) {
    return union;
  }
  return UnionPeriod(
    id: union.id,
    personAId: personAId,
    personBId: personBId,
    state: union.state,
    start: union.start,
    end: union.end,
  );
}

List<RelationClaim> _rewriteClaims(
  List<RelationClaim> source, {
  required PersonId keepId,
  required PersonId duplicateId,
}) {
  final List<RelationClaim> rewritten =
      <RelationClaim>[
        for (final RelationClaim claim in source)
          claim.copyWith(
            subjectId: claim.subjectId == duplicateId
                ? keepId
                : claim.subjectId,
            relativeId: claim.relativeId == duplicateId
                ? keepId
                : claim.relativeId,
          ),
      ]..sort(
        (RelationClaim first, RelationClaim second) =>
            first.id.value.compareTo(second.id.value),
      );
  final List<RelationClaim> result = <RelationClaim>[];
  final Set<(PersonId, PersonId, ClaimRelation)> seenFacts =
      <(PersonId, PersonId, ClaimRelation)>{};
  for (final RelationClaim claim in rewritten) {
    if (claim.subjectId == claim.relativeId) {
      continue;
    }
    final (PersonId, PersonId, ClaimRelation) factKey = (
      claim.subjectId,
      claim.relativeId,
      claim.relation,
    );
    if (seenFacts.add(factKey)) {
      result.add(claim);
    }
  }
  return result;
}

List<DuplicateSuspicion> _rewriteSuspicions(
  List<DuplicateSuspicion> source, {
  required PersonId keepId,
  required PersonId duplicateId,
}) {
  final List<DuplicateSuspicion> rewritten =
      <DuplicateSuspicion>[
        for (final DuplicateSuspicion suspicion in source)
          suspicion.copyWith(
            firstPersonId: suspicion.firstPersonId == duplicateId
                ? keepId
                : suspicion.firstPersonId,
            secondPersonId: suspicion.secondPersonId == duplicateId
                ? keepId
                : suspicion.secondPersonId,
          ),
      ]..sort(
        (DuplicateSuspicion first, DuplicateSuspicion second) =>
            first.id.value.compareTo(second.id.value),
      );
  final List<DuplicateSuspicion> result = <DuplicateSuspicion>[];
  final Set<(String, String)> seenPairs = <(String, String)>{};
  for (final DuplicateSuspicion suspicion in rewritten) {
    if (suspicion.firstPersonId == suspicion.secondPersonId) {
      continue;
    }
    final String firstValue = suspicion.firstPersonId.value;
    final String secondValue = suspicion.secondPersonId.value;
    final (String, String) pairKey = firstValue.compareTo(secondValue) <= 0
        ? (firstValue, secondValue)
        : (secondValue, firstValue);
    if (seenPairs.add(pairKey)) {
      result.add(suspicion);
    }
  }
  return result;
}

String _validateIdentifier(String value) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, 'value', 'identifier must not be blank');
  }
  if (value != value.trim()) {
    throw ArgumentError.value(
      value,
      'value',
      'identifier must not have leading or trailing whitespace',
    );
  }
  return value;
}

String _validateTreeName(String name) {
  if (name.trim().isEmpty) {
    throw ArgumentError.value(name, 'name', 'tree name must not be blank');
  }
  return name;
}

Map<PersonId, List<ParentLink>> _groupParentLinksBy(
  List<ParentLink> links,
  PersonId Function(ParentLink link) keyOf,
) {
  final Map<PersonId, List<ParentLink>> grouped =
      <PersonId, List<ParentLink>>{};
  for (final ParentLink link in links) {
    grouped.putIfAbsent(keyOf(link), () => <ParentLink>[]).add(link);
  }
  return Map<PersonId, List<ParentLink>>.unmodifiable(
    <PersonId, List<ParentLink>>{
      for (final MapEntry<PersonId, List<ParentLink>> entry in grouped.entries)
        entry.key: List<ParentLink>.unmodifiable(entry.value),
    },
  );
}

Map<PersonId, List<UnionPeriod>> _groupUnionsByPerson(
  List<UnionPeriod> unions,
) {
  final Map<PersonId, List<UnionPeriod>> grouped =
      <PersonId, List<UnionPeriod>>{};
  for (final UnionPeriod union in unions) {
    grouped.putIfAbsent(union.personAId, () => <UnionPeriod>[]).add(union);
    if (union.personBId != union.personAId) {
      grouped.putIfAbsent(union.personBId, () => <UnionPeriod>[]).add(union);
    }
  }
  return Map<PersonId, List<UnionPeriod>>.unmodifiable(
    <PersonId, List<UnionPeriod>>{
      for (final MapEntry<PersonId, List<UnionPeriod>> entry in grouped.entries)
        entry.key: List<UnionPeriod>.unmodifiable(entry.value),
    },
  );
}

Map<(PersonId, PersonId), List<RelationClaim>> _groupClaimsByPair(
  List<RelationClaim> claims,
) {
  final Map<(PersonId, PersonId), List<RelationClaim>> grouped =
      <(PersonId, PersonId), List<RelationClaim>>{};
  for (final RelationClaim claim in claims) {
    grouped
        .putIfAbsent((
          claim.subjectId,
          claim.relativeId,
        ), () => <RelationClaim>[])
        .add(claim);
  }
  return Map<(PersonId, PersonId), List<RelationClaim>>.unmodifiable(
    <(PersonId, PersonId), List<RelationClaim>>{
      for (final MapEntry<(PersonId, PersonId), List<RelationClaim>> entry
          in grouped.entries)
        entry.key: List<RelationClaim>.unmodifiable(entry.value),
    },
  );
}

Map<PersonId, List<DuplicateSuspicion>> _groupSuspicionsByPerson(
  List<DuplicateSuspicion> suspicions,
) {
  final Map<PersonId, List<DuplicateSuspicion>> grouped =
      <PersonId, List<DuplicateSuspicion>>{};
  for (final DuplicateSuspicion suspicion in suspicions) {
    grouped
        .putIfAbsent(suspicion.firstPersonId, () => <DuplicateSuspicion>[])
        .add(suspicion);
    if (suspicion.secondPersonId != suspicion.firstPersonId) {
      grouped
          .putIfAbsent(suspicion.secondPersonId, () => <DuplicateSuspicion>[])
          .add(suspicion);
    }
  }
  return Map<PersonId, List<DuplicateSuspicion>>.unmodifiable(
    <PersonId, List<DuplicateSuspicion>>{
      for (final MapEntry<PersonId, List<DuplicateSuspicion>> entry
          in grouped.entries)
        entry.key: List<DuplicateSuspicion>.unmodifiable(entry.value),
    },
  );
}
