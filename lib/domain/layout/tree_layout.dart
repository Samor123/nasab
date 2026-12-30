import 'dart:math' as math;

import '../family/claim.dart';
import '../family/family_tree.dart';
import '../family/parent_link.dart';
import '../family/partial_date.dart';
import '../family/person.dart';
import '../family/union_period.dart';
import 'edge_route.dart';
import 'node_position.dart';

/// Abstract metrics for the vertical tree layout.
///
/// All values are logical units and independent of Flutter. Positive gaps
/// guarantee that distinct cards never overlap for any input tree.
class TreeLayoutMetrics {
  const TreeLayoutMetrics({
    this.cardWidth = 148,
    this.cardHeight = 88,
    this.coupleGap = 16,
    this.unitGap = 36,
    this.rowGap = 56,
    this.padding = 24,
  }) : assert(cardWidth > 0),
       assert(cardHeight > 0),
       assert(coupleGap > 0),
       assert(unitGap > 0),
       assert(rowGap > 0),
       assert(padding >= 0);

  final double cardWidth;
  final double cardHeight;

  /// Horizontal gap between two cards of the same couple unit.
  final double coupleGap;

  /// Horizontal gap between neighbouring units in one generation row.
  final double unitGap;

  /// Vertical gap between two generation rows.
  final double rowGap;

  /// Outer margin around the canvas.
  final double padding;

  double get rowStride => cardHeight + rowGap;

  @override
  bool operator ==(Object other) =>
      other is TreeLayoutMetrics &&
      other.cardWidth == cardWidth &&
      other.cardHeight == cardHeight &&
      other.coupleGap == coupleGap &&
      other.unitGap == unitGap &&
      other.rowGap == rowGap &&
      other.padding == padding;

  @override
  int get hashCode =>
      Object.hash(cardWidth, cardHeight, coupleGap, unitGap, rowGap, padding);
}

/// Unified registry of every drawn occurrence keyed by person identity.
///
/// Repeated positions only duplicate the drawn card; each person keeps one
/// identity and one primary occurrence. Counting distinct people always uses
/// this registry ([distinctPersonCount]) rather than the number of drawn cards
/// ([totalOccurrenceCount]).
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

/// Deterministic vertical layout of one immutable [FamilyTree].
///
/// Generations are rows from top (ancestors) to bottom (descendants). Couples
/// and co-parents share a card block; a person with several partners is drawn
/// beside each partner as repeated occurrences sharing the same identity.
/// Cards never overlap, and [registry] unifies all occurrences of one person.
/// Input list order never changes the result.
class TreeLayout {
  TreeLayout._({
    required this.tree,
    required this.metrics,
    required List<NodePosition> nodes,
    required List<LayoutEdgeRoute> edges,
    required this.registry,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.generationCount,
  }) : nodes = List<NodePosition>.unmodifiable(nodes),
       edges = List<LayoutEdgeRoute>.unmodifiable(edges);

  /// Computes the vertical layout of [tree] with [metrics].
  factory TreeLayout.compute(
    FamilyTree tree, {
    TreeLayoutMetrics metrics = const TreeLayoutMetrics(),
  }) {
    final List<PersonId> people =
        tree.people.map((Person person) => person.id).toList()..sort(
          (PersonId first, PersonId second) =>
              first.value.compareTo(second.value),
        );
    final Map<PersonId, PartialDate?> birthDateByPerson =
        <PersonId, PartialDate?>{
          for (final Person person in tree.people) person.id: person.birthDate,
        };
    if (people.isEmpty) {
      return TreeLayout._(
        tree: tree,
        metrics: metrics,
        nodes: const <NodePosition>[],
        edges: const <LayoutEdgeRoute>[],
        registry: OccurrenceRegistry.empty(),
        canvasWidth: metrics.padding * 2,
        canvasHeight: metrics.padding * 2,
        generationCount: 0,
      );
    }

    final List<ParentLink> links = List<ParentLink>.of(tree.parentLinks)
      ..sort(_compareParentLinks);
    final List<UnionPeriod> unions = List<UnionPeriod>.of(tree.unions)
      ..sort(
        (UnionPeriod first, UnionPeriod second) =>
            first.id.value.compareTo(second.id.value),
      );

    // Distinct known parents of every child, used to build co-parent blocks
    // without ever creating an implicit union record.
    final Map<PersonId, Set<PersonId>> parentsByChild =
        <PersonId, Set<PersonId>>{};
    final Map<PersonId, List<ParentLink>> linksByChild =
        <PersonId, List<ParentLink>>{};
    for (final ParentLink link in links) {
      parentsByChild
          .putIfAbsent(link.childId, () => <PersonId>{})
          .add(link.parentId);
      linksByChild.putIfAbsent(link.childId, () => <ParentLink>[]).add(link);
    }

    // Partner pairs come from explicit unions and from co-parenthood of a
    // child. Co-parents are drawn next to their shared child even when no
    // union record exists, but no union edge is invented for them.
    final Map<String, (PersonId, PersonId)> pairsByKey =
        <String, (PersonId, PersonId)>{};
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
    final List<PersonId> sortedChildren = parentsByChild.keys.toList()
      ..sort(
        (PersonId first, PersonId second) =>
            first.value.compareTo(second.value),
      );

    // Confirmed biological parents take precedence when a child has extra
    // adoptive, foster or under-review parent records: they form the couple
    // block and the remaining parent edges attach from their own cards.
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

    List<PersonId> sortedParentsOf(PersonId childId) {
      final List<PersonId> parents =
          (parentsByChild[childId] ?? const <PersonId>{}).toList();
      parents.sort((PersonId first, PersonId second) {
        final int priorityComparison = parentPriority(
          childId,
          first,
        ).compareTo(parentPriority(childId, second));
        if (priorityComparison != 0) {
          return priorityComparison;
        }
        return first.value.compareTo(second.value);
      });
      return parents;
    }

    for (final PersonId childId in sortedChildren) {
      final List<PersonId> parents = sortedParentsOf(childId);
      if (parents.length >= 2) {
        addPair(parents[0], parents[1]);
      }
    }
    final List<(PersonId, PersonId)> sortedPairs = pairsByKey.values.toList()
      ..sort((first, second) {
        final String firstKey = _pairKey(first.$1, first.$2);
        final String secondKey = _pairKey(second.$1, second.$2);
        return firstKey.compareTo(secondKey);
      });

    final Map<PersonId, Set<PersonId>> partners = <PersonId, Set<PersonId>>{
      for (final PersonId personId in people) personId: <PersonId>{},
    };
    for (final (PersonId first, PersonId second) in sortedPairs) {
      partners[first]!.add(second);
      partners[second]!.add(first);
    }

    // Align partners in one generation and place every parent directly above
    // each child (parent = child - 1). Cross-generational marriages (for
    // example an uncle marrying his niece) make the partner equality conflict
    // with the direct-parent rule; the declared exception keeps each couple on
    // one row and uses a deterministic parent-only fallback instead.
    final Map<PersonId, int>? aligned = _solveExactGenerations(
      people: people,
      links: links,
      pairs: sortedPairs,
    );
    final Map<PersonId, int> generations;
    if (aligned != null) {
      generations = _applyClaimGenerationConstraints(
        people: people,
        links: links,
        pairs: sortedPairs,
        claims: tree.claims,
      );
    } else {
      final Map<PersonId, int> rawGenerations =
          _solveParentOnlyGenerations(people: people, links: links) ??
          <PersonId, int>{for (final PersonId personId in people) personId: 0};
      final int minimumGeneration = rawGenerations.values.reduce(math.min);
      generations = <PersonId, int>{
        for (final MapEntry<PersonId, int> entry in rawGenerations.entries)
          entry.key: entry.value - minimumGeneration,
      };
    }

    // One drawing unit per partner pair or standalone person. Sorted keys keep
    // occurrence ids and primary occurrences independent of input order.
    final List<_UnitDraft> units = <_UnitDraft>[];
    final Map<String, _UnitDraft> pairUnitByKey = <String, _UnitDraft>{};
    for (final (PersonId first, PersonId second) in sortedPairs) {
      final String key = _pairKey(first, second);
      final _UnitDraft unit = _UnitDraft(
        key: key,
        personIds: <PersonId>[first, second],
      );
      pairUnitByKey[key] = unit;
      units.add(unit);
    }
    for (final PersonId personId in people) {
      if (partners[personId]!.isEmpty) {
        units.add(
          _UnitDraft(
            key: 'S\u0000${personId.value}',
            personIds: <PersonId>[personId],
          ),
        );
      }
    }
    units.sort(
      (_UnitDraft first, _UnitDraft second) => first.key.compareTo(second.key),
    );
    for (final _UnitDraft unit in units) {
      unit.generation = unit.personIds
          .map((PersonId personId) => generations[personId]!)
          .reduce(math.max);
    }

    int occurrenceCounter = 0;
    final Map<PersonId, int> nextOccurrenceIndex = <PersonId, int>{
      for (final PersonId personId in people) personId: 0,
    };
    final Map<PersonId, _OccurrenceDraft> primaryOccurrenceByPerson =
        <PersonId, _OccurrenceDraft>{};
    final Map<PersonId, List<_OccurrenceDraft>> occurrencesByPerson =
        <PersonId, List<_OccurrenceDraft>>{
          for (final PersonId personId in people)
            personId: <_OccurrenceDraft>[],
        };
    for (final _UnitDraft unit in units) {
      for (final PersonId personId in unit.personIds) {
        final int personIndex = nextOccurrenceIndex[personId]!;
        final bool isPrimary = personIndex == 0;
        final _OccurrenceDraft occurrence = _OccurrenceDraft(
          occurrenceId: OccurrenceId(
            'occ:${occurrenceCounter.toString().padLeft(6, '0')}:'
            '${personId.value}',
          ),
          personId: personId,
          unit: unit,
          isPrimary: isPrimary,
        );
        occurrenceCounter++;
        nextOccurrenceIndex[personId] = personIndex + 1;
        unit.occurrences.add(occurrence);
        occurrencesByPerson[personId]!.add(occurrence);
        if (isPrimary) {
          primaryOccurrenceByPerson[personId] = occurrence;
        }
      }
    }

    final Map<PersonId, _UnitDraft> primaryUnitByPerson =
        <PersonId, _UnitDraft>{
          for (final MapEntry<PersonId, _OccurrenceDraft> entry
              in primaryOccurrenceByPerson.entries)
            entry.key: entry.value.unit,
        };

    // The unit that owns the parent cards for each child: the co-parent pair
    // when two parents exist, otherwise the single parent's primary unit.
    final Map<PersonId, _UnitDraft> parentUnitByChild =
        <PersonId, _UnitDraft>{};
    for (final PersonId childId in sortedChildren) {
      final List<PersonId> parents = sortedParentsOf(childId);
      if (parents.length == 1) {
        parentUnitByChild[childId] = primaryUnitByPerson[parents[0]]!;
      } else if (parents.length >= 2) {
        parentUnitByChild[childId] =
            pairUnitByKey[_pairKey(parents[0], parents[1])]!;
      }
    }

    _OccurrenceDraft parentOccurrenceFor(ParentLink link) {
      final _UnitDraft? anchorUnit = parentUnitByChild[link.childId];
      if (anchorUnit != null) {
        for (final _OccurrenceDraft occurrence in anchorUnit.occurrences) {
          if (occurrence.personId == link.parentId) {
            return occurrence;
          }
        }
      }
      return primaryOccurrenceByPerson[link.parentId]!;
    }

    final Map<_UnitDraft, List<_OccurrenceDraft>> parentRefsByUnit =
        <_UnitDraft, List<_OccurrenceDraft>>{};
    for (final _UnitDraft unit in units) {
      final List<_OccurrenceDraft> references = <_OccurrenceDraft>[];
      for (final _OccurrenceDraft occurrence in unit.occurrences) {
        final List<ParentLink>? childLinks = linksByChild[occurrence.personId];
        if (childLinks == null) {
          continue;
        }
        for (final ParentLink link in childLinks) {
          references.add(parentOccurrenceFor(link));
        }
      }
      parentRefsByUnit[unit] = references;
    }

    final Map<int, List<_UnitDraft>> layers = <int, List<_UnitDraft>>{};
    for (final _UnitDraft unit in units) {
      layers.putIfAbsent(unit.generation, () => <_UnitDraft>[]).add(unit);
    }
    final int maximumGeneration = layers.keys.reduce(math.max);
    final int generationCount = maximumGeneration + 1;

    // Place rows top-down. Within a row units are ordered by the average
    // horizontal centre of their parent cards, then by stable unit key, and
    // packed left to right with minimum gaps so cards can never overlap.
    final Map<_OccurrenceDraft, double> leftByOccurrence =
        <_OccurrenceDraft, double>{};
    for (int layer = 0; layer <= maximumGeneration; layer++) {
      final List<_UnitDraft>? layerUnits = layers[layer];
      if (layerUnits == null || layerUnits.isEmpty) {
        continue;
      }
      final Map<_UnitDraft, double?> desiredCenterOfUnit =
          <_UnitDraft, double?>{};
      for (final _UnitDraft unit in layerUnits) {
        final List<double> centers = <double>[];
        for (final _OccurrenceDraft reference
            in parentRefsByUnit[unit] ?? const <_OccurrenceDraft>[]) {
          final double? left = leftByOccurrence[reference];
          if (left != null) {
            centers.add(left + metrics.cardWidth / 2);
          }
        }
        desiredCenterOfUnit[unit] = centers.isEmpty
            ? null
            : centers.reduce((double first, double second) => first + second) /
                  centers.length;
      }
      layerUnits.sort((_UnitDraft first, _UnitDraft second) {
        final double? firstCenter = desiredCenterOfUnit[first];
        final double? secondCenter = desiredCenterOfUnit[second];
        if (firstCenter != null && secondCenter != null) {
          final int comparison = firstCenter.compareTo(secondCenter);
          if (comparison != 0) {
            return comparison;
          }
        } else if (firstCenter != null) {
          return -1;
        } else if (secondCenter != null) {
          return 1;
        }
        // Sibling order by birth date when known, then by stable unit key.
        final int firstBirth = _unitBirthKey(first, birthDateByPerson);
        final int secondBirth = _unitBirthKey(second, birthDateByPerson);
        if (firstBirth != secondBirth) {
          return firstBirth.compareTo(secondBirth);
        }
        return first.key.compareTo(second.key);
      });

      double previousRight = 0;
      for (int index = 0; index < layerUnits.length; index++) {
        final _UnitDraft unit = layerUnits[index];
        final double unitWidth =
            unit.occurrences.length * metrics.cardWidth +
            (unit.occurrences.length - 1) * metrics.coupleGap;
        final double? center = desiredCenterOfUnit[unit];
        double left;
        if (index == 0) {
          left = center == null
              ? metrics.padding
              : math.max(metrics.padding, center - unitWidth / 2);
        } else {
          final double minimumLeft = previousRight + metrics.unitGap;
          left = center == null
              ? minimumLeft
              : math.max(minimumLeft, center - unitWidth / 2);
        }
        double cursor = left;
        for (final _OccurrenceDraft occurrence in unit.occurrences) {
          leftByOccurrence[occurrence] = cursor;
          cursor += metrics.cardWidth + metrics.coupleGap;
        }
        previousRight = left + unitWidth;
      }
    }

    final List<NodePosition> nodes = <NodePosition>[];
    for (final _UnitDraft unit in units) {
      final double top = metrics.padding + unit.generation * metrics.rowStride;
      for (final _OccurrenceDraft occurrence in unit.occurrences) {
        final NodePosition position = NodePosition(
          occurrenceId: occurrence.occurrenceId,
          personId: occurrence.personId,
          generation: unit.generation,
          bounds: LayoutRect(
            left: leftByOccurrence[occurrence]!,
            top: top,
            width: metrics.cardWidth,
            height: metrics.cardHeight,
          ),
          isPrimary: occurrence.isPrimary,
        );
        occurrence.position = position;
        nodes.add(position);
      }
    }
    nodes.sort(_compareNodes);

    double maximumRight = 0;
    for (final NodePosition node in nodes) {
      maximumRight = math.max(maximumRight, node.bounds.right);
    }
    final double detourChannelX = maximumRight + metrics.unitGap;

    final List<LayoutEdgeRoute> edges = <LayoutEdgeRoute>[];
    for (final ParentLink link in links) {
      final _OccurrenceDraft parent = parentOccurrenceFor(link);
      for (final _OccurrenceDraft child in occurrencesByPerson[link.childId]!) {
        final NodePosition parentPosition = parent.position!;
        final NodePosition childPosition = child.position!;
        final LayoutEdgeId id = LayoutEdgeId(
          'parent:${link.childId.value}:${link.parentId.value}:'
          '${link.role.name}:${link.type.name}:${link.status.name}:'
          '${parent.occurrenceId.value}->${child.occurrenceId.value}',
        );
        edges.add(
          ParentChildEdgeRoute(
            id: id,
            points: _routeParentChild(
              parent: parentPosition,
              child: childPosition,
              metrics: metrics,
              detourChannelX: detourChannelX,
            ),
            parentLink: link,
            parentOccurrenceId: parent.occurrenceId,
            childOccurrenceId: child.occurrenceId,
          ),
        );
      }
    }
    for (final UnionPeriod union in unions) {
      final _UnitDraft unit =
          pairUnitByKey[_pairKey(union.personAId, union.personBId)]!;
      _OccurrenceDraft? occurrenceA;
      _OccurrenceDraft? occurrenceB;
      for (final _OccurrenceDraft occurrence in unit.occurrences) {
        if (occurrence.personId == union.personAId) {
          occurrenceA = occurrence;
        } else if (occurrence.personId == union.personBId) {
          occurrenceB = occurrence;
        }
      }
      if (occurrenceA == null || occurrenceB == null) {
        throw StateError(
          'Union "${union.id.value}" is not paired in the layout',
        );
      }
      final LayoutRect boundsA = occurrenceA.position!.bounds;
      final LayoutRect boundsB = occurrenceB.position!.bounds;
      final List<LayoutPoint> points = boundsA.left <= boundsB.left
          ? <LayoutPoint>[boundsA.rightCenter, boundsB.leftCenter]
          : <LayoutPoint>[boundsA.leftCenter, boundsB.rightCenter];
      edges.add(
        UnionEdgeRoute(
          id: LayoutEdgeId(
            'union:${union.id.value}:${occurrenceA.occurrenceId.value}:'
            '${occurrenceB.occurrenceId.value}',
          ),
          points: points,
          union: union,
          personAOccurrenceId: occurrenceA.occurrenceId,
          personBOccurrenceId: occurrenceB.occurrenceId,
        ),
      );
    }
    edges.sort(
      (LayoutEdgeRoute first, LayoutEdgeRoute second) =>
          first.id.value.compareTo(second.id.value),
    );

    double maximumX = 0;
    double maximumY = 0;
    for (final NodePosition node in nodes) {
      maximumX = math.max(maximumX, node.bounds.right);
      maximumY = math.max(maximumY, node.bounds.bottom);
    }
    for (final LayoutEdgeRoute edge in edges) {
      for (final LayoutPoint point in edge.points) {
        maximumX = math.max(maximumX, point.x);
        maximumY = math.max(maximumY, point.y);
      }
    }

    return TreeLayout._(
      tree: tree,
      metrics: metrics,
      nodes: nodes,
      edges: edges,
      registry: OccurrenceRegistry.fromNodes(nodes),
      canvasWidth: maximumX + metrics.padding,
      canvasHeight: maximumY + metrics.padding,
      generationCount: generationCount,
    );
  }

  final FamilyTree tree;
  final TreeLayoutMetrics metrics;

  /// Every drawn card occurrence sorted by generation, left edge, occurrence.
  final List<NodePosition> nodes;

  /// Every routed parent-child and union edge sorted by edge id.
  final List<LayoutEdgeRoute> edges;

  /// Unified registry of occurrences keyed by person identity.
  final OccurrenceRegistry registry;

  final double canvasWidth;
  final double canvasHeight;
  final int generationCount;

  FamilyTreeId get treeId => tree.id;

  Iterable<ParentChildEdgeRoute> get parentChildEdges =>
      edges.whereType<ParentChildEdgeRoute>();

  Iterable<UnionEdgeRoute> get unionEdges => edges.whereType<UnionEdgeRoute>();

  List<NodePosition> occurrencesOf(PersonId personId) =>
      registry.occurrencesOf(personId);

  NodePosition? primaryOccurrenceOf(PersonId personId) =>
      registry.primaryOccurrenceOf(personId);

  bool isRepeated(PersonId personId) => registry.isRepeated(personId);
}

class _UnitDraft {
  _UnitDraft({required this.key, required this.personIds});

  final String key;
  final List<PersonId> personIds;
  final List<_OccurrenceDraft> occurrences = <_OccurrenceDraft>[];
  int generation = 0;
}

class _OccurrenceDraft {
  _OccurrenceDraft({
    required this.occurrenceId,
    required this.personId,
    required this.unit,
    required this.isPrimary,
  });

  final OccurrenceId occurrenceId;
  final PersonId personId;
  final _UnitDraft unit;
  final bool isPrimary;
  NodePosition? position;
}

/// Solves exact generation offsets in O(people + links + pairs):
///   * every parent-child link spans exactly one row (child = parent + 1),
///   * every partner pair shares one row (partnerA = partnerB).
///
/// Returns null when the exact constraints conflict, which happens for
/// cross-generational marriages such as an uncle marrying his niece. Each
/// disconnected component is shifted so its minimum generation is zero, which
/// keeps unrelated roots on the top row and input order irrelevant.
Map<PersonId, int>? _solveExactGenerations({
  required List<PersonId> people,
  required List<ParentLink> links,
  required List<(PersonId, PersonId)> pairs,
}) {
  final Map<PersonId, List<(PersonId, int)>> adjacency =
      <PersonId, List<(PersonId, int)>>{
        for (final PersonId personId in people) personId: <(PersonId, int)>[],
      };
  void addConstraint(PersonId from, PersonId to, int delta) {
    adjacency[from]!.add((to, delta));
  }

  for (final ParentLink link in links) {
    addConstraint(link.parentId, link.childId, 1);
    addConstraint(link.childId, link.parentId, -1);
  }
  for (final (PersonId first, PersonId second) in pairs) {
    addConstraint(first, second, 0);
    addConstraint(second, first, 0);
  }

  final Map<PersonId, int> generations = <PersonId, int>{};
  for (final PersonId start in people) {
    if (generations.containsKey(start)) {
      continue;
    }
    final List<PersonId> component = <PersonId>[];
    final List<PersonId> queue = <PersonId>[start];
    generations[start] = 0;
    int head = 0;
    while (head < queue.length) {
      final PersonId current = queue[head++];
      component.add(current);
      final int currentGeneration = generations[current]!;
      for (final (PersonId next, int delta) in adjacency[current]!) {
        final int expected = currentGeneration + delta;
        final int? existing = generations[next];
        if (existing == null) {
          generations[next] = expected;
          queue.add(next);
        } else if (existing != expected) {
          return null;
        }
      }
    }
    int minimum = generations[start]!;
    for (final PersonId personId in component) {
      final int generation = generations[personId]!;
      if (generation < minimum) {
        minimum = generation;
      }
    }
    if (minimum != 0) {
      for (final PersonId personId in component) {
        generations[personId] = generations[personId]! - minimum;
      }
    }
  }
  return generations;
}

/// Parent-only fallback used when exact couple/parent constraints conflict.
///
/// Keeps the declared R13 exception for cross-generational marriages: every
/// parent stays above each child (`child >= parent + 1`), while couple rows
/// are preserved later by drawing partner pairs as one unit. Repeated cards
/// still appear for a person with partners in different unit rows, sharing
/// one identity. The input tree is a validated DAG of parent links, so the
/// relaxation converges deterministically.
Map<PersonId, int>? _solveParentOnlyGenerations({
  required List<PersonId> people,
  required List<ParentLink> links,
}) {
  final Map<PersonId, int> generations = <PersonId, int>{
    for (final PersonId personId in people) personId: 0,
  };
  bool relaxOnce() {
    bool changed = false;
    for (final ParentLink link in links) {
      final int candidate = generations[link.parentId]! + 1;
      if (generations[link.childId]! < candidate) {
        generations[link.childId] = candidate;
        changed = true;
      }
    }
    for (final ParentLink link in links) {
      final int candidate = generations[link.childId]! - 1;
      if (generations[link.parentId]! > candidate) {
        generations[link.parentId] = candidate;
        changed = true;
      }
    }
    return changed;
  }

  final int maxRounds = people.length * 4 + 8;
  for (int round = 0; round < maxRounds; round++) {
    final bool changed = relaxOnce();
    if (!changed) {
      return generations;
    }
    if (round == maxRounds - 1) {
      return null;
    }
  }
  return null;
}

/// Applies non-under-review claim constraints softly after the hard
/// generation solution, using a weighted disjoint-set with full component
/// shifts and one final normalization per merged component.
Map<PersonId, int> _applyClaimGenerationConstraints({
  required List<PersonId> people,
  required List<ParentLink> links,
  required List<(PersonId, PersonId)> pairs,
  required List<RelationClaim> claims,
}) {
  final Map<PersonId, int> indexById = <PersonId, int>{
    for (int index = 0; index < people.length; index++) people[index]: index,
  };
  final List<int> parent = <int>[for (int i = 0; i < people.length; i++) i];
  final List<int> weight = <int>[for (int i = 0; i < people.length; i++) 0];
  final List<int> size = <int>[for (int i = 0; i < people.length; i++) 1];

  (int, int) find(int node) {
    if (parent[node] == node) {
      return (node, 0);
    }
    final (int root, int above) = find(parent[node]);
    weight[node] += above;
    parent[node] = root;
    return (root, weight[node]);
  }

  void unionConstraint(int a, int b, int delta) {
    final (int rootA, int weightA) = find(a);
    final (int rootB, int weightB) = find(b);
    if (rootA == rootB) {
      return;
    }
    // Desired: gen(b) - gen(a) = delta.
    // weightA = gen(a) - gen(rootA), weightB = gen(b) - gen(rootB).
    final int rootBMinusRootA = delta + weightA - weightB;
    if (size[rootA] >= size[rootB]) {
      parent[rootB] = rootA;
      weight[rootB] = rootBMinusRootA;
      size[rootA] += size[rootB];
    } else {
      parent[rootA] = rootB;
      weight[rootA] = -rootBMinusRootA;
      size[rootB] += size[rootA];
    }
  }

  for (final ParentLink link in links) {
    final int? parentIndex = indexById[link.parentId];
    final int? childIndex = indexById[link.childId];
    if (parentIndex != null && childIndex != null) {
      unionConstraint(parentIndex, childIndex, 1);
    }
  }
  for (final (PersonId first, PersonId second) in pairs) {
    final int? firstIndex = indexById[first];
    final int? secondIndex = indexById[second];
    if (firstIndex != null && secondIndex != null) {
      unionConstraint(firstIndex, secondIndex, 0);
    }
  }

  // Sort canonically independent of input claim order: subject, relative,
  // relation index, then id value (all string/integer comparisons).
  final List<RelationClaim> sortedClaims =
      <RelationClaim>[
        for (final RelationClaim claim in claims)
          if (claim.status != ClaimStatus.underReview &&
              indexById.containsKey(claim.subjectId) &&
              indexById.containsKey(claim.relativeId) &&
              _claimGenerationDelta(claim.relation) != null)
            claim,
      ]..sort((RelationClaim first, RelationClaim second) {
        int comparison = first.subjectId.value.compareTo(
          second.subjectId.value,
        );
        if (comparison != 0) {
          return comparison;
        }
        comparison = first.relativeId.value.compareTo(second.relativeId.value);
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
    final int subjectIndex = indexById[claim.subjectId]!;
    final int relativeIndex = indexById[claim.relativeId]!;
    final int delta = _claimGenerationDelta(claim.relation)!;
    final (int rootSubject, _) = find(subjectIndex);
    final (int rootRelative, _) = find(relativeIndex);
    if (rootSubject == rootRelative) {
      // Already connected: accept silently when the current difference
      // matches, otherwise ignore the soft constraint without touching values.
      continue;
    }
    unionConstraint(subjectIndex, relativeIndex, delta);
  }

  final List<int> rootOf = <int>[for (int i = 0; i < people.length; i++) 0];
  final List<int> potentialOf = <int>[
    for (int i = 0; i < people.length; i++) 0,
  ];
  final Map<int, int> minByRoot = <int, int>{};
  for (int index = 0; index < people.length; index++) {
    final (int root, int potential) = find(index);
    rootOf[index] = root;
    potentialOf[index] = potential;
    final int? currentMin = minByRoot[root];
    if (currentMin == null || potential < currentMin) {
      minByRoot[root] = potential;
    }
  }
  return <PersonId, int>{
    for (int index = 0; index < people.length; index++)
      people[index]: potentialOf[index] - minByRoot[rootOf[index]]!,
  };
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

List<LayoutPoint> _routeParentChild({
  required NodePosition parent,
  required NodePosition child,
  required TreeLayoutMetrics metrics,
  required double detourChannelX,
}) {
  final LayoutPoint start = parent.bounds.bottomCenter;
  final LayoutPoint end = child.bounds.topCenter;
  if (child.generation <= parent.generation + 1) {
    final double laneY = (parent.bounds.bottom + child.bounds.top) / 2;
    if ((start.x - end.x).abs() <= 1e-9) {
      return <LayoutPoint>[start, end];
    }
    return <LayoutPoint>[
      start,
      LayoutPoint(start.x, laneY),
      LayoutPoint(end.x, laneY),
      end,
    ];
  }
  final double belowParent = parent.bounds.bottom + metrics.rowGap / 2;
  final double aboveChild = child.bounds.top - metrics.rowGap / 2;
  return <LayoutPoint>[
    start,
    LayoutPoint(start.x, belowParent),
    LayoutPoint(detourChannelX, belowParent),
    LayoutPoint(detourChannelX, aboveChild),
    LayoutPoint(end.x, aboveChild),
    end,
  ];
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

int _unitBirthKey(
  _UnitDraft unit,
  Map<PersonId, PartialDate?> birthDateByPerson,
) {
  int? best;
  for (final PersonId personId in unit.personIds) {
    final PartialDate? date = birthDateByPerson[personId];
    if (date == null) {
      continue;
    }
    final int key =
        date.year * 10000 + (date.month ?? 6) * 100 + (date.day ?? 15);
    if (best == null || key < best) {
      best = key;
    }
  }
  return best ?? (1 << 30);
}

(PersonId, PersonId) _orderedPair(PersonId first, PersonId second) =>
    first.value.compareTo(second.value) <= 0
    ? (first, second)
    : (second, first);

String _pairKey(PersonId first, PersonId second) {
  final (PersonId left, PersonId right) = _orderedPair(first, second);
  return 'P\u0000${left.value}\u0000${right.value}';
}
