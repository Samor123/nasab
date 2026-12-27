import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/perspective/change_center.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/relation_code.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

void main() {
  late FamilyTree base;
  late FamilyTree affinity;
  const PerspectiveComputer computer = PerspectiveComputer();

  setUpAll(() {
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
  });

  test(
    'initial center prefers explicit, then owner, then first sorted person',
    () {
      final PerspectiveCoordinator first = PerspectiveCoordinator(tree: base);
      expect(first.centerId, PersonId('p1'));
      expect(first.treeId, FamilyTreeId('base'));
      expect(first.restoreGeneration, 0);
      expect(first.dataRevision, 0);
      expect(first.requestSequence, 1);
      expect(first.currentRequest, isNotNull);
      expect(first.currentRequest!.centerId, PersonId('p1'));
      expect(first.currentRequest!.requestSequence, 1);
      expect(first.snapshot, isNull);
      expect(first.isPending, isTrue);

      final PerspectiveCoordinator explicit = PerspectiveCoordinator(
        tree: base,
        initialCenterId: PersonId('p3'),
        restoreGeneration: 2,
        dataRevision: 5,
      );
      expect(explicit.centerId, PersonId('p3'));
      expect(explicit.currentRequest!.restoreGeneration, 2);
      expect(explicit.currentRequest!.dataRevision, 5);
      expect(explicit.currentRequest!.requestSequence, 1);

      final FamilyTree owned = FamilyTree.fromParts(
        id: FamilyTreeId('owned'),
        name: 'owned',
        ownerId: PersonId('p4'),
        people: base.people,
        parentLinks: base.parentLinks,
        unions: base.unions,
      );
      final PerspectiveCoordinator ownerCenter = PerspectiveCoordinator(
        tree: owned,
      );
      expect(ownerCenter.centerId, PersonId('p4'));

      final FamilyTree empty = FamilyTree.create(
        id: FamilyTreeId('empty'),
        name: 'empty',
      );
      final PerspectiveCoordinator emptyCoordinator = PerspectiveCoordinator(
        tree: empty,
      );
      expect(emptyCoordinator.centerId, isNull);
      expect(emptyCoordinator.currentRequest, isNull);
      expect(emptyCoordinator.snapshot, isNull);
      expect(emptyCoordinator.isPending, isFalse);
      expect(
        () => emptyCoordinator.changeCenter(PersonId('p1')),
        throwsArgumentError,
      );
      expect(
        () => PerspectiveCoordinator(
          tree: base,
          initialCenterId: PersonId('missing'),
        ),
        throwsArgumentError,
      );
      expect(
        () => PerspectiveCoordinator(tree: base, restoreGeneration: -1),
        throwsArgumentError,
      );
      expect(
        () => PerspectiveCoordinator(tree: base, dataRevision: -1),
        throwsArgumentError,
      );
    },
  );

  test('changeCenter invalidates the snapshot immediately and rejects old requests', () {
    final PerspectiveCoordinator coordinator = PerspectiveCoordinator(
      tree: base,
      initialCenterId: PersonId('p3'),
    );
    final PerspectiveRequest first = coordinator.currentRequest!;
    final PerspectiveSnapshot firstSnapshot = computer.compute(base, first);
    expect(coordinator.acceptSnapshot(firstSnapshot), same(firstSnapshot));
    expect(coordinator.snapshot, same(firstSnapshot));
    expect(coordinator.isPending, isFalse);

    final PerspectiveRequest? second = coordinator.changeCenter(PersonId('p7'));
    expect(second, isNotNull);
    expect(second!.centerId, PersonId('p7'));
    expect(second.requestSequence, 2);
    expect(second.dataRevision, 0);
    expect(second.restoreGeneration, 0);
    expect(coordinator.centerId, PersonId('p7'));
    expect(coordinator.currentRequest, second);
    expect(coordinator.snapshot, isNull);
    expect(coordinator.isPending, isTrue);

    expect(coordinator.acceptSnapshot(firstSnapshot), isNull);
    expect(coordinator.snapshot, isNull);
    expect(coordinator.isPending, isTrue);

    final PerspectiveSnapshot secondSnapshot = computer.compute(base, second);
    expect(coordinator.acceptSnapshot(secondSnapshot), same(secondSnapshot));
    expect(coordinator.snapshot, same(secondSnapshot));

    expect(coordinator.changeCenter(PersonId('p7')), isNull);
    expect(coordinator.requestSequence, 2);
    expect(coordinator.snapshot, same(secondSnapshot));
    expect(
      () => coordinator.changeCenter(PersonId('missing')),
      throwsArgumentError,
    );
    expect(coordinator.centerId, PersonId('p7'));
  });

  test('U02 Ahmad then Omar then Ahmad with an edit during the first request rejects stale results', () {
    final PerspectiveCoordinator coordinator = PerspectiveCoordinator(
      tree: base,
      initialCenterId: PersonId('p3'),
    );
    final PerspectiveRequest ahmadRequest1 = coordinator.currentRequest!;
    final PerspectiveSnapshot ahmadBeforeEdit = computer.compute(
      base,
      ahmadRequest1,
    );
    expect(coordinator.acceptSnapshot(ahmadBeforeEdit), same(ahmadBeforeEdit));

    // Ahmad -> Omar: request 2 starts and its result will complete late.
    final PerspectiveRequest omarRequest2 = coordinator.changeCenter(
      PersonId('p7'),
    )!;
    expect(omarRequest2.requestSequence, 2);
    expect(omarRequest2.centerId, PersonId('p7'));
    expect(coordinator.snapshot, isNull);
    final PerspectiveSnapshot lateOmarResult = computer.compute(
      base,
      omarRequest2,
    );

    // Omar -> Ahmad before Omar's result arrives: request 3.
    final PerspectiveRequest ahmadRequest3 = coordinator.changeCenter(
      PersonId('p3'),
    )!;
    expect(ahmadRequest3.requestSequence, 3);
    expect(ahmadRequest3.centerId, PersonId('p3'));
    expect(coordinator.snapshot, isNull);
    final PerspectiveSnapshot lateAhmadResult = computer.compute(
      base,
      ahmadRequest3,
    );

    // An edit during the first request bumps the data revision and starts
    // request 4 for the same center.
    final FamilyTree edited = acceptedTree(
      base.tryAddPerson(testPerson('p9', sex: PersonSex.male, name: 'محمود')),
    );
    final PerspectiveRequest ahmadRequest4 = coordinator.applyEdit(edited)!;
    expect(coordinator.tree, same(edited));
    expect(coordinator.dataRevision, 1);
    expect(ahmadRequest4.dataRevision, 1);
    expect(ahmadRequest4.centerId, PersonId('p3'));
    expect(ahmadRequest4.requestSequence, 4);
    expect(coordinator.snapshot, isNull);

    // Results from before the center change or before the edit are ignored.
    expect(coordinator.acceptSnapshot(lateOmarResult), isNull);
    expect(coordinator.acceptSnapshot(lateAhmadResult), isNull);
    expect(coordinator.acceptSnapshot(ahmadBeforeEdit), isNull);
    expect(coordinator.snapshot, isNull);
    expect(coordinator.isPending, isTrue);

    final PerspectiveSnapshot editedResult = computer.compute(
      edited,
      ahmadRequest4,
    );
    expect(editedResult.resolutionFor(PersonId('p9')), isNotNull);
    expect(coordinator.acceptSnapshot(editedResult), same(editedResult));
    expect(coordinator.snapshot, same(editedResult));
    expect(coordinator.isPending, isFalse);
    expect(
      coordinator.snapshot!.resolutionFor(PersonId('p1'))!.primaryCode,
      RelationCode.father,
    );
    expect(coordinator.tree.people, hasLength(9));
  });

  test('restore keeps identifiers and rejects a snapshot from the previous restore generation', () {
    final PerspectiveCoordinator coordinator = PerspectiveCoordinator(
      tree: base,
      initialCenterId: PersonId('p3'),
    );
    final PerspectiveRequest beforeRequest = coordinator.currentRequest!;
    final PerspectiveSnapshot beforeSnapshot = computer.compute(
      base,
      beforeRequest,
    );
    coordinator.acceptSnapshot(beforeSnapshot);
    final PerspectiveRequest omarBeforeRestore = coordinator.changeCenter(
      PersonId('p7'),
    )!;
    expect(omarBeforeRestore.centerId, PersonId('p7'));

    final List<PersonId> personIdsBefore = base.people
        .map((Person person) => person.id)
        .toList();
    final PerspectiveRequest afterRequest = coordinator.restoreTree(
      base,
      restoreGeneration: 1,
    )!;
    expect(coordinator.treeId, FamilyTreeId('base'));
    expect(coordinator.restoreGeneration, 1);
    expect(coordinator.dataRevision, 1);
    expect(afterRequest.restoreGeneration, 1);
    expect(afterRequest.dataRevision, 1);
    expect(afterRequest.centerId, PersonId('p7'));
    expect(afterRequest.requestSequence, omarBeforeRestore.requestSequence + 1);
    expect(coordinator.snapshot, isNull);
    expect(
      coordinator.tree.people.map((Person person) => person.id).toList(),
      personIdsBefore,
    );

    // Forge a request with every part identical to the current request
    // except the old restore generation: it must still be rejected.
    final PerspectiveRequest oldGeneration = PerspectiveRequest(
      treeId: afterRequest.treeId,
      restoreGeneration: afterRequest.restoreGeneration - 1,
      dataRevision: afterRequest.dataRevision,
      centerId: afterRequest.centerId,
      requestSequence: afterRequest.requestSequence,
    );
    expect(
      coordinator.acceptSnapshot(computer.compute(base, oldGeneration)),
      isNull,
    );
    expect(
      coordinator.acceptSnapshot(computer.compute(base, afterRequest)),
      isNotNull,
    );

    // Replaying the same navigation after restore carries the same person
    // and resolution identifiers.
    final PerspectiveRequest replayAhmad = coordinator.changeCenter(
      PersonId('p3'),
    )!;
    final PerspectiveSnapshot replaySnapshot = computer.compute(
      base,
      replayAhmad,
    );
    expect(coordinator.acceptSnapshot(replaySnapshot), isNotNull);
    expect(replaySnapshot.targetIds, beforeSnapshot.targetIds);
    expect(
      replaySnapshot.resolutionFor(PersonId('p7'))!.primaryCode,
      beforeSnapshot.resolutionFor(PersonId('p7'))!.primaryCode,
    );
    expect(coordinator.changeCenter(PersonId('p7'))!.centerId, PersonId('p7'));
    expect(
      () => coordinator.restoreTree(base, restoreGeneration: 1),
      throwsArgumentError,
    );
    expect(() => coordinator.restoreTree(affinity), throwsArgumentError);
  });

  test(
    'replaceTree switches identity and keeps request sequence monotonic',
    () {
      final PerspectiveCoordinator coordinator = PerspectiveCoordinator(
        tree: base,
        initialCenterId: PersonId('p3'),
      );
      final FamilyTree empty = FamilyTree.create(
        id: FamilyTreeId('empty'),
        name: 'empty',
      );
      expect(coordinator.replaceTree(empty), isNull);
      expect(coordinator.treeId, FamilyTreeId('empty'));
      expect(coordinator.centerId, isNull);
      expect(coordinator.currentRequest, isNull);
      expect(coordinator.isPending, isFalse);
      expect(coordinator.requestSequence, 1);
      expect(
        () => coordinator.replaceTree(
          affinity,
          initialCenterId: PersonId('missing'),
        ),
        throwsArgumentError,
      );

      final PerspectiveRequest switched = coordinator.replaceTree(
        affinity,
        initialCenterId: PersonId('p5'),
      )!;
      expect(switched.treeId, FamilyTreeId('affinity'));
      expect(switched.centerId, PersonId('p5'));
      expect(switched.requestSequence, 2);
      expect(switched.restoreGeneration, 0);
      expect(switched.dataRevision, 0);
      final PerspectiveSnapshot snapshot = computer.compute(affinity, switched);
      expect(coordinator.acceptSnapshot(snapshot), same(snapshot));
      expect(coordinator.snapshot, same(snapshot));
      expect(() => coordinator.applyEdit(base), throwsArgumentError);
    },
  );
}
