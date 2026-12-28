import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/validation/graph_validator.dart';

FamilyTree _tree() => FamilyTree.fromParts(
  id: FamilyTreeId('profile-tree'),
  name: 'شجرة تجريبية',
  ownerId: PersonId('p1'),
  people: <Person>[
    Person(id: PersonId('p1'), displayName: 'سالم', sex: PersonSex.male),
    Person(id: PersonId('p2'), displayName: 'جوهرة', sex: PersonSex.female),
    Person(id: PersonId('p3'), displayName: 'فهد'),
  ],
  parentLinks: <ParentLink>[
    ParentLink(
      parentId: PersonId('p1'),
      childId: PersonId('p3'),
      role: ParentRole.father,
      type: ParentLinkType.biological,
      status: ParentLinkStatus.confirmed,
    ),
  ],
  unions: <UnionPeriod>[
    UnionPeriod(
      id: UnionId('u1'),
      personAId: PersonId('p1'),
      personBId: PersonId('p2'),
      state: UnionState.current,
    ),
  ],
  claims: <RelationClaim>[
    RelationClaim(
      id: ClaimId('c1'),
      subjectId: PersonId('p2'),
      relativeId: PersonId('p3'),
      relation: ClaimRelation.maternalUncle,
    ),
  ],
);

Set<GraphIssueCode> _codes(FamilyTreeRejected rejection) =>
    rejection.issues.map((GraphIssue issue) => issue.code).toSet();

void main() {
  group('Person profile fields and partial dates', () {
    test('stores optional profile fields and preserves partial dates', () {
      final PartialDate birth = PartialDate.month(
        1950,
        3,
        calendar: CalendarSystem.hijri,
        isApproximate: true,
        rawValue: '  أوائل الخمسينيات  ',
      );
      final PartialDate death = PartialDate.year(
        1440,
        calendar: CalendarSystem.hijri,
      );
      final Person person = Person(
        id: PersonId('p1'),
        displayName: 'فاطمة',
        birthDate: birth,
        deathDate: death,
        birthPlace: 'جدة',
        deathPlace: 'المدينة',
        occupation: 'معلمة',
        education: 'جامعية',
        residence: 'الرياض',
        bio: 'سيرة مختصرة',
        notes: 'ملاحظة',
        photoRef: 'synthetic-photo',
      );
      expect(person.sex, isNull);
      expect(person.lifeStatus, PersonLifeStatus.unknown);
      expect(person.birthDate, birth);
      expect(person.deathDate, death);
      expect(person.birthDate!.rawValue, '  أوائل الخمسينيات  ');
      expect(person.birthPlace, 'جدة');
      expect(person.deathPlace, 'المدينة');
      expect(person.occupation, 'معلمة');
      expect(person.education, 'جامعية');
      expect(person.residence, 'الرياض');
      expect(person.bio, 'سيرة مختصرة');
      expect(person.notes, 'ملاحظة');
      expect(person.photoRef, 'synthetic-photo');
    });

    test('copyWith updates and clears optional profile fields', () {
      final PartialDate birth = PartialDate.year(1950);
      final PartialDate death = PartialDate.day(2020, 2, 29);
      final Person original = Person(
        id: PersonId('p1'),
        displayName: 'سالم',
        sex: PersonSex.male,
        lifeStatus: PersonLifeStatus.deceased,
        birthDate: birth,
        deathDate: death,
        birthPlace: 'جدة',
        notes: 'قديم',
        photoRef: 'synthetic-photo',
      );
      final Person updated = original.copyWith(
        birthDate: null,
        clearBirthDate: true,
        deathDate: null,
        clearDeathDate: true,
        birthPlace: null,
        clearBirthPlace: true,
        notes: null,
        clearNotes: true,
        photoRef: null,
        clearPhotoRef: true,
      );
      expect(updated.id, original.id);
      expect(updated.sex, PersonSex.male);
      expect(updated.lifeStatus, PersonLifeStatus.deceased);
      expect(updated.birthDate, isNull);
      expect(updated.deathDate, isNull);
      expect(updated.birthPlace, isNull);
      expect(updated.notes, isNull);
      expect(updated.photoRef, isNull);
      expect(original.birthDate, birth);
      expect(original.deathDate, death);
    });

    test('rejects blank optional text and padded photo references', () {
      expect(
        () =>
            Person(id: PersonId('p1'), displayName: 'سالم', birthPlace: '   '),
        throwsArgumentError,
      );
      expect(
        () => Person(id: PersonId('p1'), displayName: 'سالم', bio: '\n'),
        throwsArgumentError,
      );
      expect(
        () => Person(id: PersonId('p1'), displayName: 'سالم', photoRef: ' x '),
        throwsArgumentError,
      );
      expect(
        () => Person(id: PersonId('p1'), displayName: 'سالم', photoRef: ''),
        throwsArgumentError,
      );
    });
  });

  group('FamilyTree.tryUpdatePerson', () {
    test('replaces only the target person and preserves all other data', () {
      final FamilyTree original = _tree();
      final Person updated = Person(
        id: PersonId('p1'),
        displayName: 'سالم المحدّث',
        lifeStatus: PersonLifeStatus.deceased,
        birthDate: PartialDate.year(1940),
        deathDate: PartialDate.month(2020, 6),
        birthPlace: 'الرياض',
        occupation: 'مهندس',
      );
      final FamilyTreeChange change = original.tryUpdatePerson(updated);
      expect(change, isA<FamilyTreeChanged>());
      final FamilyTree tree = (change as FamilyTreeChanged).tree;
      expect(tree.personById(PersonId('p1')), updated);
      expect(
        tree.personById(PersonId('p2')),
        original.personById(PersonId('p2')),
      );
      expect(
        tree.personById(PersonId('p3')),
        original.personById(PersonId('p3')),
      );
      expect(tree.parentLinks, original.parentLinks);
      expect(tree.unions, original.unions);
      expect(tree.claims, original.claims);
      expect(tree.duplicateSuspicions, original.duplicateSuspicions);
      expect(tree.ownerId, original.ownerId);
      expect(tree.id, original.id);
      expect(tree.name, original.name);
      expect(original.personById(PersonId('p1'))!.displayName, 'سالم');
    });

    test('rejects a person id from another tree without changing the tree', () {
      final FamilyTree original = _tree();
      final FamilyTreeChange change = original.tryUpdatePerson(
        Person(id: PersonId('outsider'), displayName: 'غريب'),
      );
      expect(change, isA<FamilyTreeRejected>());
      expect(_codes(change as FamilyTreeRejected), <GraphIssueCode>{
        GraphIssueCode.unknownPerson,
      });
      expect(original.people, hasLength(3));
      expect(original.hasPerson(PersonId('outsider')), isFalse);
    });

    test('does not infer sex from a new display name', () {
      final FamilyTree original = _tree();
      final Person unknown = original.personById(PersonId('p3'))!;
      expect(unknown.sex, isNull);
      final FamilyTree feminineName = (original.tryUpdatePerson(
        unknown.copyWith(displayName: 'فاطمة'),
      ) as FamilyTreeChanged).tree;
      final FamilyTree masculineName = (original.tryUpdatePerson(
        feminineName.personById(PersonId('p3'))!.copyWith(displayName: 'أحمد'),
      ) as FamilyTreeChanged).tree;
      expect(feminineName.personById(PersonId('p3'))!.sex, isNull);
      expect(masculineName.personById(PersonId('p3'))!.sex, isNull);
    });

    test('rejects definitely reversed dates and accepts partial overlaps', () {
      final FamilyTree original = _tree();
      final Person base = original.personById(PersonId('p3'))!;
      final FamilyTreeChange reversed = original.tryUpdatePerson(
        base.copyWith(
          birthDate: PartialDate.year(2000),
          deathDate: PartialDate.year(1990),
        ),
      );
      expect(reversed, isA<FamilyTreeRejected>());
      expect(_codes(reversed as FamilyTreeRejected), <GraphIssueCode>{
        GraphIssueCode.deathBeforeBirth,
      });
      expect(original.personById(PersonId('p3'))!.birthDate, isNull);

      final FamilyTreeChange reversedDay = original.tryUpdatePerson(
        base.copyWith(
          birthDate: PartialDate.day(2000, 3, 15),
          deathDate: PartialDate.day(2000, 3, 14),
        ),
      );
      expect(reversedDay, isA<FamilyTreeRejected>());

      for (final (PartialDate birth, PartialDate death)
          in <(PartialDate, PartialDate)>[
            (PartialDate.year(2000), PartialDate.year(2000)),
            (PartialDate.year(2000), PartialDate.month(2000, 1)),
            (PartialDate.month(2000, 3), PartialDate.year(2000)),
            (PartialDate.day(2000, 3, 15), PartialDate.month(2000, 3)),
          ]) {
        final FamilyTreeChange allowed = original.tryUpdatePerson(
          base.copyWith(birthDate: birth, deathDate: death),
        );
        expect(allowed, isA<FamilyTreeChanged>(), reason: '$birth -> $death');
      }

      final FamilyTreeChange approximate = original.tryUpdatePerson(
        base.copyWith(
          birthDate: PartialDate.year(
            2000,
            isApproximate: true,
            rawValue: 'أوائل القرن',
          ),
          deathDate: PartialDate.year(1990),
        ),
      );
      expect(
        approximate,
        isA<FamilyTreeRejected>(),
        reason: 'approximate dates still compare by normalized components',
      );
    });

    test('never compares dates across calendars', () {
      final FamilyTree original = _tree();
      final Person base = original.personById(PersonId('p3'))!;
      final FamilyTreeChange change = original.tryUpdatePerson(
        base.copyWith(
          birthDate: PartialDate.year(
            1410,
            calendar: CalendarSystem.hijri,
            isApproximate: true,
            rawValue: 'أوائل الثمانينات الهجرية',
          ),
          deathDate: PartialDate.year(1990, calendar: CalendarSystem.gregorian),
        ),
      );
      expect(change, isA<FamilyTreeChanged>());
      final Person stored = (change as FamilyTreeChanged).tree.personById(
        PersonId('p3'),
      )!;
      expect(stored.birthDate!.calendar, CalendarSystem.hijri);
      expect(stored.deathDate!.calendar, CalendarSystem.gregorian);
    });
  });
}
