import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';
import '../../support/t05_layout_fixtures.dart';

FamilyTree _reversed(FamilyTree tree) => FamilyTree.fromIllustrativeParts(
  id: tree.id,
  name: tree.name,
  ownerId: tree.ownerId,
  people: tree.people.reversed.toList(),
  parentLinks: tree.parentLinks.reversed.toList(),
  unions: tree.unions.reversed.toList(),
  claims: tree.claims.reversed.toList(),
  duplicateSuspicions: tree.duplicateSuspicions.reversed.toList(),
);

NodePosition _primary(TreeLayout layout, String id) =>
    layout.primaryOccurrenceOf(PersonId(id))!;

double _centerX(TreeLayout layout, String id) =>
    _primary(layout, id).bounds.centerX;

double _unitCenter(TreeLayout layout, String a, String b) {
  final NodePosition first = _primary(layout, a);
  final NodePosition second = _primary(layout, b);
  expect(first.generation, second.generation, reason: '$a/$b couple row');
  final double left = math.min(first.bounds.left, second.bounds.left);
  final double right = math.max(first.bounds.right, second.bounds.right);
  return (left + right) / 2;
}

void _expectNoOverlap(TreeLayout layout) {
  for (int i = 0; i < layout.nodes.length; i++) {
    for (int j = i + 1; j < layout.nodes.length; j++) {
      expect(
        layout.nodes[i].bounds.overlaps(layout.nodes[j].bounds),
        isFalse,
        reason:
            '${layout.nodes[i].occurrenceId.value} overlaps '
            '${layout.nodes[j].occurrenceId.value}',
      );
    }
  }
}

void _expectParentRowInvariant(FamilyTree tree, TreeLayout layout) {
  for (final ParentLink link in tree.parentLinks) {
    final List<NodePosition> parentOccurrences = layout.occurrencesOf(
      link.parentId,
    );
    final List<NodePosition> childOccurrences = layout.occurrencesOf(
      link.childId,
    );
    expect(parentOccurrences, isNotEmpty);
    expect(childOccurrences, isNotEmpty);
    final int maxParentGeneration = parentOccurrences
        .map((NodePosition node) => node.generation)
        .reduce(math.max);
    final int minChildGeneration = childOccurrences
        .map((NodePosition node) => node.generation)
        .reduce(math.min);
    expect(
      maxParentGeneration,
      lessThan(minChildGeneration),
      reason:
          'parent ${link.parentId.value} in child ${link.childId.value} row',
    );
  }
  expect(layout.stats.parentRowViolations, 0);
}

void _expectRoutesOrthogonalAndInside(TreeLayout layout) {
  for (final edge in layout.edges) {
    for (final LayoutPoint point in edge.points) {
      expect(point.isFinite, isTrue);
      expect(point.x, greaterThanOrEqualTo(0));
      expect(point.y, greaterThanOrEqualTo(0));
      expect(point.x, lessThanOrEqualTo(layout.canvasWidth));
      expect(point.y, lessThanOrEqualTo(layout.canvasHeight));
    }
    for (int i = 1; i < edge.points.length; i++) {
      final LayoutPoint a = edge.points[i - 1];
      final LayoutPoint b = edge.points[i];
      expect(
        (a.x - b.x).abs() < 1e-9 || (a.y - b.y).abs() < 1e-9,
        isTrue,
        reason: 'edge ${edge.id.value} must be orthogonal',
      );
    }
  }
}

void main() {
  test(
    'default metrics are 136x76 with rtl direction and stats are exposed',
    () {
      const TreeLayoutMetrics metrics = TreeLayoutMetrics();
      expect(metrics.cardWidth, 136);
      expect(metrics.cardHeight, 76);
      expect(metrics.coupleGap, 16);
      expect(metrics.unitGap, 24);
      expect(metrics.rowGap, 56);
      expect(metrics.padding, 24);
      expect(metrics.direction, LayoutDirection.rtl);

      final TreeLayout layout = TreeLayout.compute(ownerCoreScenarioTree());
      expect(layout.stats.parentRowViolations, 0);
      expect(layout.stats.hardConstraintViolations, 0);
      expect(layout.stats.siblingSplits, 0);
      expect(layout.units, isNotEmpty);
      expect(
        layout.nodes.every(
          (NodePosition n) => n.bounds.width == 136 && n.bounds.height == 76,
        ),
        isTrue,
      );
    },
  );

  test('husband is to the right of wife in Arabic and mirrored in English', () {
    final FamilyTree tree = ownerCoreScenarioTree();
    final TreeLayout rtl = TreeLayout.compute(tree);
    expect(_centerX(rtl, 'father'), greaterThan(_centerX(rtl, 'mother')));
    expect(_centerX(rtl, 'me'), greaterThan(_centerX(rtl, 'wife')));

    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    expect(_centerX(ltr, 'father'), lessThan(_centerX(ltr, 'mother')));
    expect(_centerX(ltr, 'me'), lessThan(_centerX(ltr, 'wife')));
    // Exact horizontal mirror of RTL geometry.
    for (final NodePosition node in rtl.nodes) {
      final NodePosition mirrored = ltr.registry.occurrenceById(
        node.occurrenceId,
      )!;
      expect(
        mirrored.bounds.left + node.bounds.right,
        closeTo(rtl.canvasWidth, 1e-6),
      );
    }
  });

  test(
    'older siblings lead: older to the right in Arabic, no invented ages',
    () {
      final TreeLayout layout = TreeLayout.compute(siblingAgeTree());
      expect(
        _centerX(layout, 'older'),
        greaterThan(_centerX(layout, 'middle')),
      );
      expect(
        _centerX(layout, 'middle'),
        greaterThan(_centerX(layout, 'younger')),
      );
      expect(layout.stats.siblingSplits, 0);
      // Same-year and unknown-date siblings stay deterministic and comparable
      // only through explicit dates (never invented month/day).
      final TreeLayout reversed = TreeLayout.compute(
        _reversed(siblingAgeTree()),
      );
      expect(
        reversed.nodes.map((NodePosition n) => n.bounds),
        layout.nodes.map((NodePosition n) => n.bounds),
      );
      // The two same-year children have no definite order from dates alone.
      expect(
        (_primary(layout, 'sameYearA').generation),
        _primary(layout, 'sameYearB').generation,
      );
    },
  );

  test('paternal relatives lead maternal relatives and children center under parents', () {
    final TreeLayout layout = TreeLayout.compute(paternalMaternalTree());
    // Grandparent row: paternal grandparents lead (right).
    expect(
      _unitCenter(layout, 'pgf', 'pgm'),
      greaterThan(_unitCenter(layout, 'mgf', 'mgm')),
    );
    // Parents row: paternal uncle right of couple, maternal aunt left.
    final double couple = _unitCenter(layout, 'father', 'mother');
    expect(_centerX(layout, 'paternalUncle'), greaterThan(couple));
    expect(_centerX(layout, 'maternalAunt'), lessThan(couple));
    expect(layout.stats.siblingSplits, 0);
    expect(layout.stats.hardConstraintViolations, 0);

    final TreeLayout core = TreeLayout.compute(ownerCoreScenarioTree());
    expect(core.stats.centeringMax, lessThanOrEqualTo(0.1 * 136));
    expect(core.stats.centeringMean, lessThanOrEqualTo(0.1 * 136));
    expect(core.stats.siblingSplits, 0);
    _expectNoOverlap(core);
    _expectParentRowInvariant(ownerCoreScenarioTree(), core);
    _expectRoutesOrthogonalAndInside(core);
  });

  test('single parent and single child center exactly under the parent', () {
    final FamilyTree tree = testTree(
      id: 'single-parent-center',
      people: <Person>[
        testPerson('father', sex: PersonSex.male),
        testPerson('child', sex: PersonSex.male),
      ],
      parentLinks: <ParentLink>[fatherLink('father', 'child')],
    );
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(
      _centerX(layout, 'child'),
      closeTo(_centerX(layout, 'father'), 1e-6),
    );
    expect(layout.stats.centeringMax, lessThanOrEqualTo(1e-6));
    expect(layout.stats.siblingSplits, 0);
  });

  test('cross-generation marriage never draws a parent in a child row and isolates its component', () {
    final FamilyTree tree = crossGenWithChildrenTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    _expectParentRowInvariant(tree, layout);
    _expectNoOverlap(layout);
    _expectRoutesOrthogonalAndInside(layout);
    for (final NodePosition uncle in layout.occurrencesOf(PersonId('uncle'))) {
      for (final NodePosition child in layout.occurrencesOf(
        PersonId('peerChild'),
      )) {
        expect(uncle.generation, lessThan(child.generation));
      }
      for (final NodePosition child in layout.occurrencesOf(
        PersonId('crossChild'),
      )) {
        expect(uncle.generation, lessThan(child.generation));
      }
    }
    // Both unions stay in one row and repeat the uncle's identity.
    expect(layout.isRepeated(PersonId('uncle')), isTrue);
    expect(layout.occurrencesOf(PersonId('uncle')).length, 2);
    final TreeLayout reversed = TreeLayout.compute(_reversed(tree));
    expect(reversed.nodes, layout.nodes);
    expect(reversed.edges, layout.edges);

    // The isolated component with a cross-generation child does not change
    // rows of the separate ordinary family component.
    final FamilyTree isolated = isolatedCrossGenTree();
    final TreeLayout isolatedLayout = TreeLayout.compute(isolated);
    _expectParentRowInvariant(isolated, isolatedLayout);
    expect(_primary(isolatedLayout, 'otherFather').generation, 0);
    expect(_primary(isolatedLayout, 'otherMother').generation, 0);
    expect(_primary(isolatedLayout, 'otherChild').generation, 1);
  });

  test(
    'claims shift whole components even when another component fell back',
    () {
      final FamilyTree tree = testTree(
        id: 'claim-isolation',
        people: <Person>[
          testPerson('gf', sex: PersonSex.male),
          testPerson('mother', sex: PersonSex.female),
          testPerson('uncle', sex: PersonSex.male),
          testPerson('niece', sex: PersonSex.female),
          testPerson('p', sex: PersonSex.male),
          testPerson('x', sex: PersonSex.male),
          testPerson('y', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('gf', 'uncle'),
          fatherLink('gf', 'mother'),
          motherLink('mother', 'niece'),
          fatherLink('p', 'x'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'uncle', 'niece')],
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'x',
            relativeId: 'y',
            relation: ClaimRelation.sisterUnspecified,
          ),
        ],
      );
      final TreeLayout layout = TreeLayout.compute(tree);
      expect(_primary(layout, 'p').generation, 0);
      expect(_primary(layout, 'x').generation, 1);
      expect(_primary(layout, 'y').generation, 1);
      _expectParentRowInvariant(tree, layout);

      final FamilyTree withoutClaim = FamilyTree.fromIllustrativeParts(
        id: tree.id,
        name: tree.name,
        people: tree.people,
        parentLinks: tree.parentLinks,
        unions: tree.unions,
      );
      final TreeLayout baseline = TreeLayout.compute(withoutClaim);
      expect(_primary(baseline, 'y').generation, 0);
      expect(
        _primary(baseline, 'gf').generation,
        _primary(layout, 'gf').generation,
      );
      expect(
        _primary(baseline, 'niece').generation,
        _primary(layout, 'niece').generation,
      );
    },
  );

  test('one parent edge per ParentLink targets the child home occurrence', () {
    final FamilyTree tree = multiMarriageTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(layout.parentChildEdges.length, tree.parentLinks.length);
    for (final ParentChildEdgeRoute route in layout.parentChildEdges) {
      final NodePosition child = layout.registry.occurrenceById(
        route.childOccurrenceId,
      )!;
      expect(child.isPrimary, isTrue);
      expect(route.end, child.bounds.topCenter);
    }
    // Repeated child f1 has two units but only one home occurrence receives
    // parent links; both identities stay unified in the registry.
    expect(layout.occurrenceCountOf(PersonId('f1')), 2);
    expect(layout.parentChildEdges.length, 13);
  });

  test(
    'stable occurrence ids survive unrelated unit insertion and removal',
    () {
      final FamilyTree base = ownerCoreScenarioTree();
      final TreeLayout before = TreeLayout.compute(base);
      final Map<String, String> beforeKeys = <String, String>{
        for (final NodePosition node in before.nodes)
          node.personId.value: node.occurrenceId.value,
      };
      final FamilyTree withExtra = FamilyTree.fromIllustrativeParts(
        id: base.id,
        name: base.name,
        ownerId: base.ownerId,
        people: <Person>[
          ...base.people,
          testPerson('aaa_extra', sex: PersonSex.male, name: 'زائد'),
        ],
        parentLinks: base.parentLinks,
        unions: base.unions,
      );
      final TreeLayout after = TreeLayout.compute(withExtra);
      for (final MapEntry<String, String> entry in beforeKeys.entries) {
        expect(
          after.registry
              .occurrenceById(OccurrenceId(entry.value))
              ?.personId
              .value,
          entry.key,
          reason: 'occurrence id changed for ${entry.key}',
        );
      }
    },
  );

  test('sibling buses use union midpoints, bounded lanes and rounded geometry data', () {
    final TreeLayout layout = TreeLayout.compute(paternalMaternalTree());
    final Set<double> laneYs = <double>{};
    for (final ParentChildEdgeRoute route in layout.parentChildEdges) {
      final NodePosition child = layout.registry.occurrenceById(
        route.childOccurrenceId,
      )!;
      expect(route.end, child.bounds.topCenter);
      if (route.points.length > 2) {
        // Horizontal bus segment between vertical risers.
        final LayoutPoint busStart = route.points[1];
        final LayoutPoint busEnd = route.points[2];
        expect(busStart.y, closeTo(busEnd.y, 1e-9));
        laneYs.add(busStart.y);
      }
    }
    expect(laneYs, isNotEmpty);
    final UnionEdgeRoute union = layout.unionEdges.singleWhere(
      (UnionEdgeRoute route) => route.union.id.value == 'u-parents',
    );
    expect(union.midpoint, isNotNull);
    final NodePosition father = _primary(layout, 'father');
    final NodePosition mother = _primary(layout, 'mother');
    final double expectedMidX =
        (father.bounds.left < mother.bounds.left
            ? father.bounds.right
            : mother.bounds.right) +
        layout.metrics.coupleGap / 2;
    expect(union.midpoint!.x, closeTo(expectedMidX, 1e-6));
    expect(union.isEnded, isFalse);
    // At least one child route starts at the union midpoint.
    expect(
      layout.parentChildEdges.any(
        (ParentChildEdgeRoute route) =>
            route.start.x == union.midpoint!.x &&
            route.start.y == union.midpoint!.y,
      ),
      isTrue,
    );
  });

  test('union ended semantics distinguish ended states', () {
    final FamilyTree tree = testTree(
      id: 'unions-states',
      people: <Person>[
        testPerson('a', sex: PersonSex.male),
        testPerson('b', sex: PersonSex.female),
      ],
      unions: <UnionPeriod>[
        testUnion('u1', 'a', 'b', state: UnionState.irrevocablyDivorced),
      ],
    );
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(layout.unionEdges.single.isEnded, isTrue);
    expect(layout.unionEdges.single.midpoint, isNotNull);
  });

  test('compatibility: base and affinity fixtures layout cleanly in both input orders', () {
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    for (final String id in <String>['base', 'affinity', 'unknown']) {
      final FamilyTree tree = domainTreeFromFixture(dataset.treeById(id)!);
      final TreeLayout forward = TreeLayout.compute(tree);
      final TreeLayout backward = TreeLayout.compute(_reversed(tree));
      expect(backward.nodes, forward.nodes, reason: id);
      expect(backward.edges, forward.edges, reason: id);
      _expectNoOverlap(forward);
      _expectParentRowInvariant(tree, forward);
      _expectRoutesOrthogonalAndInside(forward);
      expect(forward.stats.siblingSplits, 0, reason: id);
      expect(forward.stats.hardConstraintViolations, 0, reason: id);
    }
    final FamilyTree base = domainTreeFromFixture(dataset.treeById('base')!);
    final TreeLayout layout = TreeLayout.compute(base);
    expect(layout.stats.crossings, 0);
    expect(layout.generationCount, 3);
    expect(layout.registry.distinctPersonCount, base.people.length);
    expect(layout.parentChildEdges.length, base.parentLinks.length);
  });
}
