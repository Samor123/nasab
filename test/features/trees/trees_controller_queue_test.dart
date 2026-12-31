import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';

import '../../support/fake_family_repository.dart';
import '../../support/local_tree_fixtures.dart';

Future<void> _tick() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

FamilyTree _edited(FamilyTree base, String name) {
  return treeFromPeople(
    id: base.id.value,
    name: name,
    people: <Person>[
      Person(id: PersonId('p1'), displayName: name, sex: PersonSex.male),
    ],
  );
}

void main() {
  test('load throws when a listed tree id cannot be loaded', () async {
    final FakeFamilyRepository repository = FakeFamilyRepository(
      initialTrees: <FamilyTree>[
        treeFromPeople(id: 'tree-1', name: 'أ', people: const <Person>[]),
      ],
    )..loadNullIdFor = 'tree-1';

    await expectLater(
      LocalTreesController.load(repository: repository),
      throwsA(isA<TreesLoadException>()),
    );
  });

  test(
    'create and update snapshots save strictly FIFO without concurrency',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository();
      final List<Completer<void>> gates = <Completer<void>>[];
      repository.onSave = (FamilyTree tree) async {
        final Completer<void> gate = Completer<void>();
        gates.add(gate);
        await gate.future;
      };
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);

      final FamilyTree created = controller.createTree('الأولى');
      final FamilyTree firstEdit = _edited(created, 'تعديل-1');
      final FamilyTree secondEdit = _edited(created, 'تعديل-2');
      expect(controller.updateTree(firstEdit), isTrue);
      expect(controller.updateTree(secondEdit), isTrue);
      await _tick();

      // Only the first save starts until its gate opens.
      expect(gates, hasLength(1));
      expect(repository.saveCount, 0);
      expect(controller.activeTree, same(secondEdit));

      gates[0].complete();
      await _tick();
      expect(gates, hasLength(2));
      gates[1].complete();
      await _tick();
      expect(gates, hasLength(3));
      gates[2].complete();
      await controller.flush();

      expect(repository.maxConcurrentSaves, 1);
      expect(
        repository.savedSnapshots.map((FamilyTree tree) => tree.name).toList(),
        <String>['الأولى', 'تعديل-1', 'تعديل-2'],
      );
      expect(controller.writeError, isNull);
    },
  );

  test(
    'delete waits for earlier save and blocks later updates for that id',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository();
      final Completer<void> firstSave = Completer<void>();
      repository.onSave = (FamilyTree tree) async {
        if (tree.name == 'مؤقتة') {
          await firstSave.future;
        }
      };
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);

      final FamilyTree created = controller.createTree('مؤقتة');
      final Future<void> deleteFuture = controller.deleteTree(created.id);
      final FamilyTree lateEdit = _edited(created, 'متأخرة');
      expect(controller.updateTree(lateEdit), isFalse);
      expect(controller.treeById(created.id), same(created));
      await _tick();
      expect(repository.events, <String>['save:tree-1:مؤقتة']);

      firstSave.complete();
      await deleteFuture;
      expect(repository.events, <String>['save:tree-1:مؤقتة', 'delete:tree-1']);
      expect(controller.treeById(created.id), isNull);
      expect(controller.hasTrees, isFalse);
      expect(() => controller.updateTree(lateEdit), throwsArgumentError);
      // Deleting a tree that is gone does not issue another repository call.
      await expectLater(controller.deleteTree(created.id), throwsArgumentError);
      expect(
        repository.events.where((String e) => e.startsWith('delete:')),
        hasLength(1),
      );
    },
  );

  test(
    'failed create removes the tree, records writeError and never reuses id',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository()
        ..failSaves = true;
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      final FamilyTree failed = controller.createTree('فاشلة');
      expect(failed.id, FamilyTreeId('tree-1'));
      expect(controller.hasTrees, isTrue);
      await expectLater(controller.flush(), throwsA(isA<StateError>()));
      expect(controller.hasTrees, isFalse);
      expect(controller.activeTree, isNull);
      expect(controller.writeError, isA<StateError>());
      expect(notifications, 2);

      repository.failSaves = false;
      controller.clearWriteError();
      expect(controller.writeError, isNull);
      final FamilyTree next = controller.createTree('ناجحة');
      expect(next.id, FamilyTreeId('tree-2'));
      await controller.flush();
      expect(controller.activeTree, same(next));
      expect(
        repository.savedSnapshots.map((FamilyTree t) => t.id.value),
        <String>['tree-2'],
      );
    },
  );

  test(
    'failed update reverts to last persisted version and queue continues',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository();
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);

      final FamilyTree created = controller.createTree('الأصل');
      await controller.flush();
      final FamilyTree failedEdit = _edited(created, 'فشل');
      repository.failSaves = true;
      expect(controller.updateTree(failedEdit), isTrue);
      expect(controller.treeById(created.id), same(failedEdit));
      await expectLater(controller.flush(), throwsA(isA<StateError>()));
      expect(controller.writeError, isA<StateError>());
      expect(controller.treeById(created.id)?.name, 'الأصل');

      repository.failSaves = false;
      controller.clearWriteError();
      final FamilyTree successEdit = _edited(created, 'نجح');
      expect(controller.updateTree(successEdit), isTrue);
      await controller.flush();
      expect(controller.treeById(created.id)?.name, 'نجح');
      expect(repository.savedSnapshots.last.name, 'نجح');
    },
  );

  test(
    'newer queued update prevents an older failure from reverting',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository();
      final List<Completer<void>> gates = <Completer<void>>[];
      repository.onSave = (FamilyTree tree) async {
        final Completer<void> gate = Completer<void>();
        gates.add(gate);
        await gate.future;
        if (tree.name == 'أول') {
          throw StateError('first edit failed');
        }
      };
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);

      final FamilyTree created = controller.createTree('الأصل');
      final FamilyTree edit1 = _edited(created, 'أول');
      final FamilyTree edit2 = _edited(created, 'ثاني');
      expect(controller.updateTree(edit1), isTrue);
      expect(controller.updateTree(edit2), isTrue);
      await _tick();

      gates[0].complete();
      await _tick();
      expect(gates, hasLength(2));
      gates[1].complete();
      await _tick();
      expect(controller.activeTree, same(edit2));
      expect(controller.writeError, isA<StateError>());
      expect(gates, hasLength(3));
      gates[2].complete();
      await expectLater(controller.flush(), throwsA(isA<StateError>()));
      expect(controller.treeById(created.id), same(edit2));
    },
  );

  test(
    'failed delete keeps catalog and active selection; later delete succeeds',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository();
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);
      final FamilyTree first = controller.createTree('أولى');
      final FamilyTree second = controller.createTree('ثانية');
      await controller.flush();
      controller.selectTree(first.id);

      repository.failDeletes = true;
      await expectLater(
        controller.deleteTree(first.id),
        throwsA(isA<StateError>()),
      );
      expect(controller.trees, <FamilyTree>[first, second]);
      expect(controller.activeTreeId, first.id);
      expect(controller.writeError, isNull);

      repository.failDeletes = false;
      await controller.deleteTree(first.id);
      expect(controller.trees, <FamilyTree>[second]);
      expect(controller.activeTreeId, second.id);
    },
  );

  test(
    'monotonic ids survive deletion and are seeded from loaded catalog',
    () async {
      final LocalTreesController controller = LocalTreesController();
      addTearDown(controller.dispose);
      final FamilyTree first = controller.createTree('أولى');
      final FamilyTree second = controller.createTree('ثانية');
      await controller.deleteTree(first.id);
      final FamilyTree third = controller.createTree('ثالثة');
      expect(second.id, FamilyTreeId('tree-2'));
      expect(third.id, FamilyTreeId('tree-3'));

      final FamilyTree seeded = treeFromPeople(
        id: 'tree-7',
        name: 'محملة',
        people: const <Person>[],
      );
      final LocalTreesController loaded = LocalTreesController(
        initial: LocalTreeCatalog.fromTrees(<FamilyTree>[seeded]),
      );
      addTearDown(loaded.dispose);
      expect(loaded.createTree('جديدة').id, FamilyTreeId('tree-8'));
    },
  );

  test(
    'flush waits for queued saves and deletes including failed save error',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository();
      final Completer<void> saveGate = Completer<void>();
      final Completer<void> deleteGate = Completer<void>();
      repository.onSave = (FamilyTree tree) => saveGate.future;
      repository.onDelete = (FamilyTreeId id) => deleteGate.future;
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);

      final FamilyTree created = controller.createTree('معلقة');
      final Future<void> deletion = controller.deleteTree(created.id);
      bool flushed = false;
      final Future<void> flushFuture = controller.flush().then((_) {
        flushed = true;
      });
      await _tick();
      expect(flushed, isFalse);
      saveGate.complete();
      await _tick();
      expect(flushed, isFalse);
      expect(controller.treeById(created.id), isNotNull);
      deleteGate.complete();
      await deletion;
      await flushFuture;
      expect(flushed, isTrue);
      expect(controller.hasTrees, isFalse);
    },
  );

  test(
    'reload is queued after pending saves and rejects missing listed trees',
    () async {
      final FakeFamilyRepository repository = FakeFamilyRepository();
      final Completer<void> saveGate = Completer<void>();
      repository.onSave = (FamilyTree tree) => saveGate.future;
      final LocalTreesController controller = LocalTreesController(
        repository: repository,
      );
      addTearDown(controller.dispose);

      final FamilyTree created = controller.createTree('معلقة');
      final Future<void> reload = controller.reloadFromRepository();
      await _tick();
      expect(repository.events, <String>['save:tree-1:معلقة']);
      saveGate.complete();
      await reload;
      expect(controller.treeById(created.id), isNotNull);

      repository.loadNullIdFor = created.id.value;
      await expectLater(
        controller.reloadFromRepository(),
        throwsA(isA<TreesLoadException>()),
      );
    },
  );
}
