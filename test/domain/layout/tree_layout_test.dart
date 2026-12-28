import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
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

void _expectNoCardOverlap(TreeLayout layout) {
  for (int first = 0; first < layout.nodes.length; first++) {
    for (int second = first + 1; second < layout.nodes.length; second++) {
      final NodePosition a = layout.nodes[first];
      final NodePosition b = layout.nodes[second];
      expect(
        a.bounds.overlaps(b.bounds),
        isFalse,
        reason:
            'cards ${a.occurrenceId.value} (${a.personId.value}) and '
            '${b.occurrenceId.value} (${b.personId.value}) overlap',
      );
    }
  }
}

void _expectCardsInsideCanvas(TreeLayout layout) {
  for (final NodePosition node in layout.nodes) {
    expect(node.bounds.left, greaterThanOrEqualTo(layout.metrics.padding));
    expect(node.bounds.top, greaterThanOrEqualTo(layout.metrics.padding));
    expect(
      node.bounds.right,
      lessThanOrEqualTo(layout.canvasWidth - layout.metrics.padding),
    );
    expect(
      node.bounds.bottom,
      lessThanOrEqualTo(layout.canvasHeight - layout.metrics.padding),
    );
  }
}

void _expectRouteInsideCanvas(TreeLayout layout) {
  for (final LayoutEdgeRoute edge in layout.edges) {
    for (final LayoutPoint point in edge.points) {
      expect(point.x, greaterThanOrEqualTo(0));
      expect(point.y, greaterThanOrEqualTo(0));
      expect(point.x, lessThanOrEqualTo(layout.canvasWidth));
      expect(point.y, lessThanOrEqualTo(layout.canvasHeight));
    }
  }
}

bool _segmentEntersInterior(
  LayoutPoint start,
  LayoutPoint end,
  LayoutRect rect,
) {
  const double epsilon = 1e-9;
  if ((start.x - end.x).abs() <= epsilon) {
    final double x = start.x;
    if (x <= rect.left + epsilon || x >= rect.right - epsilon) {
      return false;
    }
    final double minimumY = math.min(start.y, end.y);
    final double maximumY = math.max(start.y, end.y);
    return math.max(minimumY, rect.top + epsilon) <
        math.min(maximumY, rect.bottom - epsilon);
  }
  if ((start.y - end.y).abs() <= epsilon) {
    final double y = start.y;
    if (y <= rect.top + epsilon || y >= rect.bottom - epsilon) {
      return false;
    }
    final double minimumX = math.min(start.x, end.x);
    final double maximumX = math.max(start.x, end.x);
    return math.max(minimumX, rect.left + epsilon) <
        math.min(maximumX, rect.right - epsilon);
  }
  throw StateError('layout routes must stay axis aligned');
}

void _expectRoutesAvoidCardInteriors(TreeLayout layout) {
  for (final LayoutEdgeRoute edge in layout.edges) {
    for (int index = 1; index < edge.points.length; index++) {
      final LayoutPoint start = edge.points[index - 1];
      final LayoutPoint end = edge.points[index];
      for (final NodePosition node in layout.nodes) {
        expect(
          _segmentEntersInterior(start, end, node.bounds),
          isFalse,
          reason:
              'edge ${edge.id.value} enters card '
              '${node.occurrenceId.value} (${node.personId.value})',
        );
      }
    }
  }
}

void _expectParentEdgeAnchors(TreeLayout layout) {
  for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
    final NodePosition parent = layout.registry.occurrenceById(
      edge.parentOccurrenceId,
    )!;
    final NodePosition child = layout.registry.occurrenceById(
      edge.childOccurrenceId,
    )!;
    expect(parent.personId, edge.parentId);
    expect(child.personId, edge.childId);
    expect(edge.start, parent.bounds.bottomCenter);
    expect(edge.end, child.bounds.topCenter);
    expect(parent.generation, lessThan(child.generation));
    expect(parent.bounds.bottom, lessThan(child.bounds.top));
  }
}

void _expectUnionEdgeAnchors(TreeLayout layout) {
  for (final UnionEdgeRoute edge in layout.unionEdges) {
    final NodePosition first = layout.registry.occurrenceById(
      edge.personAOccurrenceId,
    )!;
    final NodePosition second = layout.registry.occurrenceById(
      edge.personBOccurrenceId,
    )!;
    expect(first.personId, edge.union.personAId);
    expect(second.personId, edge.union.personBId);
    expect(first.generation, second.generation);
    expect(first.bounds.top, second.bounds.top);
    final LayoutRect left = first.bounds.left <= second.bounds.left
        ? first.bounds
        : second.bounds;
    final LayoutRect right = identical(left, first.bounds)
        ? second.bounds
        : first.bounds;
    expect(right.left - left.right, closeTo(layout.metrics.coupleGap, 1e-9));
    expect(edge.points, hasLength(2));
    final LayoutPoint expectedLeft = left.rightCenter;
    final LayoutPoint expectedRight = right.leftCenter;
    final bool forward =
        edge.start == expectedLeft && edge.end == expectedRight;
    final bool backward =
        edge.start == expectedRight && edge.end == expectedLeft;
    expect(forward || backward, isTrue, reason: edge.id.value);
  }
}

void _expectCleanLayout(TreeLayout layout) {
  _expectNoCardOverlap(layout);
  _expectCardsInsideCanvas(layout);
  _expectRouteInsideCanvas(layout);
  _expectRoutesAvoidCardInteriors(layout);
  _expectParentEdgeAnchors(layout);
  _expectUnionEdgeAnchors(layout);
  expect(layout.registry.totalOccurrenceCount, layout.nodes.length);
  for (final NodePosition node in layout.nodes) {
    expect(layout.registry.occurrenceById(node.occurrenceId), same(node));
    expect(
      layout.registry.personOfOccurrence(node.occurrenceId),
      node.personId,
    );
  }
}

FamilyTree _reversedTree(FamilyTree tree) => FamilyTree.fromParts(
  id: tree.id,
  name: tree.name,
  ownerId: tree.ownerId,
  people: tree.people.reversed.toList(),
  parentLinks: tree.parentLinks.reversed.toList(),
  unions: tree.unions.reversed.toList(),
  claims: tree.claims.reversed.toList(),
  duplicateSuspicions: tree.duplicateSuspicions.reversed.toList(),
);

void _expectSameLayout(TreeLayout first, TreeLayout second) {
  expect(second.nodes, first.nodes);
  expect(second.edges, first.edges);
  expect(second.canvasWidth, first.canvasWidth);
  expect(second.canvasHeight, first.canvasHeight);
  expect(second.generationCount, first.generationCount);
  expect(second.registry.people, first.registry.people);
  expect(second.registry.repeatedPersonIds, first.registry.repeatedPersonIds);
  expect(
    second.registry.primaryOccurrenceOf(PersonId('p1')),
    first.registry.primaryOccurrenceOf(PersonId('p1')),
  );
}

bool _areAdjacentCouple(
  TreeLayout layout,
  NodePosition first,
  NodePosition second,
) {
  if (first.generation != second.generation ||
      first.bounds.top != second.bounds.top) {
    return false;
  }
  final double gap = first.bounds.left < second.bounds.left
      ? second.bounds.left - first.bounds.right
      : first.bounds.left - second.bounds.right;
  return (gap - layout.metrics.coupleGap).abs() <= 1e-9;
}

void _expectAdjacentCouple(
  TreeLayout layout,
  NodePosition first,
  NodePosition second,
) {
  expect(first.generation, second.generation);
  expect(first.bounds.top, second.bounds.top);
  final double gap = first.bounds.left < second.bounds.left
      ? second.bounds.left - first.bounds.right
      : first.bounds.left - second.bounds.right;
  expect(gap, closeTo(layout.metrics.coupleGap, 1e-9));
}

void main() {
  late QaFamilyDataset dataset;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
  });

  group('empty and standalone trees', () {
    test('empty tree yields an empty layout with padding only', () {
      final FamilyTree tree = FamilyTree.create(
        id: FamilyTreeId('empty'),
        name: 'empty',
      );
      final TreeLayout layout = TreeLayout.compute(tree);

      expect(layout.nodes, isEmpty);
      expect(layout.edges, isEmpty);
      expect(layout.generationCount, 0);
      expect(layout.registry.distinctPersonCount, 0);
      expect(layout.registry.totalOccurrenceCount, 0);
      expect(layout.registry.repeatedPersonIds, isEmpty);
      expect(layout.canvasWidth, layout.metrics.padding * 2);
      expect(layout.canvasHeight, layout.metrics.padding * 2);
    });

    test('unrelated people share the top row without overlaps or edges', () {
      final FamilyTree tree = testTree(
        id: 'roots',
        people: <Person>[testPerson('r3'), testPerson('r1'), testPerson('r2')],
      );
      final TreeLayout layout = TreeLayout.compute(tree);

      expect(layout.generationCount, 1);
      expect(layout.nodes, hasLength(3));
      expect(layout.edges, isEmpty);
      expect(layout.registry.distinctPersonCount, 3);
      expect(layout.registry.totalOccurrenceCount, 3);
      for (final NodePosition node in layout.nodes) {
        expect(node.generation, 0);
        expect(node.isPrimary, isTrue);
      }
      _expectCleanLayout(layout);
      _expectSameLayout(layout, TreeLayout.compute(_reversedTree(tree)));
    });
  });

  group('shared synthetic fixture trees', () {
    test('base tree lays out three generations with one occurrence each', () {
      final FamilyTree base = domainTreeFromFixture(dataset.treeById('base')!);
      final TreeLayout layout = TreeLayout.compute(base);

      expect(layout.nodes, hasLength(8));
      expect(layout.registry.distinctPersonCount, 8);
      expect(layout.registry.totalOccurrenceCount, 8);
      expect(layout.registry.repeatedPersonIds, isEmpty);
      expect(layout.generationCount, 3);
      expect(layout.parentChildEdges.length, 10);
      expect(layout.unionEdges.length, 1);

      const Map<String, int> expectedGenerations = <String, int>{
        'p1': 0,
        'p2': 0,
        'p3': 1,
        'p4': 1,
        'p5': 1,
        'p6': 1,
        'p7': 2,
        'p8': 2,
      };
      for (final MapEntry<String, int> entry in expectedGenerations.entries) {
        final NodePosition node = layout.primaryOccurrenceOf(
          PersonId(entry.key),
        )!;
        expect(node.generation, entry.value, reason: entry.key);
        expect(node.isPrimary, isTrue);
      }

      final NodePosition ahmed = layout.primaryOccurrenceOf(PersonId('p3'))!;
      final NodePosition maryam = layout.primaryOccurrenceOf(PersonId('p6'))!;
      _expectAdjacentCouple(layout, ahmed, maryam);
      expect(layout.isRepeated(PersonId('p3')), isFalse);
      expect(layout.isRepeated(PersonId('p6')), isFalse);

      final Set<String> linkKeys = <String>{
        for (final ParentChildEdgeRoute edge in layout.parentChildEdges)
          '${edge.parentId.value}>${edge.childId.value}>'
              '${edge.parentLink.role.name}>${edge.parentLink.type.name}>'
              '${edge.parentLink.status.name}',
      };
      final Set<String> expectedLinkKeys = <String>{
        for (final ParentLink link in base.parentLinks)
          '${link.parentId.value}>${link.childId.value}>'
              '${link.role.name}>${link.type.name}>${link.status.name}',
      };
      expect(linkKeys, expectedLinkKeys);
      _expectCleanLayout(layout);
    });

    test(
      'affinity tree repeats only the shared husband and keeps one identity',
      () {
        final FamilyTree affinity = domainTreeFromFixture(
          dataset.treeById('affinity')!,
        );
        final TreeLayout layout = TreeLayout.compute(affinity);
        final PersonId basel = PersonId('p5');

        expect(layout.registry.distinctPersonCount, 7);
        expect(layout.registry.totalOccurrenceCount, 8);
        expect(layout.registry.repeatedPersonIds, <PersonId>[basel]);
        expect(layout.isRepeated(basel), isTrue);
        expect(layout.registry.occurrenceCountOf(basel), 2);
        expect(layout.parentChildEdges.length, 4);
        expect(layout.unionEdges.length, 3);

        final List<NodePosition> baselOccurrences = layout.occurrencesOf(basel);
        expect(baselOccurrences, hasLength(2));
        expect(
          baselOccurrences.where((NodePosition node) => node.isPrimary),
          hasLength(1),
        );
        expect(
          baselOccurrences
              .map((NodePosition node) => node.occurrenceId)
              .toSet(),
          hasLength(2),
        );
        expect(
          baselOccurrences.every((NodePosition node) => node.personId == basel),
          isTrue,
        );
        expect(
          baselOccurrences[0].bounds.overlaps(baselOccurrences[1].bounds),
          isFalse,
        );
        expect(
          layout.registry.primaryOccurrenceOf(basel),
          same(baselOccurrences.first),
        );

        final NodePosition nada = layout.primaryOccurrenceOf(PersonId('p3'))!;
        final NodePosition huda = layout.primaryOccurrenceOf(PersonId('p4'))!;
        final List<NodePosition> pairedWithNada = baselOccurrences
            .where(
              (NodePosition node) => _areAdjacentCouple(layout, node, nada),
            )
            .toList();
        final List<NodePosition> pairedWithHuda = baselOccurrences
            .where(
              (NodePosition node) => _areAdjacentCouple(layout, node, huda),
            )
            .toList();
        expect(pairedWithNada, hasLength(1));
        expect(pairedWithHuda, hasLength(1));
        expect(pairedWithNada.single, isNot(pairedWithHuda.single));

        final Set<String> unionPairs = <String>{
          for (final UnionEdgeRoute edge in layout.unionEdges)
            '${edge.union.personAId.value}-${edge.union.personBId.value}',
        };
        expect(unionPairs, <String>{'p1-p2', 'p3-p5', 'p4-p5'});
        _expectCleanLayout(layout);
      },
    );

    test(
      'multi-marriage family has no overlap and unified repeated positions',
      () {
        final FamilyTree tree = multiMarriageTree();
        final TreeLayout layout = TreeLayout.compute(tree);

        expect(layout.registry.distinctPersonCount, 12);
        expect(layout.registry.totalOccurrenceCount, 14);
        expect(layout.generationCount, 3);
        expect(layout.registry.repeatedPersonIds, <PersonId>[
          PersonId('f1'),
          PersonId('w2'),
        ]);
        // Each parent link reaches every drawn occurrence of its child: the
        // two parent links to repeated `f1` produce four edges instead of two.
        expect(layout.parentChildEdges.length, 15);
        expect(layout.unionEdges.length, 4);

        const Map<String, int> expectedGenerations = <String, int>{
          'g1': 0,
          'g2': 0,
          'f1': 1,
          'f2': 1,
          'w1': 1,
          'w2': 1,
          'h2': 1,
          'c1': 2,
          'c2': 2,
          'c3': 2,
          'c4': 2,
          'c5': 2,
        };
        for (final MapEntry<String, int> entry in expectedGenerations.entries) {
          for (final NodePosition node in layout.occurrencesOf(
            PersonId(entry.key),
          )) {
            expect(node.generation, entry.value, reason: entry.key);
            expect(node.bounds.width, layout.metrics.cardWidth);
            expect(node.bounds.height, layout.metrics.cardHeight);
          }
        }

        final NodePosition f1Primary = layout.primaryOccurrenceOf(
          PersonId('f1'),
        )!;
        final NodePosition f1Second = layout
            .occurrencesOf(PersonId('f1'))
            .firstWhere((NodePosition node) => node != f1Primary);
        final NodePosition w1 = layout.primaryOccurrenceOf(PersonId('w1'))!;
        final NodePosition w2Primary = layout.primaryOccurrenceOf(
          PersonId('w2'),
        )!;
        final NodePosition w2Second = layout
            .occurrencesOf(PersonId('w2'))
            .firstWhere((NodePosition node) => node != w2Primary);
        final NodePosition h2 = layout.primaryOccurrenceOf(PersonId('h2'))!;

        expect(
          <NodePosition>[
            f1Primary,
            f1Second,
          ].where((NodePosition node) => _areAdjacentCouple(layout, node, w1)),
          hasLength(1),
        );
        expect(
          <NodePosition>[f1Primary, f1Second].where(
            (NodePosition node) => <NodePosition>[w2Primary, w2Second].any(
              (NodePosition spouse) => _areAdjacentCouple(layout, node, spouse),
            ),
          ),
          hasLength(1),
        );
        expect(
          <NodePosition>[
            w2Primary,
            w2Second,
          ].where((NodePosition node) => _areAdjacentCouple(layout, node, h2)),
          hasLength(1),
        );
        expect(
          <NodePosition>[f1Primary, f1Second].every(
            (NodePosition node) =>
                layout.isRepeated(PersonId('f1')) &&
                node.personId == PersonId('f1'),
          ),
          isTrue,
        );

        final ParentChildEdgeRoute c4Edge = layout.parentChildEdges.singleWhere(
          (ParentChildEdgeRoute edge) => edge.childId == PersonId('c4'),
        );
        expect(c4Edge.parentId, PersonId('f1'));
        expect(layout.occurrencesOf(PersonId('c4')), hasLength(1));

        final Set<OccurrenceId> f1OccurrenceIds = layout
            .occurrencesOf(PersonId('f1'))
            .map((NodePosition node) => node.occurrenceId)
            .toSet();
        expect(f1OccurrenceIds, hasLength(2));
        for (final OccurrenceId occurrenceId in f1OccurrenceIds) {
          expect(
            layout.parentChildEdges
                .where(
                  (ParentChildEdgeRoute edge) =>
                      edge.childOccurrenceId == occurrenceId,
                )
                .map((ParentChildEdgeRoute edge) => edge.parentId)
                .toSet(),
            <PersonId>{PersonId('g1'), PersonId('g2')},
          );
        }

        _expectCleanLayout(layout);
      },
    );
  });

  group('layout edge cases', () {
    test(
      'co-parents without a union get no union edge and no invented marriage',
      () {
        final FamilyTree tree = testTree(
          id: 'coparents',
          people: <Person>[
            testPerson('a', sex: PersonSex.male),
            testPerson('b', sex: PersonSex.female),
            testPerson('c'),
          ],
          parentLinks: <ParentLink>[
            fatherLink('a', 'c'),
            motherLink('b', 'c', type: ParentLinkType.adoptive),
          ],
        );
        final TreeLayout layout = TreeLayout.compute(tree);

        expect(layout.unionEdges, isEmpty);
        expect(layout.parentChildEdges, hasLength(2));
        final ParentChildEdgeRoute adoptive = layout.parentChildEdges
            .singleWhere(
              (ParentChildEdgeRoute edge) => edge.parentId == PersonId('b'),
            );
        expect(adoptive.parentLink.type, ParentLinkType.adoptive);
        expect(adoptive.parentLink.status, ParentLinkStatus.confirmed);
        expect(layout.primaryOccurrenceOf(PersonId('a'))!.generation, 0);
        expect(layout.primaryOccurrenceOf(PersonId('b'))!.generation, 0);
        expect(layout.primaryOccurrenceOf(PersonId('c'))!.generation, 1);
        _expectAdjacentCouple(
          layout,
          layout.primaryOccurrenceOf(PersonId('a'))!,
          layout.primaryOccurrenceOf(PersonId('b'))!,
        );
        _expectCleanLayout(layout);
      },
    );

    test(
      'non-biological and under-review links remain routed with metadata',
      () {
        final FamilyTree tree = testTree(
          id: 'non-lineage',
          people: <Person>[
            testPerson('father', sex: PersonSex.male),
            testPerson('mother', sex: PersonSex.female),
            testPerson('reviewFather', sex: PersonSex.male),
            testPerson('adoptiveMother', sex: PersonSex.female),
            testPerson('child'),
          ],
          parentLinks: <ParentLink>[
            fatherLink('father', 'child'),
            motherLink('mother', 'child'),
            fatherLink(
              'reviewFather',
              'child',
              type: ParentLinkType.biological,
              status: ParentLinkStatus.underReview,
            ),
            motherLink(
              'adoptiveMother',
              'child',
              type: ParentLinkType.adoptive,
              status: ParentLinkStatus.confirmed,
            ),
          ],
        );
        final TreeLayout layout = TreeLayout.compute(tree);

        expect(layout.parentChildEdges, hasLength(4));
        final Set<String> actualLinks = <String>{
          for (final ParentChildEdgeRoute edge in layout.parentChildEdges)
            '${edge.parentId.value}>${edge.childId.value}>'
                '${edge.parentLink.role.name}>${edge.parentLink.type.name}>'
                '${edge.parentLink.status.name}',
        };
        final Set<String> expectedLinks = <String>{
          for (final ParentLink link in tree.parentLinks)
            '${link.parentId.value}>${link.childId.value}>'
                '${link.role.name}>${link.type.name}>${link.status.name}',
        };
        expect(actualLinks, expectedLinks);
        _expectAdjacentCouple(
          layout,
          layout.primaryOccurrenceOf(PersonId('father'))!,
          layout.primaryOccurrenceOf(PersonId('mother'))!,
        );
        _expectCleanLayout(layout);
      },
    );

    test('two union records for the same pair do not repeat occurrences', () {
      final FamilyTree tree = testTree(
        id: 'remarriage',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male),
          testPerson('p2', sex: PersonSex.female),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'p1', 'p2', state: UnionState.revocablyDivorced),
          testUnion('u2', 'p1', 'p2'),
        ],
      );
      final TreeLayout layout = TreeLayout.compute(tree);

      expect(layout.registry.distinctPersonCount, 2);
      expect(layout.registry.totalOccurrenceCount, 2);
      expect(layout.registry.repeatedPersonIds, isEmpty);
      expect(layout.unionEdges, hasLength(2));
      final Set<OccurrenceId> connected = <OccurrenceId>{
        for (final UnionEdgeRoute edge in layout.unionEdges) ...<OccurrenceId>[
          edge.personAOccurrenceId,
          edge.personBOccurrenceId,
        ],
      };
      expect(connected, hasLength(2));
      _expectCleanLayout(layout);
    });

    test(
      'cousin marriage keeps shared ancestors and four generations clean',
      () {
        final FamilyTree tree = testTree(
          id: 'cousins',
          people: <Person>[
            testPerson('p1', sex: PersonSex.male),
            testPerson('p2', sex: PersonSex.female),
            testPerson('a', sex: PersonSex.male),
            testPerson('b', sex: PersonSex.male),
            testPerson('x', sex: PersonSex.female),
            testPerson('y', sex: PersonSex.female),
            testPerson('c1', sex: PersonSex.male),
            testPerson('c2', sex: PersonSex.female),
            testPerson('z'),
          ],
          parentLinks: <ParentLink>[
            fatherLink('p1', 'a'),
            motherLink('p2', 'a'),
            fatherLink('p1', 'b'),
            motherLink('p2', 'b'),
            fatherLink('a', 'c1'),
            motherLink('x', 'c1'),
            fatherLink('b', 'c2'),
            motherLink('y', 'c2'),
            fatherLink('c1', 'z'),
            motherLink('c2', 'z'),
          ],
          unions: <UnionPeriod>[
            testUnion('u1', 'p1', 'p2'),
            testUnion('u2', 'a', 'x'),
            testUnion('u3', 'b', 'y'),
            testUnion('u4', 'c1', 'c2'),
          ],
        );
        final TreeLayout layout = TreeLayout.compute(tree);

        expect(layout.registry.distinctPersonCount, 9);
        expect(layout.registry.totalOccurrenceCount, 9);
        expect(layout.generationCount, 4);
        expect(layout.parentChildEdges, hasLength(10));
        expect(layout.unionEdges, hasLength(4));
        expect(layout.primaryOccurrenceOf(PersonId('z'))!.generation, 3);
        _expectCleanLayout(layout);
      },
    );

    test('reversing every input list produces the same layout', () {
      final FamilyTree base = domainTreeFromFixture(dataset.treeById('base')!);
      final FamilyTree affinity = domainTreeFromFixture(
        dataset.treeById('affinity')!,
      );
      final FamilyTree multi = multiMarriageTree();

      for (final FamilyTree tree in <FamilyTree>[base, affinity, multi]) {
        final TreeLayout forward = TreeLayout.compute(tree);
        final TreeLayout backward = TreeLayout.compute(_reversedTree(tree));
        _expectSameLayout(forward, backward);
        _expectCleanLayout(forward);
        _expectCleanLayout(backward);
      }
    });

    test('custom metrics keep gaps, canvas and non-overlap invariants', () {
      const TreeLayoutMetrics metrics = TreeLayoutMetrics(
        cardWidth: 100,
        cardHeight: 60,
        coupleGap: 8,
        unitGap: 20,
        rowGap: 30,
        padding: 10,
      );
      final TreeLayout layout = TreeLayout.compute(
        multiMarriageTree(),
        metrics: metrics,
      );

      expect(layout.metrics, metrics);
      expect(layout.canvasWidth, greaterThanOrEqualTo(metrics.padding * 2));
      for (final NodePosition node in layout.nodes) {
        expect(node.bounds.width, 100);
        expect(node.bounds.height, 60);
        expect(node.bounds.left, greaterThanOrEqualTo(10));
        expect(node.bounds.top, greaterThanOrEqualTo(10));
      }
      for (final int generation in <int>[0, 1]) {
        final List<double> tops = layout.nodes
            .where((NodePosition node) => node.generation == generation)
            .map((NodePosition node) => node.bounds.top)
            .toSet()
            .toList();
        final List<double> nextTops = layout.nodes
            .where((NodePosition node) => node.generation == generation + 1)
            .map((NodePosition node) => node.bounds.top)
            .toSet()
            .toList();
        expect(tops, hasLength(1));
        expect(nextTops, hasLength(1));
        expect(
          nextTops.single - tops.single,
          metrics.cardHeight + metrics.rowGap,
        );
      }
      _expectCleanLayout(layout);
    });
  });

  group('OccurrenceRegistry', () {
    test('rejects duplicate occurrence ids and invalid primary counts', () {
      NodePosition node({
        required String occurrence,
        required String person,
        required bool primary,
      }) => NodePosition(
        occurrenceId: OccurrenceId(occurrence),
        personId: PersonId(person),
        generation: 0,
        bounds: const LayoutRect(left: 0, top: 0, width: 10, height: 10),
        isPrimary: primary,
      );

      expect(
        () => OccurrenceRegistry.fromNodes(<NodePosition>[
          node(occurrence: 'occ:0', person: 'p1', primary: true),
          node(occurrence: 'occ:0', person: 'p2', primary: true),
        ]),
        throwsArgumentError,
      );
      expect(
        () => OccurrenceRegistry.fromNodes(<NodePosition>[
          node(occurrence: 'occ:0', person: 'p1', primary: false),
        ]),
        throwsArgumentError,
      );
      expect(
        () => OccurrenceRegistry.fromNodes(<NodePosition>[
          node(occurrence: 'occ:0', person: 'p1', primary: true),
          node(occurrence: 'occ:1', person: 'p1', primary: true),
        ]),
        throwsArgumentError,
      );

      final OccurrenceRegistry region = OccurrenceRegistry.fromNodes(
        <NodePosition>[
          node(occurrence: 'occ:0', person: 'p1', primary: true),
          node(occurrence: 'occ:1', person: 'p1', primary: false),
          node(occurrence: 'occ:2', person: 'p2', primary: true),
        ],
      );
      expect(region.distinctPersonCount, 2);
      expect(region.totalOccurrenceCount, 3);
      expect(region.repeatedPersonIds, <PersonId>[PersonId('p1')]);
      expect(region.isRepeated(PersonId('p1')), isTrue);
      expect(region.isRepeated(PersonId('p2')), isFalse);
      expect(region.containsPerson(PersonId('p1')), isTrue);
      expect(region.containsOccurrence(OccurrenceId('occ:0')), isTrue);
      expect(region.occurrencesOf(PersonId('missing')), isEmpty);
      expect(region.primaryOccurrenceOf(PersonId('missing')), isNull);
      expect(region.occurrenceById(OccurrenceId('missing')), isNull);
      expect(region.personOfOccurrence(OccurrenceId('occ:1')), PersonId('p1'));
      expect(region.occurrencesByPerson.keys, <PersonId>[
        PersonId('p1'),
        PersonId('p2'),
      ]);

      final OccurrenceRegistry empty = OccurrenceRegistry.empty();
      expect(empty.people, isEmpty);
      expect(empty.distinctPersonCount, 0);
      expect(empty.totalOccurrenceCount, 0);
      expect(empty.repeatedPersonIds, isEmpty);
    });
  });
}
