import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/person_profile.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';

PersonProfileProblem _problem(PersonProfileProblemCode code) =>
    PersonProfileProblem(code);

List<PersonProfileProblemCode> _codes(PersonProfileValidation validation) =>
    validation.problems.map((PersonProfileProblem p) => p.code).toList();

FamilyTree _tree({String id = 'profile-tree'}) => FamilyTree.fromParts(
  id: FamilyTreeId(id),
  name: 'شجرة تجريبية',
  ownerId: PersonId('p1'),
  people: <Person>[
    Person(
      id: PersonId('p1'),
      displayName: 'سالم',
      birthDate: PartialDate.month(1950, 4),
      birthPlace: 'جدة',
    ),
    Person(id: PersonId('p2'), displayName: 'فاطمة'),
  ],
);

void main() {
  group('PersonDateDraft and PersonProfileDateParser', () {
    test(
      'round-trips a stored partial date without losing precision or raw',
      () {
        final PartialDate date = PartialDate.day(
          1950,
          4,
          12,
          calendar: CalendarSystem.hijri,
          isApproximate: true,
          rawValue: '  أوائل الخمسينيات  ',
        );
        final PersonDateDraft draft = PersonDateDraft.fromDate(date);
        expect(draft.hasDate, isTrue);
        expect(draft.calendar, CalendarSystem.hijri);
        expect(draft.precision, DatePrecision.day);
        expect(draft.isApproximate, isTrue);
        expect(draft.rawValue, '  أوائل الخمسينيات  ');
        expect(draft.year, '1950');
        expect(draft.month, '4');
        expect(draft.day, '12');
        expect(PersonDateDraft.fromDate(null).hasDate, isFalse);
        expect(PersonDateDraft.fromDate(null), const PersonDateDraft());
        expect(draft.copyWith(year: '1951').year, '1951');
        expect(draft.copyWith(year: '1951').day, '12');
      },
    );

    test(
      'parses Western, Arabic-Indic and Persian digits for all precisions',
      () {
        const PersonProfileDateParser parser = PersonProfileDateParser();
        PersonProfileValidation check(PersonDateDraft date) => parser.validate(
          PersonProfileDraft(displayName: 'سالم', birthDate: date),
        );

        final PersonProfileValidation year = check(
          const PersonDateDraft(hasDate: true, year: '١٩٥٠'),
        );
        expect(year.isValid, isTrue);
        expect(year.birthDate, PartialDate.year(1950));

        final PersonProfileValidation month = check(
          const PersonDateDraft(
            hasDate: true,
            precision: DatePrecision.month,
            year: '۱۳۵۰',
            month: '۱۲',
          ),
        );
        expect(month.isValid, isTrue);
        expect(
          month.birthDate,
          PartialDate.month(1350, 12, calendar: CalendarSystem.gregorian),
        );

        final PersonProfileValidation day = check(
          const PersonDateDraft(
            hasDate: true,
            precision: DatePrecision.day,
            calendar: CalendarSystem.hijri,
            year: '1440',
            month: '9',
            day: '30',
          ),
        );
        expect(day.isValid, isTrue);
        expect(
          day.birthDate,
          PartialDate.day(1440, 9, 30, calendar: CalendarSystem.hijri),
        );

        final PersonProfileValidation leapDay = check(
          const PersonDateDraft(
            hasDate: true,
            precision: DatePrecision.day,
            year: '2020',
            month: '2',
            day: '29',
          ),
        );
        expect(leapDay.isValid, isTrue);
        expect(leapDay.birthDate, PartialDate.day(2020, 2, 29));
      },
    );

    test('reports missing and impossible date components', () {
      const PersonProfileDateParser parser = PersonProfileDateParser();
      PersonProfileValidation check(PersonProfileDraft draft) =>
          parser.validate(draft);

      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: '   ',
              birthDate: PersonDateDraft(hasDate: true),
            ),
          ),
        ),
        <PersonProfileProblemCode>[
          PersonProfileProblemCode.nameRequired,
          PersonProfileProblemCode.birthYearRequired,
        ],
      );
      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: 'سالم',
              birthDate: PersonDateDraft(hasDate: true, year: '0'),
            ),
          ),
        ),
        <PersonProfileProblemCode>[PersonProfileProblemCode.birthYearInvalid],
      );
      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: 'سالم',
              birthDate: PersonDateDraft(
                hasDate: true,
                precision: DatePrecision.month,
                year: '1950',
              ),
            ),
          ),
        ),
        <PersonProfileProblemCode>[PersonProfileProblemCode.birthMonthRequired],
      );
      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: 'سالم',
              birthDate: PersonDateDraft(
                hasDate: true,
                precision: DatePrecision.month,
                year: '1950',
                month: '13',
              ),
            ),
          ),
        ),
        <PersonProfileProblemCode>[PersonProfileProblemCode.birthMonthInvalid],
      );
      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: 'سالم',
              birthDate: PersonDateDraft(
                hasDate: true,
                precision: DatePrecision.day,
                year: '2021',
                month: '2',
                day: '29',
              ),
            ),
          ),
        ),
        <PersonProfileProblemCode>[PersonProfileProblemCode.birthDayInvalid],
      );
      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: 'سالم',
              deathDate: PersonDateDraft(
                hasDate: true,
                isApproximate: true,
                year: '2020',
              ),
            ),
          ),
        ),
        <PersonProfileProblemCode>[PersonProfileProblemCode.deathRawRequired],
      );
      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: 'سالم',
              deathDate: PersonDateDraft(hasDate: true, year: 'abc'),
            ),
          ),
        ),
        <PersonProfileProblemCode>[PersonProfileProblemCode.deathYearInvalid],
      );
      expect(
        _codes(
          check(
            const PersonProfileDraft(
              displayName: 'سالم',
              deathDate: PersonDateDraft(
                hasDate: true,
                precision: DatePrecision.day,
                year: '2020',
                month: '4',
              ),
            ),
          ),
        ),
        <PersonProfileProblemCode>[PersonProfileProblemCode.deathDayRequired],
      );
    });

    test('detects definite death-before-birth and allows partial overlap', () {
      const PersonProfileDateParser parser = PersonProfileDateParser();
      final PersonProfileValidation reversed = parser.validate(
        const PersonProfileDraft(
          displayName: 'سالم',
          birthDate: PersonDateDraft(hasDate: true, year: '2000'),
          deathDate: PersonDateDraft(hasDate: true, year: '1990'),
        ),
      );
      expect(_codes(reversed), <PersonProfileProblemCode>[
        PersonProfileProblemCode.deathBeforeBirth,
      ]);
      expect(reversed.birthDate, PartialDate.year(2000));
      expect(reversed.deathDate, PartialDate.year(1990));

      final PersonProfileValidation overlap = parser.validate(
        const PersonProfileDraft(
          displayName: 'سالم',
          birthDate: PersonDateDraft(hasDate: true, year: '2000'),
          deathDate: PersonDateDraft(
            hasDate: true,
            precision: DatePrecision.month,
            year: '2000',
            month: '2',
          ),
        ),
      );
      expect(overlap.isValid, isTrue);

      final PersonProfileValidation crossCalendar = parser.validate(
        const PersonProfileDraft(
          displayName: 'سالم',
          birthDate: PersonDateDraft(
            hasDate: true,
            calendar: CalendarSystem.hijri,
            year: '1400',
          ),
          deathDate: PersonDateDraft(
            hasDate: true,
            calendar: CalendarSystem.gregorian,
            year: '1980',
          ),
        ),
      );
      expect(crossCalendar.isValid, isTrue);
    });
  });

  group('PersonProfileSession', () {
    test('initializes from the pinned person and saves one updated tree', () {
      final FamilyTree original = _tree();
      final PersonProfileSession session = PersonProfileSession(
        tree: original,
        personId: PersonId('p1'),
      );
      expect(session.treeId, original.id);
      expect(session.person, original.personById(PersonId('p1')));
      expect(session.draft.displayName, 'سالم');
      expect(session.draft.birthPlace, 'جدة');
      expect(session.draft.birthDate.hasDate, isTrue);
      expect(session.draft.birthDate.precision, DatePrecision.month);
      expect(session.draft.deathDate.hasDate, isFalse);
      expect(session.draft.sex, isNull);

      session.updateDraft(
        session.draft.copyWith(
          displayName: 'سالم المحدّث',
          lifeStatus: PersonLifeStatus.deceased,
          birthDate: const PersonDateDraft(
            hasDate: true,
            precision: DatePrecision.day,
            calendar: CalendarSystem.hijri,
            year: '١٣٧٠',
            month: '٩',
            day: '١',
            isApproximate: true,
            rawValue: 'أوائل الخمسينيات',
          ),
          deathDate: const PersonDateDraft(hasDate: true, year: '2020'),
          birthPlace: 'الرياض',
          deathPlace: 'مكة',
          occupation: 'مهندس',
          education: 'جامعي',
          residence: 'جدة',
          bio: 'سيرة',
          notes: 'ملاحظة',
          photoRef: 'synthetic-photo',
        ),
      );
      final PersonProfileSaveResult result = session.save(latestTree: original);
      expect(result, isA<PersonProfileSaved>());
      final PersonProfileSaved saved = result as PersonProfileSaved;
      expect(saved.tree.id, original.id);
      expect(saved.tree.people, hasLength(2));
      expect(
        saved.tree.personById(PersonId('p2')),
        original.personById(PersonId('p2')),
      );
      final Person person = saved.tree.personById(PersonId('p1'))!;
      expect(person.displayName, 'سالم المحدّث');
      expect(person.sex, isNull);
      expect(person.lifeStatus, PersonLifeStatus.deceased);
      expect(
        person.birthDate,
        PartialDate.day(
          1370,
          9,
          1,
          calendar: CalendarSystem.hijri,
          isApproximate: true,
          rawValue: 'أوائل الخمسينيات',
        ),
      );
      expect(person.deathDate, PartialDate.year(2020));
      expect(person.birthPlace, 'الرياض');
      expect(person.deathPlace, 'مكة');
      expect(person.occupation, 'مهندس');
      expect(person.education, 'جامعي');
      expect(person.residence, 'جدة');
      expect(person.bio, 'سيرة');
      expect(person.notes, 'ملاحظة');
      expect(person.photoRef, 'synthetic-photo');
      expect(original.personById(PersonId('p1'))!.displayName, 'سالم');
      expect(original.personById(PersonId('p1'))!.birthPlace, 'جدة');
    });

    test(
      'keeps entered Arabic/Persian names verbatim and clears optional fields',
      () {
        final FamilyTree original = _tree();
        final PersonProfileSession session = PersonProfileSession(
          tree: original,
          personId: PersonId('p1'),
        );
        session.updateDraft(
          session.draft.copyWith(
            displayName: '  علی رضا  ',
            birthDate: const PersonDateDraft(),
            birthPlace: '',
          ),
        );
        final PersonProfileSaveResult result = session.save(
          latestTree: original,
        );
        final Person person = (result as PersonProfileSaved).tree.personById(
          PersonId('p1'),
        )!;
        expect(person.displayName, '  علی رضا  ');
        expect(person.birthDate, isNull);
        expect(person.deathDate, isNull);
        expect(person.birthPlace, isNull);
        expect(person.occupation, isNull);
        expect(person.photoRef, isNull);
      },
    );

    test('rejects a different tree or missing person without redirect', () {
      final FamilyTree original = _tree();
      final PersonProfileSession session = PersonProfileSession(
        tree: original,
        personId: PersonId('p1'),
      );
      final PersonProfileSaveResult mismatch = session.save(
        latestTree: _tree(id: 'other-tree'),
      );
      expect(mismatch, isA<PersonProfileRejected>());
      expect(
        (mismatch as PersonProfileRejected).problems,
        <PersonProfileProblem>[_problem(PersonProfileProblemCode.treeMismatch)],
      );

      final FamilyTree withoutP1 = FamilyTree.fromParts(
        id: original.id,
        name: original.name,
        people: <Person>[original.personById(PersonId('p2'))!],
      );
      final PersonProfileSaveResult missing = session.save(
        latestTree: withoutP1,
      );
      expect(missing, isA<PersonProfileRejected>());
      expect(
        (missing as PersonProfileRejected).problems,
        <PersonProfileProblem>[
          _problem(PersonProfileProblemCode.personMissing),
        ],
      );

      final PersonProfileSession missingSession = PersonProfileSession(
        tree: withoutP1,
        personId: PersonId('p1'),
      );
      expect(missingSession.person, isNull);
      final PersonProfileSaveResult result = missingSession.save(
        latestTree: withoutP1,
      );
      expect((result as PersonProfileRejected).problems, <PersonProfileProblem>[
        _problem(PersonProfileProblemCode.personMissing),
      ]);
    });

    test('rejects invalid drafts without changing the latest tree', () {
      final FamilyTree original = _tree();
      final PersonProfileSession session = PersonProfileSession(
        tree: original,
        personId: PersonId('p1'),
      );
      session.updateDraft(
        session.draft.copyWith(
          displayName: ' ',
          birthDate: const PersonDateDraft(
            hasDate: true,
            isApproximate: true,
            year: '2000',
          ),
        ),
      );
      final PersonProfileSaveResult result = session.save(latestTree: original);
      expect(result, isA<PersonProfileRejected>());
      expect((result as PersonProfileRejected).problems, <PersonProfileProblem>[
        _problem(PersonProfileProblemCode.nameRequired),
        _problem(PersonProfileProblemCode.birthRawRequired),
      ]);

      session.updateDraft(
        const PersonProfileDraft(
          displayName: 'سالم',
          birthDate: PersonDateDraft(hasDate: true, year: '2000'),
          deathDate: PersonDateDraft(hasDate: true, year: '1990'),
        ),
      );
      final PersonProfileSaveResult reversed = session.save(
        latestTree: original,
      );
      expect(
        (reversed as PersonProfileRejected).problems,
        <PersonProfileProblem>[
          _problem(PersonProfileProblemCode.deathBeforeBirth),
        ],
      );
      expect(original.personById(PersonId('p1'))!.displayName, 'سالم');
    });

    test('maps graph rejection issues to profile problems', () {
      final FamilyTree original = _tree();
      final PersonProfileSession session = PersonProfileSession(
        tree: original,
        personId: PersonId('p1'),
      );
      // The parser validates reversed dates first; a graph-level rejection can
      // still surface unknown person when the target was removed mid-save.
      final FamilyTree removed = FamilyTree.fromParts(
        id: original.id,
        name: original.name,
        people: <Person>[original.personById(PersonId('p2'))!],
      );
      session.updateDraft(
        session.draft.copyWith(birthDate: const PersonDateDraft()),
      );
      final PersonProfileSaveResult result = session.save(latestTree: removed);
      expect(result, isA<PersonProfileRejected>());
    });
  });
}
