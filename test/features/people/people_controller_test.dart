import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/people/state/people_controller.dart';

import '../../support/local_tree_fixtures.dart';

ParentLink _father(String parent, String child) => ParentLink(
  parentId: PersonId(parent),
  childId: PersonId(child),
  role: ParentRole.father,
  type: ParentLinkType.biological,
  status: ParentLinkStatus.confirmed,
);

FamilyTree _tree() => FamilyTree.fromParts(
  id: FamilyTreeId('people-test'),
  name: 'people test',
  ownerId: PersonId('p1'),
  people: <Person>[
    Person(id: PersonId('p1'), displayName: 'أحمد'),
    Person(id: PersonId('p2'), displayName: 'فاطمة'),
    Person(id: PersonId('p3'), displayName: 'احمد'),
    Person(id: PersonId('p4'), displayName: 'منفصل'),
  ],
  parentLinks: <ParentLink>[_father('p1', 'p2')],
);

void main() {
  test('filters people by tolerant query while keeping all counts', () {
    final PeopleController controller = PeopleController(tree: _tree());
    addTearDown(controller.dispose);
    int notifications = 0;
    controller.addListener(() => notifications++);

    expect(controller.totalCount, 4);
    expect(controller.separatedCount, 2);
    expect(controller.results, hasLength(4));
    expect(controller.hasQuery, isFalse);
    expect(controller.anchorId, isNull);

    controller.setQuery('احمد');
    expect(notifications, 1);
    expect(controller.hasQuery, isTrue);
    expect(
      controller.results.map((entry) => entry.person.id.value).toList(),
      <String>['p1', 'p3'],
    );
    expect(controller.totalCount, 4);
    expect(controller.separatedCount, 2);

    controller.setQuery('احمد');
    expect(notifications, 1);

    controller.setQuery('  ');
    expect(notifications, 2);
    expect(controller.hasQuery, isFalse);
    expect(controller.results, hasLength(4));

    controller.setQuery('فاطمه');
    expect(
      controller.results.map((entry) => entry.person.id.value).toList(),
      <String>['p2'],
    );
    controller.setQuery('');
    expect(controller.results, hasLength(4));
  });

  test('updates tree and anchor without resetting the query', () {
    final PeopleController controller = PeopleController(tree: _tree());
    addTearDown(controller.dispose);
    int notifications = 0;
    controller.addListener(() => notifications++);

    final FamilyTree firstTree = _tree();
    controller.setQuery('منفصل');
    expect(controller.results, hasLength(1));
    expect(notifications, 1);

    controller.updateView(tree: firstTree, anchorId: PersonId('p4'));
    expect(notifications, 2);
    expect(controller.anchorId, PersonId('p4'));
    expect(controller.query, 'منفصل');
    expect(controller.results, hasLength(1));
    expect(controller.results.single.isSeparated, isFalse);
    // p1-p2 stay connected; p3 is now separated from anchor p4 too.
    expect(controller.separatedCount, 3);

    controller.updateView(tree: firstTree, anchorId: PersonId('p4'));
    expect(notifications, 2);

    final FamilyTree secondTree = treeFromPeople(
      id: 'people-test',
      name: 'people test',
      ownerId: 'p1',
      people: <Person>[
        Person(id: PersonId('p1'), displayName: 'أحمد'),
        Person(id: PersonId('p9'), displayName: 'سالم'),
      ],
    );
    controller.updateView(tree: secondTree, anchorId: null);
    expect(notifications, 3);
    expect(controller.totalCount, 2);
    expect(controller.results, isEmpty);
    expect(controller.hasQuery, isTrue);

    controller.setQuery('');
    expect(
      controller.results.map((entry) => entry.person.id.value).toList(),
      <String>['p1', 'p9'],
    );
  });
}
