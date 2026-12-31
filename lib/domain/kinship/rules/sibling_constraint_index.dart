import '../../family/claim.dart';
import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../relation_evidence.dart';

/// A sibling type derived for a structurally generic sibling proof from
/// qualified parent-slot constraints, with the declarations that proved it.
class SiblingConstraintRefinement {
  SiblingConstraintRefinement({
    required this.kind,
    required Iterable<ClaimId> supportingClaimIds,
  }) : supportingClaimIds = _sortedClaimIds(supportingClaimIds) {
    if (kind == SiblingKind.unspecified) {
      throw ArgumentError.value(
        kind,
        'kind',
        'a refinement must name full, paternal or maternal siblinghood',
      );
    }
  }

  final SiblingKind kind;
  final List<ClaimId> supportingClaimIds;
}

/// Pure parent-slot constraint index used to refine generic structural
/// siblings from specific sibling declarations involving a third party.
///
/// Each person has a father slot and a mother slot. Confirmed biological links
/// bind a slot to a constant parent identifier; unknown slots stay symbolic
/// variables. The nine specific sibling declaration types add equality and
/// inequality constraints between those slots:
///
/// - full: father equal and mother equal
/// - paternal: father equal and mother different
/// - maternal: mother equal and father different
///
/// Equality constraints merge slots with union-find. A connected equality
/// component is inconsistent when it contains two different constants or an
/// inequality inside the same component; only that component is disabled.
/// Unknown variables may close equality/inequality relations, but no person,
/// parent link or declaration is ever created. Declarations between the
/// queried pair itself are excluded so the direct directional F13 path keeps
/// its existing behavior. This index is built once per immutable tree identity
/// and cached with an `Expando`.
class SiblingConstraintIndex {
  SiblingConstraintIndex._(
    this._tree,
    this._slotNodes,
    this._parent,
    this._rootConsistent,
    this._inequalityClaims,
    this._equalityClaims,
    this._directPairClaims,
  );

  static final Expando<SiblingConstraintIndex> _cache =
      Expando<SiblingConstraintIndex>('SiblingConstraintIndex');

  /// Returns the cached index for [tree], building it once on first use.
  factory SiblingConstraintIndex.forTree(FamilyTree tree) =>
      _cache[tree] ??= SiblingConstraintIndex._build(tree);

  final FamilyTree _tree;
  final Map<(PersonId, ParentRole), int> _slotNodes;
  final List<int> _parent;
  final List<bool> _rootConsistent;
  final Map<(int, int), List<ClaimId>> _inequalityClaims;
  final Map<int, List<ClaimId>> _equalityClaims;
  final Map<(PersonId, PersonId), List<ClaimId>> _directPairClaims;

  /// Refines [evidence] for [centerId]/[targetId] when constraints prove
  /// full, paternal or maternal siblinghood; otherwise returns `null`.
  ///
  /// Specific declarations between the queried pair in either direction are
  /// excluded deterministically before evaluating the constraints, while a
  /// declaration with one third-party endpoint remains included.
  SiblingConstraintRefinement? refinementFor({
    required PersonId centerId,
    required PersonId targetId,
    required SiblingEvidence evidence,
  }) {
    if (evidence.kind != SiblingKind.unspecified ||
        evidence.sharedParentIds.isEmpty) {
      return null;
    }
    final List<ClaimId>? directIds =
        _directPairClaims[_pairKey(centerId, targetId)];
    final SiblingConstraintIndex active = directIds == null || directIds.isEmpty
        ? this
        : SiblingConstraintIndex._build(
            _tree,
            excludedClaimIds: directIds.toSet(),
          );
    return active._refineEvidence(
      centerId: centerId,
      targetId: targetId,
      evidence: evidence,
    );
  }

  SiblingConstraintRefinement? _refineEvidence({
    required PersonId centerId,
    required PersonId targetId,
    required SiblingEvidence evidence,
  }) {
    final Set<PersonId> shared = evidence.sharedParentIds.toSet();
    bool sharedRole(ParentRole role) {
      final bool centerHas = evidence.centerParentLinks.any(
        (ParentLink link) =>
            link.role == role && shared.contains(link.parentId),
      );
      final bool targetHas = evidence.targetParentLinks.any(
        (ParentLink link) =>
            link.role == role && shared.contains(link.parentId),
      );
      return centerHas && targetHas;
    }

    final bool sharedFather = sharedRole(ParentRole.father);
    final bool sharedMother = sharedRole(ParentRole.mother);
    if (sharedFather == sharedMother) {
      return null;
    }
    final ParentRole comparedRole = sharedFather
        ? ParentRole.mother
        : ParentRole.father;
    final int? centerSlot = _slotNodes[(centerId, comparedRole)];
    final int? targetSlot = _slotNodes[(targetId, comparedRole)];
    if (centerSlot == null || targetSlot == null) {
      return null;
    }
    final int centerRoot = _find(centerSlot);
    final int targetRoot = _find(targetSlot);
    if (centerRoot == targetRoot) {
      if (!_rootConsistent[centerRoot]) {
        return null;
      }
      return SiblingConstraintRefinement(
        kind: SiblingKind.full,
        supportingClaimIds: _equalityClaims[centerRoot] ?? const <ClaimId>[],
      );
    }
    if (!_rootConsistent[centerRoot] || !_rootConsistent[targetRoot]) {
      return null;
    }
    final (int, int) edgeKey = centerRoot < targetRoot
        ? (centerRoot, targetRoot)
        : (targetRoot, centerRoot);
    final List<ClaimId>? edgeClaims = _inequalityClaims[edgeKey];
    if (edgeClaims == null || edgeClaims.isEmpty) {
      return null;
    }
    final Set<ClaimId> supporting = <ClaimId>{
      ...edgeClaims,
      ...?_equalityClaims[centerRoot],
      ...?_equalityClaims[targetRoot],
    };
    return SiblingConstraintRefinement(
      kind: sharedFather ? SiblingKind.paternal : SiblingKind.maternal,
      supportingClaimIds: supporting,
    );
  }

  int _find(int node) {
    int root = node;
    while (_parent[root] != root) {
      root = _parent[root];
    }
    int current = node;
    while (_parent[current] != current) {
      final int next = _parent[current];
      _parent[current] = root;
      current = next;
    }
    return root;
  }

  factory SiblingConstraintIndex._build(
    FamilyTree tree, {
    Set<ClaimId> excludedClaimIds = const <ClaimId>{},
  }) {
    final List<Person> people = tree.people.toList()
      ..sort((Person first, Person second) {
        return first.id.value.compareTo(second.id.value);
      });
    final Map<PersonId, int> personIndex = <PersonId, int>{
      for (int index = 0; index < people.length; index++)
        people[index].id: index,
    };
    final int slotCount = people.length * 2;
    final int nodeCount = people.length * 3;
    final Map<(PersonId, ParentRole), int> slotNodes =
        <(PersonId, ParentRole), int>{};
    final Map<PersonId, int> constantNodes = <PersonId, int>{};
    for (int index = 0; index < people.length; index++) {
      final PersonId personId = people[index].id;
      slotNodes[(personId, ParentRole.father)] = index * 2;
      slotNodes[(personId, ParentRole.mother)] = index * 2 + 1;
      constantNodes[personId] = slotCount + index;
    }

    final List<int> parent = List<int>.generate(
      nodeCount,
      (int index) => index,
    );
    final List<int> sizes = List<int>.filled(nodeCount, 1);
    int find(int node) {
      int root = node;
      while (parent[root] != root) {
        root = parent[root];
      }
      int current = node;
      while (parent[current] != current) {
        final int next = parent[current];
        parent[current] = root;
        current = next;
      }
      return root;
    }

    bool union(int first, int second) {
      int firstRoot = find(first);
      int secondRoot = find(second);
      if (firstRoot == secondRoot) {
        return false;
      }
      if (sizes[firstRoot] < sizes[secondRoot]) {
        final int swap = firstRoot;
        firstRoot = secondRoot;
        secondRoot = swap;
      }
      parent[secondRoot] = firstRoot;
      sizes[firstRoot] += sizes[secondRoot];
      return true;
    }

    for (final ParentLink link in tree.parentLinks) {
      if (!link.establishesBiologicalLineage) {
        continue;
      }
      final int? childSlot = slotNodes[(link.childId, link.role)];
      final int? parentConstant = constantNodes[link.parentId];
      if (childSlot == null || parentConstant == null) {
        continue;
      }
      union(childSlot, parentConstant);
    }
    final List<int> initialRoot = List<int>.generate(nodeCount, find);

    final List<RelationClaim> qualifiedClaims =
        tree.claims
            .where(
              (RelationClaim claim) =>
                  _kindForRelation(claim.relation) != null &&
                  claim.status != ClaimStatus.underReview &&
                  !excludedClaimIds.contains(claim.id),
            )
            .toList()
          ..sort(_compareClaims);
    final Map<(PersonId, PersonId), List<ClaimId>> directPairClaims =
        <(PersonId, PersonId), List<ClaimId>>{};
    final List<_ClaimConstraint> constraints = <_ClaimConstraint>[];
    for (final RelationClaim claim in qualifiedClaims) {
      directPairClaims
          .putIfAbsent(_pairKey(claim.subjectId, claim.relativeId), () => [])
          .add(claim.id);
      final int? subjectIndex = personIndex[claim.subjectId];
      final int? relativeIndex = personIndex[claim.relativeId];
      if (subjectIndex == null || relativeIndex == null) {
        continue;
      }
      final SiblingKind kind = _kindForRelation(claim.relation)!;
      final int subjectFather = subjectIndex * 2;
      final int subjectMother = subjectIndex * 2 + 1;
      final int relativeFather = relativeIndex * 2;
      final int relativeMother = relativeIndex * 2 + 1;
      final List<(int, int)> equalities;
      final List<(int, int)> inequalities;
      switch (kind) {
        case SiblingKind.full:
          equalities = <(int, int)>[
            (subjectFather, relativeFather),
            (subjectMother, relativeMother),
          ];
          inequalities = const <(int, int)>[];
        case SiblingKind.paternal:
          equalities = <(int, int)>[(subjectFather, relativeFather)];
          inequalities = <(int, int)>[(subjectMother, relativeMother)];
        case SiblingKind.maternal:
          equalities = <(int, int)>[(subjectMother, relativeMother)];
          inequalities = <(int, int)>[(subjectFather, relativeFather)];
        case SiblingKind.unspecified:
          continue;
      }
      constraints.add(
        _ClaimConstraint(
          id: claim.id,
          equalities: equalities,
          inequalities: inequalities,
        ),
      );
      for (final (int first, int second) in equalities) {
        union(first, second);
      }
    }

    final List<int> roots = List<int>.generate(nodeCount, find);
    final List<bool> consistent = List<bool>.filled(nodeCount, true);
    final Map<int, PersonId> constantByRoot = <int, PersonId>{};
    for (int index = 0; index < people.length; index++) {
      final PersonId personId = people[index].id;
      final int root = roots[slotCount + index];
      final PersonId? existing = constantByRoot[root];
      if (existing != null && existing != personId) {
        consistent[root] = false;
      } else {
        constantByRoot[root] = personId;
      }
    }
    final Map<int, Set<ClaimId>> equalityClaimSets = <int, Set<ClaimId>>{};
    final Map<(int, int), Set<ClaimId>> inequalityClaimSets =
        <(int, int), Set<ClaimId>>{};
    for (final _ClaimConstraint constraint in constraints) {
      for (final (int first, int second) in constraint.equalities) {
        if (initialRoot[first] != initialRoot[second]) {
          equalityClaimSets
              .putIfAbsent(roots[first], () => <ClaimId>{})
              .add(constraint.id);
        }
      }
      for (final (int first, int second) in constraint.inequalities) {
        final int firstRoot = roots[first];
        final int secondRoot = roots[second];
        if (firstRoot == secondRoot) {
          consistent[firstRoot] = false;
        } else {
          final (int, int) edgeKey = firstRoot < secondRoot
              ? (firstRoot, secondRoot)
              : (secondRoot, firstRoot);
          inequalityClaimSets
              .putIfAbsent(edgeKey, () => <ClaimId>{})
              .add(constraint.id);
        }
      }
    }
    final Map<int, List<ClaimId>> equalityClaims = <int, List<ClaimId>>{
      for (final MapEntry<int, Set<ClaimId>> entry in equalityClaimSets.entries)
        entry.key: _sortedClaimIds(entry.value),
    };
    final Map<(int, int), List<ClaimId>> inequalityClaims =
        <(int, int), List<ClaimId>>{
          for (final MapEntry<(int, int), Set<ClaimId>> entry
              in inequalityClaimSets.entries)
            entry.key: _sortedClaimIds(entry.value),
        };
    final Map<(PersonId, PersonId), List<ClaimId>> sortedDirectPairClaims =
        <(PersonId, PersonId), List<ClaimId>>{
          for (final MapEntry<(PersonId, PersonId), List<ClaimId>> entry
              in directPairClaims.entries)
            entry.key: _sortedClaimIds(entry.value),
        };
    return SiblingConstraintIndex._(
      tree,
      slotNodes,
      parent,
      consistent,
      inequalityClaims,
      equalityClaims,
      sortedDirectPairClaims,
    );
  }
}

class _ClaimConstraint {
  const _ClaimConstraint({
    required this.id,
    required this.equalities,
    required this.inequalities,
  });

  final ClaimId id;
  final List<(int, int)> equalities;
  final List<(int, int)> inequalities;
}

SiblingKind? _kindForRelation(ClaimRelation relation) => switch (relation) {
  ClaimRelation.fullBrother ||
  ClaimRelation.fullSister ||
  ClaimRelation.fullSiblingUnspecified => SiblingKind.full,
  ClaimRelation.paternalBrother ||
  ClaimRelation.paternalSister ||
  ClaimRelation.paternalSiblingUnspecified => SiblingKind.paternal,
  ClaimRelation.maternalBrother ||
  ClaimRelation.maternalSister ||
  ClaimRelation.maternalSiblingUnspecified => SiblingKind.maternal,
  _ => null,
};

(PersonId, PersonId) _pairKey(PersonId first, PersonId second) {
  return first.value.compareTo(second.value) <= 0
      ? (first, second)
      : (second, first);
}

int _compareClaims(RelationClaim first, RelationClaim second) {
  int order = first.id.value.compareTo(second.id.value);
  if (order != 0) {
    return order;
  }
  order = first.subjectId.value.compareTo(second.subjectId.value);
  if (order != 0) {
    return order;
  }
  order = first.relativeId.value.compareTo(second.relativeId.value);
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

List<ClaimId> _sortedClaimIds(Iterable<ClaimId> ids) {
  final List<ClaimId> sorted = ids.toSet().toList()
    ..sort(
      (ClaimId first, ClaimId second) => first.value.compareTo(second.value),
    );
  return List<ClaimId>.unmodifiable(sorted);
}
