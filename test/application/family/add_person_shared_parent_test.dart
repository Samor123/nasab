import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';

import '../../support/kinship_builders.dart';

Set<AddPersonProblemCode> _codes(AddPersonPlan plan) =>
    plan.problems.map((AddPersonProblem problem) => problem.code).toSet();

AddPersonProblem? _problem(
  AddPersonPlan plan,
  AddPersonProblemCode code, {
  AddPersonProblemField? field,
}) {
  for (final AddPersonProblem problem in plan.problems) {
    if (problem.code == code && (field == null || problem.field == field)) {
      return problem;
    }
  }
  return null;
}

AddPersonSaved _saved(AddPersonSaveResult result) {
  expect(result, isA<AddPersonSaved>(), reason: '$result');
  return result as AddPersonSaved;
}

void main() {
  group('F13 shared-parent core', () {
    test('required roles, unset blocking, unspecified bypass, existing target visibility', () {
      final FamilyTree tree = testTree(
        id: 'roles',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final AddPersonSession full = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      full.setRelation(AddRelativeKind.fullSister);
      full.setNewPersonName('خالة');
      expect(full.plan.requiredSharedParentRoles, <ParentRole>[
        ParentRole.father,
        ParentRole.mother,
      ]);
      expect(full.plan.sharedParentSlots, hasLength(2));
      expect(full.plan.missingSharedParentRoles, <ParentRole>[
        ParentRole.father,
        ParentRole.mother,
      ]);
      expect(full.plan.canSave, isFalse);
      expect(
        _problem(
          full.plan,
          AddPersonProblemCode.sharedParentRequired,
          field: AddPersonProblemField.sharedFather,
        ),
        isNotNull,
      );
      expect(
        _problem(
          full.plan,
          AddPersonProblemCode.sharedParentRequired,
          field: AddPersonProblemField.sharedMother,
        ),
        isNotNull,
      );
      expect(full.save(latestTree: tree), isA<AddPersonRejected>());
      expect(full.draft.sharedFatherChoice, AddPersonSharedParentChoice.unset);
      expect(full.isDirty, isTrue);

      final AddPersonSession paternal = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      paternal.setRelation(AddRelativeKind.paternalBrother);
      paternal.setNewPersonName('أخ');
      expect(paternal.plan.requiredSharedParentRoles, <ParentRole>[
        ParentRole.father,
      ]);
      expect(paternal.plan.missingSharedParentRoles, <ParentRole>[
        ParentRole.father,
      ]);

      final AddPersonSession maternal = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      maternal.setRelation(AddRelativeKind.maternalSister);
      maternal.setNewPersonName('أخت');
      expect(maternal.plan.requiredSharedParentRoles, <ParentRole>[
        ParentRole.mother,
      ]);

      final AddPersonSession unspecified = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      unspecified.setRelation(AddRelativeKind.siblingUnspecified);
      unspecified.setNewPersonName('نور');
      unspecified.setTargetSex(AddPersonSex.unknown);
      expect(unspecified.plan.requiredSharedParentRoles, isEmpty);
      expect(unspecified.plan.sharedParentSlots, isEmpty);
      expect(unspecified.plan.canSave, isTrue);
      final AddPersonSaved unspecifiedSaved = _saved(
        unspecified.save(latestTree: tree),
      );
      expect(unspecifiedSaved.tree.parentLinks, isEmpty);
      expect(unspecifiedSaved.tree.claims, hasLength(2));

      // Existing target: no slots or shared errors before a target is chosen.
      final AddPersonSession existing = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      existing.setRelation(AddRelativeKind.fullSister);
      existing.setTargetMode(AddTargetMode.existingPerson);
      expect(existing.plan.requiredSharedParentRoles, <ParentRole>[
        ParentRole.father,
        ParentRole.mother,
      ]);
      expect(existing.plan.sharedParentSlots, isEmpty);
      expect(existing.plan.missingSharedParentRoles, isEmpty);
      expect(
        _codes(existing.plan),
        isNot(contains(AddPersonProblemCode.sharedParentRequired)),
      );
      existing.setExistingTarget(PersonId('p2'));
      expect(existing.plan.sharedParentSlots, hasLength(2));
      expect(existing.plan.missingSharedParentRoles, <ParentRole>[
        ParentRole.father,
        ParentRole.mother,
      ]);
    });

    test('new parents trim names, take role sex K03, link both sides, and allocate ids in order', () {
      final FamilyTree tree = testTree(
        id: 'new-parents',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p4', sex: PersonSex.female, name: 'نور'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.fullSister);
      session.setNewPersonName('خالة');
      session.setSharedParentNewPerson(ParentRole.father);
      session.setSharedParentNewName(ParentRole.father, '  فاطمة  ');
      session.setSharedParentNewPerson(ParentRole.mother);
      session.setSharedParentNewName(ParentRole.mother, '  أحمد  ');
      expect(session.plan.pendingSharedParentNewNames, <ParentRole, String>{
        ParentRole.father: 'فاطمة',
        ParentRole.mother: 'أحمد',
      });
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved = _saved(session.save(latestTree: tree));
      expect(saved.createdPersonId, PersonId('p2'));
      final Person target = saved.tree.personById(PersonId('p2'))!;
      final Person father = saved.tree.personById(PersonId('p3'))!;
      final Person mother = saved.tree.personById(PersonId('p5'))!;
      expect(target.sex, PersonSex.female);
      expect(father.displayName, 'فاطمة');
      expect(father.sex, PersonSex.male);
      expect(mother.displayName, 'أحمد');
      expect(mother.sex, PersonSex.female);
      expect(saved.tree.people, hasLength(5));
      for (final String childId in <String>['p1', 'p2']) {
        expect(
          saved.tree
              .parentLinksOfChild(PersonId(childId))
              .map(
                (ParentLink link) =>
                    (link.parentId, link.role, link.type, link.status),
              )
              .toSet(),
          <(PersonId, ParentRole, ParentLinkType, ParentLinkStatus)>{
            (
              PersonId('p3'),
              ParentRole.father,
              ParentLinkType.biological,
              ParentLinkStatus.confirmed,
            ),
            (
              PersonId('p5'),
              ParentRole.mother,
              ParentLinkType.biological,
              ParentLinkStatus.confirmed,
            ),
          },
        );
      }
      expect(saved.tree.claims, isEmpty);
      expect(saved.tree.unions, isEmpty);
      expect(saved.sharedParentGuidance, isFalse);
      expect(saved.sharedParentUnderReview, isFalse);

      // Initial form reset after save clears all section fields but keeps relation.
      expect(
        session.draft.sharedFatherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(session.draft.sharedFatherNewName, isEmpty);
      expect(
        session.draft.sharedMotherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(session.draft.relation, AddRelativeKind.fullSister);
      expect(session.isDirty, isFalse);
    });

    test('existing parent choices link both sides and validate center, target, sex and duplicate roles', () {
      final FamilyTree tree = testTree(
        id: 'existing-parents',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'نورة'),
          testPerson('p3', sex: PersonSex.male, name: 'الأب'),
          testPerson('p4', sex: PersonSex.female, name: 'الأم'),
          testPerson('p5', name: 'مجهول الجنس'),
        ],
      );
      final AddPersonSession valid = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      valid.setRelation(AddRelativeKind.fullSister);
      valid.setTargetMode(AddTargetMode.existingPerson);
      valid.setExistingTarget(PersonId('p2'));
      valid.setSharedParentExisting(ParentRole.father, PersonId('p3'));
      valid.setSharedParentExisting(ParentRole.mother, PersonId('p4'));
      expect(valid.plan.canSave, isTrue, reason: '${valid.plan.problems}');
      final AddPersonSaved saved = _saved(valid.save(latestTree: tree));
      expect(saved.tree.people, hasLength(5));
      for (final String childId in <String>['p1', 'p2']) {
        expect(
          saved.tree
              .parentLinksOfChild(PersonId(childId))
              .map((ParentLink link) => (link.parentId, link.role))
              .toSet(),
          <(PersonId, ParentRole)>{
            (PersonId('p3'), ParentRole.father),
            (PersonId('p4'), ParentRole.mother),
          },
        );
      }
      expect(saved.tree.claims, isEmpty);
      expect(saved.tree.unions, isEmpty);

      AddPersonSession baseSession() {
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('p1'),
        );
        session.setRelation(AddRelativeKind.fullSister);
        session.setTargetMode(AddTargetMode.existingPerson);
        session.setExistingTarget(PersonId('p2'));
        return session;
      }

      final AddPersonSession center = baseSession();
      center.setSharedParentExisting(ParentRole.father, PersonId('p1'));
      expect(
        _problem(
          center.plan,
          AddPersonProblemCode.sharedParentIsCenter,
          field: AddPersonProblemField.sharedFather,
        ),
        isNotNull,
      );

      final AddPersonSession target = baseSession();
      target.setSharedParentExisting(ParentRole.mother, PersonId('p2'));
      expect(
        _problem(
          target.plan,
          AddPersonProblemCode.sharedParentIsTarget,
          field: AddPersonProblemField.sharedMother,
        ),
        isNotNull,
      );

      final AddPersonSession wrongSex = baseSession();
      wrongSex.setSharedParentExisting(ParentRole.father, PersonId('p4'));
      expect(
        _problem(
          wrongSex.plan,
          AddPersonProblemCode.sexRoleConflict,
          field: AddPersonProblemField.sharedFather,
        ),
        isNotNull,
      );
      wrongSex.setSharedParentExisting(ParentRole.mother, PersonId('p3'));
      expect(
        _problem(
          wrongSex.plan,
          AddPersonProblemCode.sexRoleConflict,
          field: AddPersonProblemField.sharedMother,
        ),
        isNotNull,
      );

      final AddPersonSession unknownSex = baseSession();
      unknownSex.setSharedParentExisting(ParentRole.father, PersonId('p5'));
      expect(
        _problem(
          unknownSex.plan,
          AddPersonProblemCode.unknownParentSex,
          field: AddPersonProblemField.sharedFather,
        ),
        isNotNull,
      );

      final AddPersonSession duplicate = baseSession();
      duplicate.setSharedParentExisting(ParentRole.father, PersonId('p3'));
      duplicate.setSharedParentExisting(ParentRole.mother, PersonId('p3'));
      expect(
        _codes(duplicate.plan),
        contains(AddPersonProblemCode.sharedParentDuplicate),
      );

      // Opposite recorded parent role on the chosen person rejects.
      final FamilyTree oppositeRoleTree = testTree(
        id: 'opposite-role',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'نورة'),
          testPerson('p3', sex: PersonSex.male, name: 'الأب'),
          testPerson('x', sex: PersonSex.male, name: 'طفل'),
        ],
        parentLinks: <ParentLink>[motherLink('p3', 'x')],
      );
      final AddPersonSession opposite = AddPersonSession(
        tree: oppositeRoleTree,
        subjectId: PersonId('p1'),
      );
      opposite.setRelation(AddRelativeKind.fullSister);
      opposite.setTargetMode(AddTargetMode.existingPerson);
      opposite.setExistingTarget(PersonId('p2'));
      opposite.setSharedParentExisting(ParentRole.father, PersonId('p3'));
      expect(
        _problem(
          opposite.plan,
          AddPersonProblemCode.parentRoleConflict,
          field: AddPersonProblemField.sharedFather,
        ),
        isNotNull,
      );
    });

    test('pins confirmed biological parents, links the other side, and conflicts on different parents', () {
      // Pinned from both sides and no duplicate link inserted.
      final FamilyTree pinnedTree = testTree(
        id: 'pinned',
        people: <Person>[
          testPerson('f1', sex: PersonSex.male, name: 'الأب'),
          testPerson('m1', sex: PersonSex.female, name: 'الأم'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.female, name: 'نورة'),
        ],
        parentLinks: <ParentLink>[fatherLink('f1', 'a'), motherLink('m1', 'b')],
      );
      final AddPersonSession pinned = AddPersonSession(
        tree: pinnedTree,
        subjectId: PersonId('a'),
      );
      pinned.setRelation(AddRelativeKind.fullSister);
      pinned.setTargetMode(AddTargetMode.existingPerson);
      pinned.setExistingTarget(PersonId('b'));
      expect(pinned.plan.pinnedSharedParentIds, <ParentRole, PersonId>{
        ParentRole.father: PersonId('f1'),
        ParentRole.mother: PersonId('m1'),
      });
      expect(pinned.plan.missingSharedParentRoles, isEmpty);
      expect(
        pinned.plan.sharedParentSlotFor(ParentRole.father)!.pinned,
        isTrue,
      );
      expect(
        pinned.plan.sharedParentSlotFor(ParentRole.father)!.displayName,
        'الأب',
      );
      expect(pinned.plan.canSave, isTrue, reason: '${pinned.plan.problems}');
      final AddPersonSaved pinnedSaved = _saved(
        pinned.save(latestTree: pinnedTree),
      );
      expect(pinnedSaved.tree.people, hasLength(4));
      for (final String childId in <String>['a', 'b']) {
        expect(
          pinnedSaved.tree
              .parentLinksOfChild(PersonId(childId))
              .map((ParentLink link) => (link.parentId, link.role))
              .toSet(),
          <(PersonId, ParentRole)>{
            (PersonId('f1'), ParentRole.father),
            (PersonId('m1'), ParentRole.mother),
          },
        );
      }
      expect(pinnedSaved.tree.claims, isEmpty);
      expect(pinnedSaved.tree.unions, isEmpty);

      // Same pinned parent on both sides: skip exact duplicate and only add the
      // missing mother link.
      final FamilyTree samePinned = testTree(
        id: 'same-pinned',
        people: <Person>[
          testPerson('f1', sex: PersonSex.male, name: 'الأب'),
          testPerson('m1', sex: PersonSex.female, name: 'الأم'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f1', 'a'), fatherLink('f1', 'b')],
      );
      final AddPersonSession same = AddPersonSession(
        tree: samePinned,
        subjectId: PersonId('a'),
      );
      same.setRelation(AddRelativeKind.fullBrother);
      same.setTargetMode(AddTargetMode.existingPerson);
      same.setExistingTarget(PersonId('b'));
      same.setSharedParentExisting(ParentRole.mother, PersonId('m1'));
      expect(same.plan.canSave, isTrue, reason: '${same.plan.problems}');
      final AddPersonSaved sameSaved = _saved(
        same.save(latestTree: samePinned),
      );
      expect(
        sameSaved.tree
            .parentLinksOfChild(PersonId('b'))
            .where(
              (ParentLink link) =>
                  link.parentId == PersonId('f1') &&
                  link.role == ParentRole.father,
            ),
        hasLength(1),
      );
      expect(sameSaved.tree.claims, isEmpty);

      // Different confirmed biological parents on the two sides is blocking.
      final FamilyTree conflictTree = testTree(
        id: 'pin-conflict',
        people: <Person>[
          testPerson('f1', sex: PersonSex.male, name: 'الأب الأول'),
          testPerson('f2', sex: PersonSex.male, name: 'الأب الثاني'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f1', 'a'), fatherLink('f2', 'b')],
      );
      final AddPersonSession conflict = AddPersonSession(
        tree: conflictTree,
        subjectId: PersonId('a'),
      );
      conflict.setRelation(AddRelativeKind.paternalBrother);
      conflict.setTargetMode(AddTargetMode.existingPerson);
      conflict.setExistingTarget(PersonId('b'));
      final AddPersonProblem? problem = _problem(
        conflict.plan,
        AddPersonProblemCode.conflictingBiologicalParent,
        field: AddPersonProblemField.sharedFather,
      );
      expect(problem, isNotNull);
      expect(
        problem!.personIds,
        containsAll(<PersonId>[PersonId('f1'), PersonId('f2')]),
      );
      // Cannot be bypassed by choosing unknown for the role.
      conflict.setSharedParentUnknown(ParentRole.father);
      expect(conflict.plan.canSave, isFalse);
      expect(conflict.save(latestTree: conflictTree), isA<AddPersonRejected>());
    });

    test('non-biological, provisional and under-review parent links are never pinned or converted', () {
      final FamilyTree tree = testTree(
        id: 'non-lineage',
        people: <Person>[
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('fosterFather', sex: PersonSex.male, name: 'كافل'),
          testPerson('provFather', sex: PersonSex.male, name: 'مؤقت'),
          testPerson('underFather', sex: PersonSex.male, name: 'مراجعة'),
          testPerson('target', sex: PersonSex.female, name: 'نورة'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('fosterFather', 'a', type: ParentLinkType.foster),
          fatherLink('provFather', 'a', status: ParentLinkStatus.provisional),
          fatherLink('underFather', 'a', status: ParentLinkStatus.underReview),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('a'),
      );
      session.setRelation(AddRelativeKind.paternalSister);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('target'));
      expect(session.plan.pinnedSharedParentIds, isEmpty);
      expect(session.plan.missingSharedParentRoles, <ParentRole>[
        ParentRole.father,
      ]);
      session.setSharedParentNewPerson(ParentRole.father);
      session.setSharedParentNewName(ParentRole.father, 'الأب الجديد');
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved = _saved(session.save(latestTree: tree));
      final List<ParentLink> allLinks = saved.tree.parentLinks;
      final ParentLink foster = allLinks.firstWhere(
        (ParentLink link) => link.parentId == PersonId('fosterFather'),
      );
      expect(foster.type, ParentLinkType.foster);
      expect(foster.status, ParentLinkStatus.confirmed);
      final ParentLink provisional = allLinks.firstWhere(
        (ParentLink link) => link.parentId == PersonId('provFather'),
      );
      expect(provisional.type, ParentLinkType.biological);
      expect(provisional.status, ParentLinkStatus.provisional);
      final ParentLink underReview = allLinks.firstWhere(
        (ParentLink link) => link.parentId == PersonId('underFather'),
      );
      expect(underReview.status, ParentLinkStatus.underReview);
      final Person father = saved.tree.people.firstWhere(
        (Person person) => person.displayName == 'الأب الجديد',
      );
      expect(father.sex, PersonSex.male);
      expect(
        saved.tree
            .parentLinksOfChild(PersonId('a'))
            .where(
              (ParentLink link) =>
                  link.establishesBiologicalLineage &&
                  link.role == ParentRole.father,
            )
            .map((ParentLink link) => link.parentId)
            .toList(),
        <PersonId>[father.id],
      );
      expect(saved.tree.unions, isEmpty);
      expect(saved.sharedParentGuidance, isFalse);
    });

    test('unset, blank new name, atomic rejection, ids and claims order stay deterministic', () {
      final FamilyTree tree = testTree(
        id: 'atomic',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p4', sex: PersonSex.female, name: 'نور'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.fullBrother);
      session.setNewPersonName('أخ');
      final AddPersonRejected firstReject =
          session.save(latestTree: tree) as AddPersonRejected;
      expect(
        firstReject.problems.map((AddPersonProblem p) => p.code).toSet(),
        contains(AddPersonProblemCode.sharedParentRequired),
      );
      expect(tree.people, hasLength(2));
      expect(session.draft.newPersonName, 'أخ');
      expect(session.isDirty, isTrue);

      session.setSharedParentNewPerson(ParentRole.father);
      session.setSharedParentNewName(ParentRole.father, '   ');
      session.setSharedParentUnknown(ParentRole.mother);
      expect(
        _problem(
          session.plan,
          AddPersonProblemCode.sharedParentNameRequired,
          field: AddPersonProblemField.sharedFatherNewName,
        ),
        isNotNull,
      );
      expect(session.plan.canSave, isFalse);
      expect(session.save(latestTree: tree), isA<AddPersonRejected>());
      expect(tree.people, hasLength(2));
      expect(session.draft.sharedFatherNewName, '   ');

      session.setSharedParentNewName(ParentRole.father, 'أب');
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved = _saved(session.save(latestTree: tree));
      expect(saved.createdPersonId, PersonId('p2'));
      final Person father = saved.tree.people.firstWhere(
        (Person person) => person.displayName == 'أب',
      );
      expect(father.id, PersonId('p3'));
      expect(saved.tree.claims, hasLength(2));
      expect(
        saved.tree.claims.map((RelationClaim claim) => claim.id.value).toList(),
        <String>['claim-1', 'claim-2'],
      );
      expect(
        saved.tree.claims.map((RelationClaim claim) => claim.relation).toSet(),
        <ClaimRelation>{ClaimRelation.fullBrother},
      );
      expect(
        saved.tree.claims.map((RelationClaim claim) => claim.subjectId).toSet(),
        <PersonId>{PersonId('p1'), PersonId('p2')},
      );
      expect(saved.sharedParentGuidance, isTrue);
    });

    test('reset matrix, no-op setters, cache invalidation and defensive shortcut resets', () {
      final FamilyTree tree = testTree(
        id: 'reset-matrix',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'نورة'),
          testPerson('p3', sex: PersonSex.male, name: 'الأب'),
          testPerson('w', sex: PersonSex.female, name: 'زوجة'),
          testPerson('m', sex: PersonSex.female, name: 'أم'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.fullSister);
      expect(session.plan, same(session.plan));
      expect(
        session.setSharedParentExisting(ParentRole.father, PersonId('p3')),
        isTrue,
      );
      expect(
        session.setSharedParentExisting(ParentRole.father, PersonId('p3')),
        isFalse,
      );
      expect(session.setSharedParentNewName(ParentRole.mother, 'أم'), isTrue);
      expect(session.plan.pendingSharedParentNewNames, <ParentRole, String>{
        ParentRole.mother: 'أم',
      });
      // Switching father from existing to new clears its old id and unused name.
      expect(session.setSharedParentNewPerson(ParentRole.father), isTrue);
      expect(session.draft.sharedFatherId, isNull);
      expect(session.draft.sharedFatherNewName, isEmpty);
      expect(session.draft.sharedMotherNewName, 'أم');
      expect(session.setSharedParentNewName(ParentRole.father, 'أب'), isTrue);
      final AddPersonPlan beforeUnknown = session.plan;
      expect(session.setSharedParentUnknown(ParentRole.father), isTrue);
      expect(session.draft.sharedFatherNewName, isEmpty);
      expect(session.draft.sharedMotherNewName, 'أم');
      expect(session.plan, isNot(same(beforeUnknown)));
      expect(session.setSharedParentUnknown(ParentRole.father), isFalse);
      // Changing mother from new to existing clears its name.
      expect(
        session.setSharedParentExisting(ParentRole.mother, PersonId('m')),
        isTrue,
      );
      expect(session.draft.sharedMotherNewName, isEmpty);
      expect(session.draft.sharedMotherId, PersonId('m'));

      // Relation change resets the whole section and the union flag.
      session.setLinkParentsAsCurrentSpouse(true);
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
      expect(session.setRelation(AddRelativeKind.fullBrother), isTrue);
      expect(
        session.draft.sharedFatherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(session.draft.sharedFatherId, isNull);
      expect(
        session.draft.sharedMotherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(session.draft.sharedMotherId, isNull);
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
      expect(session.setRelation(AddRelativeKind.fullBrother), isFalse);

      session.setSharedParentUnknown(ParentRole.father);
      session.setSharedParentNewPerson(ParentRole.mother);
      session.setSharedParentNewName(ParentRole.mother, 'أم');
      session.setTargetMode(AddTargetMode.existingPerson);
      expect(
        session.draft.sharedFatherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(
        session.draft.sharedMotherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(session.draft.sharedMotherNewName, isEmpty);
      session.setSharedParentUnknown(ParentRole.father);
      session.setExistingTarget(PersonId('p2'));
      expect(
        session.draft.sharedFatherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(session.setExistingTarget(PersonId('p2')), isFalse);
      session.setSharedParentUnknown(ParentRole.father);
      session.setExistingTarget(PersonId('p3'));
      expect(
        session.draft.sharedFatherChoice,
        AddPersonSharedParentChoice.unset,
      );

      // Rejection preserves the draft and section choices.
      final AddPersonSession rejected = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      rejected.setRelation(AddRelativeKind.fullSister);
      rejected.setTargetMode(AddTargetMode.existingPerson);
      rejected.setExistingTarget(PersonId('p2'));
      rejected.setSharedParentExisting(ParentRole.father, PersonId('p3'));
      rejected.setSharedParentUnknown(ParentRole.mother);
      final FamilyTree otherTree = FamilyTree.fromParts(
        id: FamilyTreeId('other'),
        name: 'other',
        people: tree.people,
      );
      expect(rejected.save(latestTree: otherTree), isA<AddPersonRejected>());
      expect(rejected.draft.sharedFatherId, PersonId('p3'));
      expect(
        rejected.draft.sharedMotherChoice,
        AddPersonSharedParentChoice.unknown,
      );
      expect(rejected.isDirty, isTrue);

      // Defensive reset in useSpouseShortcut.
      final AddPersonSession spouse = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      spouse.setRelation(AddRelativeKind.wife);
      spouse.setTargetMode(AddTargetMode.existingPerson);
      spouse.setExistingTarget(PersonId('w'));
      _saved(spouse.save(latestTree: tree));
      expect(spouse.spouseShortcutSpouseId, PersonId('w'));
      spouse.setSharedParentNewPerson(ParentRole.father);
      spouse.setSharedParentNewName(ParentRole.father, 'أب');
      expect(spouse.useSpouseShortcut(AddRelativeKind.son), isTrue);
      expect(
        spouse.draft.sharedFatherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(spouse.draft.sharedFatherNewName, isEmpty);
      expect(spouse.draft.relation, AddRelativeKind.son);

      // Defensive reset in useSameOtherParentSuggestion.
      final AddPersonSession child = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      child.setRelation(AddRelativeKind.son);
      child.setNewPersonName('فهد');
      child.setOtherParent(PersonId('m'));
      _saved(child.save(latestTree: tree));
      expect(child.sameOtherParentSuggestion?.otherParentId, PersonId('m'));
      child.setSharedParentNewPerson(ParentRole.mother);
      child.setSharedParentNewName(ParentRole.mother, 'أم');
      expect(child.useSameOtherParentSuggestion(), isTrue);
      expect(child.draft.sharedMotherChoice, AddPersonSharedParentChoice.unset);
      expect(child.draft.sharedMotherNewName, isEmpty);
    });

    test('stale latestTree rejects missing subject, target, chosen parent and row without redirect', () {
      final FamilyTree tree = testTree(
        id: 'stale-f13',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'نورة'),
          testPerson('p3', sex: PersonSex.male, name: 'الأب'),
          testPerson('row', sex: PersonSex.male, name: 'أخ'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.fullSister);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('p2'));
      session.setSharedParentExisting(ParentRole.father, PersonId('p3'));
      session.setSharedParentUnknown(ParentRole.mother);

      final FamilyTree otherId = FamilyTree.fromParts(
        id: FamilyTreeId('other-id'),
        name: 'other',
        people: tree.people,
      );
      expect(
        (session.save(
          latestTree: otherId,
        ) as AddPersonRejected).problems.single.code,
        AddPersonProblemCode.treeMismatch,
      );

      final FamilyTree missingSubject = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: tree.people
            .where((Person person) => person.id != PersonId('p1'))
            .toList(),
      );
      final List<AddPersonProblem> subjectProblems = (session.save(
        latestTree: missingSubject,
      ) as AddPersonRejected).problems;
      expect(
        subjectProblems.map((AddPersonProblem p) => p.code),
        contains(AddPersonProblemCode.subjectMissing),
      );

      final FamilyTree missingParent = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: tree.people
            .where((Person person) => person.id != PersonId('p3'))
            .toList(),
      );
      final List<AddPersonProblem> parentProblems = (session.save(
        latestTree: missingParent,
      ) as AddPersonRejected).problems;
      final AddPersonProblem missingParentProblem = parentProblems.firstWhere(
        (AddPersonProblem p) =>
            p.code == AddPersonProblemCode.targetMissing &&
            p.field == AddPersonProblemField.sharedFather,
      );
      expect(missingParentProblem.personIds, <PersonId>[PersonId('p3')]);

      final FamilyTree missingTarget = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: tree.people
            .where((Person person) => person.id != PersonId('p2'))
            .toList(),
      );
      expect(
        (session.save(latestTree: missingTarget) as AddPersonRejected).problems
            .map((AddPersonProblem p) => p.code),
        contains(AddPersonProblemCode.targetMissing),
      );

      // Row disappearance reports targetMissing with the row key.
      final AddPersonSession rowSession = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      rowSession.setRelation(AddRelativeKind.fullBrother);
      rowSession.setNewPersonName('أخ جديد');
      rowSession.setSharedParentUnknown(ParentRole.father);
      rowSession.setSharedParentUnknown(ParentRole.mother);
      final int rowKey = rowSession.addRow(
        AddPersonRelativeKind.brother,
        siblingKind: AddPersonSiblingKind.full,
      );
      rowSession.setRowExistingPerson(rowKey, PersonId('row'));
      expect(
        rowSession.plan.canSave,
        isTrue,
        reason: '${rowSession.plan.problems}',
      );
      final FamilyTree missingRow = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: tree.people
            .where((Person person) => person.id != PersonId('row'))
            .toList(),
      );
      final AddPersonProblem rowProblem =
          (rowSession.save(latestTree: missingRow) as AddPersonRejected)
              .problems
              .firstWhere((AddPersonProblem p) => p.rowKey == rowKey);
      expect(rowProblem.code, AddPersonProblemCode.targetMissing);
      expect(rowProblem.personIds, <PersonId>[PersonId('row')]);

      // latestTree gains confirmed parents: pin wins instead of stale choice.
      final AddPersonSession pinChange = AddPersonSession(
        tree: testTree(
          id: 'pin-change',
          people: <Person>[
            testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
            testPerson('p2', sex: PersonSex.male, name: 'سامر'),
          ],
        ),
        subjectId: PersonId('p1'),
      );
      pinChange.setRelation(AddRelativeKind.fullBrother);
      pinChange.setTargetMode(AddTargetMode.existingPerson);
      pinChange.setExistingTarget(PersonId('p2'));
      pinChange.setSharedParentUnknown(ParentRole.father);
      pinChange.setSharedParentUnknown(ParentRole.mother);
      expect(pinChange.plan.canSave, isTrue);
      final FamilyTree withFather = testTree(
        id: 'pin-change',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'سامر'),
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'p1')],
      );
      final AddPersonSaved pinnedLate = _saved(
        pinChange.save(latestTree: withFather),
      );
      expect(
        pinnedLate.tree.parentLinksOfChild(PersonId('p2')),
        contains(
          isA<ParentLink>()
              .having(
                (ParentLink link) => link.parentId,
                'parent',
                PersonId('f'),
              )
              .having((ParentLink link) => link.role, 'role', ParentRole.father)
              .having(
                (ParentLink link) => link.establishesBiologicalLineage,
                'lineage',
                isTrue,
              ),
        ),
      );
      expect(pinnedLate.tree.claims, hasLength(2));
    });

    test('sibling relation rejects parent rows atomically, keeps them removable, and builds sibling/child rows', () {
      final FamilyTree tree = testTree(
        id: 'rows-f13',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'أب صف'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.fullBrother);
      session.setNewPersonName('أخ');
      final int parentRowKey = session.addRow(AddPersonRelativeKind.father);
      session.setRowExistingPerson(parentRowKey, PersonId('p2'));
      expect(session.plan.requiredSharedParentRoles, <ParentRole>[
        ParentRole.father,
        ParentRole.mother,
      ]);
      expect(
        session.plan.problems.any(
          (AddPersonProblem p) =>
              p.code == AddPersonProblemCode.rowPersonConflict &&
              p.rowKey == parentRowKey,
        ),
        isTrue,
      );
      session.setSharedParentNewPerson(ParentRole.father);
      session.setSharedParentNewName(ParentRole.father, 'أب');
      session.setSharedParentUnknown(ParentRole.mother);
      expect(session.plan.canSave, isFalse);
      expect(session.save(latestTree: tree), isA<AddPersonRejected>());
      expect(tree.people, hasLength(2));

      expect(session.removeRow(parentRowKey), isTrue);
      expect(
        session.plan.problems.any((AddPersonProblem p) => p.rowKey != null),
        isFalse,
      );
      final int siblingRowKey = session.addRow(
        AddPersonRelativeKind.brother,
        siblingKind: AddPersonSiblingKind.full,
      );
      session.setRowName(siblingRowKey, 'أخ ثاني');
      final int childRowKey = session.addRow(AddPersonRelativeKind.daughter);
      session.setRowName(childRowKey, 'ابنة');
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved = _saved(session.save(latestTree: tree));
      // Deterministic order: target, new shared father, sibling row, child row.
      expect(
        saved.tree.people.map((Person person) => person.id).toList(),
        <PersonId>[
          PersonId('p1'),
          PersonId('p2'),
          PersonId('p3'),
          PersonId('p4'),
          PersonId('p5'),
          PersonId('p6'),
        ],
      );
      final Person target = saved.tree.people[2];
      final Person father = saved.tree.people[3];
      final Person sibling = saved.tree.people[4];
      final Person child = saved.tree.people[5];
      expect(target.displayName, 'أخ');
      expect(father.displayName, 'أب');
      expect(father.sex, PersonSex.male);
      expect(sibling.displayName, 'أخ ثاني');
      expect(child.displayName, 'ابنة');
      expect(child.sex, PersonSex.female);
      // Father linked to center, target and sibling row; target linked to child.
      for (final PersonId childId in <PersonId>[
        PersonId('p1'),
        target.id,
        sibling.id,
      ]) {
        expect(
          saved.tree
              .parentLinksOfChild(childId)
              .where(
                (ParentLink link) =>
                    link.establishesBiologicalLineage &&
                    link.parentId == father.id,
              ),
          hasLength(1),
        );
      }
      expect(
        saved.tree
            .parentLinksOfChild(child.id)
            .where(
              (ParentLink link) =>
                  link.establishesBiologicalLineage &&
                  link.parentId == target.id,
            ),
        hasLength(1),
      );
      // Center-target pair and target-sibling pair each get both directions.
      expect(saved.tree.claims, hasLength(4));
      for (final (PersonId a, PersonId b) in <(PersonId, PersonId)>[
        (PersonId('p1'), target.id),
        (target.id, sibling.id),
      ]) {
        expect(saved.tree.claimsBetween(a, b), hasLength(1));
        expect(saved.tree.claimsBetween(b, a), hasLength(1));
      }
      expect(saved.tree.unions, isEmpty);
    });

    test('ancestry cycle from a chosen shared parent is rejected with role field context', () {
      final FamilyTree tree = testTree(
        id: 'shared-cycle',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'سامر'),
          testPerson('p3', sex: PersonSex.male, name: 'الحفيد'),
        ],
        parentLinks: <ParentLink>[fatherLink('p2', 'p3')],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.paternalBrother);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('p2'));
      session.setSharedParentExisting(ParentRole.father, PersonId('p3'));
      final AddPersonProblem? cycle = _problem(
        session.plan,
        AddPersonProblemCode.ancestryCycle,
        field: AddPersonProblemField.sharedFather,
      );
      expect(cycle, isNotNull);
      expect(
        cycle!.personIds,
        containsAll(<PersonId>[PersonId('p2'), PersonId('p3')]),
      );
      expect(session.plan.canSave, isFalse);
      expect(session.save(latestTree: tree), isA<AddPersonRejected>());
      expect(tree.parentLinks, hasLength(1));
    });

    test('existing target allocates new shared parents before claims and never uses target pN', () {
      final FamilyTree tree = testTree(
        id: 'existing-new-ids',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p3', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.fullSister);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('p3'));
      session.setSharedParentNewPerson(ParentRole.father);
      session.setSharedParentNewName(ParentRole.father, 'الأب');
      session.setSharedParentUnknown(ParentRole.mother);
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved = _saved(session.save(latestTree: tree));
      expect(saved.createdPersonId, isNull);
      expect(saved.linkedPersonId, PersonId('p3'));
      final Person father = saved.tree.people.firstWhere(
        (Person person) => person.displayName == 'الأب',
      );
      // First free id after p1 and p3 is p2; no pN is allocated for the target.
      expect(father.id, PersonId('p2'));
      expect(saved.tree.people, hasLength(3));
      expect(
        saved.tree.claims.map((RelationClaim claim) => claim.id.value).toList(),
        <String>['claim-1', 'claim-2'],
      );
      expect(
        saved.tree.claims.map((RelationClaim claim) => claim.relation).toSet(),
        <ClaimRelation>{ClaimRelation.fullSister, ClaimRelation.fullBrother},
      );
      expect(saved.tree.parentLinks, hasLength(2));
    });

    test('pinned unknown-sex parent copies as-is while a recorded sex mismatch is rejected', () {
      final FamilyTree original = testTree(
        id: 'pinned-unknown-sex',
        people: <Person>[
          testPerson('f', sex: null, name: 'والد مسجل'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'a')],
      );
      final AddPersonSession session = AddPersonSession(
        tree: original,
        subjectId: PersonId('a'),
      );
      session.setRelation(AddRelativeKind.paternalBrother);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('b'));
      expect(
        session.plan.pinnedSharedParentIds[ParentRole.father],
        PersonId('f'),
      );
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved = _saved(session.save(latestTree: original));
      expect(saved.tree.personById(PersonId('f'))!.sex, isNull);
      expect(
        saved.tree
            .parentLinksOfChild(PersonId('b'))
            .where(
              (ParentLink link) =>
                  link.parentId == PersonId('f') &&
                  link.role == ParentRole.father &&
                  link.establishesBiologicalLineage,
            ),
        hasLength(1),
      );
      expect(saved.tree.claims, hasLength(2));
      expect(
        saved.tree.claims.map((RelationClaim claim) => claim.relation).toSet(),
        <ClaimRelation>{ClaimRelation.paternalBrother},
      );
      expect(
        saved.tree.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.declared,
        ),
        isTrue,
      );

      // T03 parent-role sex conflict: copying a recorded female father into a
      // new woman's father link is now rejected atomically (no fake correction).
      final FamilyTree mismatched = testTree(
        id: 'pinned-mismatched-sex',
        people: <Person>[
          testPerson('f', sex: PersonSex.female, name: 'والد مسجل'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'a')],
      );
      final AddPersonSession rejectedSession = AddPersonSession(
        tree: mismatched,
        subjectId: PersonId('a'),
      );
      rejectedSession.setRelation(AddRelativeKind.paternalBrother);
      rejectedSession.setTargetMode(AddTargetMode.existingPerson);
      rejectedSession.setExistingTarget(PersonId('b'));
      expect(rejectedSession.plan.canSave, isFalse);
      expect(
        _codes(rejectedSession.plan),
        contains(AddPersonProblemCode.sexRoleConflict),
      );
      expect(
        rejectedSession.save(latestTree: mismatched),
        isA<AddPersonRejected>(),
      );
    });

    test(
      '2000-person synthetic tree plans deterministically with cached results',
      () {
        final List<Person> people = <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'المركز'),
          for (int index = 2; index <= 2000; index++)
            testPerson(
              'p$index',
              sex: index.isEven ? PersonSex.female : PersonSex.male,
              name: 'شخص $index',
            ),
        ];
        final FamilyTree tree = testTree(id: 'large-f13', people: people);
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('p1'),
        );
        session.setRelation(AddRelativeKind.fullSister);
        session.setNewPersonName('خالة');
        session.setSharedParentNewPerson(ParentRole.father);
        session.setSharedParentNewName(ParentRole.father, 'أب');
        session.setSharedParentNewPerson(ParentRole.mother);
        session.setSharedParentNewName(ParentRole.mother, 'أم');
        final Stopwatch stopwatch = Stopwatch()..start();
        final AddPersonPlan plan = session.plan;
        stopwatch.stop();
        expect(plan.canSave, isTrue, reason: '${plan.problems}');
        expect(plan.sharedParentSlots, hasLength(2));
        expect(stopwatch.elapsedMilliseconds, lessThan(2000));
        expect(session.plan, same(plan));
        session.setSharedParentNewName(ParentRole.father, 'أب ثانٍ');
        expect(session.plan, isNot(same(plan)));
        final AddPersonSaved saved = _saved(session.save(latestTree: tree));
        expect(saved.createdPersonId, PersonId('p2001'));
        expect(
          saved.tree.people
              .firstWhere((Person p) => p.displayName == 'أب ثانٍ')
              .id,
          PersonId('p2002'),
        );
        expect(
          saved.tree.people.firstWhere((Person p) => p.displayName == 'أم').id,
          PersonId('p2003'),
        );
        expect(saved.tree.parentLinks, hasLength(4));
        expect(saved.tree.claims, isEmpty);

        // A second independent session with the same inputs is deterministic.
        final AddPersonSession second = AddPersonSession(
          tree: tree,
          subjectId: PersonId('p1'),
        );
        second.setRelation(AddRelativeKind.fullSister);
        second.setNewPersonName('خالة');
        second.setSharedParentNewPerson(ParentRole.father);
        second.setSharedParentNewName(ParentRole.father, 'أب ثانٍ');
        second.setSharedParentNewPerson(ParentRole.mother);
        second.setSharedParentNewName(ParentRole.mother, 'أم');
        final AddPersonSaved savedAgain = _saved(second.save(latestTree: tree));
        expect(savedAgain.createdPersonId, saved.createdPersonId);
        expect(savedAgain.tree.people.length, saved.tree.people.length);
        expect(savedAgain.tree.parentLinks, saved.tree.parentLinks);
      },
    );
  });
}
