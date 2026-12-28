import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/local_tree_catalog.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

import '../../support/local_tree_fixtures.dart';

void main() {
  test('empty catalog has no trees and no active tree', () {
    final LocalTreeCatalog catalog = LocalTreeCatalog.empty();

    expect(catalog.trees, isEmpty);
    expect(catalog.length, 0);
    expect(catalog.isEmpty, isTrue);
    expect(catalog.isNotEmpty, isFalse);
    expect(catalog.activeTreeId, isNull);
    expect(catalog.activeTree, isNull);
    expect(
      () => catalog.switchActive(FamilyTreeId('missing')),
      throwsArgumentError,
    );
  });

  test('fromTrees validates identity, active selection and order', () {
    final FamilyTree first = treeFromPeople(
      id: 'first',
      name: 'العائلة',
      people: <Person>[],
    );
    final FamilyTree second = treeFromPeople(
      id: 'second',
      name: 'العائلة',
      people: <Person>[],
    );

    final LocalTreeCatalog catalog = LocalTreeCatalog.fromTrees(<FamilyTree>[
      first,
      second,
    ], activeTreeId: second.id);
    expect(catalog.trees, <FamilyTree>[first, second]);
    expect(catalog.activeTreeId, FamilyTreeId('second'));
    expect(catalog.activeTree, same(second));
    expect(
      LocalTreeCatalog.fromTrees(<FamilyTree>[first, second]).activeTreeId,
      FamilyTreeId('first'),
    );

    expect(
      () => LocalTreeCatalog.fromTrees(<FamilyTree>[first, first]),
      throwsArgumentError,
    );
    expect(
      () => LocalTreeCatalog.fromTrees(
        const <FamilyTree>[],
        activeTreeId: FamilyTreeId('first'),
      ),
      throwsArgumentError,
    );
    expect(
      () => LocalTreeCatalog.fromTrees(<FamilyTree>[
        first,
      ], activeTreeId: second.id),
      throwsArgumentError,
    );
    expect(() => catalog.trees.add(first), throwsUnsupportedError);
  });

  test('creates a tree from a name only and trims outer whitespace', () {
    final LocalTreeCatalog catalog = LocalTreeCatalog.empty();
    final LocalTreeCreation creation = catalog.createTree(
      name: '  عائلة الأحمد  ',
    );
    final FamilyTree created = creation.tree;

    expect(created.name, 'عائلة الأحمد');
    expect(created.people, isEmpty);
    expect(created.parentLinks, isEmpty);
    expect(created.unions, isEmpty);
    expect(created.claims, isEmpty);
    expect(created.duplicateSuspicions, isEmpty);
    expect(created.ownerId, isNull);
    expect(created.id, FamilyTreeId('tree-1'));
    expect(creation.catalog.trees, <FamilyTree>[created]);
    expect(creation.catalog.activeTreeId, created.id);
    expect(creation.catalog.activeTree, same(created));
    expect(catalog.isEmpty, isTrue, reason: 'previous catalog is immutable');

    expect(() => catalog.createTree(name: '   '), throwsArgumentError);
    expect(() => catalog.createTree(name: ''), throwsArgumentError);
  });

  test('keeps Persian and Arabic names exactly as entered', () {
    final LocalTreeCatalog catalog = LocalTreeCatalog.empty();
    final LocalTreeCreation first = catalog.createTree(name: 'خانوادهٔ رضایی');
    final LocalTreeCreation second = first.catalog.createTree(
      name: 'آل مُحَمَّد',
    );

    expect(first.tree.name, 'خانوادهٔ رضایی');
    expect(second.tree.name, 'آل مُحَمَّد');
  });

  test('two trees with identical names get distinct identities', () {
    final LocalTreeCreation first = LocalTreeCatalog.empty().createTree(
      name: 'العائلة',
    );
    final LocalTreeCreation second = first.catalog.createTree(name: 'العائلة');

    expect(first.tree.id, FamilyTreeId('tree-1'));
    expect(second.tree.id, FamilyTreeId('tree-2'));
    expect(second.tree.id, isNot(first.tree.id));
    expect(second.tree.name, first.tree.name);
    expect(second.catalog.trees, hasLength(2));
    expect(second.catalog.treeById(FamilyTreeId('tree-1')), same(first.tree));
    expect(second.catalog.treeById(FamilyTreeId('tree-2')), same(second.tree));
    expect(second.catalog.activeTreeId, FamilyTreeId('tree-2'));
    expect(
      () => second.catalog.createTree(name: 'أخرى', id: FamilyTreeId('tree-1')),
      throwsArgumentError,
    );
  });

  test('switching active tree changes only the selection', () {
    final LocalTreeCreation first = LocalTreeCatalog.empty().createTree(
      name: 'مكررة',
    );
    final LocalTreeCreation second = first.catalog.createTree(name: 'مكررة');
    final LocalTreeCatalog activeSecond = second.catalog;

    final LocalTreeCatalog activeFirst = activeSecond.switchActive(
      first.tree.id,
    );
    expect(activeFirst, isNot(same(activeSecond)));
    expect(activeFirst.activeTreeId, first.tree.id);
    expect(activeFirst.activeTree, same(first.tree));
    expect(activeFirst.trees, activeSecond.trees);
    expect(activeSecond.activeTreeId, second.tree.id);
    expect(
      identical(activeFirst.switchActive(first.tree.id), activeFirst),
      isTrue,
    );
    expect(
      () => activeFirst.switchActive(FamilyTreeId('missing')),
      throwsArgumentError,
    );
  });

  test(
    'same person ids in two same-named trees stay isolated across switches',
    () {
      final LocalTreeCreation first = LocalTreeCatalog.empty().createTree(
        name: 'عائلة واحدة',
      );
      final LocalTreeCreation second = first.catalog.createTree(
        name: 'عائلة واحدة',
      );
      final LocalTreeCatalog catalog = second.catalog;

      final FamilyTree firstData = treeFromPeople(
        id: first.tree.id.value,
        name: first.tree.name,
        ownerId: 'p1',
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
          Person(id: PersonId('p2'), displayName: 'سالم', sex: PersonSex.male),
        ],
      );
      final FamilyTree secondData = treeFromPeople(
        id: second.tree.id.value,
        name: second.tree.name,
        ownerId: 'p1',
        people: <Person>[
          Person(
            id: PersonId('p1'),
            displayName: 'نورة',
            sex: PersonSex.female,
          ),
          Person(id: PersonId('p2'), displayName: 'خالد', sex: PersonSex.male),
        ],
      );

      final LocalTreeCatalog withFirst = catalog.replaceTree(firstData);
      final LocalTreeCatalog withBoth = withFirst.replaceTree(secondData);
      expect(withBoth.activeTreeId, second.tree.id);
      expect(
        withBoth
            .treeById(first.tree.id)!
            .personById(PersonId('p1'))!
            .displayName,
        'أحمد',
      );
      expect(
        withBoth
            .treeById(second.tree.id)!
            .personById(PersonId('p1'))!
            .displayName,
        'نورة',
      );
      expect(withBoth.treeById(first.tree.id)!.people, hasLength(2));
      expect(withBoth.treeById(second.tree.id)!.people, hasLength(2));

      final LocalTreeCatalog switched = withBoth.switchActive(first.tree.id);
      expect(switched.activeTree, same(firstData));
      expect(
        switched.activeTree!.personById(PersonId('p2'))!.displayName,
        'سالم',
      );
      expect(
        switched
            .treeById(second.tree.id)!
            .personById(PersonId('p2'))!
            .displayName,
        'خالد',
      );
      expect(catalog.treeById(first.tree.id)!.people, isEmpty);
      expect(catalog.treeById(second.tree.id)!.people, isEmpty);
    },
  );

  test(
    'replaceTree keeps order and active selection and rejects unknown ids',
    () {
      final LocalTreeCreation first = LocalTreeCatalog.empty().createTree(
        name: 'الأولى',
      );
      final LocalTreeCreation second = first.catalog.createTree(
        name: 'الثانية',
      );
      final LocalTreeCatalog catalog = second.catalog.switchActive(
        first.tree.id,
      );

      final FamilyTree editedFirst = treeFromPeople(
        id: first.tree.id.value,
        name: 'الأولى',
        people: <Person>[
          Person(id: PersonId('p1'), displayName: 'أحمد', sex: PersonSex.male),
        ],
      );
      final LocalTreeCatalog updated = catalog.replaceTree(editedFirst);
      expect(updated.trees.map((FamilyTree tree) => tree.id), <FamilyTreeId>[
        first.tree.id,
        second.tree.id,
      ]);
      expect(updated.treeById(first.tree.id), same(editedFirst));
      expect(updated.treeById(second.tree.id), same(second.tree));
      expect(updated.activeTreeId, first.tree.id);
      expect(identical(updated.replaceTree(editedFirst), updated), isTrue);

      final FamilyTree unknown = treeFromPeople(
        id: 'unknown',
        name: 'غريبة',
        people: <Person>[],
      );
      expect(() => updated.replaceTree(unknown), throwsArgumentError);
    },
  );
}
