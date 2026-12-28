import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

void main() {
  group('UnionId', () {
    test('is a validated value object', () {
      expect(UnionId('u1'), UnionId('u1'));
      expect(UnionId('u1').hashCode, UnionId('u1').hashCode);
      expect(UnionId('u1'), isNot(UnionId('u2')));
      expect(() => UnionId(''), throwsArgumentError);
      expect(() => UnionId(' u1'), throwsArgumentError);
    });
  });

  group('UnionPeriod', () {
    test('reports parties and whether the union is current', () {
      final UnionPeriod union = UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('p1'),
        personBId: PersonId('p2'),
        state: UnionState.current,
      );
      expect(union.isCurrent, isTrue);
      expect(union.involves(PersonId('p1')), isTrue);
      expect(union.involves(PersonId('p2')), isTrue);
      expect(union.involves(PersonId('p3')), isFalse);
      expect(union.partnerOf(PersonId('p1')), PersonId('p2'));
      expect(union.partnerOf(PersonId('p2')), PersonId('p1'));
      expect(union.partnerOf(PersonId('p3')), isNull);

      for (final UnionState state in <UnionState>[
        UnionState.revocablyDivorced,
        UnionState.widowed,
        UnionState.irrevocablyDivorced,
        UnionState.unknown,
      ]) {
        expect(
          UnionPeriod(
            id: UnionId('u2'),
            personAId: PersonId('p1'),
            personBId: PersonId('p2'),
            state: state,
          ).isCurrent,
          isFalse,
          reason: 'state ${state.name} is not current',
        );
      }
    });

    test('keeps its period boundaries, including partial dates', () {
      final PartialDate start = PartialDate.month(2000, 1);
      final PartialDate end = PartialDate.day(2005, 6, 30);
      final UnionPeriod union = UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('p1'),
        personBId: PersonId('p2'),
        state: UnionState.revocablyDivorced,
        start: start,
        end: end,
      );
      expect(union.start, start);
      expect(union.end, end);
      expect(union.state, UnionState.revocablyDivorced);
    });

    test('is a value object over all fields', () {
      final UnionPeriod first = UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('p1'),
        personBId: PersonId('p2'),
        state: UnionState.revocablyDivorced,
        start: PartialDate.year(2000),
        end: PartialDate.year(2005),
      );
      final UnionPeriod same = UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('p1'),
        personBId: PersonId('p2'),
        state: UnionState.revocablyDivorced,
        start: PartialDate.year(2000),
        end: PartialDate.year(2005),
      );
      final UnionPeriod otherState = UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('p1'),
        personBId: PersonId('p2'),
        state: UnionState.widowed,
        start: PartialDate.year(2000),
        end: PartialDate.year(2005),
      );
      final UnionPeriod otherStart = UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('p1'),
        personBId: PersonId('p2'),
        state: UnionState.revocablyDivorced,
        start: PartialDate.year(2001),
        end: PartialDate.year(2005),
      );
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(otherState));
      expect(first, isNot(otherStart));
    });
  });
}
