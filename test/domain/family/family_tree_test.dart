import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/validation/graph_validator.dart';

import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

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

UnionPeriod _union(
  String id,
  String personAId,
  String personBId, {
  UnionState state = UnionState.current,
  PartialDate? start,
  PartialDate? end,
}) => UnionPeriod(
  id: UnionId(id),
  personAId: PersonId(personAId),
  personBId: PersonId(personBId),
  state: state,
  start: start,
  end: end,
);

FamilyTree _treeWith(
  List<Person> people, {
  List<ParentLink> links = const <ParentLink>[],
  List<UnionPeriod> unions = const <UnionPeriod>[],
  List<RelationClaim> claims = const <RelationClaim>[],
  List<DuplicateSuspicion> duplicateSuspicions = const <DuplicateSuspicion>[],
  PersonId? ownerId,
}) => FamilyTree.fromParts(
  id: FamilyTreeId('tree'),
  name: 'شجرة الاختبار',
  ownerId: ownerId,
  people: people,
  parentLinks: links,
  unions: unions,
  claims: claims,
  duplicateSuspicions: duplicateSuspicions,
);

FamilyTreeChanged _accepted(FamilyTreeChange change) {
  expect(change, isA<FamilyTreeChanged>());
  return change as FamilyTreeChanged;
}

FamilyTreeRejected _rejected(FamilyTreeChange change) {
  expect(change, isA<FamilyTreeRejected>());
  return change as FamilyTreeRejected;
}

FamilyTree _addPeople(FamilyTree tree, Iterable<Person> people) {
  FamilyTree current = tree;
  for (final Person person in people) {
    current = _accepted(current.tryAddPerson(person)).tree;
  }
  return current;
}

FamilyTree _addLinks(FamilyTree tree, Iterable<ParentLink> links) {
  FamilyTree current = tree;
  for (final ParentLink link in links) {
    current = _accepted(current.tryAddParentLink(link)).tree;
  }
  return current;
}

Set<GraphIssueCode> _codes(Iterable<GraphIssue> issues) =>
    issues.map((GraphIssue issue) => issue.code).toSet();

void main() {
  late QaFamilyDataset dataset;
  late FamilyTree base;
  late FamilyTree affinity;
  late FamilyTree unknown;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  group('tree creation and immutability', () {
    test('validates tree id and preserves Arabic tree names', () {
      expect(() => FamilyTreeId(''), throwsArgumentError);
      expect(() => FamilyTreeId(' tree'), throwsArgumentError);
      expect(FamilyTreeId('t1'), FamilyTreeId('t1'));
      expect(FamilyTreeId('t1').hashCode, FamilyTreeId('t1').hashCode);
      expect(FamilyTreeId('t1'), isNot(FamilyTreeId('t2')));

      final FamilyTree tree = FamilyTree.create(
        id: FamilyTreeId('t1'),
        name: '  عائلة الاختبار  ',
      );
      expect(tree.name, '  عائلة الاختبار  ');
      expect(tree.people, isEmpty);
      expect(tree.parentLinks, isEmpty);
      expect(tree.unions, isEmpty);
      expect(tree.ownerId, isNull);
      expect(
        () => FamilyTree.create(id: FamilyTreeId('t1'), name: '   '),
        throwsArgumentError,
      );
    });

    test('rejects a tree whose owner or parts are invalid', () {
      expect(
        () => FamilyTree.create(
          id: FamilyTreeId('t1'),
          name: 'شجرة',
          ownerId: PersonId('p1'),
        ),
        throwsA(
          isA<FamilyGraphException>().having(
            (FamilyGraphException error) => _codes(error.issues),
            'issue codes',
            <GraphIssueCode>{GraphIssueCode.unknownOwner},
          ),
        ),
      );
      expect(
        () => _treeWith(
          <Person>[_person('p1')],
          links: <ParentLink>[_link('p1', 'p1', ParentRole.father)],
        ),
        throwsA(
          isA<FamilyGraphException>().having(
            (FamilyGraphException error) => _codes(error.issues),
            'issue codes',
            <GraphIssueCode>{GraphIssueCode.selfParentLink},
          ),
        ),
      );
    });

    test('accepts a valid owner and keeps its card local to the tree', () {
      final FamilyTree tree = _treeWith(<Person>[
        _person('p1', name: 'أحمد'),
      ], ownerId: PersonId('p1'));
      expect(tree.ownerId, PersonId('p1'));
      expect(tree.personById(PersonId('p1'))!.displayName, 'أحمد');
    });

    test('exposes unmodifiable collections', () {
      expect(() => base.people.add(_person('extra')), throwsUnsupportedError);
      expect(
        () => base.parentLinks.add(_link('p1', 'p2', ParentRole.father)),
        throwsUnsupportedError,
      );
      expect(
        () => base.unions.add(_union('u9', 'p1', 'p2')),
        throwsUnsupportedError,
      );
      expect(
        () => base
            .parentLinksOfChild(PersonId('p7'))
            .add(_link('p1', 'p7', ParentRole.father)),
        throwsUnsupportedError,
      );
    });

    test('lookups and scoped lists resolve inside one tree', () {
      expect(base.personById(PersonId('missing')), isNull);
      expect(base.hasPerson(PersonId('p1')), isTrue);
      expect(base.hasPerson(PersonId('missing')), isFalse);

      final List<ParentLink> parentsOfOmar = base.parentLinksOfChild(
        PersonId('p7'),
      );
      expect(
        parentsOfOmar.map((ParentLink link) => link.role).toSet(),
        <ParentRole>{ParentRole.father, ParentRole.mother},
      );
      expect(
        parentsOfOmar.map((ParentLink link) => link.parentId).toSet(),
        <PersonId>{PersonId('p3'), PersonId('p6')},
      );
      expect(
        base
            .parentLinksOfParent(PersonId('p1'))
            .map((ParentLink link) => link.childId),
        <PersonId>{PersonId('p3'), PersonId('p4'), PersonId('p5')},
      );
      expect(base.unionsOf(PersonId('p3')), hasLength(1));
      expect(base.unionsOf(PersonId('p3')).single.id, UnionId('u1'));
      expect(base.unionsOf(PersonId('p1')), isEmpty);
    });
  });

  group('safe edits on one tree', () {
    test('adds a person without mutating the previous tree', () {
      final FamilyTree empty = FamilyTree.create(
        id: FamilyTreeId('t1'),
        name: 'شجرة',
      );
      final FamilyTreeChanged first = _accepted(
        empty.tryAddPerson(_person('p1', name: 'فاطمة', sex: PersonSex.female)),
      );
      final FamilyTreeChanged second = _accepted(
        first.tree.tryAddPerson(
          _person('p2', name: 'علي', sex: PersonSex.male),
        ),
      );
      expect(empty.people, isEmpty);
      expect(first.tree.people, hasLength(1));
      expect(second.tree.people, hasLength(2));
      expect(empty.personById(PersonId('p1')), isNull);
      expect(second.tree.personById(PersonId('p1'))!.displayName, 'فاطمة');

      final FamilyTreeRejected duplicate = _rejected(
        second.tree.tryAddPerson(_person('p1', name: 'مكرر')),
      );
      expect(_codes(duplicate.issues), <GraphIssueCode>{
        GraphIssueCode.duplicatePersonId,
      });
      expect(second.tree.people, hasLength(2));
      expect(second.tree.personById(PersonId('p1'))!.displayName, 'فاطمة');
    });

    test('rejects self, duplicate, unknown and conflicting parent links', () {
      final FamilyTree tree = _treeWith(
        <Person>[_person('ahmad'), _person('khalid'), _person('omar')],
        links: <ParentLink>[_link('ahmad', 'omar', ParentRole.father)],
      );

      final FamilyTreeRejected self = _rejected(
        tree.tryAddParentLink(_link('omar', 'omar', ParentRole.father)),
      );
      expect(_codes(self.issues), <GraphIssueCode>{
        GraphIssueCode.selfParentLink,
      });

      final FamilyTreeRejected duplicate = _rejected(
        tree.tryAddParentLink(_link('ahmad', 'omar', ParentRole.father)),
      );
      expect(_codes(duplicate.issues), <GraphIssueCode>{
        GraphIssueCode.duplicateParentLink,
      });

      final FamilyTreeRejected foreign = _rejected(
        tree.tryAddParentLink(_link('p8', 'omar', ParentRole.mother)),
      );
      expect(_codes(foreign.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });

      final FamilyTreeRejected conflict = _rejected(
        tree.tryAddParentLink(_link('khalid', 'omar', ParentRole.father)),
      );
      expect(_codes(conflict.issues), <GraphIssueCode>{
        GraphIssueCode.conflictingBiologicalParent,
      });
      expect(conflict.issues.single.role, ParentRole.father);
      expect(tree.parentLinks, hasLength(1));

      final FamilyTreeChanged reviewed = _accepted(
        tree.tryAddParentLink(
          _link(
            'khalid',
            'omar',
            ParentRole.father,
            status: ParentLinkStatus.underReview,
          ),
        ),
      );
      expect(reviewed.tree.parentLinks, hasLength(2));
      final List<ParentLink> fathers = reviewed.tree
          .parentLinksOfChild(PersonId('omar'))
          .where(
            (ParentLink link) =>
                link.role == ParentRole.father &&
                link.establishesBiologicalLineage,
          )
          .toList();
      expect(fathers, hasLength(1));
      expect(fathers.single.parentId, PersonId('ahmad'));
      expect(tree.parentLinks, hasLength(1));
    });

    test(
      'keeps adoptive and foster links separate from biological lineage',
      () {
        final FamilyTree tree = _treeWith(
          <Person>[
            _person('bioFather'),
            _person('adoptiveFather'),
            _person('fosterMother'),
            _person('child'),
          ],
          links: <ParentLink>[_link('bioFather', 'child', ParentRole.father)],
        );
        final FamilyTree withAdoptive = _accepted(
          tree.tryAddParentLink(
            _link(
              'adoptiveFather',
              'child',
              ParentRole.father,
              type: ParentLinkType.adoptive,
            ),
          ),
        ).tree;
        final FamilyTree withFoster = _accepted(
          withAdoptive.tryAddParentLink(
            _link(
              'fosterMother',
              'child',
              ParentRole.mother,
              type: ParentLinkType.foster,
            ),
          ),
        ).tree;
        final List<ParentLink> lineageLinks = withFoster.parentLinks
            .where((ParentLink link) => link.establishesBiologicalLineage)
            .toList();
        expect(lineageLinks, hasLength(1));
        expect(lineageLinks.single.parentId, PersonId('bioFather'));
        expect(
          withFoster.parentLinks.where(
            (ParentLink link) => link.type == ParentLinkType.adoptive,
          ),
          hasLength(1),
        );
        expect(
          withFoster.parentLinks.where(
            (ParentLink link) => link.type == ParentLinkType.foster,
          ),
          hasLength(1),
        );
      },
    );

    test('adds, rejects and keeps union records independent', () {
      final FamilyTree tree = _treeWith(<Person>[
        _person('p1'),
        _person('p2'),
        _person('p3'),
      ]);

      final FamilyTree withUnion = _accepted(
        tree.tryAddUnion(
          _union(
            'u1',
            'p1',
            'p2',
            state: UnionState.revocablyDivorced,
            start: PartialDate.month(2000, 1),
            end: PartialDate.month(2005, 6),
          ),
        ),
      ).tree;
      expect(tree.unions, isEmpty);
      expect(withUnion.unions, hasLength(1));

      final FamilyTreeRejected duplicateId = _rejected(
        withUnion.tryAddUnion(
          _union('u1', 'p1', 'p3', state: UnionState.revocablyDivorced),
        ),
      );
      expect(_codes(duplicateId.issues), <GraphIssueCode>{
        GraphIssueCode.duplicateUnionId,
      });

      final FamilyTreeRejected self = _rejected(
        tree.tryAddUnion(_union('u1', 'p1', 'p1')),
      );
      expect(_codes(self.issues), <GraphIssueCode>{GraphIssueCode.selfUnion});

      final FamilyTreeRejected unknownParty = _rejected(
        tree.tryAddUnion(_union('u1', 'p1', 'p9')),
      );
      expect(_codes(unknownParty.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });

      final FamilyTreeRejected reversed = _rejected(
        tree.tryAddUnion(
          _union(
            'u1',
            'p1',
            'p2',
            state: UnionState.irrevocablyDivorced,
            start: PartialDate.year(2010),
            end: PartialDate.year(2000),
          ),
        ),
      );
      expect(_codes(reversed.issues), <GraphIssueCode>{
        GraphIssueCode.unionEndBeforeStart,
      });

      final FamilyTreeRejected currentWithEnd = _rejected(
        tree.tryAddUnion(_union('u1', 'p1', 'p2', end: PartialDate.year(2020))),
      );
      expect(_codes(currentWithEnd.issues), <GraphIssueCode>{
        GraphIssueCode.currentUnionHasEndDate,
      });
      expect(tree.unions, isEmpty);
    });

    test('allows remarriage of the same pair and multiple current unions', () {
      FamilyTree tree = _treeWith(<Person>[
        _person('p1', sex: PersonSex.male),
        _person('p2', sex: PersonSex.female),
        _person('p3', sex: PersonSex.female),
      ]);
      tree = _accepted(
        tree.tryAddUnion(
          _union(
            'u1',
            'p1',
            'p2',
            state: UnionState.revocablyDivorced,
            start: PartialDate.year(2000),
            end: PartialDate.year(2005),
          ),
        ),
      ).tree;
      tree = _accepted(
        tree.tryAddUnion(
          _union('u2', 'p1', 'p2', start: PartialDate.year(2010)),
        ),
      ).tree;
      tree = _accepted(tree.tryAddUnion(_union('u3', 'p1', 'p3'))).tree;
      expect(tree.unions, hasLength(3));
      expect(tree.unionsOf(PersonId('p1')), hasLength(3));
      expect(tree.unionsOf(PersonId('p2')), hasLength(2));
    });
  });

  group('isolation across trees', () {
    test('same person id in different trees stays a different person', () {
      final Person baseP1 = base.personById(PersonId('p1'))!;
      final Person affinityP1 = affinity.personById(PersonId('p1'))!;
      final Person unknownP1 = unknown.personById(PersonId('p1'))!;
      expect(baseP1.displayName, 'محمد');
      expect(affinityP1.displayName, 'أحمد');
      expect(unknownP1.displayName, 'نور');
      expect(identical(baseP1, affinityP1), isFalse);
      expect(identical(baseP1, unknownP1), isFalse);
      expect(identical(affinityP1, unknownP1), isFalse);
      expect(base.id, FamilyTreeId('base'));
      expect(affinity.id, FamilyTreeId('affinity'));
      expect(unknown.id, FamilyTreeId('unknown'));
    });

    test('scoped lookups and unions never cross the tree boundary', () {
      final FamilyTree affinityOnly = affinity;
      expect(affinityOnly.hasPerson(PersonId('p8')), isFalse);
      expect(affinityOnly.personById(PersonId('p8')), isNull);
      expect(affinityOnly.unionsOf(PersonId('p3')), hasLength(1));
      expect(affinityOnly.unionsOf(PersonId('p5')), hasLength(2));
      expect(base.unionsOf(PersonId('p3')), hasLength(1));
      expect(unknown.unions, isEmpty);
    });

    test('rejects links and unions that reference another tree person', () {
      final FamilyTreeRejected parentLink = _rejected(
        affinity.tryAddParentLink(_link('p8', 'p1', ParentRole.father)),
      );
      expect(_codes(parentLink.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });
      expect(parentLink.issues.single.personIds, <PersonId>[PersonId('p8')]);

      final FamilyTreeRejected unionLink = _rejected(
        affinity.tryAddUnion(_union('u9', 'p1', 'p8')),
      );
      expect(_codes(unionLink.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });

      final FamilyTreeRejected childLink = _rejected(
        unknown.tryAddParentLink(_link('p1', 'p8', ParentRole.mother)),
      );
      expect(_codes(childLink.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });
      expect(
        affinity.people.where((Person p) => p.id == PersonId('p1')),
        hasLength(1),
      );
      expect(unknown.people, hasLength(4));
    });

    test('two trees with the same name and ids remain independent', () {
      final FamilyTree first = _addPeople(
        FamilyTree.create(id: FamilyTreeId('t1'), name: 'العائلة'),
        <Person>[_person('p1', name: 'أحمد')],
      );
      final FamilyTree second = _addPeople(
        FamilyTree.create(id: FamilyTreeId('t2'), name: 'العائلة'),
        <Person>[_person('p1', name: 'خالد'), _person('p2', name: 'هدى')],
      );
      final FamilyTreeRejected crossTreeUnion = _rejected(
        first.tryAddUnion(_union('u1', 'p1', 'p9')),
      );
      expect(_codes(crossTreeUnion.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });
      expect(first.unions, isEmpty);
      expect(second.unions, isEmpty);
      expect(first.personById(PersonId('p2')), isNull);
      expect(second.personById(PersonId('p2'))!.displayName, 'هدى');
      expect(first.id, isNot(second.id));
    });
  });

  group('K07 identity conflicts and lineage cycles', () {
    test(
      'merging a grandfather with his grandson is rejected without corruption',
      () {
        // In base: p1 (محمد) is father of p3 (أحمد), and p3 is father of p7 (عمر).
        expect(base.personById(PersonId('p1'))!.displayName, 'محمد');
        expect(base.personById(PersonId('p7'))!.displayName, 'عمر');

        final FamilyTreeRejected keepGrandson = _rejected(
          base.tryMergePeople(
            keepId: PersonId('p7'),
            duplicateId: PersonId('p1'),
          ),
        );
        expect(_codes(keepGrandson.issues), <GraphIssueCode>{
          GraphIssueCode.ancestryCycle,
        });
        expect(keepGrandson.issues, hasLength(1));
        final GraphIssue cycle = keepGrandson.issues.single;
        expect(cycle.cycle.first, cycle.cycle.last);
        expect(cycle.cycle.toSet(), <PersonId>{PersonId('p3'), PersonId('p7')});
        expect(cycle.cycle, hasLength(3));

        final FamilyTreeRejected keepGrandfather = _rejected(
          base.tryMergePeople(
            keepId: PersonId('p1'),
            duplicateId: PersonId('p7'),
          ),
        );
        expect(_codes(keepGrandfather.issues), <GraphIssueCode>{
          GraphIssueCode.ancestryCycle,
        });

        // The original tree is untouched and still complete.
        expect(base.people, hasLength(8));
        expect(base.parentLinks, hasLength(10));
        expect(base.unions, hasLength(1));
        expect(base.personById(PersonId('p1'))!.displayName, 'محمد');
        expect(base.personById(PersonId('p7'))!.displayName, 'عمر');
        expect(
          base.parentLinks.where((ParentLink l) => l.childId == PersonId('p7')),
          hasLength(2),
        );
      },
    );

    test('merging a parent with a child or two union partners is rejected', () {
      final FamilyTreeRejected parentChild = _rejected(
        base.tryMergePeople(
          keepId: PersonId('p3'),
          duplicateId: PersonId('p1'),
        ),
      );
      expect(
        _codes(parentChild.issues),
        contains(GraphIssueCode.selfParentLink),
      );

      final FamilyTreeRejected spouses = _rejected(
        base.tryMergePeople(
          keepId: PersonId('p3'),
          duplicateId: PersonId('p6'),
        ),
      );
      expect(_codes(spouses.issues), contains(GraphIssueCode.selfUnion));
      expect(
        _codes(spouses.issues),
        contains(GraphIssueCode.parentRoleAmbiguous),
      );
      expect(base.people, hasLength(8));
      expect(base.parentLinks, hasLength(10));
      expect(base.unions, hasLength(1));
    });

    test('rejects merging a person with themselves or an unknown person', () {
      final FamilyTreeRejected self = _rejected(
        base.tryMergePeople(
          keepId: PersonId('p1'),
          duplicateId: PersonId('p1'),
        ),
      );
      expect(_codes(self.issues), <GraphIssueCode>{GraphIssueCode.selfMerge});

      final FamilyTreeRejected unknownDuplicate = _rejected(
        base.tryMergePeople(
          keepId: PersonId('p1'),
          duplicateId: PersonId('p99'),
        ),
      );
      expect(_codes(unknownDuplicate.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });
      expect(base.people, hasLength(8));
      expect(
        () => base.tryMergePeople(
          keepId: PersonId('p1'),
          duplicateId: PersonId('p3'),
          mergedPerson: _person('p3'),
        ),
        throwsArgumentError,
      );
    });

    test(
      'merges duplicate records, rewires links, unions and owner safely',
      () {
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
            mergedPerson: _person(
              'child1',
              name: 'سارة أحمد',
              sex: PersonSex.female,
            ),
          ),
        );
        final FamilyTree result = merged.tree;
        expect(result.people.map((Person p) => p.id).toSet(), <PersonId>{
          PersonId('father'),
          PersonId('mother'),
          PersonId('child1'),
          PersonId('spouse'),
        });
        expect(result.personById(PersonId('child1'))!.displayName, 'سارة أحمد');
        expect(result.personById(PersonId('duplicate')), isNull);
        expect(result.parentLinks, hasLength(2));
        expect(
          result.parentLinks.map((ParentLink link) => link.childId).toSet(),
          <PersonId>{PersonId('child1')},
        );
        expect(result.unions.single.personAId, PersonId('child1'));
        expect(result.unions.single.personBId, PersonId('spouse'));
        expect(result.ownerId, PersonId('child1'));

        // The input tree was never mutated.
        expect(tree.people, hasLength(5));
        expect(tree.parentLinks, hasLength(4));
        expect(tree.ownerId, PersonId('duplicate'));
      },
    );

    test('allows cousin marriage alongside shared grandparents', () {
      FamilyTree tree = _addPeople(
        FamilyTree.create(id: FamilyTreeId('cousins'), name: 'أبناء العم'),
        <Person>[
          _person('g1', name: 'الجد'),
          _person('g2', name: 'الجدة'),
          _person('f1', name: 'العم'),
          _person('f2', name: 'الخالة'),
          _person('cousin1', name: 'ابن العم'),
          _person('cousin2', name: 'ابنة العم'),
        ],
      );
      tree = _addLinks(tree, <ParentLink>[
        _link('g1', 'f1', ParentRole.father),
        _link('g2', 'f1', ParentRole.mother),
        _link('g1', 'f2', ParentRole.father),
        _link('g2', 'f2', ParentRole.mother),
        _link('f1', 'cousin1', ParentRole.father),
        _link('f2', 'cousin2', ParentRole.mother),
      ]);
      final FamilyTree withCousinMarriage = _accepted(
        tree.tryAddUnion(
          _union('u1', 'cousin1', 'cousin2', start: PartialDate.year(2020)),
        ),
      ).tree;
      expect(withCousinMarriage.unions, hasLength(1));
      expect(withCousinMarriage.parentLinks, hasLength(6));
      final FamilyTreeRejected selfMarriageAfterCousin = _rejected(
        withCousinMarriage.tryMergePeople(
          keepId: PersonId('cousin1'),
          duplicateId: PersonId('cousin2'),
        ),
      );
      expect(_codes(selfMarriageAfterCousin.issues), <GraphIssueCode>{
        GraphIssueCode.selfUnion,
      });
    });
  });

  group('claims, suspicions and evidence retraction', () {
    test(
      'adds claims without placeholder people and rejects invalid facts',
      () {
        final FamilyTree tree = _treeWith(<Person>[
          _person('a', sex: PersonSex.male),
          _person('b', sex: PersonSex.male),
        ]);
        final RelationClaim claim = RelationClaim(
          id: ClaimId('c1'),
          subjectId: PersonId('a'),
          relativeId: PersonId('b'),
          relation: ClaimRelation.maternalUncle,
        );
        final FamilyTree withClaim = _accepted(tree.tryAddClaim(claim)).tree;
        expect(tree.claims, isEmpty);
        expect(withClaim.claims, <RelationClaim>[claim]);
        expect(withClaim.people, hasLength(2));
        expect(withClaim.parentLinks, isEmpty);
        expect(withClaim.unions, isEmpty);
        expect(withClaim.claimById(ClaimId('c1')), claim);
        expect(
          withClaim.claimsBetween(PersonId('a'), PersonId('b')),
          <RelationClaim>[claim],
        );
        expect(withClaim.claimsBetween(PersonId('b'), PersonId('a')), isEmpty);
        expect(() => withClaim.claims.add(claim), throwsUnsupportedError);

        final FamilyTreeRejected duplicateId = _rejected(
          withClaim.tryAddClaim(
            RelationClaim(
              id: ClaimId('c1'),
              subjectId: PersonId('a'),
              relativeId: PersonId('b'),
              relation: ClaimRelation.paternalUncle,
            ),
          ),
        );
        expect(_codes(duplicateId.issues), <GraphIssueCode>{
          GraphIssueCode.duplicateClaimId,
        });

        final FamilyTreeRejected duplicateFact = _rejected(
          withClaim.tryAddClaim(
            RelationClaim(
              id: ClaimId('c2'),
              subjectId: PersonId('a'),
              relativeId: PersonId('b'),
              relation: ClaimRelation.maternalUncle,
            ),
          ),
        );
        expect(_codes(duplicateFact.issues), <GraphIssueCode>{
          GraphIssueCode.duplicateClaim,
        });

        final FamilyTreeRejected self = _rejected(
          tree.tryAddClaim(
            RelationClaim(
              id: ClaimId('c3'),
              subjectId: PersonId('a'),
              relativeId: PersonId('a'),
              relation: ClaimRelation.brotherUnspecified,
            ),
          ),
        );
        expect(_codes(self.issues), <GraphIssueCode>{
          GraphIssueCode.claimSelfReference,
        });

        final FamilyTreeRejected unknown = _rejected(
          tree.tryAddClaim(
            RelationClaim(
              id: ClaimId('c4'),
              subjectId: PersonId('a'),
              relativeId: PersonId('ghost'),
              relation: ClaimRelation.brotherUnspecified,
            ),
          ),
        );
        expect(_codes(unknown.issues), <GraphIssueCode>{
          GraphIssueCode.unknownPerson,
        });
        expect(withClaim.claims, hasLength(1));
      },
    );

    test('withdraws, confirms and rejects unknown claim ids', () {
      final RelationClaim claim = RelationClaim(
        id: ClaimId('c1'),
        subjectId: PersonId('a'),
        relativeId: PersonId('b'),
        relation: ClaimRelation.brotherUnspecified,
      );
      final FamilyTree withClaim = _accepted(
        _treeWith(<Person>[
          _person('a', sex: PersonSex.male),
          _person('b', sex: PersonSex.male),
        ]).tryAddClaim(claim),
      ).tree;

      final FamilyTreeRejected unknownWithdraw = _rejected(
        withClaim.tryWithdrawClaim(ClaimId('missing')),
      );
      expect(unknownWithdraw.issues.single.code, GraphIssueCode.unknownClaim);
      final FamilyTreeRejected unknownConfirm = _rejected(
        withClaim.tryConfirmClaim(ClaimId('missing')),
      );
      expect(unknownConfirm.issues.single.code, GraphIssueCode.unknownClaim);

      final FamilyTree confirmed = _accepted(
        withClaim.tryConfirmClaim(ClaimId('c1')),
      ).tree;
      expect(confirmed.claims.single.status, ClaimStatus.declared);
      expect(withClaim.claims.single.status, ClaimStatus.declared);

      final FamilyTree withdrawn = _accepted(
        confirmed.tryWithdrawClaim(ClaimId('c1')),
      ).tree;
      expect(withdrawn.claims, isEmpty);
      expect(withdrawn.people, hasLength(2));
      expect(withClaim.claims, hasLength(1));
    });

    test('removes parent links and unions and rejects missing targets', () {
      final ParentLink fatherToChild = _link(
        'father',
        'child',
        ParentRole.father,
      );
      final ParentLink motherToChild = _link(
        'mother',
        'child',
        ParentRole.mother,
      );
      final FamilyTree tree = _treeWith(
        <Person>[
          _person('father', sex: PersonSex.male),
          _person('mother', sex: PersonSex.female),
          _person('child', sex: PersonSex.male),
          _person('other', sex: PersonSex.male),
        ],
        links: <ParentLink>[fatherToChild, motherToChild],
        unions: <UnionPeriod>[_union('u1', 'father', 'mother')],
      );

      final FamilyTree withoutFather = _accepted(
        tree.tryRemoveParentLink(fatherToChild),
      ).tree;
      expect(withoutFather.parentLinks, <ParentLink>[motherToChild]);
      expect(withoutFather.people, hasLength(4));
      expect(withoutFather.unions, hasLength(1));
      expect(tree.parentLinks, hasLength(2));
      expect(tree.parentLinks, contains(fatherToChild));

      final FamilyTreeRejected missingLink = _rejected(
        tree.tryRemoveParentLink(
          _link(
            'father',
            'child',
            ParentRole.father,
            type: ParentLinkType.adoptive,
          ),
        ),
      );
      expect(missingLink.issues.single.code, GraphIssueCode.unknownParentLink);
      expect(missingLink.issues.single.role, ParentRole.father);

      final FamilyTree withoutUnion = _accepted(
        tree.tryRemoveUnion(UnionId('u1')),
      ).tree;
      expect(withoutUnion.unions, isEmpty);
      expect(withoutUnion.parentLinks, hasLength(2));
      expect(withoutUnion.people, hasLength(4));
      expect(tree.unions, hasLength(1));

      final FamilyTreeRejected missingUnion = _rejected(
        tree.tryRemoveUnion(UnionId('u9')),
      );
      expect(missingUnion.issues.single.code, GraphIssueCode.unknownUnion);
    });

    test('records duplicate suspicions without merging and validates them', () {
      final FamilyTree tree = _treeWith(<Person>[
        _person('a', sex: PersonSex.male),
        _person('b', sex: PersonSex.male),
        _person('c', sex: PersonSex.male),
      ]);
      final DuplicateSuspicion suspicion = DuplicateSuspicion(
        id: SuspicionId('s1'),
        firstPersonId: PersonId('a'),
        secondPersonId: PersonId('b'),
      );
      final FamilyTree withSuspicion = _accepted(
        tree.tryRaiseDuplicateSuspicion(suspicion),
      ).tree;
      expect(tree.duplicateSuspicions, isEmpty);
      expect(withSuspicion.duplicateSuspicions, <DuplicateSuspicion>[
        suspicion,
      ]);
      expect(withSuspicion.people, hasLength(3));
      expect(withSuspicion.suspicionsOf(PersonId('a')), <DuplicateSuspicion>[
        suspicion,
      ]);
      expect(withSuspicion.suspicionsOf(PersonId('c')), isEmpty);
      expect(
        () => withSuspicion.duplicateSuspicions.add(suspicion),
        throwsUnsupportedError,
      );

      final FamilyTreeRejected duplicateId = _rejected(
        withSuspicion.tryRaiseDuplicateSuspicion(
          DuplicateSuspicion(
            id: SuspicionId('s1'),
            firstPersonId: PersonId('c'),
            secondPersonId: PersonId('b'),
          ),
        ),
      );
      expect(_codes(duplicateId.issues), <GraphIssueCode>{
        GraphIssueCode.duplicateSuspicionId,
      });

      final FamilyTreeRejected duplicatePair = _rejected(
        withSuspicion.tryRaiseDuplicateSuspicion(
          DuplicateSuspicion(
            id: SuspicionId('s2'),
            firstPersonId: PersonId('b'),
            secondPersonId: PersonId('a'),
          ),
        ),
      );
      expect(_codes(duplicatePair.issues), <GraphIssueCode>{
        GraphIssueCode.duplicateSuspicion,
      });

      final FamilyTreeRejected self = _rejected(
        tree.tryRaiseDuplicateSuspicion(
          DuplicateSuspicion(
            id: SuspicionId('s3'),
            firstPersonId: PersonId('a'),
            secondPersonId: PersonId('a'),
          ),
        ),
      );
      expect(_codes(self.issues), <GraphIssueCode>{
        GraphIssueCode.selfDuplicateSuspicion,
      });

      final FamilyTreeRejected unknown = _rejected(
        tree.tryRaiseDuplicateSuspicion(
          DuplicateSuspicion(
            id: SuspicionId('s4'),
            firstPersonId: PersonId('a'),
            secondPersonId: PersonId('ghost'),
          ),
        ),
      );
      expect(_codes(unknown.issues), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });
      expect(withSuspicion.duplicateSuspicions, hasLength(1));
    });

    test(
      'merge rewrites claims and suspicions and resolves the duplicate pair',
      () {
        final FamilyTree tree = _treeWith(
          <Person>[
            _person('keep', sex: PersonSex.male),
            _person('dup', sex: PersonSex.male),
            _person('other', sex: PersonSex.male),
            _person('third', sex: PersonSex.male),
          ],
          claims: <RelationClaim>[
            RelationClaim(
              id: ClaimId('c1'),
              subjectId: PersonId('dup'),
              relativeId: PersonId('other'),
              relation: ClaimRelation.brotherUnspecified,
            ),
            RelationClaim(
              id: ClaimId('c2'),
              subjectId: PersonId('keep'),
              relativeId: PersonId('dup'),
              relation: ClaimRelation.brotherUnspecified,
            ),
            RelationClaim(
              id: ClaimId('c3'),
              subjectId: PersonId('keep'),
              relativeId: PersonId('other'),
              relation: ClaimRelation.brotherUnspecified,
            ),
          ],
          duplicateSuspicions: <DuplicateSuspicion>[
            DuplicateSuspicion(
              id: SuspicionId('s1'),
              firstPersonId: PersonId('dup'),
              secondPersonId: PersonId('third'),
            ),
            DuplicateSuspicion(
              id: SuspicionId('s2'),
              firstPersonId: PersonId('keep'),
              secondPersonId: PersonId('dup'),
            ),
            DuplicateSuspicion(
              id: SuspicionId('s3'),
              firstPersonId: PersonId('third'),
              secondPersonId: PersonId('other'),
            ),
          ],
        );
        final FamilyTree merged = _accepted(
          tree.tryMergePeople(
            keepId: PersonId('keep'),
            duplicateId: PersonId('dup'),
          ),
        ).tree;
        expect(
          merged.people.map((Person person) => person.id).toSet(),
          <PersonId>{PersonId('keep'), PersonId('other'), PersonId('third')},
        );
        expect(merged.claims.map((RelationClaim claim) => claim.id), <ClaimId>[
          ClaimId('c1'),
        ]);
        expect(merged.claims.single.subjectId, PersonId('keep'));
        expect(merged.claims.single.relativeId, PersonId('other'));
        expect(merged.claims.single.status, ClaimStatus.declared);
        expect(
          merged.duplicateSuspicions.map(
            (DuplicateSuspicion suspicion) => suspicion.id,
          ),
          <SuspicionId>[SuspicionId('s1'), SuspicionId('s3')],
        );
        expect(
          merged.duplicateSuspicions.first.firstPersonId,
          PersonId('keep'),
        );
        expect(
          merged.duplicateSuspicions.first.secondPersonId,
          PersonId('third'),
        );
        expect(tree.claims, hasLength(3));
        expect(tree.duplicateSuspicions, hasLength(3));
        expect(tree.claims.first.subjectId, PersonId('dup'));
      },
    );
  });
}
