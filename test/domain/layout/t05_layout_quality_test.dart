import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../../tool/perf_tree_generator.dart';
import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';
import '../../support/t05_layout_fixtures.dart';

class _Geo {
  const _Geo(this.sx, this.sy, this.ex, this.ey, this.pg, this.cg);
  final double sx;
  final double sy;
  final double ex;
  final double ey;
  final int pg;
  final int cg;
}

int _independentCrossings(TreeLayout layout) {
  final List<_Geo> geos = <_Geo>[];
  final Set<String> seen = <String>{};
  for (final ParentChildEdgeRoute route in layout.parentChildEdges) {
    final NodePosition parent = layout.registry.occurrenceById(
      route.parentOccurrenceId,
    )!;
    final NodePosition child = layout.registry.occurrenceById(
      route.childOccurrenceId,
    )!;
    final double sx = route.start.x;
    final double sy = route.start.y;
    final double ex = route.end.x;
    final double ey = route.end.y;
    final String key =
        '$sx|$sy|$ex|$ey|${parent.generation}|${child.generation}';
    if (!seen.add(key)) {
      continue;
    }
    geos.add(_Geo(sx, sy, ex, ey, parent.generation, child.generation));
  }
  int crossings = 0;
  for (int i = 0; i < geos.length; i++) {
    for (int j = i + 1; j < geos.length; j++) {
      final _Geo a = geos[i];
      final _Geo b = geos[j];
      if (a.pg != b.pg || a.cg != b.cg) {
        continue;
      }
      if ((a.sx - b.sx).abs() < 1e-9 && (a.sy - b.sy).abs() < 1e-9) {
        continue;
      }
      if ((a.ex - b.ex).abs() < 1e-9 && (a.ey - b.ey).abs() < 1e-9) {
        continue;
      }
      if ((a.sx - b.sx) * (a.ex - b.ex) < -1e-9) {
        crossings++;
      }
    }
  }
  return crossings;
}

int _independentSiblingSplits(FamilyTree tree, TreeLayout layout) {
  // Group sibling home occurrences by their parent id set and measure whether
  // their drawing units form a contiguous block in each row. Spouse cards
  // inside the same couple unit are part of that unit block and do not split
  // the sibling group.
  final Map<PersonId, Set<String>> parentsByChild = <PersonId, Set<String>>{};
  for (final ParentLink link in tree.parentLinks) {
    parentsByChild
        .putIfAbsent(link.childId, () => <String>{})
        .add(link.parentId.value);
  }
  final Map<String, String> unitOfOccurrence = <String, String>{};
  final Map<String, List<String>> unitsByRow = <String, List<String>>{};
  final Map<String, double> unitCenter = <String, double>{};
  for (final LayoutUnit unit in layout.units) {
    final String rowKey = '${unit.generation}';
    unitsByRow.putIfAbsent(rowKey, () => <String>[]).add(unit.key);
    double sum = 0;
    for (final OccurrenceId id in unit.occurrenceIds) {
      unitOfOccurrence[id.value] = unit.key;
      sum += layout.registry.occurrenceById(id)!.bounds.centerX;
    }
    unitCenter[unit.key] = sum / unit.occurrenceIds.length;
  }
  for (final List<String> row in unitsByRow.values) {
    row.sort((String a, String b) => unitCenter[a]!.compareTo(unitCenter[b]!));
  }
  final Map<String, Set<String>> groups = <String, Set<String>>{};
  for (final MapEntry<PersonId, Set<String>> entry in parentsByChild.entries) {
    if (entry.value.isEmpty) {
      continue;
    }
    final List<String> sorted = entry.value.toList()..sort();
    final NodePosition? home = layout.registry.primaryOccurrenceOf(entry.key);
    if (home == null) {
      continue;
    }
    final String? unitKey = unitOfOccurrence[home.occurrenceId.value];
    if (unitKey != null) {
      groups.putIfAbsent(sorted.join('+'), () => <String>{}).add(unitKey);
    }
  }
  int splits = 0;
  for (final Set<String> groupUnits in groups.values) {
    if (groupUnits.length < 2) {
      continue;
    }
    final String rowKey =
        '${layout.units.firstWhere((LayoutUnit u) => u.key == groupUnits.first).generation}';
    final List<String> row = unitsByRow[rowKey]!;
    final List<int> indices = <int>[
      for (final String unitKey in groupUnits) row.indexOf(unitKey),
    ]..sort();
    splits += (indices.last - indices.first + 1) - indices.length;
  }
  return splits;
}

double _meanDisplacement(TreeLayout previous, TreeLayout next) {
  // 0043 defines displacement against row-relative centres so a uniform row
  // or canvas shift does not count as movement.
  Map<int, double> rowMinimum(TreeLayout layout) {
    final Map<int, double> minimums = <int, double>{};
    for (final NodePosition node in layout.nodes) {
      final double center = node.bounds.centerX;
      final double? current = minimums[node.generation];
      if (current == null || center < current) {
        minimums[node.generation] = center;
      }
    }
    return minimums;
  }

  final Map<int, double> previousMins = rowMinimum(previous);
  final Map<int, double> nextMins = rowMinimum(next);
  int count = 0;
  double total = 0;
  for (final NodePosition old in previous.nodes) {
    if (!old.isPrimary) {
      continue;
    }
    final NodePosition? current = next.registry.occurrenceById(
      old.occurrenceId,
    );
    if (current == null) {
      continue;
    }
    final double oldRelative =
        old.bounds.centerX - previousMins[old.generation]!;
    final double newRelative =
        current.bounds.centerX - nextMins[current.generation]!;
    total += (newRelative - oldRelative).abs();
    count++;
  }
  return count == 0 ? 0 : total / count;
}

void main() {
  late QaFamilyDataset dataset;
  setUpAll(() {
    dataset = QaFamilyDataset.load();
  });

  test('crossing counts are zero where possible and never exceed frozen old values', () {
    final Map<String, int> oldCrossings = <String, int>{
      'multiMarriage': 4,
      'polygamy': 10,
      'hundred': 99,
    };
    final Map<String, FamilyTree> trees = <String, FamilyTree>{
      'base': domainTreeFromFixture(dataset.treeById('base')!),
      'affinity': domainTreeFromFixture(dataset.treeById('affinity')!),
      'ownerCore': ownerCoreScenarioTree(),
      'ownerInLaw': ownerInLawScenarioTree(),
      'ownerPhone': ownerPhoneScenarioTree(),
      'cousin': cousinMarriageTree(),
      'f5Husband': asymmetricInLawTree(
        id: 'f5-husband',
        deeperOnHusbandSide: true,
      ),
      'f5Wife': asymmetricInLawTree(id: 'f5-wife', deeperOnHusbandSide: false),
      'paternal': paternalMaternalTree(),
      'siblingAge': siblingAgeTree(),
      'crossGen': crossGenWithChildrenTree(),
      'isolated': isolatedCrossGenTree(),
      'multiMarriage': multiMarriageTree(),
      'polygamy': polygamyTree(),
      'hundred': hundredPersonTree(),
    };
    for (final MapEntry<String, FamilyTree> entry in trees.entries) {
      final TreeLayout layout = TreeLayout.compute(entry.value);
      final int independent = _independentCrossings(layout);
      expect(
        layout.stats.crossings,
        independent,
        reason: '${entry.key} stats crossings must match independent count',
      );
      if (oldCrossings.containsKey(entry.key)) {
        expect(
          independent,
          lessThanOrEqualTo(oldCrossings[entry.key]!),
          reason: '${entry.key} crossings regressed',
        );
      } else {
        expect(independent, 0, reason: '${entry.key} crossings');
      }
      expect(layout.stats.initialCrossings, greaterThanOrEqualTo(independent));
      expect(layout.stats.siblingSplits, 0, reason: '${entry.key} splits');
      expect(
        _independentSiblingSplits(entry.value, layout),
        0,
        reason: '${entry.key} independent splits',
      );
    }
  });

  test('centering deviation and weighted cost meet tightened 0043 bounds', () {
    // Tight geometric bounds:
    // - base/ownerCore: 0042 bound 0.1W = 13.6 (measured 0).
    // - ownerInLaw/ownerPhone: proven E1 lower bound 80/40 (0043 §2.1).
    // - cousin: one single-parent unit (136 wide) and one parent-couple unit
    //   (288 wide) in the same row have minimum anchor separation 236; their
    //   married children's cards are 152 apart, so the residual difference is
    //   84 and the tight lower bounds are max >= 42 and mean >= 21 over the
    //   four anchor groups; both are attained exactly.
    // - F5 asymmetric in-law: three anchor groups with the same 160 residual
    //   difference give tight lower bounds max >= 80 and mean >= 160/3.
    // - polygamy: the same geometry for the two parent couples whose children
    //   are spouses gives max >= 80; the seven-group mean floor is 160/7 and
    //   the solver attains both tight lower bounds (80 and ~22.857).
    // - multiMarriage: sibling cards c1, c2 (spaced >= 160) followed by c4
    //   must have y4 - mean(c1,c2) >= 240 against a 76px target offset;
    //   the triangle inequality gives max >= 82 and sum of the two group
    //   deviations >= 164, hence mean >= 164/5 = 32.8 over five groups.
    //   The equal-group-weight PAVA solver attains both tight bounds exactly
    //   (82 and 32.8); the original 68/34 pair is mathematically impossible.
    // - hundred: strengthened fixture meeting all 0042 §5 requirements passes
    //   the original 68/68 limits (measured ~42.0 / 5.6).
    final Map<String, (FamilyTree, double, double)> bounds =
        <String, (FamilyTree, double, double)>{
          'base': (
            domainTreeFromFixture(dataset.treeById('base')!),
            0.1 * 136,
            0.1 * 136,
          ),
          'ownerCore': (ownerCoreScenarioTree(), 0.1 * 136, 0.1 * 136),
          'affinity': (
            domainTreeFromFixture(dataset.treeById('affinity')!),
            0.5 * 136,
            0.25 * 136,
          ),
          'paternal': (paternalMaternalTree(), 0.5 * 136, 0.25 * 136),
          'siblingAge': (siblingAgeTree(), 0.5 * 136, 0.25 * 136),
          'crossGen': (crossGenWithChildrenTree(), 0.5 * 136, 0.25 * 136),
          'isolated': (isolatedCrossGenTree(), 0.5 * 136, 0.25 * 136),
          'ownerInLaw': (ownerInLawScenarioTree(), 80 + 1e-6, 40 + 1e-6),
          'ownerPhone': (ownerPhoneScenarioTree(), 80 + 1e-6, 40 + 1e-6),
          'cousin': (cousinMarriageTree(), 42 + 1e-6, 21 + 1e-6),
          'f5Husband': (
            asymmetricInLawTree(id: 'f5-husband', deeperOnHusbandSide: true),
            80 + 1e-6,
            160 / 3 + 1e-6,
          ),
          'f5Wife': (
            asymmetricInLawTree(id: 'f5-wife', deeperOnHusbandSide: false),
            80 + 1e-6,
            160 / 3 + 1e-6,
          ),
          'polygamy': (polygamyTree(), 80 + 1e-6, 160 / 7 + 1e-3),
          'multiMarriage': (multiMarriageTree(), 82 + 1e-6, 164 / 5 + 1e-6),
          'hundred': (hundredPersonTree(), 0.5 * 136, 0.5 * 136),
        };
    const double width = 136;
    for (final MapEntry<String, (FamilyTree, double, double)> entry
        in bounds.entries) {
      final (FamilyTree tree, double maxBound, double meanBound) = entry.value;
      final TreeLayout layout = TreeLayout.compute(tree);
      expect(
        layout.stats.centeringMax,
        lessThanOrEqualTo(maxBound),
        reason: '${entry.key} centeringMax',
      );
      expect(
        layout.stats.centeringMean,
        lessThanOrEqualTo(meanBound),
        reason: '${entry.key} centeringMean',
      );
      expect(layout.stats.centeringMax, greaterThanOrEqualTo(0));
      final double expectedCost =
          1000 * layout.stats.crossings +
          layout.stats.horizontalEdgeSpanSum / width +
          0.5 * layout.stats.displacementSum / width +
          500 * layout.stats.siblingSplits;
      expect(
        layout.stats.weightedCost,
        closeTo(expectedCost, 1e-6),
        reason: '${entry.key} cost formula',
      );
      expect(
        layout.stats.weightedCost,
        lessThanOrEqualTo(layout.stats.initialWeightedCost + 1e-6),
        reason: '${entry.key} weightedCost <= raw order cost',
      );
      expect(
        layout.stats.initialWeightedCost,
        greaterThan(0),
        reason: '${entry.key} raw order cost recorded',
      );
      expect(
        layout.stats.hardConstraintViolations,
        0,
        reason: '${entry.key} hard constraints',
      );
      expect(
        layout.stats.parentRowViolations,
        0,
        reason: '${entry.key} parent rows',
      );
    }
  });

  test(
    'previous layout stabilizes displacement and identical recompute is exact',
    () {
      final FamilyTree tree = ownerCoreScenarioTree();
      final TreeLayout first = TreeLayout.compute(tree);
      final TreeLayout again = TreeLayout.compute(tree, previous: first);
      expect(again.nodes, first.nodes);
      expect(again.edges, first.edges);
      expect(again.stats.displacementSum, closeTo(0, 1e-9));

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
            birthDate: null,
          ),
        ],
        parentLinks: <ParentLink>[
          ...tree.parentLinks,
          fatherLink('me', 'son2'),
          motherLink('wife', 'son2'),
        ],
        unions: tree.unions,
      );
      final TreeLayout withPrevious = TreeLayout.compute(
        withLeaf,
        previous: first,
      );
      final TreeLayout withoutPrevious = TreeLayout.compute(withLeaf);
      final double preservedWith = _meanDisplacement(first, withPrevious) / 136;
      final double preservedWithout =
          _meanDisplacement(first, withoutPrevious) / 136;
      expect(preservedWith, lessThanOrEqualTo(0.25));
      expect(preservedWith, lessThanOrEqualTo(preservedWithout + 1e-6));
      // Previous layout never breaks hard constraints.
      expect(withPrevious.stats.parentRowViolations, 0);
      expect(withPrevious.stats.hardConstraintViolations, 0);
      expect(withPrevious.stats.siblingSplits, 0);
    },
  );

  test('parent row invariant holds for every fixture', () {
    final List<FamilyTree> trees = <FamilyTree>[
      domainTreeFromFixture(dataset.treeById('base')!),
      domainTreeFromFixture(dataset.treeById('affinity')!),
      ownerCoreScenarioTree(),
      ownerInLawScenarioTree(),
      paternalMaternalTree(),
      siblingAgeTree(),
      crossGenWithChildrenTree(),
      isolatedCrossGenTree(),
      multiMarriageTree(),
      polygamyTree(),
      hundredPersonTree(),
    ];
    for (final FamilyTree tree in trees) {
      final TreeLayout layout = TreeLayout.compute(tree);
      expect(layout.stats.parentRowViolations, 0, reason: tree.id.value);
      for (final ParentLink link in tree.parentLinks) {
        final Iterable<NodePosition> parents = layout.occurrencesOf(
          link.parentId,
        );
        final Iterable<NodePosition> children = layout.occurrencesOf(
          link.childId,
        );
        final int maxParent = parents
            .map((NodePosition n) => n.generation)
            .reduce(math.max);
        final int minChild = children
            .map((NodePosition n) => n.generation)
            .reduce(math.min);
        expect(
          maxParent,
          lessThan(minChild),
          reason:
              '${tree.id.value} ${link.parentId.value}->${link.childId.value}',
        );
      }
    }
  });

  test('performance bounds: 100-person median <=150ms and 10k <=3s with preserved shape', () {
    final FamilyTree hundred = hundredPersonTree();
    final TreeLayout warm = TreeLayout.compute(hundred);
    expect(warm.registry.distinctPersonCount, 100);
    final List<int> times = <int>[];
    for (int i = 0; i < 5; i++) {
      final Stopwatch watch = Stopwatch()..start();
      TreeLayout.compute(hundred);
      watch.stop();
      times.add(watch.elapsedMicroseconds);
    }
    times.sort();
    final double medianMs = times[2] / 1000;
    expect(medianMs, lessThanOrEqualTo(150), reason: 'median ${medianMs}ms');

    final PerfTreeFixture fixture = PerfTreeFixture.generate();
    final Stopwatch tenK = Stopwatch()..start();
    final TreeLayout layout = TreeLayout.compute(fixture.tree);
    tenK.stop();
    expect(tenK.elapsedMilliseconds, lessThanOrEqualTo(3000));
    expect(layout.nodes, hasLength(10000));
    expect(layout.edges, hasLength(24400));
    expect(layout.generationCount, 9);
    expect(layout.registry.distinctPersonCount, 10000);
    expect(layout.stats.parentRowViolations, 0);
    expect(layout.stats.hardConstraintViolations, 0);
  });
}
