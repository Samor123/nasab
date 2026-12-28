import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/people_directory.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

Person _person(String id, String name) =>
    Person(id: PersonId(id), displayName: name);

ParentLink _link(
  String parent,
  String child, {
  ParentRole role = ParentRole.father,
  ParentLinkType type = ParentLinkType.biological,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => ParentLink(
  parentId: PersonId(parent),
  childId: PersonId(child),
  role: role,
  type: type,
  status: status,
);

FamilyTree _tree({
  String? ownerId,
  required List<Person> people,
  List<ParentLink> parentLinks = const <ParentLink>[],
  List<UnionPeriod> unions = const <UnionPeriod>[],
  List<RelationClaim> claims = const <RelationClaim>[],
  List<DuplicateSuspicion> suspicions = const <DuplicateSuspicion>[],
}) => FamilyTree.fromParts(
  id: FamilyTreeId('t'),
  name: 'test',
  ownerId: ownerId == null ? null : PersonId(ownerId),
  people: people,
  parentLinks: parentLinks,
  unions: unions,
  claims: claims,
  duplicateSuspicions: suspicions,
);

void main() {
  test('normalizes search text without changing display names', () {
    expect(normalizePersonSearchText('  أَحْمَد   عَلِي  '), 'احمد علي');
    expect(
      normalizePersonSearchText('أحمد'),
      normalizePersonSearchText('احمد'),
    );
    expect(
      normalizePersonSearchText('فاطمة'),
      normalizePersonSearchText('فاطمه'),
    );
    expect(normalizePersonSearchText('مُحَمَّد'), 'محمد');
    expect(normalizePersonSearchText('مــحمد'), 'محمد');
    expect(normalizePersonSearchText('علي'), normalizePersonSearchText('علی'));
    expect(
      normalizePersonSearchText('کريم'),
      normalizePersonSearchText('كريم'),
    );
    expect(
      normalizePersonSearchText('می\u200cرود'),
      normalizePersonSearchText('ميرود'),
    );
    expect(
      normalizePersonSearchText('Sara'),
      normalizePersonSearchText('SARA'),
    );

    final PeopleDirectory directory = PeopleDirectory.fromTree(
      _tree(people: <Person>[_person('p1', 'أَحْمَد  علي')]),
    );
    expect(directory.entries.single.person.displayName, 'أَحْمَد  علي');
    expect(directory.entries.single.normalizedName, 'احمد علي');
  });

  test(
    'lists every person once in tree order and keeps display names intact',
    () {
      final FamilyTree tree = _tree(
        ownerId: 'p1',
        people: <Person>[
          _person('p1', 'محمد'),
          _person('p2', 'فاطمة'),
          _person('p3', 'علي'),
          _person('p4', 'نور'),
        ],
        parentLinks: <ParentLink>[_link('p1', 'p2'), _link('p3', 'p4')],
      );
      final PeopleDirectory directory = PeopleDirectory.fromTree(tree);

      expect(directory.totalCount, 4);
      expect(
        directory.entries.map((PeopleEntry e) => e.person.id.value).toList(),
        <String>['p1', 'p2', 'p3', 'p4'],
      );
      expect(
        directory.entries.map((PeopleEntry e) => e.person.displayName).toList(),
        <String>['محمد', 'فاطمة', 'علي', 'نور'],
      );
      expect(directory.anchorPersonId, PersonId('p1'));
      expect(directory.entryById(PersonId('p1'))!.isSeparated, isFalse);
      expect(directory.entryById(PersonId('p2'))!.isSeparated, isFalse);
      expect(directory.entryById(PersonId('p3'))!.isSeparated, isTrue);
      expect(directory.entryById(PersonId('p4'))!.isSeparated, isTrue);
      expect(directory.separatedCount, 2);
    },
  );

  test(
    'computes separation from parent links and unions around the anchor',
    () {
      final FamilyTree tree = _tree(
        ownerId: 'p1',
        people: <Person>[
          _person('p1', 'أحمد'),
          _person('p2', 'سارة'),
          _person('p3', 'باسل'),
          _person('p4', 'هدى'),
          _person('p5', 'منفصل'),
          _person('p6', 'وحيد'),
        ],
        parentLinks: <ParentLink>[
          _link('p1', 'p2', role: ParentRole.father),
          _link('p3', 'p4', type: ParentLinkType.adoptive),
        ],
        unions: <UnionPeriod>[
          UnionPeriod(
            id: UnionId('u1'),
            personAId: PersonId('p2'),
            personBId: PersonId('p3'),
            state: UnionState.current,
          ),
        ],
        claims: <RelationClaim>[
          RelationClaim(
            id: ClaimId('c1'),
            subjectId: PersonId('p1'),
            relativeId: PersonId('p5'),
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      final PeopleDirectory directory = PeopleDirectory.fromTree(tree);

      // p1-p2-p3-p4 are connected through a parent link and a union; the claim
      // alone does not move p5 into the main component.
      for (final String id in <String>['p1', 'p2', 'p3', 'p4']) {
        expect(
          directory.entryById(PersonId(id))!.isSeparated,
          isFalse,
          reason: id,
        );
      }
      expect(directory.entryById(PersonId('p5'))!.isSeparated, isTrue);
      expect(directory.entryById(PersonId('p6'))!.isSeparated, isTrue);
      expect(directory.separatedCount, 2);

      final PeopleDirectory fromP5 = PeopleDirectory.fromTree(
        tree,
        anchorId: PersonId('p5'),
      );
      expect(fromP5.anchorPersonId, PersonId('p5'));
      expect(fromP5.entryById(PersonId('p5'))!.isSeparated, isFalse);
      expect(fromP5.entryById(PersonId('p1'))!.isSeparated, isTrue);
      expect(fromP5.separatedCount, 5);

      final PeopleDirectory unknownAnchor = PeopleDirectory.fromTree(
        tree,
        anchorId: PersonId('missing'),
      );
      expect(unknownAnchor.anchorPersonId, PersonId('p1'));
    },
  );

  test('falls back to the largest component when no owner is set', () {
    final FamilyTree tree = _tree(
      people: <Person>[
        _person('a', 'أ'),
        _person('b', 'ب'),
        _person('c', 'ج'),
        _person('d', 'د'),
      ],
      parentLinks: <ParentLink>[_link('b', 'c')],
    );
    final PeopleDirectory directory = PeopleDirectory.fromTree(tree);
    expect(directory.anchorPersonId, PersonId('b'));
    expect(directory.entryById(PersonId('b'))!.isSeparated, isFalse);
    expect(directory.entryById(PersonId('c'))!.isSeparated, isFalse);
    expect(directory.entryById(PersonId('a'))!.isSeparated, isTrue);
    expect(directory.entryById(PersonId('d'))!.isSeparated, isTrue);
  });

  test(
    'search matches tolerant Arabic and Persian forms and separated people',
    () {
      final FamilyTree tree = _tree(
        ownerId: 'p1',
        people: <Person>[
          _person('p1', 'أحمد محمد'),
          _person('p2', 'فاطمة علي'),
          _person('p3', 'علی رضا'),
          _person('p4', 'سارة'),
          _person('p5', 'احمد منفصل'),
        ],
        parentLinks: <ParentLink>[_link('p1', 'p4')],
      );
      final PeopleDirectory directory = PeopleDirectory.fromTree(tree);

      expect(directory.search('').length, 5);
      expect(directory.search('   ').length, 5);
      expect(directory.search('أحمد').length, 2);
      expect(
        directory.search('احمد').map((PeopleEntry e) => e.person.id.value),
        <String>['p1', 'p5'],
      );
      expect(
        directory.search('محمد أحمد').map((PeopleEntry e) => e.person.id.value),
        <String>['p1'],
      );
      expect(
        directory.search('فاطمه').map((PeopleEntry e) => e.person.id.value),
        <String>['p2'],
      );
      expect(
        directory.search('علي').map((PeopleEntry e) => e.person.id.value),
        <String>['p2', 'p3'],
      );
      expect(directory.search('منفصل').single.person.id, PersonId('p5'));
      expect(directory.search('منفصل').single.isSeparated, isTrue);
      expect(directory.search('غير موجود'), isEmpty);
      expect(directory.search(' ').length, 5);
    },
  );

  test('flags similar names without merging and exposes explicit cues', () {
    final FamilyTree tree = _tree(
      ownerId: 'p1',
      people: <Person>[
        _person('p1', 'أحمد'),
        _person('p2', 'احمد'),
        _person('p3', 'أحمد علي'),
        _person('p4', 'فاطمة'),
        _person('p5', 'محمد'),
      ],
      parentLinks: <ParentLink>[
        _link('p5', 'p1', role: ParentRole.father),
        _link(
          'p4',
          'p1',
          role: ParentRole.mother,
          status: ParentLinkStatus.confirmed,
        ),
        _link(
          'p3',
          'p2',
          role: ParentRole.father,
          status: ParentLinkStatus.provisional,
        ),
        _link(
          'p4',
          'p5',
          role: ParentRole.mother,
          status: ParentLinkStatus.underReview,
        ),
      ],
      suspicions: <DuplicateSuspicion>[
        DuplicateSuspicion(
          id: SuspicionId('s1'),
          firstPersonId: PersonId('p1'),
          secondPersonId: PersonId('p2'),
        ),
      ],
    );
    final PeopleDirectory directory = PeopleDirectory.fromTree(tree);

    expect(directory.totalCount, 5);
    final PeopleEntry first = directory.entryById(PersonId('p1'))!;
    final PeopleEntry second = directory.entryById(PersonId('p2'))!;
    final PeopleEntry third = directory.entryById(PersonId('p3'))!;
    expect(first.person.id, isNot(second.person.id));
    expect(first.person.displayName, 'أحمد');
    expect(second.person.displayName, 'احمد');
    expect(first.similarNamePeerIds, <PersonId>[PersonId('p2')]);
    expect(second.similarNamePeerIds, <PersonId>[PersonId('p1')]);
    expect(first.hasSimilarName, isTrue);
    expect(third.hasSimilarName, isFalse);
    expect(third.similarNamePeerIds, isEmpty);

    expect(first.suspectedDuplicateIds, <PersonId>[PersonId('p2')]);
    expect(second.suspectedDuplicateIds, <PersonId>[PersonId('p1')]);
    expect(first.hasSuspectedDuplicate, isTrue);
    expect(third.hasSuspectedDuplicate, isFalse);

    expect(first.fatherNames, <String>['محمد']);
    expect(first.motherNames, <String>['فاطمة']);
    // Provisional father and under-review mother are not confirmed cues.
    expect(second.fatherNames, isEmpty);
    expect(second.motherNames, isEmpty);
    expect(directory.entryById(PersonId('p5'))!.motherNames, isEmpty);
  });

  test('handles an empty tree without inventing people or an anchor', () {
    final PeopleDirectory directory = PeopleDirectory.fromTree(
      _tree(people: const <Person>[]),
    );
    expect(directory.entries, isEmpty);
    expect(directory.totalCount, 0);
    expect(directory.separatedCount, 0);
    expect(directory.anchorPersonId, isNull);
    expect(directory.search('أحمد'), isEmpty);
    expect(directory.entryById(PersonId('p1')), isNull);
  });
}
