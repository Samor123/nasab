import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/rules/claim_rules.dart';

import '../../support/kinship_builders.dart';

const ClaimRules _rules = ClaimRules();

RelationClaim _claim(
  String id,
  String subject,
  String relative,
  ClaimRelation relation,
) =>
    testClaim(id, subjectId: subject, relativeId: relative, relation: relation);

ClaimAssessment _assess(FamilyTree tree, RelationClaim claim) =>
    _rules.assess(tree: tree, claim: claim);

void main() {
  group('claim relation codes', () {
    test('maps every claim relation to its distinct stable meaning code', () {
      const Map<ClaimRelation, RelationCode> expected =
          <ClaimRelation, RelationCode>{
            ClaimRelation.fullBrother: RelationCode.fullBrother,
            ClaimRelation.fullSister: RelationCode.fullSister,
            ClaimRelation.fullSiblingUnspecified:
                RelationCode.fullSiblingUnspecified,
            ClaimRelation.paternalBrother: RelationCode.paternalBrother,
            ClaimRelation.paternalSister: RelationCode.paternalSister,
            ClaimRelation.paternalSiblingUnspecified:
                RelationCode.paternalSiblingUnspecified,
            ClaimRelation.maternalBrother: RelationCode.maternalBrother,
            ClaimRelation.maternalSister: RelationCode.maternalSister,
            ClaimRelation.maternalSiblingUnspecified:
                RelationCode.maternalSiblingUnspecified,
            ClaimRelation.brotherUnspecified: RelationCode.brotherUnspecified,
            ClaimRelation.sisterUnspecified: RelationCode.sisterUnspecified,
            ClaimRelation.siblingUnspecified: RelationCode.siblingUnspecified,
            ClaimRelation.paternalUncle: RelationCode.paternalUncle,
            ClaimRelation.paternalAunt: RelationCode.paternalAunt,
            ClaimRelation.fatherSiblingUnspecified:
                RelationCode.fatherSiblingUnspecified,
            ClaimRelation.maternalUncle: RelationCode.maternalUncle,
            ClaimRelation.maternalAunt: RelationCode.maternalAunt,
            ClaimRelation.motherSiblingUnspecified:
                RelationCode.motherSiblingUnspecified,
          };
      expect(expected, hasLength(ClaimRelation.values.length));
      final Set<RelationCode> codes = <RelationCode>{};
      for (final ClaimRelation relation in ClaimRelation.values) {
        final RelationCode code = ClaimRules.codeFor(relation);
        expect(code, expected[relation], reason: relation.name);
        expect(codes.add(code), isTrue, reason: 'unique ${code.code}');
      }
    });
  });

  group('sibling claim assessment', () {
    late FamilyTree fullTree;
    late FamilyTree paternalTree;
    late FamilyTree maternalTree;
    late FamilyTree incompleteTree;
    late FamilyTree unrelatedTree;

    setUpAll(() {
      fullTree = testTree(
        id: 'full',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('f', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'a'),
          motherLink('m', 'a'),
          fatherLink('f', 'b'),
          motherLink('m', 'b'),
        ],
      );
      paternalTree = testTree(
        id: 'paternal',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('f', sex: PersonSex.male),
          testPerson('m1', sex: PersonSex.female),
          testPerson('m2', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'a'),
          motherLink('m1', 'a'),
          fatherLink('f', 'b'),
          motherLink('m2', 'b'),
        ],
      );
      maternalTree = testTree(
        id: 'maternal',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
          testPerson('f1', sex: PersonSex.male),
          testPerson('f2', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f1', 'a'),
          motherLink('m', 'a'),
          fatherLink('f2', 'b'),
          motherLink('m', 'b'),
        ],
      );
      incompleteTree = testTree(
        id: 'incomplete',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('f', sex: PersonSex.male),
          testPerson('m1', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'a'),
          motherLink('m1', 'a'),
          fatherLink('f', 'b'),
        ],
      );
      unrelatedTree = testTree(
        id: 'unrelated',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('f1', sex: PersonSex.male),
          testPerson('f2', sex: PersonSex.male),
          testPerson('m1', sex: PersonSex.female),
          testPerson('m2', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f1', 'a'),
          motherLink('m1', 'a'),
          fatherLink('f2', 'b'),
          motherLink('m2', 'b'),
        ],
      );
    });

    test(
      'confirmed full siblings verify a full claim and merge generic ones',
      () {
        final ClaimAssessment full = _assess(
          fullTree,
          _claim('c1', 'a', 'b', ClaimRelation.fullBrother),
        );
        expect(full.claim.status, ClaimStatus.verified);
        expect(full.supportingCode, RelationCode.fullBrother);
        expect(full.hasConflict, isFalse);

        final ClaimAssessment generic = _assess(
          fullTree,
          _claim('c2', 'a', 'b', ClaimRelation.brotherUnspecified),
        );
        expect(generic.claim.status, ClaimStatus.verified);
        expect(generic.supportingCode, RelationCode.fullBrother);

        final ClaimAssessment genericSex = _assess(
          fullTree,
          _claim('c3', 'a', 'b', ClaimRelation.fullSiblingUnspecified),
        );
        expect(genericSex.claim.status, ClaimStatus.verified);
        expect(genericSex.supportingCode, RelationCode.fullBrother);

        final ClaimAssessment wrongKind = _assess(
          fullTree,
          _claim('c4', 'a', 'b', ClaimRelation.paternalBrother),
        );
        expect(wrongKind.claim.status, ClaimStatus.underReview);
        expect(wrongKind.hasConflict, isTrue);
        expect(wrongKind.supportingCode, isNull);
      },
    );

    test('confirmed different mothers conflict with a full claim', () {
      final ClaimAssessment full = _assess(
        paternalTree,
        _claim('c1', 'a', 'b', ClaimRelation.fullBrother),
      );
      expect(full.claim.status, ClaimStatus.underReview);
      expect(full.hasConflict, isTrue);
      expect(full.supportingCode, isNull);

      final ClaimAssessment paternal = _assess(
        paternalTree,
        _claim('c2', 'a', 'b', ClaimRelation.paternalBrother),
      );
      expect(paternal.claim.status, ClaimStatus.verified);
      expect(paternal.supportingCode, RelationCode.paternalBrother);
      expect(paternal.hasConflict, isFalse);

      final ClaimAssessment maternal = _assess(
        paternalTree,
        _claim('c3', 'a', 'b', ClaimRelation.maternalBrother),
      );
      expect(maternal.claim.status, ClaimStatus.underReview);
      expect(maternal.hasConflict, isTrue);
    });

    test(
      'confirmed different fathers conflict with full and paternal claims',
      () {
        final ClaimAssessment full = _assess(
          maternalTree,
          _claim('c1', 'a', 'b', ClaimRelation.fullBrother),
        );
        expect(full.claim.status, ClaimStatus.underReview);
        expect(full.hasConflict, isTrue);

        final ClaimAssessment maternal = _assess(
          maternalTree,
          _claim('c2', 'a', 'b', ClaimRelation.maternalBrother),
        );
        expect(maternal.claim.status, ClaimStatus.verified);
        expect(maternal.supportingCode, RelationCode.maternalBrother);

        final ClaimAssessment paternal = _assess(
          maternalTree,
          _claim('c3', 'a', 'b', ClaimRelation.paternalBrother),
        );
        expect(paternal.claim.status, ClaimStatus.underReview);
        expect(paternal.hasConflict, isTrue);
      },
    );

    test(
      'missing second parent keeps specific claims declared, not guessed',
      () {
        final ClaimAssessment full = _assess(
          incompleteTree,
          _claim('c1', 'a', 'b', ClaimRelation.fullBrother),
        );
        expect(full.claim.status, ClaimStatus.declared);
        expect(full.hasConflict, isFalse);
        expect(full.supportingCode, isNull);

        final ClaimAssessment paternal = _assess(
          incompleteTree,
          _claim('c2', 'a', 'b', ClaimRelation.paternalBrother),
        );
        expect(paternal.claim.status, ClaimStatus.declared);
        expect(paternal.hasConflict, isFalse);
        expect(paternal.supportingCode, isNull);

        final ClaimAssessment generic = _assess(
          incompleteTree,
          _claim('c3', 'a', 'b', ClaimRelation.brotherUnspecified),
        );
        expect(generic.claim.status, ClaimStatus.verified);
        expect(generic.supportingCode, RelationCode.brotherUnspecified);
      },
    );

    test(
      'contradicting parents and recorded target sex put claims under review',
      () {
        final ClaimAssessment full = _assess(
          unrelatedTree,
          _claim('c1', 'a', 'b', ClaimRelation.fullBrother),
        );
        expect(full.claim.status, ClaimStatus.underReview);
        expect(full.hasConflict, isTrue);

        final ClaimAssessment generic = _assess(
          unrelatedTree,
          _claim('c2', 'a', 'b', ClaimRelation.brotherUnspecified),
        );
        expect(generic.claim.status, ClaimStatus.declared);
        expect(generic.hasConflict, isFalse);

        final FamilyTree sisterRecorded = testTree(
          id: 'sex-conflict',
          people: <Person>[
            testPerson('a', sex: PersonSex.male),
            testPerson('b', sex: PersonSex.female),
            testPerson('f', sex: PersonSex.male),
            testPerson('m', sex: PersonSex.female),
          ],
          parentLinks: <ParentLink>[
            fatherLink('f', 'a'),
            motherLink('m', 'a'),
            fatherLink('f', 'b'),
            motherLink('m', 'b'),
          ],
        );
        final ClaimAssessment sexConflict = _assess(
          sisterRecorded,
          _claim('c3', 'a', 'b', ClaimRelation.fullBrother),
        );
        expect(sexConflict.claim.status, ClaimStatus.underReview);
        expect(sexConflict.hasConflict, isTrue);
        expect(sexConflict.supportingCode, isNull);

        final ClaimAssessment correctSex = _assess(
          sisterRecorded,
          _claim('c4', 'a', 'b', ClaimRelation.fullSister),
        );
        expect(correctSex.claim.status, ClaimStatus.verified);
        expect(correctSex.supportingCode, RelationCode.fullSister);
      },
    );
  });

  group('uncle and aunt claim assessment', () {
    late FamilyTree tree;
    late FamilyTree beforeMotherTree;

    setUpAll(() {
      tree = testTree(
        id: 'uncles',
        people: <Person>[
          testPerson('s', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
          testPerson('mu', sex: PersonSex.male),
          testPerson('ma', sex: PersonSex.female),
          testPerson('gf', sex: PersonSex.male),
          testPerson('gm', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          motherLink('m', 's'),
          fatherLink('gf', 'm'),
          motherLink('gm', 'm'),
          fatherLink('gf', 'mu'),
          motherLink('gm', 'mu'),
          fatherLink('gf', 'ma'),
          motherLink('gm', 'ma'),
        ],
      );
      beforeMotherTree = testTree(
        id: 'before-mother',
        people: <Person>[
          testPerson('s', sex: PersonSex.male),
          testPerson('mu', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
        ],
      );
    });

    test('confirmed maternal uncle verifies exact and generic claims', () {
      final ClaimAssessment exact = _assess(
        tree,
        _claim('c1', 's', 'mu', ClaimRelation.maternalUncle),
      );
      expect(exact.claim.status, ClaimStatus.verified);
      expect(exact.supportingCode, RelationCode.maternalUncle);
      expect(exact.hasConflict, isFalse);

      final ClaimAssessment generic = _assess(
        tree,
        _claim('c2', 's', 'mu', ClaimRelation.motherSiblingUnspecified),
      );
      expect(generic.claim.status, ClaimStatus.verified);
      expect(generic.supportingCode, RelationCode.maternalUncle);

      final ClaimAssessment aunt = _assess(
        tree,
        _claim('c3', 's', 'ma', ClaimRelation.maternalAunt),
      );
      expect(aunt.claim.status, ClaimStatus.verified);
      expect(aunt.supportingCode, RelationCode.maternalAunt);
    });

    test(
      'unsupported side stays a declaration; conflicting sex needs review',
      () {
        final ClaimAssessment unsupported = _assess(
          tree,
          _claim('c1', 's', 'mu', ClaimRelation.paternalUncle),
        );
        expect(unsupported.claim.status, ClaimStatus.declared);
        expect(unsupported.hasConflict, isFalse);
        expect(unsupported.supportingCode, isNull);

        final ClaimAssessment sexConflict = _assess(
          tree,
          _claim('c2', 's', 'mu', ClaimRelation.maternalAunt),
        );
        expect(sexConflict.claim.status, ClaimStatus.underReview);
        expect(sexConflict.hasConflict, isTrue);
        expect(sexConflict.supportingCode, isNull);
      },
    );

    test('claim without registered mother never invents proof', () {
      final ClaimAssessment assessment = _assess(
        beforeMotherTree,
        _claim('c1', 's', 'mu', ClaimRelation.maternalUncle),
      );
      expect(assessment.claim.status, ClaimStatus.declared);
      expect(assessment.hasConflict, isFalse);
      expect(assessment.supportingCode, isNull);
      expect(beforeMotherTree.people, hasLength(3));
      expect(beforeMotherTree.parentLinks, isEmpty);
    });

    test('supportingCodeFor picks only a satisfying derived code', () {
      expect(
        ClaimRules.supportingCodeFor(
          _claim('c1', 's', 'mu', ClaimRelation.brotherUnspecified),
          <RelationCode>[RelationCode.fullBrother, RelationCode.paternalUncle],
        ),
        RelationCode.fullBrother,
      );
      expect(
        ClaimRules.supportingCodeFor(
          _claim('c2', 's', 'mu', ClaimRelation.fatherSiblingUnspecified),
          <RelationCode>[
            RelationCode.maternalUncle,
            RelationCode.paternalUncle,
          ],
        ),
        RelationCode.paternalUncle,
      );
      expect(
        ClaimRules.supportingCodeFor(
          _claim('c3', 's', 'mu', ClaimRelation.maternalUncle),
          <RelationCode>[RelationCode.paternalUncle, RelationCode.undetermined],
        ),
        isNull,
      );
    });
  });

  group('claim lifecycle and tree reconciliation', () {
    test('moves declared to verified, back to needsConfirmation and through confirmation', () {
      FamilyTree tree = testTree(
        id: 'life',
        people: <Person>[
          testPerson('s', sex: PersonSex.male),
          testPerson('mu', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
          testPerson('gf', sex: PersonSex.male),
          testPerson('gm', sex: PersonSex.female),
        ],
      );
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 's',
        relativeId: 'mu',
        relation: ClaimRelation.maternalUncle,
        source: ClaimSource.imported,
      );
      tree = acceptedTree(tree.tryAddClaim(claim));
      expect(tree.claimById(ClaimId('c1'))!.status, ClaimStatus.declared);

      tree = acceptedTree(tree.tryAddParentLink(motherLink('m', 's')));
      expect(tree.claimById(ClaimId('c1'))!.status, ClaimStatus.declared);

      for (final ParentLink link in <ParentLink>[
        fatherLink('gf', 'm'),
        motherLink('gm', 'm'),
        fatherLink('gf', 'mu'),
        motherLink('gm', 'mu'),
      ]) {
        tree = acceptedTree(tree.tryAddParentLink(link));
      }
      expect(tree.claimById(ClaimId('c1'))!.status, ClaimStatus.verified);

      final FamilyTree verified = tree;
      final ParentLink motherToChild = motherLink('m', 's');
      tree = acceptedTree(verified.tryRemoveParentLink(motherToChild));
      expect(
        tree.claimById(ClaimId('c1'))!.status,
        ClaimStatus.needsConfirmation,
      );
      expect(tree.claimById(ClaimId('c1'))!.source, ClaimSource.imported);
      expect(
        tree.claimById(ClaimId('c1'))!.relation,
        ClaimRelation.maternalUncle,
      );

      final FamilyTree awaiting = tree;
      tree = acceptedTree(awaiting.tryConfirmClaim(ClaimId('c1')));
      expect(tree.claimById(ClaimId('c1'))!.status, ClaimStatus.declared);

      final FamilyTree confirmed = tree;
      tree = acceptedTree(confirmed.tryAddParentLink(motherToChild));
      expect(tree.claimById(ClaimId('c1'))!.status, ClaimStatus.verified);

      final FamilyTree restored = tree;
      tree = acceptedTree(restored.tryWithdrawClaim(ClaimId('c1')));
      expect(tree.claims, isEmpty);

      // Every earlier immutable state remains intact (undo of each choice).
      expect(verified.claimById(ClaimId('c1'))!.status, ClaimStatus.verified);
      expect(
        awaiting.claimById(ClaimId('c1'))!.status,
        ClaimStatus.needsConfirmation,
      );
      expect(confirmed.claimById(ClaimId('c1'))!.status, ClaimStatus.declared);
      expect(restored.claimById(ClaimId('c1'))!.status, ClaimStatus.verified);
    });

    test('confirming a conflicting claim keeps it under review', () {
      FamilyTree tree = testTree(
        id: 'conflict-confirm',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('fa', sex: PersonSex.male),
          testPerson('fb', sex: PersonSex.male),
          testPerson('ma', sex: PersonSex.female),
          testPerson('mb', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('fa', 'a'),
          motherLink('ma', 'a'),
          fatherLink('fb', 'b'),
          motherLink('mb', 'b'),
        ],
        claims: <RelationClaim>[
          _claim('c1', 'a', 'b', ClaimRelation.fullBrother),
        ],
      );
      expect(tree.claims.single.status, ClaimStatus.underReview);
      final FamilyTree confirmed = acceptedTree(
        tree.tryConfirmClaim(ClaimId('c1')),
      );
      expect(confirmed.claims.single.status, ClaimStatus.underReview);
    });

    test('fromParts reconciles stored statuses against actual facts', () {
      final FamilyTree unsupported = testTree(
        id: 'stored-verified',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullBrother,
            status: ClaimStatus.verified,
          ),
        ],
      );
      expect(unsupported.claims.single.status, ClaimStatus.needsConfirmation);

      final FamilyTree stillNeedsConfirmation = testTree(
        id: 'stored-confirm',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullBrother,
            status: ClaimStatus.needsConfirmation,
          ),
        ],
      );
      expect(
        stillNeedsConfirmation.claims.single.status,
        ClaimStatus.needsConfirmation,
      );

      final FamilyTree resolvedReview = testTree(
        id: 'stored-review',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullBrother,
            status: ClaimStatus.underReview,
          ),
        ],
      );
      expect(resolvedReview.claims.single.status, ClaimStatus.declared);
    });
  });

  group('claim evidence and meaning sources', () {
    test('ClaimEvidence is a value over the claim', () {
      final RelationClaim claim = _claim(
        'c1',
        'a',
        'b',
        ClaimRelation.maternalUncle,
      );
      final ClaimEvidence evidence = ClaimEvidence(claim: claim);
      expect(evidence, ClaimEvidence(claim: claim));
      expect(evidence.hashCode, ClaimEvidence(claim: claim).hashCode);
      expect(evidence.claim, claim);
      expect(evidence.toString(), contains('ClaimEvidence'));
      expect(evidence, isA<RelationEvidence>());
    });

    test('RelationMeaning retains sorted unique claim sources and rejects incomplete proof', () {
      final RelationClaim first = _claim(
        'c2',
        'a',
        'b',
        ClaimRelation.fullBrother,
      );
      final RelationClaim second = _claim(
        'c1',
        'a',
        'b',
        ClaimRelation.brotherUnspecified,
      );
      final RelationMeaning meaning = RelationMeaning.proven(
        code: RelationCode.fullBrother,
        evidence: ClaimEvidence(claim: first),
        claims: <RelationClaim>[first, second],
      );
      expect(meaning.claims, <RelationClaim>[second, first]);
      expect(meaning.hasClaimSources, isTrue);
      expect(() => meaning.claims.add(first), throwsUnsupportedError);

      final RelationClaim third = _claim(
        'c0',
        'a',
        'b',
        ClaimRelation.brotherUnspecified,
      );
      final RelationMeaning merged = meaning.withClaim(third);
      expect(
        merged.claims.map((RelationClaim claim) => claim.id.value),
        <String>['c0', 'c1', 'c2'],
      );
      expect(merged.withClaim(second).claims, hasLength(3));
      expect(merged, isNot(meaning));

      const RelationMeaning incomplete = RelationMeaning.searchIncomplete();
      expect(incomplete.code, RelationCode.searchIncomplete);
      expect(incomplete.evidence, isNull);
      expect(incomplete.claims, isEmpty);
      expect(
        () => RelationMeaning.proven(
          code: RelationCode.searchIncomplete,
          evidence: ClaimEvidence(claim: first),
        ),
        throwsArgumentError,
      );
      expect(
        () => const RelationMeaning.undetermined().withClaim(first),
        throwsStateError,
      );
    });
  });
}
