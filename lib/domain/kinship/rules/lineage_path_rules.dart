import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';
import '../search_limits.dart';

/// Derives blood relations beyond direct lineage and siblings by walking
/// confirmed biological ancestry paths across generations.
///
/// A canonical path climbs from the center through confirmed biological
/// parents to a joining ancestor and then descends through confirmed
/// biological children to the target. When the joining ancestor is a strict
/// ancestor on both sides, the first descending child must differ from the
/// child on the center's own branch, and no person is visited twice. Every
/// path therefore represents one simple blood route; climbing above the
/// actual turning point is never counted as an extra relationship.
///
/// Only links that satisfy [ParentLink.establishesBiologicalLineage] are
/// followed: adoptive, foster, provisional and under-review links never
/// create a blood relative. A missing recorded sex is never guessed from a
/// name or from a parent role: it selects an unspecified meaning instead. The
/// parent role of a link decides the side of an ancestor (father or mother),
/// and the explicitly recorded [Person.sex] of an intermediate or target
/// person decides wording such as brother or sister, son or daughter.
///
/// Direct lineage (`father`, `mother`, `son`, `daughter`,
/// `child_unspecified`) and siblings are owned by `LineageRules` and
/// `SiblingRules`; paths of those shapes are skipped here so every relation
/// keeps one rule owner.
class LineagePathRules {
  const LineagePathRules();

  /// Returns one proven meaning per distinct relation code found between
  /// [centerId] and [targetId], sorted by [RelationCode] declaration order.
  ///
  /// When several canonical paths yield the same code, they merge into one
  /// meaning as distinct evidences in deterministic path order: the first
  /// path supplies [RelationMeaning.evidence] and the rest stay in
  /// [RelationMeaning.evidences]. The result never depends on the input order
  /// of people, links or unions. This convenience entry point uses the default
  /// search limits and returns the meanings found.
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

  /// Evaluates lineage paths under explicit [limits].
  ///
  /// [LineagePathEvaluation.isComplete] is `false` whenever the generation,
  /// node-expansion or candidate-path bound was hit before the search could
  /// finish, so callers never treat an incomplete search as proof that no
  /// relation exists. Search order is deterministic, so the meanings found
  /// before a bound is hit are stable as well.
  LineagePathEvaluation evaluateWithLimits({
    required FamilyTree tree,
    required PersonId centerId,
    required PersonId targetId,
    required KinshipSearchLimits limits,
    LineagePathIndex? pathIndex,
  }) {
    if (centerId == targetId) {
      return LineagePathEvaluation(
        meanings: const <RelationMeaning>[],
        isComplete: true,
      );
    }

    final LineagePathIndex index = pathIndex ?? LineagePathIndex(tree);
    final _SearchBudget budget = _SearchBudget(limits);
    final Set<PersonId> targetAncestors = _strictAncestors(
      targetId,
      index,
      budget,
    );
    final List<List<LineageStep>> paths = _canonicalPaths(
      index,
      centerId,
      targetId,
      targetAncestors,
      budget,
    );
    if (paths.isEmpty) {
      return LineagePathEvaluation(
        meanings: const <RelationMeaning>[],
        isComplete: budget.isComplete,
      );
    }

    paths.sort(_comparePathSteps);
    final Map<RelationCode, List<LineagePathEvidence>> evidencesByCode =
        <RelationCode, List<LineagePathEvidence>>{};
    for (final List<LineageStep> steps in paths) {
      final RelationCode? code = _classify(tree, steps);
      if (code == null) {
        continue;
      }
      final List<LineagePathEvidence> evidences = evidencesByCode.putIfAbsent(
        code,
        () => <LineagePathEvidence>[],
      );
      final LineagePathEvidence evidence = LineagePathEvidence(steps: steps);
      if (!evidences.contains(evidence)) {
        evidences.add(evidence);
      }
    }
    if (evidencesByCode.isEmpty) {
      return LineagePathEvaluation(
        meanings: const <RelationMeaning>[],
        isComplete: budget.isComplete,
      );
    }
    final List<RelationMeaning> ordered =
        <RelationMeaning>[
          for (final MapEntry<RelationCode, List<LineagePathEvidence>> entry
              in evidencesByCode.entries)
            RelationMeaning.merged(code: entry.key, evidences: entry.value),
        ]..sort(
          (RelationMeaning first, RelationMeaning second) =>
              first.code.index.compareTo(second.code.index),
        );
    return LineagePathEvaluation(
      meanings: List<RelationMeaning>.unmodifiable(ordered),
      isComplete: budget.isComplete,
    );
  }
}

/// Result of one bounded lineage path search.
class LineagePathEvaluation {
  LineagePathEvaluation({
    required Iterable<RelationMeaning> meanings,
    required this.isComplete,
  }) : meanings = List<RelationMeaning>.unmodifiable(meanings);

  final List<RelationMeaning> meanings;

  /// Whether the complete search finished within the configured limits.
  final bool isComplete;
}

class _SearchBudget {
  _SearchBudget(this.limits);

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

  bool addPath(List<List<LineageStep>> paths, List<LineageStep> path) {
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

final Expando<LineagePathIndex> _lineagePathIndexCache =
    Expando<LineagePathIndex>('LineagePathIndex');

/// Confirmed biological parent and child links indexed once per tree.
///
/// The tree is immutable, so the same index is reused across evaluations and
/// across perspective snapshots for the same tree instance.
class LineagePathIndex {
  factory LineagePathIndex(FamilyTree tree) =>
      _lineagePathIndexCache[tree] ??= LineagePathIndex._(tree);

  LineagePathIndex._(FamilyTree tree) {
    for (final ParentLink link in tree.parentLinks) {
      if (!link.establishesBiologicalLineage) {
        continue;
      }
      _parentsByChild.putIfAbsent(link.childId, () => <ParentLink>[]).add(link);
      _childrenByParent
          .putIfAbsent(link.parentId, () => <ParentLink>[])
          .add(link);
    }
    for (final List<ParentLink> links in _parentsByChild.values) {
      links.sort(_compareLinks);
    }
    for (final List<ParentLink> links in _childrenByParent.values) {
      links.sort(_compareLinks);
    }
  }

  final Map<PersonId, List<ParentLink>> _parentsByChild =
      <PersonId, List<ParentLink>>{};
  final Map<PersonId, List<ParentLink>> _childrenByParent =
      <PersonId, List<ParentLink>>{};

  List<ParentLink> parentsOf(PersonId childId) =>
      _parentsByChild[childId] ?? const <ParentLink>[];

  List<ParentLink> childrenOf(PersonId parentId) =>
      _childrenByParent[parentId] ?? const <ParentLink>[];
}

/// Every node reachable upward from [start] through confirmed biological
/// parent links within the generation bound of [budget]. Used to prune
/// descents that can never reach the target. Deeper ancestors cannot take part
/// in a path within the same generation bound, so truncating this index is not
/// by itself an incomplete search; exhausting the node budget is.
Set<PersonId> _strictAncestors(
  PersonId start,
  LineagePathIndex index,
  _SearchBudget budget,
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

/// Enumerates every simple canonical lineage path from [centerId] to
/// [targetId] within [budget]: an optionally empty ascent followed by an
/// optionally empty descent, never revisiting a person.
List<List<LineageStep>> _canonicalPaths(
  LineagePathIndex index,
  PersonId centerId,
  PersonId targetId,
  Set<PersonId> targetAncestors,
  _SearchBudget budget,
) {
  final List<List<LineageStep>> paths = <List<LineageStep>>[];

  void descend(
    PersonId current,
    List<LineageStep> prefix,
    Set<PersonId> visited,
  ) {
    if (!budget.isComplete) {
      return;
    }
    final int depth = prefix.length;
    if (depth >= budget.limits.maxGenerations) {
      for (final ParentLink link in index.childrenOf(current)) {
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
    for (final ParentLink link in index.childrenOf(current)) {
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
      final List<LineageStep> next = <LineageStep>[
        ...prefix,
        LineageStep(link: link, direction: LineageStepDirection.toChild),
      ];
      if (child == targetId) {
        budget.addPath(paths, next);
        continue;
      }
      if (!targetAncestors.contains(child)) {
        continue;
      }
      if (depth + 1 >= budget.limits.maxGenerations) {
        budget.markIncomplete();
        continue;
      }
      visited.add(child);
      descend(child, next, visited);
      visited.remove(child);
    }
  }

  void ascend(
    PersonId current,
    List<LineageStep> prefix,
    Set<PersonId> visited,
  ) {
    if (!budget.isComplete || !budget.spendNode()) {
      return;
    }
    if (current == targetId) {
      budget.addPath(paths, prefix);
      return;
    }
    if (targetAncestors.contains(current) && !visited.contains(targetId)) {
      descend(current, prefix, visited);
    }
    final int depth = prefix.length;
    final List<ParentLink> parents = index.parentsOf(current);
    if (depth >= budget.limits.maxGenerations) {
      if (parents.any((ParentLink link) => !visited.contains(link.parentId))) {
        budget.markIncomplete();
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
      ascend(parent, <LineageStep>[
        ...prefix,
        LineageStep(link: link, direction: LineageStepDirection.toParent),
      ], visited);
      visited.remove(parent);
    }
  }

  ascend(centerId, const <LineageStep>[], <PersonId>{centerId});
  return paths;
}

/// Maps one canonical path to its stable blood relation code.
///
/// Returns `null` for direct parent-child and sibling shapes owned by the
/// earlier rules.
RelationCode? _classify(FamilyTree tree, List<LineageStep> steps) {
  final int ascent = steps
      .takeWhile(
        (LineageStep step) => step.direction == LineageStepDirection.toParent,
      )
      .length;
  final int descent = steps.length - ascent;

  if (ascent == 0) {
    if (descent == 1) {
      return null;
    }
    return _classifyDescendant(tree, steps, descent);
  }
  if (descent == 0) {
    if (ascent == 1) {
      return null;
    }
    return _classifyAncestor(steps);
  }
  if (ascent == 1 && descent == 1) {
    return null;
  }
  if (ascent == 1) {
    return _classifySiblingBranch(tree, steps, descent);
  }
  return _classifyCollateral(tree, steps, ascent, descent);
}

/// Pure ancestor paths of two or more generations.
RelationCode _classifyAncestor(List<LineageStep> steps) {
  final ParentRole firstRole = steps.first.link.role;
  final ParentRole lastRole = steps.last.link.role;
  if (steps.length == 2) {
    if (firstRole == ParentRole.father) {
      return lastRole == ParentRole.father
          ? RelationCode.paternalGrandfather
          : RelationCode.paternalGrandmother;
    }
    return lastRole == ParentRole.father
        ? RelationCode.maternalGrandfather
        : RelationCode.maternalGrandmother;
  }
  if (firstRole == ParentRole.father) {
    return lastRole == ParentRole.father
        ? RelationCode.paternalGreatGrandfather
        : RelationCode.paternalGreatGrandmother;
  }
  return lastRole == ParentRole.father
      ? RelationCode.maternalGreatGrandfather
      : RelationCode.maternalGreatGrandmother;
}

/// Pure descendant paths of two or more generations below the center.
RelationCode _classifyDescendant(
  FamilyTree tree,
  List<LineageStep> steps,
  int descent,
) {
  final PersonSex? targetSex = tree.personById(steps.last.link.childId)?.sex;
  if (descent >= 3) {
    return _bySex(
      targetSex,
      RelationCode.greatGrandson,
      RelationCode.greatGranddaughter,
      RelationCode.greatGrandchildUnspecified,
    );
  }
  final PersonSex? firstChildSex = tree
      .personById(steps.first.link.childId)
      ?.sex;
  if (firstChildSex == PersonSex.male) {
    return _bySex(
      targetSex,
      RelationCode.sonsSon,
      RelationCode.sonsDaughter,
      RelationCode.sonsChildUnspecified,
    );
  }
  if (firstChildSex == PersonSex.female) {
    return _bySex(
      targetSex,
      RelationCode.daughtersSon,
      RelationCode.daughtersDaughter,
      RelationCode.daughtersChildUnspecified,
    );
  }
  return _bySex(
    targetSex,
    RelationCode.grandson,
    RelationCode.granddaughter,
    RelationCode.grandchildUnspecified,
  );
}

/// Descendants of a sibling of the center (ascent one, descent two or more).
RelationCode _classifySiblingBranch(
  FamilyTree tree,
  List<LineageStep> steps,
  int descent,
) {
  final PersonSex? siblingSex = tree.personById(steps[1].link.childId)?.sex;
  final PersonSex? targetSex = tree.personById(steps.last.link.childId)?.sex;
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

/// Collateral paths through a parent or a higher ancestor (ascent two or more,
/// descent one or more): uncles, aunts, cousins and their further branches.
RelationCode _classifyCollateral(
  FamilyTree tree,
  List<LineageStep> steps,
  int ascent,
  int descent,
) {
  final bool paternalSide = steps.first.link.role == ParentRole.father;
  final PersonSex? branchSiblingSex = tree
      .personById(steps[ascent].link.childId)
      ?.sex;
  final PersonSex? targetSex = tree.personById(steps.last.link.childId)?.sex;

  if (descent == 1) {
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

int _compareLinks(ParentLink first, ParentLink second) {
  int order = first.role.index.compareTo(second.role.index);
  if (order != 0) {
    return order;
  }
  order = first.parentId.value.compareTo(second.parentId.value);
  if (order != 0) {
    return order;
  }
  return first.childId.value.compareTo(second.childId.value);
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
