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
  }) : nodes = List<NodePosition>.unmodifiable(nodes),
       edges = List<LayoutEdgeRoute>.unmodifiable(edges),
       _excludedPersonIds = Set<PersonId>.unmodifiable(excludedPersonIds),
       // ignore: prefer_initializing_formals
       _unitCenterByKey = unitCenterByKey;

  /// Computes the vertical layout of [tree].
  ///
  /// [direction] overrides `metrics.direction` when supplied. [previous] is a
  /// soft objective only and is ignored when the tree identity, metrics or
  /// direction do not match. [excludedPersonIds] removes people (and their
  /// links/unions/claims) from the drawing, used by collapse reflow.
  factory TreeLayout.compute(
    FamilyTree tree, {
    TreeLayoutMetrics metrics = const TreeLayoutMetrics(),
    LayoutDirection? direction,
    TreeLayout? previous,
    Set<PersonId> excludedPersonIds = const <PersonId>{},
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
        previous._excludedPersonIds.containsAll(excludedPersonIds)) {
      return previous;
    }
    return _LayoutSolver(
      tree: tree,
      metrics: resolvedMetrics,
      direction: resolvedDirection,
      previous: previous,
      excludedPersonIds: excludedPersonIds,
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

  final Map<String, double> _unitCenterByKey;
  final Set<PersonId> _excludedPersonIds;

  FamilyTreeId get treeId => tree.id;

  int occurrenceCountOf(PersonId personId) =>
      registry.occurrenceCountOf(personId);

  Iterable<ParentChildEdgeRoute> get parentChildEdges =>
      edges.whereType<ParentChildEdgeRoute>();

  Iterable<UnionEdgeRoute> get unionEdges => edges.whereType<UnionEdgeRoute>();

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
  });

  final double total;
  final int crossings;
  final double spanSum;
  final double displacementSum;
  final int splits;
}

class _LayoutSolver {
  _LayoutSolver({
    required this.tree,
    required this.metrics,
    required this.direction,
    required this.previous,
    required this.excludedPersonIds,
  });

  final FamilyTree tree;
  final TreeLayoutMetrics metrics;
  final LayoutDirection direction;
  final TreeLayout? previous;
  final Set<PersonId> excludedPersonIds;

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
  late List<_Connection> connections;

  Map<String, double>? previousUnitCenters;
  Map<OccurrenceId, double>? previousOccCenters;
  final Map<int, double> _previousRowMinCenter = <int, double>{};
  int initialCrossings = 0;
  int hardViolations = 0;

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
      );
    }

    _solveGenerations();
    _createUnitsAndOccurrences();
    _buildParentRefs();
    _buildConnections();
    _loadPrevious();
    final Map<int, List<(String, String)>> hardEdgesByRow =
        <int, List<(String, String)>>{};
    _collectHardEdges(hardEdgesByRow);
    final List<List<_Unit>> finalOrders = _optimizeOrders();
    _finalOrdersForStats = finalOrders;

    _assignX(finalOrders);
    final _Geometry geometry = _buildGeometry(finalOrders);
    return _finalize(geometry);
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
    final List<PersonId> sortedChildren = parentsByChild.keys.toList()
      ..sort(
        (PersonId first, PersonId second) =>
            first.value.compareTo(second.value),
      );
    int parentPriority(PersonId childId, PersonId parentId) {
      int best = 99;
      for (final ParentLink link
          in linksByChild[childId] ?? const <ParentLink>[]) {
        if (link.parentId != parentId) {
          continue;
        }
        final int priority = link.type == ParentLinkType.biological
            ? (link.status == ParentLinkStatus.confirmed ? 0 : 1)
            : (link.status == ParentLinkStatus.confirmed ? 2 : 3);
        if (priority < best) {
          best = priority;
        }
      }
      return best;
    }

    for (final PersonId childId in sortedChildren) {
      final List<PersonId> parents =
          (parentsByChild[childId] ?? const <PersonId>{}).toList()
            ..sort((PersonId first, PersonId second) {
              final int priorityComparison = parentPriority(
                childId,
                first,
              ).compareTo(parentPriority(childId, second));
              if (priorityComparison != 0) {
                return priorityComparison;
              }
              return first.value.compareTo(second.value);
            });
      sortedParentsByChild[childId] = parents;
      if (parents.length >= 2) {
        addPair(parents[0], parents[1]);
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
  }

  void _solveGenerations() {
    // Weak components over parent links and partner pairs.
    final Map<PersonId, List<PersonId>> componentAdjacency =
        <PersonId, List<PersonId>>{
          for (final PersonId id in personById.keys) id: <PersonId>[],
        };
    for (final ParentLink link in links) {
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
      final List<PersonId> members = components[comp];
      for (final _Unit unit in units) {
        unit.generation = 0;
      }
      final int maxIterations = units.length + members.length + 8;
      bool converged = false;
      for (int iteration = 0; iteration < maxIterations; iteration++) {
        final Map<PersonId, int> maxGenByPerson = <PersonId, int>{
          for (final PersonId personId in members) personId: 0,
        };
        for (final _Unit unit in units) {
          for (final PersonId personId in unit.personIds) {
            if (unit.generation > maxGenByPerson[personId]!) {
              maxGenByPerson[personId] = unit.generation;
            }
          }
        }
        bool changed = false;
        for (final _Unit unit in units) {
          for (final PersonId personId in unit.personIds) {
            for (final ParentLink link
                in linksByChild[personId] ?? const <ParentLink>[]) {
              final int required = maxGenByPerson[link.parentId]! + 1;
              if (unit.generation < required) {
                unit.generation = required;
                changed = true;
              }
            }
          }
        }
        if (!changed) {
          converged = true;
          break;
        }
      }
      if (!converged) {
        throw StateError(
          'Fallback generation solve did not converge for component $comp',
        );
      }
      final int minimum = units
          .map((_Unit unit) => unit.generation)
          .reduce(math.min);
      for (final _Unit unit in units) {
        unit.generation -= minimum;
      }
    }

    // Apply relation claims as rigid shifts of whole weak components.
    _applyClaimShifts(components, componentOf, unitsByComponent);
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
        if (current == null ||
            unit.generation < current.generation ||
            (unit.generation == current.generation &&
                unit.key.compareTo(current.key) < 0)) {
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
        if (current == null ||
            unit.generation < current.generation ||
            (unit.generation == current.generation &&
                unit.key.compareTo(current.key) < 0)) {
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
      final Map<ParentLink, _ParentRef> perLink = <ParentLink, _ParentRef>{};
      final List<_ParentRef> primaryUnique = <_ParentRef>[];
      final List<ParentLink> childLinks =
          linksByChild[childId] ?? const <ParentLink>[];
      // Primary anchor ref: pair for two parents, single home occurrence for one.
      _ParentRef? primaryPair;
      if (parents.length >= 2) {
        final _Unit? pairUnit = pairUnitByKey[_pairKey(parents[0], parents[1])];
        if (pairUnit != null) {
          primaryPair = _ParentRef.pair(pairUnit);
        }
      }
      final Set<PersonId> primaryParents = <PersonId>{
        if (parents.length >= 2) ...<PersonId>[
          parents[0],
          parents[1],
        ] else if (parents.isNotEmpty)
          parents.first,
      };
      for (final ParentLink link in childLinks) {
        _ParentRef? ref;
        if (primaryPair != null && primaryParents.contains(link.parentId)) {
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
      } else if (primaryParents.isNotEmpty) {
        final _Occ? parentHome = homeOccByPerson[primaryParents.first];
        if (parentHome != null) {
          primaryUnique.add(_singleRef(parentHome));
        }
      }
      primaryRefsByPerson[childId] = primaryUnique;
      if (primaryUnique.isNotEmpty) {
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

  bool _previousCompatible() {
    final TreeLayout? prev = previous;
    if (prev == null) {
      return false;
    }
    if (prev.tree.id != tree.id || prev.direction != direction) {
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
    if (!_previousCompatible()) {
      previousUnitCenters = null;
      previousOccCenters = null;
      return;
    }
    final TreeLayout prev = previous!;
    previousUnitCenters = Map<String, double>.of(prev._unitCenterByKey);
    previousOccCenters = <OccurrenceId, double>{
      for (final NodePosition node in prev.nodes)
        node.occurrenceId: node.bounds.centerX,
    };
    for (final NodePosition node in prev.nodes) {
      final double center = node.bounds.centerX;
      final double? current = _previousRowMinCenter[node.generation];
      if (current == null || center < current) {
        _previousRowMinCenter[node.generation] = center;
      }
    }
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

  List<List<_Unit>> _initialOrders({bool reverse = false}) {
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
            ranks.add(rank);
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
        final double value = priority[unit.key] ?? 0.5;
        return reverse ? 1.0 - value : value;
      }

      final List<_Unit> ordered = _constrainedSort(
        row,
        rowUnits,
        priorityOf,
        blockKeyOf: (_Unit unit) => _siblingBlockKey[unit.key] ?? '',
        reverseTie: reverse,
      );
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
      for (final _ParentRef ref
          in primaryRefsByPerson[personId] ?? const <_ParentRef>[]) {
        if (seen.add(ref.key)) {
          refs.add(ref);
        }
      }
    }
    return refs;
  }

  void _collectHardEdges(Map<int, List<(String, String)>> edgesByRow) {
    final List<_CandidateEdge> candidates = <_CandidateEdge>[];

    // Sibling groups by row (home units of children sharing primary anchor).
    final Map<int, Map<String, List<_Unit>>> siblingUnitsByRow =
        <int, Map<String, List<_Unit>>>{};
    final Map<String, List<PersonId>> siblingPeople =
        <String, List<PersonId>>{};
    for (final PersonId personId in personById.keys) {
      final String? groupKey = siblingGroupKeyByPerson[personId];
      final _Unit? homeUnit = homeUnitByPerson[personId];
      if (groupKey == null || homeUnit == null) {
        continue;
      }
      siblingPeople.putIfAbsent(groupKey, () => <PersonId>[]).add(personId);
      final Map<String, List<_Unit>> rowGroups = siblingUnitsByRow.putIfAbsent(
        homeUnit.generation,
        () => <String, List<_Unit>>{},
      );
      final List<_Unit> units = rowGroups.putIfAbsent(
        groupKey,
        () => <_Unit>[],
      );
      if (!units.contains(homeUnit)) {
        units.add(homeUnit);
      }
    }

    // P2: definite sibling age (older leads later in trailing->leading order).
    for (final MapEntry<String, List<PersonId>> entry
        in siblingPeople.entries) {
      final List<PersonId> members = entry.value
        ..sort((PersonId a, PersonId b) => a.value.compareTo(b.value));
      for (int i = 0; i < members.length; i++) {
        for (int j = i + 1; j < members.length; j++) {
          final PersonId a = members[i];
          final PersonId b = members[j];
          final _Unit? unitA = homeUnitByPerson[a];
          final _Unit? unitB = homeUnitByPerson[b];
          if (unitA == null || unitB == null || identical(unitA, unitB)) {
            continue;
          }
          if (unitA.generation != unitB.generation) {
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
          final _Unit youngerUnit = aOlder ? unitB : unitA;
          final _Unit olderUnit = aOlder ? unitA : unitB;
          candidates.add(
            _CandidateEdge(priority: 1, from: youngerUnit, to: olderUnit),
          );
        }
      }
    }

    // P3a: paternal parent-anchor units lead maternal ones.
    for (final PersonId childId in sortedParentsByChild.keys) {
      final List<ParentLink> childLinks =
          linksByChild[childId] ?? const <ParentLink>[];
      ParentLink? fatherLink;
      ParentLink? motherLink;
      for (final ParentLink link in childLinks) {
        if (link.role == ParentRole.father && fatherLink == null) {
          fatherLink = link;
        } else if (link.role == ParentRole.mother && motherLink == null) {
          motherLink = link;
        }
      }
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
          identical(motherSideUnit, fatherSideUnit) ||
          motherSideUnit.generation != fatherSideUnit.generation) {
        continue;
      }
      candidates.add(
        _CandidateEdge(priority: 2, from: motherSideUnit, to: fatherSideUnit),
      );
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

    final Map<int, Set<_PairKey>> accepted = <int, Set<_PairKey>>{};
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

    for (final _CandidateEdge candidate in candidates) {
      final int row = candidate.from.generation;
      if (candidate.to.generation != row ||
          candidate.from.key == candidate.to.key) {
        continue;
      }
      if (reaches(out[row]!, candidate.to.key, candidate.from.key)) {
        continue;
      }
      accepted.putIfAbsent(row, () => <_PairKey>{});
      out[row]![candidate.from.key]!.add(candidate.to.key);
      incoming[row]![candidate.to.key]!.add(candidate.from.key);
    }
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

  void _packProvisional(List<List<_Unit>> orders) {
    for (final List<_Unit> row in orders) {
      double left = 0;
      for (final _Unit unit in row) {
        unit.provisionalCenterX = left + unit.width / 2;
        left += unit.width + metrics.unitGap;
      }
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
      total += _inversionCrossings(group);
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

  int _inversionCrossings(List<_ProvEdge> group) {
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
      // Query against earlier groups only (different start X).
      for (int k = i; k < j; k++) {
        final int index = indexByX[sorted[k].ex]!;
        // Strictly greater than current end X.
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

  int _siblingSplitsForOrders(List<List<_Unit>> orders) {
    int splits = 0;
    for (int row = 0; row < orders.length; row++) {
      final List<_Unit> ordered = orders[row];
      if (ordered.length < 2) {
        continue;
      }
      final Map<String, int> indexByKey = <String, int>{
        for (int i = 0; i < ordered.length; i++) ordered[i].key: i,
      };
      final Map<String, List<String>> groups =
          _siblingOrderKeysByRow[row] ?? {};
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
    }
    return splits;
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
    final Map<OccurrenceId, double>? previousCenters = previousOccCenters;
    if (previousCenters != null) {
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
          final double? previousCenter = previousCenters[occ.occurrenceId];
          if (previousCenter == null) {
            continue;
          }
          final int row = unit.generation;
          final double relativeNew = _occCenterX(occ) - currentRowMin[row]!;
          final double relativePrevious =
              previousCenter - (_previousRowMinCenter[row] ?? previousCenter);
          displacementSum += (relativeNew - relativePrevious).abs();
        }
      }
    }
    final int splits = _siblingSplitsForOrders(orders);
    final double cost =
        1000 * crossings +
        spanSum / metrics.cardWidth +
        4.0 * displacementSum / metrics.cardWidth +
        100000 * splits;
    return _Cost(
      total: cost,
      crossings: crossings,
      spanSum: spanSum,
      displacementSum: displacementSum,
      splits: splits,
    );
  }

  final Map<String, Set<String>> _childUnitsByAnchor = <String, Set<String>>{};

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

    final List<List<_Unit>> seedA = _reorderSiblingBlocks(_initialOrders());
    final _Cost initialCost = _evaluateOrders(seedA);
    initialCrossings = initialCost.crossings;
    final (List<List<_Unit>> bestOrders, _Cost bestCost) = _optimizeFrom(
      seedA,
      initialCost,
    );
    List<List<_Unit>> result = bestOrders;
    _Cost resultCost = bestCost;
    // A deterministic reversed-barycenter seed escapes local optima on small
    // and medium trees; huge trees keep the single pass for bounded runtime.
    if (unitList.length <= 500 && unitList.length > 2) {
      final List<List<_Unit>> seedB = _reorderSiblingBlocks(
        _initialOrders(reverse: true),
      );
      final _Cost seedBCost = _evaluateOrders(seedB);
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
    return result;
  }

  List<List<_Unit>> _reorderSiblingBlocks(List<List<_Unit>> orders) {
    final List<List<_Unit>> result = <List<_Unit>>[
      for (final List<_Unit> row in orders) List<_Unit>.of(row),
    ];
    for (int row = 0; row < result.length; row++) {
      final List<_Unit> rowUnits = result[row];
      if (rowUnits.length < 2) {
        continue;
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
        continue;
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
        continue;
      }
      // Topologically order whole sibling blocks by first appearance.
      final List<String> orderedBlocks = <String>[];
      final Set<String> placed = <String>{};
      while (placed.length < blocks.length) {
        String? best;
        for (final String key in blocks.keys) {
          if (placed.contains(key)) {
            continue;
          }
          final bool ready = blockIncoming[key]!.every(placed.contains);
          if (!ready) {
            continue;
          }
          if (best == null ||
              firstIndex[key]! < firstIndex[best]! ||
              (firstIndex[key] == firstIndex[best] &&
                  key.compareTo(best) < 0)) {
            best = key;
          }
        }
        if (best == null) {
          valid = false;
          break;
        }
        placed.add(best);
        orderedBlocks.add(best);
      }
      if (!valid) {
        continue;
      }
      final List<_Unit> candidate = <_Unit>[
        for (final String blockKey in orderedBlocks) ...blocks[blockKey]!,
      ];
      result[row] = candidate;
    }
    return result;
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
                values.add(rank);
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

        final List<_Unit> candidate = _constrainedSort(
          row,
          List<_Unit>.of(currentRow),
          sweepPriority,
          blockKeyOf: (_Unit unit) => _siblingBlockKey[unit.key] ?? '',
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
        final _Cost candidateCost = _evaluateOrders(current);
        bool accept = candidateCost.total < currentCost.total - 1e-9;
        if (!accept &&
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
        }
      }
    }
    return (current, currentCost);
  }

  // ---------------------------------------------------------------------------
  // X coordinates (PAVA)
  // ---------------------------------------------------------------------------

  void _assignX(List<List<_Unit>> orders) {
    final Map<String, double> centers = <String, double>{};
    for (final List<_Unit> row in orders) {
      double left = 0;
      for (final _Unit unit in row) {
        centers[unit.key] = left + unit.width / 2;
        left += unit.width + metrics.unitGap;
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
            ),
          );
    }

    double unitParentTarget(_Unit unit, Map<String, double> current) {
      final List<double> memberTargets = <double>[];
      for (final _Occ occ in unit.occurrences) {
        final List<_ParentRef> refs =
            primaryRefsByPerson[occ.personId] ?? const <_ParentRef>[];
        if (refs.isEmpty) {
          continue;
        }
        double sum = 0;
        for (final _ParentRef ref in refs) {
          sum += _refCenterXFromMap(ref, current);
        }
        final double anchorAverage = sum / refs.length;
        memberTargets.add(anchorAverage - _occOffset(occ));
      }
      if (memberTargets.isEmpty) {
        return double.nan;
      }
      return memberTargets.reduce((double a, double b) => a + b) /
          memberTargets.length;
    }

    double? unitChildTarget(_Unit unit, Map<String, double> current) {
      final List<_ChildContribution>? list = contributions[unit.key];
      if (list == null || list.isEmpty) {
        return null;
      }
      double sum = 0;
      for (final _ChildContribution contribution in list) {
        final double? childCenter = current[contribution.childUnitKey];
        if (childCenter == null) {
          continue;
        }
        sum +=
            childCenter + contribution.childOffset - contribution.anchorOffset;
      }
      return sum / list.length;
    }

    void projectRow(
      List<_Unit> ordered,
      Map<String, double> targets,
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
      for (int i = 0; i < n; i++) {
        final double target =
            targets[ordered[i].key] ?? current[ordered[i].key]!;
        values[i] = target - offsets[i];
      }
      // Pool Adjacent Violators (unit weights).
      final List<double> blockSum = <double>[];
      final List<int> blockCount = <int>[];
      for (int i = 0; i < n; i++) {
        blockSum.add(values[i]);
        blockCount.add(1);
        while (blockSum.length > 1) {
          final int last = blockSum.length - 1;
          final double prevMean = blockSum[last - 1] / blockCount[last - 1];
          final double lastMean = blockSum[last] / blockCount[last];
          if (prevMean <= lastMean) {
            break;
          }
          blockSum[last - 1] += blockSum[last];
          blockCount[last - 1] += blockCount[last];
          blockSum.removeLast();
          blockCount.removeLast();
        }
      }
      int index = 0;
      for (int b = 0; b < blockSum.length; b++) {
        final double mean = blockSum[b] / blockCount[b];
        for (int k = 0; k < blockCount[b]; k++) {
          final _Unit unit = ordered[index];
          current[unit.key] = mean + offsets[index];
          index++;
        }
      }
    }

    final Map<String, double>? previousCenters = previousUnitCenters;
    for (int round = 0; round < 10; round++) {
      // Top-down pass: parents.
      for (int row = 1; row <= maxGeneration; row++) {
        final List<_Unit> units = orders[row];
        if (units.isEmpty) {
          continue;
        }
        final Map<String, double> targets = <String, double>{};
        for (final _Unit unit in units) {
          final double parentTarget = unitParentTarget(unit, centers);
          final double? previousCenter = previousCenters?[unit.key];
          if (parentTarget.isNaN) {
            targets[unit.key] = centers[unit.key]!;
          } else if (previousCenter != null) {
            targets[unit.key] = (parentTarget + previousCenter) / 2;
          } else {
            targets[unit.key] = parentTarget;
          }
        }
        projectRow(units, targets, centers);
      }
      // Bottom-up pass: children.
      for (int row = maxGeneration - 1; row >= 0; row--) {
        final List<_Unit> units = orders[row];
        if (units.isEmpty) {
          continue;
        }
        final Map<String, double> targets = <String, double>{};
        for (final _Unit unit in units) {
          final double? childTarget = unitChildTarget(unit, centers);
          final double? previousCenter = previousCenters?[unit.key];
          if (childTarget == null) {
            targets[unit.key] = centers[unit.key]!;
          } else if (previousCenter != null) {
            targets[unit.key] = (childTarget + previousCenter) / 2;
          } else {
            targets[unit.key] = childTarget;
          }
        }
        projectRow(units, targets, centers);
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

    // Cross-row detour channel allocation.
    final List<String> crossGroupKeys = <String>[];
    for (final _RouteDraft draft in drafts) {
      if (draft.childRow > draft.parentRow + 1 &&
          !crossGroupKeys.contains(draft.groupKey)) {
        crossGroupKeys.add(draft.groupKey);
      }
    }
    crossGroupKeys.sort();
    final Map<String, double> channelXByGroup = <String, double>{
      for (int i = 0; i < crossGroupKeys.length; i++)
        crossGroupKeys[i]: maximumRight + metrics.unitGap + 12.0 * i,
    };

    // Parent-child routes.
    final List<LayoutEdgeRoute> edges = <LayoutEdgeRoute>[];
    for (final _RouteDraft draft in drafts) {
      final NodePosition parentPosition = draft.parentOcc.position!;
      final NodePosition childPosition = draft.childHome.position!;
      final LayoutPoint start = draft.ref.isPair
          ? LayoutPoint(draft.startX, parentPosition.bounds.centerY)
          : parentPosition.bounds.bottomCenter;
      final LayoutPoint end = childPosition.bounds.topCenter;
      List<LayoutPoint> points;
      double? usedLaneY;
      if (draft.childRow == draft.parentRow + 1) {
        final int? laneIndex = laneIndexByGroup[draft.groupKey];
        final int laneCount = laneCountByGap[draft.parentRow] ?? 0;
        if (laneIndex != null &&
            laneCount > 0 &&
            (start.x - end.x).abs() > 1e-9) {
          final double gapTop = rowTops[draft.parentRow] + metrics.cardHeight;
          final double gap = rowGaps[draft.parentRow];
          usedLaneY = gapTop + gap * (laneIndex + 1) / (laneCount + 1);
          points = <LayoutPoint>[
            start,
            LayoutPoint(start.x, usedLaneY),
            LayoutPoint(end.x, usedLaneY),
            end,
          ];
        } else {
          points = <LayoutPoint>[start, end];
        }
      } else {
        final double channelX = channelXByGroup[draft.groupKey]!;
        final double belowParent =
            rowTops[draft.parentRow] +
            metrics.cardHeight +
            rowGaps[draft.parentRow] / 2;
        final double aboveChild =
            rowTops[draft.childRow] - rowGaps[draft.childRow - 1] / 2;
        points = <LayoutPoint>[
          start,
          LayoutPoint(start.x, belowParent),
          LayoutPoint(channelX, belowParent),
          LayoutPoint(channelX, aboveChild),
          LayoutPoint(end.x, aboveChild),
          end,
        ];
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

    return _Geometry(
      nodes: nodes,
      edges: edges,
      rowTops: rowTops,
      centers: centers,
    );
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

  TreeLayout _finalize(_Geometry geometry) {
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
    final LayoutStats stats = _computeStats(
      nodes: nodes,
      edges: edges,
      unitCenters: unitCenters,
      orders: _finalOrdersForStats,
    );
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
    );
  }

  List<List<_Unit>>? _finalOrdersForStats;

  LayoutStats _computeStats({
    required List<NodePosition> nodes,
    required List<LayoutEdgeRoute> edges,
    required Map<String, double> unitCenters,
    required List<List<_Unit>>? orders,
  }) {
    final List<ParentChildEdgeRoute> parentEdges = edges
        .whereType<ParentChildEdgeRoute>()
        .toList(growable: false);
    // Crossings on unique route geometries.
    final Set<_GeoKey> seen = <_GeoKey>{};
    final Map<int, List<_ProvEdge>> groups = <int, List<_ProvEdge>>{};
    double spanSum = 0;
    for (final ParentChildEdgeRoute route in parentEdges) {
      final NodePosition parent = occById[route.parentOccurrenceId]!.position!;
      final NodePosition child = occById[route.childOccurrenceId]!.position!;
      final double sx = route.start.x;
      final double sy = route.start.y;
      final double ex = route.end.x;
      final double ey = route.end.y;
      spanSum += (ex - sx).abs();
      if (seen.add(
        _GeoKey(sx, sy, ex, ey, parent.generation, child.generation),
      )) {
        final int key = parent.generation * 1000003 + child.generation;
        groups.putIfAbsent(key, () => <_ProvEdge>[]).add(_ProvEdge(sx, ex));
      }
    }
    int crossings = 0;
    for (final List<_ProvEdge> group in groups.values) {
      crossings += _inversionCrossings(group);
    }
    double displacementSum = 0;
    final Map<OccurrenceId, double>? previousCenters = previousOccCenters;
    if (previousCenters != null) {
      for (final NodePosition node in nodes) {
        final double? prev = previousCenters[node.occurrenceId];
        if (prev != null) {
          displacementSum += (node.bounds.centerX - prev).abs();
        }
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
      final double childCenterX = childHome.position!.bounds.centerX;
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
    final int siblingSplits = orders == null
        ? 0
        : _siblingSplitsForOrders(orders);
    int hardConstraintViolations = 0;
    if (orders != null) {
      for (final MapEntry<int, Map<String, Set<String>>> rowEntry
          in _hardOut.entries) {
        final int row = rowEntry.key;
        if (row < 0 || row >= orders.length) {
          continue;
        }
        final Map<String, int> index = <String, int>{
          for (int i = 0; i < orders[row].length; i++) orders[row][i].key: i,
        };
        for (final MapEntry<String, Set<String>> from
            in rowEntry.value.entries) {
          for (final String to in from.value) {
            final int? fi = index[from.key];
            final int? ti = index[to];
            if (fi == null || ti == null || fi >= ti) {
              hardConstraintViolations++;
            }
          }
        }
      }
    }
    final double weightedCost =
        1000 * crossings +
        spanSum / metrics.cardWidth +
        4.0 * displacementSum / metrics.cardWidth +
        100000 * siblingSplits;
    return LayoutStats(
      crossings: crossings,
      initialCrossings: initialCrossings,
      horizontalEdgeSpanSum: spanSum,
      displacementSum: displacementSum,
      centeringMax: centeringMax,
      centeringMean: centeringMean,
      siblingSplits: siblingSplits,
      parentRowViolations: parentRowViolations,
      hardConstraintViolations: hardConstraintViolations,
      weightedCost: weightedCost,
    );
  }
}

class _PairKey {
  const _PairKey(this.first, this.second);
  final String first;
  final String second;

  @override
  bool operator ==(Object other) =>
      other is _PairKey && other.first == first && other.second == second;

  @override
  int get hashCode => Object.hash(first, second);
}

class _CandidateEdge {
  const _CandidateEdge({
    required this.priority,
    required this.from,
    required this.to,
  });

  final int priority;
  final _Unit from;
  final _Unit to;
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
  });

  final List<NodePosition> nodes;
  final List<LayoutEdgeRoute> edges;
  final List<double> rowTops;
  final Map<String, double> centers;
}

class _ChildContribution {
  const _ChildContribution({
    required this.childUnitKey,
    required this.childOffset,
    required this.anchorOffset,
  });

  final String childUnitKey;
  final double childOffset;
  final double anchorOffset;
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
