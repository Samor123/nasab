import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/validation/date_validator.dart';

void main() {
  group('DateValidator', () {
    const DateValidator validator = DateValidator();

    test('accepts open and coherent ranges', () {
      expect(validator.validateRange(null, null), isEmpty);
      expect(validator.validateRange(PartialDate.year(2000), null), isEmpty);
      expect(validator.validateRange(null, PartialDate.year(2000)), isEmpty);
      expect(
        validator.validateRange(PartialDate.year(2000), PartialDate.year(2005)),
        isEmpty,
      );
      expect(
        validator.validateRange(
          PartialDate.day(2000, 1, 1),
          PartialDate.day(2000, 1, 1),
        ),
        isEmpty,
      );
    });

    test('rejects a definitely reversed range', () {
      final List<DateIssue> byYear = validator.validateRange(
        PartialDate.year(2005),
        PartialDate.year(2000),
      );
      expect(byYear, hasLength(1));
      expect(byYear.single.code, DateIssueCode.endBeforeStart);
      final List<DateIssue> byMonth = validator.validateRange(
        PartialDate.month(2005, 6),
        PartialDate.month(2005, 3),
      );
      expect(byMonth.single.code, DateIssueCode.endBeforeStart);
      final List<DateIssue> byDay = validator.validateRange(
        PartialDate.day(2005, 6, 10),
        PartialDate.day(2005, 6, 9),
      );
      expect(byDay.single.code, DateIssueCode.endBeforeStart);
    });

    test(
      'does not flag ranges that may overlap or use different calendars',
      () {
        expect(
          validator.validateRange(
            PartialDate.year(2000),
            PartialDate.month(2000, 3),
          ),
          isEmpty,
        );
        expect(
          validator.validateRange(
            PartialDate.month(2005, 3),
            PartialDate.year(2005),
          ),
          isEmpty,
        );
        expect(
          validator.validateRange(
            PartialDate.year(2005),
            PartialDate.year(1420, calendar: CalendarSystem.hijri),
          ),
          isEmpty,
        );
      },
    );

    test('flags a current union that carries an end date', () {
      final UnionPeriod currentWithEnd = UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('p1'),
        personBId: PersonId('p2'),
        state: UnionState.current,
        start: PartialDate.year(2000),
        end: PartialDate.year(2010),
      );
      final List<DateIssue> issues = validator.validateUnionPeriod(
        currentWithEnd,
      );
      expect(issues.map((DateIssue issue) => issue.code), <DateIssueCode>[
        DateIssueCode.currentStateWithEndDate,
      ]);
    });

    test(
      'accepts ended states with or without dates and reports both issues',
      () {
        expect(
          validator.validateUnionPeriod(
            UnionPeriod(
              id: UnionId('u1'),
              personAId: PersonId('p1'),
              personBId: PersonId('p2'),
              state: UnionState.revocablyDivorced,
              start: PartialDate.year(2000),
              end: PartialDate.year(2005),
            ),
          ),
          isEmpty,
        );
        expect(
          validator.validateUnionPeriod(
            UnionPeriod(
              id: UnionId('u1'),
              personAId: PersonId('p1'),
              personBId: PersonId('p2'),
              state: UnionState.widowed,
            ),
          ),
          isEmpty,
        );
        expect(
          validator.validateUnionPeriod(
            UnionPeriod(
              id: UnionId('u1'),
              personAId: PersonId('p1'),
              personBId: PersonId('p2'),
              state: UnionState.unknown,
            ),
          ),
          isEmpty,
        );
        final List<DateIssue> both = validator.validateUnionPeriod(
          UnionPeriod(
            id: UnionId('u1'),
            personAId: PersonId('p1'),
            personBId: PersonId('p2'),
            state: UnionState.current,
            start: PartialDate.year(2010),
            end: PartialDate.year(2000),
          ),
        );
        expect(
          both.map((DateIssue issue) => issue.code).toSet(),
          <DateIssueCode>{
            DateIssueCode.endBeforeStart,
            DateIssueCode.currentStateWithEndDate,
          },
        );
      },
    );
  });
}
