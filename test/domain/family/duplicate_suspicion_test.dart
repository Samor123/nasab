import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  group('SuspicionId', () {
    test('is a validated value object', () {
      expect(SuspicionId('s1'), SuspicionId('s1'));
      expect(SuspicionId('s1').hashCode, SuspicionId('s1').hashCode);
      expect(SuspicionId('s1'), isNot(SuspicionId('s2')));
      expect(SuspicionId('s1').toString(), 'SuspicionId(s1)');
      expect(() => SuspicionId(''), throwsArgumentError);
      expect(() => SuspicionId('  '), throwsArgumentError);
      expect(() => SuspicionId(' s1'), throwsArgumentError);
      expect(() => SuspicionId('s1 '), throwsArgumentError);
    });
  });

  group('DuplicateSuspicion', () {
    test('keeps both records and source as a value', () {
      DuplicateSuspicion suspicion = DuplicateSuspicion(
        id: SuspicionId('s1'),
        firstPersonId: PersonId('p1'),
        secondPersonId: PersonId('p2'),
        source: SuspicionSource.imported,
      );
      expect(suspicion.id, SuspicionId('s1'));
      expect(suspicion.firstPersonId, PersonId('p1'));
      expect(suspicion.secondPersonId, PersonId('p2'));
      expect(suspicion.source, SuspicionSource.imported);
      expect(
        suspicion,
        DuplicateSuspicion(
          id: SuspicionId('s1'),
          firstPersonId: PersonId('p1'),
          secondPersonId: PersonId('p2'),
          source: SuspicionSource.imported,
        ),
      );
      expect(
        suspicion.hashCode,
        DuplicateSuspicion(
          id: SuspicionId('s1'),
          firstPersonId: PersonId('p1'),
          secondPersonId: PersonId('p2'),
          source: SuspicionSource.imported,
        ).hashCode,
      );
      expect(suspicion.toString(), contains('p1'));
      expect(suspicion.toString(), contains('p2'));
    });

    test('reports participation, the other record and self suspicion', () {
      DuplicateSuspicion suspicion = DuplicateSuspicion(
        id: SuspicionId('s1'),
        firstPersonId: PersonId('p1'),
        secondPersonId: PersonId('p2'),
      );
      expect(suspicion.source, SuspicionSource.userReported);
      expect(suspicion.isSelfSuspicion, isFalse);
      expect(suspicion.involves(PersonId('p1')), isTrue);
      expect(suspicion.involves(PersonId('p2')), isTrue);
      expect(suspicion.involves(PersonId('p3')), isFalse);
      expect(suspicion.otherPersonOf(PersonId('p1')), PersonId('p2'));
      expect(suspicion.otherPersonOf(PersonId('p2')), PersonId('p1'));
      expect(suspicion.otherPersonOf(PersonId('p3')), isNull);

      DuplicateSuspicion self = DuplicateSuspicion(
        id: SuspicionId('s2'),
        firstPersonId: PersonId('p1'),
        secondPersonId: PersonId('p1'),
      );
      expect(self.isSelfSuspicion, isTrue);
      expect(self.otherPersonOf(PersonId('p1')), PersonId('p1'));

      final DuplicateSuspicion rewritten = suspicion.copyWith(
        firstPersonId: PersonId('p9'),
        secondPersonId: PersonId('p8'),
        source: SuspicionSource.imported,
      );
      expect(rewritten.id, SuspicionId('s1'));
      expect(rewritten.firstPersonId, PersonId('p9'));
      expect(rewritten.secondPersonId, PersonId('p8'));
      expect(rewritten.source, SuspicionSource.imported);
      expect(suspicion.firstPersonId, PersonId('p1'));
      expect(
        SuspicionSource.values.map((SuspicionSource source) => source.name),
        <String>['userReported', 'imported'],
      );
    });
  });
}
