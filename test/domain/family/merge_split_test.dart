import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/validation/graph_validator.dart';

Person _person(String id, {String? name, PersonSex? sex}) =>
    Person(id: PersonId(id), displayName: name ?? id, sex: sex);

ParentLink _link(
  String parentId,
  String childId,
  ParentRole role, {
  ParentLinkType type = ParentLinkType.biological,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => ParentLink(
  parentId: PersonId(parentId),
  childId: PersonId(childId),
  role: role,
  type: type,
  status: status,
);

UnionPeriod _union(String id, String a, String b) => UnionPeriod(
  id: UnionId(id),
  personAId: PersonId(a),
  personBId: PersonId(b),
  state: UnionState.current,
);

FamilyTree _treeWith(
  List<Person> people, {
  List<ParentLink> links = const <ParentLink>[],
  List<UnionPeriod> unions = const <UnionPeriod>[],
  PersonId? ownerId,
}) => FamilyTree.fromParts(
  id: FamilyTreeId('tree'),
  name: 'شجرة اختبار',
  ownerId: ownerId,
  people: people,
  parentLinks: links,
  unions: unions,
);

FamilyTreeChanged _accepted(FamilyTreeChange change) {
  expect(change, isA<FamilyTreeChanged>());
  return change as FamilyTreeChanged;
}

FamilyTreeRejected _rejected(FamilyTreeChange change) {
  expect(change, isA<FamilyTreeRejected>());
  return change as FamilyTreeRejected;
}

void main() {
  group('R10 merge and split', () {
    test('merges duplicates with links without loss or duplicate link', () {
      final FamilyTree tree = _treeWith(
        <Person>[
          _person('father', name: 'الأب'),
          _person('mother', name: 'الأم'),
          _person('child1', name: 'سارة'),
          _person('duplicate', name: 'سارة'),
          _person('spouse', name: 'خالد'),
        ],
        links: <ParentLink>[
          _link('father', 'child1', ParentRole.father),
          _link('mother', 'child1', ParentRole.mother),
          _link('father', 'duplicate', ParentRole.father),
          _link('mother', 'duplicate', ParentRole.mother),
        ],
        unions: <UnionPeriod>[_union('u1', 'duplicate', 'spouse')],
        ownerId: PersonId('duplicate'),
      );

      final FamilyTreeChanged merged = _accepted(
        tree.tryMergePeople(
          keepId: PersonId('child1'),
          duplicateId: PersonId('duplicate'),
        ),
      );
      final FamilyTree result = merged.tree;
      expect(result.people, hasLength(4));
      expect(result.parentLinks, hasLength(2));
      expect(
        result.parentLinks.map((ParentLink l) => l.childId).toSet(),
        <PersonId>{PersonId('child1')},
      );
      expect(result.unions.single.personAId, PersonId('child1'));
      expect(result.ownerId, PersonId('child1'));
      // no duplicate exact links
      final Set<(PersonId, PersonId, ParentRole)> keys =
          <(PersonId, PersonId, ParentRole)>{};
      for (final ParentLink l in result.parentLinks) {
        expect(keys.add((l.parentId, l.childId, l.role)), isTrue);
      }
    });

    test('splitting a merged person restores both states', () {
      final FamilyTree tree = _treeWith(
        <Person>[
          _person('father', name: 'الأب'),
          _person('mother', name: 'الأم'),
          _person('child1', name: 'سارة'),
          _person('duplicate', name: 'سارة'),
        ],
        links: <ParentLink>[
          _link('father', 'child1', ParentRole.father),
          _link('mother', 'child1', ParentRole.mother),
          _link('father', 'duplicate', ParentRole.father),
          _link('mother', 'duplicate', ParentRole.mother),
        ],
      );

      final FamilyTree merged = _accepted(
        tree.tryMergePeople(
          keepId: PersonId('child1'),
          duplicateId: PersonId('duplicate'),
        ),
      ).tree;

      final FamilyTreeChange split = merged.trySplitPerson(
        keepId: PersonId('child1'),
        duplicateId: PersonId('duplicate'),
      );
      expect(split, isA<FamilyTreeChanged>());
      final FamilyTree restored = (split as FamilyTreeChanged).tree;
      expect(restored.people, hasLength(4));
      expect(restored.hasPerson(PersonId('duplicate')), isTrue);
      expect(restored.parentLinks, hasLength(4));
      expect(restored.people.length, tree.people.length);
    });

    test('merge producing a haram union is rejected', () {
      // father married to wife; merge wife into daughter creates father-daughter union
      final FamilyTree tree = _treeWith(
        <Person>[
          _person('father', name: 'الأب', sex: PersonSex.male),
          _person('wife', name: 'الزوجة', sex: PersonSex.female),
          _person('daughter', name: 'الابنة', sex: PersonSex.female),
        ],
        links: <ParentLink>[_link('father', 'daughter', ParentRole.father)],
        unions: <UnionPeriod>[_union('u1', 'father', 'wife')],
      );

      final FamilyTreeRejected rejected = _rejected(
        tree.tryMergePeople(
          keepId: PersonId('daughter'),
          duplicateId: PersonId('wife'),
        ),
      );
      expect(rejected.issues, isNotEmpty);
      // union becomes father-daughter which is forbidden
      expect(
        rejected.issues.map((GraphIssue i) => i.code),
        contains(GraphIssueCode.forbiddenUnion),
      );
      expect(tree.people, hasLength(3));
    });

    test('split without merge record is rejected', () {
      final FamilyTree tree = _treeWith(<Person>[_person('a'), _person('b')]);
      final FamilyTreeChange change = tree.trySplitPerson(
        keepId: PersonId('a'),
      );
      expect(change, isA<FamilyTreeRejected>());
    });
  });
}
