import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/breastfeeding_link.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  test('breastfeeding link establishes mahram but not lineage', () {
    final link = BreastfeedingLink(
      childId: PersonId('c'),
      wetNurseId: PersonId('n'),
    );
    expect(link.establishesMahram, isTrue);
    expect(link.establishesBiologicalLineage, isFalse);
  });
}
