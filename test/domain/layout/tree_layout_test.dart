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
    if (edge.isCoupleAnchor) {
      final NodePosition? partner = layout.nodes
          .where(
            (NodePosition other) =>
                other.occurrenceId != parent.occurrenceId &&
                other.generation == parent.generation &&
                (other.bounds.top - parent.bounds.top).abs() < 1e-9 &&
                ((other.bounds.left < parent.bounds.left
                                ? parent.bounds.left - other.bounds.right
                                : other.bounds.left - parent.bounds.right) -
                            layout.metrics.coupleGap)
                        .abs() <
                    1e-9,
          )
          .firstOrNull;
      expect(partner, isNotNull, reason: edge.id.value);
      final NodePosition left = parent.bounds.left < partner!.bounds.left
          ? parent
          : partner;
      final NodePosition right = identical(left, parent) ? partner : parent;
      if (edge.usesCoParentConnector) {
        // 0048: co-parents without a union record start from the neutral
        // connector anchor below both cards, never from the void midpoint.
        final List<CoParentConnectorRoute> matches = layout
            .coParentConnectorEdges
            .where(
              (CoParentConnectorRoute connector) =>
                  (connector.leftOccurrenceId == parent.occurrenceId &&
                      connector.rightOccurrenceId == partner.occurrenceId) ||
                  (connector.rightOccurrenceId == parent.occurrenceId &&
                      connector.leftOccurrenceId == partner.occurrenceId),
            )
            .toList();
        expect(matches, hasLength(1), reason: edge.id.value);
        expect(edge.start, matches.single.anchor, reason: edge.id.value);
        expect(
          edge.start.y,
          greaterThan(parent.bounds.bottom),
          reason: edge.id.value,
        );
        expect(
          layout.unionEdges.any(
            (UnionEdgeRoute union) =>
                (union.personAOccurrenceId == parent.occurrenceId &&
                    union.personBOccurrenceId == partner.occurrenceId) ||
                (union.personBOccurrenceId == parent.occurrenceId &&
                    union.personAOccurrenceId == partner.occurrenceId),
          ),
          isFalse,
          reason: edge.id.value,
        );
      } else {
        expect(
          edge.start.x,
          closeTo((left.bounds.right + right.bounds.left) / 2, 1e-6),
          reason: edge.id.value,
        );
        expect(
          edge.start.y,
          closeTo(left.bounds.centerY, 1e-6),
          reason: edge.id.value,
        );
      }
    } else {
      expect(edge.start, parent.bounds.bottomCenter);
    }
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

FamilyTree _reversedTree(FamilyTree tree) => FamilyTree.fromIllustrativeParts(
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

void _expectDirectParentRows(
  FamilyTree tree,
  TreeLayout layout, {
  required String reason,
}) {
  for (final ParentLink link in tree.parentLinks) {
    final NodePosition parent = layout.primaryOccurrenceOf(link.parentId)!;
    final NodePosition child = layout.primaryOccurrenceOf(link.childId)!;
    expect(
      child.generation,
      parent.generation + 1,
      reason:
          '$reason ${link.parentId.value}->${link.childId.value}: '
          'parent row ${parent.generation}, child row ${child.generation}',
    );
    expect(child.bounds.top, greaterThan(parent.bounds.bottom), reason: reason);
  }
}

void _expectUnionPartnersOnOneRow(
  FamilyTree tree,
  TreeLayout layout, {
  required String reason,
}) {
  for (final UnionPeriod union in tree.unions) {
    final NodePosition first = layout.primaryOccurrenceOf(union.personAId)!;
    final NodePosition second = layout.primaryOccurrenceOf(union.personBId)!;
    expect(
      first.generation,
      second.generation,
      reason: '${union.id.value} $reason',
    );
    expect(first.bounds.top, second.bounds.top, reason: union.id.value);
  }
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
        // One parent-child route per ParentLink, targeting the child's home
        // occurrence (0042): 13 links produce 13 routes.
        expect(layout.parentChildEdges.length, 13);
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
        final OccurrenceId f1Home = layout
            .primaryOccurrenceOf(PersonId('f1'))!
            .occurrenceId;
        expect(
          layout.parentChildEdges
              .where(
                (ParentChildEdgeRoute edge) => edge.childOccurrenceId == f1Home,
              )
              .map((ParentChildEdgeRoute edge) => edge.parentId)
              .toSet(),
          <PersonId>{PersonId('g1'), PersonId('g2')},
        );
        expect(
          layout.parentChildEdges.where(
            (ParentChildEdgeRoute edge) =>
                edge.childOccurrenceId != f1Home &&
                f1OccurrenceIds.contains(edge.childOccurrenceId),
          ),
          isEmpty,
        );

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
        // Non-lineage co-parenthood (adoptive mother) never forms a couple
        // unit or a couple anchor with the confirmed biological father (0047).
        expect(layout.units.where((LayoutUnit unit) => unit.isCouple), isEmpty);
        for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
          expect(edge.isCoupleAnchor, isFalse);
          final NodePosition parent = layout.primaryOccurrenceOf(
            edge.parentId,
          )!;
          expect(edge.parentOccurrenceId, parent.occurrenceId);
          expect(edge.start, parent.bounds.bottomCenter);
        }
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
        _expectDirectParentRows(tree, layout, reason: 'cousin marriage');
        _expectUnionPartnersOnOneRow(tree, layout, reason: 'cousin marriage');
        _expectCleanLayout(layout);
      },
    );

    test('F5: wife parents sit beside husband parents directly under grandparents, in both directions', () {
      for (final bool deeperOnHusbandSide in <bool>[true, false]) {
        final FamilyTree tree = asymmetricInLawTree(
          id: deeperOnHusbandSide ? 'deep-husband' : 'deep-wife',
          deeperOnHusbandSide: deeperOnHusbandSide,
        );
        final TreeLayout layout = TreeLayout.compute(tree);
        final String reason = deeperOnHusbandSide
            ? 'deep husband side'
            : 'deep wife side';
        final String deepGrandfather = deeperOnHusbandSide
            ? 'husbandGrandfather'
            : 'wifeGrandfather';
        final String deepGrandmother = deeperOnHusbandSide
            ? 'husbandGrandmother'
            : 'wifeGrandmother';

        expect(layout.generationCount, 3, reason: reason);
        for (final String id in <String>[deepGrandfather, deepGrandmother]) {
          expect(
            layout.primaryOccurrenceOf(PersonId(id))!.generation,
            0,
            reason: '$reason $id',
          );
        }
        final int parentsRow = layout
            .primaryOccurrenceOf(PersonId('husbandFather'))!
            .generation;
        expect(parentsRow, 1, reason: reason);
        for (final String id in <String>[
          'husbandFather',
          'husbandMother',
          'wifeFather',
          'wifeMother',
        ]) {
          expect(
            layout.primaryOccurrenceOf(PersonId(id))!.generation,
            parentsRow,
            reason: '$reason $id',
          );
        }
        for (final String id in <String>['husband', 'wife']) {
          expect(
            layout.primaryOccurrenceOf(PersonId(id))!.generation,
            2,
            reason: '$reason $id',
          );
        }
        for (final ParentLink link in tree.parentLinks) {
          expect(
            layout.primaryOccurrenceOf(link.childId)!.generation -
                layout.primaryOccurrenceOf(link.parentId)!.generation,
            1,
            reason: '$reason ${link.parentId.value}->${link.childId.value}',
          );
        }
        _expectAdjacentCouple(
          layout,
          layout.primaryOccurrenceOf(PersonId('husband'))!,
          layout.primaryOccurrenceOf(PersonId('wife'))!,
        );
        _expectCleanLayout(layout);
        _expectSameLayout(layout, TreeLayout.compute(_reversedTree(tree)));
      }
    });

    test('F5: polygamy and remarriage keep every spouse and parent row directly above', () {
      final FamilyTree tree = testTree(
        id: 'f5-polygamy',
        people: <Person>[
          testPerson('h', sex: PersonSex.male),
          testPerson('w1', sex: PersonSex.female),
          testPerson('w2', sex: PersonSex.female),
          testPerson('h2', sex: PersonSex.male),
          testPerson('hf', sex: PersonSex.male),
          testPerson('hm', sex: PersonSex.female),
          testPerson('w1f', sex: PersonSex.male),
          testPerson('w1m', sex: PersonSex.female),
          testPerson('w2f', sex: PersonSex.male),
          testPerson('w2m', sex: PersonSex.female),
          testPerson('hgf', sex: PersonSex.male),
          testPerson('hgm', sex: PersonSex.female),
          testPerson('c1', sex: PersonSex.male),
          testPerson('c2', sex: PersonSex.female),
          testPerson('c3', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('hgf', 'hf'),
          motherLink('hgm', 'hf'),
          fatherLink('hf', 'h'),
          motherLink('hm', 'h'),
          fatherLink('w1f', 'w1'),
          motherLink('w1m', 'w1'),
          fatherLink('w2f', 'w2'),
          motherLink('w2m', 'w2'),
          fatherLink('h', 'c1'),
          motherLink('w1', 'c1'),
          fatherLink('h', 'c2'),
          motherLink('w2', 'c2'),
          fatherLink('h2', 'c3'),
          motherLink('w1', 'c3'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'h', 'w1', state: UnionState.revocablyDivorced),
          testUnion('u2', 'h', 'w2'),
          testUnion('u3', 'h2', 'w1'),
          testUnion('u4', 'hgf', 'hgm'),
          testUnion('u5', 'hf', 'hm'),
          testUnion('u6', 'w1f', 'w1m'),
          testUnion('u7', 'w2f', 'w2m'),
        ],
      );
      final TreeLayout layout = TreeLayout.compute(tree);

      expect(layout.generationCount, 4);
      const Map<String, int> expected = <String, int>{
        'hgf': 0,
        'hgm': 0,
        'hf': 1,
        'hm': 1,
        'w1f': 1,
        'w1m': 1,
        'w2f': 1,
        'w2m': 1,
        'h': 2,
        'w1': 2,
        'w2': 2,
        'h2': 2,
        'c1': 3,
        'c2': 3,
        'c3': 3,
      };
      for (final MapEntry<String, int> entry in expected.entries) {
        for (final NodePosition node in layout.occurrencesOf(
          PersonId(entry.key),
        )) {
          expect(node.generation, entry.value, reason: entry.key);
        }
      }
      _expectDirectParentRows(tree, layout, reason: 'polygamy');
      _expectUnionPartnersOnOneRow(tree, layout, reason: 'polygamy');
      expect(layout.registry.repeatedPersonIds, <PersonId>[
        PersonId('h'),
        PersonId('w1'),
      ]);
      expect(layout.registry.occurrenceCountOf(PersonId('h')), 2);
      expect(layout.registry.occurrenceCountOf(PersonId('w1')), 2);
      _expectCleanLayout(layout);
      _expectSameLayout(layout, TreeLayout.compute(_reversedTree(tree)));
    });

    test('F5: single parent and uneven ancestor depths align directly above the couple', () {
      for (final bool singleMother in <bool>[true, false]) {
        final FamilyTree tree = testTree(
          id: singleMother ? 'f5-single-mother' : 'f5-single-father',
          people: <Person>[
            testPerson('child', sex: PersonSex.male),
            testPerson('spouse', sex: PersonSex.female),
            testPerson('deepGrandfather', sex: PersonSex.male),
            testPerson('deepGrandmother', sex: PersonSex.female),
            testPerson('spouseFather', sex: PersonSex.male),
            testPerson('spouseMother', sex: PersonSex.female),
            testPerson(
              'singleParent',
              sex: singleMother ? PersonSex.female : PersonSex.male,
            ),
          ],
          parentLinks: <ParentLink>[
            fatherLink('deepGrandfather', 'spouseFather'),
            motherLink('deepGrandmother', 'spouseFather'),
            fatherLink('spouseFather', 'spouse'),
            motherLink('spouseMother', 'spouse'),
            if (singleMother)
              motherLink('singleParent', 'child')
            else
              fatherLink('singleParent', 'child'),
          ],
          unions: <UnionPeriod>[
            testUnion('u-couple', 'child', 'spouse'),
            testUnion('u-spouse-parents', 'spouseFather', 'spouseMother'),
            testUnion(
              'u-spouse-grandparents',
              'deepGrandfather',
              'deepGrandmother',
            ),
          ],
        );
        final TreeLayout layout = TreeLayout.compute(tree);

        expect(layout.generationCount, 3);
        expect(
          layout.primaryOccurrenceOf(PersonId('deepGrandfather'))!.generation,
          0,
        );
        expect(
          layout.primaryOccurrenceOf(PersonId('deepGrandmother'))!.generation,
          0,
        );
        for (final String id in <String>[
          'spouseFather',
          'spouseMother',
          'singleParent',
        ]) {
          expect(
            layout.primaryOccurrenceOf(PersonId(id))!.generation,
            1,
            reason: id,
          );
        }
        for (final String id in <String>['child', 'spouse']) {
          expect(
            layout.primaryOccurrenceOf(PersonId(id))!.generation,
            2,
            reason: id,
          );
        }
        _expectDirectParentRows(tree, layout, reason: 'single parent');
        _expectUnionPartnersOnOneRow(tree, layout, reason: 'single parent');
        _expectCleanLayout(layout);
        _expectSameLayout(layout, TreeLayout.compute(_reversedTree(tree)));
      }
    });

    test('F5: co-parents without a union and uneven depths still align one row above', () {
      final FamilyTree tree = testTree(
        id: 'f5-coparents-uneven',
        people: <Person>[
          testPerson('g1', sex: PersonSex.male),
          testPerson('g2', sex: PersonSex.female),
          testPerson('ap', sex: PersonSex.male),
          testPerson('bp', sex: PersonSex.female),
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.female),
          testPerson('c'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('g1', 'ap'),
          motherLink('g2', 'ap'),
          fatherLink('ap', 'a'),
          motherLink('bp', 'b'),
          fatherLink('a', 'c'),
          motherLink('b', 'c'),
        ],
      );
      final TreeLayout layout = TreeLayout.compute(tree);

      expect(layout.unionEdges, isEmpty);
      expect(layout.generationCount, 4);
      for (final String id in <String>['g1', 'g2']) {
        expect(layout.primaryOccurrenceOf(PersonId(id))!.generation, 0);
      }
      for (final String id in <String>['ap', 'bp']) {
        expect(
          layout.primaryOccurrenceOf(PersonId(id))!.generation,
          1,
          reason: id,
        );
      }
      for (final String id in <String>['a', 'b']) {
        expect(
          layout.primaryOccurrenceOf(PersonId(id))!.generation,
          2,
          reason: id,
        );
      }
      expect(layout.primaryOccurrenceOf(PersonId('c'))!.generation, 3);
      _expectAdjacentCouple(
        layout,
        layout.primaryOccurrenceOf(PersonId('g1'))!,
        layout.primaryOccurrenceOf(PersonId('g2'))!,
      );
      _expectAdjacentCouple(
        layout,
        layout.primaryOccurrenceOf(PersonId('a'))!,
        layout.primaryOccurrenceOf(PersonId('b'))!,
      );
      _expectDirectParentRows(tree, layout, reason: 'co-parents');
      _expectCleanLayout(layout);
      _expectSameLayout(layout, TreeLayout.compute(_reversedTree(tree)));
    });

    test('F5: deep uneven ancestors, children, grandchildren and sibling order stay clean', () {
      final FamilyTree tree = testTree(
        id: 'f5-deep-uneven',
        people: <Person>[
          testPerson('ggf', sex: PersonSex.male),
          testPerson('gf', sex: PersonSex.male),
          testPerson('hf', sex: PersonSex.male),
          testPerson('hm', sex: PersonSex.female),
          testPerson('wf', sex: PersonSex.male),
          testPerson('wm', sex: PersonSex.female),
          testPerson('h', sex: PersonSex.male),
          testPerson('w', sex: PersonSex.female),
          Person(
            id: PersonId('olderSon'),
            displayName: 'olderSon',
            sex: PersonSex.male,
            birthDate: PartialDate.year(2000),
          ),
          Person(
            id: PersonId('youngerDaughter'),
            displayName: 'youngerDaughter',
            sex: PersonSex.female,
            birthDate: PartialDate.year(2004),
          ),
          testPerson('sonWife', sex: PersonSex.female),
          testPerson('grandson', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('ggf', 'gf'),
          fatherLink('gf', 'hf'),
          fatherLink('hf', 'h'),
          motherLink('hm', 'h'),
          fatherLink('wf', 'w'),
          motherLink('wm', 'w'),
          fatherLink('h', 'olderSon'),
          motherLink('w', 'olderSon'),
          fatherLink('h', 'youngerDaughter'),
          motherLink('w', 'youngerDaughter'),
          fatherLink('olderSon', 'grandson'),
          motherLink('sonWife', 'grandson'),
        ],
        unions: <UnionPeriod>[
          testUnion('u-hw', 'h', 'w'),
          testUnion('u-son', 'olderSon', 'sonWife'),
        ],
      );
      final TreeLayout layout = TreeLayout.compute(tree);

      expect(layout.generationCount, 6);
      const Map<String, int> expected = <String, int>{
        'ggf': 0,
        'gf': 1,
        'hf': 2,
        'hm': 2,
        'wf': 2,
        'wm': 2,
        'h': 3,
        'w': 3,
        'olderSon': 4,
        'youngerDaughter': 4,
        'sonWife': 4,
        'grandson': 5,
      };
      for (final MapEntry<String, int> entry in expected.entries) {
        expect(
          layout.primaryOccurrenceOf(PersonId(entry.key))!.generation,
          entry.value,
          reason: entry.key,
        );
      }
      _expectDirectParentRows(tree, layout, reason: 'deep uneven');
      _expectUnionPartnersOnOneRow(tree, layout, reason: 'deep uneven');
      expect(
        layout.primaryOccurrenceOf(PersonId('olderSon'))!.bounds.left,
        greaterThan(
          layout.primaryOccurrenceOf(PersonId('youngerDaughter'))!.bounds.left,
        ),
        reason: 'older sibling leads to the right in Arabic (0042)',
      );
      _expectCleanLayout(layout);
      _expectSameLayout(layout, TreeLayout.compute(_reversedTree(tree)));
    });

    test('F5: cross-generational marriage keeps each couple row and repeats identity when needed', () {
      final FamilyTree tree = testTree(
        id: 'f5-cross-generation',
        people: <Person>[
          testPerson('gf', sex: PersonSex.male),
          testPerson('gm', sex: PersonSex.female),
          testPerson('uncle', sex: PersonSex.male),
          testPerson('mother', sex: PersonSex.female),
          testPerson('niece', sex: PersonSex.female),
          testPerson('peerWife', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('gf', 'uncle'),
          motherLink('gm', 'uncle'),
          fatherLink('gf', 'mother'),
          motherLink('gm', 'mother'),
          motherLink('mother', 'niece'),
        ],
        unions: <UnionPeriod>[
          testUnion('u-grandparents', 'gf', 'gm'),
          testUnion('u-cross', 'uncle', 'niece'),
          testUnion('u-peer', 'uncle', 'peerWife'),
        ],
      );
      final TreeLayout layout = TreeLayout.compute(tree);

      expect(layout.generationCount, 3);
      expect(layout.primaryOccurrenceOf(PersonId('gf'))!.generation, 0);
      expect(layout.primaryOccurrenceOf(PersonId('gm'))!.generation, 0);
      expect(layout.primaryOccurrenceOf(PersonId('mother'))!.generation, 1);
      expect(layout.primaryOccurrenceOf(PersonId('niece'))!.generation, 2);
      expect(layout.primaryOccurrenceOf(PersonId('peerWife'))!.generation, 1);
      expect(layout.registry.occurrenceCountOf(PersonId('uncle')), 2);
      expect(
        layout
            .occurrencesOf(PersonId('uncle'))
            .map((NodePosition node) => node.generation)
            .toSet(),
        <int>{1, 2},
      );
      final NodePosition peerWife = layout.primaryOccurrenceOf(
        PersonId('peerWife'),
      )!;
      final NodePosition niece = layout.primaryOccurrenceOf(PersonId('niece'))!;
      final List<NodePosition> uncleOccurrences = layout.occurrencesOf(
        PersonId('uncle'),
      );
      expect(
        uncleOccurrences.where(
          (NodePosition node) => _areAdjacentCouple(layout, node, peerWife),
        ),
        hasLength(1),
      );
      expect(
        uncleOccurrences.where(
          (NodePosition node) => _areAdjacentCouple(layout, node, niece),
        ),
        hasLength(1),
      );
      for (final UnionPeriod union in tree.unions) {
        final NodePosition first = layout
            .occurrencesOf(union.personAId)
            .firstWhere(
              (NodePosition candidate) => layout
                  .occurrencesOf(union.personBId)
                  .any(
                    (NodePosition partner) =>
                        _areAdjacentCouple(layout, candidate, partner),
                  ),
            );
        final NodePosition second = layout
            .occurrencesOf(union.personBId)
            .firstWhere(
              (NodePosition candidate) =>
                  _areAdjacentCouple(layout, first, candidate),
            );
        expect(first.generation, second.generation, reason: union.id.value);
      }
      _expectCleanLayout(layout);
      _expectSameLayout(layout, TreeLayout.compute(_reversedTree(tree)));
    });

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
          greaterThanOrEqualTo(metrics.cardHeight + metrics.rowGap),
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
