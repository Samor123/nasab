import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'qa_family.dart';

/// Builds a validated domain [FamilyTree] from one synthetic fixture tree.
///
/// The adapter only maps fixture rows to domain objects; it never copies the
/// fixture's expectations. Each fixture parent row expands to one biological
/// confirmed link per recorded father or mother, and every union row becomes
/// its own [UnionPeriod] with a local id `u1`, `u2`, ... in row order.
FamilyTree domainTreeFromFixture(QaFamilyTree source) {
  final List<Person> people = <Person>[
    for (final QaPerson person in source.people)
      Person(
        id: PersonId(person.id),
        displayName: person.name,
        sex: switch (person.sex) {
          'M' => PersonSex.male,
          'F' => PersonSex.female,
          null => null,
          _ => throw ArgumentError.value(
            person.sex,
            'sex',
            'unknown fixture sex for ${source.id}/${person.id}',
          ),
        },
      ),
  ];

  final List<ParentLink> parentLinks = <ParentLink>[];
  for (final QaParentLink row in source.parents) {
    final PersonId childId = PersonId(row.childId);
    if (row.fatherId != null) {
      parentLinks.add(
        ParentLink(
          parentId: PersonId(row.fatherId!),
          childId: childId,
          role: ParentRole.father,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        ),
      );
    }
    if (row.motherId != null) {
      parentLinks.add(
        ParentLink(
          parentId: PersonId(row.motherId!),
          childId: childId,
          role: ParentRole.mother,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        ),
      );
    }
  }

  final List<UnionPeriod> unions = <UnionPeriod>[
    for (int index = 0; index < source.unions.length; index++)
      UnionPeriod(
        id: UnionId('u${index + 1}'),
        personAId: PersonId(source.unions[index].personAId),
        personBId: PersonId(source.unions[index].personBId),
        state: _unionStateFromFixture(source.unions[index].state),
      ),
  ];

  return FamilyTree.fromIllustrativeParts(
    id: FamilyTreeId(source.id),
    name: source.id,
    people: people,
    parentLinks: parentLinks,
    unions: unions,
  );
}

UnionState _unionStateFromFixture(String state) {
  return switch (state) {
    'current' => UnionState.current,
    'divorced' => UnionState.revocablyDivorced,
    'widowed' => UnionState.widowed,
    'ended' => UnionState.irrevocablyDivorced,
    'unknown' => UnionState.unknown,
    _ => throw ArgumentError.value(state, 'state', 'unknown union state'),
  };
}
