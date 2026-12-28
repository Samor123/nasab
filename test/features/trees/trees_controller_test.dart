import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/trees/state/trees_controller.dart';

import '../../support/local_tree_fixtures.dart';

void main() {
  test('starts empty when no initial catalog is supplied', () {
    final LocalTreesController controller = LocalTreesController();
    addTearDown(controller.dispose);

    expect(controller.isEmpty, isTrue);
    expect(controller.hasTrees, isFalse);
    expect(controller.trees, isEmpty);
    expect(controller.activeTreeId, isNull);
    expect(controller.activeTree, isNull);
  });

  test(
    'createTree creates from a name only, activates it and notifies once',
    () {
      final LocalTreesController controller = LocalTreesController();
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      final FamilyTree tree = controller.createTree('  عائلة التجربة  ');

      expect(tree.name, 'عائلة التجربة');
      expect(tree.people, isEmpty);
      expect(tree.ownerId, isNull);
      expect(tree.id, FamilyTreeId('tree-1'));
      expect(controller.trees, <FamilyTree>[tree]);
      expect(controller.activeTree, same(tree));
      expect(controller.activeTreeId, tree.id);
      expect(controller.hasTrees, isTrue);
      expect(controller.treeById(tree.id), same(tree));
      expect(notifications, 1);

      expect(() => controller.createTree('  '), throwsArgumentError);
      expect(controller.trees, hasLength(1));
      expect(notifications, 1);
    },
  );

  test(
    'same-name trees keep separate ids and switching notifies only on change',
    () {
      final LocalTreesController controller = LocalTreesController();
      addTearDown(controller.dispose);
      final FamilyTree first = controller.createTree('عائلة واحدة');
      final FamilyTree second = controller.createTree('عائلة واحدة');
      expect(first.id, isNot(second.id));
      expect(controller.trees, <FamilyTree>[first, second]);
      expect(controller.activeTreeId, second.id);

      int notifications = 0;
      controller.addListener(() => notifications++);
      expect(controller.selectTree(second.id), isFalse);
      expect(notifications, 0);
      expect(controller.selectTree(first.id), isTrue);
      expect(controller.activeTree, same(first));
      expect(notifications, 1);
      expect(controller.selectTree(second.id), isTrue);
      expect(controller.activeTree, same(second));
      expect(notifications, 2);
      expect(
        () => controller.selectTree(FamilyTreeId('missing')),
        throwsArgumentError,
      );
      expect(controller.activeTreeId, second.id);
      expect(notifications, 2);
    },
  );

  test('updateTree edits one tree without touching the other or selection', () {
    final LocalTreesController controller = LocalTreesController();
    addTearDown(controller.dispose);
    final FamilyTree first = controller.createTree('مكررة');
    final FamilyTree second = controller.createTree('مكررة');
    controller.selectTree(first.id);
    int notifications = 0;
    controller.addListener(() => notifications++);

    final FamilyTree edited = treeFromPeople(
      id: first.id.value,
      name: first.name,
      people: <Person>[
        Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
      ],
    );
    expect(controller.updateTree(edited), isTrue);
    expect(notifications, 1);
    expect(controller.treeById(first.id), same(edited));
    expect(controller.treeById(second.id), same(second));
    expect(controller.activeTreeId, first.id);
    expect(controller.activeTree, same(edited));
    expect(controller.updateTree(edited), isFalse);
    expect(notifications, 1);

    expect(
      () => controller.updateTree(
        treeFromPeople(id: 'missing', name: 'غريبة', people: <Person>[]),
      ),
      throwsArgumentError,
    );
  });

  test('seeded catalog keeps its initial active tree', () {
    final FamilyTree first = treeFromPeople(
      id: 'a',
      name: 'نفس الاسم',
      people: <Person>[],
    );
    final FamilyTree second = treeFromPeople(
      id: 'b',
      name: 'نفس الاسم',
      people: <Person>[],
    );
    final LocalTreesController controller = LocalTreesController(
      initial: LocalTreeCatalog.fromTrees(<FamilyTree>[
        first,
        second,
      ], activeTreeId: second.id),
    );
    addTearDown(controller.dispose);

    expect(controller.trees, <FamilyTree>[first, second]);
    expect(controller.activeTreeId, second.id);
    expect(controller.activeTree, same(second));
  });
}
