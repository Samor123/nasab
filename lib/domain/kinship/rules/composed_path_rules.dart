import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../../family/union_period.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';
import '../search_limits.dart';
import 'sibling_rules.dart';

/// Builds the confirmed relation graph allowed for F7 fallback paths.
///
/// Graph edges are bidirectional confirmed biological parent links
/// (`establishesBiologicalLineage`) and explicit unions that preserve affinity
/// titles under T04 (contracted, current, revocably divorced, waiting period,
/// widowed). Claims, adoptive/foster/provisional/under-review links,
/// irrevocably ended or unknown unions and marriages inferred from shared
/// children are never edges. Siblinghood is not
/// a material edge: it is derived when a path contains two consecutive parent
/// steps through the same shared parent and verified by [SiblingRules].
///
/// The adjacency list is deterministic, independent of people/link/union input
/// order, and cached by [FamilyTree] object identity through an [Expando]; the
/// cache is never keyed by tree id or persistence and is released with the tree
/// object.
class ComposedPathRules {
  const ComposedPathRules();

  static int _adjacencyBuildCount = 0;

  /// Number of adjacency indexes built in this isolate, used by structural
  /// cache tests. It is diagnostics only and carries no family data.
  static int get debugAdjacencyBuildCount => _adjacencyBuildCount;

  /// Resets the diagnostics counter for tests.
  static void resetDebugAdjacencyBuildCount() {
    _adjacencyBuildCount = 0;
  }

  /// Starts one bounded breadth-first search from [centerId].
  ///
  /// The search is incremental: each target advances the single shared BFS
  /// only through the layers needed to finalize its level, and later targets
  /// continue the same search. Cost preference for the one selected path per
  /// target is: fewest graph edges, then fewest spouse edges, then
  /// lexicographically smallest sequence of stable edge keys (kind, role,
  /// record and person ids).
  ComposedPathSearch search({
    required FamilyTree tree,
    required PersonId centerId,
    required KinshipSearchLimits limits,
  }) {
    if (!tree.hasPerson(centerId)) {
      throw ArgumentError.value(
        centerId.value,
        'centerId',
        'person is not in tree "${tree.id.value}"',
      );
    }
    return ComposedPathSearch._(tree, centerId, _adjacencyFor(tree), limits);
  }
}

List<PersonId> _sortedLayer(List<PersonId> layer) {
  if (layer.length < 2) {
    return layer;
  }
  return List<PersonId>.of(layer)..sort(
    (PersonId first, PersonId second) => first.value.compareTo(second.value),
  );
}

int _compareCandidates(_Candidate first, _Candidate second) {
  final int spouseOrder = first.spouseCount.compareTo(second.spouseCount);
  if (spouseOrder != 0) {
    return spouseOrder;
  }
  final int parentOrder = first.parentRank.compareTo(second.parentRank);
  if (parentOrder != 0) {
    return parentOrder;
  }
  return _compareEdges(first.edge, second.edge);
}

int _compareEdges(_ComposedEdge first, _ComposedEdge second) {
  final int kindOrder = first.kindOrder.compareTo(second.kindOrder);
  if (kindOrder != 0) {
    return kindOrder;
  }
  if (first.kind == ComposedPathStepKind.spouse) {
    int order = first.union!.id.value.compareTo(second.union!.id.value);
    if (order != 0) {
      return order;
    }
    order = first.fromPersonId.value.compareTo(second.fromPersonId.value);
    if (order != 0) {
      return order;
    }
    return first.toPersonId.value.compareTo(second.toPersonId.value);
  }
  final ParentLink firstLink = first.parentLink!;
  final ParentLink secondLink = second.parentLink!;
  int order = firstLink.role.index.compareTo(secondLink.role.index);
  if (order != 0) {
    return order;
  }
  order = firstLink.parentId.value.compareTo(secondLink.parentId.value);
  if (order != 0) {
    return order;
  }
  order = firstLink.childId.value.compareTo(secondLink.childId.value);
  if (order != 0) {
    return order;
  }
  order = firstLink.type.index.compareTo(secondLink.type.index);
  if (order != 0) {
    return order;
  }
  order = firstLink.status.index.compareTo(secondLink.status.index);
  if (order != 0) {
    return order;
  }
  return first.fromPersonId.value.compareTo(second.fromPersonId.value);
}

final Expando<_ComposedAdjacency> _adjacencyCache = Expando<_ComposedAdjacency>(
  'nasab.f7.composedPathAdjacency',
);

_ComposedAdjacency _adjacencyFor(FamilyTree tree) {
  final _ComposedAdjacency? cached = _adjacencyCache[tree];
  if (cached != null) {
    return cached;
  }
  final Map<PersonId, List<_ComposedEdge>> grouped =
      <PersonId, List<_ComposedEdge>>{};
  void addEdge(_ComposedEdge edge) {
    grouped.putIfAbsent(edge.fromPersonId, () => <_ComposedEdge>[]).add(edge);
  }

  for (final ParentLink link in tree.parentLinks) {
    if (!link.establishesBiologicalLineage) {
      continue;
    }
    addEdge(
      _ComposedEdge(
        fromPersonId: link.childId,
        toPersonId: link.parentId,
        kind: ComposedPathStepKind.toParent,
        parentLink: link,
      ),
    );
    addEdge(
      _ComposedEdge(
        fromPersonId: link.parentId,
        toPersonId: link.childId,
        kind: ComposedPathStepKind.toChild,
        parentLink: link,
      ),
    );
  }
  for (final UnionPeriod union in tree.unions) {
    if (!union.preservesAffinityTitle) {
      continue;
    }
    if (union.personAId == union.personBId) {
      continue;
    }
    addEdge(
      _ComposedEdge(
        fromPersonId: union.personAId,
        toPersonId: union.personBId,
        kind: ComposedPathStepKind.spouse,
        union: union,
      ),
    );
    addEdge(
      _ComposedEdge(
        fromPersonId: union.personBId,
        toPersonId: union.personAId,
        kind: ComposedPathStepKind.spouse,
        union: union,
      ),
    );
  }
  final Map<PersonId, List<_ComposedEdge>> outgoing =
      <PersonId, List<_ComposedEdge>>{};
  for (final MapEntry<PersonId, List<_ComposedEdge>> entry in grouped.entries) {
    outgoing[entry.key] = List<_ComposedEdge>.unmodifiable(entry.value);
  }
  final _ComposedAdjacency built = _ComposedAdjacency(
    Map<PersonId, List<_ComposedEdge>>.unmodifiable(outgoing),
  );
  _adjacencyCache[tree] = built;
  ComposedPathRules._adjacencyBuildCount++;
  return built;
}

/// Result of one bounded F7 breadth-first search from one center.
///
/// At most one such result is retained per [KinshipEngine] instance; switching
/// center replaces it. Targets with a finalized path return evidence even when
/// a later layer hit a search limit; unreached targets report incompleteness
/// only when the search was truncated.
class ComposedPathSearch {
  ComposedPathSearch._(this.tree, this.centerId, this._adjacency, this._limits)
    : _pathNodes = <PersonId, _PathNode>{
        centerId: _PathNode(
          personId: centerId,
          parentId: null,
          edge: null,
          distance: 0,
          spouseCount: 0,
          pathRank: 0,
        ),
      },
      _currentLayer = <PersonId>[centerId];

  final FamilyTree tree;
  final PersonId centerId;
  final _ComposedAdjacency _adjacency;
  final KinshipSearchLimits _limits;
  final Map<PersonId, _PathNode> _pathNodes;
  List<PersonId> _currentLayer;
  int _depth = 0;
  int _expanded = 0;
  bool _exhausted = false;
  bool _truncated = false;
  int? _completedDepth;
  final Map<PersonId, ComposedPathEvidence> _evidenceCache =
      <PersonId, ComposedPathEvidence>{};
  final Map<(PersonId, PersonId), SiblingEvidence?> _siblingCache =
      <(PersonId, PersonId), SiblingEvidence?>{};

  /// Whether the search has expanded every reachable layer within its limits
  /// (or stopped on a configured limit).
  bool get isComplete => _exhausted && !_truncated;

  /// Whether the search has stopped either by exhausting the graph or by a
  /// limit.
  bool get isExhausted => _exhausted;

  /// Depth of the last level whose paths were finalized before any limit hit.
  int? get completedDepth => _completedDepth;

  /// Number of person nodes whose outgoing edges were expanded.
  int get expandedNodeCount => _expanded;

  /// Whether [targetId] has a finalized confirmed path in the current state.
  bool hasPathTo(PersonId targetId) =>
      targetId != centerId && _pathNodes.containsKey(targetId);

  /// Number of people with a finalized path from the center.
  int get reachedPersonCount => _pathNodes.length;

  /// Expands remaining layers to completion, used by structural tests and
  /// callers that need full reachability.
  void exhaust() {
    while (!_exhausted) {
      _expandNextLevel();
    }
  }

  /// Returns the deterministic composed evidence for [targetId], or `null`
  /// when no finalized path exists for it. The shared BFS advances only until
  /// this target's level is finalized or the configured bounds stop it.
  ComposedPathEvidence? evidenceFor(PersonId targetId) {
    final ComposedPathEvidence? cached = _evidenceCache[targetId];
    if (cached != null) {
      return cached;
    }
    if (targetId == centerId) {
      return null;
    }
    while (!_exhausted && !_pathNodes.containsKey(targetId)) {
      _expandNextLevel();
    }
    if (!_pathNodes.containsKey(targetId)) {
      return null;
    }
    final List<_ComposedEdge> rawEdges = <_ComposedEdge>[];
    PersonId cursor = targetId;
    while (cursor != centerId) {
      final _PathNode node = _pathNodes[cursor]!;
      final _ComposedEdge? edge = node.edge;
      final PersonId? parentId = node.parentId;
      if (edge == null || parentId == null) {
        return null;
      }
      rawEdges.add(edge);
      cursor = parentId;
    }
    final List<_ComposedEdge> ordered = rawEdges.reversed.toList(
      growable: false,
    );
    final List<ComposedPathStep> steps = _compressSteps(ordered);
    final ComposedPathEvidence evidence = ComposedPathEvidence(steps: steps);
    _evidenceCache[targetId] = evidence;
    return evidence;
  }

  void _expandNextLevel() {
    if (_exhausted) {
      return;
    }
    if (_currentLayer.isEmpty) {
      _completedDepth = _depth;
      _exhausted = true;
      return;
    }
    if (_depth >= _limits.maxComposedPathLength) {
      if (_hasOutgoingToUndiscovered(_currentLayer)) {
        _truncated = true;
      }
      _completedDepth = _depth;
      _exhausted = true;
      return;
    }
    if (_expanded + _currentLayer.length > _limits.maxComposedVisitedNodes) {
      _truncated = true;
      _completedDepth = _depth > 0 ? _depth - 1 : null;
      _exhausted = true;
      return;
    }
    final Map<PersonId, _Candidate> candidates = <PersonId, _Candidate>{};
    for (final PersonId fromId in _sortedLayer(_currentLayer)) {
      final List<_ComposedEdge>? edges = _adjacency.outgoing[fromId];
      if (edges == null) {
        continue;
      }
      final _PathNode parent = _pathNodes[fromId]!;
      for (final _ComposedEdge edge in edges) {
        final PersonId toId = edge.toPersonId;
        if (_pathNodes.containsKey(toId)) {
          continue;
        }
        final _Candidate candidate = _Candidate(
          fromId: fromId,
          edge: edge,
          spouseCount: parent.spouseCount + (edge.isSpouse ? 1 : 0),
          parentRank: parent.pathRank,
        );
        final _Candidate? existing = candidates[toId];
        if (existing == null || _compareCandidates(candidate, existing) < 0) {
          candidates[toId] = candidate;
        }
      }
    }
    _expanded += _currentLayer.length;
    if (candidates.isEmpty) {
      _completedDepth = _depth;
      _exhausted = true;
      return;
    }
    final List<PersonId> nextLayer = candidates.keys.toList(growable: false)
      ..sort(
        (PersonId first, PersonId second) =>
            first.value.compareTo(second.value),
      );
    // Rank the finalized next-layer paths lexicographically by the complete
    // edge-key sequence. Because every path in this layer has the same
    // length, comparing (parent path rank, edge key) is an exact total order
    // and avoids copying or scanning complete key lists for every candidate.
    final List<PersonId> rankedLayer = List<PersonId>.of(nextLayer)
      ..sort((PersonId first, PersonId second) {
        final _Candidate a = candidates[first]!;
        final _Candidate b = candidates[second]!;
        final int rankOrder = a.parentRank.compareTo(b.parentRank);
        if (rankOrder != 0) {
          return rankOrder;
        }
        final int keyOrder = _compareEdges(a.edge, b.edge);
        if (keyOrder != 0) {
          return keyOrder;
        }
        return first.value.compareTo(second.value);
      });
    final Map<PersonId, int> rankByPerson = <PersonId, int>{
      for (int index = 0; index < rankedLayer.length; index++)
        rankedLayer[index]: index,
    };
    for (final PersonId toId in nextLayer) {
      final _Candidate chosen = candidates[toId]!;
      _pathNodes[toId] = _PathNode(
        personId: toId,
        parentId: chosen.fromId,
        edge: chosen.edge,
        distance: _depth + 1,
        spouseCount: chosen.spouseCount,
        pathRank: rankByPerson[toId]!,
      );
    }
    _currentLayer = nextLayer;
    _depth++;
  }

  bool _hasOutgoingToUndiscovered(List<PersonId> layer) {
    for (final PersonId personId in layer) {
      final List<_ComposedEdge>? edges = _adjacency.outgoing[personId];
      if (edges == null) {
        continue;
      }
      for (final _ComposedEdge edge in edges) {
        if (!_pathNodes.containsKey(edge.toPersonId)) {
          return true;
        }
      }
    }
    return false;
  }

  SiblingEvidence? _siblingEvidenceBetween(
    PersonId firstId,
    PersonId secondId,
  ) {
    final (PersonId, PersonId) key = (firstId, secondId);
    if (_siblingCache.containsKey(key)) {
      return _siblingCache[key];
    }
    final RelationMeaning? meaning = const SiblingRules().evaluate(
      tree: tree,
      centerId: firstId,
      targetId: secondId,
    );
    final RelationEvidence? evidence = meaning?.evidence;
    final SiblingEvidence? sibling = evidence is SiblingEvidence
        ? evidence
        : null;
    _siblingCache[key] = sibling;
    return sibling;
  }

  List<ComposedPathStep> _compressSteps(List<_ComposedEdge> edges) {
    final List<ComposedPathStep> steps = <ComposedPathStep>[];
    int index = 0;
    while (index < edges.length) {
      final _ComposedEdge current = edges[index];
      if (current.kind == ComposedPathStepKind.toParent &&
          index + 1 < edges.length) {
        final _ComposedEdge next = edges[index + 1];
        final ParentLink? up = current.parentLink;
        final ParentLink? down = next.parentLink;
        if (next.kind == ComposedPathStepKind.toChild &&
            up != null &&
            down != null &&
            up.parentId == down.parentId) {
          final PersonId siblingFrom = current.fromPersonId;
          final PersonId siblingTo = next.toPersonId;
          final SiblingEvidence? siblingEvidence = _siblingEvidenceBetween(
            siblingFrom,
            siblingTo,
          );
          if (siblingEvidence != null) {
            steps.add(
              ComposedPathStep(
                kind: ComposedPathStepKind.sibling,
                fromPersonId: siblingFrom,
                toPersonId: siblingTo,
                siblingEvidence: siblingEvidence,
              ),
            );
            index += 2;
            continue;
          }
        }
      }
      steps.add(
        ComposedPathStep(
          kind: current.kind,
          fromPersonId: current.fromPersonId,
          toPersonId: current.toPersonId,
          parentLink: current.parentLink,
          union: current.union,
        ),
      );
      index++;
    }
    return steps;
  }
}

final class _ComposedAdjacency {
  const _ComposedAdjacency(this.outgoing);

  final Map<PersonId, List<_ComposedEdge>> outgoing;
}

final class _ComposedEdge {
  const _ComposedEdge({
    required this.fromPersonId,
    required this.toPersonId,
    required this.kind,
    this.parentLink,
    this.union,
  });

  final PersonId fromPersonId;
  final PersonId toPersonId;
  final ComposedPathStepKind kind;
  final ParentLink? parentLink;
  final UnionPeriod? union;

  bool get isSpouse => kind == ComposedPathStepKind.spouse;

  /// Stable type/role/id key order used for deterministic tie-breaking.
  int get kindOrder => switch (kind) {
    ComposedPathStepKind.toParent => 0,
    ComposedPathStepKind.toChild => 1,
    ComposedPathStepKind.spouse => 2,
    ComposedPathStepKind.sibling => 3,
  };
}

final class _PathNode {
  const _PathNode({
    required this.personId,
    required this.parentId,
    required this.edge,
    required this.distance,
    required this.spouseCount,
    required this.pathRank,
  });

  final PersonId personId;
  final PersonId? parentId;
  final _ComposedEdge? edge;
  final int distance;
  final int spouseCount;
  final int pathRank;
}

final class _Candidate {
  const _Candidate({
    required this.fromId,
    required this.edge,
    required this.spouseCount,
    required this.parentRank,
  });

  final PersonId fromId;
  final _ComposedEdge edge;
  final int spouseCount;
  final int parentRank;
}
