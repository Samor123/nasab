import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/rules/lineage_path_rules.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../../tool/perf_tree_generator.dart';

void main() {
  late PerfTreeFixture fixture;
  late TreeLayout layout;

  setUpAll(() {
    fixture = PerfTreeFixture.generate();
    layout = TreeLayout.compute(fixture.tree);
  });

  test('fixed-seed 10k fixture is deterministic and richly shaped', () {
    expect(fixture.seed, PerfTreeFixture.defaultSeed);
    expect(fixture.personCount, 10000);
    expect(fixture.tree.people, hasLength(10000));
    expect(fixture.tree.parentLinks, hasLength(19400));
    expect(fixture.unionCount, 5000);
    expect(fixture.cousinUnionCount, 1570);
    expect(fixture.photoCount, 4018);
    expect(fixture.generationSizes, <int>[
      300,
      700,
      1300,
      2000,
      2200,
      1800,
      1100,
      500,
      100,
    ]);
    expect(fixture.tree.unions, hasLength(5000));
    expect(
      fixture.tree.people.where((Person p) => p.photoRef != null),
      hasLength(4018),
    );

    final PerfTreeFixture second = PerfTreeFixture.generate();
    expect(
      second.tree.people.map((Person p) => '${p.id.value}:${p.displayName}'),
      fixture.tree.people.map((Person p) => '${p.id.value}:${p.displayName}'),
    );
    expect(second.tree.parentLinks, fixture.tree.parentLinks);
    expect(second.tree.unions, fixture.tree.unions);
  });

  test('10k layout keeps every card separate across nine wide rows', () {
    expect(layout.nodes, hasLength(10000));
    expect(layout.edges, hasLength(24400));
    expect(layout.generationCount, 9);
    expect(layout.registry.distinctPersonCount, 10000);
    expect(layout.registry.totalOccurrenceCount, 10000);

    final Map<int, List<NodePosition>> rows = <int, List<NodePosition>>{};
    for (final NodePosition node in layout.nodes) {
      rows.putIfAbsent(node.generation, () => <NodePosition>[]).add(node);
    }
    expect(rows.keys.toList()..sort(), <int>[0, 1, 2, 3, 4, 5, 6, 7, 8]);
    for (final List<NodePosition> row in rows.values) {
      row.sort(
        (NodePosition a, NodePosition b) =>
            a.bounds.left.compareTo(b.bounds.left),
      );
      for (int i = 1; i < row.length; i++) {
        expect(
          row[i - 1].bounds.right < row[i].bounds.left,
          isTrue,
          reason: 'overlap at generation ${row[i].generation} index $i',
        );
      }
    }
  });

  test('lazy perspective resolves visible targets like KinshipEngine', () {
    final PersonId centerId = fixture.tree.people[4999].id;
    final PerspectiveRequest request = PerspectiveRequest(
      treeId: fixture.tree.id,
      restoreGeneration: 0,
      dataRevision: 0,
      centerId: centerId,
      requestSequence: 1,
    );
    final PerspectiveSnapshot snapshot = const PerspectiveComputer().compute(
      fixture.tree,
      request,
    );
    expect(snapshot.targetIds, hasLength(10000));
    expect(snapshot.resolutionFor(PersonId('missing')), isNull);

    final KinshipEngine engine = KinshipEngine(fixture.tree);
    final List<PersonId> sample = <PersonId>[
      centerId,
      fixture.tree.people[0].id,
      fixture.tree.people[4998].id,
      fixture.tree.people[5000].id,
      fixture.tree.people.last.id,
    ];
    for (final PersonId targetId in sample) {
      final KinshipResolution expected = engine.resolve(
        centerId: centerId,
        targetId: targetId,
      );
      expect(
        snapshot.resolutionFor(targetId),
        expected,
        reason: targetId.value,
      );
    }
  });

  test('confirmed-lineage index is reused per immutable tree instance', () {
    expect(
      identical(LineagePathIndex(fixture.tree), LineagePathIndex(fixture.tree)),
      isTrue,
    );
    expect(
      identical(
        LineagePathIndex(fixture.tree),
        LineagePathIndex(PerfTreeFixture.generate().tree),
      ),
      isFalse,
    );
  });
}
