import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  group('PersonId', () {
    test('is a value object and rejects blank or padded identifiers', () {
      expect(PersonId('p1'), PersonId('p1'));
      expect(PersonId('p1').hashCode, PersonId('p1').hashCode);
      expect(PersonId('p1'), isNot(PersonId('p2')));
      expect(() => PersonId(''), throwsArgumentError);
      expect(() => PersonId('   '), throwsArgumentError);
      expect(() => PersonId(' p1'), throwsArgumentError);
      expect(() => PersonId('p1 '), throwsArgumentError);
    });
  });

  group('Person', () {
    test('keeps Arabic and Persian display names exactly as entered', () {
      final Person fatima = Person(
        id: PersonId('p1'),
        displayName: 'فاطمة',
        sex: PersonSex.female,
      );
      final Person persian = Person(id: PersonId('p2'), displayName: 'علی');
      final Person spaced = Person(id: PersonId('p3'), displayName: '  أحمد  ');
      expect(fatima.displayName, 'فاطمة');
      expect(persian.displayName, 'علی');
      expect(spaced.displayName, '  أحمد  ');
    });

    test('rejects a blank display name', () {
      expect(
        () => Person(id: PersonId('p1'), displayName: ''),
        throwsArgumentError,
      );
      expect(
        () => Person(id: PersonId('p1'), displayName: ' \t\n'),
        throwsArgumentError,
      );
    });

    test('does not infer sex from names and keeps unknown sex null', () {
      final Person masculineName = Person(
        id: PersonId('p1'),
        displayName: 'محمد',
      );
      final Person feminineName = Person(
        id: PersonId('p2'),
        displayName: 'نور',
      );
      expect(masculineName.sex, isNull);
      expect(feminineName.sex, isNull);
      expect(masculineName.lifeStatus, PersonLifeStatus.unknown);
    });

    test('copyWith can update fields and explicitly clear sex', () {
      final Person original = Person(
        id: PersonId('p1'),
        displayName: 'سارة',
        sex: PersonSex.female,
        lifeStatus: PersonLifeStatus.alive,
      );
      final Person renamed = original.copyWith(displayName: 'ساره');
      final Person cleared = original.copyWith(clearSex: true);
      final Person deceased = original.copyWith(
        lifeStatus: PersonLifeStatus.deceased,
      );
      expect(original.displayName, 'سارة');
      expect(renamed.id, original.id);
      expect(renamed.displayName, 'ساره');
      expect(renamed.sex, PersonSex.female);
      expect(cleared.sex, isNull);
      expect(deceased.lifeStatus, PersonLifeStatus.deceased);
      expect(original.copyWith(sex: PersonSex.male).sex, PersonSex.male);
    });

    test('equality uses identity fields and all profile fields', () {
      final Person first = Person(
        id: PersonId('p1'),
        displayName: 'أحمد',
        sex: PersonSex.male,
      );
      final Person same = Person(
        id: PersonId('p1'),
        displayName: 'أحمد',
        sex: PersonSex.male,
      );
      final Person otherSex = Person(
        id: PersonId('p1'),
        displayName: 'أحمد',
        sex: PersonSex.female,
      );
      final Person otherId = Person(
        id: PersonId('p2'),
        displayName: 'أحمد',
        sex: PersonSex.male,
      );
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(otherSex));
      expect(first, isNot(otherId));
    });
  });
}
