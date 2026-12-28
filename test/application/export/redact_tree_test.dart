import 'package:flutter_test/flutter_test.dart';

import 'package:nasab/application/export/redact_tree.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  test('redacts living and unknown people but keeps deceased people', () {
    final Person living = Person(
      id: PersonId('living'),
      displayName: 'Living Name',
      lifeStatus: PersonLifeStatus.alive,
      photoRef: 'photo',
      birthPlace: 'City',
      notes: 'secret',
    );
    final Person unknown = Person(
      id: PersonId('unknown'),
      displayName: 'Unknown Name',
      lifeStatus: PersonLifeStatus.unknown,
    );
    final Person deceased = Person(
      id: PersonId('deceased'),
      displayName: 'Deceased Name',
      lifeStatus: PersonLifeStatus.deceased,
      birthDate: null,
    );
    final FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('t'),
      name: 'Private Family',
      people: [living, unknown, deceased],
    );

    final FamilyTree redacted = redactTree(tree);

    expect(redacted.people[0].displayName, redactedPersonLabel);
    expect(redacted.people[0].photoRef, isNull);
    expect(redacted.people[0].birthPlace, isNull);
    expect(redacted.people[0].notes, isNull);
    expect(redacted.people[1].displayName, redactedPersonLabel);
    expect(redacted.people[2].displayName, 'Deceased Name');
  });

  test('includeAll keeps all profile fields', () {
    final Person living = Person(
      id: PersonId('living'),
      displayName: 'Living Name',
      lifeStatus: PersonLifeStatus.alive,
    );
    final FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('t'),
      name: 'Family',
      people: [living],
    );
    final FamilyTree redacted = redactTree(
      tree,
      policy: const ExportRedactionPolicy(mode: ExportPrivacyMode.includeAll),
    );
    expect(redacted.people.single.displayName, 'Living Name');
  });
}
