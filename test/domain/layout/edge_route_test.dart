import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';

import '../../support/kinship_builders.dart';

void main() {
  group('LayoutEdgeId', () {
    test('is a validated value object', () {
      expect(LayoutEdgeId('e1'), LayoutEdgeId('e1'));
      expect(LayoutEdgeId('e1').hashCode, LayoutEdgeId('e1').hashCode);
      expect(LayoutEdgeId('e1'), isNot(LayoutEdgeId('e2')));
      expect(() => LayoutEdgeId(''), throwsArgumentError);
      expect(() => LayoutEdgeId(' e1'), throwsArgumentError);
    });
  });

  group('ParentChildEdgeRoute', () {
    test('keeps link metadata, occurrences and immutable points', () {
      final ParentLink link = fatherLink('p1', 'p2');
      final List<LayoutPoint> points = <LayoutPoint>[
        const LayoutPoint(10, 20),
        const LayoutPoint(10, 30),
        const LayoutPoint(40, 30),
        const LayoutPoint(40, 50),
      ];
      final ParentChildEdgeRoute route = ParentChildEdgeRoute(
        id: LayoutEdgeId('parent:p1'),
        points: points,
        parentLink: link,
        parentOccurrenceId: OccurrenceId('occ:0'),
        childOccurrenceId: OccurrenceId('occ:1'),
      );
      points.add(const LayoutPoint(0, 0));

      expect(route.kind, LayoutEdgeKind.parentChild);
      expect(route.parentLink, link);
      expect(route.parentId.value, 'p1');
      expect(route.childId.value, 'p2');
      expect(route.parentOccurrenceId.value, 'occ:0');
      expect(route.childOccurrenceId.value, 'occ:1');
      expect(route.points, hasLength(4));
      expect(
        () => route.points.add(const LayoutPoint(1, 1)),
        throwsUnsupportedError,
      );
      expect(route.start, const LayoutPoint(10, 20));
      expect(route.end, const LayoutPoint(40, 50));
      expect(route.length, closeTo(10 + 30 + 20, 1e-9));
    });

    test('compares by value and rejects malformed routes', () {
      final ParentLink link = fatherLink('p1', 'p2');
      ParentChildEdgeRoute build() => ParentChildEdgeRoute(
        id: LayoutEdgeId('parent:p1'),
        points: const <LayoutPoint>[LayoutPoint(10, 20), LayoutPoint(10, 50)],
        parentLink: link,
        parentOccurrenceId: OccurrenceId('occ:0'),
        childOccurrenceId: OccurrenceId('occ:1'),
      );
      final ParentChildEdgeRoute first = build();
      final ParentChildEdgeRoute second = build();

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(
        () => ParentChildEdgeRoute(
          id: LayoutEdgeId('x'),
          points: const <LayoutPoint>[LayoutPoint(0, 0)],
          parentLink: link,
          parentOccurrenceId: OccurrenceId('occ:0'),
          childOccurrenceId: OccurrenceId('occ:1'),
        ),
        throwsArgumentError,
      );
      expect(
        () => ParentChildEdgeRoute(
          id: LayoutEdgeId('x'),
          points: const <LayoutPoint>[
            LayoutPoint(0, double.infinity),
            LayoutPoint(0, 10),
          ],
          parentLink: link,
          parentOccurrenceId: OccurrenceId('occ:0'),
          childOccurrenceId: OccurrenceId('occ:1'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('UnionEdgeRoute', () {
    test('keeps union metadata and compares by value', () {
      final UnionPeriod union = testUnion(
        'u1',
        'p1',
        'p2',
        state: UnionState.revocablyDivorced,
      );
      UnionEdgeRoute build() => UnionEdgeRoute(
        id: LayoutEdgeId('union:u1'),
        points: const <LayoutPoint>[LayoutPoint(100, 50), LayoutPoint(120, 50)],
        union: union,
        personAOccurrenceId: OccurrenceId('occ:0'),
        personBOccurrenceId: OccurrenceId('occ:1'),
      );
      final UnionEdgeRoute first = build();
      final UnionEdgeRoute second = build();

      expect(first.kind, LayoutEdgeKind.union);
      expect(first.union, union);
      expect(first.personAOccurrenceId.value, 'occ:0');
      expect(first.personBOccurrenceId.value, 'occ:1');
      expect(first.start, const LayoutPoint(100, 50));
      expect(first.end, const LayoutPoint(120, 50));
      expect(first.length, 20);
      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first.toString(), 'UnionEdgeRoute(union:u1, occ:0 <-> occ:1)');
    });
  });
}
