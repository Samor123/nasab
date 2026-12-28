import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

/// Synthetic demonstration family used by app-level tests.
///
/// It is intentionally separate from the `qa/` test fixture, contains a person
/// with two current marriages so repeated positions are visible, and carries
/// no real family data.
FamilyTree syntheticDemoTree({
  FamilyTreeId? id,
  String name = 'synthetic-demo',
}) {
  const ParentLinkType biological = ParentLinkType.biological;
  const ParentLinkStatus confirmed = ParentLinkStatus.confirmed;
  return FamilyTree.fromParts(
    id: id ?? FamilyTreeId('synthetic-demo'),
    name: name,
    ownerId: PersonId('s1'),
    people: <Person>[
      Person(id: PersonId('s1'), displayName: 'سالم', sex: PersonSex.male),
      Person(id: PersonId('s2'), displayName: 'جوهرة', sex: PersonSex.female),
      Person(id: PersonId('s3'), displayName: 'عائشة', sex: PersonSex.female),
      Person(id: PersonId('s4'), displayName: 'فهد', sex: PersonSex.male),
      Person(id: PersonId('s5'), displayName: 'لولوة', sex: PersonSex.female),
      Person(id: PersonId('s6'), displayName: 'راكان', sex: PersonSex.male),
      Person(id: PersonId('s7'), displayName: 'دانة', sex: PersonSex.female),
      Person(id: PersonId('s8'), displayName: 'بدر', sex: PersonSex.male),
    ],
    parentLinks: <ParentLink>[
      ParentLink(
        parentId: PersonId('s1'),
        childId: PersonId('s4'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s2'),
        childId: PersonId('s4'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s1'),
        childId: PersonId('s5'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s3'),
        childId: PersonId('s5'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s5'),
        childId: PersonId('s7'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s6'),
        childId: PersonId('s7'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s5'),
        childId: PersonId('s8'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s6'),
        childId: PersonId('s8'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
    ],
    unions: <UnionPeriod>[
      UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('s1'),
        personBId: PersonId('s2'),
        state: UnionState.current,
      ),
      UnionPeriod(
        id: UnionId('u2'),
        personAId: PersonId('s1'),
        personBId: PersonId('s3'),
        state: UnionState.current,
      ),
      UnionPeriod(
        id: UnionId('u3'),
        personAId: PersonId('s5'),
        personBId: PersonId('s6'),
        state: UnionState.current,
      ),
    ],
  );
}

/// Builds a synthetic tree from explicit people, optionally naming an owner.
FamilyTree treeFromPeople({
  required String id,
  required String name,
  required List<Person> people,
  String? ownerId,
}) {
  return FamilyTree.fromParts(
    id: FamilyTreeId(id),
    name: name,
    ownerId: ownerId == null ? null : PersonId(ownerId),
    people: people,
  );
}
