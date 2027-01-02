import 'dart:collection';
import 'dart:math' as math;

import '../family/claim.dart';
import '../family/family_tree.dart';
import '../family/parent_link.dart';
import '../family/person.dart';
import '../family/union_period.dart';
import 'edge_route.dart';
import 'node_position.dart';

/// Horizontal reading direction of a tree layout.
///
/// The layout is computed in semantic RTL coordinates (leading side = larger
/// X) and mirrored exactly for [ltr]. [rtl] is the default for the Arabic app.
enum LayoutDirection { rtl, ltr }

/// Abstract metrics for the vertical tree layout (decision 0042).
///
/// All values are logical units and independent of Flutter. Positive gaps
/// guarantee that distinct cards never overlap for any input tree.
class TreeLayoutMetrics {
  const TreeLayoutMetrics({
    this.cardWidth = 136,
    this.cardHeight = 76,
    this.coupleGap = 16,
    this.unitGap = 24,
    this.rowGap = 56,
    this.padding = 24,
    this.direction = LayoutDirection.rtl,
  }) : assert(cardWidth > 0),
       assert(cardHeight > 0),
       assert(coupleGap > 0),
       assert(unitGap > 0),
       assert(rowGap > 0),
       assert(padding >= 0);

  final double cardWidth;
  final double cardHeight;

  /// Horizontal gap between the two cards of the same couple unit.
  final double coupleGap;

  /// Minimum horizontal gap between neighbouring units in one row.
  final double unitGap;

  /// Minimum vertical gap between two generation rows.
  final double rowGap;

  /// Outer margin around the canvas.
  final double padding;

  /// Default reading direction used when [TreeLayout.compute] gets no override.
  final LayoutDirection direction;

  double get rowStride => cardHeight + rowGap;

  TreeLayoutMetrics copyWith({LayoutDirection? direction}) => TreeLayoutMetrics(
    cardWidth: cardWidth,
    cardHeight: cardHeight,
    coupleGap: coupleGap,
    unitGap: unitGap,
    rowGap: rowGap,
    padding: padding,
    direction: direction ?? this.direction,
  );

  @override
  bool operator ==(Object other) =>
      other is TreeLayoutMetrics &&
      other.cardWidth == cardWidth &&
      other.cardHeight == cardHeight &&
      other.coupleGap == coupleGap &&
      other.unitGap == unitGap &&
      other.rowGap == rowGap &&
      other.padding == padding &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(
    cardWidth,
    cardHeight,
    coupleGap,
    unitGap,
    rowGap,
    padding,
    direction,
  );
}

/// Measured quality and invariant counters of one computed layout (0042).
class LayoutStats {
  const LayoutStats({
    required this.crossings,
    required this.initialCrossings,
    required this.horizontalEdgeSpanSum,
    required this.displacementSum,
    required this.centeringMax,
    required this.centeringMean,
    required this.siblingSplits,
    required this.parentRowViolations,
    required this.hardConstraintViolations,
    required this.weightedCost,
    required this.initialWeightedCost,
    required this.generationCycleBreaks,
    this.proximityInversions = 0,
    this.initialProximityInversions = 0,
    this.ancestorAlignmentViolations = 0,
    this.ancestorAlignmentMax = 0,
    this.ancestorAlignmentMean = 0,
    this.ancestorOrderCycleBreaks = 0,
    this.siblingOrderCycleBreaks = 0,
    this.visibleCrossings = 0,
    this.initialVisibleCrossings = 0,
    this.laneSwapsAccepted = 0,
    this.laneSwapsRejected = 0,
    this.laneSwapCycleSkips = 0,
  });

  static const LayoutStats empty = LayoutStats(
    crossings: 0,
    initialCrossings: 0,
    horizontalEdgeSpanSum: 0,
    displacementSum: 0,
    centeringMax: 0,
    centeringMean: 0,
    siblingSplits: 0,
    parentRowViolations: 0,
    hardConstraintViolations: 0,
    weightedCost: 0,
    initialWeightedCost: 0,
    generationCycleBreaks: 0,
  );

  final int crossings;
  final int initialCrossings;
  final double horizontalEdgeSpanSum;
  final double displacementSum;
  final double centeringMax;
  final double centeringMean;
  final int siblingSplits;
  final int parentRowViolations;
  final int hardConstraintViolations;
  final double weightedCost;

  /// Weighted cost of the raw constrained initial order before any block
  /// reordering or sweeps, measured with the same final-geometry formula.
  final double initialWeightedCost;

  /// Number of unit-level parent constraints dropped to break generation
  /// cycles deterministically when a conflicting component falls back.
  final int generationCycleBreaks;

  /// Proximity inversions around the center unit coordinate after ordering
  /// (decision 0045); zero when no active center input is supplied.
  final int proximityInversions;

  /// Proximity inversions of the raw constrained order before proximity
  /// optimization (decision 0045).
  final int initialProximityInversions;

  /// Confirmed biological ancestor-spine edges whose parent anchor is not in
  /// the direct parent row or deviates horizontally by more than `1e-6`
  /// (decision 0046); zero without an active center.
  final int ancestorAlignmentViolations;

  /// Largest horizontal deviation between a spine parent anchor and its child
  /// reference card (decision 0046); zero without an active center.
  final double ancestorAlignmentMax;

  /// Arithmetic mean of the spine alignment deviations (decision 0046).
  final double ancestorAlignmentMean;

  /// Local ancestor-branch ordering edges dropped to break a cycle while
  /// collecting hard row constraints (decision 0046), independent from
  /// [generationCycleBreaks].
  final int ancestorOrderCycleBreaks;

  /// Sibling-age ordering edges dropped deterministically to break a cycle
  /// within one row component (decision 0047); zero without such a conflict.
  final int siblingOrderCycleBreaks;

  /// Distinct visible crossings of actual routed segments inside each open
  /// row gap after all L02/L03 constraints and lane-rank trials (decision
  /// 0048); separate from the ordering metric [crossings].
  final int visibleCrossings;

  /// Visible crossings of the final constrained geometry before lane-rank
  /// trials (decision 0048).
  final int initialVisibleCrossings;

  /// Deterministic lane-rank swaps accepted because they strictly reduced
  /// visible crossings while every card stayed fixed (decision 0048).
  final int laneSwapsAccepted;

  /// Lane-rank swap candidates rejected because they did not strictly reduce
  /// visible crossings; the original route is kept (decision 0048).
  final int laneSwapsRejected;

  /// Candidate lane permutations skipped because an earlier trial already
  /// visited that permutation, preventing cycles (decision 0048).
  final int laneSwapCycleSkips;
}

/// One drawing unit of the layout: a couple unit or a standalone person.
class LayoutUnit {
  const LayoutUnit({
    required this.key,
    required this.occurrenceIds,
    required this.generation,
    required this.isCouple,
  });

  final String key;
  final List<OccurrenceId> occurrenceIds;
  final int generation;
  final bool isCouple;
}

/// Unified registry of every drawn occurrence keyed by person identity.
///
/// Repeated positions only duplicate the drawn card; each person keeps one
/// identity and one primary (home) occurrence. Counting distinct people always
/// uses this registry ([distinctPersonCount]) rather than the number of drawn
/// cards ([totalOccurrenceCount]).
class OccurrenceRegistry {
  OccurrenceRegistry._(
    Map<PersonId, List<NodePosition>> byPerson,
    this._byOccurrence,
    this._primaryByPerson,
  ) : _byPerson = byPerson,
      people = List<PersonId>.unmodifiable(byPerson.keys);

  /// Builds a registry from a set of layout nodes.
  ///
  /// Throws [ArgumentError] when occurrence ids repeat or a person has no
  /// single primary occurrence.
  factory OccurrenceRegistry.fromNodes(Iterable<NodePosition> nodes) {
    final Map<PersonId, List<NodePosition>> grouped =
        <PersonId, List<NodePosition>>{};
    final Map<OccurrenceId, NodePosition> byOccurrence =
        <OccurrenceId, NodePosition>{};
    for (final NodePosition node in nodes) {
      if (byOccurrence.containsKey(node.occurrenceId)) {
        throw ArgumentError.value(
          node.occurrenceId.value,
          'nodes',
          'duplicate occurrence id',
        );
      }
      byOccurrence[node.occurrenceId] = node;
      grouped.putIfAbsent(node.personId, () => <NodePosition>[]).add(node);
    }

    final List<PersonId> sortedPeople = grouped.keys.toList()
      ..sort(
        (PersonId first, PersonId second) =>
            first.value.compareTo(second.value),
      );
    final Map<PersonId, List<NodePosition>> byPerson =
        <PersonId, List<NodePosition>>{};
    final Map<PersonId, NodePosition> primaryByPerson =
        <PersonId, NodePosition>{};
    for (final PersonId personId in sortedPeople) {
      final List<NodePosition> occurrences = grouped[personId]!;
      occurrences.sort((NodePosition first, NodePosition second) {
        if (first.isPrimary != second.isPrimary) {
          return first.isPrimary ? -1 : 1;
        }
        return first.occurrenceId.value.compareTo(second.occurrenceId.value);
      });
      final List<NodePosition> primary = occurrences
          .where((NodePosition node) => node.isPrimary)
          .toList(growable: false);
      if (primary.length != 1) {
        throw ArgumentError.value(
          personId.value,
          'nodes',
          'each person needs exactly one primary occurrence',
        );
      }
      byPerson[personId] = List<NodePosition>.unmodifiable(occurrences);
      primaryByPerson[personId] = primary.single;
    }

    return OccurrenceRegistry._(
      Map<PersonId, List<NodePosition>>.unmodifiable(byPerson),
      Map<OccurrenceId, NodePosition>.unmodifiable(byOccurrence),
      Map<PersonId, NodePosition>.unmodifiable(primaryByPerson),
    );
  }

  /// Empty registry used for an empty tree layout.
  factory OccurrenceRegistry.empty() => OccurrenceRegistry._(
    const <PersonId, List<NodePosition>>{},
    const <OccurrenceId, NodePosition>{},
    const <PersonId, NodePosition>{},
  );

  final Map<PersonId, List<NodePosition>> _byPerson;
  final Map<OccurrenceId, NodePosition> _byOccurrence;
  final Map<PersonId, NodePosition> _primaryByPerson;

  /// All people represented by this layout, sorted by person id.
  final List<PersonId> people;

  int get distinctPersonCount => _byPerson.length;
  int get totalOccurrenceCount => _byOccurrence.length;

  List<PersonId> get repeatedPersonIds =>
      List<PersonId>.unmodifiable(people.where(isRepeated));

  bool containsPerson(PersonId personId) => _byPerson.containsKey(personId);

  bool containsOccurrence(OccurrenceId occurrenceId) =>
      _byOccurrence.containsKey(occurrenceId);

  List<NodePosition> occurrencesOf(PersonId personId) =>
      _byPerson[personId] ?? const <NodePosition>[];

  NodePosition? primaryOccurrenceOf(PersonId personId) =>
      _primaryByPerson[personId];

  bool isRepeated(PersonId personId) => occurrencesOf(personId).length > 1;

  int occurrenceCountOf(PersonId personId) => occurrencesOf(personId).length;

  NodePosition? occurrenceById(OccurrenceId occurrenceId) =>
      _byOccurrence[occurrenceId];

  PersonId? personOfOccurrence(OccurrenceId occurrenceId) =>
      _byOccurrence[occurrenceId]?.personId;

  Map<PersonId, List<NodePosition>> get occurrencesByPerson => _byPerson;
}

/// Deterministic vertical layout of one immutable [FamilyTree] (0042).
class TreeLayout {
  TreeLayout._({
    required this.tree,
    required this.metrics,
    required this.direction,
    required List<NodePosition> nodes,
    required List<LayoutEdgeRoute> edges,
    required this.registry,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.generationCount,
    required this.units,
    required this.stats,
    required Map<String, double> unitCenterByKey,
    required Set<PersonId> excludedPersonIds,
    required this.centerId,
    required this.centerOccurrenceId,
    required Map<PersonId, double> kinshipDistances,
    required Map<String, double> unitDistances,
    required PersonId? inputCenterId,
    required OccurrenceId? inputCenterOccurrenceId,
  }) : nodes = List<NodePosition>.unmodifiable(nodes),
       edges = List<LayoutEdgeRoute>.unmodifiable(edges),
       _excludedPersonIds = Set<PersonId>.unmodifiable(excludedPersonIds),
       _kinshipDistances = Map<PersonId, double>.unmodifiable(kinshipDistances),
       _unitDistances = Map<String, double>.unmodifiable(unitDistances),
       // ignore: prefer_initializing_formals
       _inputCenterId = inputCenterId,
       // ignore: prefer_initializing_formals
       _inputCenterOccurrenceId = inputCenterOccurrenceId,
       // ignore: prefer_initializing_formals
       _unitCenterByKey = unitCenterByKey;

  /// Computes the vertical layout of [tree] (decision 0042, amended by 0045).
  ///
  /// [direction] overrides `metrics.direction` when supplied. [previous] is a
  /// soft objective only and is ignored when the tree identity, metrics,
  /// direction, excluded set or explicit center inputs do not match.
  /// [excludedPersonIds] removes people (and their links/unions/claims) from
  /// the drawing, used by collapse reflow. [centerId] activates center
  /// proximity ordering; [centerOccurrenceId] anchors a repeated person to the
  /// tapped occurrence (falling back to the primary occurrence).
  factory TreeLayout.compute(
    FamilyTree tree, {
    TreeLayoutMetrics metrics = const TreeLayoutMetrics(),
    LayoutDirection? direction,
    TreeLayout? previous,
    Set<PersonId> excludedPersonIds = const <PersonId>{},
    PersonId? centerId,
    OccurrenceId? centerOccurrenceId,
  }) {
    final LayoutDirection resolvedDirection = direction ?? metrics.direction;
    final TreeLayoutMetrics resolvedMetrics =
        metrics.direction == resolvedDirection
        ? metrics
        : metrics.copyWith(direction: resolvedDirection);
    if (previous != null &&
        identical(previous.tree, tree) &&
        previous.metrics == resolvedMetrics &&
        previous.direction == resolvedDirection &&
        previous._excludedPersonIds.length == excludedPersonIds.length &&
        previous._excludedPersonIds.containsAll(excludedPersonIds) &&
        previous._inputCenterId == centerId &&
        previous._inputCenterOccurrenceId == centerOccurrenceId) {
      return previous;
    }
    return _LayoutSolver(
      tree: tree,
      metrics: resolvedMetrics,
      direction: resolvedDirection,
      previous: previous,
      excludedPersonIds: excludedPersonIds,
      inputCenterId: centerId,
      inputCenterOccurrenceId: centerOccurrenceId,
    ).solve();
  }

  final FamilyTree tree;
  final TreeLayoutMetrics metrics;
  final LayoutDirection direction;

  /// Every drawn card occurrence sorted by generation, left edge, occurrence.
  final List<NodePosition> nodes;

  /// Every routed parent-child and union edge sorted by edge id.
  final List<LayoutEdgeRoute> edges;

  /// Unified registry of occurrences keyed by person identity.
  final OccurrenceRegistry registry;

  final double canvasWidth;
  final double canvasHeight;
  final int generationCount;

  /// Drawing units (couple/singleton) in canonical key order.
  final List<LayoutUnit> units;

  /// Quality and invariant measurements for this layout.
  final LayoutStats stats;

  /// Active center person resolved from the explicit input, or `null` when no
  /// drawn center was supplied.
  final PersonId? centerId;

  /// Resolved center occurrence (tapped occurrence when valid, otherwise the
  /// primary home occurrence), or `null` without an active center.
  final OccurrenceId? centerOccurrenceId;

  final Map<String, double> _unitCenterByKey;
  final Set<PersonId> _excludedPersonIds;
  final Map<PersonId, double> _kinshipDistances;
  final Map<String, double> _unitDistances;
  final PersonId? _inputCenterId;
  final OccurrenceId? _inputCenterOccurrenceId;

  /// Lineage distance from the active center in biological/current-union
  /// steps; `double.infinity` when no distance exists or no center is active.
  double kinshipDistanceOf(PersonId personId) =>
      _kinshipDistances[personId] ?? double.infinity;

  /// Nearest lineage distance of either side of [unitKey], or infinity.
  double unitDistanceOf(String unitKey) =>
      _unitDistances[unitKey] ?? double.infinity;

  FamilyTreeId get treeId => tree.id;

  int occurrenceCountOf(PersonId personId) =>
      registry.occurrenceCountOf(personId);

  Iterable<ParentChildEdgeRoute> get parentChildEdges =>
      edges.whereType<ParentChildEdgeRoute>();

  Iterable<UnionEdgeRoute> get unionEdges => edges.whereType<UnionEdgeRoute>();

  Iterable<CoParentConnectorRoute> get coParentConnectorEdges =>
      edges.whereType<CoParentConnectorRoute>();

  List<NodePosition> occurrencesOf(PersonId personId) =>
      registry.occurrencesOf(personId);

  NodePosition? primaryOccurrenceOf(PersonId personId) =>
      registry.primaryOccurrenceOf(personId);

  bool isRepeated(PersonId personId) => registry.isRepeated(personId);
}

class _Occ {
  _Occ({
    required this.occurrenceId,
    required this.personId,
    required this.unit,
    required this.indexInUnit,
  });

  final OccurrenceId occurrenceId;
  final PersonId personId;
  final _Unit unit;
  final int indexInUnit;
  bool isPrimary = false;
  NodePosition? position;
}

class _Unit {
  _Unit({
    required this.key,
    required this.personIds,
    required this.isCouple,
    required this.trailingPerson,
    required this.leadingPerson,
  });

  final String key;
  final List<PersonId> personIds;
  final bool isCouple;
  final PersonId trailingPerson;
  final PersonId leadingPerson;
  final List<_Occ> occurrences = <_Occ>[];
  int generation = 0;
  int orderIndex = 0;
  double centerX = 0;
  double provisionalCenterX = 0;

  double get width {
    final int count = occurrences.length;
    return count * _cardWidth + (count - 1) * _coupleGap;
  }

  double _cardWidth = 136;
  double _coupleGap = 16;
}

class _ParentRef {
  _ParentRef.pair(this.unit)
    : isPair = true,
      parentOcc = null,
      key = 'PAIR:${unit!.key}';

  _ParentRef.occ(this.parentOcc)
    : isPair = false,
      unit = null,
      key = 'OCC:${parentOcc!.occurrenceId.value}';

  final String key;
  final bool isPair;
  final _Unit? unit;
  final _Occ? parentOcc;

  int get parentRow => isPair ? unit!.generation : parentOcc!.unit.generation;
}

class _AncestorEdge {
  _AncestorEdge({
    required this.childOcc,
    required this.parentUnit,
    required this.parentOccs,
    required this.roles,
    required this.isPair,
    required this.direct,
    required this.refKey,
    required this.boost,
  });

  final _Occ childOcc;
  final _Unit parentUnit;

  /// Parent occurrences in card order (one for a single parent, two for the
  /// biological parent couple unit).
  final List<_Occ> parentOccs;
  final List<ParentRole> roles;
  final bool isPair;
  final bool direct;
  final String refKey;
  final bool boost;
}

class _SpineTerm {
  const _SpineTerm(this.otherUnitKey, this.offset, this.weight);

  final String otherUnitKey;
  final double offset;
  final double weight;
}

class _Connection {
  _Connection({
    required this.ref,
    required this.childOcc,
    required this.parentRow,
    required this.childRow,
  });

  final _ParentRef ref;
  final _Occ childOcc;
  final int parentRow;
  final int childRow;
  int multiplicity = 1;
}

class _ProvEdge {
  const _ProvEdge(this.sx, this.ex);

  final double sx;
  final double ex;
}

class _Cost {
  const _Cost({
    required this.total,
    required this.crossings,
    required this.spanSum,
    required this.displacementSum,
    required this.splits,
    this.proximity = 0,
  });

  final double total;
  final int crossings;
  final double spanSum;
  final double displacementSum;
  final int splits;
  final int proximity;
}

class _RefinementMetrics {
  const _RefinementMetrics({
    required this.splits,
    required this.proximity,
    required this.crossings,
    required this.gaps,
    required this.weightedCost,
    required this.spanSum,
    required this.displacementSum,
    required this.centeringMax,
    required this.centeringMean,
    required this.alignmentViolations,
    required this.alignmentMax,
    required this.alignmentMean,
  });

  final int splits;
  final int proximity;
  final int crossings;
  final int gaps;
  final double weightedCost;
  final double spanSum;
  final double displacementSum;
  final double centeringMax;
  final double centeringMean;
  final int alignmentViolations;
  final double alignmentMax;
  final double alignmentMean;
}

class _LayoutSolver {
  _LayoutSolver({
    required this.tree,
    required this.metrics,
    required this.direction,
    required this.previous,
    required this.excludedPersonIds,
    required this.inputCenterId,
    required this.inputCenterOccurrenceId,
  });

  final FamilyTree tree;
  final TreeLayoutMetrics metrics;
  final LayoutDirection direction;
  final TreeLayout? previous;
  final Set<PersonId> excludedPersonIds;
  final PersonId? inputCenterId;
  final OccurrenceId? inputCenterOccurrenceId;

  late List<Person> people;
  late Map<PersonId, Person> personById;
  late List<ParentLink> links;
  late List<UnionPeriod> unions;
  late List<RelationClaim> claims;
  late Map<PersonId, List<ParentLink>> linksByChild;
  late Map<PersonId, List<ParentLink>> linksByParent;
  late Map<PersonId, Set<PersonId>> parentsByChild;
  late Map<String, (PersonId, PersonId)> pairsByKey;
  late List<(PersonId, PersonId)> sortedPairs;
  late Map<PersonId, Set<PersonId>> partners;
  late Map<String, _Unit> pairUnitByKey;
  late Map<PersonId, _Unit> singleUnitByPerson;
  late Map<String, _Unit> unitByKey;
  late List<_Unit> unitList;
  late Map<PersonId, _Unit> homeUnitByPerson;
  late Map<PersonId, _Occ> homeOccByPerson;
  late Map<OccurrenceId, _Occ> occById;
  late Map<PersonId, List<_Occ>> occsByPerson;
  late List<List<_Unit>> layers;
  late int maxGeneration;

  late Map<PersonId, List<_ParentRef>> primaryRefsByPerson;
  late Map<PersonId, Map<ParentLink, _ParentRef>> refByLink;
  late Map<PersonId, String> siblingGroupKeyByPerson;
  late Map<PersonId, List<PersonId>> sortedParentsByChild;
  late Map<PersonId, List<PersonId>> lineageParentsByChild;
  late List<_Connection> connections;

  Map<String, double>? previousUnitCenters;
  Map<OccurrenceId, double>? previousRelativeCenters;
  final Map<int, double> _previousRowMinCenter = <int, double>{};
  int initialCrossings = 0;
  double initialWeightedCost = 0;
  int initialProximityInversions = 0;
  int generationCycleBreaks = 0;
  int hardViolations = 0;
  List<List<_Unit>> _rawOrders = <List<_Unit>>[];
  bool _proximityActive = false;
  bool _proximityCompare = false;
  _Occ? _centerOcc;
  _Unit? _centerUnit;
  Map<PersonId, double> _kinshipDistances = <PersonId, double>{};
  Map<String, double> _unitDistances = <String, double>{};
  Map<PersonId, int> _personSideMask = <PersonId, int>{};
  late Set<PersonId> _fosterLineageChildren;
  late Set<String> _currentUnionPairKeys;
  late Set<String> _unionPairKeys;
  final List<_AncestorEdge> _ancestorEdges = <_AncestorEdge>[];
  final Map<String, List<_SpineTerm>> _spineParentTerms =
      <String, List<_SpineTerm>>{};
  int ancestorOrderCycleBreaks = 0;
  int siblingOrderCycleBreaks = 0;
  static const double _ancestorPriorityWeight = 1e12;

  TreeLayout solve() {
    _prepare();
    if (people.isEmpty) {
      return TreeLayout._(
        tree: tree,
        metrics: metrics,
        direction: direction,
        nodes: const <NodePosition>[],
        edges: const <LayoutEdgeRoute>[],
        registry: OccurrenceRegistry.empty(),
        canvasWidth: metrics.padding * 2,
        canvasHeight: metrics.padding * 2,
        generationCount: 0,
        units: const <LayoutUnit>[],
        stats: LayoutStats.empty,
        unitCenterByKey: const <String, double>{},
        excludedPersonIds: excludedPersonIds,
        centerId: null,
        centerOccurrenceId: null,
        kinshipDistances: const <PersonId, double>{},
        unitDistances: const <String, double>{},
        inputCenterId: inputCenterId,
        inputCenterOccurrenceId: inputCenterOccurrenceId,
      );
    }

    _solveGenerations();
    _createUnitsAndOccurrences();
    _buildKinshipProximity();
    _buildParentRefs();
    _buildSharedParentGroups();
    _buildConnections();
    _buildAncestorSpine();
    _loadPrevious();
    final Map<int, List<(String, String)>> hardEdgesByRow =
        <int, List<(String, String)>>{};
    _collectHardEdges(hardEdgesByRow);
    final List<List<_Unit>> baselineOrders = _optimizeOrders();
    final List<List<_Unit>> proximityOrders = _proximityActive
        ? _refineOrdersForProximity(baselineOrders)
        : baselineOrders;
    final List<List<_Unit>> finalOrders = _refineOrdersForSharedParents(
      proximityOrders,
    );

    _assignX(
      finalOrders,
      ancestorWeight: _proximityActive ? _ancestorPriorityWeight : 0,
    );
    _Geometry chosenGeometry = _buildGeometry(finalOrders);
    LayoutStats chosenStats = _computeStatsForGeometry(
      chosenGeometry,
      finalOrders,
    );
    final List<List<_Unit>> rawOrders = _rawOrders;
    if (_ordersSignature(rawOrders) != _ordersSignature(finalOrders)) {
      _assignX(rawOrders);
      final ({
        int crossings,
        double weightedCost,
        int proximity,
        int splits,
        double spanSum,
        double displacementSum,
      })
      rawCost = _computeRawCostFromCenters(rawOrders);
      initialCrossings = rawCost.crossings;
      initialWeightedCost = rawCost.weightedCost;
      initialProximityInversions = rawCost.proximity;
      final ({int violations, double max, double mean}) rawAlignment =
          _proximityActive
          ? _ancestorAlignmentFromUnitCenters(<String, double>{
              for (final _Unit unit in unitList) unit.key: unit.centerX,
            })
          : (violations: 0, max: 0, mean: 0);
      final bool alignmentWorse =
          _proximityActive &&
          (chosenStats.ancestorAlignmentViolations > rawAlignment.violations ||
              (chosenStats.ancestorAlignmentViolations ==
                      rawAlignment.violations &&
                  (chosenStats.ancestorAlignmentMax > rawAlignment.max + 1e-6 ||
                      (chosenStats.ancestorAlignmentMax >=
                              rawAlignment.max - 1e-6 &&
                          chosenStats.ancestorAlignmentMean >
                              rawAlignment.mean + 1e-6))));
      final int finalGaps = _sharedParentGapsForOrders(finalOrders);
      final int rawGaps = _sharedParentGapsForOrders(rawOrders);
      final bool gapsImproved = finalGaps < rawGaps;
      final bool rollback;
      if (_proximityActive) {
        final int finalSplits = chosenStats.siblingSplits;
        final int rawSplits = rawCost.splits;
        final bool splitsWorse = finalSplits > rawSplits;
        final bool splitsEqual = finalSplits == rawSplits;
        final bool proximityWorse =
            splitsEqual && chosenStats.proximityInversions > rawCost.proximity;
        final bool costWorse =
            splitsEqual &&
            chosenStats.proximityInversions == rawCost.proximity &&
            !gapsImproved &&
            chosenStats.weightedCost > rawCost.weightedCost + 1e-6;
        rollback = alignmentWorse || splitsWorse || proximityWorse || costWorse;
      } else {
        rollback =
            !gapsImproved &&
            chosenStats.weightedCost > rawCost.weightedCost + 1e-6;
      }
      if (rollback) {
        if (_proximityActive && _ancestorEdges.isNotEmpty) {
          _assignX(rawOrders, ancestorWeight: _ancestorPriorityWeight);
        }
        final _Geometry rawGeometry = _buildGeometry(rawOrders);
        chosenGeometry = rawGeometry;
        chosenStats = _computeStatsForGeometry(rawGeometry, rawOrders);
      } else {
        for (final _Unit unit in unitList) {
          unit.centerX = chosenGeometry.centers[unit.key] ?? unit.centerX;
        }
      }
    } else {
      initialCrossings = chosenStats.crossings;
      initialWeightedCost = chosenStats.weightedCost;
      initialProximityInversions = chosenStats.proximityInversions;
    }
    final LayoutStats finalStats = LayoutStats(
      crossings: chosenStats.crossings,
      initialCrossings: initialCrossings,
      horizontalEdgeSpanSum: chosenStats.horizontalEdgeSpanSum,
      displacementSum: chosenStats.displacementSum,
      centeringMax: chosenStats.centeringMax,
      centeringMean: chosenStats.centeringMean,
      siblingSplits: chosenStats.siblingSplits,
      parentRowViolations: chosenStats.parentRowViolations,
      hardConstraintViolations: chosenStats.hardConstraintViolations,
      weightedCost: chosenStats.weightedCost,
      initialWeightedCost: initialWeightedCost,
      generationCycleBreaks: generationCycleBreaks,
      proximityInversions: chosenStats.proximityInversions,
      initialProximityInversions: initialProximityInversions,
      ancestorAlignmentViolations: chosenStats.ancestorAlignmentViolations,
      ancestorAlignmentMax: chosenStats.ancestorAlignmentMax,
      ancestorAlignmentMean: chosenStats.ancestorAlignmentMean,
      ancestorOrderCycleBreaks: ancestorOrderCycleBreaks,
      siblingOrderCycleBreaks: siblingOrderCycleBreaks,
      visibleCrossings: chosenStats.visibleCrossings,
      initialVisibleCrossings: chosenStats.initialVisibleCrossings,
      laneSwapsAccepted: chosenStats.laneSwapsAccepted,
      laneSwapsRejected: chosenStats.laneSwapsRejected,
      laneSwapCycleSkips: chosenStats.laneSwapCycleSkips,
    );
    return _finalize(chosenGeometry, finalStats);
  }

  void _prepare() {
    people =
        tree.people
            .where((Person person) => !excludedPersonIds.contains(person.id))
            .toList(growable: false)
          ..sort(
            (Person first, Person second) =>
                first.id.value.compareTo(second.id.value),
          );
    personById = <PersonId, Person>{for (final Person p in people) p.id: p};
    links =
        tree.parentLinks
            .where(
              (ParentLink link) =>
                  personById.containsKey(link.parentId) &&
                  personById.containsKey(link.childId),
            )
            .toList()
          ..sort(_compareParentLinks);
    unions =
        tree.unions
            .where(
              (UnionPeriod union) =>
                  personById.containsKey(union.personAId) &&
                  personById.containsKey(union.personBId),
            )
            .toList()
          ..sort(
            (UnionPeriod first, UnionPeriod second) =>
                first.id.value.compareTo(second.id.value),
          );
    claims = tree.claims
        .where(
          (RelationClaim claim) =>
              personById.containsKey(claim.subjectId) &&
              personById.containsKey(claim.relativeId),
        )
        .toList();

    linksByChild = <PersonId, List<ParentLink>>{};
    linksByParent = <PersonId, List<ParentLink>>{};
    parentsByChild = <PersonId, Set<PersonId>>{};
    for (final ParentLink link in links) {
      linksByChild.putIfAbsent(link.childId, () => <ParentLink>[]).add(link);
      linksByParent.putIfAbsent(link.parentId, () => <ParentLink>[]).add(link);
      parentsByChild
          .putIfAbsent(link.childId, () => <PersonId>{})
          .add(link.parentId);
    }

    pairsByKey = <String, (PersonId, PersonId)>{};
    void addPair(PersonId first, PersonId second) {
      if (first == second) {
        return;
      }
      final String key = _pairKey(first, second);
      pairsByKey.putIfAbsent(key, () => _orderedPair(first, second));
    }

    for (final UnionPeriod union in unions) {
      addPair(union.personAId, union.personBId);
    }
    sortedParentsByChild = <PersonId, List<PersonId>>{};
    lineageParentsByChild = <PersonId, List<PersonId>>{};
    final List<PersonId> sortedChildren = parentsByChild.keys.toList()
      ..sort(
        (PersonId first, PersonId second) =>
            first.value.compareTo(second.value),
      );
    ParentLink? bestLinkFor(PersonId childId, PersonId parentId) {
      ParentLink? best;
      for (final ParentLink link
          in linksByChild[childId] ?? const <ParentLink>[]) {
        if (link.parentId != parentId) {
          continue;
        }
        if (best == null || _compareParentSelectionLinks(link, best) < 0) {
          best = link;
        }
      }
      return best;
    }

    for (final PersonId childId in sortedChildren) {
      final List<PersonId> parents =
          (parentsByChild[childId] ?? const <PersonId>{}).toList()
            ..sort((PersonId first, PersonId second) {
              final ParentLink? firstLink = bestLinkFor(childId, first);
              final ParentLink? secondLink = bestLinkFor(childId, second);
              if (firstLink != null && secondLink != null) {
                final int linkComparison = _compareParentSelectionLinks(
                  firstLink,
                  secondLink,
                );
                if (linkComparison != 0) {
                  return linkComparison;
                }
              }
              return first.value.compareTo(second.value);
            });
      sortedParentsByChild[childId] = parents;
      final List<ParentLink> childLinks =
          linksByChild[childId] ?? const <ParentLink>[];
      final List<PersonId> lineageParents = <PersonId>[
        for (final PersonId parentId in parents)
          if (childLinks.any(
            (ParentLink link) =>
                link.parentId == parentId && link.establishesBiologicalLineage,
          ))
            parentId,
      ];
      lineageParentsByChild[childId] = lineageParents;
      if (lineageParents.length >= 2) {
        addPair(lineageParents[0], lineageParents[1]);
      }
    }

    sortedPairs = pairsByKey.values.toList()
      ..sort((first, second) {
        final String firstKey = _pairKey(first.$1, first.$2);
        final String secondKey = _pairKey(second.$1, second.$2);
        return firstKey.compareTo(secondKey);
      });

    partners = <PersonId, Set<PersonId>>{
      for (final PersonId personId in personById.keys) personId: <PersonId>{},
    };
    for (final (PersonId first, PersonId second) in sortedPairs) {
      partners[first]!.add(second);
      partners[second]!.add(first);
    }
    _fosterLineageChildren = <PersonId>{
      for (final ParentLink link in links)
        if (link.establishesBiologicalLineage) link.childId,
    };
    _currentUnionPairKeys = <String>{
      for (final UnionPeriod union in unions)
        if (union.isCurrent) _pairKey(union.personAId, union.personBId),
    };
    _unionPairKeys = <String>{
      for (final UnionPeriod union in unions)
        _pairKey(union.personAId, union.personBId),
    };
  }

  bool _shouldReplaceHomeUnit(_Unit unit, _Unit current) {
    if (unit.generation != current.generation) {
      return unit.generation < current.generation;
    }
    final bool unitCurrent =
        unit.isCouple && _currentUnionPairKeys.contains(unit.key);
    final bool currentCurrent =
        current.isCouple && _currentUnionPairKeys.contains(current.key);
    if (unitCurrent != currentCurrent) {
      return unitCurrent;
    }
    return unit.key.compareTo(current.key) < 0;
  }

  /// Whether [link] participates in generation constraints. Any non-lineage
  /// link for a child with confirmed biological lineage keeps the child in its
  /// lineage row (decisions 0045 §3 and 0047 §3); a child without biological
  /// lineage still sits below a non-lineage parent.
  bool _linkConstrainsGeneration(ParentLink link) {
    if (!link.establishesBiologicalLineage &&
        _fosterLineageChildren.contains(link.childId)) {
      return false;
    }
    return true;
  }

  void _buildKinshipProximity() {
    final Map<PersonId, Set<PersonId>> adjacency = <PersonId, Set<PersonId>>{
      for (final PersonId id in personById.keys) id: <PersonId>{},
    };
    for (final ParentLink link in links) {
      if (!link.establishesBiologicalLineage) {
        continue;
      }
      adjacency[link.parentId]!.add(link.childId);
      adjacency[link.childId]!.add(link.parentId);
    }
    for (final UnionPeriod union in unions) {
      if (!union.isCurrent) {
        continue;
      }
      adjacency[union.personAId]!.add(union.personBId);
      adjacency[union.personBId]!.add(union.personAId);
    }
    _kinshipDistances = <PersonId, double>{
      for (final PersonId id in personById.keys) id: double.infinity,
    };
    _unitDistances = <String, double>{
      for (final _Unit unit in unitList) unit.key: double.infinity,
    };
    _proximityActive = false;
    _centerOcc = null;
    _centerUnit = null;
    _personSideMask = <PersonId, int>{};
    final PersonId? requested = inputCenterId;
    if (requested == null || !personById.containsKey(requested)) {
      return;
    }
    _Occ? anchor;
    final OccurrenceId? requestedOccurrence = inputCenterOccurrenceId;
    if (requestedOccurrence != null) {
      final _Occ? candidate = occById[requestedOccurrence];
      if (candidate != null && candidate.personId == requested) {
        anchor = candidate;
      }
    }
    anchor ??= homeOccByPerson[requested];
    if (anchor == null) {
      return;
    }
    _centerOcc = anchor;
    _centerUnit = anchor.unit;
    _proximityActive = true;
    final Map<PersonId, int> steps = <PersonId, int>{requested: 0};
    final List<PersonId> queue = <PersonId>[requested];
    int head = 0;
    while (head < queue.length) {
      final PersonId current = queue[head++];
      final int nextStep = steps[current]! + 1;
      for (final PersonId next in adjacency[current]!) {
        if (steps.containsKey(next)) {
          continue;
        }
        steps[next] = nextStep;
        queue.add(next);
      }
    }
    for (final MapEntry<PersonId, int> entry in steps.entries) {
      _kinshipDistances[entry.key] = entry.value.toDouble();
    }
    for (final _Unit unit in unitList) {
      double nearest = double.infinity;
      for (final PersonId personId in unit.personIds) {
        final double distance = _kinshipDistances[personId] ?? double.infinity;
        if (distance < nearest) {
          nearest = distance;
        }
      }
      _unitDistances[unit.key] = nearest;
    }
    _buildAncestorSideMasks(anchor.unit.generation);
  }

  void _buildAncestorSideMasks(int centerGeneration) {
    _personSideMask = <PersonId, int>{};
    if (!_proximityActive) {
      return;
    }
    final Set<PersonId> allowed = <PersonId>{
      for (final PersonId id in personById.keys)
        if ((homeUnitByPerson[id]?.generation ?? 0) < centerGeneration) id,
    };
    if (allowed.isEmpty) {
      return;
    }
    final Map<PersonId, List<PersonId>> biologicalAdjacency =
        <PersonId, List<PersonId>>{
          for (final PersonId id in allowed) id: <PersonId>[],
        };
    for (final ParentLink link in links) {
      if (!link.establishesBiologicalLineage ||
          !allowed.contains(link.parentId) ||
          !allowed.contains(link.childId)) {
        continue;
      }
      biologicalAdjacency[link.parentId]!.add(link.childId);
      biologicalAdjacency[link.childId]!.add(link.parentId);
    }
    final List<PersonId> queue = <PersonId>[];
    void seed(PersonId personId, int mask) {
      if (!allowed.contains(personId)) {
        return;
      }
      final int before = _personSideMask[personId] ?? 0;
      final int after = before | mask;
      if (after != before) {
        _personSideMask[personId] = after;
        queue.add(personId);
      }
    }

    final PersonId? center = inputCenterId;
    if (center == null) {
      return;
    }
    for (final ParentLink link
        in linksByChild[center] ?? const <ParentLink>[]) {
      if (!link.establishesBiologicalLineage) {
        continue;
      }
      if (link.role == ParentRole.father) {
        seed(link.parentId, 1);
      } else if (link.role == ParentRole.mother) {
        seed(link.parentId, 2);
      }
    }
    int head = 0;
    while (head < queue.length) {
      final PersonId current = queue[head++];
      final int mask = _personSideMask[current] ?? 0;
      for (final PersonId next in biologicalAdjacency[current]!) {
        final int before = _personSideMask[next] ?? 0;
        final int after = before | mask;
        if (after != before) {
          _personSideMask[next] = after;
          queue.add(next);
        }
      }
    }
  }

  /// 0 = no side, 1 = paternal, 2 = maternal.
  int _unitAncestorSide(_Unit unit) {
    if (!_proximityActive || _centerUnit == null) {
      return 0;
    }
    if (unit.generation >= _centerUnit!.generation) {
      return 0;
    }
    int mask = 0;
    for (final PersonId personId in unit.personIds) {
      final int personMask = _personSideMask[personId] ?? 0;
      if (personMask != 0) {
        mask |= personMask;
      }
    }
    return mask == 3 ? 0 : mask;
  }

  void _solveGenerations() {
    // Weak components over parent links and partner pairs.
    final Map<PersonId, List<PersonId>> componentAdjacency =
        <PersonId, List<PersonId>>{
          for (final PersonId id in personById.keys) id: <PersonId>[],
        };
    for (final ParentLink link in links) {
      if (!_linkConstrainsGeneration(link)) {
        continue;
      }
      componentAdjacency[link.parentId]!.add(link.childId);
      componentAdjacency[link.childId]!.add(link.parentId);
    }
    for (final (PersonId a, PersonId b) in sortedPairs) {
      componentAdjacency[a]!.add(b);
      componentAdjacency[b]!.add(a);
    }
    final List<PersonId> sortedPeople = personById.keys.toList()
      ..sort((PersonId a, PersonId b) => a.value.compareTo(b.value));
    final Map<PersonId, int> componentOf = <PersonId, int>{};
    final List<List<PersonId>> components = <List<PersonId>>[];
    for (final PersonId start in sortedPeople) {
      if (componentOf.containsKey(start)) {
        continue;
      }
      final int index = components.length;
      final List<PersonId> members = <PersonId>[];
      final List<PersonId> queue = <PersonId>[start];
      componentOf[start] = index;
      int head = 0;
      while (head < queue.length) {
        final PersonId current = queue[head++];
        members.add(current);
        for (final PersonId next in componentAdjacency[current]!) {
          if (!componentOf.containsKey(next)) {
            componentOf[next] = index;
            queue.add(next);
          }
        }
      }
      members.sort((PersonId a, PersonId b) => a.value.compareTo(b.value));
      components.add(members);
    }

    // Build unit list first so fallback components can solve at unit level.
    pairUnitByKey = <String, _Unit>{};
    singleUnitByPerson = <PersonId, _Unit>{};
    unitList = <_Unit>[];
    for (final (PersonId first, PersonId second) in sortedPairs) {
      final String key = _pairKey(first, second);
      final Person pFirst = personById[first]!;
      final Person pSecond = personById[second]!;
      final (PersonId trailing, PersonId leading) = _pairOrder(pFirst, pSecond);
      final _Unit unit = _Unit(
        key: key,
        personIds: _orderedPairIds(first, second),
        isCouple: true,
        trailingPerson: trailing,
        leadingPerson: leading,
      );
      pairUnitByKey[key] = unit;
      unitList.add(unit);
    }
    for (final PersonId personId in sortedPeople) {
      if (partners[personId]!.isEmpty) {
        final _Unit unit = _Unit(
          key: _singleKey(personId),
          personIds: <PersonId>[personId],
          isCouple: false,
          trailingPerson: personId,
          leadingPerson: personId,
        );
        singleUnitByPerson[personId] = unit;
        unitList.add(unit);
      }
    }
    unitList.sort((_Unit a, _Unit b) => a.key.compareTo(b.key));
    unitByKey = <String, _Unit>{
      for (final _Unit unit in unitList) unit.key: unit,
    };
    for (final _Unit unit in unitList) {
      unit._cardWidth = metrics.cardWidth;
      unit._coupleGap = metrics.coupleGap;
    }

    // Exact person-level constraints per weak component.
    final Map<PersonId, List<(PersonId, int)>> exactAdjacency =
        <PersonId, List<(PersonId, int)>>{
          for (final PersonId id in personById.keys) id: <(PersonId, int)>[],
        };
    for (final ParentLink link in links) {
      if (!_linkConstrainsGeneration(link)) {
        continue;
      }
      exactAdjacency[link.parentId]!.add((link.childId, 1));
      exactAdjacency[link.childId]!.add((link.parentId, -1));
    }
    for (final (PersonId a, PersonId b) in sortedPairs) {
      exactAdjacency[a]!.add((b, 0));
      exactAdjacency[b]!.add((a, 0));
    }

    final Map<PersonId, int> exactGenerations = <PersonId, int>{};
    final List<int> fallbackComponents = <int>[];
    for (int index = 0; index < components.length; index++) {
      final List<PersonId> members = components[index];
      final List<PersonId> queue = <PersonId>[members.first];
      final Map<PersonId, int> local = <PersonId, int>{members.first: 0};
      bool conflict = false;
      int head = 0;
      while (head < queue.length && !conflict) {
        final PersonId current = queue[head++];
        final int currentGen = local[current]!;
        for (final (PersonId next, int delta) in exactAdjacency[current]!) {
          final int expected = currentGen + delta;
          final int? existing = local[next];
          if (existing == null) {
            local[next] = expected;
            queue.add(next);
          } else if (existing != expected) {
            conflict = true;
            break;
          }
        }
      }
      if (conflict) {
        fallbackComponents.add(index);
        continue;
      }
      int minimum = local.values.reduce(math.min);
      for (final MapEntry<PersonId, int> entry in local.entries) {
        exactGenerations[entry.key] = entry.value - minimum;
      }
    }

    // Unit-level fallback for conflicting weak components only.
    final Map<int, List<_Unit>> unitsByComponent = <int, List<_Unit>>{};
    for (final _Unit unit in unitList) {
      final int comp = componentOf[unit.personIds.first]!;
      unitsByComponent.putIfAbsent(comp, () => <_Unit>[]).add(unit);
    }
    for (final _Unit unit in unitList) {
      final int comp = componentOf[unit.personIds.first]!;
      if (!fallbackComponents.contains(comp)) {
        unit.generation = exactGenerations[unit.personIds.first]!;
      }
    }
    for (final int comp in fallbackComponents) {
      final List<_Unit> units = unitsByComponent[comp] ?? <_Unit>[];
      _solveFallbackGenerations(comp, componentOf, units);
    }

    // Apply relation claims as rigid shifts of whole weak components.
    _applyClaimShifts(components, componentOf, unitsByComponent);
  }

  /// Deterministically breaks unit-level generation cycles.
  ///
  /// Every parent link contributes a constraint from each drawing unit that
  /// contains the parent to each unit that contains the child. Candidate
  /// unit-pair constraints are ordered canonically by `(fromUnitKey,
  /// toUnitKey)`. Constraints inside a strongly connected component are
  /// accepted greedily in that order unless they close a cycle or are
  /// self-constraints; cross-SCC constraints are always acyclic. The retained
  /// graph is a DAG and generations are its longest-path levels normalized to
  /// zero. Dropped constraints are counted in [generationCycleBreaks], and any
  /// link whose parent is not strictly above its child remains visible in
  /// [LayoutStats.parentRowViolations].
  void _solveFallbackGenerations(
    int comp,
    Map<PersonId, int> componentOf,
    List<_Unit> units,
  ) {
    if (units.isEmpty) {
      return;
    }
    final List<String> unitKeys = units.map((_Unit unit) => unit.key).toList()
      ..sort();
    final Map<String, _Unit> unitByKey = <String, _Unit>{
      for (final _Unit unit in units) unit.key: unit,
    };
    final Map<PersonId, List<_Unit>> unitsOfPerson = <PersonId, List<_Unit>>{};
    for (final _Unit unit in units) {
      for (final PersonId personId in unit.personIds) {
        unitsOfPerson.putIfAbsent(personId, () => <_Unit>[]).add(unit);
      }
    }
    final List<(String, String)> edges = <(String, String)>[];
    final Set<String> seenEdges = <String>{};
    for (final ParentLink link in links) {
      if (!_linkConstrainsGeneration(link)) {
        continue;
      }
      if (componentOf[link.parentId] != comp ||
          componentOf[link.childId] != comp) {
        continue;
      }
      final List<_Unit> parentUnits =
          unitsOfPerson[link.parentId] ?? const <_Unit>[];
      final List<_Unit> childUnits =
          unitsOfPerson[link.childId] ?? const <_Unit>[];
      for (final _Unit parentUnit in parentUnits) {
        for (final _Unit childUnit in childUnits) {
          final String key = '${parentUnit.key}\u0001${childUnit.key}';
          if (seenEdges.add(key)) {
            edges.add((parentUnit.key, childUnit.key));
          }
        }
      }
    }
    edges.sort(((String, String) first, (String, String) second) {
      final int fromComparison = first.$1.compareTo(second.$1);
      if (fromComparison != 0) {
        return fromComparison;
      }
      return first.$2.compareTo(second.$2);
    });

    final Map<String, List<String>> adjacency = <String, List<String>>{
      for (final String key in unitKeys) key: <String>[],
    };
    final Map<String, List<String>> reverse = <String, List<String>>{
      for (final String key in unitKeys) key: <String>[],
    };
    for (final (String from, String to) in edges) {
      if (from == to) {
        continue;
      }
      adjacency[from]!.add(to);
      reverse[to]!.add(from);
    }
    for (final String key in unitKeys) {
      adjacency[key]!.sort();
      reverse[key]!.sort();
    }

    // Kosaraju SCCs over canonical unit keys.
    final Set<String> visited = <String>{};
    final List<String> finishOrder = <String>[];
    for (final String start in unitKeys) {
      if (!visited.add(start)) {
        continue;
      }
      final List<(String, int)> stack = <(String, int)>[(start, 0)];
      while (stack.isNotEmpty) {
        final (String node, int index) = stack.last;
        final List<String> neighbours = adjacency[node]!;
        if (index < neighbours.length) {
          stack[stack.length - 1] = (node, index + 1);
          final String next = neighbours[index];
          if (visited.add(next)) {
            stack.add((next, 0));
          }
        } else {
          finishOrder.add(node);
          stack.removeLast();
        }
      }
    }
    final Map<String, int> sccOf = <String, int>{};
    int sccCount = 0;
    for (final String start in finishOrder.reversed) {
      if (sccOf.containsKey(start)) {
        continue;
      }
      final List<String> stack = <String>[start];
      sccOf[start] = sccCount;
      while (stack.isNotEmpty) {
        final String node = stack.removeLast();
        for (final String previous in reverse[node]!) {
          if (!sccOf.containsKey(previous)) {
            sccOf[previous] = sccCount;
            stack.add(previous);
          }
        }
      }
      sccCount++;
    }

    final Map<String, Set<String>> acceptedOut = <String, Set<String>>{
      for (final String key in unitKeys) key: <String>{},
    };
    final Map<String, Set<String>> acceptedIn = <String, Set<String>>{
      for (final String key in unitKeys) key: <String>{},
    };
    bool reaches(String from, String target) {
      if (from == target) {
        return true;
      }
      final Set<String> seen = <String>{from};
      final List<String> queue = <String>[from];
      int head = 0;
      while (head < queue.length) {
        final String current = queue[head++];
        for (final String next in acceptedOut[current]!) {
          if (next == target) {
            return true;
          }
          if (seen.add(next)) {
            queue.add(next);
          }
        }
      }
      return false;
    }

    int breaks = 0;
    for (final (String from, String to) in edges) {
      if (from == to) {
        breaks++;
        continue;
      }
      if (sccOf[from] != sccOf[to]) {
        if (acceptedOut[from]!.add(to)) {
          acceptedIn[to]!.add(from);
        }
        continue;
      }
      if (reaches(to, from)) {
        breaks++;
        continue;
      }
      acceptedOut[from]!.add(to);
      acceptedIn[to]!.add(from);
    }

    final Map<String, int> indegree = <String, int>{
      for (final String key in unitKeys) key: acceptedIn[key]!.length,
    };
    final SplayTreeSet<String> available = SplayTreeSet<String>();
    for (final String key in unitKeys) {
      if (indegree[key] == 0) {
        available.add(key);
      }
    }
    final Map<String, int> generations = <String, int>{
      for (final String key in unitKeys) key: 0,
    };
    while (available.isNotEmpty) {
      final String key = available.first;
      available.remove(key);
      for (final String next in acceptedOut[key]!.toList()..sort()) {
        if (generations[next]! < generations[key]! + 1) {
          generations[next] = generations[key]! + 1;
        }
        indegree[next] = indegree[next]! - 1;
        if (indegree[next] == 0) {
          available.add(next);
        }
      }
    }
    final int minimum = unitKeys
        .map((String key) => generations[key]!)
        .reduce(math.min);
    for (final String key in unitKeys) {
      unitByKey[key]!.generation = generations[key]! - minimum;
    }
    generationCycleBreaks += breaks;
  }

  void _applyClaimShifts(
    List<List<PersonId>> components,
    Map<PersonId, int> componentOf,
    Map<int, List<_Unit>> unitsByComponent,
  ) {
    final int count = components.length;
    // Home (primary) unit per person = lowest unit generation then key.
    final Map<PersonId, _Unit> homeUnit = <PersonId, _Unit>{};
    for (final _Unit unit in unitList) {
      for (final PersonId personId in unit.personIds) {
        final _Unit? current = homeUnit[personId];
        if (current == null || _shouldReplaceHomeUnit(unit, current)) {
          homeUnit[personId] = unit;
        }
      }
    }
    final List<int> parent = <int>[for (int i = 0; i < count; i++) i];
    final List<int> weight = <int>[for (int i = 0; i < count; i++) 0];
    final List<int> size = <int>[for (int i = 0; i < count; i++) 1];

    (int, int) find(int node) {
      if (parent[node] == node) {
        return (node, 0);
      }
      final (int root, int above) = find(parent[node]);
      weight[node] += above;
      parent[node] = root;
      return (root, weight[node]);
    }

    final List<RelationClaim> sortedClaims =
        <RelationClaim>[
          for (final RelationClaim claim in claims)
            if (claim.status != ClaimStatus.underReview &&
                personById.containsKey(claim.subjectId) &&
                personById.containsKey(claim.relativeId) &&
                _claimGenerationDelta(claim.relation) != null)
              claim,
        ]..sort((RelationClaim first, RelationClaim second) {
          int comparison = first.subjectId.value.compareTo(
            second.subjectId.value,
          );
          if (comparison != 0) {
            return comparison;
          }
          comparison = first.relativeId.value.compareTo(
            second.relativeId.value,
          );
          if (comparison != 0) {
            return comparison;
          }
          comparison = first.relation.index.compareTo(second.relation.index);
          if (comparison != 0) {
            return comparison;
          }
          return first.id.value.compareTo(second.id.value);
        });

    for (final RelationClaim claim in sortedClaims) {
      final int compSubject = componentOf[claim.subjectId]!;
      final int compRelative = componentOf[claim.relativeId]!;
      if (compSubject == compRelative) {
        continue;
      }
      final int delta = _claimGenerationDelta(claim.relation)!;
      final int subjectGen = homeUnit[claim.subjectId]!.generation;
      final int relativeGen = homeUnit[claim.relativeId]!.generation;
      final (int rootS, int offS) = find(compSubject);
      final (int rootR, int offR) = find(compRelative);
      if (rootS == rootR) {
        continue;
      }
      // Desired: (relativeGen + offR + shift[rootR]) -
      //          (subjectGen + offS + shift[rootS]) = delta
      final int rootRMinusRootS =
          delta - relativeGen + subjectGen + offS - offR;
      if (size[rootS] >= size[rootR]) {
        parent[rootR] = rootS;
        weight[rootR] = rootRMinusRootS;
        size[rootS] += size[rootR];
      } else {
        parent[rootS] = rootR;
        weight[rootS] = -rootRMinusRootS;
        size[rootR] += size[rootS];
      }
    }

    final Map<int, int> minimumByRoot = <int, int>{};
    final Map<int, List<int>> componentsByRoot = <int, List<int>>{};
    for (int comp = 0; comp < count; comp++) {
      final (int root, int off) = find(comp);
      componentsByRoot.putIfAbsent(root, () => <int>[]).add(comp);
      for (final _Unit unit in unitsByComponent[comp] ?? const <_Unit>[]) {
        final int row = unit.generation + off;
        final int? current = minimumByRoot[root];
        if (current == null || row < current) {
          minimumByRoot[root] = row;
        }
      }
    }
    for (int comp = 0; comp < count; comp++) {
      final (int root, int off) = find(comp);
      final int normalize = -(minimumByRoot[root] ?? 0);
      for (final _Unit unit in unitsByComponent[comp] ?? const <_Unit>[]) {
        unit.generation += off + normalize;
      }
    }
  }

  void _createUnitsAndOccurrences() {
    homeUnitByPerson = <PersonId, _Unit>{};
    for (final _Unit unit in unitList) {
      for (final PersonId personId in unit.personIds) {
        final _Unit? current = homeUnitByPerson[personId];
        if (current == null || _shouldReplaceHomeUnit(unit, current)) {
          homeUnitByPerson[personId] = unit;
        }
      }
    }
    occById = <OccurrenceId, _Occ>{};
    occsByPerson = <PersonId, List<_Occ>>{
      for (final PersonId id in personById.keys) id: <_Occ>[],
    };
    homeOccByPerson = <PersonId, _Occ>{};
    for (final _Unit unit in unitList) {
      final List<PersonId> ordered = unit.isCouple
          ? <PersonId>[unit.trailingPerson, unit.leadingPerson]
          : <PersonId>[unit.trailingPerson];
      for (int index = 0; index < ordered.length; index++) {
        final PersonId personId = ordered[index];
        final String id =
            'occ:${Uri.encodeComponent(unit.key)}:'
            '${Uri.encodeComponent(personId.value)}';
        final _Occ occurrence = _Occ(
          occurrenceId: OccurrenceId(id),
          personId: personId,
          unit: unit,
          indexInUnit: index,
        );
        unit.occurrences.add(occurrence);
        occById[occurrence.occurrenceId] = occurrence;
        occsByPerson[personId]!.add(occurrence);
        if (identical(homeUnitByPerson[personId], unit)) {
          occurrence.isPrimary = true;
          homeOccByPerson[personId] = occurrence;
        }
      }
    }
    maxGeneration = unitList
        .map((_Unit unit) => unit.generation)
        .reduce(math.max);
    layers = List<List<_Unit>>.generate(
      maxGeneration + 1,
      (_) => <_Unit>[],
      growable: false,
    );
    for (final _Unit unit in unitList) {
      layers[unit.generation].add(unit);
    }
  }

  _ParentRef _singleRef(_Occ parentOcc) => _ParentRef.occ(parentOcc);

  void _buildParentRefs() {
    primaryRefsByPerson = <PersonId, List<_ParentRef>>{};
    refByLink = <PersonId, Map<ParentLink, _ParentRef>>{};
    siblingGroupKeyByPerson = <PersonId, String>{};
    for (final PersonId childId in sortedParentsByChild.keys) {
      final List<PersonId> parents = sortedParentsByChild[childId]!;
      final List<PersonId> lineageParents =
          lineageParentsByChild[childId] ?? const <PersonId>[];
      final Map<ParentLink, _ParentRef> perLink = <ParentLink, _ParentRef>{};
      final List<_ParentRef> primaryUnique = <_ParentRef>[];
      final List<ParentLink> childLinks =
          linksByChild[childId] ?? const <ParentLink>[];
      // Primary anchor ref: pair only for two confirmed biological parents;
      // every non-lineage or secondary link anchors at the parent's own card.
      _ParentRef? primaryPair;
      if (lineageParents.length >= 2) {
        final _Unit? pairUnit =
            pairUnitByKey[_pairKey(lineageParents[0], lineageParents[1])];
        if (pairUnit != null) {
          primaryPair = _ParentRef.pair(pairUnit);
        }
      }
      final Set<PersonId> primaryPairParents = <PersonId>{
        if (lineageParents.length >= 2) ...<PersonId>[
          lineageParents[0],
          lineageParents[1],
        ],
      };
      for (final ParentLink link in childLinks) {
        _ParentRef? ref;
        if (link.establishesBiologicalLineage &&
            primaryPair != null &&
            primaryPairParents.contains(link.parentId)) {
          ref = primaryPair;
        } else {
          final _Occ? parentHome = homeOccByPerson[link.parentId];
          if (parentHome != null) {
            ref = _singleRef(parentHome);
          }
        }
        if (ref != null) {
          perLink[link] = ref;
        }
      }
      refByLink[childId] = perLink;
      if (primaryPair != null) {
        primaryUnique.add(primaryPair);
      } else if (lineageParents.isNotEmpty) {
        final _Occ? parentHome = homeOccByPerson[lineageParents.first];
        if (parentHome != null) {
          primaryUnique.add(_singleRef(parentHome));
        }
      } else if (parents.isNotEmpty) {
        final _Occ? parentHome = homeOccByPerson[parents.first];
        if (parentHome != null) {
          primaryUnique.add(_singleRef(parentHome));
        }
      }
      primaryRefsByPerson[childId] = primaryUnique;
      if (primaryUnique.isNotEmpty && lineageParents.isNotEmpty) {
        siblingGroupKeyByPerson[childId] = primaryUnique.first.key;
      }
    }
  }

  _ParentRef? _refForLink(ParentLink link) => refByLink[link.childId]?[link];

  void _buildConnections() {
    final Map<String, _Connection> byKey = <String, _Connection>{};
    for (final ParentLink link in links) {
      final _ParentRef? ref = _refForLink(link);
      final _Occ? childHome = homeOccByPerson[link.childId];
      if (ref == null || childHome == null) {
        continue;
      }
      final int parentRow = ref.parentRow;
      final int childRow = childHome.unit.generation;
      final String key =
          '${ref.key}|${childHome.occurrenceId.value}'
          '|$parentRow|$childRow';
      final _Connection? existing = byKey[key];
      if (existing != null) {
        existing.multiplicity++;
      } else {
        byKey[key] = _Connection(
          ref: ref,
          childOcc: childHome,
          parentRow: parentRow,
          childRow: childRow,
        );
      }
    }
    connections = byKey.values.toList()
      ..sort((_Connection a, _Connection b) {
        final String ak = '${a.ref.key}|${a.childOcc.occurrenceId.value}';
        final String bk = '${b.ref.key}|${b.childOcc.occurrenceId.value}';
        return ak.compareTo(bk);
      });
  }

  /// Builds soft convergence groups per row for every confirmed biological
  /// parent: units where the parent occurs (all repeated occurrences) plus the
  /// home units of the parent's children in that row (decision 0047 §1).
  void _buildSharedParentGroups() {
    _sharedParentGroupsByRow.clear();
    final Map<PersonId, Set<PersonId>> childrenByParent =
        <PersonId, Set<PersonId>>{};
    for (final ParentLink link in links) {
      if (!link.establishesBiologicalLineage) {
        continue;
      }
      childrenByParent
          .putIfAbsent(link.parentId, () => <PersonId>{})
          .add(link.childId);
    }
    if (childrenByParent.isEmpty) {
      return;
    }
    final Map<int, Map<PersonId, Set<String>>> rowParentKeys =
        <int, Map<PersonId, Set<String>>>{};
    for (final _Unit unit in unitList) {
      for (final PersonId personId in unit.personIds) {
        if (!childrenByParent.containsKey(personId)) {
          continue;
        }
        rowParentKeys
            .putIfAbsent(unit.generation, () => <PersonId, Set<String>>{})
            .putIfAbsent(personId, () => <String>{})
            .add(unit.key);
      }
    }
    for (final MapEntry<PersonId, Set<PersonId>> entry
        in childrenByParent.entries) {
      for (final PersonId childId in entry.value) {
        final _Unit? homeUnit = homeUnitByPerson[childId];
        if (homeUnit == null) {
          continue;
        }
        rowParentKeys
            .putIfAbsent(homeUnit.generation, () => <PersonId, Set<String>>{})
            .putIfAbsent(entry.key, () => <String>{})
            .add(homeUnit.key);
      }
    }
    for (final MapEntry<int, Map<PersonId, Set<String>>> rowEntry
        in rowParentKeys.entries) {
      final List<Set<String>> groups = <Set<String>>[
        for (final Set<String> keys in rowEntry.value.values)
          if (keys.length >= 2) keys,
      ];
      if (groups.isNotEmpty) {
        _sharedParentGroupsByRow[rowEntry.key] = groups;
      }
    }
  }

  int _sharedParentGapsForRow(int row, List<_Unit> ordered) {
    final List<Set<String>>? groups = _sharedParentGroupsByRow[row];
    if (groups == null || ordered.length < 2) {
      return 0;
    }
    final Map<String, int> indexByKey = <String, int>{
      for (int i = 0; i < ordered.length; i++) ordered[i].key: i,
    };
    int gaps = 0;
    for (final Set<String> keys in groups) {
      int minIndex = 1 << 30;
      int maxIndex = -1;
      int count = 0;
      for (final String key in keys) {
        final int? index = indexByKey[key];
        if (index == null) {
          continue;
        }
        minIndex = math.min(minIndex, index);
        maxIndex = math.max(maxIndex, index);
        count++;
      }
      if (count >= 2) {
        gaps += (maxIndex - minIndex + 1) - count;
      }
    }
    return gaps;
  }

  int _sharedParentGapsForOrders(List<List<_Unit>> orders) {
    int gaps = 0;
    for (int row = 0; row < orders.length; row++) {
      gaps += _sharedParentGapsForRow(row, orders[row]);
    }
    return gaps;
  }

  void _buildAncestorSpine() {
    _ancestorEdges.clear();
    _spineParentTerms.clear();
    if (!_proximityActive || _centerOcc == null) {
      return;
    }
    final Map<String, int> refChildCount = <String, int>{};
    for (final _Connection connection in connections) {
      refChildCount[connection.ref.key] =
          (refChildCount[connection.ref.key] ?? 0) + 1;
    }
    final Set<String> seenEdges = <String>{};

    List<ParentLink> biologicalLinksOf(PersonId childId) {
      final List<ParentLink> result =
          (linksByChild[childId] ?? const <ParentLink>[])
              .where((ParentLink link) => link.establishesBiologicalLineage)
              .toList();
      result.sort((ParentLink a, ParentLink b) {
        final int cmp = _compareParentSelectionLinks(a, b);
        return cmp != 0 ? cmp : a.parentId.value.compareTo(b.parentId.value);
      });
      return result;
    }

    bool shouldBoost(_Occ childOcc, String refKey, bool nonPairedBoth) {
      final _Occ? home = homeOccByPerson[childOcc.personId];
      if (home == null ||
          home.occurrenceId != childOcc.occurrenceId ||
          nonPairedBoth) {
        return true;
      }
      final List<_ParentRef> prim =
          primaryRefsByPerson[childOcc.personId] ?? const <_ParentRef>[];
      if (prim.isEmpty || prim.first.key != refKey) {
        return true;
      }
      return (refChildCount[refKey] ?? 1) > 1;
    }

    void addSpineTerms(
      _Occ childOcc,
      _Unit parentUnit,
      List<_Occ> parentOccs, {
      required bool boost,
    }) {
      if (!boost) {
        return;
      }
      final double childOffset = _occOffset(childOcc);
      final double parentOffset = parentOccs.length == 1
          ? _occOffset(parentOccs.single)
          : 0;
      final double delta = childOffset - parentOffset;
      _spineParentTerms
          .putIfAbsent(parentUnit.key, () => <_SpineTerm>[])
          .add(_SpineTerm(childOcc.unit.key, delta, 1));
    }

    void visit(_Occ childOcc, Set<String> path) {
      final String personKey = childOcc.personId.value;
      if (path.contains(personKey)) {
        return;
      }
      final List<ParentLink> bio = biologicalLinksOf(childOcc.personId);
      ParentLink? father;
      ParentLink? mother;
      for (final ParentLink link in bio) {
        if (link.role == ParentRole.father) {
          father ??= link;
        } else if (link.role == ParentRole.mother) {
          mother ??= link;
        }
      }
      final List<ParentLink> drawn = <ParentLink>[
        if (father != null &&
            homeOccByPerson.containsKey(father.parentId) &&
            personById.containsKey(father.parentId))
          father,
        if (mother != null &&
            homeOccByPerson.containsKey(mother.parentId) &&
            personById.containsKey(mother.parentId))
          mother,
      ];
      if (drawn.isEmpty) {
        return;
      }
      final Set<String> nextPath = <String>{...path, personKey};
      _Unit? pairUnit;
      List<_Occ> pairOccs = const <_Occ>[];
      if (drawn.length == 2) {
        final _Unit? candidate =
            pairUnitByKey[_pairKey(drawn[0].parentId, drawn[1].parentId)];
        if (candidate != null) {
          final List<_Occ> occs = candidate.occurrences
              .where(
                (_Occ occ) =>
                    occ.personId == drawn[0].parentId ||
                    occ.personId == drawn[1].parentId,
              )
              .toList();
          if (occs.length == 2) {
            pairUnit = candidate;
            pairOccs = occs;
          }
        }
      }
      if (pairUnit != null) {
        final bool direct = pairUnit.generation == childOcc.unit.generation - 1;
        final String refKey = 'PAIR:${pairUnit.key}';
        final bool boost = direct && shouldBoost(childOcc, refKey, false);
        final String key =
            '${childOcc.occurrenceId.value}|PAIR:${pairUnit.key}';
        if (seenEdges.add(key)) {
          _ancestorEdges.add(
            _AncestorEdge(
              childOcc: childOcc,
              parentUnit: pairUnit,
              parentOccs: pairOccs,
              roles: <ParentRole>[ParentRole.father, ParentRole.mother],
              isPair: true,
              direct: direct,
              refKey: refKey,
              boost: boost,
            ),
          );
          if (direct) {
            addSpineTerms(childOcc, pairUnit, pairOccs, boost: boost);
          }
        }
        for (final _Occ parentOcc in pairOccs) {
          visit(parentOcc, nextPath);
        }
        return;
      }
      final bool nonPairedBoth = drawn.length == 2;
      for (final ParentLink link in drawn) {
        final _Occ? parentOcc = homeOccByPerson[link.parentId];
        if (parentOcc == null) {
          continue;
        }
        final _Unit parentUnit = parentOcc.unit;
        final bool direct =
            parentUnit.generation == childOcc.unit.generation - 1;
        final String refKey = 'OCC:${parentOcc.occurrenceId.value}';
        final bool boost =
            direct &&
            (parentUnit.isCouple ||
                shouldBoost(childOcc, refKey, nonPairedBoth));
        final String key =
            '${childOcc.occurrenceId.value}|OCC:${parentOcc.occurrenceId.value}';
        if (seenEdges.add(key)) {
          _ancestorEdges.add(
            _AncestorEdge(
              childOcc: childOcc,
              parentUnit: parentUnit,
              parentOccs: <_Occ>[parentOcc],
              roles: <ParentRole>[link.role],
              isPair: false,
              direct: direct,
              refKey: refKey,
              boost: boost,
            ),
          );
          if (direct) {
            addSpineTerms(childOcc, parentUnit, <_Occ>[
              parentOcc,
            ], boost: boost);
          }
        }
        visit(parentOcc, nextPath);
      }
    }

    visit(_centerOcc!, <String>{});
  }

  /// Local ancestor-branch ordering (decision 0046 §4): follows the binary
  /// ancestor tree in card order (trailing/left before leading/right), chains
  /// direct ancestor units level by level, and keeps maternal collaterals to
  /// the left and paternal collaterals to the right of their direct unit.
  /// Replaces the old global maternal-before-paternal row barrier.
  void _collectAncestorOrderCandidates(List<_CandidateEdge> candidates) {
    if (!_proximityActive || _centerOcc == null) {
      return;
    }
    final Map<String, List<_AncestorEdge>> directByChild =
        <String, List<_AncestorEdge>>{};
    for (final _AncestorEdge edge in _ancestorEdges) {
      if (!edge.direct) {
        continue;
      }
      directByChild
          .putIfAbsent(
            edge.childOcc.occurrenceId.value,
            () => <_AncestorEdge>[],
          )
          .add(edge);
    }
    if (directByChild.isEmpty) {
      return;
    }
    for (final List<_AncestorEdge> list in directByChild.values) {
      list.sort((_AncestorEdge a, _AncestorEdge b) {
        if (a.isPair != b.isPair) {
          return a.isPair ? -1 : 1;
        }
        if (a.roles.isNotEmpty && b.roles.isNotEmpty) {
          final int aRank = a.roles.first == ParentRole.mother ? 0 : 1;
          final int bRank = b.roles.first == ParentRole.mother ? 0 : 1;
          final int cmp = aRank.compareTo(bRank);
          if (cmp != 0) {
            return cmp;
          }
        }
        return a.refKey.compareTo(b.refKey);
      });
    }

    void addCandidate(_Unit from, _Unit to) {
      if (from.generation != to.generation || from.key == to.key) {
        return;
      }
      candidates.add(
        _CandidateEdge(priority: 25, from: from, to: to, isAncestor: true),
      );
    }

    List<List<_Occ>> currentGroups = <List<_Occ>>[
      <_Occ>[_centerOcc!],
    ];
    final Set<String> seenGroups = <String>{_centerOcc!.occurrenceId.value};
    int depthGuard = 0;
    while (currentGroups.isNotEmpty && depthGuard <= maxGeneration + 2) {
      depthGuard++;
      final List<_Unit> nextDirectUnits = <_Unit>[];
      final Set<String> levelUnits = <String>{};
      final List<List<_Occ>> nextGroups = <List<_Occ>>[];
      for (final List<_Occ> group in currentGroups) {
        for (final _Occ occ in group) {
          final List<_AncestorEdge> edges =
              directByChild[occ.occurrenceId.value] ?? const <_AncestorEdge>[];
          for (final _AncestorEdge edge in edges) {
            if (levelUnits.add(edge.parentUnit.key)) {
              nextDirectUnits.add(edge.parentUnit);
            }
            final String groupKey = edge.parentOccs
                .map((_Occ parent) => parent.occurrenceId.value)
                .join('+');
            if (seenGroups.add(groupKey)) {
              nextGroups.add(edge.parentOccs);
            }
          }
        }
      }
      if (nextDirectUnits.isEmpty) {
        break;
      }
      // Chain consecutive direct ancestor units within each row in canonical
      // card order; they must stay in order and in front of collaterals.
      final Map<int, List<_Unit>> directByRow = <int, List<_Unit>>{};
      for (final _Unit unit in nextDirectUnits) {
        directByRow.putIfAbsent(unit.generation, () => <_Unit>[]).add(unit);
      }
      for (final MapEntry<int, List<_Unit>> rowEntry in directByRow.entries) {
        final int row = rowEntry.key;
        final List<_Unit> directRow = rowEntry.value;
        for (int i = 0; i + 1 < directRow.length; i++) {
          addCandidate(directRow[i], directRow[i + 1]);
        }
        _Unit? firstSide2;
        _Unit? lastSide2;
        _Unit? firstSide1;
        _Unit? lastSide1;
        _Unit? firstMixed;
        _Unit? lastMixed;
        for (final _Unit unit in directRow) {
          final int side = _unitAncestorSide(unit);
          if (side == 2) {
            firstSide2 ??= unit;
            lastSide2 = unit;
          } else if (side == 1) {
            firstSide1 ??= unit;
            lastSide1 = unit;
          } else {
            firstMixed ??= unit;
            lastMixed = unit;
          }
        }
        final Set<String> directKeys = <String>{
          for (final _Unit unit in directRow) unit.key,
        };
        for (final _Unit unit in layers[row]) {
          if (directKeys.contains(unit.key)) {
            continue;
          }
          final int side = _unitAncestorSide(unit);
          if (side == 2) {
            final _Unit? anchor = firstSide2 ?? firstMixed ?? firstSide1;
            if (anchor != null) {
              addCandidate(unit, anchor);
            }
          } else if (side == 1) {
            final _Unit? anchor = lastSide1 ?? lastMixed ?? lastSide2;
            if (anchor != null) {
              addCandidate(anchor, unit);
            }
          }
        }
      }
      currentGroups = nextGroups;
    }
  }

  bool _previousCompatible() {
    final TreeLayout? prev = previous;
    if (prev == null) {
      return false;
    }
    if (prev.tree.id != tree.id || prev.direction != direction) {
      return false;
    }
    // Decision 0046 §5: a different center or occurrence anchor never reuses
    // previous frozen geometry or soft targets, so transitions equal fresh
    // computations for the destination center.
    if (prev._inputCenterId != inputCenterId ||
        prev._inputCenterOccurrenceId != inputCenterOccurrenceId) {
      return false;
    }
    final TreeLayoutMetrics a = prev.metrics;
    return a.cardWidth == metrics.cardWidth &&
        a.cardHeight == metrics.cardHeight &&
        a.coupleGap == metrics.coupleGap &&
        a.unitGap == metrics.unitGap &&
        a.rowGap == metrics.rowGap &&
        a.padding == metrics.padding;
  }

  void _loadPrevious() {
    _previousRowMinCenter.clear();
    final TreeLayout? prev = previous;
    if (prev == null || !_previousCompatible()) {
      previousUnitCenters = null;
      previousRelativeCenters = null;
      return;
    }
    final double mirror = prev.canvasWidth;
    double semanticX(double x) =>
        prev.direction == LayoutDirection.ltr ? mirror - x : x;
    previousUnitCenters = <String, double>{
      for (final MapEntry<String, double> entry
          in prev._unitCenterByKey.entries)
        entry.key: semanticX(entry.value),
    };
    final Map<OccurrenceId, double> absoluteCenters = <OccurrenceId, double>{};
    for (final NodePosition node in prev.nodes) {
      final double center = semanticX(node.bounds.centerX);
      absoluteCenters[node.occurrenceId] = center;
      final double? current = _previousRowMinCenter[node.generation];
      if (current == null || center < current) {
        _previousRowMinCenter[node.generation] = center;
      }
    }
    previousRelativeCenters = <OccurrenceId, double>{
      for (final NodePosition node in prev.nodes)
        node.occurrenceId:
            absoluteCenters[node.occurrenceId]! -
            (_previousRowMinCenter[node.generation] ??
                absoluteCenters[node.occurrenceId]!),
    };
  }

  // ---------------------------------------------------------------------------
  // Ordering
  // ---------------------------------------------------------------------------

  double _occOffset(_Occ occ) {
    if (!occ.unit.isCouple) {
      return 0;
    }
    final double step = (metrics.cardWidth + metrics.coupleGap) / 2;
    return occ.indexInUnit == 0 ? -step : step;
  }

  double _occCenterX(_Occ occ) => occ.unit.provisionalCenterX + _occOffset(occ);

  List<List<_Unit>> _initialOrders({
    bool reverse = false,
    bool groupBlocks = false,
  }) {
    final List<List<_Unit>> orders = List<List<_Unit>>.generate(
      maxGeneration + 1,
      (_) => <_Unit>[],
      growable: false,
    );
    final Map<String, double> rankByUnit = <String, double>{};

    for (int row = 0; row <= maxGeneration; row++) {
      final List<_Unit> rowUnits = List<_Unit>.of(layers[row])
        ..sort((_Unit a, _Unit b) => a.key.compareTo(b.key));
      final Map<String, double> priority = <String, double>{};
      double? minPrevious;
      double? maxPrevious;
      for (final _Unit unit in rowUnits) {
        final double? previousCenter = previousUnitCenters?[unit.key];
        if (previousCenter != null) {
          minPrevious = minPrevious == null
              ? previousCenter
              : math.min(minPrevious, previousCenter);
          maxPrevious = maxPrevious == null
              ? previousCenter
              : math.max(maxPrevious, previousCenter);
        }
      }
      final double previousSpan = minPrevious == null
          ? 1
          : math.max(1e-9, maxPrevious! - minPrevious);
      for (final _Unit unit in rowUnits) {
        final List<double> ranks = <double>[];
        for (final _ParentRef ref in _primaryRefsOfUnit(unit)) {
          final _Unit anchorUnit = ref.isPair ? ref.unit! : ref.parentOcc!.unit;
          final double? rank = rankByUnit[anchorUnit.key];
          if (rank != null) {
            ranks.add(rank + _refAnchorOffset(ref) / 1e7);
          }
        }
        if (ranks.isEmpty) {
          final double? previousCenter = previousUnitCenters?[unit.key];
          priority[unit.key] =
              previousCenter == null ||
                  minPrevious == null ||
                  (maxPrevious! - minPrevious).abs() < 1e-9
              ? 0.5
              : (previousCenter - minPrevious) / previousSpan;
        } else {
          priority[unit.key] =
              ranks.reduce((double a, double b) => a + b) / ranks.length;
        }
      }
      double priorityOf(_Unit unit) {
        return priority[unit.key] ?? 0.5;
      }

      // Constraint reference order: sibling blocks are hard-contiguous atoms
      // ordered by their own constrained barycenter/keys, without the legacy
      // post-hoc grouping attempt (decision 0047 §5). The legacy grouped path
      // stays available as a separate optimizer seed.
      final List<_Unit> ordered;
      if (groupBlocks) {
        final List<_Unit> constrained = _constrainedSort(
          row,
          rowUnits,
          priorityOf,
          blockKeyOf: (_Unit unit) => _siblingBlockKey[unit.key] ?? '',
          reverseTie: reverse,
        );
        ordered = _orderRowSiblingBlocks(row, constrained);
      } else {
        ordered = _constrainedBlockSort(row, rowUnits, priorityOf);
      }
      orders[row] = ordered;
      final int n = ordered.length;
      for (int i = 0; i < n; i++) {
        ordered[i].orderIndex = i;
        rankByUnit[ordered[i].key] = n <= 1 ? 0.5 : i / (n - 1);
      }
    }
    return orders;
  }

  final Map<int, Map<String, Set<String>>> _hardOut =
      <int, Map<String, Set<String>>>{};
  final Map<int, Map<String, Set<String>>> _hardIn =
      <int, Map<String, Set<String>>>{};

  List<_ParentRef> _primaryRefsOfUnit(_Unit unit) {
    final List<_ParentRef> refs = <_ParentRef>[];
    final Set<String> seen = <String>{};
    for (final PersonId personId in unit.personIds) {
      if (homeUnitByPerson[personId] != unit) {
        continue;
      }
      for (final _ParentRef ref
          in primaryRefsByPerson[personId] ?? const <_ParentRef>[]) {
        if (seen.add(ref.key)) {
          refs.add(ref);
        }
      }
    }
    return refs;
  }

  ParentLink? _primarySideLink(PersonId childId, ParentRole role) {
    ParentLink? best;
    for (final ParentLink link
        in linksByChild[childId] ?? const <ParentLink>[]) {
      if (link.role != role || !link.establishesBiologicalLineage) {
        continue;
      }
      if (best == null || _compareParentSelectionLinks(link, best) < 0) {
        best = link;
      }
    }
    return best;
  }

  void _collectHardEdges(Map<int, List<(String, String)>> edgesByRow) {
    final List<_CandidateEdge> candidates = <_CandidateEdge>[];
    final Map<int, Map<String, Set<String>>> out =
        <int, Map<String, Set<String>>>{};
    final Map<int, Map<String, Set<String>>> incoming =
        <int, Map<String, Set<String>>>{};
    for (final _Unit unit in unitList) {
      out.putIfAbsent(
        unit.generation,
        () => <String, Set<String>>{},
      )[unit.key] = <String>{};
      incoming.putIfAbsent(
        unit.generation,
        () => <String, Set<String>>{},
      )[unit.key] = <String>{};
    }
    // Sibling groups by primary parent anchor.
    final Map<String, List<PersonId>> siblingPeople =
        <String, List<PersonId>>{};
    for (final PersonId personId in personById.keys) {
      final String? groupKey = siblingGroupKeyByPerson[personId];
      final _Unit? homeUnit = homeUnitByPerson[personId];
      if (groupKey == null || homeUnit == null) {
        continue;
      }
      siblingPeople.putIfAbsent(groupKey, () => <PersonId>[]).add(personId);
    }

    // P1: definite sibling age (older leads later in trailing->leading order).
    // Edges are canonical candidates like every other row constraint; a row
    // whose age edges come from one sibling group is strictly acyclic and is
    // accepted directly for performance, while mixed-group rows detect cycles
    // deterministically and count them in siblingOrderCycleBreaks (0047 §4).
    final Map<int, Set<String>> ageGroupsByRow = <int, Set<String>>{};
    for (final MapEntry<String, List<PersonId>> entry
        in siblingPeople.entries) {
      final Map<int, List<PersonId>> datedByRow = <int, List<PersonId>>{};
      for (final PersonId personId in entry.value) {
        final _Unit? homeUnit = homeUnitByPerson[personId];
        if (homeUnit == null || personById[personId]?.birthDate == null) {
          continue;
        }
        datedByRow
            .putIfAbsent(homeUnit.generation, () => <PersonId>[])
            .add(personId);
      }
      for (final List<PersonId> rowMembers in datedByRow.values) {
        rowMembers.sort((PersonId a, PersonId b) => a.value.compareTo(b.value));
        for (int i = 0; i < rowMembers.length; i++) {
          for (int j = i + 1; j < rowMembers.length; j++) {
            final PersonId a = rowMembers[i];
            final PersonId b = rowMembers[j];
            final _Unit? unitA = homeUnitByPerson[a];
            final _Unit? unitB = homeUnitByPerson[b];
            if (unitA == null ||
                unitB == null ||
                unitA.key == unitB.key ||
                unitA.generation != unitB.generation) {
              continue;
            }
            final birthA = personById[a]?.birthDate;
            final birthB = personById[b]?.birthDate;
            if (birthA == null || birthB == null) {
              continue;
            }
            final bool aOlder = birthA.isDefinitelyBefore(birthB);
            final bool bOlder = birthB.isDefinitelyBefore(birthA);
            if (aOlder == bOlder) {
              continue;
            }
            ageGroupsByRow
                .putIfAbsent(unitA.generation, () => <String>{})
                .add(entry.key);
            candidates.add(
              _CandidateEdge(
                priority: 10,
                from: aOlder ? unitB : unitA,
                to: aOlder ? unitA : unitB,
                isSiblingAge: true,
              ),
            );
          }
        }
      }
    }

    // P2a: paternal parent-anchor units lead maternal ones.
    for (final PersonId childId in sortedParentsByChild.keys) {
      final ParentLink? fatherLink = _primarySideLink(
        childId,
        ParentRole.father,
      );
      final ParentLink? motherLink = _primarySideLink(
        childId,
        ParentRole.mother,
      );
      if (fatherLink == null || motherLink == null) {
        continue;
      }
      final _Unit? motherSideUnit = _parentAnchorUnitOfPerson(
        motherLink.parentId,
      );
      final _Unit? fatherSideUnit = _parentAnchorUnitOfPerson(
        fatherLink.parentId,
      );
      if (motherSideUnit == null ||
          fatherSideUnit == null ||
          motherSideUnit.key == fatherSideUnit.key ||
          motherSideUnit.generation != fatherSideUnit.generation) {
        continue;
      }
      candidates.add(
        _CandidateEdge(priority: 20, from: motherSideUnit, to: fatherSideUnit),
      );
    }

    // L02/0046: local ancestor-spine ordering replaces the global P2b
    // maternal-before-paternal row barrier.
    _collectAncestorOrderCandidates(candidates);

    // P3b: inside an explicit male/female couple unit, wife's siblings
    // precede the unit and husband's siblings follow it in the same row.
    // A sibling home unit that mixes multiple sibling groups is skipped only
    // when every group also has another external home unit (e.g. two siblings
    // married to the same person in affinity-like families), where ordering
    // this unit for 3b would inevitably split a higher-priority sibling group.
    bool hasOverlappingSiblingGroups(_Unit candidateUnit) {
      final Set<String> groups = <String>{};
      for (final PersonId personId in candidateUnit.personIds) {
        final String? group = siblingGroupKeyByPerson[personId];
        if (group != null) {
          groups.add(group);
        }
      }
      if (groups.length <= 1) {
        return false;
      }
      for (final String group in groups) {
        bool hasExternalUnit = false;
        for (final PersonId sibling
            in siblingPeople[group] ?? const <PersonId>[]) {
          final _Unit? siblingUnit = homeUnitByPerson[sibling];
          if (siblingUnit != null && siblingUnit.key != candidateUnit.key) {
            hasExternalUnit = true;
            break;
          }
        }
        if (!hasExternalUnit) {
          return false;
        }
      }
      return true;
    }

    for (final _Unit unit in unitList) {
      if (!unit.isCouple || unit.occurrences.length < 2) {
        continue;
      }
      final Person? trailing = personById[unit.trailingPerson];
      final Person? leading = personById[unit.leadingPerson];
      if (trailing == null || leading == null) {
        continue;
      }
      PersonId? wife;
      PersonId? husband;
      if (trailing.sex == PersonSex.female && leading.sex == PersonSex.male) {
        wife = unit.trailingPerson;
        husband = unit.leadingPerson;
      } else if (trailing.sex == PersonSex.male &&
          leading.sex == PersonSex.female) {
        wife = unit.leadingPerson;
        husband = unit.trailingPerson;
      }
      if (wife == null || husband == null) {
        continue;
      }
      final String? wifeGroup = siblingGroupKeyByPerson[wife];
      if (wifeGroup != null) {
        for (final PersonId sibling
            in siblingPeople[wifeGroup] ?? const <PersonId>[]) {
          final _Unit? siblingUnit = homeUnitByPerson[sibling];
          if (unit.personIds.contains(sibling) ||
              siblingUnit == null ||
              siblingUnit.key == unit.key ||
              siblingUnit.generation != unit.generation ||
              hasOverlappingSiblingGroups(siblingUnit)) {
            continue;
          }
          candidates.add(
            _CandidateEdge(priority: 30, from: siblingUnit, to: unit),
          );
        }
      }
      final String? husbandGroup = siblingGroupKeyByPerson[husband];
      if (husbandGroup != null) {
        for (final PersonId sibling
            in siblingPeople[husbandGroup] ?? const <PersonId>[]) {
          final _Unit? siblingUnit = homeUnitByPerson[sibling];
          if (unit.personIds.contains(sibling) ||
              siblingUnit == null ||
              siblingUnit.key == unit.key ||
              siblingUnit.generation != unit.generation ||
              hasOverlappingSiblingGroups(siblingUnit)) {
            continue;
          }
          candidates.add(
            _CandidateEdge(priority: 30, from: unit, to: siblingUnit),
          );
        }
      }
    }

    candidates.sort((_CandidateEdge a, _CandidateEdge b) {
      int cmp = a.priority.compareTo(b.priority);
      if (cmp != 0) {
        return cmp;
      }
      cmp = a.from.generation.compareTo(b.from.generation);
      if (cmp != 0) {
        return cmp;
      }
      cmp = a.from.key.compareTo(b.from.key);
      if (cmp != 0) {
        return cmp;
      }
      return a.to.key.compareTo(b.to.key);
    });

    bool reaches(Map<String, Set<String>> graph, String start, String target) {
      if (start == target) {
        return true;
      }
      final Set<String> visited = <String>{start};
      final List<String> queue = <String>[start];
      int head = 0;
      while (head < queue.length) {
        final String current = queue[head++];
        for (final String next in graph[current] ?? const <String>{}) {
          if (next == target) {
            return true;
          }
          if (visited.add(next)) {
            queue.add(next);
          }
        }
      }
      return false;
    }

    ancestorOrderCycleBreaks = 0;
    siblingOrderCycleBreaks = 0;
    for (final _CandidateEdge candidate in candidates) {
      final int row = candidate.from.generation;
      if (candidate.to.generation != row ||
          candidate.from.key == candidate.to.key) {
        continue;
      }
      final bool directAgeEdge =
          candidate.isSiblingAge && (ageGroupsByRow[row]?.length ?? 0) <= 1;
      if (!directAgeEdge &&
          reaches(out[row]!, candidate.to.key, candidate.from.key)) {
        if (candidate.isAncestor) {
          ancestorOrderCycleBreaks++;
        }
        if (candidate.isSiblingAge) {
          siblingOrderCycleBreaks++;
        }
        continue;
      }
      out[row]![candidate.from.key]!.add(candidate.to.key);
      incoming[row]![candidate.to.key]!.add(candidate.from.key);
    }
    _hardOut.clear();
    _hardIn.clear();
    for (final MapEntry<int, Map<String, Set<String>>> entry in out.entries) {
      _hardOut[entry.key] = entry.value;
      _hardIn[entry.key] = incoming[entry.key] ?? <String, Set<String>>{};
    }
    for (final MapEntry<int, Map<String, Set<String>>> entry
        in _hardOut.entries) {
      final List<(String, String)> edges = <(String, String)>[];
      for (final MapEntry<String, Set<String>> from in entry.value.entries) {
        for (final String to in from.value) {
          edges.add((from.key, to));
        }
      }
      edges.sort(((String, String) a, (String, String) b) {
        final int fromComparison = a.$1.compareTo(b.$1);
        if (fromComparison != 0) {
          return fromComparison;
        }
        return a.$2.compareTo(b.$2);
      });
      edgesByRow[entry.key] = edges;
    }
  }

  _Unit? _parentAnchorUnitOfPerson(PersonId personId) {
    final List<_ParentRef> refs =
        primaryRefsByPerson[personId] ?? const <_ParentRef>[];
    if (refs.isEmpty) {
      return null;
    }
    final _ParentRef ref = refs.first;
    return ref.isPair ? ref.unit : ref.parentOcc!.unit;
  }

  final Map<String, String> _siblingBlockKey = <String, String>{};

  List<_Unit> _constrainedSort(
    int row,
    List<_Unit> rowUnits,
    double Function(_Unit unit) priority, {
    String Function(_Unit unit)? blockKeyOf,
    bool reverseTie = false,
  }) {
    final Map<String, Set<String>> out =
        _hardOut[row] ?? const <String, Set<String>>{};
    final Map<String, Set<String>> incoming =
        _hardIn[row] ?? const <String, Set<String>>{};
    final Map<String, int> indegree = <String, int>{
      for (final _Unit unit in rowUnits)
        unit.key: (incoming[unit.key]?.length ?? 0),
    };
    final SplayTreeSet<String> available = SplayTreeSet<String>((
      String a,
      String b,
    ) {
      final double pa = priority(unitByKey[a]!);
      final double pb = priority(unitByKey[b]!);
      final int cmp = pa.compareTo(pb);
      if (cmp != 0) {
        return cmp;
      }
      final String ba = blockKeyOf?.call(unitByKey[a]!) ?? a;
      final String bb = blockKeyOf?.call(unitByKey[b]!) ?? b;
      final int blockCmp = ba.compareTo(bb);
      if (blockCmp != 0) {
        return blockCmp;
      }
      return reverseTie ? b.compareTo(a) : a.compareTo(b);
    });
    for (final _Unit unit in rowUnits) {
      if ((indegree[unit.key] ?? 0) == 0) {
        available.add(unit.key);
      }
    }
    final List<_Unit> ordered = <_Unit>[];
    while (available.isNotEmpty) {
      final String key = available.first;
      available.remove(key);
      ordered.add(unitByKey[key]!);
      for (final String next in out[key] ?? const <String>{}) {
        if (!indegree.containsKey(next)) {
          continue;
        }
        indegree[next] = indegree[next]! - 1;
        if (indegree[next] == 0) {
          available.add(next);
        }
      }
    }
    if (ordered.length != rowUnits.length) {
      // Should never happen because cycles are dropped while adding edges.
      final List<_Unit> remaining =
          rowUnits.where((_Unit unit) => !ordered.contains(unit)).toList()
            ..sort((_Unit a, _Unit b) => a.key.compareTo(b.key));
      ordered.addAll(remaining);
    }
    return ordered;
  }

  /// Constraints-only row ordering where each full-sibling block is a hard
  /// contiguous atom. Blocks and their members are ordered deterministically
  /// by constrained priority and canonical keys without any post-hoc grouping
  /// heuristic (decision 0047 §5). If contracting a block would create a hard
  /// edge cycle, falls back to the plain hard-edge constrained sort.
  List<_Unit> _constrainedBlockSort(
    int row,
    List<_Unit> rowUnits,
    double Function(_Unit unit) priority,
  ) {
    if (rowUnits.length < 2) {
      return List<_Unit>.of(rowUnits);
    }
    String blockKeyOf(_Unit unit) =>
        _siblingBlockKey[unit.key] ?? 'U:${unit.key}';
    final Map<String, List<_Unit>> blocks = <String, List<_Unit>>{};
    for (final _Unit unit in rowUnits) {
      blocks.putIfAbsent(blockKeyOf(unit), () => <_Unit>[]).add(unit);
    }
    final Map<String, Set<String>> hardOut =
        _hardOut[row] ?? const <String, Set<String>>{};
    final Map<String, Set<String>> hardIn =
        _hardIn[row] ?? const <String, Set<String>>{};

    final List<_Unit> ordered = <_Unit>[];
    final Map<String, int> blockIndegree = <String, int>{
      for (final String key in blocks.keys) key: 0,
    };
    final Map<String, Set<String>> blockOut = <String, Set<String>>{
      for (final String key in blocks.keys) key: <String>{},
    };
    final Map<String, String> blockOfUnit = <String, String>{
      for (final MapEntry<String, List<_Unit>> entry in blocks.entries)
        for (final _Unit unit in entry.value) unit.key: entry.key,
    };
    for (final MapEntry<String, List<_Unit>> entry in blocks.entries) {
      final String blockKey = entry.key;
      final List<_Unit> members = entry.value;
      final Set<String> memberKeys = <String>{
        for (final _Unit unit in members) unit.key,
      };
      // Order units inside the block respecting internal hard edges.
      final Map<String, int> memberIndegree = <String, int>{
        for (final String key in memberKeys)
          key: (hardIn[key] ?? const <String>{})
              .where(memberKeys.contains)
              .length,
      };
      final SplayTreeSet<String> memberReady = SplayTreeSet<String>((
        String a,
        String b,
      ) {
        final int cmp = priority(unitByKey[a]!)
            .compareTo(priority(unitByKey[b]!));
        return cmp != 0 ? cmp : a.compareTo(b);
      });
      for (final String key in memberKeys) {
        if (memberIndegree[key] == 0) {
          memberReady.add(key);
        }
      }
      final List<_Unit> blockOrdered = <_Unit>[];
      while (memberReady.isNotEmpty) {
        final String key = memberReady.first;
        memberReady.remove(key);
        blockOrdered.add(unitByKey[key]!);
        for (final String next in hardOut[key] ?? const <String>{}) {
          if (!memberIndegree.containsKey(next)) {
            continue;
          }
          memberIndegree[next] = memberIndegree[next]! - 1;
          if (memberIndegree[next] == 0) {
            memberReady.add(next);
          }
        }
      }
      if (blockOrdered.length != members.length) {
        // Internal cycle cannot happen with accepted hard edges; fall back.
        return _constrainedSort(row, rowUnits, priority);
      }
      ordered.addAll(blockOrdered);
      for (final String key in memberKeys) {
        for (final String to in hardOut[key] ?? const <String>{}) {
          final String? toBlock = blockOfUnit[to];
          if (toBlock == null || toBlock == blockKey) {
            continue;
          }
          if (blockOut[blockKey]!.add(toBlock)) {
            blockIndegree[toBlock] = blockIndegree[toBlock]! + 1;
          }
        }
      }
    }

    final Map<String, double> blockPriority = <String, double>{
      for (final MapEntry<String, List<_Unit>> entry in blocks.entries)
        entry.key:
            entry.value
                .map((_Unit unit) => priority(unit))
                .reduce((double a, double b) => a + b) /
            entry.value.length,
    };
    final SplayTreeSet<String> ready = SplayTreeSet<String>((
      String a,
      String b,
    ) {
      final int cmp = blockPriority[a]!.compareTo(blockPriority[b]!);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
    for (final MapEntry<String, int> entry in blockIndegree.entries) {
      if (entry.value == 0) {
        ready.add(entry.key);
      }
    }
    final List<String> blockOrder = <String>[];
    while (ready.isNotEmpty) {
      final String current = ready.first;
      ready.remove(current);
      blockOrder.add(current);
      for (final String next in blockOut[current]!) {
        blockIndegree[next] = blockIndegree[next]! - 1;
        if (blockIndegree[next] == 0) {
          ready.add(next);
        }
      }
    }
    if (blockOrder.length != blocks.length) {
      // Block contraction closed a cycle through foreign units; keep hard
      // constraints by falling back to the plain constrained sort.
      return _constrainedSort(row, rowUnits, priority);
    }

    final Map<String, List<_Unit>> orderedByBlock = <String, List<_Unit>>{};
    for (final MapEntry<String, List<_Unit>> entry in blocks.entries) {
      final List<_Unit> members = List<_Unit>.of(entry.value);
      final Set<String> memberKeys = <String>{
        for (final _Unit unit in members) unit.key,
      };
      final Map<String, int> memberIndegree = <String, int>{
        for (final String key in memberKeys)
          key: (hardIn[key] ?? const <String>{})
              .where(memberKeys.contains)
              .length,
      };
      final SplayTreeSet<String> memberReady = SplayTreeSet<String>((
        String a,
        String b,
      ) {
        final int cmp = priority(unitByKey[a]!)
            .compareTo(priority(unitByKey[b]!));
        return cmp != 0 ? cmp : a.compareTo(b);
      });
      for (final String key in memberKeys) {
        if (memberIndegree[key] == 0) {
          memberReady.add(key);
        }
      }
      final List<_Unit> blockOrdered = <_Unit>[];
      while (memberReady.isNotEmpty) {
        final String key = memberReady.first;
        memberReady.remove(key);
        blockOrdered.add(unitByKey[key]!);
        for (final String next in hardOut[key] ?? const <String>{}) {
          if (!memberIndegree.containsKey(next)) {
            continue;
          }
          memberIndegree[next] = memberIndegree[next]! - 1;
          if (memberIndegree[next] == 0) {
            memberReady.add(next);
          }
        }
      }
      orderedByBlock[entry.key] = blockOrdered;
    }
    final List<_Unit> result = <_Unit>[
      for (final String blockKey in blockOrder) ...orderedByBlock[blockKey]!,
    ];
    return result;
  }

  void _packProvisional(List<List<_Unit>> orders) {
    for (final List<_Unit> row in orders) {
      _packRow(row);
    }
  }

  void _packRow(List<_Unit> row) {
    double left = 0;
    for (final _Unit unit in row) {
      unit.provisionalCenterX = left + unit.width / 2;
      left += unit.width + metrics.unitGap;
    }
  }

  int _countCrossings(List<_Connection> edges) {
    if (edges.length < 2) {
      return 0;
    }
    final Map<int, List<_ProvEdge>> groups = <int, List<_ProvEdge>>{};
    for (final _Connection connection in edges) {
      final double sx = _refProvCenterX(connection.ref);
      final double ex = _occCenterX(connection.childOcc);
      final int key = connection.parentRow * 1000003 + connection.childRow;
      groups.putIfAbsent(key, () => <_ProvEdge>[]).add(_ProvEdge(sx, ex));
    }
    int total = 0;
    for (final List<_ProvEdge> group in groups.values) {
      if (group.length <= 64) {
        total += countLayerCrossings(<({LayoutPoint start, LayoutPoint end})>[
          for (final _ProvEdge edge in group)
            (start: LayoutPoint(edge.sx, 0), end: LayoutPoint(edge.ex, 0)),
        ]);
      } else {
        total += _countProvEdgeCrossings(group);
      }
    }
    return total;
  }

  double _refProvCenterX(_ParentRef ref) {
    if (ref.isPair) {
      return ref.unit!.provisionalCenterX;
    }
    return _occCenterX(ref.parentOcc!);
  }

  double _refCenterXFromMap(_ParentRef ref, Map<String, double> centers) {
    if (ref.isPair) {
      return centers[ref.unit!.key]!;
    }
    final _Occ occ = ref.parentOcc!;
    return centers[occ.unit.key]! + _occOffset(occ);
  }

  double _refAnchorOffset(_ParentRef ref) {
    return ref.isPair ? 0 : _occOffset(ref.parentOcc!);
  }

  int _siblingSplitsForOrders(List<List<_Unit>> orders) {
    int splits = 0;
    for (int row = 0; row < orders.length; row++) {
      splits += _siblingSplitsForRow(row, orders[row]);
    }
    return splits;
  }

  int _siblingSplitsForRow(int row, List<_Unit> ordered) {
    if (ordered.length < 2) {
      return 0;
    }
    int splits = 0;
    final Map<String, int> indexByKey = <String, int>{
      for (int i = 0; i < ordered.length; i++) ordered[i].key: i,
    };
    final Map<String, List<String>> groups = _siblingOrderKeysByRow[row] ?? {};
    for (final List<String> keys in groups.values) {
      if (keys.length < 2) {
        continue;
      }
      int minIndex = 1 << 30;
      int maxIndex = -1;
      int count = 0;
      for (final String key in keys) {
        final int? index = indexByKey[key];
        if (index == null) {
          continue;
        }
        minIndex = math.min(minIndex, index);
        maxIndex = math.max(maxIndex, index);
        count++;
      }
      if (count >= 2) {
        splits += (maxIndex - minIndex + 1) - count;
      }
    }
    return splits;
  }

  ({int crossings, double spanSum, double displacementSum, int splits})
  _rowContribution(List<List<_Unit>> orders, int row) {
    final List<_Connection> affected = <_Connection>[
      for (final _Connection connection in connections)
        if (connection.parentRow == row || connection.childRow == row)
          connection,
    ];
    final int crossings = _countCrossings(affected);
    double spanSum = 0;
    for (final _Connection connection in affected) {
      final double sx = _refProvCenterX(connection.ref);
      final double ex = _occCenterX(connection.childOcc);
      spanSum += (ex - sx).abs() * connection.multiplicity;
    }
    double displacementSum = 0;
    final Map<OccurrenceId, double>? previousRelative = previousRelativeCenters;
    if (previousRelative != null && row < orders.length) {
      final List<_Unit> rowUnits = orders[row];
      double rowMin = double.infinity;
      for (final _Unit unit in rowUnits) {
        for (final _Occ occ in unit.occurrences) {
          rowMin = math.min(rowMin, _occCenterX(occ));
        }
      }
      if (rowMin.isFinite) {
        for (final _Unit unit in rowUnits) {
          for (final _Occ occ in unit.occurrences) {
            final double? previous = previousRelative[occ.occurrenceId];
            if (previous == null) {
              continue;
            }
            displacementSum += ((_occCenterX(occ) - rowMin) - previous).abs();
          }
        }
      }
    }
    final int splits = row < orders.length
        ? _siblingSplitsForRow(row, orders[row])
        : 0;
    return (
      crossings: crossings,
      spanSum: spanSum,
      displacementSum: displacementSum,
      splits: splits,
    );
  }

  Map<int, Map<String, List<String>>>? _siblingOrderCache;

  Map<int, Map<String, List<String>>> get _siblingOrderKeysByRow {
    final Map<int, Map<String, List<String>>>? cached = _siblingOrderCache;
    if (cached != null) {
      return cached;
    }
    final Map<int, Map<String, List<String>>> result =
        <int, Map<String, List<String>>>{};
    final Map<int, Map<String, Set<String>>> seenUnits =
        <int, Map<String, Set<String>>>{};
    for (final PersonId personId in personById.keys) {
      final String? groupKey = siblingGroupKeyByPerson[personId];
      final _Unit? homeUnit = homeUnitByPerson[personId];
      if (groupKey == null || homeUnit == null) {
        continue;
      }
      final Map<String, Set<String>> groups = seenUnits.putIfAbsent(
        homeUnit.generation,
        () => <String, Set<String>>{},
      );
      final Set<String> unitKeys = groups.putIfAbsent(
        groupKey,
        () => <String>{},
      );
      if (unitKeys.add(homeUnit.key)) {
        result
            .putIfAbsent(homeUnit.generation, () => <String, List<String>>{})
            .putIfAbsent(groupKey, () => <String>[])
            .add(homeUnit.key);
      }
    }
    _siblingOrderCache = result;
    return result;
  }

  _Cost _evaluateOrders(List<List<_Unit>> orders) {
    _packProvisional(orders);
    final int crossings = _countCrossings(connections);
    double spanSum = 0;
    for (final _Connection connection in connections) {
      final double sx = _refProvCenterX(connection.ref);
      final double ex = _occCenterX(connection.childOcc);
      spanSum += (ex - sx).abs() * connection.multiplicity;
    }
    double displacementSum = 0;
    final Map<OccurrenceId, double>? previousRelative = previousRelativeCenters;
    if (previousRelative != null) {
      final Map<int, double> currentRowMin = <int, double>{};
      for (final _Unit unit in unitList) {
        for (final _Occ occ in unit.occurrences) {
          final int row = unit.generation;
          final double x = _occCenterX(occ);
          final double? current = currentRowMin[row];
          if (current == null || x < current) {
            currentRowMin[row] = x;
          }
        }
      }
      for (final _Unit unit in unitList) {
        for (final _Occ occ in unit.occurrences) {
          final double? previousCenter = previousRelative[occ.occurrenceId];
          if (previousCenter == null) {
            continue;
          }
          final int row = unit.generation;
          final double relativeNew = _occCenterX(occ) - currentRowMin[row]!;
          displacementSum += (relativeNew - previousCenter).abs();
        }
      }
    }
    final int splits = _siblingSplitsForOrders(orders);
    final int proximity = _proximityActive
        ? _proximityInversionsFromOrders(orders)
        : 0;
    final double cost =
        1000 * crossings +
        spanSum / metrics.cardWidth +
        0.5 * displacementSum / metrics.cardWidth +
        500 * splits;
    return _Cost(
      total: cost,
      crossings: crossings,
      spanSum: spanSum,
      displacementSum: displacementSum,
      splits: splits,
      proximity: proximity,
    );
  }

  /// Counts pairs of units in one row where a strictly nearer relative sits
  /// strictly farther from the center unit coordinate (decision 0045 §4).
  ///
  /// Uses provisional packed centers by default; pass [centers] to count from
  /// final semantic unit centers.
  int _proximityInversionsFromOrders(
    List<List<_Unit>> orders, {
    Map<String, double>? centers,
  }) {
    if (!_proximityActive || _centerUnit == null) {
      return 0;
    }
    final double centerX = centers != null
        ? (centers[_centerUnit!.key] ?? 0)
        : _centerUnit!.provisionalCenterX;
    double unitX(_Unit unit) =>
        centers != null ? (centers[unit.key] ?? 0) : unit.provisionalCenterX;
    int inversions = 0;
    for (final List<_Unit> row in orders) {
      final int count = row.length;
      if (count < 2) {
        continue;
      }
      final List<double> distances = List<double>.filled(count, 0);
      final List<double> offsets = List<double>.filled(count, 0);
      for (int i = 0; i < count; i++) {
        final _Unit unit = row[i];
        distances[i] = _unitDistances[unit.key] ?? double.infinity;
        offsets[i] = (unitX(unit) - centerX).abs();
      }
      for (int i = 0; i < count; i++) {
        for (int j = i + 1; j < count; j++) {
          if (distances[i] < distances[j] && offsets[i] > offsets[j] + 1e-9) {
            inversions++;
          } else if (distances[j] < distances[i] &&
              offsets[j] > offsets[i] + 1e-9) {
            inversions++;
          }
        }
      }
    }
    return inversions;
  }

  int _compareCost(_Cost a, _Cost b) {
    if (_proximityCompare) {
      int comparison = a.splits.compareTo(b.splits);
      if (comparison != 0) {
        return comparison;
      }
      comparison = a.proximity.compareTo(b.proximity);
      if (comparison != 0) {
        return comparison;
      }
      comparison = a.crossings.compareTo(b.crossings);
      if (comparison != 0) {
        return comparison;
      }
      if (a.spanSum < b.spanSum - 1e-9) {
        return -1;
      }
      if (a.spanSum > b.spanSum + 1e-9) {
        return 1;
      }
      if (a.displacementSum < b.displacementSum - 1e-9) {
        return -1;
      }
      if (a.displacementSum > b.displacementSum + 1e-9) {
        return 1;
      }
      return 0;
    }
    if (a.total < b.total - 1e-9) {
      return -1;
    }
    if (a.total > b.total + 1e-9) {
      return 1;
    }
    return 0;
  }

  final Map<String, Set<String>> _childUnitsByAnchor = <String, Set<String>>{};
  final Map<int, List<Set<String>>> _sharedParentGroupsByRow =
      <int, List<Set<String>>>{};

  List<List<_Unit>> _optimizeOrders() {
    _siblingBlockKey.clear();
    for (final PersonId personId in personById.keys) {
      final String? groupKey = siblingGroupKeyByPerson[personId];
      final _Unit? homeUnit = homeUnitByPerson[personId];
      if (groupKey == null || homeUnit == null) {
        continue;
      }
      final String? current = _siblingBlockKey[homeUnit.key];
      if (current == null || groupKey.compareTo(current) < 0) {
        _siblingBlockKey[homeUnit.key] = groupKey;
      }
    }
    _childUnitsByAnchor.clear();
    for (final _Connection connection in connections) {
      final _Unit? anchorUnit = connection.ref.isPair
          ? connection.ref.unit
          : connection.ref.parentOcc!.unit;
      if (anchorUnit != null) {
        _childUnitsByAnchor
            .putIfAbsent(anchorUnit.key, () => <String>{})
            .add(connection.childOcc.unit.key);
      }
    }

    // Pure constrained reference order and measurement (no block grouping).
    final List<List<_Unit>> rawOrders = _initialOrders();
    final _Cost rawCost = _evaluateOrders(rawOrders);
    _rawOrders = rawOrders;
    initialCrossings = rawCost.crossings;
    // The optimizer seed keeps the legacy grouped order separately so final
    // layouts and previous-layout stabilization are unchanged.
    final List<List<_Unit>> groupedOrders = _initialOrders(groupBlocks: true);
    _Cost groupedCost = _evaluateOrders(groupedOrders);
    List<List<_Unit>> baseOrders = groupedOrders;
    _Cost baseCost = groupedCost;
    final List<List<_Unit>> seedA = _reorderSiblingBlocks(baseOrders);
    if (_ordersSignature(seedA) != _ordersSignature(baseOrders)) {
      final _Cost seedACost = _evaluateOrders(seedA);
      if (_candidateNotWorse(seedACost, baseCost, seedA, baseOrders)) {
        baseOrders = seedA;
        baseCost = seedACost;
      }
    }
    _packProvisional(baseOrders);
    final (List<List<_Unit>> bestOrders, _Cost bestCost) = _optimizeFrom(
      baseOrders,
      baseCost,
    );
    List<List<_Unit>> result = bestOrders;
    _Cost resultCost = bestCost;
    // A deterministic reversed-barycenter seed escapes local optima on small
    // and medium trees; huge trees keep the single pass for bounded runtime.
    if (unitList.length <= 500 && unitList.length > 2) {
      final List<List<_Unit>> rawReverse = _initialOrders(
        reverse: true,
        groupBlocks: true,
      );
      final _Cost rawReverseCost = _evaluateOrders(rawReverse);
      List<List<_Unit>> seedB = _reorderSiblingBlocks(rawReverse);
      _Cost seedBCost = rawReverseCost;
      if (_ordersSignature(seedB) != _ordersSignature(rawReverse)) {
        final _Cost reorderedCost = _evaluateOrders(seedB);
        if (_candidateNotWorse(
          reorderedCost,
          rawReverseCost,
          seedB,
          rawReverse,
        )) {
          seedBCost = reorderedCost;
        } else {
          seedB = rawReverse;
        }
      }
      _packProvisional(seedB);
      final (List<List<_Unit>> alternateOrders, _Cost alternateCost) =
          _optimizeFrom(seedB, seedBCost);
      if (alternateCost.total < resultCost.total - 1e-9 ||
          ((alternateCost.total - resultCost.total).abs() <= 1e-9 &&
              _ordersSignature(alternateOrders)
                      .compareTo(_ordersSignature(result)) <
                  0)) {
        result = alternateOrders;
        resultCost = alternateCost;
      }
    }
    // The selected order must never cost more than the raw constrained order.
    if (resultCost.total > rawCost.total + 1e-9) {
      return rawOrders;
    }
    return result;
  }

  bool _candidateNotWorse(
    _Cost candidate,
    _Cost baseline,
    List<List<_Unit>> candidateOrders,
    List<List<_Unit>> baselineOrders,
  ) {
    if (candidate.total < baseline.total - 1e-9) {
      return true;
    }
    if (candidate.total > baseline.total + 1e-9) {
      return false;
    }
    return _ordersSignature(candidateOrders)
            .compareTo(_ordersSignature(baselineOrders)) <=
        0;
  }

  List<List<_Unit>> _reorderSiblingBlocks(List<List<_Unit>> orders) {
    return <List<_Unit>>[
      for (int row = 0; row < orders.length; row++)
        _orderRowSiblingBlocks(row, orders[row]),
    ];
  }

  List<_Unit> _orderRowSiblingBlocks(int row, List<_Unit> rowUnits) {
    if (rowUnits.length < 2) {
      return List<_Unit>.of(rowUnits);
    }
    final Map<String, List<_Unit>> blocks = <String, List<_Unit>>{};
    final Map<String, int> firstIndex = <String, int>{};
    for (int i = 0; i < rowUnits.length; i++) {
      final _Unit unit = rowUnits[i];
      final String blockKey = _siblingBlockKey[unit.key] ?? 'U:${unit.key}';
      blocks.putIfAbsent(blockKey, () => <_Unit>[]).add(unit);
      firstIndex.putIfAbsent(blockKey, () => i);
    }
    if (blocks.length == rowUnits.length) {
      return List<_Unit>.of(rowUnits);
    }
    // Validate within-block hard edges first.
    final Map<String, int> blockOrderIndex = <String, int>{
      for (int i = 0; i < rowUnits.length; i++) rowUnits[i].key: i,
    };
    final Map<String, String> blockOfUnit = <String, String>{
      for (final MapEntry<String, List<_Unit>> entry in blocks.entries)
        for (final _Unit unit in entry.value) unit.key: entry.key,
    };
    final Map<String, Set<String>> blockOut = <String, Set<String>>{
      for (final String key in blocks.keys) key: <String>{},
    };
    final Map<String, Set<String>> blockIncoming = <String, Set<String>>{
      for (final String key in blocks.keys) key: <String>{},
    };
    bool valid = true;
    final Map<String, Set<String>> out =
        _hardOut[row] ?? const <String, Set<String>>{};
    for (final MapEntry<String, Set<String>> entry in out.entries) {
      final String? fromBlock = blockOfUnit[entry.key];
      if (fromBlock == null) {
        continue;
      }
      for (final String to in entry.value) {
        final String? toBlock = blockOfUnit[to];
        if (toBlock == null) {
          continue;
        }
        if (fromBlock == toBlock) {
          if (blockOrderIndex[entry.key]! >= blockOrderIndex[to]!) {
            valid = false;
            break;
          }
        } else if (blockOut[fromBlock]!.add(toBlock)) {
          blockIncoming[toBlock]!.add(fromBlock);
        }
      }
      if (!valid) {
        break;
      }
    }
    if (!valid) {
      return List<_Unit>.of(rowUnits);
    }
    // Topologically order whole sibling blocks by first appearance using a
    // deterministic ready queue (Kahn) instead of scanning all blocks.
    final Map<String, int> remainingIncoming = <String, int>{
      for (final String key in blocks.keys) key: blockIncoming[key]!.length,
    };
    final SplayTreeSet<String> ready = SplayTreeSet<String>((
      String first,
      String second,
    ) {
      final int orderComparison = firstIndex[first]!.compareTo(
        firstIndex[second]!,
      );
      if (orderComparison != 0) {
        return orderComparison;
      }
      return first.compareTo(second);
    });
    for (final String key in blocks.keys) {
      if (remainingIncoming[key] == 0) {
        ready.add(key);
      }
    }
    final List<String> orderedBlocks = <String>[];
    while (ready.isNotEmpty) {
      final String current = ready.first;
      ready.remove(current);
      orderedBlocks.add(current);
      for (final String next in blockOut[current]!) {
        remainingIncoming[next] = remainingIncoming[next]! - 1;
        if (remainingIncoming[next] == 0) {
          ready.add(next);
        }
      }
    }
    if (orderedBlocks.length != blocks.length) {
      return List<_Unit>.of(rowUnits);
    }
    return <_Unit>[
      for (final String blockKey in orderedBlocks) ...blocks[blockKey]!,
    ];
  }

  String _ordersSignature(List<List<_Unit>> orders) => orders
      .map((List<_Unit> row) => row.map((_Unit u) => u.key).join(','))
      .join('|');

  (List<List<_Unit>>, _Cost) _optimizeFrom(
    List<List<_Unit>> initialOrders,
    _Cost initialCost,
  ) {
    final List<List<_Unit>> current = <List<_Unit>>[
      for (final List<_Unit> row in initialOrders) List<_Unit>.of(row),
    ];
    _Cost currentCost = initialCost;
    _packProvisional(current);

    final List<bool> sweeps = <bool>[true, false, true, false];
    for (final bool downSweep in sweeps) {
      final List<int> rows = <int>[for (int r = 0; r <= maxGeneration; r++) r];
      if (downSweep) {
        rows.removeAt(0);
      } else {
        rows.removeLast();
        rows.setAll(0, rows.reversed.toList());
      }
      for (final int row in rows) {
        if (row < 0 || row > maxGeneration) {
          continue;
        }
        final List<_Unit> currentRow = current[row];
        if (currentRow.length < 2) {
          continue;
        }
        final Map<String, double> rankByUnit = <String, double>{};
        for (int r = 0; r <= maxGeneration; r++) {
          final List<_Unit> units = current[r];
          final int n = units.length;
          for (int i = 0; i < n; i++) {
            rankByUnit[units[i].key] = n <= 1 ? 0.5 : i / (n - 1);
          }
        }
        double desiredFor(_Unit unit) {
          final List<double> values = <double>[];
          if (downSweep) {
            for (final _ParentRef ref in _primaryRefsOfUnit(unit)) {
              final _Unit anchorUnit = ref.isPair
                  ? ref.unit!
                  : ref.parentOcc!.unit;
              final double? rank = rankByUnit[anchorUnit.key];
              if (rank != null) {
                values.add(rank + _refAnchorOffset(ref) / 1e7);
              }
            }
          } else {
            for (final String childKey
                in _childUnitsByAnchor[unit.key] ?? const <String>{}) {
              final double? rank = rankByUnit[childKey];
              if (rank != null) {
                values.add(rank);
              }
            }
          }
          if (values.isEmpty) {
            return rankByUnit[unit.key] ?? 0.5;
          }
          return values.reduce((double a, double b) => a + b) / values.length;
        }

        final Map<String, double> rawDesired = <String, double>{
          for (final _Unit unit in currentRow) unit.key: desiredFor(unit),
        };
        final Map<String, double> groupSum = <String, double>{};
        final Map<String, int> groupCount = <String, int>{};
        for (final _Unit unit in currentRow) {
          final String? group = _siblingBlockKey[unit.key];
          if (group == null) {
            continue;
          }
          groupSum[group] = (groupSum[group] ?? 0) + rawDesired[unit.key]!;
          groupCount[group] = (groupCount[group] ?? 0) + 1;
        }
        double sweepPriority(_Unit unit) {
          final String? group = _siblingBlockKey[unit.key];
          if (group != null) {
            return groupSum[group]! / groupCount[group]!;
          }
          return rawDesired[unit.key]!;
        }

        final List<_Unit> constrained = _constrainedSort(
          row,
          List<_Unit>.of(currentRow),
          sweepPriority,
          blockKeyOf: (_Unit unit) => _siblingBlockKey[unit.key] ?? '',
        );
        final List<_Unit> candidate = _orderRowSiblingBlocks(row, constrained);
        bool same = true;
        for (int i = 0; i < candidate.length; i++) {
          if (candidate[i].key != currentRow[i].key) {
            same = false;
            break;
          }
        }
        if (same) {
          continue;
        }
        final ({
          int crossings,
          double spanSum,
          double displacementSum,
          int splits,
        })
        oldParts = _rowContribution(current, row);
        current[row] = candidate;
        _packRow(candidate);
        final ({
          int crossings,
          double spanSum,
          double displacementSum,
          int splits,
        })
        newParts = _rowContribution(current, row);
        final int candidateCrossings =
            currentCost.crossings - oldParts.crossings + newParts.crossings;
        final double candidateSpan =
            currentCost.spanSum - oldParts.spanSum + newParts.spanSum;
        final double candidateDisplacement =
            currentCost.displacementSum -
            oldParts.displacementSum +
            newParts.displacementSum;
        final int candidateSplits =
            currentCost.splits - oldParts.splits + newParts.splits;
        final double candidateTotal =
            1000 * candidateCrossings +
            candidateSpan / metrics.cardWidth +
            0.5 * candidateDisplacement / metrics.cardWidth +
            500 * candidateSplits;
        final _Cost candidateCost = _Cost(
          total: candidateTotal,
          crossings: candidateCrossings,
          spanSum: candidateSpan,
          displacementSum: candidateDisplacement,
          splits: candidateSplits,
        );
        bool accept =
            candidateCost.splits <= currentCost.splits &&
            candidateCost.total < currentCost.total - 1e-9;
        if (!accept &&
            candidateCost.splits <= currentCost.splits &&
            (candidateCost.total - currentCost.total).abs() <= 1e-9) {
          for (int i = 0; i < candidate.length; i++) {
            final int cmp = candidate[i].key.compareTo(currentRow[i].key);
            if (cmp < 0) {
              accept = true;
              break;
            }
            if (cmp > 0) {
              break;
            }
          }
        }
        if (accept) {
          currentCost = candidateCost;
        } else {
          current[row] = currentRow;
          _packRow(currentRow);
        }
      }
    }
    return (current, currentCost);
  }

  ({double max, double mean}) _centeringStatsFromUnitCenters(
    Map<String, double> unitCenters,
  ) {
    final Map<String, _CenteringGroup> groups = <String, _CenteringGroup>{};
    for (final ParentLink link in links) {
      final _ParentRef? ref = _refForLink(link);
      final _Occ? childHome = homeOccByPerson[link.childId];
      if (ref == null || childHome == null) {
        continue;
      }
      final double anchorX = ref.isPair
          ? (unitCenters[ref.unit!.key] ?? 0)
          : (unitCenters[ref.parentOcc!.unit.key] ?? 0) +
                _occOffset(ref.parentOcc!);
      final double childCenterX =
          (unitCenters[childHome.unit.key] ?? 0) + _occOffset(childHome);
      groups
          .putIfAbsent(ref.key, () => _CenteringGroup(anchorX))
          .add(childCenterX);
    }
    double maxDeviation = 0;
    double sum = 0;
    for (final _CenteringGroup group in groups.values) {
      final double deviation = (group.anchorX - group.mean).abs();
      if (deviation > maxDeviation) {
        maxDeviation = deviation;
      }
      sum += deviation;
    }
    return (max: maxDeviation, mean: groups.isEmpty ? 0 : sum / groups.length);
  }

  _Cost _actualCostFromCenters(
    List<List<_Unit>> orders,
    Map<String, double> centers,
  ) {
    final (
      :crossings,
      :weightedCost,
      :proximity,
      :splits,
      :spanSum,
      :displacementSum,
    ) = _computeRawCostFromCenters(
      orders,
    );
    return _Cost(
      total: weightedCost,
      crossings: crossings,
      spanSum: spanSum,
      displacementSum: displacementSum,
      splits: splits,
      proximity: _proximityInversionsFromOrders(orders, centers: centers),
    );
  }

  /// Refines the legacy-optimal orders with center-proximity inversions
  /// evaluated on the actual PAVA centers (decision 0045 §4).
  ///
  /// Sibling blocks and hard edges are preserved, and any reorder that would
  /// worsen the baseline centering max/mean (0044 / wife-with-children and
  /// parents hard constraint) is rejected before the lexicographic proximity
  /// comparison (splits, proximity, crossings, span, displacement).
  List<List<_Unit>> _refineOrdersForProximity(
    List<List<_Unit>> baselineOrders,
  ) {
    if (!_proximityActive || _centerUnit == null) {
      return baselineOrders;
    }
    if (unitList.length > 500) {
      return baselineOrders;
    }
    final List<List<_Unit>> current = <List<_Unit>>[
      for (final List<_Unit> row in baselineOrders) List<_Unit>.of(row),
    ];
    _assignX(current);
    Map<String, double> currentCenters = <String, double>{
      for (final _Unit unit in unitList) unit.key: unit.centerX,
    };
    final ({double max, double mean}) baselineCentering =
        _centeringStatsFromUnitCenters(currentCenters);
    _Cost currentCost = _actualCostFromCenters(current, currentCenters);
    final bool previousCompare = _proximityCompare;
    _proximityCompare = true;
    try {
      for (int pass = 0; pass < 4; pass++) {
        bool changed = false;
        for (int row = 0; row <= maxGeneration; row++) {
          final List<_Unit> currentRow = current[row];
          if (currentRow.length < 2) {
            continue;
          }
          final double centerX = currentCenters[_centerUnit!.key]!;
          final List<_Unit> byDistance = List<_Unit>.of(currentRow)
            ..sort((_Unit a, _Unit b) {
              final double da = _unitDistances[a.key] ?? double.infinity;
              final double db = _unitDistances[b.key] ?? double.infinity;
              if (da < db) {
                return -1;
              }
              if (da > db) {
                return 1;
              }
              return a.key.compareTo(b.key);
            });
          final Map<String, int> rankByUnit = <String, int>{};
          for (int i = 0; i < byDistance.length; i++) {
            rankByUnit[byDistance[i].key] = i + 1;
          }
          final Map<String, double> rawPriority = <String, double>{};
          for (final _Unit unit in currentRow) {
            if (unit.key == _centerUnit!.key) {
              rawPriority[unit.key] = 0;
              continue;
            }
            final int rank = rankByUnit[unit.key]!;
            rawPriority[unit.key] =
                (currentCenters[unit.key] ?? centerX) <= centerX + 1e-9
                ? -rank.toDouble()
                : rank.toDouble();
          }
          final Map<String, double> groupSum = <String, double>{};
          final Map<String, int> groupCount = <String, int>{};
          for (final _Unit unit in currentRow) {
            final String? group = _siblingBlockKey[unit.key];
            if (group == null) {
              continue;
            }
            groupSum[group] = (groupSum[group] ?? 0) + rawPriority[unit.key]!;
            groupCount[group] = (groupCount[group] ?? 0) + 1;
          }
          double sweepPriority(_Unit unit) {
            final String? group = _siblingBlockKey[unit.key];
            if (group != null) {
              return groupSum[group]! / groupCount[group]!;
            }
            return rawPriority[unit.key]!;
          }

          final List<_Unit> constrained = _constrainedSort(
            row,
            List<_Unit>.of(currentRow),
            sweepPriority,
            blockKeyOf: (_Unit unit) => _siblingBlockKey[unit.key] ?? '',
          );
          final List<_Unit> candidate = _orderRowSiblingBlocks(
            row,
            constrained,
          );
          bool same = true;
          for (int i = 0; i < candidate.length; i++) {
            if (candidate[i].key != currentRow[i].key) {
              same = false;
              break;
            }
          }
          if (same) {
            continue;
          }
          current[row] = candidate;
          _assignX(current);
          final Map<String, double> candidateCenters = <String, double>{
            for (final _Unit unit in unitList) unit.key: unit.centerX,
          };
          final ({double max, double mean}) candidateCentering =
              _centeringStatsFromUnitCenters(candidateCenters);
          final _Cost candidateCost = _actualCostFromCenters(
            current,
            candidateCenters,
          );
          bool accept = false;
          if (candidateCentering.max <= baselineCentering.max + 1e-6 &&
              candidateCentering.mean <= baselineCentering.mean + 1e-6) {
            final int comparison = _compareCost(candidateCost, currentCost);
            if (comparison < 0) {
              accept = true;
            } else if (comparison == 0) {
              for (int i = 0; i < candidate.length; i++) {
                final int cmp = candidate[i].key.compareTo(currentRow[i].key);
                if (cmp < 0) {
                  accept = true;
                  break;
                }
                if (cmp > 0) {
                  break;
                }
              }
            }
          }
          if (accept) {
            currentCenters = candidateCenters;
            currentCost = candidateCost;
            changed = true;
          } else {
            current[row] = currentRow;
            for (final _Unit unit in unitList) {
              unit.centerX = currentCenters[unit.key] ?? unit.centerX;
            }
          }
        }
        if (!changed) {
          break;
        }
      }
    } finally {
      _proximityCompare = previousCompare;
    }
    return current;
  }

  bool _hardEdgesOrdered(int row, List<_Unit> ordered) {
    final Map<String, Set<String>>? out = _hardOut[row];
    if (out == null || out.isEmpty) {
      return true;
    }
    final Map<String, int> indexByKey = <String, int>{
      for (int i = 0; i < ordered.length; i++) ordered[i].key: i,
    };
    for (final MapEntry<String, Set<String>> entry in out.entries) {
      final int? fromIndex = indexByKey[entry.key];
      if (fromIndex == null) {
        continue;
      }
      for (final String toKey in entry.value) {
        final int? toIndex = indexByKey[toKey];
        if (toIndex == null) {
          continue;
        }
        if (fromIndex >= toIndex) {
          return false;
        }
      }
    }
    return true;
  }

  bool _alignmentNotWorse(
    int violations,
    double maxDeviation,
    double meanDeviation,
    _RefinementMetrics baseline,
  ) {
    if (violations != baseline.alignmentViolations) {
      return violations < baseline.alignmentViolations;
    }
    if (maxDeviation > baseline.alignmentMax + 1e-6) {
      return false;
    }
    if (maxDeviation < baseline.alignmentMax - 1e-6) {
      return true;
    }
    return meanDeviation <= baseline.alignmentMean + 1e-6;
  }

  _RefinementMetrics _refinementMetrics(List<List<_Unit>> orders) {
    _assignX(
      orders,
      ancestorWeight: _proximityActive ? _ancestorPriorityWeight : 0,
    );
    final Map<String, double> centers = <String, double>{
      for (final _Unit unit in unitList) unit.key: unit.centerX,
    };
    final (
      :crossings,
      :weightedCost,
      :proximity,
      :splits,
      :spanSum,
      :displacementSum,
    ) = _computeRawCostFromCenters(
      orders,
    );
    final ({double max, double mean}) centering =
        _centeringStatsFromUnitCenters(centers);
    final ({int violations, double max, double mean}) alignment =
        _proximityActive
        ? _ancestorAlignmentFromUnitCenters(centers)
        : (violations: 0, max: 0.0, mean: 0.0);
    return _RefinementMetrics(
      splits: splits,
      proximity: proximity,
      crossings: crossings,
      gaps: _sharedParentGapsForOrders(orders),
      weightedCost: weightedCost,
      spanSum: spanSum,
      displacementSum: displacementSum,
      centeringMax: centering.max,
      centeringMean: centering.mean,
      alignmentViolations: alignment.violations,
      alignmentMax: alignment.max,
      alignmentMean: alignment.mean,
    );
  }

  /// Recomputes rows below [changedRow] with the deterministic constrained
  /// barycenter order induced by the modified rows, keeping sibling blocks
  /// contiguous and all hard row edges respected. Used only while evaluating
  /// a joint shared-parent convergence candidate on small trees.
  void _cascadeLowerRows(List<List<_Unit>> orders, int changedRow) {
    final Map<String, double> rankByUnit = <String, double>{};
    for (int r = 0; r <= changedRow && r < orders.length; r++) {
      final List<_Unit> units = orders[r];
      final int n = units.length;
      for (int i = 0; i < n; i++) {
        rankByUnit[units[i].key] = n <= 1 ? 0.5 : i / (n - 1);
      }
    }
    for (int r = changedRow + 1; r < orders.length; r++) {
      final List<_Unit> rowUnits = orders[r];
      if (rowUnits.isEmpty) {
        continue;
      }
      final Map<String, double> fallbackRank = <String, double>{
        for (int i = 0; i < rowUnits.length; i++)
          rowUnits[i].key: rowUnits.length <= 1
              ? 0.5
              : i / (rowUnits.length - 1),
      };
      double priorityOf(_Unit unit) {
        final List<double> ranks = <double>[];
        for (final _ParentRef ref in _primaryRefsOfUnit(unit)) {
          final _Unit anchorUnit = ref.isPair ? ref.unit! : ref.parentOcc!.unit;
          final double? rank = rankByUnit[anchorUnit.key];
          if (rank != null) {
            ranks.add(rank + _refAnchorOffset(ref) / 1e7);
          }
        }
        if (ranks.isEmpty) {
          return fallbackRank[unit.key] ?? 0.5;
        }
        return ranks.reduce((double a, double b) => a + b) / ranks.length;
      }

      final List<_Unit> constrained = _constrainedSort(
        r,
        List<_Unit>.of(rowUnits),
        priorityOf,
        blockKeyOf: (_Unit unit) => _siblingBlockKey[unit.key] ?? '',
      );
      final List<_Unit> ordered = _orderRowSiblingBlocks(r, constrained);
      orders[r] = ordered;
      final int n = ordered.length;
      for (int i = 0; i < n; i++) {
        rankByUnit[ordered[i].key] = n <= 1 ? 0.5 : i / (n - 1);
      }
    }
  }

  /// Soft shared-parent convergence refinement (decision 0047 §1).
  ///
  /// Runs after proximity refinement, never increases hard sibling splits,
  /// proximity inversions, crossings, or ancestor alignment, keeps centering
  /// within the baseline bounds, respects all hard row edges, and accepts
  /// only deterministic moves/blocks that strictly reduce shared-parent gaps.
  List<List<_Unit>> _refineOrdersForSharedParents(
    List<List<_Unit>> baselineOrders,
  ) {
    // Soft convergence is bounded to small/medium families (120 units) so
    // large trees keep the established performance budgets; proximity
    // refinement keeps its own 500-unit bound (decision 0047 §1).
    if (unitList.length > 120 || _sharedParentGroupsByRow.isEmpty) {
      return baselineOrders;
    }
    if (_sharedParentGapsForOrders(baselineOrders) == 0) {
      return baselineOrders;
    }
    final List<List<_Unit>> current = <List<_Unit>>[
      for (final List<_Unit> row in baselineOrders) List<_Unit>.of(row),
    ];
    _RefinementMetrics currentMetrics = _refinementMetrics(current);
    for (int pass = 0; pass < 8; pass++) {
      bool changed = false;
      for (int row = 0; row <= maxGeneration; row++) {
        final List<_Unit> rowUnits = current[row];
        if (rowUnits.length < 2 || rowUnits.length > 64) {
          continue;
        }
        final int currentRowGaps = _sharedParentGapsForRow(row, rowUnits);
        if (currentRowGaps == 0) {
          continue;
        }
        final int currentRowSplits = _siblingSplitsForRow(row, rowUnits);
        final List<List<_Unit>> candidates = <List<_Unit>>[];
        final Set<String> seenSignatures = <String>{};
        void addCandidate(List<_Unit> candidate) {
          final String signature = candidate
              .map((_Unit unit) => unit.key)
              .join(',');
          if (!seenSignatures.add(signature)) {
            return;
          }
          if (_siblingSplitsForRow(row, candidate) > currentRowSplits) {
            return;
          }
          if (!_hardEdgesOrdered(row, candidate)) {
            return;
          }
          if (_sharedParentGapsForRow(row, candidate) >= currentRowGaps) {
            return;
          }
          candidates.add(candidate);
        }

        final int n = rowUnits.length;
        for (int from = 0; from < n; from++) {
          for (int to = 0; to < n; to++) {
            if (from == to) {
              continue;
            }
            final List<_Unit> candidate = List<_Unit>.of(rowUnits);
            final _Unit unit = candidate.removeAt(from);
            candidate.insert(to, unit);
            addCandidate(candidate);
          }
        }
        // Whole sibling-block moves for multi-unit blocks.
        int runStart = 0;
        while (runStart < n) {
          final String blockKey =
              _siblingBlockKey[rowUnits[runStart].key] ??
              'U:${rowUnits[runStart].key}';
          int runEnd = runStart + 1;
          while (runEnd < n &&
              (_siblingBlockKey[rowUnits[runEnd].key] ??
                      'U:${rowUnits[runEnd].key}') ==
                  blockKey) {
            runEnd++;
          }
          if (runEnd - runStart >= 2) {
            final List<_Unit> segment = rowUnits.sublist(runStart, runEnd);
            final List<_Unit> remaining = <_Unit>[
              ...rowUnits.sublist(0, runStart),
              ...rowUnits.sublist(runEnd),
            ];
            for (int position = 0; position <= remaining.length; position++) {
              if (position == runStart) {
                continue;
              }
              addCandidate(<_Unit>[
                ...remaining.sublist(0, position),
                ...segment,
                ...remaining.sublist(position),
              ]);
            }
          }
          runStart = runEnd;
        }
        if (candidates.isEmpty) {
          continue;
        }

        List<List<_Unit>>? bestTrial;
        _RefinementMetrics? bestMetrics;
        bool betterCandidate(_RefinementMetrics a, _RefinementMetrics b) {
          if (a.gaps != b.gaps) {
            return a.gaps < b.gaps;
          }
          if (a.proximity != b.proximity) {
            return a.proximity < b.proximity;
          }
          if (a.crossings != b.crossings) {
            return a.crossings < b.crossings;
          }
          if (a.weightedCost < b.weightedCost - 1e-9) {
            return true;
          }
          if (a.weightedCost > b.weightedCost + 1e-9) {
            return false;
          }
          if (a.spanSum < b.spanSum - 1e-9) {
            return true;
          }
          if (a.spanSum > b.spanSum + 1e-9) {
            return false;
          }
          return a.displacementSum < b.displacementSum - 1e-9;
        }

        for (final List<_Unit> candidate in candidates) {
          final List<List<_Unit>> trial = <List<_Unit>>[
            for (final List<_Unit> rowOrder in current)
              List<_Unit>.of(rowOrder),
          ];
          trial[row] = candidate;
          _cascadeLowerRows(trial, row);
          final _RefinementMetrics metrics = _refinementMetrics(trial);
          final bool accepted =
              metrics.splits <= currentMetrics.splits &&
              metrics.proximity <= currentMetrics.proximity &&
              metrics.crossings <= currentMetrics.crossings &&
              metrics.gaps < currentMetrics.gaps &&
              _alignmentNotWorse(
                metrics.alignmentViolations,
                metrics.alignmentMax,
                metrics.alignmentMean,
                currentMetrics,
              );
          if (accepted &&
              (bestMetrics == null || betterCandidate(metrics, bestMetrics))) {
            bestMetrics = metrics;
            bestTrial = trial;
          }
        }
        if (bestMetrics != null) {
          for (int r = 0; r < current.length; r++) {
            current[r] = bestTrial![r];
          }
          currentMetrics = bestMetrics;
          changed = true;
        }
      }
      if (!changed) {
        break;
      }
    }
    return current;
  }

  // ---------------------------------------------------------------------------
  // X coordinates (PAVA)
  // ---------------------------------------------------------------------------

  /// Whether [orders] reproduce the previous compatible layout's unit order
  /// row by row. In that case every unit keeps its previous rank and must
  /// keep its previous position exactly (decision 0045 center stability).
  bool _ordersMatchPrevious(List<List<_Unit>> orders) {
    final TreeLayout? prev = previous;
    final Map<String, double>? frozen = previousUnitCenters;
    if (prev == null || frozen == null || !identical(prev.tree, tree)) {
      return false;
    }
    final Map<int, List<String>> previousRows = <int, List<String>>{};
    for (final LayoutUnit unit in prev.units) {
      previousRows.putIfAbsent(unit.generation, () => <String>[]).add(unit.key);
    }
    for (final List<String> keys in previousRows.values) {
      keys.sort((String a, String b) {
        final int comparison = (frozen[a] ?? 0).compareTo(frozen[b] ?? 0);
        return comparison != 0 ? comparison : a.compareTo(b);
      });
    }
    if (previousRows.length != orders.length) {
      return false;
    }
    for (int row = 0; row < orders.length; row++) {
      final List<String>? previousKeys = previousRows[row];
      final List<_Unit> currentKeys = orders[row];
      if (previousKeys == null || previousKeys.length != currentKeys.length) {
        return false;
      }
      for (int i = 0; i < currentKeys.length; i++) {
        if (previousKeys[i] != currentKeys[i].key) {
          return false;
        }
      }
    }
    return true;
  }

  void _assignX(List<List<_Unit>> orders, {double ancestorWeight = 0}) {
    final Map<String, double>? frozenCenters = previousUnitCenters;
    if (frozenCenters != null && _ordersMatchPrevious(orders)) {
      for (final _Unit unit in unitList) {
        final double? center = frozenCenters[unit.key];
        if (center != null) {
          unit.centerX = center;
        }
      }
      return;
    }
    final Map<String, double> centers = <String, double>{};
    for (final List<_Unit> row in orders) {
      double left = 0;
      for (final _Unit unit in row) {
        centers[unit.key] = left + unit.width / 2;
        left += unit.width + metrics.unitGap;
      }
    }
    final bool equalGroupWeights = unitList.length <= 500;
    final Map<String, int> groupChildCount = <String, int>{};
    if (equalGroupWeights) {
      for (final _Connection connection in connections) {
        groupChildCount[connection.ref.key] =
            (groupChildCount[connection.ref.key] ?? 0) + 1;
      }
    }
    final Map<String, List<_ChildContribution>> contributions =
        <String, List<_ChildContribution>>{};
    for (final _Connection connection in connections) {
      final _ParentRef ref = connection.ref;
      final _Unit anchorUnit = ref.isPair ? ref.unit! : ref.parentOcc!.unit;
      final double anchorOffset = ref.isPair ? 0 : _occOffset(ref.parentOcc!);
      contributions
          .putIfAbsent(anchorUnit.key, () => <_ChildContribution>[])
          .add(
            _ChildContribution(
              childUnitKey: connection.childOcc.unit.key,
              childOffset: _occOffset(connection.childOcc),
              anchorOffset: anchorOffset,
              weight: equalGroupWeights
                  ? 1.0 / (groupChildCount[ref.key] ?? 1)
                  : 1.0,
            ),
          );
    }

    /// Combined parent and child targets of [unit] minimise the full squared
    /// anchor-to-child-card objective for this row (coordinate descent),
    /// giving every primary anchor group equal total weight so sibling count
    /// does not skew the minimax balance. The optional previous centre is
    /// merged at weight 0.5 on the target sum per 0043. Returns the target
    /// centre and its PAVA weight.
    ({double? target, double weight}) unitCombinedTarget(
      _Unit unit,
      Map<String, double> current,
      double? previousCenter,
    ) {
      double sum = 0;
      double weight = 0;
      for (final _Occ occ in unit.occurrences) {
        if (!occ.isPrimary) {
          continue;
        }
        final List<_ParentRef> refs =
            primaryRefsByPerson[occ.personId] ?? const <_ParentRef>[];
        for (final _ParentRef ref in refs) {
          final double termWeight = equalGroupWeights
              ? 1.0 / (groupChildCount[ref.key] ?? 1)
              : 1.0;
          sum +=
              (_refCenterXFromMap(ref, current) - _occOffset(occ)) * termWeight;
          weight += termWeight;
        }
      }
      final List<_ChildContribution>? list = contributions[unit.key];
      if (list != null) {
        for (final _ChildContribution contribution in list) {
          final double? childCenter = current[contribution.childUnitKey];
          if (childCenter == null) {
            continue;
          }
          final double termWeight = contribution.weight;
          sum +=
              (childCenter +
                  contribution.childOffset -
                  contribution.anchorOffset) *
              termWeight;
          weight += termWeight;
        }
      }
      final double previousWeight = previousCenter == null ? 0.0 : 0.5;
      final List<_SpineTerm>? parentTerms = ancestorWeight > 0
          ? _spineParentTerms[unit.key]
          : null;
      final bool hasSpineTerms = parentTerms != null && parentTerms.isNotEmpty;
      if (weight <= 0 && !hasSpineTerms) {
        return (
          target: previousCenter ?? current[unit.key],
          weight: previousCenter == null ? 1.0 : 0.5,
        );
      }
      if (weight <= 0) {
        weight = 1.0;
        sum = current[unit.key] ?? 0;
      }
      sum += previousCenter == null ? 0.0 : 0.5 * previousCenter;
      weight += previousWeight;
      if (hasSpineTerms) {
        for (final _SpineTerm term in parentTerms) {
          final double? other = current[term.otherUnitKey];
          if (other == null) {
            continue;
          }
          final double termWeight = ancestorWeight * term.weight;
          sum += (other + term.offset) * termWeight;
          weight += termWeight;
        }
      }
      return (target: sum / weight, weight: weight);
    }

    void projectRow(
      List<_Unit> ordered,
      Map<String, double> targets,
      Map<String, double> weights,
      Map<String, double> current,
    ) {
      final int n = ordered.length;
      if (n == 0) {
        return;
      }
      final List<double> offsets = List<double>.filled(n, 0);
      for (int i = 1; i < n; i++) {
        offsets[i] =
            offsets[i - 1] +
            (ordered[i - 1].width + ordered[i].width) / 2 +
            metrics.unitGap;
      }
      final List<double> values = List<double>.filled(n, 0);
      final List<double> rowWeights = List<double>.filled(n, 1);
      for (int i = 0; i < n; i++) {
        final double target =
            targets[ordered[i].key] ?? current[ordered[i].key]!;
        values[i] = target - offsets[i];
        rowWeights[i] = weights[ordered[i].key] ?? 1.0;
      }
      // Weighted Pool Adjacent Violators.
      final List<double> blockSum = <double>[];
      final List<double> blockWeight = <double>[];
      final List<int> blockCount = <int>[];
      for (int i = 0; i < n; i++) {
        final double weight = rowWeights[i] <= 0 ? 1.0 : rowWeights[i];
        blockSum.add(values[i] * weight);
        blockWeight.add(weight);
        blockCount.add(1);
        while (blockSum.length > 1) {
          final int last = blockSum.length - 1;
          final double prevMean = blockSum[last - 1] / blockWeight[last - 1];
          final double lastMean = blockSum[last] / blockWeight[last];
          if (prevMean <= lastMean) {
            break;
          }
          blockSum[last - 1] += blockSum[last];
          blockWeight[last - 1] += blockWeight[last];
          blockCount[last - 1] += blockCount[last];
          blockSum.removeLast();
          blockWeight.removeLast();
          blockCount.removeLast();
        }
      }
      int cursor = 0;
      for (int b = 0; b < blockSum.length; b++) {
        final double mean = blockSum[b] / blockWeight[b];
        for (int k = 0; k < blockCount[b]; k++) {
          final _Unit unit = ordered[cursor];
          current[unit.key] = mean + offsets[cursor];
          cursor++;
        }
      }
    }

    final Map<String, double>? previousCenters = previousUnitCenters;
    final bool hasSpineTerms =
        ancestorWeight > 0 && _spineParentTerms.isNotEmpty;
    final int maxRounds = unitList.length <= 500
        ? (hasSpineTerms ? 2000 : 120)
        : (hasSpineTerms ? math.max(24, math.min(600, maxGeneration + 4)) : 5);
    for (int round = 0; round < maxRounds; round++) {
      double maxShift = 0;
      for (int pass = 0; pass < 2; pass++) {
        final bool down = pass == 0;
        final List<int> rows = <int>[
          for (int r = 0; r <= maxGeneration; r++) r,
        ];
        if (down) {
          rows.removeAt(0);
        } else {
          rows.removeLast();
          rows.setAll(0, rows.reversed.toList());
        }
        for (final int row in rows) {
          if (row < 0 || row > maxGeneration) {
            continue;
          }
          final List<_Unit> units = orders[row];
          if (units.isEmpty) {
            continue;
          }
          final Map<String, double> targets = <String, double>{};
          final Map<String, double> weights = <String, double>{};
          final Map<String, double> before = <String, double>{
            for (final _Unit unit in units) unit.key: centers[unit.key]!,
          };
          for (final _Unit unit in units) {
            final double? previousCenter = previousCenters?[unit.key];
            final ({double? target, double weight}) combined =
                unitCombinedTarget(unit, centers, previousCenter);
            targets[unit.key] = combined.target ?? centers[unit.key]!;
            weights[unit.key] = combined.weight;
          }
          projectRow(units, targets, weights, centers);
          for (final _Unit unit in units) {
            final double shift = (centers[unit.key]! - before[unit.key]!).abs();
            if (shift > maxShift) {
              maxShift = shift;
            }
          }
        }
      }
      if (round >= 3 && maxShift < 1e-7) {
        break;
      }
    }

    // Shift so the leftmost card edge sits exactly at padding.
    double minimumLeft = double.infinity;
    for (final _Unit unit in unitList) {
      minimumLeft = math.min(minimumLeft, centers[unit.key]! - unit.width / 2);
    }
    final double shift = metrics.padding - minimumLeft;
    for (final _Unit unit in unitList) {
      unit.centerX = centers[unit.key]! + shift;
    }
  }

  // ---------------------------------------------------------------------------
  // Geometry, lanes, routes and finalization
  // ---------------------------------------------------------------------------

  _Geometry _buildGeometry(List<List<_Unit>> orders) {
    // Initial bounds with provisional row tops; routing lanes are resolved
    // first using X centers, then row tops are computed with expanded gaps.
    final Map<String, double> centers = <String, double>{
      for (final _Unit unit in unitList) unit.key: unit.centerX,
    };

    double startXForRef(_ParentRef ref) => _refCenterXFromMap(ref, centers);
    double childX(_Occ occ) => centers[occ.unit.key]! + _occOffset(occ);

    // Groups per row gap for sibling bus lanes.
    final Map<int, Map<String, _LaneGroup>> groupsByGap =
        <int, Map<String, _LaneGroup>>{};
    final List<_RouteDraft> drafts = <_RouteDraft>[];
    for (final ParentLink link in links) {
      final _ParentRef? ref = _refForLink(link);
      final _Occ? childHome = homeOccByPerson[link.childId];
      if (ref == null || childHome == null) {
        continue;
      }
      final int parentRow = ref.parentRow;
      final int childRow = childHome.unit.generation;
      final double sx = startXForRef(ref);
      final double ex = childX(childHome);
      final String groupKey = '$parentRow|$childRow|${ref.key}';
      final _RouteDraft draft = _RouteDraft(
        link: link,
        ref: ref,
        parentOcc: ref.isPair
            ? _occurrenceInUnit(ref.unit!, link.parentId)
            : ref.parentOcc!,
        childHome: childHome,
        parentRow: parentRow,
        childRow: childRow,
        startX: sx,
        endX: ex,
        groupKey: groupKey,
      );
      drafts.add(draft);
      if (childRow == parentRow + 1) {
        final Map<String, _LaneGroup> gapGroups = groupsByGap.putIfAbsent(
          parentRow,
          () => <String, _LaneGroup>{},
        );
        final _LaneGroup group = gapGroups.putIfAbsent(
          groupKey,
          () => _LaneGroup(key: groupKey),
        );
        group.minX = math.min(group.minX, math.min(sx, ex));
        group.maxX = math.max(group.maxX, math.max(sx, ex));
        if ((sx - ex).abs() > 1e-9) {
          group.hasHorizontal = true;
        }
      }
    }

    final Map<int, int> laneCountByGap = <int, int>{};
    final Map<String, int> laneIndexByGroup = <String, int>{};
    for (final MapEntry<int, Map<String, _LaneGroup>> gapEntry
        in groupsByGap.entries) {
      final int gap = gapEntry.key;
      final List<_LaneGroup> horizontalGroups =
          gapEntry.value.values
              .where((_LaneGroup g) => g.hasHorizontal)
              .toList()
            ..sort((_LaneGroup a, _LaneGroup b) {
              final int cmp = a.minX.compareTo(b.minX);
              if (cmp != 0) {
                return cmp;
              }
              return a.key.compareTo(b.key);
            });
      final List<double> laneLastRight = <double>[];
      for (final _LaneGroup group in horizontalGroups) {
        int assigned = -1;
        for (int lane = 0; lane < laneLastRight.length; lane++) {
          if (laneLastRight[lane] + 6 <= group.minX) {
            assigned = lane;
            break;
          }
        }
        if (assigned < 0) {
          assigned = laneLastRight.length;
          laneLastRight.add(group.maxX);
        } else {
          laneLastRight[assigned] = group.maxX;
        }
        group.laneIndex = assigned;
        laneIndexByGroup[group.key] = assigned;
      }
      laneCountByGap[gap] = laneLastRight.length;
    }

    final List<double> rowGaps = List<double>.filled(
      math.max(0, maxGeneration),
      0,
    );
    for (int row = 0; row < maxGeneration; row++) {
      final int laneCount = laneCountByGap[row] ?? 0;
      rowGaps[row] = laneCount == 0
          ? metrics.rowGap
          : math.max(metrics.rowGap, 12.0 * (laneCount + 1));
    }
    final List<double> rowTops = List<double>.filled(maxGeneration + 1, 0);
    rowTops[0] = metrics.padding;
    for (int row = 0; row < maxGeneration; row++) {
      rowTops[row + 1] = rowTops[row] + metrics.cardHeight + rowGaps[row];
    }

    // Build node positions.
    final List<NodePosition> nodes = <NodePosition>[];
    for (final _Unit unit in unitList) {
      final double top = rowTops[unit.generation];
      for (final _Occ occ in unit.occurrences) {
        final double center = centers[unit.key]! + _occOffset(occ);
        final NodePosition position = NodePosition(
          occurrenceId: occ.occurrenceId,
          personId: occ.personId,
          generation: unit.generation,
          bounds: LayoutRect(
            left: center - metrics.cardWidth / 2,
            top: top,
            width: metrics.cardWidth,
            height: metrics.cardHeight,
          ),
          isPrimary: occ.isPrimary,
        );
        occ.position = position;
        nodes.add(position);
      }
    }

    double maximumRight = 0;
    for (final NodePosition node in nodes) {
      maximumRight = math.max(maximumRight, node.bounds.right);
    }

    String draftSortKey(_RouteDraft draft) =>
        '${draft.link.childId.value}|${draft.link.parentId.value}|'
        '${draft.link.role.index}|${draft.link.type.index}|'
        '${draft.link.status.index}|${draft.parentOcc.occurrenceId.value}|'
        '${draft.childHome.occurrenceId.value}|${draft.parentRow}|'
        '${draft.childRow}|${draft.ref.key}';

    // Cross-row detour channel allocation (forward non-adjacent links and
    // parent-row violations share the side-channel mechanism).
    final Map<String, (int parentRow, int childRow, String refKey)>
    crossGroupInfo = <String, (int parentRow, int childRow, String refKey)>{};
    for (final _RouteDraft draft in drafts) {
      if (draft.childRow != draft.parentRow + 1) {
        crossGroupInfo.putIfAbsent(
          draft.groupKey,
          () => (draft.parentRow, draft.childRow, draft.ref.key),
        );
      }
    }
    final List<String> crossGroupKeys = crossGroupInfo.keys.toList()
      ..sort((String first, String second) {
        final (int firstParent, int firstChild, String firstRef) =
            crossGroupInfo[first]!;
        final (int secondParent, int secondChild, String secondRef) =
            crossGroupInfo[second]!;
        int comparison = firstParent.compareTo(secondParent);
        if (comparison != 0) {
          return comparison;
        }
        comparison = firstChild.compareTo(secondChild);
        if (comparison != 0) {
          return comparison;
        }
        comparison = firstRef.compareTo(secondRef);
        if (comparison != 0) {
          return comparison;
        }
        return first.compareTo(second);
      });
    final Map<String, double> channelXByGroup = <String, double>{
      for (int i = 0; i < crossGroupKeys.length; i++)
        crossGroupKeys[i]: maximumRight + metrics.unitGap + 12.0 * i,
    };

    // Horizontal tracks for forward non-adjacent routes avoid sibling-bus
    // lanes: exits sit in the top band above all lanes of the gap and entries
    // in the bottom band below all lanes; with no lanes both share the gap
    // with distinct track positions. Tracks never coincide with a lane Y.
    final Map<_RouteDraft, double> belowParentByDraft = <_RouteDraft, double>{};
    final Map<_RouteDraft, double> aboveChildByDraft = <_RouteDraft, double>{};
    for (int gap = 0; gap < maxGeneration; gap++) {
      final int laneCount = laneCountByGap[gap] ?? 0;
      final double gapTop = rowTops[gap] + metrics.cardHeight;
      final double gapHeight = rowGaps[gap];
      final List<_RouteDraft> exits =
          drafts
              .where(
                (_RouteDraft draft) =>
                    draft.childRow > draft.parentRow + 1 &&
                    draft.parentRow == gap,
              )
              .toList()
            ..sort(
              (_RouteDraft first, _RouteDraft second) =>
                  draftSortKey(first).compareTo(draftSortKey(second)),
            );
      final List<_RouteDraft> entries =
          drafts
              .where(
                (_RouteDraft draft) =>
                    draft.childRow > draft.parentRow + 1 &&
                    draft.childRow - 1 == gap,
              )
              .toList()
            ..sort(
              (_RouteDraft first, _RouteDraft second) =>
                  draftSortKey(first).compareTo(draftSortKey(second)),
            );
      if (laneCount == 0) {
        final List<(_RouteDraft, bool)> tracks =
            <(_RouteDraft, bool)>[
              for (final _RouteDraft draft in exits) (draft, true),
              for (final _RouteDraft draft in entries) (draft, false),
            ]..sort(((_RouteDraft, bool) first, (_RouteDraft, bool) second) {
              final int keyComparison = draftSortKey(first.$1)
                  .compareTo(draftSortKey(second.$1));
              if (keyComparison != 0) {
                return keyComparison;
              }
              return first.$2 == second.$2 ? 0 : (first.$2 ? -1 : 1);
            });
        for (int index = 0; index < tracks.length; index++) {
          final (_RouteDraft draft, bool isExit) = tracks[index];
          final double y =
              gapTop + gapHeight * (index + 1) / (tracks.length + 1);
          if (isExit) {
            belowParentByDraft[draft] = y;
          } else {
            aboveChildByDraft[draft] = y;
          }
        }
      } else {
        for (int index = 0; index < exits.length; index++) {
          belowParentByDraft[exits[index]] =
              gapTop +
              gapHeight * ((index + 1) / (exits.length + 1)) / (laneCount + 1);
        }
        for (int index = 0; index < entries.length; index++) {
          aboveChildByDraft[entries[index]] =
              gapTop +
              gapHeight *
                  (laneCount + (index + 1) / (entries.length + 1)) /
                  (laneCount + 1);
        }
      }
    }
    final Map<String, _CoParentConnectorData> connectorByUnitKey =
        <String, _CoParentConnectorData>{};
    for (final _RouteDraft draft in drafts) {
      if (!draft.ref.isPair) {
        continue;
      }
      final _Unit unit = draft.ref.unit!;
      if (_unionPairKeys.contains(unit.key) ||
          connectorByUnitKey.containsKey(unit.key)) {
        continue;
      }
      _Occ? leftOcc;
      _Occ? rightOcc;
      for (final _Occ occ in unit.occurrences) {
        if (occ.indexInUnit == 0) {
          leftOcc = occ;
        } else if (occ.indexInUnit == 1) {
          rightOcc = occ;
        }
      }
      if (leftOcc == null || rightOcc == null) {
        continue;
      }
      final NodePosition left = leftOcc.position!;
      final NodePosition right = rightOcc.position!;
      final double drop = math.min(8.0, metrics.coupleGap / 2);
      final double y = math.max(left.bounds.bottom, right.bounds.bottom) + drop;
      final LayoutPoint anchor = LayoutPoint(
        (left.bounds.centerX + right.bounds.centerX) / 2,
        y,
      );
      connectorByUnitKey[unit.key] = _CoParentConnectorData(
        id: LayoutEdgeId('coparent:${unit.key}'),
        leftOccurrenceId: leftOcc.occurrenceId,
        rightOccurrenceId: rightOcc.occurrenceId,
        points: <LayoutPoint>[
          left.bounds.bottomCenter,
          LayoutPoint(left.bounds.centerX, y),
          LayoutPoint(right.bounds.centerX, y),
          right.bounds.bottomCenter,
        ],
        anchor: anchor,
      );
    }

    ({LayoutPoint start, _CoParentConnectorData? connector}) startForDraft(
      _RouteDraft draft,
    ) {
      final NodePosition parentPosition = draft.parentOcc.position!;
      if (draft.ref.isPair) {
        final _CoParentConnectorData? connector =
            connectorByUnitKey[draft.ref.unit!.key];
        if (connector != null) {
          return (start: connector.anchor, connector: connector);
        }
        return (
          start: LayoutPoint(draft.startX, parentPosition.bounds.centerY),
          connector: null,
        );
      }
      return (start: parentPosition.bounds.bottomCenter, connector: null);
    }

    double gapClearanceBelow(int row) {
      if (row >= maxGeneration) {
        return 8.0;
      }
      final double gap = rowGaps[row];
      final int lanes = laneCountByGap[row] ?? 0;
      return math.min(8.0, gap / (lanes + 2));
    }

    double gapClearanceAbove(int row) {
      if (row > 0) {
        final double gap = rowGaps[row - 1];
        final int lanes = laneCountByGap[row - 1] ?? 0;
        return math.min(8.0, gap / (lanes + 2));
      }
      final double top = rowTops.isEmpty ? 0 : rowTops[0];
      if (top <= 0) {
        return 0;
      }
      return math.min(8.0, top / 2);
    }

    List<LayoutPoint> dedupePoints(List<LayoutPoint> rawPoints) {
      final List<LayoutPoint> points = <LayoutPoint>[];
      for (final LayoutPoint point in rawPoints) {
        if (points.isEmpty ||
            points.last.x != point.x ||
            points.last.y != point.y) {
          points.add(point);
        }
      }
      return points;
    }

    List<LayoutEdgeRoute> buildEdges(Map<int, List<int>> laneRanksByGap) {
      final List<LayoutEdgeRoute> edges = <LayoutEdgeRoute>[];
      for (final _RouteDraft draft in drafts) {
        final NodePosition childPosition = draft.childHome.position!;
        final ({LayoutPoint start, _CoParentConnectorData? connector})
        anchorInfo = startForDraft(draft);
        final LayoutPoint start = anchorInfo.start;
        final LayoutPoint end = childPosition.bounds.topCenter;
        List<LayoutPoint> points;
        double? usedLaneY;
        if (draft.childRow == draft.parentRow + 1) {
          final int? slot = laneIndexByGroup[draft.groupKey];
          final int laneCount = laneCountByGap[draft.parentRow] ?? 0;
          if (slot != null && laneCount > 0 && (start.x - end.x).abs() > 1e-9) {
            final double gapTop = rowTops[draft.parentRow] + metrics.cardHeight;
            final double gap = rowGaps[draft.parentRow];
            final int rank = laneRanksByGap[draft.parentRow]![slot];
            usedLaneY = gapTop + gap * (rank + 1) / (laneCount + 1);
            points = <LayoutPoint>[
              start,
              LayoutPoint(start.x, usedLaneY),
              LayoutPoint(end.x, usedLaneY),
              end,
            ];
          } else {
            points = <LayoutPoint>[start, end];
          }
        } else if (draft.childRow > draft.parentRow + 1) {
          final double channelX = channelXByGroup[draft.groupKey]!;
          final double belowParent = belowParentByDraft[draft]!;
          final double aboveChild = aboveChildByDraft[draft]!;
          points = <LayoutPoint>[
            start,
            LayoutPoint(start.x, belowParent),
            LayoutPoint(channelX, belowParent),
            LayoutPoint(channelX, aboveChild),
            LayoutPoint(end.x, aboveChild),
            end,
          ];
        } else {
          // Parent-row violation return path: drop below the parent row and
          // return above the child row with actual clearance so no segment
          // runs along or enters any foreign card boundary (0048).
          final double channelX = channelXByGroup[draft.groupKey]!;
          final double rowBottom =
              rowTops[draft.parentRow] + metrics.cardHeight;
          final double belowY = rowBottom + gapClearanceBelow(draft.parentRow);
          final double childTop = childPosition.bounds.top;
          final double aboveY = childTop - gapClearanceAbove(draft.childRow);
          final List<LayoutPoint> rawPoints = <LayoutPoint>[
            start,
            LayoutPoint(start.x, belowY),
            LayoutPoint(channelX, belowY),
            LayoutPoint(channelX, aboveY),
            LayoutPoint(end.x, aboveY),
            end,
          ];
          points = dedupePoints(rawPoints);
        }
        edges.add(
          ParentChildEdgeRoute(
            id: LayoutEdgeId(
              'parent:${draft.link.childId.value}:${draft.link.parentId.value}:'
              '${draft.link.role.name}:${draft.link.type.name}:'
              '${draft.link.status.name}:${draft.parentOcc.occurrenceId.value}->'
              '${draft.childHome.occurrenceId.value}',
            ),
            points: points,
            parentLink: draft.link,
            parentOccurrenceId: draft.parentOcc.occurrenceId,
            childOccurrenceId: draft.childHome.occurrenceId,
            isCoupleAnchor: draft.ref.isPair,
            laneY: usedLaneY,
            usesCoParentConnector: anchorInfo.connector != null,
          ),
        );
      }
      final List<_CoParentConnectorData> connectors =
          connectorByUnitKey.values.toList()..sort(
            (_CoParentConnectorData a, _CoParentConnectorData b) =>
                a.id.value.compareTo(b.id.value),
          );
      for (final _CoParentConnectorData connector in connectors) {
        edges.add(
          CoParentConnectorRoute(
            id: connector.id,
            points: connector.points,
            leftOccurrenceId: connector.leftOccurrenceId,
            rightOccurrenceId: connector.rightOccurrenceId,
          ),
        );
      }

      // Union routes.
      for (final UnionPeriod union in unions) {
        final _Unit? unit =
            pairUnitByKey[_pairKey(union.personAId, union.personBId)];
        if (unit == null) {
          continue;
        }
        _Occ? occA;
        _Occ? occB;
        for (final _Occ occ in unit.occurrences) {
          if (occ.personId == union.personAId) {
            occA = occ;
          } else if (occ.personId == union.personBId) {
            occB = occ;
          }
        }
        if (occA == null || occB == null) {
          throw StateError(
            'Union "${union.id.value}" is not paired in the layout',
          );
        }
        final NodePosition positionA = occA.position!;
        final NodePosition positionB = occB.position!;
        final List<LayoutPoint> points =
            positionA.bounds.left <= positionB.bounds.left
            ? <LayoutPoint>[
                positionA.bounds.rightCenter,
                positionB.bounds.leftCenter,
              ]
            : <LayoutPoint>[
                positionB.bounds.rightCenter,
                positionA.bounds.leftCenter,
              ];
        edges.add(
          UnionEdgeRoute(
            id: LayoutEdgeId(
              'union:${union.id.value}:${occA.occurrenceId.value}:'
              '${occB.occurrenceId.value}',
            ),
            points: points,
            union: union,
            personAOccurrenceId: occA.occurrenceId,
            personBOccurrenceId: occB.occurrenceId,
          ),
        );
      }
      edges.sort(
        (LayoutEdgeRoute first, LayoutEdgeRoute second) =>
            first.id.value.compareTo(second.id.value),
      );
      return edges;
    }

    final Map<int, List<int>> laneRanksByGap = <int, List<int>>{
      for (int gap = 0; gap < maxGeneration; gap++)
        if ((laneCountByGap[gap] ?? 0) > 0)
          gap: List<int>.generate(laneCountByGap[gap]!, (int i) => i),
    };
    final List<LayoutEdgeRoute> initialEdges = buildEdges(laneRanksByGap);
    final int initialVisible = _countVisibleCrossingsForEdges(
      initialEdges,
      rowTops,
      rowGaps,
    );
    int accepted = 0;
    int rejected = 0;
    int cycleSkips = 0;
    if (maxGeneration > 0) {
      final Map<int, List<_LaneDraftInfo>> laneDraftsByGap =
          <int, List<_LaneDraftInfo>>{};
      for (final _RouteDraft draft in drafts) {
        if (draft.childRow != draft.parentRow + 1) {
          continue;
        }
        final int? slot = laneIndexByGroup[draft.groupKey];
        final int laneCount = laneCountByGap[draft.parentRow] ?? 0;
        if (slot == null || laneCount == 0) {
          continue;
        }
        final LayoutPoint start = startForDraft(draft).start;
        final LayoutPoint end = draft.childHome.position!.bounds.topCenter;
        if ((start.x - end.x).abs() <= 1e-9) {
          continue;
        }
        final _LaneDraftInfo info = _LaneDraftInfo(
          startX: start.x,
          endX: end.x,
          startY: start.y,
          slot: slot,
        );
        final List<_LaneDraftInfo> list = laneDraftsByGap.putIfAbsent(
          draft.parentRow,
          () => <_LaneDraftInfo>[],
        );
        bool duplicate = false;
        for (final _LaneDraftInfo existing in list) {
          if (existing.startX == info.startX &&
              existing.endX == info.endX &&
              existing.startY == info.startY &&
              existing.slot == info.slot) {
            duplicate = true;
            break;
          }
        }
        if (!duplicate) {
          list.add(info);
        }
      }
      final Map<OccurrenceId, int> generationByOccurrence = <OccurrenceId, int>{
        for (final NodePosition node in nodes)
          node.occurrenceId: node.generation,
      };
      for (int gap = 0; gap < maxGeneration; gap++) {
        final int laneCount = laneCountByGap[gap] ?? 0;
        if (laneCount < 2) {
          continue;
        }
        final List<_LaneDraftInfo> dynamicDrafts =
            laneDraftsByGap[gap] ?? const <_LaneDraftInfo>[];
        // Deterministic performance stop rule (0048): very wide bus gaps keep
        // their original greedy lanes and only contribute to the measured
        // visible crossing count.
        if (laneCount > 16 || dynamicDrafts.length > 256) {
          continue;
        }
        final double gapTop = rowTops[gap] + metrics.cardHeight;
        final double gapHeight = rowGaps[gap];
        final double gapBottom = gapTop + gapHeight;
        final List<_GapHSeg> staticH = <_GapHSeg>[];
        final List<_GapVSeg> staticV = <_GapVSeg>[];
        for (final LayoutEdgeRoute edge in initialEdges) {
          if (edge is ParentChildEdgeRoute &&
              edge.laneY != null &&
              generationByOccurrence[edge.parentOccurrenceId] == gap) {
            continue;
          }
          _appendEdgeSegmentsForGap(edge, gapTop, gapBottom, staticH, staticV);
        }
        int evaluateGap(List<int> ranks) {
          final List<_GapHSeg> horizontal = List<_GapHSeg>.of(staticH);
          final List<_GapVSeg> vertical = List<_GapVSeg>.of(staticV);
          for (final _LaneDraftInfo draft in dynamicDrafts) {
            final double y =
                gapTop + gapHeight * (ranks[draft.slot] + 1) / (laneCount + 1);
            final double top = math.max(draft.startY, gapTop);
            if (y - top > 1e-9) {
              vertical.add(_GapVSeg(draft.startX, top, y));
            }
            final double left = math.min(draft.startX, draft.endX);
            final double right = math.max(draft.startX, draft.endX);
            if (right - left > 1e-9) {
              horizontal.add(_GapHSeg(left, right, y));
            }
            if (gapBottom - y > 1e-9) {
              vertical.add(_GapVSeg(draft.endX, y, gapBottom));
            }
          }
          return _countGapCrossingsMerged(horizontal, vertical);
        }

        List<int> ranks = List<int>.generate(laneCount, (int i) => i);
        int current = evaluateGap(ranks);
        final Set<String> visited = <String>{ranks.join(',')};
        final int maxProbes = 2 * laneCount * laneCount;
        final int maxPasses = laneCount;
        int probes = 0;
        bool stop = false;
        for (int pass = 0; pass < maxPasses && !stop; pass++) {
          bool improvedThisPass = false;
          for (int slot = 0; slot + 1 < laneCount && !stop; slot++) {
            if (probes >= maxProbes) {
              stop = true;
              break;
            }
            final List<int> candidate = List<int>.of(ranks);
            final int swapped = candidate[slot];
            candidate[slot] = candidate[slot + 1];
            candidate[slot + 1] = swapped;
            final String signature = candidate.join(',');
            if (!visited.add(signature)) {
              cycleSkips++;
              continue;
            }
            probes++;
            final int candidateCount = evaluateGap(candidate);
            if (candidateCount < current) {
              ranks = candidate;
              current = candidateCount;
              accepted++;
              improvedThisPass = true;
            } else {
              rejected++;
            }
          }
          if (!improvedThisPass) {
            stop = true;
          }
        }
        laneRanksByGap[gap] = ranks;
      }
    }
    final List<LayoutEdgeRoute> finalEdges = accepted == 0
        ? initialEdges
        : buildEdges(laneRanksByGap);
    final int finalVisible = accepted == 0
        ? initialVisible
        : _countVisibleCrossingsForEdges(finalEdges, rowTops, rowGaps);
    return _Geometry(
      nodes: nodes,
      edges: finalEdges,
      rowTops: rowTops,
      centers: centers,
      visibleCrossings: finalVisible,
      initialVisibleCrossings: initialVisible,
      laneSwapsAccepted: accepted,
      laneSwapsRejected: rejected,
      laneSwapCycleSkips: cycleSkips,
    );
  }

  void _appendEdgeSegmentsForGap(
    LayoutEdgeRoute edge,
    double gapTop,
    double gapBottom,
    List<_GapHSeg> horizontal,
    List<_GapVSeg> vertical,
  ) {
    const double eps = 1e-9;
    for (int index = 1; index < edge.points.length; index++) {
      final LayoutPoint first = edge.points[index - 1];
      final LayoutPoint second = edge.points[index];
      final double dx = (first.x - second.x).abs();
      final double dy = (first.y - second.y).abs();
      if (dy <= eps) {
        if (dx <= eps) {
          continue;
        }
        final double y = first.y;
        if (y > gapTop + eps && y < gapBottom - eps) {
          horizontal.add(
            _GapHSeg(
              math.min(first.x, second.x),
              math.max(first.x, second.x),
              y,
            ),
          );
        }
      } else if (dx <= eps) {
        final double low = math.max(math.min(first.y, second.y), gapTop);
        final double high = math.min(math.max(first.y, second.y), gapBottom);
        if (high - low > eps) {
          vertical.add(_GapVSeg(first.x, low, high));
        }
      }
    }
  }

  int _countVisibleCrossingsForEdges(
    List<LayoutEdgeRoute> edges,
    List<double> rowTops,
    List<double> rowGaps,
  ) {
    if (maxGeneration <= 0) {
      return 0;
    }
    int total = 0;
    for (int gap = 0; gap < maxGeneration; gap++) {
      final double gapTop = rowTops[gap] + metrics.cardHeight;
      final double gapBottom = gapTop + rowGaps[gap];
      final List<_GapHSeg> horizontal = <_GapHSeg>[];
      final List<_GapVSeg> vertical = <_GapVSeg>[];
      for (final LayoutEdgeRoute edge in edges) {
        _appendEdgeSegmentsForGap(
          edge,
          gapTop,
          gapBottom,
          horizontal,
          vertical,
        );
      }
      total += _countGapCrossingsMerged(horizontal, vertical);
    }
    return total;
  }

  _Occ _occurrenceInUnit(_Unit unit, PersonId personId) {
    for (final _Occ occ in unit.occurrences) {
      if (occ.personId == personId) {
        return occ;
      }
    }
    // A secondary parent link may reference a parent outside the anchor pair;
    // fall back to the parent's home occurrence.
    return homeOccByPerson[personId]!;
  }

  TreeLayout _finalize(_Geometry geometry, LayoutStats stats) {
    List<NodePosition> nodes = geometry.nodes;
    List<LayoutEdgeRoute> edges = geometry.edges;
    double canvasWidth =
        nodes
            .map((NodePosition n) => n.bounds.right)
            .fold<double>(metrics.padding, math.max) +
        metrics.padding;
    double canvasHeight =
        math.max(
          nodes
              .map((NodePosition n) => n.bounds.bottom)
              .fold<double>(metrics.padding, math.max),
          edges
              .expand((LayoutEdgeRoute e) => e.points)
              .map((LayoutPoint p) => p.y)
              .fold<double>(metrics.padding, math.max),
        ) +
        metrics.padding;
    // Ensure edges (channels) fit inside the canvas width.
    final double maxEdgeX = edges
        .expand((LayoutEdgeRoute e) => e.points)
        .map((LayoutPoint p) => p.x)
        .fold<double>(0, math.max);
    if (maxEdgeX + metrics.padding > canvasWidth) {
      canvasWidth = maxEdgeX + metrics.padding;
    }

    if (direction == LayoutDirection.ltr) {
      final double mirror = canvasWidth;
      final Map<OccurrenceId, NodePosition> mirrored =
          <OccurrenceId, NodePosition>{};
      for (final NodePosition node in nodes) {
        final LayoutRect old = node.bounds;
        mirrored[node.occurrenceId] = NodePosition(
          occurrenceId: node.occurrenceId,
          personId: node.personId,
          generation: node.generation,
          bounds: LayoutRect(
            left: mirror - old.right,
            top: old.top,
            width: old.width,
            height: old.height,
          ),
          isPrimary: node.isPrimary,
        );
      }
      nodes = <NodePosition>[
        for (final _Occ occ in occById.values) mirrored[occ.occurrenceId]!,
      ];
      for (final _Occ occ in occById.values) {
        occ.position = mirrored[occ.occurrenceId];
      }
      nodes.sort(_compareNodes);
      edges = <LayoutEdgeRoute>[];
      for (final LayoutEdgeRoute edge in geometry.edges) {
        final List<LayoutPoint> points = <LayoutPoint>[
          for (final LayoutPoint point in edge.points)
            LayoutPoint(mirror - point.x, point.y),
        ];
        switch (edge) {
          case ParentChildEdgeRoute():
            edges.add(
              ParentChildEdgeRoute(
                id: edge.id,
                points: points,
                parentLink: edge.parentLink,
                parentOccurrenceId: edge.parentOccurrenceId,
                childOccurrenceId: edge.childOccurrenceId,
                isCoupleAnchor: edge.isCoupleAnchor,
                laneY: edge.laneY,
                usesCoParentConnector: edge.usesCoParentConnector,
              ),
            );
          case UnionEdgeRoute():
            edges.add(
              UnionEdgeRoute(
                id: edge.id,
                points: points,
                union: edge.union,
                personAOccurrenceId: edge.personAOccurrenceId,
                personBOccurrenceId: edge.personBOccurrenceId,
              ),
            );
          case CoParentConnectorRoute():
            edges.add(
              CoParentConnectorRoute(
                id: edge.id,
                points: points,
                leftOccurrenceId: edge.leftOccurrenceId,
                rightOccurrenceId: edge.rightOccurrenceId,
              ),
            );
        }
      }
      edges.sort(
        (LayoutEdgeRoute first, LayoutEdgeRoute second) =>
            first.id.value.compareTo(second.id.value),
      );
    } else {
      nodes = List<NodePosition>.of(nodes)..sort(_compareNodes);
    }

    final OccurrenceRegistry registry = OccurrenceRegistry.fromNodes(nodes);
    final Map<String, double> unitCenters = <String, double>{};
    for (final _Unit unit in unitList) {
      double sum = 0;
      int count = 0;
      for (final _Occ occ in unit.occurrences) {
        final NodePosition? pos = occ.position;
        if (pos != null) {
          sum += pos.bounds.centerX;
          count++;
        }
      }
      unitCenters[unit.key] = count == 0 ? 0 : sum / count;
    }
    final List<LayoutUnit> publicUnits = <LayoutUnit>[
      for (final _Unit unit in unitList)
        LayoutUnit(
          key: unit.key,
          occurrenceIds: List<OccurrenceId>.unmodifiable(
            unit.occurrences.map((_Occ o) => o.occurrenceId),
          ),
          generation: unit.generation,
          isCouple: unit.isCouple,
        ),
    ];
    return TreeLayout._(
      tree: tree,
      metrics: metrics,
      direction: direction,
      nodes: nodes,
      edges: edges,
      registry: registry,
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      generationCount: maxGeneration + 1,
      units: publicUnits,
      stats: stats,
      unitCenterByKey: unitCenters,
      excludedPersonIds: excludedPersonIds,
      centerId: _proximityActive ? inputCenterId : null,
      centerOccurrenceId: _proximityActive ? _centerOcc?.occurrenceId : null,
      kinshipDistances: _kinshipDistances,
      unitDistances: _unitDistances,
      inputCenterId: inputCenterId,
      inputCenterOccurrenceId: inputCenterOccurrenceId,
    );
  }

  /// Computes the weighted cost of [orders] directly from the semantic X
  /// centres produced by `_assignX`, without building full edge routes.
  /// Crossing buckets, span, row-relative displacement and sibling splits use
  /// the same formula as [LayoutStats.weightedCost].
  ({
    int crossings,
    double weightedCost,
    int proximity,
    int splits,
    double spanSum,
    double displacementSum,
  })
  _computeRawCostFromCenters(List<List<_Unit>> orders) {
    final Map<OccurrenceId, double> centers = <OccurrenceId, double>{};
    final Map<int, double> rowMin = <int, double>{};
    for (final _Unit unit in unitList) {
      for (final _Occ occ in unit.occurrences) {
        final double x = unit.centerX + _occOffset(occ);
        centers[occ.occurrenceId] = x;
        final double? current = rowMin[unit.generation];
        if (current == null || x < current) {
          rowMin[unit.generation] = x;
        }
      }
    }
    final Set<_GeoKey> seen = <_GeoKey>{};
    final Map<int, List<({LayoutPoint start, LayoutPoint end})>> groups =
        <int, List<({LayoutPoint start, LayoutPoint end})>>{};
    double spanSum = 0;
    for (final ParentLink link in links) {
      final _ParentRef? ref = _refForLink(link);
      final _Occ? childHome = homeOccByPerson[link.childId];
      if (ref == null || childHome == null) {
        continue;
      }
      final int parentRow = ref.parentRow;
      final int childRow = childHome.unit.generation;
      final double sx = ref.isPair
          ? ref.unit!.centerX
          : ref.parentOcc!.unit.centerX + _occOffset(ref.parentOcc!);
      final double ex = centers[childHome.occurrenceId]!;
      spanSum += (ex - sx).abs();
      final double sy = ref.isPair ? 38.0 : 76.0;
      if (seen.add(_GeoKey(sx, sy, ex, 0, parentRow, childRow))) {
        final int key = parentRow * 1000003 + childRow;
        groups
            .putIfAbsent(key, () => <({LayoutPoint start, LayoutPoint end})>[])
            .add((start: LayoutPoint(sx, sy), end: LayoutPoint(ex, 0)));
      }
    }
    int crossings = 0;
    for (final List<({LayoutPoint start, LayoutPoint end})> group
        in groups.values) {
      crossings += countLayerCrossings(group);
    }
    double displacementSum = 0;
    final Map<OccurrenceId, double>? previousRelative = previousRelativeCenters;
    if (previousRelative != null) {
      for (final _Unit unit in unitList) {
        for (final _Occ occ in unit.occurrences) {
          final double? previous = previousRelative[occ.occurrenceId];
          if (previous == null) {
            continue;
          }
          final double relativeNew =
              centers[occ.occurrenceId]! - rowMin[unit.generation]!;
          displacementSum += (relativeNew - previous).abs();
        }
      }
    }
    final int siblingSplits = _siblingSplitsForOrders(orders);
    final int proximity = _proximityActive
        ? _proximityInversionsFromOrders(
            orders,
            centers: <String, double>{
              for (final _Unit unit in unitList) unit.key: unit.centerX,
            },
          )
        : 0;
    final double cost =
        1000 * crossings +
        spanSum / metrics.cardWidth +
        0.5 * displacementSum / metrics.cardWidth +
        500 * siblingSplits;
    return (
      crossings: crossings,
      weightedCost: cost,
      proximity: proximity,
      splits: siblingSplits,
      spanSum: spanSum,
      displacementSum: displacementSum,
    );
  }

  LayoutStats _computeStatsForGeometry(
    _Geometry geometry,
    List<List<_Unit>> orders,
  ) {
    final List<NodePosition> nodes = geometry.nodes;
    final List<LayoutEdgeRoute> edges = geometry.edges;
    final Map<String, double> unitCenters = geometry.centers;
    final Map<OccurrenceId, NodePosition> nodeByOccurrence =
        <OccurrenceId, NodePosition>{
          for (final NodePosition node in nodes) node.occurrenceId: node,
        };
    final List<ParentChildEdgeRoute> parentEdges = edges
        .whereType<ParentChildEdgeRoute>()
        .toList(growable: false);
    // Crossings on unique route geometries with the unified 1e-9 tolerance.
    final Set<_GeoKey> seen = <_GeoKey>{};
    final Map<int, List<({LayoutPoint start, LayoutPoint end})>> groups =
        <int, List<({LayoutPoint start, LayoutPoint end})>>{};
    double spanSum = 0;
    for (final ParentChildEdgeRoute route in parentEdges) {
      final NodePosition parent = nodeByOccurrence[route.parentOccurrenceId]!;
      final NodePosition child = nodeByOccurrence[route.childOccurrenceId]!;
      final double sx = route.start.x;
      final double sy = route.start.y;
      final double ex = route.end.x;
      final double ey = route.end.y;
      spanSum += (ex - sx).abs();
      if (seen.add(
        _GeoKey(sx, sy, ex, ey, parent.generation, child.generation),
      )) {
        final int key = parent.generation * 1000003 + child.generation;
        groups
            .putIfAbsent(key, () => <({LayoutPoint start, LayoutPoint end})>[])
            .add((start: route.start, end: route.end));
      }
    }
    int crossings = 0;
    for (final List<({LayoutPoint start, LayoutPoint end})> group
        in groups.values) {
      crossings += countLayerCrossings(group);
    }
    double displacementSum = 0;
    final Map<OccurrenceId, double>? previousRelative = previousRelativeCenters;
    if (previousRelative != null) {
      final Map<int, double> currentRowMin = <int, double>{};
      for (final NodePosition node in nodes) {
        final double center = node.bounds.centerX;
        final double? current = currentRowMin[node.generation];
        if (current == null || center < current) {
          currentRowMin[node.generation] = center;
        }
      }
      for (final NodePosition node in nodes) {
        final double? previousCenter = previousRelative[node.occurrenceId];
        if (previousCenter == null) {
          continue;
        }
        final double relativeNew =
            node.bounds.centerX - currentRowMin[node.generation]!;
        displacementSum += (relativeNew - previousCenter).abs();
      }
    }
    // Parent row invariant violations.
    int parentRowViolations = 0;
    for (final ParentLink link in links) {
      final List<_Occ> parentOccs =
          occsByPerson[link.parentId] ?? const <_Occ>[];
      final List<_Occ> childOccs = occsByPerson[link.childId] ?? const <_Occ>[];
      if (parentOccs.isEmpty || childOccs.isEmpty) {
        continue;
      }
      final int maxParent = parentOccs
          .map((_Occ o) => o.unit.generation)
          .reduce(math.max);
      final int minChild = childOccs
          .map((_Occ o) => o.unit.generation)
          .reduce(math.min);
      if (maxParent >= minChild) {
        parentRowViolations++;
      }
    }
    // Centering deviation per primary anchor group.
    final Map<String, _CenteringGroup> centering = <String, _CenteringGroup>{};
    for (final ParentLink link in links) {
      final _ParentRef? ref = _refForLink(link);
      final _Occ? childHome = homeOccByPerson[link.childId];
      if (ref == null || childHome == null) {
        continue;
      }
      final double anchorX = ref.isPair
          ? unitCenters[ref.unit!.key]!
          : unitCenters[ref.parentOcc!.unit.key]! + _occOffset(ref.parentOcc!);
      final double childCenterX =
          nodeByOccurrence[childHome.occurrenceId]!.bounds.centerX;
      centering
          .putIfAbsent(ref.key, () => _CenteringGroup(anchorX))
          .add(childCenterX);
    }
    double centeringMax = 0;
    double centeringMean = 0;
    if (centering.isNotEmpty) {
      double sum = 0;
      for (final _CenteringGroup group in centering.values) {
        final double deviation = (group.anchorX - group.mean).abs();
        centeringMax = math.max(centeringMax, deviation);
        sum += deviation;
      }
      centeringMean = sum / centering.length;
    }
    final int siblingSplits = _siblingSplitsForOrders(orders);
    final int hardConstraintViolations = _independentHardViolations(
      orders,
      nodeByOccurrence,
    );
    final double weightedCost =
        1000 * crossings +
        spanSum / metrics.cardWidth +
        0.5 * displacementSum / metrics.cardWidth +
        500 * siblingSplits;
    final int proximityInversions = _proximityInversionsFromOrders(
      orders,
      centers: unitCenters,
    );
    final ({int violations, double max, double mean}) ancestorAlignment =
        _ancestorAlignmentFromNodes(nodeByOccurrence);
    return LayoutStats(
      crossings: crossings,
      initialCrossings: 0,
      horizontalEdgeSpanSum: spanSum,
      displacementSum: displacementSum,
      centeringMax: centeringMax,
      centeringMean: centeringMean,
      siblingSplits: siblingSplits,
      parentRowViolations: parentRowViolations,
      hardConstraintViolations: hardConstraintViolations,
      weightedCost: weightedCost,
      initialWeightedCost: 0,
      generationCycleBreaks: generationCycleBreaks,
      proximityInversions: proximityInversions,
      initialProximityInversions: 0,
      ancestorAlignmentViolations: ancestorAlignment.violations,
      ancestorAlignmentMax: ancestorAlignment.max,
      ancestorAlignmentMean: ancestorAlignment.mean,
      ancestorOrderCycleBreaks: ancestorOrderCycleBreaks,
      siblingOrderCycleBreaks: siblingOrderCycleBreaks,
      visibleCrossings: geometry.visibleCrossings,
      initialVisibleCrossings: geometry.initialVisibleCrossings,
      laneSwapsAccepted: geometry.laneSwapsAccepted,
      laneSwapsRejected: geometry.laneSwapsRejected,
      laneSwapCycleSkips: geometry.laneSwapCycleSkips,
    );
  }

  ({int violations, double max, double mean}) _ancestorAlignmentFromUnitCenters(
    Map<String, double> unitCenters,
  ) {
    if (!_proximityActive || _ancestorEdges.isEmpty) {
      return (violations: 0, max: 0, mean: 0);
    }
    int violations = 0;
    double maxDeviation = 0;
    double sum = 0;
    int counted = 0;
    for (final _AncestorEdge edge in _ancestorEdges) {
      final double? childUnitCenter = unitCenters[edge.childOcc.unit.key];
      if (childUnitCenter == null) {
        continue;
      }
      final double childX = childUnitCenter + _occOffset(edge.childOcc);
      double anchorX;
      if (edge.isPair) {
        anchorX = unitCenters[edge.parentUnit.key] ?? childX;
      } else {
        final _Occ parentOcc = edge.parentOccs.single;
        final double? parentUnitCenter = unitCenters[parentOcc.unit.key];
        if (parentUnitCenter == null) {
          continue;
        }
        anchorX = parentUnitCenter + _occOffset(parentOcc);
      }
      final double deviation = (anchorX - childX).abs();
      final bool directRow =
          edge.parentUnit.generation == edge.childOcc.unit.generation - 1;
      if (!directRow || deviation > 1e-6) {
        violations++;
      }
      if (deviation > maxDeviation) {
        maxDeviation = deviation;
      }
      sum += deviation;
      counted++;
    }
    return (
      violations: violations,
      max: counted == 0 ? 0 : maxDeviation,
      mean: counted == 0 ? 0 : sum / counted,
    );
  }

  ({int violations, double max, double mean}) _ancestorAlignmentFromNodes(
    Map<OccurrenceId, NodePosition> nodeByOccurrence,
  ) {
    if (!_proximityActive || _ancestorEdges.isEmpty) {
      return (violations: 0, max: 0, mean: 0);
    }
    int violations = 0;
    double maxDeviation = 0;
    double sum = 0;
    int counted = 0;
    for (final _AncestorEdge edge in _ancestorEdges) {
      final NodePosition? child = nodeByOccurrence[edge.childOcc.occurrenceId];
      if (child == null) {
        continue;
      }
      double anchorX;
      if (edge.isPair) {
        double total = 0;
        int count = 0;
        for (final _Occ occ in edge.parentOccs) {
          final NodePosition? parent = nodeByOccurrence[occ.occurrenceId];
          if (parent == null) {
            continue;
          }
          total += parent.bounds.centerX;
          count++;
        }
        if (count == 0) {
          continue;
        }
        anchorX = total / count;
      } else {
        final NodePosition? parent =
            nodeByOccurrence[edge.parentOccs.single.occurrenceId];
        if (parent == null) {
          continue;
        }
        anchorX = parent.bounds.centerX;
      }
      final double deviation = (anchorX - child.bounds.centerX).abs();
      final bool directRow = edge.parentUnit.generation == child.generation - 1;
      if (!directRow || deviation > 1e-6) {
        violations++;
      }
      if (deviation > maxDeviation) {
        maxDeviation = deviation;
      }
      sum += deviation;
      counted++;
    }
    return (
      violations: violations,
      max: counted == 0 ? 0 : maxDeviation,
      mean: counted == 0 ? 0 : sum / counted,
    );
  }

  int _independentHardViolations(
    List<List<_Unit>> orders,
    Map<OccurrenceId, NodePosition> nodeByOccurrence,
  ) {
    int violations = 0;
    final Map<int, Map<String, Set<String>>> expectedOut =
        <int, Map<String, Set<String>>>{};
    for (final _Unit unit in unitList) {
      expectedOut.putIfAbsent(
        unit.generation,
        () => <String, Set<String>>{},
      )[unit.key] = <String>{};
    }
    // 1. Inside a couple unit: trailing (wife) is left of leading (husband).
    for (final _Unit unit in unitList) {
      if (!unit.isCouple || unit.occurrences.length < 2) {
        continue;
      }
      final NodePosition first =
          nodeByOccurrence[unit.occurrences[0].occurrenceId]!;
      final NodePosition second =
          nodeByOccurrence[unit.occurrences[1].occurrenceId]!;
      if (!(first.bounds.centerX < second.bounds.centerX - 1e-9)) {
        violations++;
      }
    }

    // 2. Definite sibling age constraints recomputed from the people data.
    final Map<String, List<PersonId>> siblingPeople =
        <String, List<PersonId>>{};
    for (final PersonId personId in personById.keys) {
      final String? groupKey = siblingGroupKeyByPerson[personId];
      final _Unit? homeUnit = homeUnitByPerson[personId];
      if (groupKey == null || homeUnit == null) {
        continue;
      }
      siblingPeople.putIfAbsent(groupKey, () => <PersonId>[]).add(personId);
    }
    final List<({int priority, _Unit from, _Unit to})> orderedCandidates =
        <({int priority, _Unit from, _Unit to})>[];
    final Map<int, Set<String>> ageGroupsByRow = <int, Set<String>>{};
    for (final MapEntry<String, List<PersonId>> groupEntry
        in siblingPeople.entries) {
      final List<PersonId> members = groupEntry.value;
      final List<PersonId> dated =
          members
              .where((PersonId id) => personById[id]?.birthDate != null)
              .toList()
            ..sort((PersonId a, PersonId b) => a.value.compareTo(b.value));
      for (int i = 0; i < dated.length; i++) {
        for (int j = i + 1; j < dated.length; j++) {
          final PersonId a = dated[i];
          final PersonId b = dated[j];
          final _Unit? unitA = homeUnitByPerson[a];
          final _Unit? unitB = homeUnitByPerson[b];
          if (unitA == null ||
              unitB == null ||
              unitA.key == unitB.key ||
              unitA.generation != unitB.generation) {
            continue;
          }
          final birthA = personById[a]!.birthDate!;
          final birthB = personById[b]!.birthDate!;
          final bool aOlder = birthA.isDefinitelyBefore(birthB);
          final bool bOlder = birthB.isDefinitelyBefore(birthA);
          if (aOlder == bOlder) {
            continue;
          }
          ageGroupsByRow
              .putIfAbsent(unitA.generation, () => <String>{})
              .add(groupEntry.key);
          orderedCandidates.add((
            priority: 10,
            from: aOlder ? unitB : unitA,
            to: aOlder ? unitA : unitB,
          ));
        }
      }
    }

    // 3a/3b. Side and spouse-sibling hard constraints accepted canonically by
    // priority, generation and unit keys.
    for (final PersonId childId in sortedParentsByChild.keys) {
      final ParentLink? fatherLink = _primarySideLink(
        childId,
        ParentRole.father,
      );
      final ParentLink? motherLink = _primarySideLink(
        childId,
        ParentRole.mother,
      );
      if (fatherLink == null || motherLink == null) {
        continue;
      }
      final _Unit? motherSideUnit = _parentAnchorUnitOfPerson(
        motherLink.parentId,
      );
      final _Unit? fatherSideUnit = _parentAnchorUnitOfPerson(
        fatherLink.parentId,
      );
      if (motherSideUnit == null ||
          fatherSideUnit == null ||
          motherSideUnit.key == fatherSideUnit.key ||
          motherSideUnit.generation != fatherSideUnit.generation) {
        continue;
      }
      orderedCandidates.add((
        priority: 20,
        from: motherSideUnit,
        to: fatherSideUnit,
      ));
    }
    bool hasOverlappingSiblingGroups(_Unit candidateUnit) {
      final Set<String> groups = <String>{};
      for (final PersonId personId in candidateUnit.personIds) {
        final String? group = siblingGroupKeyByPerson[personId];
        if (group != null) {
          groups.add(group);
        }
      }
      if (groups.length <= 1) {
        return false;
      }
      for (final String group in groups) {
        bool hasExternalUnit = false;
        for (final PersonId sibling
            in siblingPeople[group] ?? const <PersonId>[]) {
          final _Unit? siblingUnit = homeUnitByPerson[sibling];
          if (siblingUnit != null && siblingUnit.key != candidateUnit.key) {
            hasExternalUnit = true;
            break;
          }
        }
        if (!hasExternalUnit) {
          return false;
        }
      }
      return true;
    }

    for (final _Unit unit in unitList) {
      if (!unit.isCouple || unit.occurrences.length < 2) {
        continue;
      }
      final Person? trailing = personById[unit.trailingPerson];
      final Person? leading = personById[unit.leadingPerson];
      if (trailing == null || leading == null) {
        continue;
      }
      PersonId? wife;
      PersonId? husband;
      if (trailing.sex == PersonSex.female && leading.sex == PersonSex.male) {
        wife = unit.trailingPerson;
        husband = unit.leadingPerson;
      } else if (trailing.sex == PersonSex.male &&
          leading.sex == PersonSex.female) {
        wife = unit.leadingPerson;
        husband = unit.trailingPerson;
      }
      if (wife == null || husband == null) {
        continue;
      }
      final String? wifeGroup = siblingGroupKeyByPerson[wife];
      if (wifeGroup != null) {
        for (final PersonId sibling
            in siblingPeople[wifeGroup] ?? const <PersonId>[]) {
          final _Unit? siblingUnit = homeUnitByPerson[sibling];
          if (unit.personIds.contains(sibling) ||
              siblingUnit == null ||
              siblingUnit.key == unit.key ||
              siblingUnit.generation != unit.generation ||
              hasOverlappingSiblingGroups(siblingUnit)) {
            continue;
          }
          orderedCandidates.add((priority: 30, from: siblingUnit, to: unit));
        }
      }
      final String? husbandGroup = siblingGroupKeyByPerson[husband];
      if (husbandGroup != null) {
        for (final PersonId sibling
            in siblingPeople[husbandGroup] ?? const <PersonId>[]) {
          final _Unit? siblingUnit = homeUnitByPerson[sibling];
          if (unit.personIds.contains(sibling) ||
              siblingUnit == null ||
              siblingUnit.key == unit.key ||
              siblingUnit.generation != unit.generation ||
              hasOverlappingSiblingGroups(siblingUnit)) {
            continue;
          }
          orderedCandidates.add((priority: 30, from: unit, to: siblingUnit));
        }
      }
    }
    final List<_CandidateEdge> ancestorCandidates = <_CandidateEdge>[];
    _collectAncestorOrderCandidates(ancestorCandidates);
    for (final _CandidateEdge candidate in ancestorCandidates) {
      orderedCandidates.add((
        priority: candidate.priority,
        from: candidate.from,
        to: candidate.to,
      ));
    }
    orderedCandidates.sort((
      ({int priority, _Unit from, _Unit to}) first,
      ({int priority, _Unit from, _Unit to}) second,
    ) {
      int comparison = first.priority.compareTo(second.priority);
      if (comparison != 0) {
        return comparison;
      }
      comparison = first.from.generation.compareTo(second.from.generation);
      if (comparison != 0) {
        return comparison;
      }
      comparison = first.from.key.compareTo(second.from.key);
      if (comparison != 0) {
        return comparison;
      }
      return first.to.key.compareTo(second.to.key);
    });
    bool reaches(int row, String start, String target) {
      if (start == target) {
        return true;
      }
      final Map<String, Set<String>>? graph = expectedOut[row];
      if (graph == null) {
        return false;
      }
      final Set<String> seen = <String>{start};
      final List<String> queue = <String>[start];
      int head = 0;
      while (head < queue.length) {
        final String current = queue[head++];
        for (final String next in graph[current] ?? const <String>{}) {
          if (next == target) {
            return true;
          }
          if (seen.add(next)) {
            queue.add(next);
          }
        }
      }
      return false;
    }

    for (final ({int priority, _Unit from, _Unit to}) candidate
        in orderedCandidates) {
      final int row = candidate.from.generation;
      if (candidate.to.generation != row ||
          candidate.from.key == candidate.to.key) {
        continue;
      }
      final bool directAgeEdge =
          candidate.priority == 10 && (ageGroupsByRow[row]?.length ?? 0) <= 1;
      if (!directAgeEdge &&
          reaches(row, candidate.to.key, candidate.from.key)) {
        continue;
      }
      expectedOut[row]![candidate.from.key]!.add(candidate.to.key);
    }

    final List<Map<String, int>> indexByRow = <Map<String, int>>[
      for (final List<_Unit> row in orders)
        <String, int>{for (int i = 0; i < row.length; i++) row[i].key: i},
    ];
    for (final MapEntry<int, Map<String, Set<String>>> rowEntry
        in expectedOut.entries) {
      final int row = rowEntry.key;
      if (row < 0 || row >= indexByRow.length) {
        continue;
      }
      final Map<String, int> index = indexByRow[row];
      for (final MapEntry<String, Set<String>> from in rowEntry.value.entries) {
        for (final String to in from.value) {
          final int? fromIndex = index[from.key];
          final int? toIndex = index[to];
          if (fromIndex == null || toIndex == null || fromIndex >= toIndex) {
            violations++;
          }
        }
      }
    }
    return violations;
  }
}

class _CandidateEdge {
  const _CandidateEdge({
    required this.priority,
    required this.from,
    required this.to,
    this.isAncestor = false,
    this.isSiblingAge = false,
  });

  final int priority;
  final _Unit from;
  final _Unit to;
  final bool isAncestor;
  final bool isSiblingAge;
}

class _CoParentConnectorData {
  const _CoParentConnectorData({
    required this.id,
    required this.leftOccurrenceId,
    required this.rightOccurrenceId,
    required this.points,
    required this.anchor,
  });

  final LayoutEdgeId id;
  final OccurrenceId leftOccurrenceId;
  final OccurrenceId rightOccurrenceId;
  final List<LayoutPoint> points;
  final LayoutPoint anchor;
}

class _LaneDraftInfo {
  const _LaneDraftInfo({
    required this.startX,
    required this.endX,
    required this.startY,
    required this.slot,
  });

  final double startX;
  final double endX;
  final double startY;
  final int slot;
}

class _GapHSeg {
  const _GapHSeg(this.x1, this.x2, this.y);
  final double x1;
  final double x2;
  final double y;
}

class _GapVSeg {
  const _GapVSeg(this.x, this.y1, this.y2);
  final double x;
  final double y1;
  final double y2;
}

class _SweepEvent {
  const _SweepEvent(this.y, this.kind, this.index);
  final double y;
  final int kind;
  final int index;
}

/// Counts distinct visible crossings between actual horizontal and vertical
/// route segments in one row gap (decision 0048).
///
/// Collinear overlapping segments are merged per coordinate first, then
/// proper interior intersections with tolerance 1e-9 are counted by a sweep
/// over Y with Fenwick trees over compressed X endpoints.
int _countGapCrossingsMerged(
  List<_GapHSeg> rawHorizontal,
  List<_GapVSeg> rawVertical,
) {
  if (rawHorizontal.isEmpty || rawVertical.isEmpty) {
    return 0;
  }
  const double eps = 1e-9;
  final List<_GapHSeg> horizontal = <_GapHSeg>[];
  final List<_GapHSeg> sortedH = List<_GapHSeg>.of(rawHorizontal)
    ..sort((_GapHSeg a, _GapHSeg b) {
      int comparison = a.y.compareTo(b.y);
      if (comparison != 0) {
        return comparison;
      }
      comparison = a.x1.compareTo(b.x1);
      if (comparison != 0) {
        return comparison;
      }
      return a.x2.compareTo(b.x2);
    });
  for (final _GapHSeg segment in sortedH) {
    if (segment.x2 - segment.x1 <= eps) {
      continue;
    }
    if (horizontal.isNotEmpty &&
        (segment.y - horizontal.last.y).abs() <= eps &&
        segment.x1 <= horizontal.last.x2 + eps) {
      final _GapHSeg last = horizontal.removeLast();
      horizontal.add(_GapHSeg(last.x1, math.max(last.x2, segment.x2), last.y));
    } else {
      horizontal.add(segment);
    }
  }

  final List<_GapVSeg> vertical = <_GapVSeg>[];
  final List<_GapVSeg> sortedV = List<_GapVSeg>.of(rawVertical)
    ..sort((_GapVSeg a, _GapVSeg b) {
      int comparison = a.x.compareTo(b.x);
      if (comparison != 0) {
        return comparison;
      }
      comparison = a.y1.compareTo(b.y1);
      if (comparison != 0) {
        return comparison;
      }
      return a.y2.compareTo(b.y2);
    });
  for (final _GapVSeg segment in sortedV) {
    if (segment.y2 - segment.y1 <= eps) {
      continue;
    }
    if (vertical.isNotEmpty &&
        (segment.x - vertical.last.x).abs() <= eps &&
        segment.y1 <= vertical.last.y2 + eps) {
      final _GapVSeg last = vertical.removeLast();
      vertical.add(_GapVSeg(last.x, last.y1, math.max(last.y2, segment.y2)));
    } else {
      vertical.add(segment);
    }
  }
  if (horizontal.isEmpty || vertical.isEmpty) {
    return 0;
  }

  final List<double> coordinates = <double>[];
  for (final _GapHSeg segment in horizontal) {
    coordinates
      ..add(segment.x1)
      ..add(segment.x2);
  }
  coordinates.sort();
  final List<double> xs = <double>[];
  for (final double value in coordinates) {
    if (xs.isEmpty || value != xs.last) {
      xs.add(value);
    }
  }
  int lowerBound(double target) {
    int low = 0;
    int high = xs.length;
    while (low < high) {
      final int mid = (low + high) >> 1;
      if (xs[mid] < target) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int upperBound(double target) {
    int low = 0;
    int high = xs.length;
    while (low < high) {
      final int mid = (low + high) >> 1;
      if (xs[mid] <= target) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  final List<int> bitStart = List<int>.filled(xs.length + 1, 0);
  final List<int> bitEnd = List<int>.filled(xs.length + 1, 0);
  void bitAdd(List<int> bit, int index) {
    int i = index + 1;
    while (i < bit.length) {
      bit[i]++;
      i += i & -i;
    }
  }

  int bitPrefix(List<int> bit, int count) {
    int sum = 0;
    int i = count;
    while (i > 0) {
      sum += bit[i];
      i -= i & -i;
    }
    return sum;
  }

  int activeContainingX(double x) {
    final int startsBefore = bitPrefix(bitStart, lowerBound(x - eps));
    final int endsBeforeOrAt = bitPrefix(bitEnd, upperBound(x + eps));
    return startsBefore - endsBeforeOrAt;
  }

  final List<_SweepEvent> events = <_SweepEvent>[];
  final List<int> startIndexByHorizontal = <int>[
    for (final _GapHSeg segment in horizontal) lowerBound(segment.x1),
  ];
  final List<int> endIndexByHorizontal = <int>[
    for (final _GapHSeg segment in horizontal) lowerBound(segment.x2),
  ];
  for (int i = 0; i < horizontal.length; i++) {
    events.add(_SweepEvent(horizontal[i].y, 1, i));
  }
  for (int i = 0; i < vertical.length; i++) {
    events
      ..add(_SweepEvent(vertical[i].y2, 0, i))
      ..add(_SweepEvent(vertical[i].y1, 2, i));
  }
  events.sort((_SweepEvent a, _SweepEvent b) {
    final int comparison = a.y.compareTo(b.y);
    if (comparison != 0) {
      return comparison;
    }
    return a.kind.compareTo(b.kind);
  });
  final List<int> startPrefix = List<int>.filled(vertical.length, 0);
  int total = 0;
  int index = 0;
  while (index < events.length) {
    final double groupY = events[index].y;
    int end = index + 1;
    while (end < events.length && events[end].y <= groupY + eps) {
      end++;
    }
    for (int i = index; i < end; i++) {
      final _SweepEvent event = events[i];
      if (event.kind == 0) {
        total +=
            activeContainingX(vertical[event.index].x) -
            startPrefix[event.index];
      }
    }
    for (int i = index; i < end; i++) {
      final _SweepEvent event = events[i];
      if (event.kind == 1) {
        bitAdd(bitStart, startIndexByHorizontal[event.index]);
        bitAdd(bitEnd, endIndexByHorizontal[event.index]);
      }
    }
    for (int i = index; i < end; i++) {
      final _SweepEvent event = events[i];
      if (event.kind == 2) {
        startPrefix[event.index] = activeContainingX(vertical[event.index].x);
      }
    }
    index = end;
  }
  return total;
}

class _LaneGroup {
  _LaneGroup({required this.key});

  final String key;
  double minX = double.infinity;
  double maxX = -double.infinity;
  bool hasHorizontal = false;
  int laneIndex = 0;
}

class _RouteDraft {
  _RouteDraft({
    required this.link,
    required this.ref,
    required this.parentOcc,
    required this.childHome,
    required this.parentRow,
    required this.childRow,
    required this.startX,
    required this.endX,
    required this.groupKey,
  });

  final ParentLink link;
  final _ParentRef ref;
  final _Occ parentOcc;
  final _Occ childHome;
  final int parentRow;
  final int childRow;
  final double startX;
  final double endX;
  final String groupKey;
}

class _Geometry {
  const _Geometry({
    required this.nodes,
    required this.edges,
    required this.rowTops,
    required this.centers,
    this.visibleCrossings = 0,
    this.initialVisibleCrossings = 0,
    this.laneSwapsAccepted = 0,
    this.laneSwapsRejected = 0,
    this.laneSwapCycleSkips = 0,
  });

  final List<NodePosition> nodes;
  final List<LayoutEdgeRoute> edges;
  final List<double> rowTops;
  final Map<String, double> centers;
  final int visibleCrossings;
  final int initialVisibleCrossings;
  final int laneSwapsAccepted;
  final int laneSwapsRejected;
  final int laneSwapCycleSkips;
}

class _ChildContribution {
  const _ChildContribution({
    required this.childUnitKey,
    required this.childOffset,
    required this.anchorOffset,
    this.weight = 1.0,
  });

  final String childUnitKey;
  final double childOffset;
  final double anchorOffset;
  final double weight;
}

class _CenteringGroup {
  _CenteringGroup(this.anchorX);

  final double anchorX;
  double _sum = 0;
  int _count = 0;

  void add(double value) {
    _sum += value;
    _count++;
  }

  double get mean => _count == 0 ? 0 : _sum / _count;
}

class _GeoKey {
  const _GeoKey(this.sx, this.sy, this.ex, this.ey, this.pg, this.cg);
  final double sx;
  final double sy;
  final double ex;
  final double ey;
  final int pg;
  final int cg;

  @override
  bool operator ==(Object other) =>
      other is _GeoKey &&
      other.sx == sx &&
      other.sy == sy &&
      other.ex == ex &&
      other.ey == ey &&
      other.pg == pg &&
      other.cg == cg;

  @override
  int get hashCode => Object.hash(sx, sy, ex, ey, pg, cg);
}

/// Combines PAVA targets with the optional previous centre.
///
/// Each target has weight 1 and the previous centre has weight 0.5 on the
/// total sum (0043), so the previous value is never a simple 50/50 average
/// against an arbitrary number of parent/child targets.
double mergePavaTargets(Iterable<double> targets, double? previousCenter) {
  double sum = 0;
  int count = 0;
  for (final double target in targets) {
    sum += target;
    count++;
  }
  return mergePavaTargetSum(sum, count, previousCenter);
}

/// Same weighted target merge as [mergePavaTargets] from an accumulated sum
/// and count, avoiding per-unit list allocations in the PAVA iterations.
double mergePavaTargetSum(double sum, int count, double? previousCenter) {
  if (count <= 0) {
    throw ArgumentError.value(
      count,
      'count',
      'at least one target is required',
    );
  }
  double weight = count.toDouble();
  double total = sum;
  if (previousCenter != null) {
    total += 0.5 * previousCenter;
    weight += 0.5;
  }
  return total / weight;
}

/// Counts crossing pairs of layer edges with the unified 0042/0043 tolerance.
///
/// Pairs within each supplied group are crossing when they do not share a
/// start or end point (within 1e-9 in both axes) and
/// `(a.start.x - b.start.x) * (a.end.x - b.end.x) < -1e-9`.
int countLayerCrossings(
  Iterable<({LayoutPoint start, LayoutPoint end})> edges,
) {
  const double epsilon = 1e-9;
  final List<({LayoutPoint start, LayoutPoint end})> list = edges.toList(
    growable: false,
  );
  if (list.length < 2) {
    return 0;
  }
  if (list.length <= 64) {
    int count = 0;
    for (int i = 0; i < list.length; i++) {
      final ({LayoutPoint start, LayoutPoint end}) first = list[i];
      for (int j = i + 1; j < list.length; j++) {
        final ({LayoutPoint start, LayoutPoint end}) second = list[j];
        final double dsx = first.start.x - second.start.x;
        final double dsy = first.start.y - second.start.y;
        if (dsx.abs() < epsilon && dsy.abs() < epsilon) {
          continue;
        }
        final double dex = first.end.x - second.end.x;
        final double dey = first.end.y - second.end.y;
        if (dex.abs() < epsilon && dey.abs() < epsilon) {
          continue;
        }
        if (dsx * dex < -epsilon) {
          count++;
        }
      }
    }
    return count;
  }
  // Large groups use the exact O(E log E) inversion count; coordinates in real
  // layouts are separated far above the tolerance except exact ties.
  return _countProvEdgeCrossings(<_ProvEdge>[
    for (final ({LayoutPoint start, LayoutPoint end}) edge in list)
      _ProvEdge(edge.start.x, edge.end.x),
  ]);
}

int _countProvEdgeCrossings(List<_ProvEdge> group) {
  if (group.length < 2) {
    return 0;
  }
  final List<_ProvEdge> sorted = List<_ProvEdge>.of(group)
    ..sort((_ProvEdge a, _ProvEdge b) {
      final int cmp = a.sx.compareTo(b.sx);
      if (cmp != 0) {
        return cmp;
      }
      return a.ex.compareTo(b.ex);
    });
  final List<double> xs = <double>{
    for (final _ProvEdge edge in sorted) edge.ex,
  }.toList()..sort();
  final Map<double, int> indexByX = <double, int>{
    for (int i = 0; i < xs.length; i++) xs[i]: i + 1,
  };
  final List<int> bit = List<int>.filled(xs.length + 2, 0);
  void add(int index) {
    while (index < bit.length) {
      bit[index] += 1;
      index += index & -index;
    }
  }

  int prefix(int index) {
    int sum = 0;
    while (index > 0) {
      sum += bit[index];
      index -= index & -index;
    }
    return sum;
  }

  int total = 0;
  int inserted = 0;
  int i = 0;
  while (i < sorted.length) {
    int j = i;
    while (j < sorted.length && sorted[j].sx == sorted[i].sx) {
      j++;
    }
    for (int k = i; k < j; k++) {
      final int index = indexByX[sorted[k].ex]!;
      total += inserted - prefix(index);
    }
    for (int k = i; k < j; k++) {
      add(indexByX[sorted[k].ex]!);
      inserted++;
    }
    i = j;
  }
  return total;
}

int _parentSelectionPriority(ParentLink link) =>
    link.type == ParentLinkType.biological
    ? (link.status == ParentLinkStatus.confirmed ? 0 : 1)
    : (link.status == ParentLinkStatus.confirmed ? 2 : 3);

int _compareParentSelectionLinks(ParentLink first, ParentLink second) {
  int comparison = _parentSelectionPriority(first)
      .compareTo(_parentSelectionPriority(second));
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.type.index.compareTo(second.type.index);
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.status.index.compareTo(second.status.index);
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.role.index.compareTo(second.role.index);
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.parentId.value.compareTo(second.parentId.value);
  if (comparison != 0) {
    return comparison;
  }
  return first.childId.value.compareTo(second.childId.value);
}

int _compareParentLinks(ParentLink first, ParentLink second) {
  int comparison = first.childId.value.compareTo(second.childId.value);
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.parentId.value.compareTo(second.parentId.value);
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.role.index.compareTo(second.role.index);
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.type.index.compareTo(second.type.index);
  if (comparison != 0) {
    return comparison;
  }
  return first.status.index.compareTo(second.status.index);
}

int _compareNodes(NodePosition first, NodePosition second) {
  int comparison = first.generation.compareTo(second.generation);
  if (comparison != 0) {
    return comparison;
  }
  comparison = first.bounds.left.compareTo(second.bounds.left);
  if (comparison != 0) {
    return comparison;
  }
  return first.occurrenceId.value.compareTo(second.occurrenceId.value);
}

int? _claimGenerationDelta(ClaimRelation relation) {
  return switch (relation) {
    ClaimRelation.fullBrother ||
    ClaimRelation.fullSister ||
    ClaimRelation.fullSiblingUnspecified ||
    ClaimRelation.paternalBrother ||
    ClaimRelation.paternalSister ||
    ClaimRelation.paternalSiblingUnspecified ||
    ClaimRelation.maternalBrother ||
    ClaimRelation.maternalSister ||
    ClaimRelation.maternalSiblingUnspecified ||
    ClaimRelation.brotherUnspecified ||
    ClaimRelation.sisterUnspecified ||
    ClaimRelation.siblingUnspecified => 0,
    ClaimRelation.paternalUncle ||
    ClaimRelation.paternalAunt ||
    ClaimRelation.fatherSiblingUnspecified ||
    ClaimRelation.maternalUncle ||
    ClaimRelation.maternalAunt ||
    ClaimRelation.motherSiblingUnspecified => -1,
  };
}

(PersonId, PersonId) _orderedPair(PersonId first, PersonId second) =>
    first.value.compareTo(second.value) <= 0
    ? (first, second)
    : (second, first);

List<PersonId> _orderedPairIds(PersonId first, PersonId second) {
  final (PersonId a, PersonId b) = _orderedPair(first, second);
  return <PersonId>[a, b];
}

(PersonId trailing, PersonId leading) _pairOrder(Person first, Person second) {
  final bool firstFemale = first.sex == PersonSex.female;
  final bool secondFemale = second.sex == PersonSex.female;
  final bool firstMale = first.sex == PersonSex.male;
  final bool secondMale = second.sex == PersonSex.male;
  if (firstMale && secondFemale) {
    return (second.id, first.id);
  }
  if (secondMale && firstFemale) {
    return (first.id, second.id);
  }
  final (PersonId a, PersonId b) = _orderedPair(first.id, second.id);
  return (a, b);
}

String _encodeId(String value) => '${value.length}:$value';

String _pairKey(PersonId first, PersonId second) {
  final (PersonId a, PersonId b) = _orderedPair(first, second);
  return 'P${_encodeId(a.value)}${_encodeId(b.value)}';
}

String _singleKey(PersonId personId) => 'S${_encodeId(personId.value)}';
