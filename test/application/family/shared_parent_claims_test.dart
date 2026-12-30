import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';

import '../../support/kinship_builders.dart';

List<RelationCode> _codes(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target))
        .meanings
        .map((RelationMeaning meaning) => meaning.code)
        .toList();

AddPersonSaved _saved(AddPersonSaveResult result) {
  expect(result, isA<AddPersonSaved>());
  return result as AddPersonSaved;
}

void main() {
  group('F13 sibling claim mapping', () {
    test(
      'siblingClaimFor covers every kind and relative sex without guessing',
      () {
        expect(
          siblingClaimFor(AddPersonSiblingKind.full, PersonSex.male),
          ClaimRelation.fullBrother,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.full, PersonSex.female),
          ClaimRelation.fullSister,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.full, null),
          ClaimRelation.fullSiblingUnspecified,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.paternal, PersonSex.male),
          ClaimRelation.paternalBrother,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.paternal, PersonSex.female),
          ClaimRelation.paternalSister,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.paternal, null),
          ClaimRelation.paternalSiblingUnspecified,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.maternal, PersonSex.male),
          ClaimRelation.maternalBrother,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.maternal, PersonSex.female),
          ClaimRelation.maternalSister,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.maternal, null),
          ClaimRelation.maternalSiblingUnspecified,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.unspecified, PersonSex.male),
          ClaimRelation.brotherUnspecified,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.unspecified, PersonSex.female),
          ClaimRelation.sisterUnspecified,
        );
        expect(
          siblingClaimFor(AddPersonSiblingKind.unspecified, null),
          ClaimRelation.siblingUnspecified,
        );
      },
    );

    test('needsSiblingClaim follows the required roles of each kind', () {
      expect(
        needsSiblingClaim(
          AddPersonSiblingKind.full,
          hasSharedFather: true,
          hasSharedMother: true,
        ),
        isFalse,
      );
      expect(
        needsSiblingClaim(
          AddPersonSiblingKind.full,
          hasSharedFather: true,
          hasSharedMother: false,
        ),
        isTrue,
      );
      expect(
        needsSiblingClaim(
          AddPersonSiblingKind.paternal,
          hasSharedFather: true,
          hasSharedMother: false,
        ),
        isFalse,
      );
      expect(
        needsSiblingClaim(
          AddPersonSiblingKind.paternal,
          hasSharedFather: false,
          hasSharedMother: true,
        ),
        isTrue,
      );
      expect(
        needsSiblingClaim(
          AddPersonSiblingKind.maternal,
          hasSharedFather: false,
          hasSharedMother: true,
        ),
        isFalse,
      );
      expect(
        needsSiblingClaim(
          AddPersonSiblingKind.unspecified,
          hasSharedFather: true,
          hasSharedMother: true,
        ),
        isTrue,
      );
      expect(requiredSharedParentRoles(AddPersonSiblingKind.full), <ParentRole>[
        ParentRole.father,
        ParentRole.mother,
      ]);
      expect(
        requiredSharedParentRoles(AddPersonSiblingKind.paternal),
        <ParentRole>[ParentRole.father],
      );
      expect(
        requiredSharedParentRoles(AddPersonSiblingKind.maternal),
        <ParentRole>[ParentRole.mother],
      );
      expect(
        requiredSharedParentRoles(AddPersonSiblingKind.unspecified),
        isEmpty,
      );
    });
  });

  group('F13 sibling claims', () {
    test(
      'typed sibling unknown parent records both directions and no fake links',
      () {
        final FamilyTree tree = testTree(
          id: 'claims-typed',
          people: <Person>[
            testPerson('m', sex: PersonSex.male, name: 'أحمد'),
            testPerson('f', sex: PersonSex.female, name: 'نورة'),
          ],
        );
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('m'),
        );
        session.setRelation(AddRelativeKind.maternalSister);
        session.setTargetMode(AddTargetMode.existingPerson);
        session.setExistingTarget(PersonId('f'));
        session.setSharedParentUnknown(ParentRole.mother);
        expect(
          session.plan.canSave,
          isTrue,
          reason: '${session.plan.problems}',
        );
        final AddPersonSaved saved = _saved(session.save(latestTree: tree));
        expect(saved.tree.parentLinks, isEmpty);
        expect(saved.tree.unions, isEmpty);
        expect(saved.tree.claims, hasLength(2));
        final RelationClaim forward = saved.tree
            .claimsBetween(PersonId('m'), PersonId('f'))
            .single;
        final RelationClaim reverse = saved.tree
            .claimsBetween(PersonId('f'), PersonId('m'))
            .single;
        expect(forward.relation, ClaimRelation.maternalSister);
        expect(reverse.relation, ClaimRelation.maternalBrother);
        expect(forward.status, ClaimStatus.declared);
        expect(reverse.status, ClaimStatus.declared);
        expect(forward.id, ClaimId('claim-1'));
        expect(reverse.id, ClaimId('claim-2'));
        expect(saved.sharedParentGuidance, isTrue);
        expect(saved.sharedParentUnderReview, isFalse);
        expect(
          _codes(saved.tree, 'm', 'f'),
          contains(RelationCode.maternalSister),
        );
        expect(
          _codes(saved.tree, 'f', 'm'),
          contains(RelationCode.maternalBrother),
        );
      },
    );

    test('unspecified sibling always records both directions and no links', () {
      final FamilyTree tree = testTree(
        id: 'claims-unspecified',
        people: <Person>[
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.female, name: 'سارة'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('a'),
      );
      session.setRelation(AddRelativeKind.siblingUnspecified);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('b'));
      final AddPersonSaved saved = _saved(session.save(latestTree: tree));
      expect(saved.tree.parentLinks, isEmpty);
      expect(saved.tree.claims, hasLength(2));
      expect(
        saved.tree.claimsBetween(PersonId('a'), PersonId('b')).single.relation,
        ClaimRelation.sisterUnspecified,
      );
      expect(
        saved.tree.claimsBetween(PersonId('b'), PersonId('a')).single.relation,
        ClaimRelation.brotherUnspecified,
      );
    });

    test('exact match is skipped without consuming claim-N and missing reverse is added', () {
      final FamilyTree tree = testTree(
        id: 'claims-repair',
        people: <Person>[
          testPerson('m', sex: PersonSex.male, name: 'أحمد'),
          testPerson('f', sex: PersonSex.female, name: 'نورة'),
        ],
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'm',
            relativeId: 'f',
            relation: ClaimRelation.maternalSister,
          ),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('m'),
      );
      session.setRelation(AddRelativeKind.maternalSister);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('f'));
      session.setSharedParentUnknown(ParentRole.mother);
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved = _saved(session.save(latestTree: tree));
      expect(saved.tree.claims, hasLength(2));
      expect(
        saved.tree.claims.map((RelationClaim claim) => claim.id.value).toSet(),
        <String>{'claim-1', 'claim-2'},
      );
      expect(
        saved.tree.claimsBetween(PersonId('m'), PersonId('f')).single.id,
        ClaimId('claim-1'),
      );
      expect(
        saved.tree.claimsBetween(PersonId('f'), PersonId('m')).single.relation,
        ClaimRelation.maternalBrother,
      );
      expect(
        saved.tree.claimsBetween(PersonId('f'), PersonId('m')).single.id,
        ClaimId('claim-2'),
      );

      // Re-adding when both directions already exist adds nothing and consumes
      // no new claim id.
      final AddPersonSession again = AddPersonSession(
        tree: saved.tree,
        subjectId: PersonId('m'),
      );
      again.setRelation(AddRelativeKind.maternalSister);
      again.setTargetMode(AddTargetMode.existingPerson);
      again.setExistingTarget(PersonId('f'));
      again.setSharedParentUnknown(ParentRole.mother);
      expect(again.plan.canSave, isTrue, reason: '${again.plan.problems}');
      final AddPersonSaved second = _saved(again.save(latestTree: saved.tree));
      expect(second.tree.claims, hasLength(2));
    });

    test(
      'conflicting sibling or uncle claim between the pair rejects atomically',
      () {
        for (final ClaimRelation conflictingRelation in <ClaimRelation>[
          ClaimRelation.siblingUnspecified,
          ClaimRelation.paternalBrother,
          ClaimRelation.maternalUncle,
        ]) {
          final FamilyTree tree = testTree(
            id: 'claims-conflict-${conflictingRelation.name}',
            people: <Person>[
              testPerson('a', sex: PersonSex.male, name: 'أحمد'),
              testPerson('b', sex: PersonSex.male, name: 'سامر'),
            ],
            claims: <RelationClaim>[
              testClaim(
                'claim-1',
                subjectId: 'b',
                relativeId: 'a',
                relation: conflictingRelation,
              ),
            ],
          );
          final AddPersonSession session = AddPersonSession(
            tree: tree,
            subjectId: PersonId('a'),
          );
          session.setRelation(AddRelativeKind.maternalBrother);
          session.setTargetMode(AddTargetMode.existingPerson);
          session.setExistingTarget(PersonId('b'));
          session.setSharedParentUnknown(ParentRole.mother);
          expect(
            session.plan.problems
                .where(
                  (AddPersonProblem problem) =>
                      problem.code ==
                      AddPersonProblemCode.conflictingSiblingClaim,
                )
                .isNotEmpty,
            isTrue,
            reason: conflictingRelation.name,
          );
          final AddPersonSaveResult result = session.save(latestTree: tree);
          expect(result, isA<AddPersonRejected>());
          expect(tree.claims, hasLength(1));
          expect(session.isDirty, isTrue);
          expect(
            session.draft.sharedMotherChoice,
            AddPersonSharedParentChoice.unknown,
          );
        }
      },
    );

    test(
      'contradicting facts keep claims under review and report the saved flag',
      () {
        final FamilyTree tree = testTree(
          id: 'claims-under-review',
          people: <Person>[
            testPerson('a', sex: PersonSex.male, name: 'أحمد'),
            testPerson('b', sex: PersonSex.male, name: 'سامر'),
            testPerson('f', sex: PersonSex.male, name: 'الأب'),
          ],
          parentLinks: <ParentLink>[fatherLink('f', 'a'), fatherLink('f', 'b')],
        );
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('a'),
        );
        session.setRelation(AddRelativeKind.maternalBrother);
        session.setTargetMode(AddTargetMode.existingPerson);
        session.setExistingTarget(PersonId('b'));
        session.setSharedParentUnknown(ParentRole.mother);
        final AddPersonSaved saved = _saved(session.save(latestTree: tree));
        expect(saved.tree.claims, hasLength(2));
        expect(
          saved.tree.claims.every(
            (RelationClaim claim) => claim.status == ClaimStatus.underReview,
          ),
          isTrue,
        );
        expect(saved.sharedParentUnderReview, isTrue);
      },
    );

    test('completing the missing parent later verifies claims and merges one meaning', () {
      final FamilyTree base = testTree(
        id: 'claims-complete',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.female, name: 'نورة'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'a'), fatherLink('f', 'b')],
      );
      final AddPersonSession first = AddPersonSession(
        tree: base,
        subjectId: PersonId('a'),
      );
      first.setRelation(AddRelativeKind.fullSister);
      first.setTargetMode(AddTargetMode.existingPerson);
      first.setExistingTarget(PersonId('b'));
      first.setSharedParentUnknown(ParentRole.mother);
      final AddPersonSaved firstSaved = _saved(first.save(latestTree: base));
      expect(firstSaved.tree.claims, hasLength(2));
      expect(
        firstSaved.tree.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.declared,
        ),
        isTrue,
      );

      // Re-add the same sibling relation to the existing target with a new
      // shared mother: the old claims are kept, the mother link is added to
      // both sides, and reconcile verifies both claims.
      final AddPersonSession completion = AddPersonSession(
        tree: firstSaved.tree,
        subjectId: PersonId('a'),
      );
      completion.setRelation(AddRelativeKind.fullSister);
      completion.setTargetMode(AddTargetMode.existingPerson);
      completion.setExistingTarget(PersonId('b'));
      expect(
        completion.plan.pinnedSharedParentIds[ParentRole.father],
        PersonId('f'),
      );
      completion.setSharedParentNewPerson(ParentRole.mother);
      completion.setSharedParentNewName(ParentRole.mother, 'الأم');
      expect(
        completion.plan.canSave,
        isTrue,
        reason: '${completion.plan.problems}',
      );
      final AddPersonSaved completed = _saved(
        completion.save(latestTree: firstSaved.tree),
      );
      expect(completed.tree.claims, hasLength(2));
      expect(
        completed.tree.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.verified,
        ),
        isTrue,
      );
      expect(_codes(completed.tree, 'a', 'b'), <RelationCode>[
        RelationCode.fullSister,
      ]);
      expect(_codes(completed.tree, 'b', 'a'), <RelationCode>[
        RelationCode.fullBrother,
      ]);
      expect(completed.sharedParentGuidance, isFalse);
      expect(completed.sharedParentUnderReview, isFalse);
    });

    test(
      'old unilateral claim is repaired by re-adding to the existing target',
      () {
        final FamilyTree tree = testTree(
          id: 'claims-old',
          people: <Person>[
            testPerson('a', sex: PersonSex.male, name: 'أحمد'),
            testPerson('b', sex: PersonSex.female, name: 'نورة'),
          ],
          claims: <RelationClaim>[
            testClaim(
              'claim-1',
              subjectId: 'a',
              relativeId: 'b',
              relation: ClaimRelation.maternalSister,
            ),
          ],
        );
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('a'),
        );
        session.setRelation(AddRelativeKind.maternalSister);
        session.setTargetMode(AddTargetMode.existingPerson);
        session.setExistingTarget(PersonId('b'));
        session.setSharedParentUnknown(ParentRole.mother);
        final AddPersonSaved saved = _saved(session.save(latestTree: tree));
        expect(saved.tree.claims, hasLength(2));
        expect(
          saved.tree.claimsBetween(PersonId('a'), PersonId('b')).single.id,
          ClaimId('claim-1'),
        );
        expect(
          saved.tree
              .claimsBetween(PersonId('b'), PersonId('a'))
              .single
              .relation,
          ClaimRelation.maternalBrother,
        );
      },
    );

    test('claims alone never derive third-party relations (K05/K06/B01)', () {
      final FamilyTree base = testTree(
        id: 'claims-third-party',
        people: <Person>[
          testPerson('me', sex: PersonSex.male, name: 'أنا'),
          testPerson('mom', sex: PersonSex.female, name: 'أمي'),
        ],
        parentLinks: <ParentLink>[motherLink('mom', 'me')],
      );
      final AddPersonSession session = AddPersonSession(
        tree: base,
        subjectId: PersonId('mom'),
      );
      session.setRelation(AddRelativeKind.maternalSister);
      session.setNewPersonName('خالة');
      session.setSharedParentUnknown(ParentRole.mother);
      final AddPersonSaved saved = _saved(session.save(latestTree: base));
      final PersonId sisterId = saved.createdPersonId!;
      expect(
        _codes(saved.tree, 'me', sisterId.value),
        isNot(contains(RelationCode.maternalAunt)),
      );
      expect(
        _codes(saved.tree, sisterId.value, 'me'),
        isNot(contains(RelationCode.sistersSon)),
      );
      expect(saved.tree.parentLinks, hasLength(1));
      expect(saved.tree.unions, isEmpty);
    });

    test(
      'K03 no name-based sex inference and B04 confirmation stays unilateral',
      () {
        final FamilyTree tree = testTree(
          id: 'claims-k03',
          people: <Person>[
            testPerson('a', name: 'أحمد'),
            testPerson('b', sex: PersonSex.male, name: 'فاطمة'),
          ],
        );
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('a'),
        );
        session.setRelation(AddRelativeKind.fullBrother);
        session.setTargetMode(AddTargetMode.existingPerson);
        session.setExistingTarget(PersonId('b'));
        session.setSharedParentUnknown(ParentRole.father);
        session.setSharedParentUnknown(ParentRole.mother);
        final AddPersonSaved saved = _saved(session.save(latestTree: tree));
        expect(
          saved.tree
              .claimsBetween(PersonId('a'), PersonId('b'))
              .single
              .relation,
          ClaimRelation.fullBrother,
        );
        expect(
          saved.tree
              .claimsBetween(PersonId('b'), PersonId('a'))
              .single
              .relation,
          ClaimRelation.fullSiblingUnspecified,
        );
        expect(saved.tree.personById(PersonId('a'))!.sex, isNull);
        expect(saved.tree.personById(PersonId('b'))!.sex, PersonSex.male);

        // B04 confirmSibling keeps its original single-claim behavior.
        final FamilyTree b04 = testTree(
          id: 'claims-b04',
          people: <Person>[
            testPerson('me', sex: PersonSex.male, name: 'أنا'),
            testPerson('uncle', sex: PersonSex.male, name: 'العم'),
          ],
          claims: <RelationClaim>[
            testClaim(
              'claim-1',
              subjectId: 'me',
              relativeId: 'uncle',
              relation: ClaimRelation.paternalUncle,
            ),
          ],
        );
        final AddPersonSession confirmSession = AddPersonSession(
          tree: b04,
          subjectId: PersonId('me'),
        );
        confirmSession.setRelation(AddRelativeKind.father);
        confirmSession.setNewPersonName('الأب');
        final AddPersonSaved fatherSaved = _saved(
          confirmSession.save(latestTree: b04),
        );
        expect(fatherSaved.tree.people, hasLength(3));
        final AddPersonSaveResult confirmed = confirmSession.confirmSibling(
          parentId: fatherSaved.createdPersonId!,
          relativeId: PersonId('uncle'),
          latestTree: fatherSaved.tree,
        );
        expect(confirmed, isA<AddPersonSaved>());
        final FamilyTree confirmedTree = (confirmed as AddPersonSaved).tree;
        final String uncleId = PersonId('uncle').value;
        final String parentId = fatherSaved.createdPersonId!.value;
        final int siblingClaims = confirmedTree.claims
            .where(
              (RelationClaim claim) =>
                  ((claim.subjectId.value == parentId &&
                          claim.relativeId.value == uncleId) ||
                      (claim.subjectId.value == uncleId &&
                          claim.relativeId.value == parentId)) &&
                  (claim.relation == ClaimRelation.brotherUnspecified ||
                      claim.relation == ClaimRelation.siblingUnspecified),
            )
            .length;
        expect(siblingClaims, 1);
      },
    );
  });
}
