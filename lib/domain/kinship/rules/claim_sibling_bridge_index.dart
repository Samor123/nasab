import '../../family/claim.dart';
import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../relation_evidence.dart';
import 'lineage_path_rules.dart';

/// Pure index of declared-sibling bridges between real people.
///
/// The index is built once per immutable [FamilyTree] object identity and
/// cached with an [Expando]. It never mutates the tree, never creates a person
/// or parent link and never changes a claim status. Only the twelve sibling
/// claim relations with status `declared`, `verified` or `needsConfirmation`
/// are eligible; `underReview` claims and uncle/aunt claims are ignored.
///
/// For each unordered pair the strongest compatible specified kind wins
/// (`full`, `paternal` or `maternal`) and absorbs any number of `unspecified`
/// declarations; two different specified kinds cancel the bridge. The
/// confirmed-parent contradiction matrix is applied defensively on top of the
/// stored statuses, including the stricter `unspecified` rule. Direct
/// parent-child pairs, ancestor/descendant pairs, co-parents and pairs that
/// already share a confirmed biological parent are excluded.
class ClaimSiblingBridgeIndex {
  ClaimSiblingBridgeIndex._(
    List<DeclaredSiblingBridge> bridges,
    Map<PersonId, List<DeclaredSiblingBridge>> bridgesByPerson,
    Map<(PersonId, PersonId), DeclaredSiblingBridge> bridgeByPair,
  ) : bridges = List<DeclaredSiblingBridge>.unmodifiable(bridges),
      _bridgesByPerson = bridgesByPerson,
      _bridgeByPair = bridgeByPair;

  static final Expando<ClaimSiblingBridgeIndex> _cache =
      Expando<ClaimSiblingBridgeIndex>('ClaimSiblingBridgeIndex');
  static int _buildCount = 0;

  /// Monotonic number of indexes built. Tests compare deltas to prove the
  /// cache is reused per tree identity and rebuilt for new tree objects.
  static int get buildCount => _buildCount;

  /// Returns the cached index for [tree], building it once on first use.
  factory ClaimSiblingBridgeIndex.forTree(FamilyTree tree) =>
      _cache[tree] ??= _build(tree);

  /// All eligible bridges sorted by canonical endpoint identifiers.
  final List<DeclaredSiblingBridge> bridges;

  final Map<PersonId, List<DeclaredSiblingBridge>> _bridgesByPerson;
  final Map<(PersonId, PersonId), DeclaredSiblingBridge> _bridgeByPair;

  /// Bridges incident to [personId] sorted by the other endpoint identifier.
  List<DeclaredSiblingBridge> bridgesFor(PersonId personId) =>
      _bridgesByPerson[personId] ?? const <DeclaredSiblingBridge>[];

  /// Canonical bridge between two people in either orientation, if any.
  DeclaredSiblingBridge? bridgeBetween(PersonId first, PersonId second) =>
      _bridgeByPair[_pairKey(first, second)];

  /// Merges raw claims between two people into one canonical bridge without
  /// consulting tree parent links.
  ///
  /// This pure helper is used by the index builder and directly by tests for
  /// the twelve-relation/status/source/direction matrix. Claims not connecting
  /// [firstPersonId] and [secondPersonId], self claims, uncle/aunt relations
  /// and `underReview` claims are ignored. The returned bridge endpoints are
  /// ordered by identifier value regardless of the passed order.
  static DeclaredSiblingBridge? mergedBridge({
    required PersonId firstPersonId,
    required PersonId secondPersonId,
    required Iterable<RelationClaim> claims,
  }) {
    if (firstPersonId == secondPersonId) {
      return null;
    }
    final (PersonId first, PersonId second) = _orderedPair(
      firstPersonId,
      secondPersonId,
    );
    final Set<SiblingKind> specifiedKinds = <SiblingKind>{};
    final List<ClaimId> sourceIds = <ClaimId>[];
    for (final RelationClaim claim in claims) {
      if (claim.status == ClaimStatus.underReview) {
        continue;
      }
      if (claim.subjectId == claim.relativeId) {
        continue;
      }
      final bool connectsPair =
          (claim.subjectId == first && claim.relativeId == second) ||
          (claim.subjectId == second && claim.relativeId == first);
      if (!connectsPair) {
        continue;
      }
      final SiblingKind? kind = _siblingKindForRelation(claim.relation);
      if (kind == null) {
        continue;
      }
      sourceIds.add(claim.id);
      if (kind != SiblingKind.unspecified) {
        specifiedKinds.add(kind);
      }
    }
    if (sourceIds.isEmpty || specifiedKinds.length > 1) {
      return null;
    }
    final SiblingKind kind = specifiedKinds.isEmpty
        ? SiblingKind.unspecified
        : specifiedKinds.single;
    return DeclaredSiblingBridge(
      firstPersonId: first,
      secondPersonId: second,
      kind: kind,
      claimIds: sourceIds,
    );
  }

  static ClaimSiblingBridgeIndex _build(FamilyTree tree) {
    _buildCount++;
    final LineagePathIndex lineageIndex = LineagePathIndex(tree);

    final Map<PersonId, Map<ParentRole, PersonId>> confirmedParents =
        <PersonId, Map<ParentRole, PersonId>>{};
    final Map<PersonId, Set<PersonId>> confirmedParentIds =
        <PersonId, Set<PersonId>>{};
    final List<ParentLink> links = tree.parentLinks.toList()
      ..sort(_compareParentLinks);
    for (final ParentLink link in links) {
      if (!link.establishesBiologicalLineage) {
        continue;
      }
      confirmedParents.putIfAbsent(
        link.childId,
        () => <ParentRole, PersonId>{},
      )[link.role] = link.parentId;
      confirmedParentIds
          .putIfAbsent(link.childId, () => <PersonId>{})
          .add(link.parentId);
    }

    final Set<(PersonId, PersonId)> coParentPairs = <(PersonId, PersonId)>{};
    for (final Set<PersonId> parents in confirmedParentIds.values) {
      if (parents.length < 2) {
        continue;
      }
      final List<PersonId> sorted = parents.toList()..sort(_comparePersonIds);
      for (int first = 0; first < sorted.length; first++) {
        for (int second = first + 1; second < sorted.length; second++) {
          coParentPairs.add(_orderedPair(sorted[first], sorted[second]));
        }
      }
    }

    final Map<(PersonId, PersonId), List<RelationClaim>> claimsByPair =
        <(PersonId, PersonId), List<RelationClaim>>{};
    for (final RelationClaim claim in tree.claims) {
      if (claim.status == ClaimStatus.underReview ||
          claim.subjectId == claim.relativeId) {
        continue;
      }
      if (_siblingKindForRelation(claim.relation) == null) {
        continue;
      }
      if (!tree.hasPerson(claim.subjectId) ||
          !tree.hasPerson(claim.relativeId)) {
        continue;
      }
      claimsByPair
          .putIfAbsent(
            _pairKey(claim.subjectId, claim.relativeId),
            () => <RelationClaim>[],
          )
          .add(claim);
    }

    final Map<PersonId, Set<PersonId>> ancestorCache =
        <PersonId, Set<PersonId>>{};
    Set<PersonId> ancestorsOf(PersonId personId) {
      final Set<PersonId>? cached = ancestorCache[personId];
      if (cached != null) {
        return cached;
      }
      final Set<PersonId> ancestors = <PersonId>{};
      final Set<PersonId> visited = <PersonId>{personId};
      final List<PersonId> stack = <PersonId>[
        ...lineageIndex
            .parentsOf(personId)
            .map((ParentLink link) => link.parentId),
      ];
      while (stack.isNotEmpty) {
        final PersonId current = stack.removeLast();
        if (!visited.add(current)) {
          continue;
        }
        ancestors.add(current);
        for (final ParentLink link in lineageIndex.parentsOf(current)) {
          if (!visited.contains(link.parentId)) {
            stack.add(link.parentId);
          }
        }
      }
      ancestorCache[personId] = ancestors;
      return ancestors;
    }

    bool hasDirectConfirmedLink(PersonId first, PersonId second) {
      final Set<PersonId>? firstParents = confirmedParentIds[first];
      final Set<PersonId>? secondParents = confirmedParentIds[second];
      return (firstParents?.contains(second) ?? false) ||
          (secondParents?.contains(first) ?? false);
    }

    bool sharesConfirmedParent(PersonId first, PersonId second) {
      final Set<PersonId>? firstParents = confirmedParentIds[first];
      final Set<PersonId>? secondParents = confirmedParentIds[second];
      if (firstParents == null || secondParents == null) {
        return false;
      }
      for (final PersonId parentId in firstParents) {
        if (secondParents.contains(parentId)) {
          return true;
        }
      }
      return false;
    }

    bool contradiction(
      DeclaredSiblingBridge bridge,
      Map<ParentRole, PersonId> firstParents,
      Map<ParentRole, PersonId> secondParents,
    ) {
      bool knownSame(ParentRole role) {
        final PersonId? firstParent = firstParents[role];
        final PersonId? secondParent = secondParents[role];
        return firstParent != null &&
            secondParent != null &&
            firstParent == secondParent;
      }

      bool knownDifferent(ParentRole role) {
        final PersonId? firstParent = firstParents[role];
        final PersonId? secondParent = secondParents[role];
        return firstParent != null &&
            secondParent != null &&
            firstParent != secondParent;
      }

      return switch (bridge.kind) {
        SiblingKind.full =>
          knownDifferent(ParentRole.father) ||
              knownDifferent(ParentRole.mother),
        SiblingKind.paternal =>
          knownDifferent(ParentRole.father) || knownSame(ParentRole.mother),
        SiblingKind.maternal =>
          knownDifferent(ParentRole.mother) || knownSame(ParentRole.father),
        SiblingKind.unspecified =>
          knownDifferent(ParentRole.father) &&
              knownDifferent(ParentRole.mother),
      };
    }

    final List<_PersonPair> pairs = claimsByPair.keys.toList()
      ..sort((_PersonPair first, _PersonPair second) {
        final int order = first.$1.value.compareTo(second.$1.value);
        if (order != 0) {
          return order;
        }
        return first.$2.value.compareTo(second.$2.value);
      });

    final List<DeclaredSiblingBridge> bridges = <DeclaredSiblingBridge>[];
    final Map<(PersonId, PersonId), DeclaredSiblingBridge> bridgeByPair =
        <(PersonId, PersonId), DeclaredSiblingBridge>{};
    for (final (PersonId first, PersonId second) in pairs) {
      final DeclaredSiblingBridge? bridge = mergedBridge(
        firstPersonId: first,
        secondPersonId: second,
        claims: claimsByPair[(first, second)]!,
      );
      if (bridge == null) {
        continue;
      }
      if (contradiction(
        bridge,
        confirmedParents[first] ?? const <ParentRole, PersonId>{},
        confirmedParents[second] ?? const <ParentRole, PersonId>{},
      )) {
        continue;
      }
      if (hasDirectConfirmedLink(first, second) ||
          sharesConfirmedParent(first, second) ||
          coParentPairs.contains((first, second)) ||
          ancestorsOf(first).contains(second) ||
          ancestorsOf(second).contains(first)) {
        continue;
      }
      bridges.add(bridge);
      bridgeByPair[(first, second)] = bridge;
    }

    final Map<PersonId, List<DeclaredSiblingBridge>> adjacency =
        <PersonId, List<DeclaredSiblingBridge>>{};
    for (final DeclaredSiblingBridge bridge in bridges) {
      adjacency
          .putIfAbsent(bridge.firstPersonId, () => <DeclaredSiblingBridge>[])
          .add(bridge);
      adjacency
          .putIfAbsent(bridge.secondPersonId, () => <DeclaredSiblingBridge>[])
          .add(bridge);
    }
    final Map<PersonId, List<DeclaredSiblingBridge>> sortedAdjacency =
        <PersonId, List<DeclaredSiblingBridge>>{};
    for (final MapEntry<PersonId, List<DeclaredSiblingBridge>> entry
        in adjacency.entries) {
      final List<DeclaredSiblingBridge> list = entry.value.toList()
        ..sort((DeclaredSiblingBridge first, DeclaredSiblingBridge second) {
          final PersonId? firstOther = first.otherSide(entry.key);
          final PersonId? secondOther = second.otherSide(entry.key);
          final int order = _comparePersonIds(firstOther!, secondOther!);
          if (order != 0) {
            return order;
          }
          return first.firstPersonId.value.compareTo(
            second.firstPersonId.value,
          );
        });
      sortedAdjacency[entry.key] = List<DeclaredSiblingBridge>.unmodifiable(
        list,
      );
    }
    return ClaimSiblingBridgeIndex._(
      bridges,
      Map<PersonId, List<DeclaredSiblingBridge>>.unmodifiable(sortedAdjacency),
      Map<(PersonId, PersonId), DeclaredSiblingBridge>.unmodifiable(
        bridgeByPair,
      ),
    );
  }
}

typedef _PersonPair = (PersonId, PersonId);

SiblingKind? _siblingKindForRelation(ClaimRelation relation) =>
    switch (relation) {
      ClaimRelation.fullBrother ||
      ClaimRelation.fullSister ||
      ClaimRelation.fullSiblingUnspecified => SiblingKind.full,
      ClaimRelation.paternalBrother ||
      ClaimRelation.paternalSister ||
      ClaimRelation.paternalSiblingUnspecified => SiblingKind.paternal,
      ClaimRelation.maternalBrother ||
      ClaimRelation.maternalSister ||
      ClaimRelation.maternalSiblingUnspecified => SiblingKind.maternal,
      ClaimRelation.brotherUnspecified ||
      ClaimRelation.sisterUnspecified ||
      ClaimRelation.siblingUnspecified => SiblingKind.unspecified,
      _ => null,
    };

(PersonId, PersonId) _orderedPair(PersonId first, PersonId second) =>
    first.value.compareTo(second.value) <= 0
    ? (first, second)
    : (second, first);

(PersonId, PersonId) _pairKey(PersonId first, PersonId second) =>
    _orderedPair(first, second);

int _comparePersonIds(PersonId first, PersonId second) =>
    first.value.compareTo(second.value);

int _compareParentLinks(ParentLink first, ParentLink second) {
  int order = first.role.index.compareTo(second.role.index);
  if (order != 0) {
    return order;
  }
  order = first.parentId.value.compareTo(second.parentId.value);
  if (order != 0) {
    return order;
  }
  order = first.childId.value.compareTo(second.childId.value);
  if (order != 0) {
    return order;
  }
  order = first.type.index.compareTo(second.type.index);
  if (order != 0) {
    return order;
  }
  return first.status.index.compareTo(second.status.index);
}
