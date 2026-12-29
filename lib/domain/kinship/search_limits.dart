/// Bounds applied to the bounded lineage-path search of [KinshipEngine].
///
/// Direct lineage, sibling checks and explicit union records are local and
/// remain complete. The cross-generation lineage path search is the part that
/// can grow with wide or deep trees. When a bound is hit, the resolution is
/// reported as incomplete instead of concluding that no relation exists.
class KinshipSearchLimits {
  const KinshipSearchLimits({
    this.maxGenerations = 32,
    this.maxVisitedNodes = 20000,
    this.maxCandidatePaths = 2048,
    this.maxComposedVisitedNodes = 20000,
    this.maxComposedPathLength = 10000,
  }) : assert(maxGenerations > 0, 'maxGenerations must be positive'),
       assert(maxVisitedNodes > 0, 'maxVisitedNodes must be positive'),
       assert(maxCandidatePaths > 0, 'maxCandidatePaths must be positive'),
       assert(
         maxComposedVisitedNodes > 0,
         'maxComposedVisitedNodes must be positive',
       ),
       assert(
         maxComposedPathLength > 0,
         'maxComposedPathLength must be positive',
       );

  /// Maximum number of parent/child steps in one canonical lineage path.
  final int maxGenerations;

  /// Maximum number of node expansions during one path search.
  final int maxVisitedNodes;

  /// Maximum number of candidate lineage paths kept for classification.
  final int maxCandidatePaths;

  /// Maximum number of person nodes expanded by one F7 composed-path BFS for
  /// one center. The default covers a complete 10,000-person tree.
  final int maxComposedVisitedNodes;

  /// Maximum number of graph edges in one F7 composed path. The default covers
  /// any simple path in a complete 10,000-person tree.
  final int maxComposedPathLength;
}
