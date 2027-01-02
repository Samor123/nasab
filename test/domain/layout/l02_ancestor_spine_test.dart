import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/l02_layout_fixtures.dart';
import '../../support/t05_layout_fixtures.dart';

class _SpineEdge {
  _SpineEdge({
    required this.childNode,
    required this.anchorX,
    required this.parentRow,
    required this.direct,
    required this.label,
  });

  final NodePosition childNode;
  final double anchorX;
  final int parentRow;
  final bool direct;
  final String label;

  double get deviation => (anchorX - childNode.bounds.centerX).abs();
  bool get violation => !direct || deviation > 1e-6;
}

class _SpineModel {
  _SpineModel(this.tree, this.layout);

  final FamilyTree tree;
  final TreeLayout layout;

  List<_SpineEdge> edges() {
    final List<_SpineEdge> result = <_SpineEdge>[];
    final PersonId? center = layout.centerId;
    if (center == null) {
      return result;
    }
    final NodePosition? centerNode = layout.centerOccurrenceId == null
        ? layout.primaryOccurrenceOf(center)
        : layout.registry.occurrenceById(layout.centerOccurrenceId!);
    if (centerNode == null) {
      return result;
    }
    final Set<String> seenEdges = <String>{};

    NodePosition? occurrenceInUnit(PersonId id, LayoutUnit unit) {
      for (final OccurrenceId occId in unit.occurrenceIds) {
        final NodePosition? node = layout.registry.occurrenceById(occId);
        if (node != null && node.personId == id) {
          return node;
        }
      }
      return null;
    }

    LayoutUnit? sharedPairUnit(PersonId first, PersonId second) {
      for (final LayoutUnit unit in layout.units) {
        final Set<PersonId> members = <PersonId>{
          for (final OccurrenceId id in unit.occurrenceIds)
            layout.registry.personOfOccurrence(id)!,
        };
        if (members.contains(first) && members.contains(second)) {
          return unit;
        }
      }
      return null;
    }

    double unitMidpoint(LayoutUnit unit) {
      double sum = 0;
      for (final OccurrenceId id in unit.occurrenceIds) {
        sum += layout.registry.occurrenceById(id)!.bounds.centerX;
      }
      return sum / unit.occurrenceIds.length;
    }

    void visit(PersonId personId, NodePosition childNode, Set<PersonId> path) {
      if (path.contains(personId)) {
        return;
      }
      final List<ParentLink> bio =
          tree.parentLinks
              .where(
                (ParentLink link) =>
                    link.childId == personId &&
                    link.establishesBiologicalLineage,
              )
              .toList()
            ..sort((ParentLink a, ParentLink b) {
              final int roleCmp = a.role.index.compareTo(b.role.index);
              return roleCmp != 0
                  ? roleCmp
                  : a.parentId.value.compareTo(b.parentId.value);
            });
      final ParentLink? father = bio
          .where((ParentLink link) => link.role == ParentRole.father)
          .firstOrNull;
      final ParentLink? mother = bio
          .where((ParentLink link) => link.role == ParentRole.mother)
          .firstOrNull;
      final List<PersonId> drawnParents = <PersonId>[
        if (father != null &&
            layout.primaryOccurrenceOf(father.parentId) != null)
          father.parentId,
        if (mother != null &&
            layout.primaryOccurrenceOf(mother.parentId) != null)
          mother.parentId,
      ];
      if (drawnParents.isEmpty) {
        return;
      }
      final Set<PersonId> nextPath = <PersonId>{...path, personId};
      if (drawnParents.length == 2) {
        final LayoutUnit? pair = sharedPairUnit(
          drawnParents[0],
          drawnParents[1],
        );
        if (pair != null) {
          final String key = '${childNode.occurrenceId.value}|PAIR:${pair.key}';
          if (seenEdges.add(key)) {
            result.add(
              _SpineEdge(
                childNode: childNode,
                anchorX: unitMidpoint(pair),
                parentRow: pair.generation,
                direct: pair.generation == childNode.generation - 1,
                label:
                    '${personId.value}->${drawnParents.map((PersonId p) => p.value).join('+')}',
              ),
            );
          }
          for (final PersonId parentId in drawnParents) {
            final NodePosition? occ =
                occurrenceInUnit(parentId, pair) ??
                layout.primaryOccurrenceOf(parentId);
            if (occ != null) {
              visit(parentId, occ, nextPath);
            }
          }
          return;
        }
      }
      for (final PersonId parentId in drawnParents) {
        final NodePosition? parentNode = layout.primaryOccurrenceOf(parentId);
        if (parentNode == null) {
          continue;
        }
        final LayoutUnit parentUnit = layout.units.firstWhere(
          (LayoutUnit unit) =>
              unit.occurrenceIds.contains(parentNode.occurrenceId),
        );
        final String key =
            '${childNode.occurrenceId.value}|OCC:${parentNode.occurrenceId.value}';
        if (seenEdges.add(key)) {
          result.add(
            _SpineEdge(
              childNode: childNode,
              anchorX: parentNode.bounds.centerX,
              parentRow: parentUnit.generation,
              direct: parentUnit.generation == childNode.generation - 1,
              label: '${personId.value}->${parentId.value}',
            ),
          );
        }
        visit(parentId, parentNode, nextPath);
      }
    }

    visit(center, centerNode, <PersonId>{});
    return result;
  }

  double get maxDeviation {
    final List<_SpineEdge> list = edges();
    if (list.isEmpty) {
      return 0;
    }
    return list
        .map((_SpineEdge edge) => edge.deviation)
        .reduce((double a, double b) => a > b ? a : b);
  }

  double get meanDeviation {
    final List<_SpineEdge> list = edges();
    if (list.isEmpty) {
      return 0;
    }
    return list
            .map((_SpineEdge edge) => edge.deviation)
            .reduce((double a, double b) => a + b) /
        list.length;
  }

  int get violations =>
      edges().where((_SpineEdge edge) => edge.violation).length;
}

void _expectSpineStatsMatch(FamilyTree tree, TreeLayout layout) {
  final _SpineModel model = _SpineModel(tree, layout);
  expect(
    layout.stats.ancestorAlignmentMax,
    closeTo(model.maxDeviation, 1e-5),
    reason: '${tree.id.value} ancestorAlignmentMax',
  );
  expect(
    layout.stats.ancestorAlignmentMean,
    closeTo(model.meanDeviation, 1e-5),
    reason: '${tree.id.value} ancestorAlignmentMean',
  );
  expect(
    layout.stats.ancestorAlignmentViolations,
    model.violations,
    reason: '${tree.id.value} ancestorAlignmentViolations',
  );
}

void _expectHardInvariants(TreeLayout layout, {String? reason}) {
  expect(layout.stats.hardConstraintViolations, 0, reason: reason);
  expect(layout.stats.parentRowViolations, 0, reason: reason);
  expect(layout.stats.siblingSplits, 0, reason: reason);
}

LayoutUnit _pairUnitOf(TreeLayout layout, String first, String second) {
  final Set<PersonId> wanted = <PersonId>{PersonId(first), PersonId(second)};
  return layout.units.firstWhere((LayoutUnit unit) {
    final Set<PersonId> members = <PersonId>{
      for (final OccurrenceId id in unit.occurrenceIds)
        layout.registry.personOfOccurrence(id)!,
    };
    return members.length == 2 && members.containsAll(wanted);
  });
}

double _unitMidpoint(TreeLayout layout, LayoutUnit unit) {
  double sum = 0;
  for (final OccurrenceId id in unit.occurrenceIds) {
    sum += layout.registry.occurrenceById(id)!.bounds.centerX;
  }
  return sum / unit.occurrenceIds.length;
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
);

void _expectLayoutCoordinatesEqual(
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

void main() {
  test('complaint tree removes global side barrier and aligns direct spine to geometric minimum', () {
    final FamilyTree tree = l02ComplaintTree();
    final TreeLayout layout = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
    );
    final _SpineModel model = _SpineModel(tree, layout);
    expect(model.edges(), hasLength(8));
    _expectSpineStatsMatch(tree, layout);
    expect(layout.stats.ancestorAlignmentMax, lessThanOrEqualTo(80 + 1e-3));
    expect(layout.stats.ancestorAlignmentMean, lessThanOrEqualTo(60 + 1e-3));
    expect(layout.stats.ancestorAlignmentViolations, lessThanOrEqualTo(6));
    expect(
      layout.stats.ancestorOrderCycleBreaks,
      0,
      reason: 'local branch order must not need cycle breaks here',
    );
    _expectHardInvariants(layout, reason: 'complaint tree');

    // Direct maternal grandparents stay left of direct paternal
    // grandparents and no collateral unit may sit between them.
    final LayoutUnit maternal = _pairUnitOf(layout, 'mgf', 'mgm');
    final LayoutUnit paternal = _pairUnitOf(layout, 'pgf', 'pgm');
    expect(maternal.generation, paternal.generation);
    final double maternalX = _unitMidpoint(layout, maternal);
    final double paternalX = _unitMidpoint(layout, paternal);
    expect(maternalX, lessThan(paternalX));
    final List<double> between =
        <double>[
              for (final LayoutUnit unit in layout.units)
                if (unit.generation == maternal.generation &&
                    unit.key != maternal.key &&
                    unit.key != paternal.key)
                  _unitMidpoint(layout, unit),
            ]
            .where((double x) => x > maternalX + 1e-6 && x < paternalX - 1e-6)
            .toList();
    expect(between, isEmpty, reason: 'collaterals between direct ancestors');
    expect(layout.stats.parentRowViolations, 0);
    expect(layout.stats.weightedCost, greaterThanOrEqualTo(0));
  });

  test(
    'layout without center keeps legacy contracts and zero ancestor stats',
    () {
      for (final FamilyTree tree in <FamilyTree>[
        l02ComplaintTree(),
        ownerPhoneScenarioTree(),
        ownerInLawScenarioTree(),
      ]) {
        final TreeLayout layout = TreeLayout.compute(tree);
        expect(layout.centerId, isNull);
        expect(layout.centerOccurrenceId, isNull);
        expect(layout.stats.ancestorAlignmentViolations, 0);
        expect(layout.stats.ancestorAlignmentMax, 0);
        expect(layout.stats.ancestorAlignmentMean, 0);
        expect(layout.stats.ancestorOrderCycleBreaks, 0);
        _expectHardInvariants(layout, reason: '${tree.id.value} no center');
      }
    },
  );

  test('E1 ownerPhone and ownerInLaw keep geometric minimum 80/40 alignment and centering', () {
    for (final FamilyTree tree in <FamilyTree>[
      ownerPhoneScenarioTree(),
      ownerInLawScenarioTree(),
    ]) {
      final TreeLayout layout = TreeLayout.compute(
        tree,
        centerId: PersonId('me'),
      );
      final _SpineModel model = _SpineModel(tree, layout);
      expect(model.edges(), hasLength(2));
      _expectSpineStatsMatch(tree, layout);
      expect(
        layout.stats.ancestorAlignmentMax,
        lessThanOrEqualTo(80 + 1e-3),
        reason: '${tree.id.value} alignment max',
      );
      expect(
        layout.stats.ancestorAlignmentMean,
        lessThanOrEqualTo(40 + 1e-3),
        reason: '${tree.id.value} alignment mean',
      );
      expect(layout.stats.ancestorAlignmentViolations, lessThanOrEqualTo(1));
      expect(
        layout.stats.centeringMax,
        lessThanOrEqualTo(80 + 1e-3),
        reason: '${tree.id.value} centering max',
      );
      expect(
        layout.stats.centeringMean,
        lessThanOrEqualTo(40 + 1e-3),
        reason: '${tree.id.value} centering mean',
      );
      _expectHardInvariants(layout, reason: tree.id.value);
    }
  });

  test('single spine aligns exactly to the child card rather than the couple midpoint', () {
    final FamilyTree tree = l02SingleSpineTree();
    final TreeLayout layout = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
    );
    final _SpineModel model = _SpineModel(tree, layout);
    expect(model.edges(), hasLength(3));
    _expectSpineStatsMatch(tree, layout);
    expect(layout.stats.ancestorAlignmentMax, lessThanOrEqualTo(1e-6));
    expect(layout.stats.ancestorAlignmentMean, lessThanOrEqualTo(1e-6));
    expect(layout.stats.ancestorAlignmentViolations, 0);
    final NodePosition meNode = layout.primaryOccurrenceOf(PersonId('me'))!;
    final NodePosition spouseNode = layout.primaryOccurrenceOf(
      PersonId('spouse'),
    )!;
    final NodePosition p1Node = layout.primaryOccurrenceOf(PersonId('p1'))!;
    final double unitMidpoint =
        (meNode.bounds.centerX + spouseNode.bounds.centerX) / 2;
    expect(p1Node.bounds.centerX, closeTo(meNode.bounds.centerX, 1e-6));
    expect(
      (p1Node.bounds.centerX - unitMidpoint).abs(),
      greaterThan(1),
      reason: 'alignment must target me card, not the couple midpoint',
    );
    _expectHardInvariants(layout, reason: 'single spine');
  });

  test(
    'unknown-sex parents follow actual card position and mirror exactly',
    () {
      final FamilyTree tree = l02UnknownSexParentsTree();
      final TreeLayout rtl = TreeLayout.compute(tree, centerId: PersonId('me'));
      final _SpineModel model = _SpineModel(tree, rtl);
      expect(model.edges(), hasLength(3));
      _expectSpineStatsMatch(tree, rtl);
      expect(rtl.stats.ancestorAlignmentMax, lessThanOrEqualTo(80 + 1e-3));
      expect(
        rtl.stats.ancestorAlignmentMean,
        lessThanOrEqualTo(160 / 3 + 1e-3),
      );
      expect(rtl.stats.ancestorAlignmentViolations, lessThanOrEqualTo(2));
      final LayoutUnit aParents = _pairUnitOf(rtl, 'af', 'am');
      final LayoutUnit zParents = _pairUnitOf(rtl, 'zf', 'zm');
      expect(
        _unitMidpoint(rtl, aParents),
        lessThan(_unitMidpoint(rtl, zParents)),
        reason: 'mother a is trailing (left) and her parents lead in RTL',
      );
      final TreeLayout ltr = TreeLayout.compute(
        tree,
        centerId: PersonId('me'),
        direction: LayoutDirection.ltr,
      );
      expect(
        _unitMidpoint(ltr, aParents),
        greaterThan(_unitMidpoint(ltr, zParents)),
      );
      _expectSpineStatsMatch(tree, ltr);
      expect(
        ltr.stats.ancestorAlignmentMax,
        closeTo(rtl.stats.ancestorAlignmentMax, 1e-6),
      );
      _expectHardInvariants(rtl, reason: 'unknown sex rtl');
      _expectHardInvariants(ltr, reason: 'unknown sex ltr');
    },
  );

  test('role and card-order conflict records ancestor order cycle break and keeps P2a', () {
    final FamilyTree tree = l02RoleCardConflictTree();
    final TreeLayout layout = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
    );
    final _SpineModel model = _SpineModel(tree, layout);
    expect(model.edges(), hasLength(3));
    _expectSpineStatsMatch(tree, layout);
    expect(layout.stats.ancestorOrderCycleBreaks, greaterThanOrEqualTo(1));
    final LayoutUnit aParents = _pairUnitOf(layout, 'af', 'am');
    final LayoutUnit zParents = _pairUnitOf(layout, 'zf', 'zm');
    // P2a is role-based: the mother's (z) branch leads (left in RTL).
    expect(
      _unitMidpoint(layout, zParents),
      lessThan(_unitMidpoint(layout, aParents)),
    );
    _expectHardInvariants(layout, reason: 'role/card conflict');
  });

  test('repeated center aligns parents to the selected occurrence and never freezes previous', () {
    final FamilyTree tree = l02RepeatedCenterTree();
    final TreeLayout base = TreeLayout.compute(tree, centerId: PersonId('me'));
    final List<NodePosition> occurrences = base.occurrencesOf(PersonId('me'));
    expect(occurrences.length, 2);
    final OccurrenceId firstId = occurrences[0].occurrenceId;
    final OccurrenceId secondId = occurrences[1].occurrenceId;
    final TreeLayout freshFirst = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
      centerOccurrenceId: firstId,
    );
    final TreeLayout freshSecond = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
      centerOccurrenceId: secondId,
    );
    final List<double> parentAnchors = <double>[];
    for (final TreeLayout layout in <TreeLayout>[freshFirst, freshSecond]) {
      final _SpineModel model = _SpineModel(tree, layout);
      expect(model.edges(), hasLength(1));
      _expectSpineStatsMatch(tree, layout);
      expect(layout.stats.ancestorAlignmentMax, lessThanOrEqualTo(1e-6));
      expect(layout.stats.ancestorAlignmentMean, lessThanOrEqualTo(1e-6));
      expect(layout.stats.ancestorAlignmentViolations, 0);
      final LayoutUnit parents = _pairUnitOf(layout, 'father', 'mother');
      final double anchor = _unitMidpoint(layout, parents);
      final NodePosition centerNode = layout.registry.occurrenceById(
        layout.centerOccurrenceId!,
      )!;
      expect(anchor, closeTo(centerNode.bounds.centerX, 1e-6));
      parentAnchors.add(anchor);
      _expectHardInvariants(layout, reason: 'repeated center');
    }
    expect(
      (parentAnchors[0] - parentAnchors[1]).abs(),
      greaterThan(1),
      reason: 'selected occurrence card must move the alignment anchor',
    );
    final TreeLayout afterSwitch = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
      centerOccurrenceId: secondId,
      previous: freshFirst,
    );
    expect(identical(afterSwitch, freshFirst), isFalse);
    _expectLayoutCoordinatesEqual(
      afterSwitch,
      freshSecond,
      reason: 'center occurrence switch must equal a fresh layout',
    );
    final TreeLayout afterBack = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
      centerOccurrenceId: firstId,
      previous: afterSwitch,
    );
    _expectLayoutCoordinatesEqual(
      afterBack,
      freshFirst,
      reason: 'center occurrence switch back must equal a fresh layout',
    );
  });

  test('non-biological links and claims stay drawn without entering the spine or creating unions', () {
    final FamilyTree tree = l02NonBiologicalTree();
    final TreeLayout layout = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
    );
    final _SpineModel model = _SpineModel(tree, layout);
    expect(model.edges(), hasLength(2));
    _expectSpineStatsMatch(tree, layout);
    expect(layout.nodes, hasLength(tree.people.length));
    expect(layout.parentChildEdges.length, tree.parentLinks.length);
    expect(layout.unionEdges, isEmpty);
    _expectHardInvariants(layout, reason: 'non-biological');

    // Single biological parent in a unit with a step-parent anchors to the
    // parent card itself, never the unit midpoint.
    final FamilyTree stepTree = l02StepParentTree();
    final TreeLayout stepLayout = TreeLayout.compute(
      stepTree,
      centerId: PersonId('me'),
    );
    expect(_SpineModel(stepTree, stepLayout).edges(), hasLength(1));
    _expectSpineStatsMatch(stepTree, stepLayout);
    expect(stepLayout.stats.ancestorAlignmentMax, lessThanOrEqualTo(1e-6));
    expect(stepLayout.stats.ancestorAlignmentViolations, 0);
    final NodePosition meNode = stepLayout.primaryOccurrenceOf(PersonId('me'))!;
    final NodePosition motherNode = stepLayout.primaryOccurrenceOf(
      PersonId('mother'),
    )!;
    final NodePosition stepNode = stepLayout.primaryOccurrenceOf(
      PersonId('stepfather'),
    )!;
    final double unitMid =
        (motherNode.bounds.centerX + stepNode.bounds.centerX) / 2;
    expect(motherNode.bounds.centerX, closeTo(meNode.bounds.centerX, 1e-6));
    expect((motherNode.bounds.centerX - unitMid).abs(), greaterThan(1));

    final FamilyTree fosterOnly = l02FosterOnlyTree();
    final TreeLayout fosterLayout = TreeLayout.compute(
      fosterOnly,
      centerId: PersonId('me'),
    );
    expect(_SpineModel(fosterOnly, fosterLayout).edges(), isEmpty);
    expect(_SpineModel(fosterOnly, fosterLayout).violations, 0);
    expect(fosterLayout.stats.ancestorAlignmentViolations, 0);
    expect(fosterLayout.stats.ancestorAlignmentMax, 0);
    expect(fosterLayout.stats.ancestorAlignmentMean, 0);
    expect(fosterLayout.parentChildEdges.length, 1);
    expect(fosterLayout.unionEdges, isEmpty);
  });

  test('center change recomputes deterministically without freezing previous geometry', () {
    final FamilyTree tree = l02ComplaintTree();
    final TreeLayout freshA = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
    );
    final TreeLayout freshB = TreeLayout.compute(
      tree,
      centerId: PersonId('wife'),
    );
    expect(freshA.stats.ancestorAlignmentMax, greaterThan(0));
    expect(freshB.stats.ancestorAlignmentViolations, 0);
    expect(freshB.stats.ancestorAlignmentMax, 0);
    final TreeLayout afterAB = TreeLayout.compute(
      tree,
      centerId: PersonId('wife'),
      previous: freshA,
    );
    expect(identical(afterAB, freshA), isFalse);
    _expectLayoutCoordinatesEqual(
      afterAB,
      freshB,
      reason: 'A->B must equal fresh B',
    );
    expect(
      afterAB.stats.ancestorAlignmentMax,
      closeTo(freshB.stats.ancestorAlignmentMax, 1e-9),
    );
    expect(
      afterAB.stats.ancestorAlignmentMean,
      closeTo(freshB.stats.ancestorAlignmentMean, 1e-9),
    );
    final TreeLayout afterABA = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
      previous: afterAB,
    );
    _expectLayoutCoordinatesEqual(
      afterABA,
      freshA,
      reason: 'A->B->A must equal fresh A',
    );
    // Coordinates genuinely move between the two centers, not just ranks.
    double maxShift = 0;
    for (final NodePosition node in freshA.nodes) {
      final NodePosition other = freshB.registry.occurrenceById(
        node.occurrenceId,
      )!;
      final double shift = (node.bounds.centerX - other.bounds.centerX).abs();
      if (shift > maxShift) {
        maxShift = shift;
      }
    }
    expect(maxShift, greaterThan(1));
    _expectHardInvariants(afterAB, reason: 'center change');
  });

  test('RTL and LTR are exact mirrors with equal stats and reverse input order is deterministic', () {
    for (final FamilyTree tree in <FamilyTree>[
      l02ComplaintTree(),
      l02SingleSpineTree(),
      l02UnknownSexParentsTree(),
      l02NonBiologicalTree(),
    ]) {
      final TreeLayout rtl = TreeLayout.compute(tree, centerId: PersonId('me'));
      final TreeLayout ltr = TreeLayout.compute(
        tree,
        centerId: PersonId('me'),
        direction: LayoutDirection.ltr,
      );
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
      expect(
        ltr.stats.ancestorAlignmentMax,
        closeTo(rtl.stats.ancestorAlignmentMax, 1e-6),
      );
      expect(
        ltr.stats.ancestorAlignmentMean,
        closeTo(rtl.stats.ancestorAlignmentMean, 1e-6),
      );
      expect(
        ltr.stats.ancestorAlignmentViolations,
        rtl.stats.ancestorAlignmentViolations,
      );
      expect(
        ltr.stats.ancestorOrderCycleBreaks,
        rtl.stats.ancestorOrderCycleBreaks,
      );
      expect(ltr.stats.proximityInversions, rtl.stats.proximityInversions);
      expect(ltr.stats.crossings, rtl.stats.crossings);
      _expectHardInvariants(ltr, reason: '${tree.id.value} ltr');

      final TreeLayout reversed = TreeLayout.compute(
        _reverseTree(tree),
        centerId: PersonId('me'),
      );
      _expectLayoutCoordinatesEqual(
        reversed,
        rtl,
        reason: '${tree.id.value} reversed input',
      );
      expect(
        reversed.stats.ancestorAlignmentMax,
        closeTo(rtl.stats.ancestorAlignmentMax, 1e-9),
      );
    }
    final TreeLayout complaintRtl = TreeLayout.compute(
      l02ComplaintTree(),
      centerId: PersonId('me'),
    );
    final TreeLayout complaintLtr = TreeLayout.compute(
      l02ComplaintTree(),
      centerId: PersonId('me'),
      direction: LayoutDirection.ltr,
    );
    expect(
      _unitMidpoint(complaintLtr, _pairUnitOf(complaintLtr, 'mgf', 'mgm')),
      greaterThan(
        _unitMidpoint(complaintLtr, _pairUnitOf(complaintLtr, 'pgf', 'pgm')),
      ),
    );
    expect(
      _unitMidpoint(complaintRtl, _pairUnitOf(complaintRtl, 'mgf', 'mgm')),
      lessThan(
        _unitMidpoint(complaintRtl, _pairUnitOf(complaintRtl, 'pgf', 'pgm')),
      ),
    );
  });

  test('thousand-person branching family uses >500 path, aligns and switches deterministically', () {
    final ({FamilyTree tree, PersonId centerId, PersonId otherCenterId})
    fixture = l02ThousandPersonTree();
    final FamilyTree tree = fixture.tree;
    final TreeLayout layout = TreeLayout.compute(
      tree,
      centerId: fixture.centerId,
    );
    expect(tree.people, hasLength(1000));
    expect(layout.units.length, greaterThan(500));
    expect(layout.generationCount, 200);
    _expectSpineStatsMatch(tree, layout);
    expect(layout.stats.ancestorAlignmentMax, lessThanOrEqualTo(1e-6));
    expect(layout.stats.ancestorAlignmentViolations, 0);
    expect(layout.stats.ancestorOrderCycleBreaks, 0);
    _expectHardInvariants(layout, reason: 'thousand person');
    final TreeLayout freshOther = TreeLayout.compute(
      tree,
      centerId: fixture.otherCenterId,
    );
    final TreeLayout switched = TreeLayout.compute(
      tree,
      centerId: fixture.otherCenterId,
      previous: layout,
    );
    _expectLayoutCoordinatesEqual(
      switched,
      freshOther,
      reason: 'thousand center switch',
    );
    final List<int> switchTimes = <int>[];
    TreeLayout current = layout;
    for (int i = 0; i < 5; i++) {
      final Stopwatch watch = Stopwatch()..start();
      current = TreeLayout.compute(
        tree,
        centerId: i.isEven ? fixture.otherCenterId : fixture.centerId,
        previous: current,
      );
      watch.stop();
      switchTimes.add(watch.elapsedMicroseconds);
    }
    switchTimes.sort();
    expect(
      switchTimes[2] / 1000,
      lessThanOrEqualTo(1000),
      reason: 'host proxy median ${switchTimes[2] / 1000}ms',
    );
  });

  test('large >500 unit tree still runs ancestor alignment and stays deterministic', () {
    final FamilyTree tree = l02LargeSpineTree();
    final TreeLayout layout = TreeLayout.compute(
      tree,
      centerId: PersonId('p310'),
    );
    expect(layout.units.length, greaterThan(500));
    final _SpineModel model = _SpineModel(tree, layout);
    expect(model.edges(), hasLength(310));
    _expectSpineStatsMatch(tree, layout);
    expect(layout.stats.ancestorAlignmentMax, lessThanOrEqualTo(1e-6));
    expect(layout.stats.ancestorAlignmentMean, lessThanOrEqualTo(1e-6));
    expect(layout.stats.ancestorAlignmentViolations, 0);
    _expectHardInvariants(layout, reason: 'large spine');
    final TreeLayout freshOther = TreeLayout.compute(
      tree,
      centerId: PersonId('p300'),
    );
    final TreeLayout switched = TreeLayout.compute(
      tree,
      centerId: PersonId('p300'),
      previous: layout,
    );
    _expectLayoutCoordinatesEqual(
      switched,
      freshOther,
      reason: 'large center switch',
    );
  });
}
