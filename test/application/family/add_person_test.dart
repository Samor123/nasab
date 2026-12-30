import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';

import '../../support/kinship_builders.dart';

Set<AddPersonProblemCode> _codes(AddPersonPlan plan) =>
    plan.problems.map((AddPersonProblem problem) => problem.code).toSet();

FamilyTree _emptyTree() =>
    FamilyTree.create(id: FamilyTreeId('empty'), name: 'عائلة الاختبار');

int _addRow(
  AddPersonSession session,
  AddPersonRelativeKind kind, {
  AddPersonSiblingKind siblingKind = AddPersonSiblingKind.unspecified,
}) => session.addRow(kind, siblingKind: siblingKind);

void main() {
  group('F8 add-person core', () {
    test('first person requires explicit sex, keeps name, and stores unknown as null', () {
      final FamilyTree empty = _emptyTree();
      final AddPersonSession session = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      session.setNewPersonName('  فاطمة  ');
      expect(session.plan.trimmedNewName, 'فاطمة');
      expect(session.plan.canSave, isFalse);
      expect(_codes(session.plan), contains(AddPersonProblemCode.sexRequired));

      // K03: a female name never changes an explicit male choice.
      session.setTargetSex(AddPersonSex.male);
      expect(session.plan.effectiveSex, AddPersonSex.male);
      session.setNewPersonName('أحمد');
      expect(session.plan.effectiveSex, AddPersonSex.male);
      session.setNewPersonName('فاطمة');
      expect(session.plan.effectiveSex, AddPersonSex.male);

      // Explicit "not specified" is valid and stores sex == null.
      session.setTargetSex(AddPersonSex.unknown);
      expect(session.plan.canSave, isTrue);
      final AddPersonSaved saved =
          session.save(latestTree: empty) as AddPersonSaved;
      expect(saved.firstPerson, isTrue);
      expect(saved.createdPersonId, PersonId('p1'));
      expect(saved.centerId, PersonId('p1'));
      expect(saved.tree.people.single.displayName, 'فاطمة');
      expect(saved.tree.people.single.sex, isNull);
      expect(empty.people, isEmpty);

      final AddPersonSession blank = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      blank.setNewPersonName('   ');
      blank.setTargetSex(AddPersonSex.unknown);
      expect(blank.plan.canSave, isFalse);
      expect(_codes(blank.plan), contains(AddPersonProblemCode.blankName));
    });

    test('first person alone creates p1 and refuses a non-empty tree', () {
      final FamilyTree empty = _emptyTree();
      final AddPersonSession session = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      session.setNewPersonName('سالم');
      session.setTargetSex(AddPersonSex.male);
      final AddPersonSaved saved =
          session.save(latestTree: empty) as AddPersonSaved;
      expect(saved.tree.people.single.id, PersonId('p1'));
      expect(saved.tree.people.single.sex, PersonSex.male);
      expect(saved.tree.parentLinks, isEmpty);
      expect(saved.tree.unions, isEmpty);
      expect(saved.tree.claims, isEmpty);
      expect(saved.tree.ownerId, isNull);

      final FamilyTree nonEmpty = saved.tree;
      final AddPersonSession invalid = AddPersonSession(
        tree: nonEmpty,
        subjectId: null,
      );
      invalid.setNewPersonName('آخر');
      invalid.setTargetSex(AddPersonSex.male);
      expect(invalid.plan.canSave, isFalse);
      expect(
        _codes(invalid.plan),
        contains(AddPersonProblemCode.firstPersonTreeNotEmpty),
      );
      expect(invalid.save(latestTree: nonEmpty), isA<AddPersonRejected>());
    });

    test('first person batch links father, mother, sibling and children atomically', () {
      final FamilyTree empty = _emptyTree();
      final AddPersonSession session = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      session.setNewPersonName('أحمد');
      session.setTargetSex(AddPersonSex.male);
      final int fatherKey = _addRow(session, AddPersonRelativeKind.father);
      final int motherKey = _addRow(session, AddPersonRelativeKind.mother);
      final int brotherKey = _addRow(
        session,
        AddPersonRelativeKind.brother,
        siblingKind: AddPersonSiblingKind.full,
      );
      final int sonKey = _addRow(session, AddPersonRelativeKind.son);
      final int daughterKey = _addRow(session, AddPersonRelativeKind.daughter);
      session.setRowName(fatherKey, 'محمد');
      session.setRowName(motherKey, 'نورة');
      session.setRowName(brotherKey, 'خالد');
      session.setRowName(sonKey, 'فهد');
      session.setRowName(daughterKey, 'هدى');

      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved =
          session.save(latestTree: empty) as AddPersonSaved;
      final FamilyTree tree = saved.tree;
      expect(saved.createdPersonId, PersonId('p1'));
      expect(tree.people.map((Person person) => person.id).toSet(), <PersonId>{
        PersonId('p1'),
        PersonId('p2'),
        PersonId('p3'),
        PersonId('p4'),
        PersonId('p5'),
        PersonId('p6'),
      });
      expect(tree.personById(PersonId('p1'))!.displayName, 'أحمد');
      expect(tree.personById(PersonId('p2'))!.sex, PersonSex.male);
      expect(tree.personById(PersonId('p3'))!.sex, PersonSex.female);
      expect(
        tree
            .parentLinksOfChild(PersonId('p1'))
            .map((l) => (l.parentId, l.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('p2'), ParentRole.father),
          (PersonId('p3'), ParentRole.mother),
        },
      );
      expect(
        tree.parentLinksOfChild(PersonId('p4')).map((l) => l.parentId).toSet(),
        <PersonId>{PersonId('p2'), PersonId('p3')},
      );
      expect(
        tree.parentLinksOfChild(PersonId('p5')).single.parentId,
        PersonId('p1'),
      );
      expect(
        tree.parentLinksOfChild(PersonId('p5')).single.role,
        ParentRole.father,
      );
      expect(
        tree.parentLinksOfChild(PersonId('p6')).single.role,
        ParentRole.father,
      );
      expect(tree.claims, isEmpty);
      expect(tree.unions, isEmpty);

      // K01: parents are only parents; no inferred spouse relation.
      final KinshipResolution parents = KinshipEngine(tree)
          .resolve(centerId: PersonId('p2'), targetId: PersonId('p3'));
      expect(
        parents.meanings.where((meaning) => meaning.code == RelationCode.wife),
        isEmpty,
      );
      expect(
        parents.meanings.where(
          (meaning) => meaning.code == RelationCode.husband,
        ),
        isEmpty,
      );
    });

    test('explicit parents current union is deliberate, resets on removal, and never applies to one parent', () {
      final FamilyTree empty = _emptyTree();
      final AddPersonSession session = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      session.setNewPersonName('أحمد');
      session.setTargetSex(AddPersonSex.male);
      final int fatherKey = _addRow(session, AddPersonRelativeKind.father);
      final int motherKey = _addRow(session, AddPersonRelativeKind.mother);
      session.setRowName(fatherKey, 'محمد');
      session.setRowName(motherKey, 'نورة');
      expect(session.plan.canLinkParentsAsSpouse, isTrue);
      expect(session.plan.willCreateParentsUnion, isFalse);
      session.setLinkParentsAsCurrentSpouse(true);
      expect(session.plan.willCreateParentsUnion, isTrue);
      final AddPersonSaved saved =
          session.save(latestTree: empty) as AddPersonSaved;
      expect(saved.tree.unions, hasLength(1));
      final UnionPeriod union = saved.tree.unions.single;
      expect(union.id, UnionId('u1'));
      expect(union.state, UnionState.current);
      expect(union.start, isNull);
      expect(union.end, isNull);
      expect(
        <PersonId>{union.personAId, union.personBId},
        <PersonId>{PersonId('p2'), PersonId('p3')},
      );

      final AddPersonSession reset = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      reset.setNewPersonName('أحمد');
      reset.setTargetSex(AddPersonSex.male);
      final int fatherKey2 = _addRow(reset, AddPersonRelativeKind.father);
      final int motherKey2 = _addRow(reset, AddPersonRelativeKind.mother);
      reset.setRowName(fatherKey2, 'محمد');
      reset.setRowName(motherKey2, 'نورة');
      reset.setLinkParentsAsCurrentSpouse(true);
      reset.removeRow(fatherKey2);
      expect(reset.draft.linkParentsAsCurrentSpouse, isFalse);
      expect(reset.plan.canLinkParentsAsSpouse, isFalse);
      expect(reset.plan.willCreateParentsUnion, isFalse);
      final AddPersonSaved resetSaved =
          reset.save(latestTree: empty) as AddPersonSaved;
      expect(resetSaved.tree.unions, isEmpty);

      final AddPersonSession singleParent = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      singleParent.setNewPersonName('أحمد');
      singleParent.setTargetSex(AddPersonSex.male);
      final int onlyFather = _addRow(
        singleParent,
        AddPersonRelativeKind.father,
      );
      singleParent.setRowName(onlyFather, 'محمد');
      singleParent.setLinkParentsAsCurrentSpouse(true);
      expect(singleParent.draft.linkParentsAsCurrentSpouse, isFalse);
      final AddPersonSaved singleSaved =
          singleParent.save(latestTree: empty) as AddPersonSaved;
      expect(singleSaved.tree.unions, isEmpty);
    });

    test('sibling truth table: full with both parents, full with one parent, paternal, maternal, unspecified', () {
      AddPersonSaved build({
        required AddPersonSiblingKind kind,
        required bool includeFather,
        required bool includeMother,
        AddPersonRelativeKind siblingKind = AddPersonRelativeKind.brother,
      }) {
        final FamilyTree empty = _emptyTree();
        final AddPersonSession session = AddPersonSession(
          tree: empty,
          subjectId: null,
        );
        session.setNewPersonName('أحمد');
        session.setTargetSex(AddPersonSex.male);
        int? fatherKey;
        int? motherKey;
        if (includeFather) {
          fatherKey = _addRow(session, AddPersonRelativeKind.father);
          session.setRowName(fatherKey, 'الأب');
        }
        if (includeMother) {
          motherKey = _addRow(session, AddPersonRelativeKind.mother);
          session.setRowName(motherKey, 'الأم');
        }
        final int siblingKey = _addRow(session, siblingKind, siblingKind: kind);
        session.setRowName(
          siblingKey,
          siblingKind == AddPersonRelativeKind.brother ? 'سامر' : 'سارة',
        );
        expect(
          session.plan.canSave,
          isTrue,
          reason: '${session.plan.problems}',
        );
        return session.save(latestTree: empty) as AddPersonSaved;
      }

      // The sibling person is allocated last after father/mother rows.
      PersonId siblingIdOf(AddPersonSaved saved) => saved.tree.people.last.id;

      // Full with both parents: two parent links, no claim.
      final AddPersonSaved fullBoth = build(
        kind: AddPersonSiblingKind.full,
        includeFather: true,
        includeMother: true,
      );
      final PersonId fullBothSibling = siblingIdOf(fullBoth);
      expect(
        fullBoth.tree
            .parentLinksOfChild(fullBothSibling)
            .map((l) => l.role)
            .toSet(),
        <ParentRole>{ParentRole.father, ParentRole.mother},
      );
      expect(fullBoth.tree.claims, isEmpty);

      // Full with only father: father link only plus explicit full claim.
      final AddPersonSaved fullOne = build(
        kind: AddPersonSiblingKind.full,
        includeFather: true,
        includeMother: false,
      );
      final PersonId fullOneSibling = siblingIdOf(fullOne);
      expect(fullOne.tree.parentLinksOfChild(fullOneSibling), hasLength(1));
      expect(
        fullOne.tree.parentLinksOfChild(fullOneSibling).single.role,
        ParentRole.father,
      );
      expect(fullOne.tree.claims, hasLength(2));
      expect(
        fullOne.tree.claims
            .map((RelationClaim claim) => claim.relation)
            .toSet(),
        <ClaimRelation>{ClaimRelation.fullBrother},
      );
      expect(
        fullOne.tree.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.declared,
        ),
        isTrue,
      );

      // Paternal with father and a known different mother on the new person:
      // only the shared father is copied, the new person's mother stays
      // unknown, so the type is not proven yet and both claims are recorded.
      final AddPersonSaved paternalWithFather = build(
        kind: AddPersonSiblingKind.paternal,
        includeFather: true,
        includeMother: true,
      );
      expect(
        paternalWithFather.tree
            .parentLinksOfChild(siblingIdOf(paternalWithFather))
            .map((l) => l.role),
        <ParentRole>[ParentRole.father],
      );
      expect(paternalWithFather.tree.claims, hasLength(2));
      expect(
        paternalWithFather.tree.claims
            .map((RelationClaim claim) => claim.relation)
            .toSet(),
        <ClaimRelation>{ClaimRelation.paternalBrother},
      );
      expect(
        paternalWithFather.tree.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.declared,
        ),
        isTrue,
      );

      // Paternal without father: claim only, mother never copied.
      final AddPersonSaved paternalNoFather = build(
        kind: AddPersonSiblingKind.paternal,
        includeFather: false,
        includeMother: true,
      );
      expect(
        paternalNoFather.tree.parentLinksOfChild(siblingIdOf(paternalNoFather)),
        isEmpty,
      );
      expect(paternalNoFather.tree.claims, hasLength(2));
      expect(
        paternalNoFather.tree.claims
            .map((RelationClaim claim) => claim.relation)
            .toSet(),
        <ClaimRelation>{ClaimRelation.paternalBrother},
      );

      // Maternal with mother and a known different father on the new person:
      // only the shared mother is copied, the new person's father stays
      // unknown, so the type is not proven yet and both claims are recorded.
      final AddPersonSaved maternalWithMother = build(
        kind: AddPersonSiblingKind.maternal,
        includeFather: true,
        includeMother: true,
        siblingKind: AddPersonRelativeKind.sister,
      );
      expect(
        maternalWithMother.tree
            .parentLinksOfChild(siblingIdOf(maternalWithMother))
            .map((l) => l.role),
        <ParentRole>[ParentRole.mother],
      );
      expect(maternalWithMother.tree.claims, hasLength(2));
      expect(
        maternalWithMother.tree.claims
            .map((RelationClaim claim) => claim.relation)
            .toSet(),
        <ClaimRelation>{
          ClaimRelation.maternalSister,
          ClaimRelation.maternalBrother,
        },
      );
      expect(
        maternalWithMother.tree.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.declared,
        ),
        isTrue,
      );

      // Maternal without mother: claim only, father never copied.
      final AddPersonSaved maternalNoMother = build(
        kind: AddPersonSiblingKind.maternal,
        includeFather: true,
        includeMother: false,
        siblingKind: AddPersonRelativeKind.sister,
      );
      expect(
        maternalNoMother.tree.parentLinksOfChild(siblingIdOf(maternalNoMother)),
        isEmpty,
      );
      expect(maternalNoMother.tree.claims, hasLength(2));
      expect(
        maternalNoMother.tree.claims
            .map((RelationClaim claim) => claim.relation)
            .toSet(),
        <ClaimRelation>{
          ClaimRelation.maternalSister,
          ClaimRelation.maternalBrother,
        },
      );

      // Unspecified: explicit claim only, no shared parent copied.
      final AddPersonSaved unspecified = build(
        kind: AddPersonSiblingKind.unspecified,
        includeFather: true,
        includeMother: true,
      );
      expect(
        unspecified.tree.parentLinksOfChild(siblingIdOf(unspecified)),
        isEmpty,
      );
      expect(unspecified.tree.claims, hasLength(2));
      expect(
        unspecified.tree.claims
            .map((RelationClaim claim) => claim.relation)
            .toSet(),
        <ClaimRelation>{ClaimRelation.brotherUnspecified},
      );
      expect(
        unspecified.tree.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.declared,
        ),
        isTrue,
      );
    });

    test('duplicate and contradicting companion claims are rejected or kept under review', () {
      final FamilyTree tree = testTree(
        id: 'claims',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'سامر'),
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'p1'), fatherLink('f', 'p2')],
      );
      // maternalBrother contradicts sharing a confirmed father.
      final AddPersonSession contradict = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      contradict.setRelation(AddRelativeKind.maternalBrother);
      contradict.setTargetMode(AddTargetMode.existingPerson);
      contradict.setExistingTarget(PersonId('p2'));
      contradict.setSharedParentUnknown(ParentRole.mother);
      expect(
        contradict.plan.problems.where(
          (p) => p.code == AddPersonProblemCode.duplicateClaim,
        ),
        isEmpty,
      );
      final AddPersonSaved saved =
          contradict.save(latestTree: tree) as AddPersonSaved;
      expect(saved.tree.claims, hasLength(2));
      expect(
        saved.tree.claims.every(
          (RelationClaim claim) =>
              claim.relation == ClaimRelation.maternalBrother &&
              claim.status == ClaimStatus.underReview,
        ),
        isTrue,
      );

      // Re-adding the same sibling relation to an existing target repairs an
      // old unilateral claim by keeping the matching direction and adding the
      // missing reverse claim without consuming a new id for the match.
      final FamilyTree withClaim = testTree(
        id: 'claim-duplicate',
        people: tree.people,
        parentLinks: tree.parentLinks,
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'p1',
            relativeId: 'p2',
            relation: ClaimRelation.maternalBrother,
          ),
        ],
      );
      final AddPersonSession duplicate = AddPersonSession(
        tree: withClaim,
        subjectId: PersonId('p1'),
      );
      duplicate.setRelation(AddRelativeKind.maternalBrother);
      duplicate.setTargetMode(AddTargetMode.existingPerson);
      duplicate.setExistingTarget(PersonId('p2'));
      duplicate.setSharedParentUnknown(ParentRole.mother);
      expect(
        duplicate.plan.canSave,
        isTrue,
        reason: '${duplicate.plan.problems}',
      );
      final AddPersonSaved repaired =
          duplicate.save(latestTree: withClaim) as AddPersonSaved;
      expect(repaired.tree.claims, hasLength(2));
      expect(
        repaired.tree.claims
            .map((RelationClaim claim) => claim.id.value)
            .toSet(),
        <String>{'claim-1', 'claim-2'},
      );
      expect(
        repaired.tree.claims.every(
          (RelationClaim c) => c.relation == ClaimRelation.maternalBrother,
        ),
        isTrue,
      );

      // A conflicting sibling claim between the same pair is rejected atomically.
      final FamilyTree conflicting = testTree(
        id: 'claim-conflict',
        people: tree.people,
        parentLinks: tree.parentLinks,
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'p1',
            relativeId: 'p2',
            relation: ClaimRelation.siblingUnspecified,
          ),
        ],
      );
      final AddPersonSession conflictingSession = AddPersonSession(
        tree: conflicting,
        subjectId: PersonId('p1'),
      );
      conflictingSession.setRelation(AddRelativeKind.maternalBrother);
      conflictingSession.setTargetMode(AddTargetMode.existingPerson);
      conflictingSession.setExistingTarget(PersonId('p2'));
      conflictingSession.setSharedParentUnknown(ParentRole.mother);
      expect(
        _codes(conflictingSession.plan),
        contains(AddPersonProblemCode.conflictingSiblingClaim),
      );
      expect(
        conflictingSession.save(latestTree: conflicting),
        isA<AddPersonRejected>(),
      );
    });

    test('R02: unknown sex can never fill a parent role and nothing is saved partially', () {
      final FamilyTree empty = _emptyTree();
      final AddPersonSession unknownNew = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      unknownNew.setNewPersonName('نور');
      unknownNew.setTargetSex(AddPersonSex.unknown);
      final int sonKey = _addRow(unknownNew, AddPersonRelativeKind.son);
      unknownNew.setRowName(sonKey, 'فهد');
      expect(unknownNew.plan.canSave, isFalse);
      expect(
        _codes(unknownNew.plan),
        contains(AddPersonProblemCode.unknownParentSex),
      );
      expect(
        unknownNew.plan.problems.any(
          (problem) =>
              problem.code == AddPersonProblemCode.unknownParentSex &&
              problem.rowKey == sonKey,
        ),
        isTrue,
      );
      expect(unknownNew.save(latestTree: empty), isA<AddPersonRejected>());

      final FamilyTree withUnknownCenter = testTree(
        id: 'unknown-center',
        people: <Person>[
          testPerson('p1', name: 'نور'),
          testPerson('p2', sex: PersonSex.female, name: 'سارة'),
        ],
      );
      final AddPersonSession unknownCenter = AddPersonSession(
        tree: withUnknownCenter,
        subjectId: PersonId('p1'),
      );
      unknownCenter.setRelation(AddRelativeKind.daughter);
      unknownCenter.setNewPersonName('هدى');
      expect(unknownCenter.plan.canSave, isFalse);
      expect(
        _codes(unknownCenter.plan),
        contains(AddPersonProblemCode.unknownParentSex),
      );
      expect(
        unknownCenter.save(latestTree: withUnknownCenter),
        isA<AddPersonRejected>(),
      );
      expect(withUnknownCenter.people, hasLength(2));

      final AddPersonSession unknownExistingParent = AddPersonSession(
        tree: testTree(
          id: 'unknown-existing-parent',
          people: <Person>[
            testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
            testPerson('p2', name: 'نور'),
          ],
        ),
        subjectId: PersonId('p1'),
      );
      unknownExistingParent.setRelation(AddRelativeKind.father);
      unknownExistingParent.setTargetMode(AddTargetMode.existingPerson);
      unknownExistingParent.setExistingTarget(PersonId('p2'));
      expect(
        _codes(unknownExistingParent.plan),
        contains(AddPersonProblemCode.unknownParentSex),
      );
    });

    test('child rows link one parent by recorded sex with no other parent or union', () {
      final FamilyTree empty = _emptyTree();
      final AddPersonSession female = AddPersonSession(
        tree: empty,
        subjectId: null,
      );
      female.setNewPersonName('نورة');
      female.setTargetSex(AddPersonSex.female);
      final int daughterKey = _addRow(female, AddPersonRelativeKind.daughter);
      female.setRowName(daughterKey, 'هدى');
      final AddPersonSaved saved =
          female.save(latestTree: empty) as AddPersonSaved;
      final ParentLink link = saved.tree.parentLinks.single;
      expect(link.parentId, PersonId('p1'));
      expect(link.childId, PersonId('p2'));
      expect(link.role, ParentRole.mother);
      expect(link.establishesBiologicalLineage, isTrue);
      expect(saved.tree.unions, isEmpty);
      expect(saved.tree.parentLinksOfChild(PersonId('p2')), hasLength(1));
    });

    test('existing target keeps profile untouched, allows null sex for non-parent roles, and rejects contrary sex', () {
      final FamilyTree tree = testTree(
        id: 'existing',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', name: 'نور'),
          testPerson('p3', sex: PersonSex.female, name: 'سارة'),
        ],
      );
      final AddPersonSession sibling = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      sibling.setRelation(AddRelativeKind.siblingUnspecified);
      sibling.setTargetMode(AddTargetMode.existingPerson);
      sibling.setExistingTarget(PersonId('p2'));
      expect(sibling.plan.canSave, isTrue, reason: '${sibling.plan.problems}');
      final AddPersonSaved saved =
          sibling.save(latestTree: tree) as AddPersonSaved;
      expect(saved.createdPersonId, isNull);
      expect(saved.tree.personById(PersonId('p2'))!.displayName, 'نور');
      expect(saved.tree.personById(PersonId('p2'))!.sex, isNull);
      expect(saved.tree.claims, hasLength(2));
      final List<RelationClaim> pairClaims = saved.tree.claims.toList();
      expect(
        pairClaims
            .where(
              (RelationClaim claim) =>
                  claim.subjectId == PersonId('p1') &&
                  claim.relativeId == PersonId('p2'),
            )
            .single
            .relation,
        ClaimRelation.siblingUnspecified,
      );
      expect(
        pairClaims
            .where(
              (RelationClaim claim) =>
                  claim.subjectId == PersonId('p2') &&
                  claim.relativeId == PersonId('p1'),
            )
            .single
            .relation,
        ClaimRelation.brotherUnspecified,
      );

      final AddPersonSession conflict = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      conflict.setRelation(AddRelativeKind.brotherUnspecified);
      conflict.setTargetMode(AddTargetMode.existingPerson);
      conflict.setExistingTarget(PersonId('p3'));
      expect(
        _codes(conflict.plan),
        contains(AddPersonProblemCode.sexRoleConflict),
      );

      final AddPersonSession fatherExisting = AddPersonSession(
        tree: testTree(
          id: 'existing-father',
          people: <Person>[
            testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
            testPerson('p2', sex: PersonSex.male, name: 'محمد'),
          ],
        ),
        subjectId: PersonId('p1'),
      );
      fatherExisting.setRelation(AddRelativeKind.father);
      fatherExisting.setTargetMode(AddTargetMode.existingPerson);
      fatherExisting.setExistingTarget(PersonId('p2'));
      final AddPersonSaved linked = fatherExisting.save(
        latestTree: fatherExisting.tree,
      ) as AddPersonSaved;
      expect(linked.tree.parentLinks.single.parentId, PersonId('p2'));
      expect(linked.tree.parentLinks.single.role, ParentRole.father);
    });

    test('missing subject, missing target, and changed tree reject without redirect', () {
      final FamilyTree tree = testTree(
        id: 'stale',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'محمد'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setNewPersonName('فهد');
      final AddPersonRejected nullTree =
          session.save(latestTree: null) as AddPersonRejected;
      expect(nullTree.problems.single.code, AddPersonProblemCode.treeMismatch);

      final FamilyTree otherTree = FamilyTree.fromParts(
        id: FamilyTreeId('other'),
        name: 'other',
        people: tree.people,
      );
      expect(
        (session.save(
          latestTree: otherTree,
        ) as AddPersonRejected).problems.single.code,
        AddPersonProblemCode.treeMismatch,
      );

      final FamilyTree withoutCenter = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: <Person>[tree.people[1]],
      );
      expect(
        (session.save(
          latestTree: withoutCenter,
        ) as AddPersonRejected).problems.single.code,
        AddPersonProblemCode.subjectMissing,
      );

      final AddPersonSession existing = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      existing.setRelation(AddRelativeKind.brotherUnspecified);
      existing.setTargetMode(AddTargetMode.existingPerson);
      existing.setTargetSex(AddPersonSex.male);
      existing.setExistingTarget(PersonId('p2'));
      final FamilyTree withoutTarget = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: <Person>[tree.people[0]],
      );
      expect(
        (existing.save(
          latestTree: withoutTarget,
        ) as AddPersonRejected).problems.single.code,
        AddPersonProblemCode.targetMissing,
      );
    });

    test('row conflicts: blank row, empty rows, duplicate person, same person in two cells, center in incompatible row', () {
      final FamilyTree tree = testTree(
        id: 'conflicts',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'محمد'),
          testPerson('p3', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setNewPersonName('فهد');
      final int fatherKey = _addRow(session, AddPersonRelativeKind.father);
      // Center in the father row is auto-merged; a different existing father
      // conflicts with the locked center role.
      session.setRowExistingPerson(fatherKey, PersonId('p2'));
      expect(
        _codes(session.plan),
        contains(AddPersonProblemCode.conflictingBiologicalParent),
      );
      session.removeRow(fatherKey);

      final int motherKey = _addRow(session, AddPersonRelativeKind.mother);
      session.setRowName(motherKey, '   ');
      expect(_codes(session.plan), contains(AddPersonProblemCode.blankName));
      expect(
        session.plan.problems.any(
          (problem) =>
              problem.code == AddPersonProblemCode.blankName &&
              problem.rowKey == motherKey,
        ),
        isTrue,
      );
      session.setRowExistingPerson(motherKey, PersonId('p3'));
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');

      final int duplicateRow = _addRow(session, AddPersonRelativeKind.mother);
      session.setRowExistingPerson(duplicateRow, PersonId('p3'));
      expect(
        _codes(session.plan),
        contains(AddPersonProblemCode.duplicateParentRow),
      );
      session.removeRow(duplicateRow);

      // Same existing person in father-like sibling row and child row etc.
      final AddPersonSession sibling = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      sibling.setRelation(AddRelativeKind.wife);
      sibling.setNewPersonName('هدى');
      final int brotherKey = _addRow(sibling, AddPersonRelativeKind.brother);
      sibling.setRowExistingPerson(brotherKey, PersonId('p2'));
      final int secondKey = _addRow(sibling, AddPersonRelativeKind.brother);
      sibling.setRowExistingPerson(secondKey, PersonId('p2'));
      expect(
        _codes(sibling.plan),
        contains(AddPersonProblemCode.duplicateRowPerson),
      );

      final AddPersonSession subjectRow = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      subjectRow.setRelation(AddRelativeKind.wife);
      subjectRow.setNewPersonName('هدى');
      final int brotherKey2 = _addRow(
        subjectRow,
        AddPersonRelativeKind.brother,
      );
      subjectRow.setRowExistingPerson(brotherKey2, PersonId('p1'));
      expect(
        _codes(subjectRow.plan),
        contains(AddPersonProblemCode.rowPersonConflict),
      );

      // Existing null-sex sibling row keeps its null sex and uses the row's
      // sex-specific claim wording instead of guessing.
      final FamilyTree siblingTree = testTree(
        id: 'existing-sibling-row',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', name: 'نور'),
        ],
      );
      final AddPersonSession siblingRow = AddPersonSession(
        tree: siblingTree,
        subjectId: PersonId('p1'),
      );
      siblingRow.setRelation(AddRelativeKind.son);
      siblingRow.setNewPersonName('فهد');
      final int existingSiblingKey = _addRow(
        siblingRow,
        AddPersonRelativeKind.brother,
      );
      siblingRow.setRowExistingPerson(existingSiblingKey, PersonId('p2'));
      expect(
        siblingRow.plan.canSave,
        isTrue,
        reason: '${siblingRow.plan.problems}',
      );
      final AddPersonSaved siblingRowSaved =
          siblingRow.save(latestTree: siblingTree) as AddPersonSaved;
      expect(siblingRowSaved.tree.claims, hasLength(2));
      expect(
        siblingRowSaved.tree.claims
            .map((RelationClaim claim) => claim.relation)
            .toSet(),
        <ClaimRelation>{
          ClaimRelation.siblingUnspecified,
          ClaimRelation.brotherUnspecified,
        },
      );
      expect(siblingRowSaved.tree.personById(PersonId('p2'))!.sex, isNull);
    });

    test('center child relation unifies other parent with the opposite parent row and rejects different ones', () {
      final FamilyTree tree = testTree(
        id: 'unify',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'جوهرة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
        ],
      );
      final AddPersonSession same = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      same.setRelation(AddRelativeKind.son);
      same.setNewPersonName('فهد');
      final int motherKey = _addRow(same, AddPersonRelativeKind.mother);
      same.setRowName(motherKey, 'أم أخرى');
      same.setOtherParent(PersonId('m1'));
      expect(
        _codes(same.plan),
        contains(AddPersonProblemCode.conflictingBiologicalParent),
      );
      same.removeRow(motherKey);
      final int motherKey2 = _addRow(same, AddPersonRelativeKind.mother);
      same.setRowExistingPerson(motherKey2, PersonId('m1'));
      same.setOtherParent(PersonId('m1'));
      expect(same.plan.canSave, isTrue, reason: '${same.plan.problems}');
      final AddPersonSaved saved =
          same.save(latestTree: tree) as AddPersonSaved;
      expect(saved.tree.people, hasLength(4));
      final PersonId childId = saved.createdPersonId!;
      expect(childId, PersonId('p1'));
      expect(
        saved.tree
            .parentLinksOfChild(childId)
            .map((link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('f'), ParentRole.father),
          (PersonId('m1'), ParentRole.mother),
        },
      );
      expect(saved.tree.unions, isEmpty);

      final AddPersonSession different = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      different.setRelation(AddRelativeKind.daughter);
      different.setNewPersonName('هدى');
      final int motherKey3 = _addRow(different, AddPersonRelativeKind.mother);
      different.setRowExistingPerson(motherKey3, PersonId('m1'));
      different.setOtherParent(PersonId('m2'));
      expect(
        _codes(different.plan),
        contains(AddPersonProblemCode.conflictingBiologicalParent),
      );
      expect(different.save(latestTree: tree), isA<AddPersonRejected>());
    });

    test('parent-role conflicts across children and confirmed parent conflicts reject', () {
      final FamilyTree tree = testTree(
        id: 'role-conflict',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'سارة'),
          testPerson('x', name: 'طفل'),
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
        ],
        parentLinks: <ParentLink>[motherLink('p1', 'x'), fatherLink('f', 'p2')],
      );
      final AddPersonSession roleConflict = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      roleConflict.setRelation(AddRelativeKind.son);
      roleConflict.setNewPersonName('فهد');
      expect(
        _codes(roleConflict.plan),
        contains(AddPersonProblemCode.parentRoleConflict),
      );

      final AddPersonSession existingChildConflict = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      existingChildConflict.setRelation(AddRelativeKind.son);
      existingChildConflict.setTargetMode(AddTargetMode.existingPerson);
      existingChildConflict.setExistingTarget(PersonId('p2'));
      expect(
        _codes(existingChildConflict.plan),
        contains(AddPersonProblemCode.conflictingBiologicalParent),
      );
    });

    test('union duplicate, limits, historical union, and mahram gate including over 100 people', () {
      final FamilyTree duplicateTree = testTree(
        id: 'duplicate-union',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'مريم'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'p1', 'p2')],
      );
      final AddPersonSession duplicate = AddPersonSession(
        tree: duplicateTree,
        subjectId: PersonId('p1'),
      );
      duplicate.setRelation(AddRelativeKind.wife);
      duplicate.setTargetMode(AddTargetMode.existingPerson);
      duplicate.setExistingTarget(PersonId('p2'));
      expect(
        _codes(duplicate.plan),
        contains(AddPersonProblemCode.duplicateCurrentUnion),
      );

      // Historical union only allows a new current union u2.
      final FamilyTree historicalTree = testTree(
        id: 'historical',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'مريم'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'p1', 'p2', state: UnionState.irrevocablyDivorced),
        ],
      );
      final AddPersonSession historical = AddPersonSession(
        tree: historicalTree,
        subjectId: PersonId('p1'),
      );
      historical.setRelation(AddRelativeKind.wife);
      historical.setTargetMode(AddTargetMode.existingPerson);
      historical.setExistingTarget(PersonId('p2'));
      final AddPersonSaved historicalSaved =
          historical.save(latestTree: historicalTree) as AddPersonSaved;
      expect(historicalSaved.tree.unions, hasLength(2));
      expect(historicalSaved.tree.unions.last.id, UnionId('u2'));
      expect(historicalSaved.tree.unions.last.isCurrent, isTrue);
      expect(historicalSaved.tree.unions.first.isCurrent, isFalse);

      // Woman current-union limit is one.
      final FamilyTree womanTree = testTree(
        id: 'woman-limit',
        people: <Person>[
          testPerson('w', sex: PersonSex.female, name: 'مريم'),
          testPerson('h1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('h2', sex: PersonSex.male, name: 'محمد'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'w', 'h1')],
      );
      final AddPersonSession womanLimit = AddPersonSession(
        tree: womanTree,
        subjectId: PersonId('w'),
      );
      womanLimit.setRelation(AddRelativeKind.husband);
      womanLimit.setTargetMode(AddTargetMode.existingPerson);
      womanLimit.setExistingTarget(PersonId('h2'));
      expect(
        _codes(womanLimit.plan),
        contains(AddPersonProblemCode.unionLimitExceeded),
      );

      // Man current-union limit is four.
      final FamilyTree manTree = testTree(
        id: 'man-limit',
        people: <Person>[
          testPerson('m', sex: PersonSex.male, name: 'أحمد'),
          for (int i = 1; i <= 4; i++)
            testPerson('w$i', sex: PersonSex.female, name: 'زوجة $i'),
          testPerson('w5', sex: PersonSex.female, name: 'زوجة 5'),
        ],
        unions: <UnionPeriod>[
          for (int i = 1; i <= 4; i++) testUnion('u$i', 'm', 'w$i'),
        ],
      );
      final AddPersonSession manLimit = AddPersonSession(
        tree: manTree,
        subjectId: PersonId('m'),
      );
      manLimit.setRelation(AddRelativeKind.wife);
      manLimit.setTargetMode(AddTargetMode.existingPerson);
      manLimit.setExistingTarget(PersonId('w5'));
      expect(
        _codes(manLimit.plan),
        contains(AddPersonProblemCode.unionLimitExceeded),
      );

      // Stepchild / mahram union rejected.
      final FamilyTree stepTree = testTree(
        id: 'stepchild',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('w', sex: PersonSex.female, name: 'مريم'),
          testPerson('d', sex: PersonSex.female, name: 'هدى'),
        ],
        parentLinks: <ParentLink>[motherLink('w', 'd')],
        unions: <UnionPeriod>[testUnion('u1', 'f', 'w')],
      );
      final AddPersonSession step = AddPersonSession(
        tree: stepTree,
        subjectId: PersonId('f'),
      );
      step.setRelation(AddRelativeKind.son);
      step.setNewPersonName('فهد');
      step.setOtherParent(PersonId('d'));
      step.setLinkParentsAsCurrentSpouse(true);
      expect(_codes(step.plan), contains(AddPersonProblemCode.forbiddenUnion));

      // Above 100 people the targeted gate still catches ancestry.
      final List<Person> manyPeople = <Person>[
        testPerson('p1', sex: PersonSex.male, name: 'الأصل'),
        testPerson('p2', sex: PersonSex.female, name: 'الابنة'),
        for (int i = 3; i <= 101; i++)
          testPerson('x$i', sex: PersonSex.male, name: 'شخص $i'),
      ];
      final FamilyTree largeTree = testTree(
        id: 'large-mahram',
        people: manyPeople,
        parentLinks: <ParentLink>[fatherLink('p1', 'p2')],
      );
      final AddPersonSession large = AddPersonSession(
        tree: largeTree,
        subjectId: PersonId('p1'),
      );
      large.setRelation(AddRelativeKind.son);
      large.setNewPersonName('فهد');
      large.setOtherParent(PersonId('p2'));
      large.setLinkParentsAsCurrentSpouse(true);
      expect(_codes(large.plan), contains(AddPersonProblemCode.forbiddenUnion));
    });

    test('identifiers are deterministic, skip gaps, reuse nothing on rejection, and survive later tree edits', () {
      final FamilyTree tree = testTree(
        id: 'ids',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p3', sex: PersonSex.female, name: 'مريم'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'p1', 'p3')],
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'p1',
            relativeId: 'p3',
            relation: ClaimRelation.maternalAunt,
          ),
        ],
      );
      AddPersonSession makeSession() {
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('p1'),
        );
        session.setRelation(AddRelativeKind.son);
        session.setNewPersonName('فهد');
        final int motherKey = _addRow(session, AddPersonRelativeKind.mother);
        session.setRowName(motherKey, 'نورة');
        final int brotherKey = _addRow(session, AddPersonRelativeKind.brother);
        session.setRowName(brotherKey, 'سامر');
        session.setRowSiblingKind(brotherKey, AddPersonSiblingKind.unspecified);
        final int sisterKey = _addRow(session, AddPersonRelativeKind.sister);
        session.setRowName(sisterKey, 'سارة');
        session.setRowSiblingKind(sisterKey, AddPersonSiblingKind.unspecified);
        return session;
      }

      final AddPersonSession first = makeSession();
      final AddPersonPlan plan = first.plan;
      expect(plan.canSave, isTrue, reason: '${plan.problems}');
      final AddPersonSaved saved =
          first.save(latestTree: tree) as AddPersonSaved;
      expect(saved.createdPersonId, PersonId('p2'));
      // p1,p3 exist -> target p2, mother p4, siblings p5, p6.
      final List<PersonId> newIds = saved.tree.people
          .map((Person person) => person.id)
          .where((PersonId id) => id.value != 'p1' && id.value != 'p3')
          .toList(growable: false);
      expect(newIds, containsAll(<PersonId>[PersonId('p2'), PersonId('p4')]));
      expect(saved.tree.people, hasLength(6));
      // Claims start after claim-1.
      final List<String> newClaimIds = saved.tree.claims
          .map((RelationClaim claim) => claim.id.value)
          .where((String id) => id != 'claim-1')
          .toList(growable: false);
      expect(newClaimIds, containsAll(<String>['claim-2', 'claim-3']));
      // No new union: relation son has no parent union by default.
      expect(saved.tree.unions, hasLength(1));

      final AddPersonSession second = makeSession();
      final AddPersonSaved again =
          second.save(latestTree: tree) as AddPersonSaved;
      expect(
        again.tree.people.map((Person person) => person.id).toSet(),
        saved.tree.people.map((Person person) => person.id).toSet(),
      );
      expect(
        again.tree.claims.map((RelationClaim claim) => claim.id.value).toSet(),
        saved.tree.claims.map((RelationClaim claim) => claim.id.value).toSet(),
      );

      // Rejection consumes no identifiers; fixing the late row reuses p2/p4.
      final FamilyTree conflictTree = testTree(
        id: 'atomic',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p4', sex: PersonSex.male, name: 'سامر'),
          testPerson('f', sex: PersonSex.male, name: 'أب آخر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'p4')],
      );
      final AddPersonSession atomic = AddPersonSession(
        tree: conflictTree,
        subjectId: PersonId('p1'),
      );
      atomic.setRelation(AddRelativeKind.son);
      atomic.setNewPersonName('فهد');
      final int motherKey = _addRow(atomic, AddPersonRelativeKind.mother);
      atomic.setRowName(motherKey, 'نورة');
      final int siblingKey = _addRow(atomic, AddPersonRelativeKind.brother);
      atomic.setRowExistingPerson(siblingKey, PersonId('p4'));
      atomic.setRowSiblingKind(siblingKey, AddPersonSiblingKind.full);
      expect(atomic.plan.canSave, isFalse);
      expect(
        _codes(atomic.plan),
        contains(AddPersonProblemCode.conflictingBiologicalParent),
      );
      expect(atomic.save(latestTree: conflictTree), isA<AddPersonRejected>());
      expect(atomic.tree.people, hasLength(3));
      expect(atomic.draft.newPersonName, 'فهد');
      expect(atomic.isDirty, isTrue);
      atomic.removeRow(siblingKey);
      expect(atomic.plan.canSave, isTrue, reason: '${atomic.plan.problems}');
      final AddPersonSaved fixed =
          atomic.save(latestTree: conflictTree) as AddPersonSaved;
      expect(fixed.createdPersonId, PersonId('p2'));
      expect(
        fixed.tree.people.map((Person person) => person.id).toSet(),
        <PersonId>{
          PersonId('p1'),
          PersonId('p2'),
          PersonId('p3'),
          PersonId('p4'),
          PersonId('f'),
        },
      );

      // An id added in latest tree during the edit is skipped.
      final FamilyTree extended = testTree(
        id: tree.id.value,
        people: <Person>[
          ...tree.people,
          testPerson('p2', sex: PersonSex.male),
        ],
        unions: tree.unions,
        claims: tree.claims,
      );
      final AddPersonSession stale = makeSession();
      final AddPersonSaved extendedSaved =
          stale.save(latestTree: extended) as AddPersonSaved;
      expect(extendedSaved.createdPersonId, PersonId('p4'));
      expect(extendedSaved.linkedPersonId, PersonId('p4'));
    });

    test('later save resets draft to clean without losing subject or relation, and treeMismatch keeps dirty draft', () {
      final FamilyTree tree = testTree(
        id: 'reset',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'مريم'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setNewPersonName('فهد');
      final int motherKey = _addRow(session, AddPersonRelativeKind.mother);
      session.setRowExistingPerson(motherKey, PersonId('p2'));
      session.setOtherParent(PersonId('p2'));
      session.setLinkParentsAsCurrentSpouse(true);
      expect(session.isDirty, isTrue);
      final AddPersonSaved saved =
          session.save(latestTree: tree) as AddPersonSaved;
      expect(saved.tree.unions, hasLength(1));
      expect(session.subjectId, PersonId('p1'));
      expect(session.draft.relation, AddRelativeKind.son);
      expect(session.draft.targetMode, AddTargetMode.newPerson);
      expect(session.draft.newPersonName, isEmpty);
      expect(session.draft.targetSex, AddPersonSex.unset);
      expect(session.draft.rows, isEmpty);
      expect(session.draft.otherParentId, isNull);
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
      expect(session.isDirty, isFalse);

      session.setNewPersonName('آخر');
      final FamilyTree other = FamilyTree.fromParts(
        id: FamilyTreeId('other'),
        name: 'other',
        people: saved.tree.people,
      );
      expect(session.save(latestTree: other), isA<AddPersonRejected>());
      expect(session.draft.newPersonName, 'آخر');
      expect(session.isDirty, isTrue);
    });

    test(
      'sibling suggestion keeps B04 confirmation without fake grandparents',
      () {
        final FamilyTree tree = testTree(
          id: 'b04',
          people: <Person>[testPerson('p1', sex: PersonSex.male, name: 'أحمد')],
        );
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('p1'),
        );
        session.setRelation(AddRelativeKind.maternalUncle);
        session.setNewPersonName('سعيد');
        final AddPersonSaved uncle =
            session.save(latestTree: tree) as AddPersonSaved;
        expect(uncle.tree.claims.single.relation, ClaimRelation.maternalUncle);

        session.setRelation(AddRelativeKind.mother);
        session.setNewPersonName('فاطمة');
        final AddPersonSaved mother =
            session.save(latestTree: uncle.tree) as AddPersonSaved;
        expect(mother.tree.parentLinks.single.role, ParentRole.mother);
        final AddRelativeSiblingSuggestion suggestion =
            session.plan.siblingSuggestions.single;
        expect(suggestion.parentId, PersonId('p3'));
        expect(suggestion.relativeId, PersonId('p2'));
        final AddPersonSaved confirmed = session.confirmSibling(
          parentId: suggestion.parentId,
          relativeId: suggestion.relativeId,
          latestTree: mother.tree,
        ) as AddPersonSaved;
        expect(confirmed.siblingConfirmed, isTrue);
        expect(confirmed.tree.people, hasLength(3));
        expect(
          confirmed.tree.claims.last.relation,
          ClaimRelation.brotherUnspecified,
        );
        expect(session.plan.siblingSuggestions, isEmpty);
        expect(session.siblingConfirmedNotice, isTrue);
      },
    );

    test(
      'large synthetic tree plans rows with cached results and reasonable time',
      () {
        final List<Person> people = <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          for (int i = 2; i <= 2000; i++)
            testPerson(
              'x$i',
              sex: i.isEven ? PersonSex.male : PersonSex.female,
            ),
        ];
        final FamilyTree tree = testTree(id: 'large', people: people);
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('p1'),
        );
        session.setRelation(AddRelativeKind.son);
        session.setNewPersonName('فهد');
        final int motherKey = _addRow(session, AddPersonRelativeKind.mother);
        session.setRowName(motherKey, 'نورة');
        final int sonKey = _addRow(session, AddPersonRelativeKind.son);
        session.setRowName(sonKey, 'سالم');
        final Stopwatch watch = Stopwatch()..start();
        final AddPersonPlan plan = session.plan;
        final AddPersonPlan cached = session.plan;
        watch.stop();
        expect(plan.canSave, isTrue, reason: '${plan.problems}');
        expect(identical(plan, cached), isTrue);
        expect(watch.elapsedMilliseconds, lessThan(1500));
      },
    );
  });
}
