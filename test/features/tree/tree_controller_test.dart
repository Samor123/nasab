import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

const PerspectiveComputer _computer = PerspectiveComputer();

Future<void> _drain() => Future<void>.delayed(Duration.zero);

bool _sameStringList(List<String> first, List<String> second) {
  if (first.length != second.length) {
    return false;
  }
  for (int i = 0; i < first.length; i++) {
    if (first[i] != second[i]) {
      return false;
    }
  }
  return true;
}

Map<String, RelationCode> _codes(
  TreeController controller,
  Iterable<String> ids,
) => <String, RelationCode>{
  for (final String id in ids)
    id: controller.resolutionFor(PersonId(id))!.primaryCode,
};

Map<String, LayoutRect> _rects(TreeLayout layout) => <String, LayoutRect>{
  for (final NodePosition node in layout.nodes)
    node.occurrenceId.value: node.bounds,
};

List<String> _occurrenceIds(TreeLayout layout) => <String>[
  for (final NodePosition node in layout.nodes) node.occurrenceId.value,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FamilyTree base;
  late FamilyTree affinity;

  setUpAll(() {
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
  });

  test('F5: center changes recompute proximity layout and keep positions when row ranks stay unchanged', () {
    final FamilyTree tree = asymmetricInLawTree(
      id: 'f5-stable',
      deeperOnHusbandSide: true,
    );
    final TreeController controller = TreeController(
      tree: tree,
      initialCenterId: PersonId('husband'),
    );
    addTearDown(controller.dispose);

    Map<String, LayoutRect> before = _rects(controller.layout);
    expect(before, isNotEmpty);
    List<String> rowOrder(TreeLayout layout) {
      final Map<int, List<NodePosition>> rows = <int, List<NodePosition>>{};
      for (final NodePosition node in layout.nodes) {
        if (node.isPrimary) {
          rows.putIfAbsent(node.generation, () => <NodePosition>[]).add(node);
        }
      }
      return <String>[
        for (final int generation in rows.keys.toList()..sort())
          (rows[generation]!..sort(
                (NodePosition a, NodePosition b) =>
                    a.bounds.centerX.compareTo(b.bounds.centerX),
              ))
              .map((NodePosition n) => n.personId.value)
              .join(','),
      ];
    }

    for (final String id in <String>[
      'wife',
      'wifeFather',
      'husbandGrandfather',
      'wifeMother',
      'husband',
    ]) {
      final List<String> orderBefore = rowOrder(controller.layout);
      controller.selectCenter(PersonId(id));
      expect(controller.layout.centerId, PersonId(id));
      expect(controller.centerId, PersonId(id));
      final Map<String, LayoutRect> after = _rects(controller.layout);
      expect(after.keys.toSet(), before.keys.toSet());
      expect(controller.layout.stats.hardConstraintViolations, 0);
      expect(controller.layout.stats.siblingSplits, 0);
      expect(controller.layout.stats.parentRowViolations, 0);
      expect(
        controller.layout.stats.proximityInversions,
        lessThanOrEqualTo(controller.layout.stats.initialProximityInversions),
      );
      if (_sameStringList(orderBefore, rowOrder(controller.layout))) {
        int stable = 0;
        for (final MapEntry<String, LayoutRect> entry in before.entries) {
          final LayoutRect? current = after[entry.key];
          if (current != null &&
              (current.left - entry.value.left).abs() <= 1e-6 &&
              (current.top - entry.value.top).abs() <= 1e-6 &&
              (current.width - entry.value.width).abs() <= 1e-6 &&
              (current.height - entry.value.height).abs() <= 1e-6) {
            stable++;
          }
        }
        expect(
          stable / before.length,
          greaterThanOrEqualTo(0.8),
          reason: 'center $id changed no row rank but moved too many cards',
        );
      }
      before = after;
    }
  });

  test(
    'initial perspective and center changes keep layout positions stable',
    () {
      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p3'),
      );
      addTearDown(controller.dispose);

      expect(controller.centerId, PersonId('p3'));
      expect(controller.isPending, isFalse);
      expect(controller.requestSequence, 1);
      expect(controller.restoreGeneration, 0);
      expect(controller.dataRevision, 0);
      expect(controller.snapshot, isNotNull);
      expect(controller.snapshot!.centerId, PersonId('p3'));
      expect(controller.snapshot!.requestSequence, 1);
      expect(controller.layout.nodes, hasLength(8));
      expect(
        _codes(controller, <String>['p1', 'p2', 'p4', 'p5', 'p6', 'p7', 'p8']),
        <String, RelationCode>{
          'p1': RelationCode.father,
          'p2': RelationCode.mother,
          'p4': RelationCode.fullBrother,
          'p5': RelationCode.fullSister,
          'p6': RelationCode.wife,
          'p7': RelationCode.son,
          'p8': RelationCode.daughter,
        },
      );
      expect(
        controller.resolutionFor(PersonId('p3'))!.primaryCode,
        RelationCode.undetermined,
      );

      final TreeLayout layoutBefore = controller.layout;
      final Map<String, LayoutRect> rectsBefore = _rects(layoutBefore);
      final Map<String, String> primaryOccurrencesBefore = <String, String>{
        for (final Person person in base.people)
          person.id.value: layoutBefore.registry
              .primaryOccurrenceOf(person.id)!
              .occurrenceId
              .value,
      };

      controller.selectCenter(PersonId('p7'));
      expect(controller.centerId, PersonId('p7'));
      expect(controller.requestSequence, 2);
      expect(controller.snapshot!.centerId, PersonId('p7'));
      expect(
        controller.resolutionFor(PersonId('p7'))!.primaryCode,
        RelationCode.undetermined,
      );
      expect(
        _codes(controller, <String>['p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p8']),
        <String, RelationCode>{
          'p1': RelationCode.paternalGrandfather,
          'p2': RelationCode.paternalGrandmother,
          'p3': RelationCode.father,
          'p4': RelationCode.paternalUncle,
          'p5': RelationCode.paternalAunt,
          'p6': RelationCode.mother,
          'p8': RelationCode.fullSister,
        },
      );
      // L01/0045: changing the center alone recomputes the proximity layout
      // with the new center while keeping the same cards and fresh labels.
      expect(identical(controller.layout, layoutBefore), isFalse);
      expect(controller.layout.centerId, PersonId('p7'));
      expect(controller.layout.centerOccurrenceId, isNotNull);
      expect(_rects(controller.layout).keys.toSet(), rectsBefore.keys.toSet());

      final Map<String, RelationCode> omarCodes = _codes(controller, <String>[
        'p1',
        'p2',
        'p3',
        'p4',
        'p5',
        'p6',
        'p7',
        'p8',
      ]);
      controller.selectCenter(PersonId('p4'));
      expect(controller.centerId, PersonId('p4'));
      expect(controller.requestSequence, 3);
      expect(
        _codes(controller, <String>['p6', 'p7', 'p8']),
        <String, RelationCode>{
          'p6': RelationCode.brothersWife,
          'p7': RelationCode.brothersSon,
          'p8': RelationCode.brothersDaughter,
        },
      );
      final Map<String, RelationCode> khalidCodes = _codes(controller, <String>[
        'p1',
        'p2',
        'p3',
        'p4',
        'p5',
        'p6',
        'p7',
        'p8',
      ]);
      for (final String id in omarCodes.keys) {
        expect(
          khalidCodes[id],
          isNot(omarCodes[id]),
          reason: 'no Omar-perspective meaning should remain for $id',
        );
      }
      expect(identical(controller.layout, layoutBefore), isFalse);
      expect(controller.layout.centerId, PersonId('p4'));
      expect(_rects(controller.layout).keys.toSet(), rectsBefore.keys.toSet());

      controller.selectCenter(PersonId('p5'));
      expect(_codes(controller, <String>['p7']), <String, RelationCode>{
        'p7': RelationCode.brothersSon,
      });
      controller.selectCenter(PersonId('p7'));
      expect(_codes(controller, <String>['p5']), <String, RelationCode>{
        'p5': RelationCode.paternalAunt,
      });
      expect(identical(controller.layout, layoutBefore), isFalse);
      expect(controller.layout.centerId, PersonId('p7'));
      expect(_rects(controller.layout).keys.toSet(), rectsBefore.keys.toSet());
      expect(<String, String>{
        for (final Person person in base.people)
          person.id.value: controller.layout.registry
              .primaryOccurrenceOf(person.id)!
              .occurrenceId
              .value,
      }, primaryOccurrencesBefore);
    },
  );

  test('rapid consecutive center changes end on the last person with stable branches', () {
    final TreeController controller = TreeController(
      tree: base,
      initialCenterId: PersonId('p3'),
    );
    addTearDown(controller.dispose);
    final TreeLayout layoutBefore = controller.layout;
    final Map<String, LayoutRect> rectsBefore = _rects(layoutBefore);
    int notifications = 0;
    controller.addListener(() => notifications++);

    const List<String> sequence = <String>[
      'p7',
      'p4',
      'p5',
      'p7',
      'p3',
      'p4',
      'p7',
      'p5',
      'p3',
      'p4',
      'p7',
      'p5',
      'p3',
      'p4',
      'p7',
      'p3',
      'p5',
      'p4',
      'p7',
      'p5',
      'p7',
    ];
    for (final String id in sequence) {
      controller.selectCenter(PersonId(id));
    }
    expect(controller.centerId, PersonId('p7'));
    expect(controller.requestSequence, 1 + sequence.length);
    expect(notifications, sequence.length);
    expect(controller.snapshot!.centerId, PersonId('p7'));
    expect(controller.snapshot!.requestSequence, 1 + sequence.length);
    expect(
      _codes(controller, <String>['p3', 'p4', 'p5', 'p8']),
      <String, RelationCode>{
        'p3': RelationCode.father,
        'p4': RelationCode.paternalUncle,
        'p5': RelationCode.paternalAunt,
        'p8': RelationCode.fullSister,
      },
    );
    expect(identical(controller.layout, layoutBefore), isFalse);
    expect(controller.layout.centerId, PersonId('p7'));
    expect(_rects(controller.layout).keys.toSet(), rectsBefore.keys.toSet());

    controller.selectCenter(PersonId('p7'));
    expect(notifications, sequence.length);
    expect(controller.requestSequence, 1 + sequence.length);
  });

  test(
    're-selecting the current center is a no-op and unknown centers throw',
    () {
      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p3'),
      );
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      final PerspectiveSnapshot snapshot = controller.snapshot!;
      controller.selectCenter(PersonId('p3'));
      expect(notifications, 0);
      expect(controller.requestSequence, 1);
      expect(controller.snapshot, same(snapshot));

      expect(
        () => controller.selectCenter(PersonId('missing')),
        throwsArgumentError,
      );
      expect(controller.centerId, PersonId('p3'));
      expect(controller.requestSequence, 1);
      expect(notifications, 0);
      expect(controller.snapshot, same(snapshot));
    },
  );

  test(
    'empty tree has no center and updateTree handles edit and replacement',
    () {
      final FamilyTree empty = FamilyTree.create(
        id: FamilyTreeId('empty'),
        name: 'empty',
      );
      final TreeController controller = TreeController(tree: empty);
      addTearDown(controller.dispose);
      expect(controller.centerId, isNull);
      expect(controller.snapshot, isNull);
      expect(controller.isPending, isFalse);
      expect(controller.requestSequence, 0);
      expect(controller.layout.nodes, isEmpty);
      expect(
        () => controller.selectCenter(PersonId('p1')),
        throwsArgumentError,
      );

      final FamilyTree edited = acceptedTree(
        base.tryAddPerson(testPerson('p9', sex: PersonSex.male, name: 'محمود')),
      );
      controller.updateTree(base);
      expect(controller.tree.id, FamilyTreeId('base'));
      expect(controller.centerId, PersonId('p1'));
      expect(controller.snapshot, isNotNull);
      expect(controller.layout.nodes, hasLength(8));
      controller.selectCenter(PersonId('p3'));
      expect(controller.centerId, PersonId('p3'));
      final int sequenceBeforeEdit = controller.requestSequence;

      controller.updateTree(edited);
      expect(controller.tree, same(edited));
      expect(controller.centerId, PersonId('p3'));
      expect(controller.dataRevision, 1);
      expect(controller.requestSequence, sequenceBeforeEdit + 1);
      expect(controller.snapshot, isNotNull);
      expect(controller.snapshot!.requestSequence, sequenceBeforeEdit + 1);
      expect(controller.layout.nodes, hasLength(9));
      expect(controller.resolutionFor(PersonId('p9')), isNotNull);
      expect(
        controller.resolutionFor(PersonId('p1'))!.primaryCode,
        RelationCode.father,
      );

      controller.updateTree(affinity);
      expect(controller.tree.id, FamilyTreeId('affinity'));
      expect(controller.centerId, PersonId('p1'));
      expect(controller.restoreGeneration, 0);
      expect(controller.dataRevision, 0);
      expect(controller.snapshot, isNotNull);
      expect(controller.layout.nodes, hasLength(8));
    },
  );

  test('U02 async results for Ahmad-Omar-Ahmad and an edit during the first request are ignored', () async {
    final List<
      ({
        FamilyTree tree,
        PerspectiveRequest request,
        Completer<PerspectiveSnapshot> completer,
      })
    >
    pending =
        <
          ({
            FamilyTree tree,
            PerspectiveRequest request,
            Completer<PerspectiveSnapshot> completer,
          })
        >[];
    FutureOr<PerspectiveSnapshot> resolver(
      FamilyTree tree,
      PerspectiveRequest request,
    ) {
      if (request.requestSequence == 1) {
        return _computer.compute(tree, request);
      }
      final Completer<PerspectiveSnapshot> completer =
          Completer<PerspectiveSnapshot>();
      pending.add((tree: tree, request: request, completer: completer));
      return completer.future;
    }

    final TreeController controller = TreeController(
      tree: base,
      initialCenterId: PersonId('p3'),
      resolver: resolver,
    );
    addTearDown(controller.dispose);
    expect(controller.snapshot, isNotNull);
    expect(controller.requestSequence, 1);
    int notifications = 0;
    controller.addListener(() => notifications++);

    controller.selectCenter(PersonId('p7'));
    expect(controller.centerId, PersonId('p7'));
    expect(controller.isPending, isTrue);
    expect(controller.snapshot, isNull);
    expect(controller.resolutionFor(PersonId('p1')), isNull);
    expect(pending, hasLength(1));
    expect(pending[0].request.requestSequence, 2);
    expect(pending[0].request.centerId, PersonId('p7'));
    expect(notifications, 1);

    controller.selectCenter(PersonId('p3'));
    expect(controller.centerId, PersonId('p3'));
    expect(controller.isPending, isTrue);
    expect(pending, hasLength(2));
    expect(pending[1].request.requestSequence, 3);
    expect(pending[1].request.centerId, PersonId('p3'));
    expect(notifications, 2);

    final FamilyTree edited = acceptedTree(
      base.tryAddPerson(testPerson('p9', sex: PersonSex.male, name: 'محمود')),
    );
    controller.editTree(edited);
    expect(controller.centerId, PersonId('p3'));
    expect(controller.dataRevision, 1);
    expect(controller.layout.nodes, hasLength(9));
    expect(controller.isPending, isTrue);
    expect(pending, hasLength(3));
    expect(pending[2].request.requestSequence, 4);
    expect(pending[2].request.dataRevision, 1);
    expect(controller.snapshot, isNull);
    expect(notifications, 3);

    // Completing the first Omar request late changes nothing.
    pending[0].completer.complete(
      _computer.compute(pending[0].tree, pending[0].request),
    );
    await _drain();
    expect(controller.snapshot, isNull);
    expect(controller.isPending, isTrue);
    expect(controller.centerId, PersonId('p3'));
    expect(notifications, 3);

    // Completing the pre-edit Ahmad request late changes nothing either.
    pending[1].completer.complete(
      _computer.compute(pending[1].tree, pending[1].request),
    );
    await _drain();
    expect(controller.snapshot, isNull);
    expect(controller.isPending, isTrue);
    expect(notifications, 3);

    // Only the request matching the edited revision is accepted.
    pending[2].completer.complete(
      _computer.compute(edited, pending[2].request),
    );
    await _drain();
    expect(controller.snapshot, isNotNull);
    expect(controller.snapshot!.requestSequence, 4);
    expect(controller.snapshot!.dataRevision, 1);
    expect(controller.snapshot!.centerId, PersonId('p3'));
    expect(controller.resolutionFor(PersonId('p9')), isNotNull);
    expect(
      controller.resolutionFor(PersonId('p1'))!.primaryCode,
      RelationCode.father,
    );
    expect(controller.isPending, isFalse);
    expect(notifications, 4);

    // Newer request accepted first; the older request is still ignored.
    controller.selectCenter(PersonId('p4'));
    controller.selectCenter(PersonId('p7'));
    expect(pending, hasLength(5));
    expect(notifications, 6);
    pending[4].completer.complete(
      _computer.compute(pending[4].tree, pending[4].request),
    );
    await _drain();
    expect(controller.snapshot!.requestSequence, 6);
    expect(controller.snapshot!.centerId, PersonId('p7'));
    expect(notifications, 7);
    pending[3].completer.complete(
      _computer.compute(pending[3].tree, pending[3].request),
    );
    await _drain();
    expect(controller.snapshot!.requestSequence, 6);
    expect(controller.snapshot!.centerId, PersonId('p7'));
    expect(notifications, 7);
  });

  test(
    'U02 restore preserves identifiers and rejects pre-restore results',
    () async {
      final List<
        ({
          FamilyTree tree,
          PerspectiveRequest request,
          Completer<PerspectiveSnapshot> completer,
        })
      >
      pending =
          <
            ({
              FamilyTree tree,
              PerspectiveRequest request,
              Completer<PerspectiveSnapshot> completer,
            })
          >[];
      FutureOr<PerspectiveSnapshot> resolver(
        FamilyTree tree,
        PerspectiveRequest request,
      ) {
        if (request.requestSequence == 1) {
          return _computer.compute(tree, request);
        }
        final Completer<PerspectiveSnapshot> completer =
            Completer<PerspectiveSnapshot>();
        pending.add((tree: tree, request: request, completer: completer));
        return completer.future;
      }

      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p3'),
        resolver: resolver,
      );
      addTearDown(controller.dispose);
      final List<String> occurrencesBefore = _occurrenceIds(controller.layout);
      final Map<String, String> primaryBefore = <String, String>{
        for (final Person person in base.people)
          person.id.value: controller.layout.registry
              .primaryOccurrenceOf(person.id)!
              .occurrenceId
              .value,
      };
      final List<PersonId> targetIdsBefore = controller.snapshot!.targetIds;
      int notifications = 0;
      controller.addListener(() => notifications++);

      controller.selectCenter(PersonId('p7'));
      expect(pending, hasLength(1));
      expect(pending[0].request.requestSequence, 2);
      expect(notifications, 1);

      controller.restoreTree(base, restoreGeneration: 1);
      expect(controller.restoreGeneration, 1);
      expect(controller.dataRevision, 1);
      expect(controller.centerId, PersonId('p7'));
      expect(controller.tree.id, FamilyTreeId('base'));
      expect(controller.isPending, isTrue);
      expect(pending, hasLength(2));
      expect(pending[1].request.requestSequence, 3);
      expect(pending[1].request.restoreGeneration, 1);
      expect(
        controller.layout.registry.distinctPersonCount,
        base.people.length,
      );
      expect(_occurrenceIds(controller.layout), occurrencesBefore);
      expect(<String, String>{
        for (final Person person in base.people)
          person.id.value: controller.layout.registry
              .primaryOccurrenceOf(person.id)!
              .occurrenceId
              .value,
      }, primaryBefore);
      expect(notifications, 2);

      pending[0].completer.complete(
        _computer.compute(pending[0].tree, pending[0].request),
      );
      await _drain();
      expect(controller.snapshot, isNull);
      expect(controller.isPending, isTrue);
      expect(notifications, 2);

      pending[1].completer.complete(
        _computer.compute(pending[1].tree, pending[1].request),
      );
      await _drain();
      expect(controller.snapshot, isNotNull);
      expect(controller.snapshot!.restoreGeneration, 1);
      expect(controller.snapshot!.targetIds, targetIdsBefore);
      expect(controller.snapshot!.centerId, PersonId('p7'));
      expect(
        _codes(controller, <String>['p3', 'p4', 'p5', 'p8']),
        <String, RelationCode>{
          'p3': RelationCode.father,
          'p4': RelationCode.paternalUncle,
          'p5': RelationCode.paternalAunt,
          'p8': RelationCode.fullSister,
        },
      );
      expect(notifications, 3);

      // Replaying Ahmad -> Omar after restore carries the same identifiers and
      // ends on the last selected person's labels.
      controller.selectCenter(PersonId('p3'));
      controller.selectCenter(PersonId('p7'));
      expect(pending, hasLength(4));
      pending[2].completer.complete(
        _computer.compute(pending[2].tree, pending[2].request),
      );
      pending[3].completer.complete(
        _computer.compute(pending[3].tree, pending[3].request),
      );
      await _drain();
      expect(controller.centerId, PersonId('p7'));
      expect(controller.snapshot!.requestSequence, 5);
      expect(controller.snapshot!.restoreGeneration, 1);
      expect(controller.snapshot!.targetIds, targetIdsBefore);
      expect(controller.snapshot!.centerId, PersonId('p7'));
      expect(_occurrenceIds(controller.layout), occurrencesBefore);
      expect(
        () => controller.restoreTree(base, restoreGeneration: 1),
        throwsArgumentError,
      );
    },
  );

  test('resolver errors stay on the current request and disposal ignores late results', () async {
    FutureOr<PerspectiveSnapshot> throwingResolver(
      FamilyTree tree,
      PerspectiveRequest request,
    ) {
      if (request.requestSequence == 2) {
        throw StateError('synchronous failure');
      }
      return _computer.compute(tree, request);
    }

    final TreeController syncFailure = TreeController(
      tree: base,
      initialCenterId: PersonId('p3'),
      resolver: throwingResolver,
    );
    addTearDown(syncFailure.dispose);
    int notifications = 0;
    syncFailure.addListener(() => notifications++);
    syncFailure.selectCenter(PersonId('p7'));
    expect(syncFailure.snapshot, isNull);
    expect(syncFailure.isPending, isTrue);
    expect(syncFailure.resolutionError, isA<StateError>());
    expect(syncFailure.centerId, PersonId('p7'));
    expect(notifications, 1);
    syncFailure.selectCenter(PersonId('p4'));
    expect(syncFailure.snapshot, isNotNull);
    expect(syncFailure.resolutionError, isNull);
    expect(syncFailure.isPending, isFalse);
    expect(notifications, 2);

    final Completer<PerspectiveSnapshot> lateCompleter =
        Completer<PerspectiveSnapshot>();
    FutureOr<PerspectiveSnapshot> asyncFailure(
      FamilyTree tree,
      PerspectiveRequest request,
    ) {
      if (request.requestSequence == 2) {
        return lateCompleter.future;
      }
      return _computer.compute(tree, request);
    }

    final TreeController asyncController = TreeController(
      tree: base,
      initialCenterId: PersonId('p3'),
      resolver: asyncFailure,
    );
    int asyncNotifications = 0;
    asyncController.addListener(() => asyncNotifications++);
    asyncController.selectCenter(PersonId('p7'));
    lateCompleter.completeError(StateError('asynchronous failure'));
    await _drain();
    expect(asyncController.resolutionError, isA<StateError>());
    expect(asyncController.snapshot, isNull);
    expect(asyncController.centerId, PersonId('p7'));
    expect(asyncNotifications, 2);
    asyncController.selectCenter(PersonId('p4'));
    expect(asyncController.resolutionError, isNull);
    expect(asyncController.snapshot, isNotNull);
    expect(asyncNotifications, 3);
    asyncController.dispose();

    final Completer<PerspectiveSnapshot> disposedCompleter =
        Completer<PerspectiveSnapshot>();
    FutureOr<PerspectiveSnapshot> disposedResolver(
      FamilyTree tree,
      PerspectiveRequest request,
    ) {
      if (request.requestSequence == 2) {
        return disposedCompleter.future;
      }
      return _computer.compute(tree, request);
    }

    final TreeController disposed = TreeController(
      tree: base,
      initialCenterId: PersonId('p3'),
      resolver: disposedResolver,
    );
    int disposedNotifications = 0;
    disposed.addListener(() => disposedNotifications++);
    disposed.selectCenter(PersonId('p7'));
    expect(disposedNotifications, 1);
    final PerspectiveRequest held = disposed.currentRequest!;
    disposed.dispose();
    disposedCompleter.complete(_computer.compute(base, held));
    await _drain();
    expect(disposedNotifications, 1);
  });

  test('N17 opens an explanation without changing center and switches path highlights', () {
    final TreeController controller = TreeController(
      tree: base,
      initialCenterId: PersonId('p7'),
    );
    addTearDown(controller.dispose);
    final PerspectiveSnapshot snapshotBefore = controller.snapshot!;
    final PerspectiveRequest requestBefore = controller.currentRequest!;
    final TreeLayout layoutBefore = controller.layout;
    int notifications = 0;
    controller.addListener(() => notifications++);

    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.explainedTargetId, isNull);
    expect(controller.explainedResolution, isNull);
    expect(controller.explanations, isEmpty);
    expect(controller.selectedExplanation, isNull);
    expect(controller.pathHighlight.isEmpty, isTrue);

    expect(controller.openExplanation(PersonId('p4')), isTrue);
    expect(notifications, 1);
    expect(controller.centerId, PersonId('p7'));
    expect(controller.snapshot, same(snapshotBefore));
    expect(controller.currentRequest, same(requestBefore));
    expect(identical(controller.layout, layoutBefore), isTrue);
    expect(controller.hasOpenExplanation, isTrue);
    expect(controller.explainedTargetId, PersonId('p4'));
    final selection = controller.explanationSelection!;
    expect(selection.centerId, PersonId('p7'));
    expect(selection.targetId, PersonId('p4'));
    expect(selection.request, requestBefore);
    expect(
      controller.explainedResolution,
      same(snapshotBefore.resolutionFor(PersonId('p4'))),
    );
    expect(controller.explanations, hasLength(2));
    expect(controller.selectedExplanationIndex, 0);
    expect(controller.selectedExplanation, same(controller.explanations[0]));
    final firstHighlight = controller.pathHighlight;
    expect(firstHighlight.personIds, <PersonId>{
      PersonId('p7'),
      PersonId('p3'),
      PersonId('p1'),
      PersonId('p4'),
    });
    expect(firstHighlight.edgeIds, hasLength(3));

    controller.selectExplanation(1);
    expect(notifications, 2);
    expect(controller.selectedExplanationIndex, 1);
    expect(controller.selectedExplanation, same(controller.explanations[1]));
    expect(controller.centerId, PersonId('p7'));
    expect(controller.snapshot, same(snapshotBefore));
    final secondHighlight = controller.pathHighlight;
    expect(secondHighlight.personIds, <PersonId>{
      PersonId('p7'),
      PersonId('p3'),
      PersonId('p2'),
      PersonId('p4'),
    });
    expect(secondHighlight, isNot(firstHighlight));
    expect(notifications, 2);

    controller.selectExplanation(1);
    expect(notifications, 2);

    controller.closeExplanation();
    expect(notifications, 3);
    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.explainedTargetId, isNull);
    expect(controller.pathHighlight.isEmpty, isTrue);
    expect(controller.centerId, PersonId('p7'));
    expect(controller.snapshot, same(snapshotBefore));
    controller.closeExplanation();
    expect(notifications, 3);
  });

  test(
    'N17 explanation validates targets, indices and pending state',
    () async {
      final List<
        ({
          FamilyTree tree,
          PerspectiveRequest request,
          Completer<PerspectiveSnapshot> completer,
        })
      >
      pending =
          <
            ({
              FamilyTree tree,
              PerspectiveRequest request,
              Completer<PerspectiveSnapshot> completer,
            })
          >[];
      FutureOr<PerspectiveSnapshot> resolver(
        FamilyTree tree,
        PerspectiveRequest request,
      ) {
        if (request.requestSequence == 1) {
          return _computer.compute(tree, request);
        }
        final Completer<PerspectiveSnapshot> completer =
            Completer<PerspectiveSnapshot>();
        pending.add((tree: tree, request: request, completer: completer));
        return completer.future;
      }

      final TreeController controller = TreeController(
        tree: base,
        initialCenterId: PersonId('p7'),
        resolver: resolver,
      );
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      expect(
        () => controller.openExplanation(PersonId('p7')),
        throwsArgumentError,
      );
      expect(
        () => controller.openExplanation(PersonId('missing')),
        throwsArgumentError,
      );
      expect(() => controller.selectExplanation(0), throwsStateError);
      expect(notifications, 0);

      expect(controller.openExplanation(PersonId('p4')), isTrue);
      expect(notifications, 1);
      expect(controller.openExplanation(PersonId('p4')), isFalse);
      expect(notifications, 1);
      expect(() => controller.selectExplanation(-1), throwsRangeError);
      expect(() => controller.selectExplanation(2), throwsRangeError);
      expect(controller.explainedTargetId, PersonId('p4'));
      expect(controller.selectedExplanationIndex, 0);

      expect(controller.openExplanation(PersonId('p5')), isTrue);
      expect(notifications, 2);
      expect(controller.explainedTargetId, PersonId('p5'));
      expect(controller.selectedExplanationIndex, 0);

      controller.selectCenter(PersonId('p5'));
      expect(notifications, 3);
      expect(controller.isPending, isTrue);
      expect(controller.hasOpenExplanation, isFalse);
      expect(controller.explainedTargetId, isNull);
      expect(controller.pathHighlight.isEmpty, isTrue);
      expect(controller.openExplanation(PersonId('p4')), isFalse);
      expect(controller.hasOpenExplanation, isFalse);
      expect(notifications, 3);

      pending[0].completer.complete(
        _computer.compute(pending[0].tree, pending[0].request),
      );
      await _drain();
      expect(notifications, 4);
      expect(controller.isPending, isFalse);
      expect(controller.openExplanation(PersonId('p4')), isTrue);
      expect(controller.centerId, PersonId('p5'));
      expect(controller.snapshot, isNotNull);
    },
  );

  test('N17 center changes, edits, restores and replacements close the explanation', () {
    final TreeController controller = TreeController(
      tree: base,
      initialCenterId: PersonId('p7'),
    );
    addTearDown(controller.dispose);

    expect(controller.openExplanation(PersonId('p4')), isTrue);
    controller.selectCenter(PersonId('p5'));
    expect(controller.centerId, PersonId('p5'));
    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.pathHighlight.isEmpty, isTrue);

    expect(controller.openExplanation(PersonId('p4')), isTrue);
    expect(controller.explainedTargetId, PersonId('p4'));
    final FamilyTree edited = acceptedTree(
      base.tryAddPerson(testPerson('p9', sex: PersonSex.male, name: 'محمود')),
    );
    controller.editTree(edited);
    expect(controller.dataRevision, 1);
    expect(controller.centerId, PersonId('p5'));
    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.pathHighlight.isEmpty, isTrue);
    expect(controller.snapshot, isNotNull);

    expect(controller.openExplanation(PersonId('p4')), isTrue);
    controller.restoreTree(edited, restoreGeneration: 1);
    expect(controller.restoreGeneration, 1);
    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.pathHighlight.isEmpty, isTrue);
    expect(controller.snapshot, isNotNull);

    expect(controller.openExplanation(PersonId('p4')), isTrue);
    controller.replaceTree(affinity);
    expect(controller.tree.id, FamilyTreeId('affinity'));
    expect(controller.centerId, PersonId('p1'));
    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.pathHighlight.isEmpty, isTrue);

    expect(controller.openExplanation(PersonId('p5')), isTrue);
    expect(controller.centerId, PersonId('p1'));
    expect(controller.explanations, hasLength(2));
  });

  test('N17 B02 explanation follows the remaining marriage after an edit', () {
    final TreeController controller = TreeController(
      tree: affinity,
      initialCenterId: PersonId('p1'),
    );
    addTearDown(controller.dispose);

    expect(controller.openExplanation(PersonId('p5')), isTrue);
    expect(
      controller.explanations.map((RelationExplanation e) => e.code).toList(),
      <RelationCode>[
        RelationCode.sistersHusband,
        RelationCode.wifesSistersHusband,
      ],
    );
    controller.selectExplanation(1);
    final LayoutEdgeId u1 = controller.layout.unionEdges
        .singleWhere((route) => route.union.id.value == 'u1')
        .id;
    final LayoutEdgeId u3 = controller.layout.unionEdges
        .singleWhere((route) => route.union.id.value == 'u3')
        .id;
    expect(
      controller.pathHighlight.edgeIds,
      containsAll(<LayoutEdgeId>[u1, u3]),
    );

    final UnionPeriod hudaBasel = affinity.unions.singleWhere(
      (UnionPeriod union) =>
          union.involves(PersonId('p4')) && union.involves(PersonId('p5')),
    );
    final FamilyTree endedHuda = FamilyTree.fromParts(
      id: affinity.id,
      name: affinity.name,
      people: affinity.people,
      parentLinks: affinity.parentLinks,
      unions: <UnionPeriod>[
        for (final UnionPeriod union in affinity.unions)
          if (union.id == hudaBasel.id)
            UnionPeriod(
              id: union.id,
              personAId: union.personAId,
              personBId: union.personBId,
              state: UnionState.revocablyDivorced,
            )
          else
            union,
      ],
    );
    controller.editTree(endedHuda);
    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.pathHighlight.isEmpty, isTrue);
    expect(controller.openExplanation(PersonId('p5')), isTrue);
    expect(
      controller.explanations.map((RelationExplanation e) => e.code).toList(),
      <RelationCode>[RelationCode.sistersHusband],
    );
    expect(controller.selectedExplanationIndex, 0);
    expect(controller.pathHighlight.edgeIds, isNot(contains(u3)));
    expect(controller.pathHighlight.edgeIds, isNot(contains(u1)));
    expect(() => controller.selectExplanation(1), throwsRangeError);
    expect(controller.centerId, PersonId('p1'));
    expect(controller.explainedTargetId, PersonId('p5'));
  });

  test('N17 undetermined result opens with endpoints only and no paths', () {
    final TreeController controller = TreeController(
      tree: unknownTree(),
      initialCenterId: PersonId('p1'),
    );
    addTearDown(controller.dispose);
    expect(controller.openExplanation(PersonId('p4')), isTrue);
    expect(controller.explainedTargetId, PersonId('p4'));
    expect(controller.explainedResolution!.isUndetermined, isTrue);
    expect(controller.explanations, isEmpty);
    expect(controller.selectedExplanation, isNull);
    expect(controller.pathHighlight.personIds, <PersonId>{
      PersonId('p1'),
      PersonId('p4'),
    });
    expect(controller.pathHighlight.edgeIds, isEmpty);
    expect(() => controller.selectExplanation(0), throwsRangeError);
    controller.closeExplanation();
    expect(controller.pathHighlight.isEmpty, isTrue);
    expect(controller.centerId, PersonId('p1'));
  });
}

FamilyTree unknownTree() =>
    domainTreeFromFixture(QaFamilyDataset.load().treeById('unknown')!);
