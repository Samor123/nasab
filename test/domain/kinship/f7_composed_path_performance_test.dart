import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/rules/composed_path_rules.dart';
import 'package:nasab/domain/kinship/search_limits.dart';

import '../../../tool/perf_tree_generator.dart';
import '../../support/kinship_builders.dart';

FamilyTree _wideChildFamily(int childCount) {
  final List<Person> people = <Person>[
    testPerson('father', sex: PersonSex.male),
    testPerson('mother', sex: PersonSex.female),
    for (int index = 0; index < childCount; index++)
      testPerson(
        'c$index',
        sex: index.isEven ? PersonSex.male : PersonSex.female,
      ),
  ];
  final List<ParentLink> links = <ParentLink>[
    for (int index = 0; index < childCount; index++) ...<ParentLink>[
      fatherLink('father', 'c$index'),
      motherLink('mother', 'c$index'),
    ],
  ];
  return testTree(
    id: 'wide_$childCount',
    people: people,
    parentLinks: links,
    unions: <UnionPeriod>[testUnion('u_parents', 'father', 'mother')],
  );
}

/// A fast-to-build fully connected 10,000-person synthetic tree: one confirmed
/// component in which 40 shallow co-parent targets require a composed route
/// (`salem -> child -> coParent`), while the remaining people are named
/// siblings of the center's wife. The graph is shallow and acyclic so the
/// measurement isolates F7 search and label work from the existing deep
/// lineage-path rules.
FamilyTree _fastTenThousandTree() {
  final List<Person> people = <Person>[
    testPerson('salem', sex: PersonSex.male, name: 'سالم'),
    testPerson('hind', sex: PersonSex.female, name: 'هند'),
    testPerson('hf', sex: PersonSex.male, name: 'والد هند'),
    testPerson('hm', sex: PersonSex.female, name: 'والدة هند'),
  ];
  final List<ParentLink> links = <ParentLink>[
    fatherLink('hf', 'hind'),
    motherLink('hm', 'hind'),
  ];
  final List<UnionPeriod> unions = <UnionPeriod>[
    testUnion('u_salem_hind', 'salem', 'hind'),
  ];
  for (int index = 0; index < 40; index++) {
    final String child = 'child$index';
    final String coParent = 'coParent$index';
    people.addAll(<Person>[
      testPerson(child, sex: index.isEven ? PersonSex.male : PersonSex.female),
      testPerson(coParent, sex: PersonSex.female),
    ]);
    links.addAll(<ParentLink>[
      fatherLink('salem', child),
      motherLink(coParent, child),
    ]);
  }
  for (int index = 0; people.length < 10000; index++) {
    final String extraSibling = 'extraSibling$index';
    people.add(
      testPerson(
        extraSibling,
        sex: index.isEven ? PersonSex.male : PersonSex.female,
      ),
    );
    links.addAll(<ParentLink>[
      fatherLink('hf', extraSibling),
      motherLink('hm', extraSibling),
    ]);
  }
  return FamilyTree.fromParts(
    id: FamilyTreeId('fast_10k'),
    name: 'fast_10k',
    people: people,
    parentLinks: links,
    unions: unions,
  );
}

void main() {
  test('5000-child family stays linear without material sibling edges', () {
    final FamilyTree tree = _wideChildFamily(5000);
    final Stopwatch buildWatch = Stopwatch()..start();
    final ComposedPathSearch search = const ComposedPathRules().search(
      tree: tree,
      centerId: PersonId('c0'),
      limits: const KinshipSearchLimits(),
    );
    final ComposedPathEvidence? siblingRoute = search.evidenceFor(
      PersonId('c4999'),
    );
    buildWatch.stop();
    expect(siblingRoute, isNotNull);
    expect(siblingRoute!.steps, hasLength(1));
    expect(siblingRoute.steps.single.fromPersonId, PersonId('c0'));
    expect(siblingRoute.steps.single.toPersonId, PersonId('c4999'));
    expect(siblingRoute.steps.single.siblingEvidence!.kind, SiblingKind.full);
    expect(
      siblingRoute.steps.single.siblingEvidence!.sharedParentIds,
      hasLength(2),
    );
    // ignore: avoid_print
    print('F7_BENCH_5000_children_ms=${buildWatch.elapsedMilliseconds}');
    expect(buildWatch.elapsedMilliseconds, lessThan(2000));
  });

  test('10k tree: 40 visible targets and complete snapshot within budgets', () {
    final FamilyTree tree = _fastTenThousandTree();
    expect(tree.people, hasLength(10000));
    final List<PersonId> targets = <PersonId>[
      for (int index = 0; index < 40; index++) PersonId('coParent$index'),
    ];
    final KinshipEngine engine = KinshipEngine(tree);
    final Stopwatch targetsWatch = Stopwatch()..start();
    for (final PersonId targetId in targets) {
      final KinshipResolution resolution = engine.resolve(
        centerId: PersonId('salem'),
        targetId: targetId,
      );
      expect(resolution.primaryCode, RelationCode.composedPath);
    }
    targetsWatch.stop();
    // ignore: avoid_print
    print('F7_BENCH_40_targets_ms=${targetsWatch.elapsedMilliseconds}');
    expect(targetsWatch.elapsedMilliseconds, lessThanOrEqualTo(150));
    expect(engine.composedSearchBuildCount, 1);

    final PerspectiveRequest request = PerspectiveRequest(
      treeId: tree.id,
      restoreGeneration: 0,
      dataRevision: 0,
      centerId: PersonId('salem'),
      requestSequence: 1,
    );
    final Stopwatch snapshotWatch = Stopwatch()..start();
    final PerspectiveSnapshot snapshot = const PerspectiveComputer().compute(
      tree,
      request,
    );
    final int count = snapshot.resolutions.length;
    snapshotWatch.stop();
    // ignore: avoid_print
    print('F7_BENCH_snapshot_10k_ms=${snapshotWatch.elapsedMilliseconds}');
    expect(count, 10000);
    expect(snapshotWatch.elapsedMilliseconds, lessThanOrEqualTo(900));
  });

  test(
    'dense cousin-marriage tree stays bounded and produces simple routes',
    () {
      final PerfTreeFixture fixture = PerfTreeFixture.generate(
        personCount: 600,
        treeId: 'f7_dense_cousins',
        treeName: 'f7 dense cousins',
      );
      expect(fixture.tree.people, hasLength(600));
      expect(fixture.cousinUnionCount, greaterThan(0));
      final PersonId centerId = fixture.tree.people[300].id;
      final Stopwatch watch = Stopwatch()..start();
      final ComposedPathSearch search = const ComposedPathRules().search(
        tree: fixture.tree,
        centerId: centerId,
        limits: const KinshipSearchLimits(),
      );
      search.exhaust();
      watch.stop();
      expect(search.isComplete, isTrue);
      expect(search.reachedPersonCount, greaterThan(1));
      int composedTargets = 0;
      for (final Person person in fixture.tree.people) {
        final ComposedPathEvidence? evidence = search.evidenceFor(person.id);
        if (evidence == null) continue;
        composedTargets++;
        final List<PersonId> visited = <PersonId>[
          evidence.steps.first.fromPersonId,
          for (final ComposedPathStep step in evidence.steps) step.toPersonId,
        ];
        expect(visited.toSet(), hasLength(visited.length));
      }
      expect(composedTargets, greaterThan(1));
      // ignore: avoid_print
      print(
        'F7_BENCH_dense_600_ms=${watch.elapsedMilliseconds} '
        'reached=${search.reachedPersonCount} composed=$composedTargets',
      );
      expect(watch.elapsedMilliseconds, lessThan(2000));
    },
  );
}
