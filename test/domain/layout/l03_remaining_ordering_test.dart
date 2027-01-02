import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/l03_layout_fixtures.dart';

double _centerX(TreeLayout layout, String personId) =>
    layout.primaryOccurrenceOf(PersonId(personId))!.bounds.centerX;

double _unitCenterX(TreeLayout layout, LayoutUnit unit) {
  double sum = 0;
  for (final OccurrenceId id in unit.occurrenceIds) {
    sum += layout.registry.occurrenceById(id)!.bounds.centerX;
  }
  return sum / unit.occurrenceIds.length;
}

LayoutUnit _unitContainingOccurrence(TreeLayout layout, OccurrenceId id) =>
    layout.units.firstWhere(
      (LayoutUnit unit) => unit.occurrenceIds.contains(id),
    );

LayoutUnit _homeUnitOf(TreeLayout layout, String personId) {
  final NodePosition node = layout.primaryOccurrenceOf(PersonId(personId))!;
  return _unitContainingOccurrence(layout, node.occurrenceId);
}

Set<PersonId> _unitMembers(TreeLayout layout, LayoutUnit unit) => <PersonId>{
  for (final OccurrenceId id in unit.occurrenceIds)
    layout.registry.personOfOccurrence(id)!,
};

LayoutUnit _coupleUnitOf(TreeLayout layout, String first, String second) {
  final Set<PersonId> wanted = <PersonId>{PersonId(first), PersonId(second)};
  return layout.units.firstWhere(
    (LayoutUnit unit) =>
        unit.isCouple &&
        _unitMembers(layout, unit).length == 2 &&
        _unitMembers(layout, unit).containsAll(wanted),
  );
}

Map<int, List<LayoutUnit>> _rowUnits(TreeLayout layout) {
  final Map<int, List<LayoutUnit>> rows = <int, List<LayoutUnit>>{};
  for (final LayoutUnit unit in layout.units) {
    rows.putIfAbsent(unit.generation, () => <LayoutUnit>[]).add(unit);
  }
  for (final List<LayoutUnit> row in rows.values) {
    row.sort((LayoutUnit a, LayoutUnit b) {
      final int cmp = _unitCenterX(
        layout,
        a,
      ).compareTo(_unitCenterX(layout, b));
      return cmp != 0 ? cmp : a.key.compareTo(b.key);
    });
  }
  return rows;
}

/// Measures the number of foreign units left between the members of every
/// full-sibling group (same confirmed biological parent set) per row.
int _fullSiblingSplits(FamilyTree tree, TreeLayout layout) {
  final Map<PersonId, Set<String>> parentsByChild = <PersonId, Set<String>>{};
  for (final ParentLink link in tree.parentLinks) {
    if (!link.establishesBiologicalLineage) {
      continue;
    }
    parentsByChild
        .putIfAbsent(link.childId, () => <String>{})
        .add(link.parentId.value);
  }
  final Map<String, Set<String>> groups = <String, Set<String>>{};
  for (final MapEntry<PersonId, Set<String>> entry in parentsByChild.entries) {
    if (entry.value.isEmpty) {
      continue;
    }
    final List<String> sorted = entry.value.toList()..sort();
    final NodePosition? home = layout.primaryOccurrenceOf(entry.key);
    if (home == null) {
      continue;
    }
    groups
        .putIfAbsent(sorted.join('+'), () => <String>{})
        .add(_unitContainingOccurrence(layout, home.occurrenceId).key);
  }
  int splits = 0;
  final Map<int, List<LayoutUnit>> rows = _rowUnits(layout);
  LayoutUnit unitByKey(String key) =>
      layout.units.firstWhere((LayoutUnit unit) => unit.key == key);
  for (final Set<String> groupUnits in groups.values) {
    if (groupUnits.length < 2) {
      continue;
    }
    final int row = unitByKey(groupUnits.first).generation;
    final List<LayoutUnit> rowList = rows[row]!;
    final List<int> indices = <int>[
      for (final String key in groupUnits)
        rowList.indexWhere((LayoutUnit unit) => unit.key == key),
    ]..sort();
    splits += (indices.last - indices.first + 1) - indices.length;
  }
  return splits;
}

/// Measures `sharedParentGaps` from final geometry: for every confirmed
/// biological parent and row, units containing the parent (all repeated
/// occurrences) plus home units of the parent's children in that row form a
/// convergence group; every foreign unit between its members counts one gap.
int _sharedParentGaps(FamilyTree tree, TreeLayout layout) {
  final Map<PersonId, Set<PersonId>> childrenByParent =
      <PersonId, Set<PersonId>>{};
  for (final ParentLink link in tree.parentLinks) {
    if (!link.establishesBiologicalLineage) {
      continue;
    }
    childrenByParent
        .putIfAbsent(link.parentId, () => <PersonId>{})
        .add(link.childId);
  }
  if (childrenByParent.isEmpty) {
    return 0;
  }
  final Map<int, List<LayoutUnit>> rows = _rowUnits(layout);
  int gaps = 0;
  for (final MapEntry<int, List<LayoutUnit>> rowEntry in rows.entries) {
    final List<LayoutUnit> row = rowEntry.value;
    final Map<String, int> indexByKey = <String, int>{
      for (int i = 0; i < row.length; i++) row[i].key: i,
    };
    for (final MapEntry<PersonId, Set<PersonId>> entry
        in childrenByParent.entries) {
      final Set<String> keys = <String>{};
      for (final LayoutUnit unit in row) {
        if (_unitMembers(layout, unit).contains(entry.key)) {
          keys.add(unit.key);
        }
      }
      for (final PersonId childId in entry.value) {
        final NodePosition? home = layout.primaryOccurrenceOf(childId);
        if (home == null || home.generation != rowEntry.key) {
          continue;
        }
        keys.add(_unitContainingOccurrence(layout, home.occurrenceId).key);
      }
      if (keys.length < 2) {
        continue;
      }
      final List<int> indices = <int>[
        for (final String key in keys) indexByKey[key]!,
      ]..sort();
      gaps += (indices.last - indices.first + 1) - indices.length;
    }
  }
  return gaps;
}

FamilyTree _reverseTree(FamilyTree tree) => FamilyTree.fromIllustrativeParts(
  id: tree.id,
  name: tree.name,
  ownerId: tree.ownerId,
  people: tree.people.reversed.toList(),
  parentLinks: tree.parentLinks.reversed.toList(),
  unions: tree.unions.reversed.toList(),
  breastfeedingLinks: tree.breastfeedingLinks.reversed.toList(),
  claims: tree.claims.reversed.toList(),
  duplicateSuspicions: tree.duplicateSuspicions.reversed.toList(),
);

void _expectCoordinatesEqual(
  TreeLayout actual,
  TreeLayout expected, {
  double tolerance = 1e-9,
  String? reason,
}) {
  expect(actual.nodes.length, expected.nodes.length, reason: reason);
  final Map<OccurrenceId, NodePosition> byId = <OccurrenceId, NodePosition>{
    for (final NodePosition node in expected.nodes) node.occurrenceId: node,
  };
  for (final NodePosition node in actual.nodes) {
    final NodePosition? other = byId[node.occurrenceId];
    expect(other, isNotNull, reason: reason);
    expect(
      node.bounds.centerX,
      closeTo(other!.bounds.centerX, tolerance),
      reason: '${reason ?? ''} centerX ${node.occurrenceId.value}',
    );
    expect(
      node.bounds.centerY,
      closeTo(other.bounds.centerY, tolerance),
      reason: '${reason ?? ''} centerY ${node.occurrenceId.value}',
    );
  }
  expect(actual.canvasWidth, closeTo(expected.canvasWidth, tolerance));
  expect(actual.canvasHeight, closeTo(expected.canvasHeight, tolerance));
}

void _expectMirror(TreeLayout rtl, TreeLayout ltr) {
  expect(ltr.canvasWidth, closeTo(rtl.canvasWidth, 1e-6));
  expect(ltr.canvasHeight, closeTo(rtl.canvasHeight, 1e-6));
  for (final NodePosition node in rtl.nodes) {
    final NodePosition mirrored = ltr.registry.occurrenceById(
      node.occurrenceId,
    )!;
    expect(
      mirrored.bounds.left + node.bounds.right,
      closeTo(rtl.canvasWidth, 1e-6),
    );
    expect(mirrored.generation, node.generation);
  }
  expect(ltr.stats.siblingSplits, rtl.stats.siblingSplits);
  expect(
    ltr.stats.hardConstraintViolations,
    rtl.stats.hardConstraintViolations,
  );
  expect(ltr.stats.proximityInversions, rtl.stats.proximityInversions);
  expect(
    ltr.stats.ancestorAlignmentViolations,
    rtl.stats.ancestorAlignmentViolations,
  );
}

void main() {
  test('half-siblings converge by shared parent membership without merging full-sibling groups', () {
    final FamilyTree tree = l03HalfSiblingTree();
    final TreeLayout uncentered = TreeLayout.compute(tree);
    expect(uncentered.stats.siblingSplits, 0);
    expect(_fullSiblingSplits(tree, uncentered), 0);
    expect(_sharedParentGaps(tree, uncentered), 0);

    final TreeLayout centered = TreeLayout.compute(
      tree,
      centerId: PersonId('a1'),
    );
    expect(centered.stats.siblingSplits, 0);
    expect(_fullSiblingSplits(tree, centered), 0);
    expect(_sharedParentGaps(tree, centered), 0);
    expect(centered.stats.hardConstraintViolations, 0);
    expect(centered.stats.parentRowViolations, 0);

    // Full sibling block a1+a2 stays a single block, different from the
    // half-sibling units c1 (shared father) and d1 (shared mother).
    final LayoutUnit a1 = _homeUnitOf(centered, 'a1');
    final LayoutUnit a2 = _homeUnitOf(centered, 'a2');
    final LayoutUnit c1 = _homeUnitOf(centered, 'c1');
    final LayoutUnit d1 = _homeUnitOf(centered, 'd1');
    expect(a1.generation, a2.generation);
    expect(c1.generation, a1.generation);
    expect(d1.generation, a1.generation);
    expect(<String>{a1.key, a2.key}, hasLength(2));
    expect(<String>{c1.key, d1.key}.contains(a1.key), isFalse);
    expect(<String>{c1.key, d1.key}.contains(a2.key), isFalse);

    final TreeLayout reversed = TreeLayout.compute(_reverseTree(tree));
    _expectCoordinatesEqual(
      reversed,
      uncentered,
      reason: 'half-siblings reversed',
    );
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    _expectMirror(uncentered, ltr);
    expect(_sharedParentGaps(tree, ltr), 0);
    expect(_fullSiblingSplits(tree, ltr), 0);
  });

  test('harder half-sibling family reduces shared-parent gaps without splitting full siblings', () {
    final FamilyTree tree = l03HalfSiblingConvergenceTree();
    for (final PersonId? center in <PersonId?>[
      null,
      PersonId('p03'),
      PersonId('p06'),
    ]) {
      final TreeLayout layout = TreeLayout.compute(tree, centerId: center);
      expect(
        layout.stats.siblingSplits,
        0,
        reason: 'center=$center full sibling splits',
      );
      expect(
        _fullSiblingSplits(tree, layout),
        0,
        reason: 'center=$center independent full sibling splits',
      );
      expect(
        _sharedParentGaps(tree, layout),
        0,
        reason: 'center=$center shared parent gaps',
      );
      expect(
        layout.stats.hardConstraintViolations,
        0,
        reason: 'center=$center',
      );
      expect(layout.stats.parentRowViolations, 0, reason: 'center=$center');
      if (center != null) {
        expect(
          layout.stats.proximityInversions,
          lessThanOrEqualTo(layout.stats.initialProximityInversions),
          reason: 'center=$center proximity <= clean raw',
        );
      }
    }
    final TreeLayout uncentered = TreeLayout.compute(tree);
    final TreeLayout reversed = TreeLayout.compute(_reverseTree(tree));
    _expectCoordinatesEqual(
      reversed,
      uncentered,
      reason: 'convergence fixture reversed',
    );
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    _expectMirror(uncentered, ltr);
    expect(_sharedParentGaps(tree, ltr), 0);
    expect(_fullSiblingSplits(tree, ltr), 0);
  });

  test('primary occurrence prefers the current wife and children keep their real anchors', () {
    final FamilyTree tree = l03PrimaryWifeTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    final NodePosition primary = layout.primaryOccurrenceOf(PersonId('zzh'))!;
    final LayoutUnit home = _unitContainingOccurrence(
      layout,
      primary.occurrenceId,
    );
    expect(_unitMembers(layout, home), contains(PersonId('bbcur')));
    expect(_unitMembers(layout, home), isNot(contains(PersonId('aaex'))));
    expect(layout.occurrencesOf(PersonId('zzh')), hasLength(2));
    expect(layout.occurrencesOf(PersonId('aaex')), hasLength(1));
    expect(layout.occurrencesOf(PersonId('bbcur')), hasLength(1));

    final LayoutUnit oldUnit = _coupleUnitOf(layout, 'zzh', 'aaex');
    final NodePosition oldH = layout.registry.occurrenceById(
      oldUnit.occurrenceIds.firstWhere(
        (OccurrenceId id) =>
            layout.registry.personOfOccurrence(id) == PersonId('zzh'),
      ),
    )!;
    final NodePosition oldEx = layout.registry.occurrenceById(
      oldUnit.occurrenceIds.firstWhere(
        (OccurrenceId id) =>
            layout.registry.personOfOccurrence(id) == PersonId('aaex'),
      ),
    )!;
    expect(oldH.occurrenceId, isNot(primary.occurrenceId));

    final ParentChildEdgeRoute fatherToChild = layout.parentChildEdges
        .singleWhere(
          (ParentChildEdgeRoute edge) =>
              edge.childId == PersonId('cchild') &&
              edge.parentId == PersonId('zzh'),
        );
    expect(fatherToChild.isCoupleAnchor, isTrue);
    expect(fatherToChild.parentOccurrenceId, oldH.occurrenceId);
    expect(fatherToChild.parentOccurrenceId, isNot(primary.occurrenceId));
    final ParentChildEdgeRoute motherToChild = layout.parentChildEdges
        .singleWhere(
          (ParentChildEdgeRoute edge) =>
              edge.childId == PersonId('cchild') &&
              edge.parentId == PersonId('aaex'),
        );
    expect(motherToChild.isCoupleAnchor, isTrue);
    expect(motherToChild.parentOccurrenceId, oldEx.occurrenceId);

    final ParentChildEdgeRoute soloEdge = layout.parentChildEdges.singleWhere(
      (ParentChildEdgeRoute edge) => edge.childId == PersonId('schild'),
    );
    expect(soloEdge.parentId, PersonId('zzh'));
    expect(soloEdge.isCoupleAnchor, isFalse);
    expect(soloEdge.parentOccurrenceId, primary.occurrenceId);
    expect(soloEdge.start, primary.bounds.bottomCenter);
    final NodePosition childNode = layout.primaryOccurrenceOf(
      PersonId('schild'),
    )!;
    expect(soloEdge.end, childNode.bounds.topCenter);

    expect(layout.unionEdges.length, tree.unions.length);
    expect(
      layout.unionEdges
          .map((UnionEdgeRoute edge) => edge.union.id.value)
          .toSet(),
      <String>{'u-old', 'u-current'},
    );
    expect(layout.parentChildEdges.length, tree.parentLinks.length);

    final FamilyTree unknownTree = l03UnknownVsCurrentWifeTree();
    final TreeLayout unknownLayout = TreeLayout.compute(unknownTree);
    final LayoutUnit unknownHome = _unitContainingOccurrence(
      unknownLayout,
      unknownLayout.primaryOccurrenceOf(PersonId('zzh'))!.occurrenceId,
    );
    expect(
      _unitMembers(unknownLayout, unknownHome),
      contains(PersonId('bbcur')),
    );
    expect(
      _unitMembers(unknownLayout, unknownHome),
      isNot(contains(PersonId('aaunk'))),
    );

    final TreeLayout reversed = TreeLayout.compute(_reverseTree(tree));
    _expectCoordinatesEqual(reversed, layout, reason: 'primary wife reversed');
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    _expectMirror(layout, ltr);
    final LayoutUnit ltrHome = _unitContainingOccurrence(
      ltr,
      ltr.primaryOccurrenceOf(PersonId('zzh'))!.occurrenceId,
    );
    expect(_unitMembers(ltr, ltrHome), contains(PersonId('bbcur')));
  });

  test('non-biological links stay visible and do not move lineage rows or create fake couples', () {
    final FamilyTree tree = l03NonBiologicalLinksTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    const Map<String, int> expectedGenerations = <String, int>{
      'gm': 0,
      'adoptParent': 0,
      'foster': 0,
      'review': 0,
      'mother': 1,
      'adopt': 1,
      'kid': 2,
    };
    for (final MapEntry<String, int> entry in expectedGenerations.entries) {
      expect(
        layout.primaryOccurrenceOf(PersonId(entry.key))!.generation,
        entry.value,
        reason: entry.key,
      );
    }
    expect(layout.registry.totalOccurrenceCount, tree.people.length);

    final List<LayoutUnit> coupleUnits = layout.units
        .where((LayoutUnit unit) => unit.isCouple)
        .toList();
    expect(coupleUnits, hasLength(1));
    expect(_unitMembers(layout, coupleUnits.single), <PersonId>{
      PersonId('mother'),
      PersonId('adopt'),
    });
    expect(layout.unionEdges, hasLength(tree.unions.length));
    expect(layout.parentChildEdges.length, tree.parentLinks.length);
    for (final ParentLink link in tree.parentLinks) {
      final Iterable<ParentChildEdgeRoute> matching = layout.parentChildEdges
          .where(
            (ParentChildEdgeRoute edge) =>
                edge.parentLink == link &&
                edge.parentId == link.parentId &&
                edge.childId == link.childId,
          );
      expect(matching, hasLength(1), reason: link.toString());
    }
    final ParentChildEdgeRoute motherEdge = layout.parentChildEdges.singleWhere(
      (ParentChildEdgeRoute edge) =>
          edge.parentId == PersonId('mother') &&
          edge.childId == PersonId('kid'),
    );
    expect(motherEdge.isCoupleAnchor, isFalse);
    final NodePosition motherNode = layout.primaryOccurrenceOf(
      PersonId('mother'),
    )!;
    expect(motherEdge.parentOccurrenceId, motherNode.occurrenceId);
    expect(motherEdge.start, motherNode.bounds.bottomCenter);

    for (final ParentLink link in tree.parentLinks) {
      if (link.childId != PersonId('kid') ||
          link.parentId == PersonId('mother')) {
        continue;
      }
      final ParentChildEdgeRoute edge = layout.parentChildEdges.singleWhere(
        (ParentChildEdgeRoute candidate) => candidate.parentLink == link,
      );
      final NodePosition parentNode = layout.primaryOccurrenceOf(
        link.parentId,
      )!;
      expect(edge.isCoupleAnchor, isFalse, reason: link.toString());
      expect(
        edge.parentOccurrenceId,
        parentNode.occurrenceId,
        reason: link.toString(),
      );
      expect(
        edge.start,
        parentNode.bounds.bottomCenter,
        reason: link.toString(),
      );
      expect(edge.parentLink.type, link.type);
      expect(edge.parentLink.status, link.status);
      expect(edge.parentLink.establishesBiologicalLineage, isFalse);
    }
    expect(layout.stats.hardConstraintViolations, 0);
    expect(layout.stats.parentRowViolations, 0);
    expect(layout.stats.siblingSplits, 0);

    final FamilyTree onlyTree = l03NonBiologicalOnlyTree();
    final TreeLayout onlyLayout = TreeLayout.compute(onlyTree);
    expect(onlyLayout.units.where((LayoutUnit unit) => unit.isCouple), isEmpty);
    expect(onlyLayout.unionEdges, isEmpty);
    expect(onlyLayout.parentChildEdges.length, onlyTree.parentLinks.length);
    expect(
      onlyLayout.primaryOccurrenceOf(PersonId('fosterFather'))!.generation,
      0,
    );
    expect(
      onlyLayout.primaryOccurrenceOf(PersonId('adoptiveMother'))!.generation,
      0,
    );
    expect(onlyLayout.primaryOccurrenceOf(PersonId('child'))!.generation, 1);
    for (final ParentChildEdgeRoute edge in onlyLayout.parentChildEdges) {
      expect(edge.isCoupleAnchor, isFalse);
      final NodePosition parentNode = onlyLayout.primaryOccurrenceOf(
        edge.parentId,
      )!;
      expect(edge.parentOccurrenceId, parentNode.occurrenceId);
      expect(edge.start, parentNode.bounds.bottomCenter);
      expect(edge.parentLink.establishesBiologicalLineage, isFalse);
    }
    expect(onlyLayout.stats.parentRowViolations, 0);
    expect(onlyLayout.stats.hardConstraintViolations, 0);

    final TreeLayout reversed = TreeLayout.compute(_reverseTree(tree));
    _expectCoordinatesEqual(
      reversed,
      layout,
      reason: 'non-biological reversed',
    );
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    _expectMirror(layout, ltr);
  });

  test('sister-marriage age conflict is isolated to its own component', () {
    final FamilyTree tree = l03SisterAgeConflictTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(layout.stats.hardConstraintViolations, 0);
    expect(layout.stats.siblingSplits, 0);
    expect(layout.stats.parentRowViolations, 0);

    final bool sisterAgeHolds =
        _centerX(layout, 's1') > _centerX(layout, 's2') + 1e-9;
    final bool brotherAgeHolds =
        _centerX(layout, 'b2') > _centerX(layout, 'b1') + 1e-9;
    expect(
      sisterAgeHolds != brotherAgeHolds,
      isTrue,
      reason: 'exactly one conflicting age direction must be accepted',
    );
    final LayoutUnit couple1 = _coupleUnitOf(layout, 'b1', 's1');
    final LayoutUnit couple2 = _coupleUnitOf(layout, 'b2', 's2');
    expect(couple1.generation, couple2.generation);

    // The unrelated component in the same row is not affected by the conflict.
    expect(_centerX(layout, 'u1'), greaterThan(_centerX(layout, 'u2') + 1e-9));

    final FamilyTree conflictOnlyTree = l03SisterAgeConflictTree(
      includeOtherComponent: false,
    );
    final TreeLayout conflictOnly = TreeLayout.compute(conflictOnlyTree);
    expect(conflictOnly.stats.hardConstraintViolations, 0);
    expect(conflictOnly.stats.siblingSplits, 0);
    final bool conflictSisters =
        _centerX(conflictOnly, 's1') > _centerX(conflictOnly, 's2') + 1e-9;
    final bool conflictBrothers =
        _centerX(conflictOnly, 'b2') > _centerX(conflictOnly, 'b1') + 1e-9;
    expect(conflictSisters != conflictBrothers, isTrue);
    expect(
      conflictSisters,
      sisterAgeHolds,
      reason:
          'same canonical conflict resolution with or without other component',
    );

    final FamilyTree normalTree = l03NormalSiblingAgeTree();
    final TreeLayout normal = TreeLayout.compute(normalTree);
    expect(normal.stats.hardConstraintViolations, 0);
    expect(_centerX(normal, 'u1'), greaterThan(_centerX(normal, 'u2') + 1e-9));

    final TreeLayout reversed = TreeLayout.compute(_reverseTree(tree));
    _expectCoordinatesEqual(
      reversed,
      layout,
      reason: 'sister conflict reversed',
    );
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    _expectMirror(layout, ltr);
    final bool sisterAgeLtr = _centerX(ltr, 's2') > _centerX(ltr, 's1') + 1e-9;
    final bool brotherAgeLtr = _centerX(ltr, 'b1') > _centerX(ltr, 'b2') + 1e-9;
    expect(sisterAgeLtr != brotherAgeLtr, isTrue);
    expect(sisterAgeLtr, sisterAgeHolds);
  });

  test('raw order reference is measured before sibling-block grouping', () {
    final FamilyTree tree = l03RawReferenceTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(layout.stats.siblingSplits, 0);
    expect(layout.stats.hardConstraintViolations, 0);
    expect(layout.stats.parentRowViolations, 0);
    expect(
      layout.stats.initialWeightedCost,
      closeTo(2027.6470588235295, 1e-6),
      reason:
          'clean constraint-block raw order places the foreign child before '
          'the sibling block instead of the post-hoc grouping order',
    );
    expect(layout.stats.weightedCost, lessThan(500));
    expect(
      layout.stats.weightedCost,
      lessThanOrEqualTo(layout.stats.initialWeightedCost + 1e-6),
    );
    expect(
      layout.stats.initialCrossings,
      greaterThanOrEqualTo(layout.stats.crossings),
    );
    expect(_fullSiblingSplits(tree, layout), 0);

    final TreeLayout centered = TreeLayout.compute(
      tree,
      centerId: PersonId('s1'),
    );
    expect(
      centered.stats.proximityInversions,
      lessThanOrEqualTo(centered.stats.initialProximityInversions),
    );
    expect(centered.stats.siblingSplits, 0);
    expect(centered.stats.hardConstraintViolations, 0);

    final TreeLayout reversed = TreeLayout.compute(_reverseTree(tree));
    _expectCoordinatesEqual(reversed, layout, reason: 'raw reference reversed');
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    _expectMirror(layout, ltr);
  });
}
