import '../../family/claim.dart';
import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';
import '../resolution/evidence_merger.dart';
import '../search_limits.dart';
import 'claim_sibling_bridge_index.dart';
import 'lineage_path_rules.dart';

/// Result of one bounded claim-derived lineage path search.
class ClaimLineagePathEvaluation {
  ClaimLineagePathEvaluation({
    required Iterable<RelationMeaning> meanings,
    required this.isComplete,
  }) : meanings = List<RelationMeaning>.unmodifiable(meanings);

  final List<RelationMeaning> meanings;

  /// Whether the complete search finished within the configured limits.
  final bool isComplete;
}

/// Derives blood relations from one declared-sibling bridge at most.
///
/// This is a separate pure layer called by [KinshipEngine] only after the
/// baseline pipeline returned an exact complete `undetermined` result with no
/// pending claims and no direct claim between the pair in either direction. It
/// never modifies [LineagePathRules], `ClaimRules`, `SiblingRules` or any
/// stored tree record.
///
/// The canonical path is a simple real ascent through confirmed biological
/// parent links to bridge side `A`, one [ClaimSiblingBridgeIndex] bridge
/// `A <-> B`, then a simple real descent through confirmed biological child
/// links from `B` to the target. The bridge counts as one ascent step and one
/// descent step for classification and distance, reproduces the existing
/// [RelationCode] classifications of equivalent confirmed paths and never
/// emits a direct parent, child or sibling code. No placeholder person, fake
/// parent link or symbolic identifier is created.
class ClaimLineagePathRules {
  const ClaimLineagePathRules();

  /// Convenience entry point using the default search limits.
  List<RelationMeaning> evaluateAll({
    required FamilyTree tree,
    required PersonId centerId,
    required PersonId targetId,
  }) {
    return evaluateWithLimits(
      tree: tree,
      centerId: centerId,
      targetId: targetId,
      limits: const KinshipSearchLimits(),
    ).meanings;
  }

  /// Evaluates claim-derived lineages under [limits].
  ///
  /// Passing [bridgeIndex] or [pathIndex] reuses an already cached index.
  /// Deterministic ordering never depends on the input order of people,
  /// parent links or claims.
  ClaimLineagePathEvaluation evaluateWithLimits({
    required FamilyTree tree,
    required PersonId centerId,
    required PersonId targetId,
    required KinshipSearchLimits limits,
    ClaimSiblingBridgeIndex? bridgeIndex,
    LineagePathIndex? pathIndex,
  }) {
    if (centerId == targetId) {
      return ClaimLineagePathEvaluation(
        meanings: const <RelationMeaning>[],
        isComplete: true,
      );
    }
    final LineagePathIndex index = pathIndex ?? LineagePathIndex(tree);
    final ClaimSiblingBridgeIndex bridges =
        bridgeIndex ?? ClaimSiblingBridgeIndex.forTree(tree);
    final _ClaimSearchBudget budget = _ClaimSearchBudget(limits);
    final Set<PersonId> targetAncestors = _strictAncestors(
      targetId,
      index,
      budget,
    );
    if (!budget.isComplete) {
      return ClaimLineagePathEvaluation(
        meanings: const <RelationMeaning>[],
        isComplete: false,
      );
    }

    final List<_ClaimPath> paths = <_ClaimPath>[];
    final Set<PersonId> visited = <PersonId>{centerId};

    void descend({
      required PersonId bridgeFromId,
      required PersonId bridgeToId,
      required DeclaredSiblingBridge bridge,
      required PersonId node,
      required List<LineageStep> ascentSteps,
      required List<LineageStep> descentPrefix,
      required int usedLength,
    }) {
      if (!budget.isComplete) {
        return;
      }
      if (usedLength >= limits.maxGenerations) {
        for (final ParentLink link in index.childrenOf(node)) {
          final PersonId child = link.childId;
          if (visited.contains(child)) {
            continue;
          }
          if (child == targetId || targetAncestors.contains(child)) {
            budget.markIncomplete();
            break;
          }
        }
        return;
      }
      for (final ParentLink link in index.childrenOf(node)) {
        if (!budget.isComplete) {
          return;
        }
        final PersonId child = link.childId;
        if (visited.contains(child)) {
          continue;
        }
        if (!budget.spendNode()) {
          return;
        }
        final List<LineageStep> nextDescent = <LineageStep>[
          ...descentPrefix,
          LineageStep(link: link, direction: LineageStepDirection.toChild),
        ];
        if (child == targetId) {
          if (!budget.addPath(
            paths,
            _ClaimPath(
              ascentSteps: ascentSteps,
              bridge: bridge,
              bridgeFromId: bridgeFromId,
              bridgeToId: bridgeToId,
              descentSteps: nextDescent,
            ),
          )) {
            return;
          }
          continue;
        }
        if (!targetAncestors.contains(child)) {
          continue;
        }
        if (usedLength + 1 >= limits.maxGenerations) {
          budget.markIncomplete();
          continue;
        }
        visited.add(child);
        descend(
          bridgeFromId: bridgeFromId,
          bridgeToId: bridgeToId,
          bridge: bridge,
          node: child,
          ascentSteps: ascentSteps,
          descentPrefix: nextDescent,
          usedLength: usedLength + 1,
        );
        visited.remove(child);
      }
    }

    void ascend({
      required PersonId node,
      required List<LineageStep> ascentPrefix,
    }) {
      if (!budget.isComplete || !budget.spendNode()) {
        return;
      }
      final int realAscent = ascentPrefix.length;
      final List<DeclaredSiblingBridge> incident = bridges.bridgesFor(node);
      if (realAscent + 2 > limits.maxGenerations) {
        if (incident.isNotEmpty) {
          budget.markIncomplete();
        }
      } else {
        for (final DeclaredSiblingBridge bridge in incident) {
          if (!budget.isComplete) {
            return;
          }
          final PersonId? other = bridge.otherSide(node);
          if (other == null || visited.contains(other)) {
            continue;
          }
          // Each bridge traversal counts as one visited node.
          if (!budget.spendNode()) {
            return;
          }
          final int usedLength = realAscent + 2;
          if (other == targetId) {
            if (!budget.addPath(
              paths,
              _ClaimPath(
                ascentSteps: ascentPrefix,
                bridge: bridge,
                bridgeFromId: node,
                bridgeToId: other,
                descentSteps: const <LineageStep>[],
              ),
            )) {
              return;
            }
            continue;
          }
          visited.add(other);
          descend(
            bridgeFromId: node,
            bridgeToId: other,
            bridge: bridge,
            node: other,
            ascentSteps: ascentPrefix,
            descentPrefix: const <LineageStep>[],
            usedLength: usedLength,
          );
          visited.remove(other);
        }
      }

      final List<ParentLink> parents = index.parentsOf(node);
      if (parents.isEmpty) {
        return;
      }
      if (realAscent + 2 >= limits.maxGenerations) {
        // Further ascent could only feed a bridge beyond the generation bound.
        for (final ParentLink link in parents) {
          if (!visited.contains(link.parentId)) {
            budget.markIncomplete();
            break;
          }
        }
        return;
      }
      for (final ParentLink link in parents) {
        if (!budget.isComplete) {
          return;
        }
        final PersonId parent = link.parentId;
        if (!visited.add(parent)) {
          continue;
        }
        ascend(
          node: parent,
          ascentPrefix: <LineageStep>[
            ...ascentPrefix,
            LineageStep(link: link, direction: LineageStepDirection.toParent),
          ],
        );
        visited.remove(parent);
      }
    }

    ascend(node: centerId, ascentPrefix: const <LineageStep>[]);

    if (paths.isEmpty) {
      return ClaimLineagePathEvaluation(
        meanings: const <RelationMeaning>[],
        isComplete: budget.isComplete,
      );
    }

    paths.sort(_compareClaimPaths);
    final Map<RelationCode, List<ClaimDerivedLineageEvidence>> evidencesByCode =
        <RelationCode, List<ClaimDerivedLineageEvidence>>{};
    final Map<RelationCode, Set<ClaimId>> supportingByCode =
        <RelationCode, Set<ClaimId>>{};
    for (final _ClaimPath path in paths) {
      final RelationCode? code = _classifyBridgePath(tree, path);
      if (code == null) {
        continue;
      }
      final ClaimDerivedLineageEvidence evidence = ClaimDerivedLineageEvidence(
        ascendingSteps: path.ascentSteps,
        bridgeFromPersonId: path.bridgeFromId,
        bridgeToPersonId: path.bridgeToId,
        bridge: path.bridge,
        descendingSteps: path.descentSteps,
      );
      final List<ClaimDerivedLineageEvidence> evidences = evidencesByCode
          .putIfAbsent(code, () => <ClaimDerivedLineageEvidence>[]);
      if (!evidences.contains(evidence)) {
        evidences.add(evidence);
      }
      supportingByCode
          .putIfAbsent(code, () => <ClaimId>{})
          .addAll(path.bridge.claimIds);
    }
    if (evidencesByCode.isEmpty) {
      return ClaimLineagePathEvaluation(
        meanings: const <RelationMeaning>[],
        isComplete: budget.isComplete,
      );
    }
    final List<RelationMeaning> meanings =
        <RelationMeaning>[
          for (final MapEntry<RelationCode, List<ClaimDerivedLineageEvidence>>
              entry
              in evidencesByCode.entries)
            RelationMeaning.merged(
              code: entry.key,
              evidences: EvidenceMerger.sortedUniqueEvidences(entry.value),
              supportingClaimIds: supportingByCode[entry.key]!,
            ),
        ]..sort(
          (RelationMeaning first, RelationMeaning second) =>
              first.code.index.compareTo(second.code.index),
        );
    return ClaimLineagePathEvaluation(
      meanings: meanings,
      isComplete: budget.isComplete,
    );
  }
}

class _ClaimSearchBudget {
  _ClaimSearchBudget(this.limits);

  final KinshipSearchLimits limits;
  int visitedNodes = 0;
  bool isComplete = true;

  bool spendNode() {
    if (!isComplete) {
      return false;
    }
    if (visitedNodes >= limits.maxVisitedNodes) {
      isComplete = false;
      return false;
    }
    visitedNodes++;
    return true;
  }

  bool addPath(List<_ClaimPath> paths, _ClaimPath path) {
    if (!isComplete) {
      return false;
    }
    if (paths.length >= limits.maxCandidatePaths) {
      isComplete = false;
      return false;
    }
    paths.add(path);
    return true;
  }

  void markIncomplete() {
    isComplete = false;
  }
}

class _ClaimPath {
  const _ClaimPath({
    required this.ascentSteps,
    required this.bridge,
    required this.bridgeFromId,
    required this.bridgeToId,
    required this.descentSteps,
  });

  final List<LineageStep> ascentSteps;
  final DeclaredSiblingBridge bridge;
  final PersonId bridgeFromId;
  final PersonId bridgeToId;
  final List<LineageStep> descentSteps;
}

/// Strict confirmed biological ancestors of [start] within the generation
/// bound, mirroring the bounded lineage-path index so descents can be pruned.
Set<PersonId> _strictAncestors(
  PersonId start,
  LineagePathIndex index,
  _ClaimSearchBudget budget,
) {
  final Set<PersonId> ancestors = <PersonId>{};
  final Set<PersonId> seen = <PersonId>{start};
  final List<(PersonId, int)> stack = <(PersonId, int)>[(start, 0)];
  while (stack.isNotEmpty) {
    final (PersonId current, int depth) = stack.removeLast();
    if (!budget.spendNode()) {
      break;
    }
    if (depth >= budget.limits.maxGenerations) {
      continue;
    }
    for (final ParentLink link in index.parentsOf(current).reversed) {
      final PersonId parent = link.parentId;
      ancestors.add(parent);
      if (seen.add(parent)) {
        stack.add((parent, depth + 1));
      }
    }
  }
  return ancestors;
}

/// Classifies one claim-derived path using the same decision tree as
/// [LineagePathRules] on the virtual canonical shape
/// `(realAscent + 1, realDescent + 1)`.
RelationCode? _classifyBridgePath(FamilyTree tree, _ClaimPath path) {
  final int realAscent = path.ascentSteps.length;
  final int realDescent = path.descentSteps.length;
  final int ascent = realAscent + 1;
  final int descent = realDescent + 1;
  if (ascent == 1 && descent == 1) {
    // Direct bridge endpoints only; direct claims stay with ClaimEvidence.
    return null;
  }
  final PersonId targetId = realDescent == 0
      ? path.bridgeToId
      : path.descentSteps.last.link.childId;
  final PersonSex? targetSex = tree.personById(targetId)?.sex;

  if (ascent == 1) {
    // Real ascent zero: descendants of the bridge endpoint B (realDescent>=1).
    final PersonSex? siblingSex = tree.personById(path.bridgeToId)?.sex;
    if (descent == 2) {
      if (siblingSex == PersonSex.male) {
        return _bySex(
          targetSex,
          RelationCode.brothersSon,
          RelationCode.brothersDaughter,
          RelationCode.brothersChildUnspecified,
        );
      }
      if (siblingSex == PersonSex.female) {
        return _bySex(
          targetSex,
          RelationCode.sistersSon,
          RelationCode.sistersDaughter,
          RelationCode.sistersChildUnspecified,
        );
      }
      return _bySex(
        targetSex,
        RelationCode.siblingsSon,
        RelationCode.siblingsDaughter,
        RelationCode.siblingsChildUnspecified,
      );
    }
    return _bySex(
      targetSex,
      RelationCode.siblingsDescendantMale,
      RelationCode.siblingsDescendantFemale,
      RelationCode.siblingsDescendantUnspecified,
    );
  }

  // Ascent >= 2 means at least one real ascent step; its role decides the side.
  final bool paternalSide =
      path.ascentSteps.first.link.role == ParentRole.father;
  final PersonSex? branchSiblingSex = tree.personById(path.bridgeToId)?.sex;

  if (descent == 1) {
    // Target is B itself (realDescent == 0).
    if (ascent == 2) {
      if (paternalSide) {
        return _bySex(
          branchSiblingSex,
          RelationCode.paternalUncle,
          RelationCode.paternalAunt,
          RelationCode.fatherSiblingUnspecified,
        );
      }
      return _bySex(
        branchSiblingSex,
        RelationCode.maternalUncle,
        RelationCode.maternalAunt,
        RelationCode.motherSiblingUnspecified,
      );
    }
    if (paternalSide) {
      return _bySex(
        branchSiblingSex,
        RelationCode.paternalGreatUncle,
        RelationCode.paternalGreatAunt,
        RelationCode.paternalGreatSiblingUnspecified,
      );
    }
    return _bySex(
      branchSiblingSex,
      RelationCode.maternalGreatUncle,
      RelationCode.maternalGreatAunt,
      RelationCode.maternalGreatSiblingUnspecified,
    );
  }

  if (ascent == 2 && descent == 2) {
    if (paternalSide) {
      if (branchSiblingSex == PersonSex.male) {
        return _bySex(
          targetSex,
          RelationCode.paternalUncleSon,
          RelationCode.paternalUncleDaughter,
          RelationCode.paternalUncleChildUnspecified,
        );
      }
      if (branchSiblingSex == PersonSex.female) {
        return _bySex(
          targetSex,
          RelationCode.paternalAuntSon,
          RelationCode.paternalAuntDaughter,
          RelationCode.paternalAuntChildUnspecified,
        );
      }
      return _bySex(
        targetSex,
        RelationCode.paternalCousinMale,
        RelationCode.paternalCousinFemale,
        RelationCode.paternalCousinUnspecified,
      );
    }
    if (branchSiblingSex == PersonSex.male) {
      return _bySex(
        targetSex,
        RelationCode.maternalUncleSon,
        RelationCode.maternalUncleDaughter,
        RelationCode.maternalUncleChildUnspecified,
      );
    }
    if (branchSiblingSex == PersonSex.female) {
      return _bySex(
        targetSex,
        RelationCode.maternalAuntSon,
        RelationCode.maternalAuntDaughter,
        RelationCode.maternalAuntChildUnspecified,
      );
    }
    return _bySex(
      targetSex,
      RelationCode.maternalCousinMale,
      RelationCode.maternalCousinFemale,
      RelationCode.maternalCousinUnspecified,
    );
  }

  if (paternalSide) {
    return _bySex(
      targetSex,
      RelationCode.paternalDistantCousinMale,
      RelationCode.paternalDistantCousinFemale,
      RelationCode.paternalDistantCousinUnspecified,
    );
  }
  return _bySex(
    targetSex,
    RelationCode.maternalDistantCousinMale,
    RelationCode.maternalDistantCousinFemale,
    RelationCode.maternalDistantCousinUnspecified,
  );
}

RelationCode _bySex(
  PersonSex? sex,
  RelationCode male,
  RelationCode female,
  RelationCode unspecified,
) {
  return switch (sex) {
    PersonSex.male => male,
    PersonSex.female => female,
    null => unspecified,
  };
}

int _compareClaimPaths(_ClaimPath first, _ClaimPath second) {
  int order = _comparePathSteps(first.ascentSteps, second.ascentSteps);
  if (order != 0) {
    return order;
  }
  order = first.bridgeFromId.value.compareTo(second.bridgeFromId.value);
  if (order != 0) {
    return order;
  }
  order = first.bridgeToId.value.compareTo(second.bridgeToId.value);
  if (order != 0) {
    return order;
  }
  order = first.bridge.firstPersonId.value.compareTo(
    second.bridge.firstPersonId.value,
  );
  if (order != 0) {
    return order;
  }
  order = first.bridge.secondPersonId.value.compareTo(
    second.bridge.secondPersonId.value,
  );
  if (order != 0) {
    return order;
  }
  order = first.bridge.kind.index.compareTo(second.bridge.kind.index);
  if (order != 0) {
    return order;
  }
  order = _compareClaimIdLists(first.bridge.claimIds, second.bridge.claimIds);
  if (order != 0) {
    return order;
  }
  return _comparePathSteps(first.descentSteps, second.descentSteps);
}

int _comparePathSteps(List<LineageStep> first, List<LineageStep> second) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = _compareStep(first[index], second[index]);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}

int _compareStep(LineageStep first, LineageStep second) {
  int order = first.direction.index.compareTo(second.direction.index);
  if (order != 0) {
    return order;
  }
  order = first.link.role.index.compareTo(second.link.role.index);
  if (order != 0) {
    return order;
  }
  order = first.link.parentId.value.compareTo(second.link.parentId.value);
  if (order != 0) {
    return order;
  }
  return first.link.childId.value.compareTo(second.link.childId.value);
}

int _compareClaimIdLists(List<ClaimId> first, List<ClaimId> second) {
  final int shared = first.length < second.length
      ? first.length
      : second.length;
  for (int index = 0; index < shared; index++) {
    final int order = first[index].value.compareTo(second[index].value);
    if (order != 0) {
      return order;
    }
  }
  return first.length.compareTo(second.length);
}
