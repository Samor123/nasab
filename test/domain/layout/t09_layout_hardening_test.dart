import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/kinship_builders.dart';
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

FamilyTree _cycleTree() => testTree(
  id: 't09-unit-cycle',
  people: <Person>[
    testPerson('a', sex: PersonSex.male, name: 'أ'),
    testPerson('b', sex: PersonSex.female, name: 'ب'),
    testPerson('c', sex: PersonSex.male, name: 'ج'),
    testPerson('d', sex: PersonSex.female, name: 'د'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-ab', 'a', 'b'),
    testUnion('u-cd', 'c', 'd'),
  ],
  parentLinks: <ParentLink>[fatherLink('a', 'c'), fatherLink('d', 'b')],
);

FamilyTree _primaryParentSideTree() => testTree(
  id: 't09-primary-parent-side',
  people: <Person>[
    testPerson('kid', sex: PersonSex.male, name: 'ابن'),
    testPerson('mother', sex: PersonSex.female, name: 'أم'),
    testPerson('aFather', sex: PersonSex.male, name: 'أب قيد المراجعة'),
    testPerson('zFather', sex: PersonSex.male, name: 'أب مؤكد'),
    testPerson('aGf', sex: PersonSex.male, name: 'جد أ'),
    testPerson('aGm', sex: PersonSex.female, name: 'جدة أ'),
    testPerson('mGf', sex: PersonSex.male, name: 'جد م'),
    testPerson('mGm', sex: PersonSex.female, name: 'جدة م'),
    testPerson('zGf', sex: PersonSex.male, name: 'جد ز'),
    testPerson('zGm', sex: PersonSex.female, name: 'جدة ز'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-a', 'aGf', 'aGm'),
    testUnion('u-m', 'mGf', 'mGm'),
    testUnion('u-z', 'zGf', 'zGm'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('aFather', 'kid', status: ParentLinkStatus.underReview),
    fatherLink('zFather', 'kid'),
    motherLink('mother', 'kid'),
    fatherLink('aGf', 'aFather'),
    motherLink('aGm', 'aFather'),
    fatherLink('mGf', 'mother'),
    motherLink('mGm', 'mother'),
    fatherLink('zGf', 'zFather'),
    motherLink('zGm', 'zFather'),
  ],
);

FamilyTree _twoCrossGenComponents() {
  List<Person> people = <Person>[];
  List<ParentLink> links = <ParentLink>[];
  List<UnionPeriod> unions = <UnionPeriod>[];
  for (final String prefix in <String>['one_', 'two_']) {
    String p(String id) => '$prefix$id';
    people.addAll(<Person>[
      testPerson(p('gf'), sex: PersonSex.male, name: 'جد'),
      testPerson(p('gm'), sex: PersonSex.female, name: 'جدة'),
      testPerson(p('uncle'), sex: PersonSex.male, name: 'عم'),
      testPerson(p('mother'), sex: PersonSex.female, name: 'أم'),
      testPerson(p('niece'), sex: PersonSex.female, name: 'بنت'),
      testPerson(p('peerWife'), sex: PersonSex.female, name: 'زوجة'),
      testPerson(p('peerChild'), sex: PersonSex.male, name: 'ابن'),
      testPerson(p('crossChild'), sex: PersonSex.female, name: 'بنت'),
    ]);
    links.addAll(<ParentLink>[
      fatherLink(p('gf'), p('uncle')),
      motherLink(p('gm'), p('uncle')),
      fatherLink(p('gf'), p('mother')),
      motherLink(p('gm'), p('mother')),
      motherLink(p('mother'), p('niece')),
      fatherLink(p('uncle'), p('peerChild')),
      motherLink(p('peerWife'), p('peerChild')),
      fatherLink(p('uncle'), p('crossChild')),
      motherLink(p('niece'), p('crossChild')),
    ]);
    unions.addAll(<UnionPeriod>[
      testUnion('u_${prefix}gp', p('gf'), p('gm')),
      testUnion('u_${prefix}cross', p('uncle'), p('niece')),
      testUnion('u_${prefix}peer', p('uncle'), p('peerWife')),
    ]);
  }
  return testTree(
    id: 't09-two-cross-gen',
    people: people,
    parentLinks: links,
    unions: unions,
  );
}

double _centerX(TreeLayout layout, String id) =>
    layout.primaryOccurrenceOf(PersonId(id))!.bounds.centerX;

class _Segment {
  const _Segment(this.a, this.b);
  final LayoutPoint a;
  final LayoutPoint b;
}

bool _segmentsIntersect(_Segment first, _Segment second) {
  const double eps = 1e-9;
  bool isHorizontal(_Segment s) => (s.a.y - s.b.y).abs() <= eps;
  bool isVertical(_Segment s) => (s.a.x - s.b.x).abs() <= eps;
  if (isHorizontal(first) && isHorizontal(second)) {
    if ((first.a.y - second.a.y).abs() > eps) {
      return false;
    }
    final double firstLeft = math.min(first.a.x, first.b.x);
    final double firstRight = math.max(first.a.x, first.b.x);
    final double secondLeft = math.min(second.a.x, second.b.x);
    final double secondRight = math.max(second.a.x, second.b.x);
    return math.max(firstLeft, secondLeft) <=
            math.min(firstRight, secondRight) + eps &&
        math.max(firstLeft, secondLeft) <
            math.min(firstRight, secondRight) - eps;
  }
  if (isVertical(first) && isVertical(second)) {
    if ((first.a.x - second.a.x).abs() > eps) {
      return false;
    }
    final double firstTop = math.min(first.a.y, first.b.y);
    final double firstBottom = math.max(first.a.y, first.b.y);
    final double secondTop = math.min(second.a.y, second.b.y);
    final double secondBottom = math.max(second.a.y, second.b.y);
    return math.max(firstTop, secondTop) <=
            math.min(firstBottom, secondBottom) + eps &&
        math.max(firstTop, secondTop) <
            math.min(firstBottom, secondBottom) - eps;
  }
  final _Segment horizontal = isHorizontal(first) ? first : second;
  final _Segment vertical = isVertical(first) ? first : second;
  final double minX = math.min(vertical.a.x, vertical.b.x);
  final double maxX = math.max(vertical.a.x, vertical.b.x);
  final double minY = math.min(horizontal.a.y, horizontal.b.y);
  final double maxY = math.max(horizontal.a.y, horizontal.b.y);
  return horizontal.a.x >= minX - eps &&
      horizontal.a.x <= maxX + eps &&
      vertical.a.y >= minY - eps &&
      vertical.a.y <= maxY + eps;
}

List<_Segment> _edgeSegments(LayoutEdgeRoute edge) => <_Segment>[
  for (int i = 1; i < edge.points.length; i++)
    _Segment(edge.points[i - 1], edge.points[i]),
];

List<_Segment> _siblingLaneSegments(TreeLayout layout) {
  final List<_Segment> lanes = <_Segment>[];
  for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
    if (edge.laneY != null && edge.points.length == 4) {
      lanes.add(_Segment(edge.points[1], edge.points[2]));
    }
  }
  return lanes;
}

bool _crossEdge(TreeLayout layout, ParentChildEdgeRoute edge) {
  final int parentGen = layout.registry
      .occurrenceById(edge.parentOccurrenceId)!
      .generation;
  final int childGen = layout.registry
      .occurrenceById(edge.childOccurrenceId)!
      .generation;
  return childGen > parentGen + 1;
}

bool _segmentEntersCard(LayoutPoint start, LayoutPoint end, LayoutRect rect) {
  const double eps = 1e-9;
  if ((start.x - end.x).abs() <= eps) {
    final double x = start.x;
    if (x <= rect.left + eps || x >= rect.right - eps) {
      return false;
    }
    final double low = math.min(start.y, end.y);
    final double high = math.max(start.y, end.y);
    return math.max(low, rect.top + eps) < math.min(high, rect.bottom - eps);
  }
  final double y = start.y;
  if (y <= rect.top + eps || y >= rect.bottom - eps) {
    return false;
  }
  final double low = math.min(start.x, end.x);
  final double high = math.max(start.x, end.x);
  return math.max(low, rect.left + eps) < math.min(high, rect.right - eps);
}

void _expectCrossRoutesClean(TreeLayout layout, {required String label}) {
  final List<_Segment> lanes = _siblingLaneSegments(layout);
  final List<ParentChildEdgeRoute> crossEdges = layout.parentChildEdges
      .where((ParentChildEdgeRoute edge) => _crossEdge(layout, edge))
      .toList();
  expect(crossEdges, isNotEmpty, reason: '$label has cross routes');
  for (final ParentChildEdgeRoute edge in crossEdges) {
    for (final LayoutPoint point in edge.points) {
      expect(point.isFinite, isTrue, reason: '$label ${edge.id.value}');
      expect(point.x, greaterThanOrEqualTo(-1e-9));
      expect(point.y, greaterThanOrEqualTo(-1e-9));
      expect(point.x, lessThanOrEqualTo(layout.canvasWidth + 1e-9));
      expect(point.y, lessThanOrEqualTo(layout.canvasHeight + 1e-9));
    }
    final List<_Segment> segments = _edgeSegments(edge);
    for (final _Segment segment in segments) {
      for (final NodePosition node in layout.nodes) {
        expect(
          _segmentEntersCard(segment.a, segment.b, node.bounds),
          isFalse,
          reason: '$label ${edge.id.value} enters ${node.occurrenceId.value}',
        );
      }
      for (final _Segment lane in lanes) {
        expect(
          _segmentsIntersect(segment, lane),
          isFalse,
          reason:
              '$label ${edge.id.value} intersects sibling lane '
              '${lane.a}->${lane.b} with ${segment.a}->${segment.b}',
        );
      }
    }
  }
}

void main() {
  test(
    'unit-level generation cycle breaks deterministically without StateError',
    () {
      final FamilyTree tree = _cycleTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      // Documented canonical rule: unit AB precedes unit CD because its unit
      // key sorts first; only the CD->AB link is discarded to break the cycle.
      expect(
        layout.primaryOccurrenceOf(PersonId('a'))!.generation,
        layout.primaryOccurrenceOf(PersonId('b'))!.generation,
      );
      expect(
        layout.primaryOccurrenceOf(PersonId('c'))!.generation,
        layout.primaryOccurrenceOf(PersonId('d'))!.generation,
      );
      expect(
        layout.primaryOccurrenceOf(PersonId('a'))!.generation,
        lessThan(layout.primaryOccurrenceOf(PersonId('c'))!.generation),
      );
      expect(layout.stats.generationCycleBreaks, 1);
      expect(layout.stats.parentRowViolations, 1);
      expect(layout.edges, isNotEmpty);

      final TreeLayout reversed = TreeLayout.compute(_reversed(tree));
      expect(reversed.nodes, layout.nodes);
      expect(reversed.edges, layout.edges);
      expect(reversed.stats.generationCycleBreaks, 1);
      expect(reversed.stats.parentRowViolations, 1);
    },
  );

  test('crossing tolerance is 1e-9 and respects shared endpoints', () {
    LayoutPoint start(double x, double y) => LayoutPoint(x, y);
    expect(
      countLayerCrossings(<({LayoutPoint start, LayoutPoint end})>[
        (start: start(0, 0), end: start(0, 10)),
        (start: start(1, 0), end: start(-1e-9, 10)),
      ]),
      0,
    );
    expect(
      countLayerCrossings(<({LayoutPoint start, LayoutPoint end})>[
        (start: start(0, 0), end: start(0, 10)),
        (start: start(1, 0), end: start(-2e-9, 10)),
      ]),
      1,
    );
    // Nearly shared start point is excluded even when the raw product is
    // below -1e-9.
    expect(
      countLayerCrossings(<({LayoutPoint start, LayoutPoint end})>[
        (start: start(0, 0), end: start(0, 10)),
        (start: start(5e-10, 5e-10), end: start(-100, 10)),
      ]),
      0,
    );
  });

  test(
    'PAVA previous weight is 0.5 on the sum of all parent/child targets',
    () {
      expect(
        mergePavaTargets(<double>[100, 100, 100, 100], 0),
        closeTo(400 / 4.5, 1e-9),
      );
      expect(
        mergePavaTargets(<double>[10, 20], 40),
        closeTo((30 + 20) / 2.5, 1e-9),
      );
      expect(mergePavaTargets(<double>[7], null), 7);
    },
  );

  test('side constraint uses the confirmed primary parent not a smaller underReview id', () {
    final TreeLayout layout = TreeLayout.compute(_primaryParentSideTree());
    // Row 0 units keep the canonical order aSide, mSide, zSide when the
    // confirmed zFather link drives the maternal-before-paternal constraint.
    expect(_centerX(layout, 'aGf'), lessThan(_centerX(layout, 'mGf')));
    expect(_centerX(layout, 'mGf'), lessThan(_centerX(layout, 'zGf')));
    expect(layout.stats.hardConstraintViolations, 0);
  });

  test('cross-generation routes avoid sibling lanes, cards and canvas in RTL and LTR', () {
    final FamilyTree tree = crossGenWithChildrenTree();
    final TreeLayout rtl = TreeLayout.compute(tree);
    _expectCrossRoutesClean(rtl, label: 'rtl crossGen');
    // This fixture exercises a single-lane (K=1) sibling gap alongside a
    // non-adjacent cross-generation route.
    final Map<int, Set<double>> lanesByGap = <int, Set<double>>{};
    for (final ParentChildEdgeRoute edge in rtl.parentChildEdges) {
      if (edge.laneY == null) {
        continue;
      }
      final int parentRow = rtl.registry
          .occurrenceById(edge.parentOccurrenceId)!
          .generation;
      lanesByGap.putIfAbsent(parentRow, () => <double>{}).add(edge.laneY!);
    }
    expect(
      lanesByGap.values.any((Set<double> lanes) => lanes.length == 1),
      isTrue,
    );
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      direction: LayoutDirection.ltr,
    );
    _expectCrossRoutesClean(ltr, label: 'ltr crossGen');
    for (final NodePosition node in rtl.nodes) {
      final NodePosition mirrored = ltr.registry.occurrenceById(
        node.occurrenceId,
      )!;
      expect(
        mirrored.bounds.left + node.bounds.right,
        closeTo(rtl.canvasWidth, 1e-6),
      );
    }
    expect(ltr.canvasWidth, closeTo(rtl.canvasWidth, 1e-6));
    expect(ltr.canvasHeight, closeTo(rtl.canvasHeight, 1e-6));
    final Map<String, LayoutEdgeRoute> ltrEdges = <String, LayoutEdgeRoute>{
      for (final LayoutEdgeRoute edge in ltr.edges) edge.id.value: edge,
    };
    for (final LayoutEdgeRoute edge in rtl.edges) {
      final LayoutEdgeRoute mirrored = ltrEdges[edge.id.value]!;
      expect(mirrored.points, hasLength(edge.points.length));
      for (int i = 0; i < edge.points.length; i++) {
        expect(
          mirrored.points[i].x,
          closeTo(rtl.canvasWidth - edge.points[i].x, 1e-6),
        );
        expect(mirrored.points[i].y, closeTo(edge.points[i].y, 1e-6));
      }
    }
  });

  test('multiple cross-generation channels are canonical and stay outside cards in RTL and LTR', () {
    final FamilyTree tree = _twoCrossGenComponents();
    for (final LayoutDirection direction in LayoutDirection.values) {
      final TreeLayout layout = TreeLayout.compute(tree, direction: direction);
      _expectCrossRoutesClean(layout, label: direction.name);
      final List<ParentChildEdgeRoute> crossEdges = layout.parentChildEdges
          .where((ParentChildEdgeRoute edge) => _crossEdge(layout, edge))
          .toList();
      final Set<double> channels = <double>{
        for (final ParentChildEdgeRoute edge in crossEdges)
          if (edge.points.length >= 6) edge.points[2].x,
      };
      expect(channels, hasLength(2), reason: direction.name);
      final double maxRight = layout.nodes
          .map((NodePosition node) => node.bounds.right)
          .reduce(math.max);
      final double minLeft = layout.nodes
          .map((NodePosition node) => node.bounds.left)
          .reduce(math.min);
      final List<double> sorted = channels.toList()..sort();
      if (direction == LayoutDirection.rtl) {
        for (int i = 0; i < sorted.length; i++) {
          expect(
            sorted[i],
            closeTo(maxRight + layout.metrics.unitGap + 12.0 * i, 1e-6),
          );
        }
      } else {
        final List<double> leftToRight = sorted.reversed.toList();
        for (int i = 0; i < leftToRight.length; i++) {
          expect(
            leftToRight[i],
            closeTo(minLeft - layout.metrics.unitGap - 12.0 * i, 1e-6),
          );
        }
      }
    }
  });

  test('displacement is row-relative in stats and weighted cost never exceeds raw order cost', () {
    final FamilyTree tree = ownerCoreScenarioTree();
    final TreeLayout first = TreeLayout.compute(tree);
    final FamilyTree withLeaf = FamilyTree.fromIllustrativeParts(
      id: tree.id,
      name: tree.name,
      ownerId: tree.ownerId,
      people: <Person>[
        ...tree.people,
        Person(
          id: PersonId('son2'),
          displayName: 'ابن ثان',
          sex: PersonSex.male,
          birthDate: PartialDate.year(2018),
        ),
      ],
      parentLinks: <ParentLink>[
        ...tree.parentLinks,
        fatherLink('me', 'son2'),
        motherLink('wife', 'son2'),
      ],
      unions: tree.unions,
    );
    final TreeLayout next = TreeLayout.compute(withLeaf, previous: first);
    Map<int, double> rowMins(TreeLayout layout) {
      final Map<int, double> mins = <int, double>{};
      for (final NodePosition node in layout.nodes) {
        final double center = node.bounds.centerX;
        final double? current = mins[node.generation];
        if (current == null || center < current) {
          mins[node.generation] = center;
        }
      }
      return mins;
    }

    final Map<int, double> firstMins = rowMins(first);
    final Map<int, double> nextMins = rowMins(next);
    double relativeSum = 0;
    double absoluteSum = 0;
    for (final NodePosition node in next.nodes) {
      final NodePosition? old = first.registry.occurrenceById(
        node.occurrenceId,
      );
      if (old == null) {
        continue;
      }
      final double newRelative =
          node.bounds.centerX - nextMins[node.generation]!;
      final double oldRelative =
          old.bounds.centerX - firstMins[old.generation]!;
      relativeSum += (newRelative - oldRelative).abs();
      absoluteSum += (node.bounds.centerX - old.bounds.centerX).abs();
    }
    expect((absoluteSum - relativeSum).abs(), greaterThan(1e-6));
    expect(next.stats.displacementSum, closeTo(relativeSum, 1e-6));
    const double width = 136;
    final double expectedCost =
        1000 * next.stats.crossings +
        next.stats.horizontalEdgeSpanSum / width +
        0.5 * next.stats.displacementSum / width +
        500 * next.stats.siblingSplits;
    expect(next.stats.weightedCost, closeTo(expectedCost, 1e-6));
    expect(
      next.stats.weightedCost,
      lessThanOrEqualTo(next.stats.initialWeightedCost + 1e-6),
    );
    expect(next.stats.initialCrossings, greaterThanOrEqualTo(0));
    expect(next.stats.initialWeightedCost, greaterThan(0));
    expect(next.stats.parentRowViolations, 0);
    expect(next.stats.hardConstraintViolations, 0);
    expect(next.stats.siblingSplits, 0);
  });

  test('sibling age constraints handle 300 dated and 1000 undated siblings within one second', () {
    FamilyTree manySiblings({required int count, required bool dated}) {
      final List<Person> people = <Person>[
        testPerson('father', sex: PersonSex.male, name: 'أب'),
        testPerson('mother', sex: PersonSex.female, name: 'أم'),
      ];
      final List<ParentLink> links = <ParentLink>[];
      for (int i = 0; i < count; i++) {
        final String id = 's${i.toString().padLeft(4, '0')}';
        people.add(
          Person(
            id: PersonId(id),
            displayName: 'ابن $i',
            sex: i.isEven ? PersonSex.male : PersonSex.female,
            birthDate: dated ? PartialDate.year(1700 + i) : null,
          ),
        );
        links.addAll(<ParentLink>[
          fatherLink('father', id),
          motherLink('mother', id),
        ]);
      }
      return testTree(
        id: dated ? 't09-300-dated' : 't09-1000-undated',
        people: people,
        parentLinks: links,
        unions: <UnionPeriod>[testUnion('u-parents', 'father', 'mother')],
      );
    }

    final FamilyTree dated = manySiblings(count: 300, dated: true);
    final Stopwatch datedWatch = Stopwatch()..start();
    final TreeLayout datedLayout = TreeLayout.compute(dated);
    datedWatch.stop();
    expect(datedLayout.registry.distinctPersonCount, 302);
    expect(
      _centerX(datedLayout, 's0000'),
      greaterThan(_centerX(datedLayout, 's0299')),
    );
    expect(datedWatch.elapsedMilliseconds, lessThanOrEqualTo(1000));

    final FamilyTree undated = manySiblings(count: 1000, dated: false);
    final Stopwatch undatedWatch = Stopwatch()..start();
    final TreeLayout undatedLayout = TreeLayout.compute(undated);
    undatedWatch.stop();
    expect(undatedLayout.registry.distinctPersonCount, 1002);
    expect(undatedWatch.elapsedMilliseconds, lessThanOrEqualTo(1000));
  });
}
