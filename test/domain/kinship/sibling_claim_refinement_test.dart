import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/domain/kinship/rules/claim_rules.dart';

import '../../support/kinship_builders.dart';

KinshipResolution _resolve(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target));

void main() {
  group('F13 follow-up sibling claim refinement', () {
    test('specificSiblingRefinementFor pairs only compatible specific sibling claims with generic sibling codes', () {
      RelationClaim claim(ClaimRelation relation) =>
          testClaim('c1', subjectId: 'a', relativeId: 'b', relation: relation);

      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.maternalSister),
          derivedCode: RelationCode.sisterUnspecified,
        ),
        RelationCode.maternalSister,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.fullSister),
          derivedCode: RelationCode.sisterUnspecified,
        ),
        RelationCode.fullSister,
      );
      // The confirmed generic target sex wins when the claim leaves it open.
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.fullSiblingUnspecified),
          derivedCode: RelationCode.sisterUnspecified,
        ),
        RelationCode.fullSister,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.paternalSiblingUnspecified),
          derivedCode: RelationCode.brotherUnspecified,
        ),
        RelationCode.paternalBrother,
      );
      // Unknown target sex keeps the claim's own recorded sex.
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.maternalSister),
          derivedCode: RelationCode.siblingUnspecified,
        ),
        RelationCode.maternalSister,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.maternalSiblingUnspecified),
          derivedCode: RelationCode.siblingUnspecified,
        ),
        RelationCode.maternalSiblingUnspecified,
      );

      // Contradictory sex, generic claims, non-sibling claims and specific
      // derived meanings are never refined here.
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.fullSister),
          derivedCode: RelationCode.brotherUnspecified,
        ),
        isNull,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.brotherUnspecified),
          derivedCode: RelationCode.sisterUnspecified,
        ),
        isNull,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.maternalUncle),
          derivedCode: RelationCode.sisterUnspecified,
        ),
        isNull,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.fullSister),
          derivedCode: RelationCode.fullSister,
        ),
        isNull,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.fullSister),
          derivedCode: RelationCode.sisterUnspecified,
        ),
        isNotNull,
      );
      expect(
        ClaimRules.specificSiblingRefinementFor(
          claim: claim(ClaimRelation.fullSister),
          derivedCode: RelationCode.undetermined,
        ),
        isNull,
      );
    });

    test('generic derived sibling plus compatible specific claim yields one refined meaning with the actual proof and retained source', () {
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 'm',
        relativeId: 's',
        relation: ClaimRelation.maternalSister,
      );
      final FamilyTree tree = testTree(
        id: 'refine-declared',
        people: <Person>[
          testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
          testPerson('m', sex: PersonSex.female, name: 'الأم'),
          testPerson('s', sex: PersonSex.female, name: 'الأخت'),
        ],
        parentLinks: <ParentLink>[motherLink('gm', 'm'), motherLink('gm', 's')],
        claims: <RelationClaim>[claim],
      );
      expect(tree.claims.single.status, ClaimStatus.declared);
      final ClaimAssessment assessment = const ClaimRules().assess(
        tree: tree,
        claim: tree.claims.single,
      );
      expect(assessment.claim.status, ClaimStatus.declared);
      expect(assessment.supportingCode, isNull);
      expect(assessment.hasConflict, isFalse);

      final KinshipResolution forward = _resolve(tree, 'm', 's');
      expect(forward.meanings, hasLength(1));
      final RelationMeaning meaning = forward.primary;
      expect(meaning.code, RelationCode.maternalSister);
      expect(forward.additionalRelationCount, 0);
      expect(forward.hasAdditionalRelations, isFalse);
      expect(forward.pendingClaims, isEmpty);
      expect(meaning.evidenceCount, 1);
      expect(meaning.evidence, isA<SiblingEvidence>());
      final SiblingEvidence evidence = meaning.evidence! as SiblingEvidence;
      expect(evidence.kind, SiblingKind.unspecified);
      expect(evidence.sharedParentIds, <PersonId>[PersonId('gm')]);
      expect(evidence.centerParentLinks, <ParentLink>[motherLink('gm', 'm')]);
      expect(evidence.targetParentLinks, <ParentLink>[motherLink('gm', 's')]);
      expect(meaning.claims, <RelationClaim>[tree.claims.single]);
      expect(forward.explanations, hasLength(1));
      final RelationExplanation explanation = forward.explanations.single;
      expect(explanation.code, RelationCode.maternalSister);
      expect(explanation.isClaimOnly, isFalse);
      expect(explanation.steps, hasLength(2));
      expect(
        explanation.steps.first.kind,
        RelationExplanationStepKind.toParent,
      );
      expect(explanation.steps.first.toPersonId, PersonId('gm'));
      expect(explanation.steps.first.parentLink, motherLink('gm', 'm'));
      expect(explanation.steps.last.kind, RelationExplanationStepKind.toChild);
      expect(explanation.steps.last.toPersonId, PersonId('s'));
      expect(explanation.steps.last.parentLink, motherLink('gm', 's'));

      // The claim is directional: the reverse direction keeps the generic
      // proof without inventing a reverse declaration.
      final KinshipResolution reverse = _resolve(tree, 's', 'm');
      expect(reverse.meanings, hasLength(1));
      expect(reverse.primary.code, RelationCode.sisterUnspecified);
      expect(reverse.primary.evidence, isA<SiblingEvidence>());
      expect(reverse.primary.claims, isEmpty);
      expect(reverse.additionalRelationCount, 0);

      // Withdrawing the declaration leaves the confirmed generic sibling
      // proof and drops the refined type cleanly.
      final FamilyTree withdrawn = acceptedTree(
        tree.tryWithdrawClaim(ClaimId('c1')),
      );
      final KinshipResolution withoutClaim = _resolve(withdrawn, 'm', 's');
      expect(withoutClaim.meanings, hasLength(1));
      expect(withoutClaim.primary.code, RelationCode.sisterUnspecified);
      expect(withoutClaim.primary.evidence, isA<SiblingEvidence>());
      expect(withoutClaim.primary.claims, isEmpty);
      expect(withoutClaim.additionalRelationCount, 0);
    });

    test('refined target sex follows the confirmed generic proof when the claim leaves sex unspecified', () {
      // Target b is recorded male, shared father only -> generic brother.
      // A paternal sibling claim without a named sex refines to paternal brother.
      final FamilyTree paternalTree = testTree(
        id: 'refine-sex-male',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'a'), fatherLink('f', 'b')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.paternalSiblingUnspecified,
          ),
        ],
      );
      expect(paternalTree.claims.single.status, ClaimStatus.declared);
      final KinshipResolution paternal = _resolve(paternalTree, 'a', 'b');
      expect(paternal.meanings, hasLength(1));
      expect(paternal.primary.code, RelationCode.paternalBrother);
      final SiblingEvidence paternalEvidence =
          paternal.primary.evidence! as SiblingEvidence;
      expect(paternalEvidence.kind, SiblingKind.unspecified);
      expect(paternalEvidence.sharedParentIds, <PersonId>[PersonId('f')]);
      expect(paternal.primary.claims, hasLength(1));
      expect(paternal.additionalRelationCount, 0);

      // Target b is recorded female, shared mother only -> generic sister.
      // A maternal sibling claim without a named sex refines to maternal sister.
      final FamilyTree maternalTree = testTree(
        id: 'refine-sex-female',
        people: <Person>[
          testPerson('m', sex: PersonSex.female, name: 'الأم'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.female, name: 'نورة'),
        ],
        parentLinks: <ParentLink>[motherLink('m', 'a'), motherLink('m', 'b')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.maternalSiblingUnspecified,
          ),
        ],
      );
      expect(maternalTree.claims.single.status, ClaimStatus.declared);
      final KinshipResolution maternal = _resolve(maternalTree, 'a', 'b');
      expect(maternal.meanings, hasLength(1));
      expect(maternal.primary.code, RelationCode.maternalSister);
      expect(maternal.primary.evidence, isA<SiblingEvidence>());
      expect(maternal.primary.claims, hasLength(1));
      expect(maternal.additionalRelationCount, 0);

      // A claim that asserts the opposite recorded sex conflicts and stays
      // under review; it never refines the generic proof.
      final FamilyTree contradictorySex = testTree(
        id: 'refine-sex-conflict',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'a'), fatherLink('f', 'b')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.paternalSister,
          ),
        ],
      );
      expect(contradictorySex.claims.single.status, ClaimStatus.underReview);
      final KinshipResolution conflict = _resolve(contradictorySex, 'a', 'b');
      expect(conflict.meanings, hasLength(1));
      expect(conflict.primary.code, RelationCode.brotherUnspecified);
      expect(conflict.primary.evidence, isA<SiblingEvidence>());
      expect(conflict.primary.claims, isEmpty);
      expect(conflict.pendingClaims, <RelationClaim>[
        contradictorySex.claims.single,
      ]);
      expect(
        conflict.meanings.where(
          (RelationMeaning m) =>
              m.code == RelationCode.paternalSister ||
              m.code == RelationCode.paternalBrother,
        ),
        isEmpty,
      );
    });

    test('contradicting shared-parent facts keep a specific claim under review and never refine the generic meaning', () {
      final FamilyTree tree = testTree(
        id: 'refine-contradiction',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'a'), fatherLink('f', 'b')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.maternalBrother,
          ),
        ],
      );
      expect(tree.claims.single.status, ClaimStatus.underReview);
      final KinshipResolution resolution = _resolve(tree, 'a', 'b');
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primary.code, RelationCode.brotherUnspecified);
      final SiblingEvidence evidence =
          resolution.primary.evidence! as SiblingEvidence;
      expect(evidence.kind, SiblingKind.unspecified);
      expect(evidence.sharedParentIds, <PersonId>[PersonId('f')]);
      expect(resolution.primary.claims, isEmpty);
      expect(resolution.additionalRelationCount, 0);
      expect(resolution.pendingClaims, <RelationClaim>[tree.claims.single]);
      expect(
        resolution.meanings.where(
          (RelationMeaning m) => m.code == RelationCode.maternalBrother,
        ),
        isEmpty,
      );
    });

    test('two contradictory specific claims are not guessed and stay declaration-only beside the generic proof', () {
      FamilyTree build({required bool reverse}) {
        final FamilyTree base = testTree(
          id: 'refine-ambiguous',
          people: <Person>[
            testPerson('m', sex: PersonSex.female, name: 'الأم'),
            testPerson('a', sex: PersonSex.female, name: 'أحمد'),
            testPerson('b', sex: PersonSex.female, name: 'نورة'),
          ],
          parentLinks: <ParentLink>[motherLink('m', 'a'), motherLink('m', 'b')],
        );
        // Add both directly-created claims in order; FamilyTree reconciles.
        FamilyTree tree = acceptedTree(
          base.tryAddClaim(
            testClaim(
              'c1',
              subjectId: 'a',
              relativeId: 'b',
              relation: ClaimRelation.maternalSister,
            ),
          ),
        );
        tree = acceptedTree(
          tree.tryAddClaim(
            testClaim(
              'c2',
              subjectId: 'a',
              relativeId: 'b',
              relation: ClaimRelation.fullSister,
            ),
          ),
        );
        if (!reverse) {
          return tree;
        }
        return FamilyTree.fromParts(
          id: tree.id,
          name: tree.name,
          ownerId: tree.ownerId,
          people: tree.people.reversed.toList(),
          parentLinks: tree.parentLinks.reversed.toList(),
          unions: tree.unions,
          claims: tree.claims.reversed.toList(),
          duplicateSuspicions: tree.duplicateSuspicions,
        );
      }

      final FamilyTree forward = build(reverse: false);
      expect(
        forward.claims.every(
          (RelationClaim claim) => claim.status == ClaimStatus.declared,
        ),
        isTrue,
      );
      final KinshipResolution resolution = _resolve(forward, 'a', 'b');
      expect(
        resolution.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[
          RelationCode.sisterUnspecified,
          RelationCode.fullSister,
          RelationCode.maternalSister,
        ],
      );
      final RelationMeaning generic = resolution.meanings[0];
      expect(generic.evidence, isA<SiblingEvidence>());
      expect(generic.claims, isEmpty);
      expect(resolution.meanings[1].evidence, isA<ClaimEvidence>());
      expect(resolution.meanings[1].claims.single.id, ClaimId('c2'));
      expect(resolution.meanings[2].evidence, isA<ClaimEvidence>());
      expect(resolution.meanings[2].claims.single.id, ClaimId('c1'));
      expect(resolution.primaryCode, RelationCode.sisterUnspecified);
      expect(resolution.additionalRelationCount, 2);

      // Input list order never changes the result.
      final FamilyTree reversed = build(reverse: true);
      expect(_resolve(reversed, 'a', 'b'), resolution);
    });

    test('retracting one confirmed parent keeps the refined type on the remaining generic proof then falls back to declaration-only when no shared parent remains', () {
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 'a',
        relativeId: 'b',
        relation: ClaimRelation.fullBrother,
      );
      final FamilyTree full = testTree(
        id: 'refine-retract',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('m', sex: PersonSex.female, name: 'الأم'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'a'),
          motherLink('m', 'a'),
          fatherLink('f', 'b'),
          motherLink('m', 'b'),
        ],
        claims: <RelationClaim>[claim],
      );
      expect(full.claims.single.status, ClaimStatus.verified);
      final KinshipResolution proven = _resolve(full, 'a', 'b');
      expect(proven.meanings, hasLength(1));
      expect(proven.primary.code, RelationCode.fullBrother);
      expect(proven.primary.evidence, isA<SiblingEvidence>());
      expect(
        (proven.primary.evidence! as SiblingEvidence).kind,
        SiblingKind.full,
      );
      expect(proven.primary.claims.single.status, ClaimStatus.verified);

      // Removing the mother link from one side leaves a shared father only:
      // the claim asks for confirmation but still refines the generic proof.
      final FamilyTree oneParent = acceptedTree(
        full.tryRemoveParentLink(motherLink('m', 'b')),
      );
      expect(oneParent.claims.single.status, ClaimStatus.needsConfirmation);
      final KinshipResolution genericProof = _resolve(oneParent, 'a', 'b');
      expect(genericProof.meanings, hasLength(1));
      expect(genericProof.primary.code, RelationCode.fullBrother);
      expect(genericProof.primary.evidence, isA<SiblingEvidence>());
      final SiblingEvidence siblingEvidence =
          genericProof.primary.evidence! as SiblingEvidence;
      expect(siblingEvidence.kind, SiblingKind.unspecified);
      expect(siblingEvidence.sharedParentIds, <PersonId>[PersonId('f')]);
      expect(genericProof.primary.evidenceCount, 1);
      expect(
        genericProof.primary.claims.single.status,
        ClaimStatus.needsConfirmation,
      );
      expect(genericProof.additionalRelationCount, 0);
      expect(genericProof.explanations.single.code, RelationCode.fullBrother);
      expect(genericProof.explanations.single.isClaimOnly, isFalse);

      // Removing the remaining shared father leaves no sibling proof: the
      // claim stays visible only as a declaration with no invented path.
      final FamilyTree noShared = acceptedTree(
        oneParent.tryRemoveParentLink(fatherLink('f', 'a')),
      );
      expect(noShared.claims.single.status, ClaimStatus.needsConfirmation);
      final KinshipResolution declarationOnly = _resolve(noShared, 'a', 'b');
      expect(declarationOnly.meanings, hasLength(1));
      expect(declarationOnly.primary.code, RelationCode.fullBrother);
      expect(declarationOnly.primary.evidence, isA<ClaimEvidence>());
      final ClaimEvidence remainingEvidence =
          declarationOnly.primary.evidence! as ClaimEvidence;
      expect(remainingEvidence.claim.status, ClaimStatus.needsConfirmation);
      expect(declarationOnly.primary.claims, hasLength(1));
      expect(declarationOnly.additionalRelationCount, 0);
      expect(declarationOnly.explanations.single.isClaimOnly, isTrue);
      expect(declarationOnly.explanations.single.steps, isEmpty);
    });
  });
}
