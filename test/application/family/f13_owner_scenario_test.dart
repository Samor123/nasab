import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/kinship_builders.dart';

FamilyTree _ownerBaseTree() => testTree(
  id: 'f13-owner',
  people: <Person>[
    testPerson('me', sex: PersonSex.male, name: 'أنا'),
    testPerson('mom', sex: PersonSex.female, name: 'أمي'),
    testPerson('dad', sex: PersonSex.male, name: 'أبي'),
    testPerson('pgf', sex: PersonSex.male, name: 'جدّي لأبي'),
    testPerson('pgm', sex: PersonSex.female, name: 'جدّتي لأبي'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('dad', 'me'),
    motherLink('mom', 'me'),
    fatherLink('pgf', 'dad'),
    motherLink('pgm', 'dad'),
  ],
);

List<RelationCode> _codes(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target))
        .meanings
        .map((RelationMeaning meaning) => meaning.code)
        .toList();

bool _isSisterCode(RelationCode code) =>
    code == RelationCode.fullSister ||
    code == RelationCode.paternalSister ||
    code == RelationCode.maternalSister ||
    code == RelationCode.sisterUnspecified ||
    code == RelationCode.fullBrother ||
    code == RelationCode.paternalBrother ||
    code == RelationCode.maternalBrother ||
    code == RelationCode.brotherUnspecified ||
    code == RelationCode.siblingUnspecified ||
    code == RelationCode.fullSiblingUnspecified ||
    code == RelationCode.paternalSiblingUnspecified ||
    code == RelationCode.maternalSiblingUnspecified;

void main() {
  test('F13 owner scenario: maternal then full sister of mom share a row and relations', () {
    final FamilyTree base = _ownerBaseTree();

    // 1. Add a maternal sister for mom with a new shared grandmother.
    final AddPersonSession first = AddPersonSession(
      tree: base,
      subjectId: PersonId('mom'),
    );
    first.setRelation(AddRelativeKind.maternalSister);
    first.setNewPersonName('خالة لأم');
    expect(first.plan.missingSharedParentRoles, <ParentRole>[
      ParentRole.mother,
    ]);
    first.setSharedParentNewPerson(ParentRole.mother);
    first.setSharedParentNewName(ParentRole.mother, 'الجدة');
    expect(first.plan.canSave, isTrue, reason: '${first.plan.problems}');
    final AddPersonSaved firstSaved =
        first.save(latestTree: base) as AddPersonSaved;
    final PersonId maternalSisterId = firstSaved.createdPersonId!;
    final FamilyTree afterFirst = firstSaved.tree;
    final Person grandmother = afterFirst.people.firstWhere(
      (Person person) => person.displayName == 'الجدة',
    );
    expect(grandmother.sex, PersonSex.female);
    expect(
      afterFirst
          .parentLinksOfChild(maternalSisterId)
          .where((ParentLink link) => link.establishesBiologicalLineage)
          .map((ParentLink link) => (link.parentId, link.role))
          .toSet(),
      <(PersonId, ParentRole)>{(grandmother.id, ParentRole.mother)},
    );
    expect(
      afterFirst
          .parentLinksOfChild(PersonId('mom'))
          .where((ParentLink link) => link.establishesBiologicalLineage)
          .map((ParentLink link) => link.parentId)
          .toSet(),
      contains(grandmother.id),
    );
    expect(afterFirst.unions, isEmpty);

    final TreeLayout firstLayout = TreeLayout.compute(afterFirst);
    expect(
      firstLayout.primaryOccurrenceOf(maternalSisterId)!.generation,
      firstLayout.primaryOccurrenceOf(PersonId('mom'))!.generation,
    );
    expect(
      _codes(afterFirst, 'me', maternalSisterId.value),
      contains(RelationCode.maternalAunt),
    );
    expect(
      _codes(afterFirst, maternalSisterId.value, 'me'),
      contains(RelationCode.sistersSon),
    );
    expect(
      _codes(afterFirst, 'mom', maternalSisterId.value).any(_isSisterCode),
      isTrue,
    );
    expect(
      _codes(afterFirst, maternalSisterId.value, 'mom').any(_isSisterCode),
      isTrue,
    );
    expect(firstSaved.sharedParentGuidance, isFalse);

    // 2. Add a full sister for mom: grandmother is pinned and father is new.
    final AddPersonSession second = AddPersonSession(
      tree: afterFirst,
      subjectId: PersonId('mom'),
    );
    second.setRelation(AddRelativeKind.fullSister);
    second.setNewPersonName('خالة شقيقة');
    second.setSharedParentNewPerson(ParentRole.father);
    second.setSharedParentNewName(ParentRole.father, 'الجد');
    expect(
      second.plan.pinnedSharedParentIds[ParentRole.mother],
      grandmother.id,
    );
    expect(second.plan.sharedParentSlotFor(ParentRole.mother)!.pinned, isTrue);
    expect(second.plan.canSave, isTrue, reason: '${second.plan.problems}');
    final AddPersonSaved secondSaved =
        second.save(latestTree: afterFirst) as AddPersonSaved;
    final PersonId fullSisterId = secondSaved.createdPersonId!;
    final FamilyTree afterSecond = secondSaved.tree;
    final Person grandfather = afterSecond.people.firstWhere(
      (Person person) => person.displayName == 'الجد',
    );
    expect(grandfather.sex, PersonSex.male);
    expect(afterSecond.unions, isEmpty);
    for (final PersonId childId in <PersonId>[PersonId('mom'), fullSisterId]) {
      expect(
        afterSecond
            .parentLinksOfChild(childId)
            .where((ParentLink link) => link.establishesBiologicalLineage)
            .map((ParentLink link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (grandfather.id, ParentRole.father),
          (grandmother.id, ParentRole.mother),
        },
      );
    }
    final TreeLayout secondLayout = TreeLayout.compute(afterSecond);
    expect(
      secondLayout.primaryOccurrenceOf(fullSisterId)!.generation,
      secondLayout.primaryOccurrenceOf(PersonId('mom'))!.generation,
    );
    expect(
      secondLayout.primaryOccurrenceOf(maternalSisterId)!.generation,
      secondLayout.primaryOccurrenceOf(PersonId('mom'))!.generation,
    );
    final List<RelationCode> betweenSisters = _codes(
      afterSecond,
      'mom',
      fullSisterId.value,
    );
    expect(betweenSisters, <RelationCode>[RelationCode.fullSister]);
    expect(_codes(afterSecond, fullSisterId.value, 'mom'), <RelationCode>[
      RelationCode.fullSister,
    ]);
    expect(
      _codes(afterSecond, 'me', fullSisterId.value),
      contains(RelationCode.maternalAunt),
    );
    expect(
      _codes(afterSecond, fullSisterId.value, 'me'),
      contains(RelationCode.sistersSon),
    );
    expect(
      _codes(afterSecond, 'mom', maternalSisterId.value).any(_isSisterCode),
      isTrue,
    );
    expect(
      _codes(afterSecond, maternalSisterId.value, 'mom').any(_isSisterCode),
      isTrue,
    );
    // No double label after both shared parents are structurally complete.
    expect(secondSaved.sharedParentGuidance, isFalse);
    expect(secondSaved.sharedParentUnderReview, isFalse);
  });
}
