import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/validation/graph_validator.dart';

import '../../support/kinship_builders.dart';

KinshipResolution _resolve(FamilyTree tree, String centerId, String targetId) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

FamilyTree _verifiedK05Tree() {
  FamilyTree tree = testTree(
    id: 'k05',
    people: <Person>[
      testPerson('ahmad', sex: PersonSex.male, name: 'أحمد'),
      testPerson('saeed', sex: PersonSex.male, name: 'سعيد'),
    ],
  );
  tree = acceptedTree(
    tree.tryAddClaim(
      testClaim(
        'c1',
        subjectId: 'ahmad',
        relativeId: 'saeed',
        relation: ClaimRelation.maternalUncle,
      ),
    ),
  );
  tree = acceptedTree(
    tree.tryAddPerson(
      testPerson('mother', sex: PersonSex.female, name: 'أم أحمد'),
    ),
  );
  tree = acceptedTree(tree.tryAddParentLink(motherLink('mother', 'ahmad')));
  tree = acceptedTree(
    tree.tryAddPerson(testPerson('gf', sex: PersonSex.male, name: 'جد')),
  );
  tree = acceptedTree(
    tree.tryAddPerson(testPerson('gm', sex: PersonSex.female, name: 'جدة')),
  );
  for (final ParentLink link in <ParentLink>[
    fatherLink('gf', 'mother'),
    motherLink('gm', 'mother'),
    fatherLink('gf', 'saeed'),
    motherLink('gm', 'saeed'),
  ]) {
    tree = acceptedTree(tree.tryAddParentLink(link));
  }
  return tree;
}

void main() {
  group('K05 incomplete maternal uncle claim before the mother exists', () {
    test('retains the claim without fake people, merges evidence and asks after retraction', () {
      FamilyTree tree = testTree(
        id: 'k05',
        people: <Person>[
          testPerson('ahmad', sex: PersonSex.male, name: 'أحمد'),
          testPerson('saeed', sex: PersonSex.male, name: 'سعيد'),
        ],
      );
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 'ahmad',
        relativeId: 'saeed',
        relation: ClaimRelation.maternalUncle,
        source: ClaimSource.userEntered,
      );
      tree = acceptedTree(tree.tryAddClaim(claim));

      // The claim invents no mother, no shared unknown parent and no link.
      expect(tree.people, hasLength(2));
      expect(tree.parentLinks, isEmpty);
      expect(tree.unions, isEmpty);
      expect(tree.claims.single.status, ClaimStatus.declared);

      final KinshipResolution beforeMother = _resolve(tree, 'ahmad', 'saeed');
      expect(beforeMother.isComplete, isTrue);
      expect(beforeMother.meanings, hasLength(1));
      expect(beforeMother.primaryCode, RelationCode.maternalUncle);
      expect(beforeMother.primary.evidence, isA<ClaimEvidence>());
      expect(
        (beforeMother.primary.evidence! as ClaimEvidence).claim,
        tree.claims.single,
      );
      expect(beforeMother.primary.claims, <RelationClaim>[tree.claims.single]);
      expect(beforeMother.pendingClaims, isEmpty);
      expect(beforeMother.isUndetermined, isFalse);
      expect(
        beforeMother.meanings
            .where((RelationMeaning m) => m.code == RelationCode.maternalUncle)
            .length,
        1,
      );
      final FamilyTree beforeMotherTree = tree;

      // Registering the mother alone is not yet proof of her brother.
      tree = acceptedTree(
        tree.tryAddPerson(
          testPerson('mother', sex: PersonSex.female, name: 'أم أحمد'),
        ),
      );
      final ParentLink motherToAhmad = motherLink('mother', 'ahmad');
      tree = acceptedTree(tree.tryAddParentLink(motherToAhmad));
      expect(tree.claims.single.status, ClaimStatus.declared);
      expect(
        _resolve(tree, 'ahmad', 'saeed').primary.evidence,
        isA<ClaimEvidence>(),
      );

      tree = acceptedTree(
        tree.tryAddPerson(testPerson('gf', sex: PersonSex.male, name: 'جد')),
      );
      tree = acceptedTree(
        tree.tryAddPerson(testPerson('gm', sex: PersonSex.female, name: 'جدة')),
      );
      for (final ParentLink link in <ParentLink>[
        fatherLink('gf', 'mother'),
        motherLink('gm', 'mother'),
        fatherLink('gf', 'saeed'),
        motherLink('gm', 'saeed'),
      ]) {
        tree = acceptedTree(tree.tryAddParentLink(link));
      }

      // Evidence completed the claim: one meaning, derived proof retained and
      // the claim stays as its source instead of repeating a label.
      final FamilyTree verified = tree;
      expect(verified.claims.single.status, ClaimStatus.verified);
      final KinshipResolution afterEvidence = _resolve(
        verified,
        'ahmad',
        'saeed',
      );
      expect(afterEvidence.isComplete, isTrue);
      expect(afterEvidence.meanings, hasLength(1));
      expect(afterEvidence.primaryCode, RelationCode.maternalUncle);
      expect(afterEvidence.primary.evidence, isA<LineagePathEvidence>());
      expect(afterEvidence.primary.claims, hasLength(1));
      expect(afterEvidence.primary.claims.single.id, ClaimId('c1'));
      expect(
        afterEvidence.primary.claims.single.source,
        ClaimSource.userEntered,
      );
      expect(afterEvidence.pendingClaims, isEmpty);

      // Retracting the supporting mother link keeps the claim and asks for
      // confirmation instead of dropping it or inventing another path.
      final FamilyTree retracted = acceptedTree(
        verified.tryRemoveParentLink(motherToAhmad),
      );
      expect(retracted.claims.single.status, ClaimStatus.needsConfirmation);
      expect(retracted.people, hasLength(verified.people.length));
      expect(verified.parentLinks, contains(motherToAhmad));
      expect(verified.claims.single.status, ClaimStatus.verified);
      final KinshipResolution afterRetraction = _resolve(
        retracted,
        'ahmad',
        'saeed',
      );
      expect(afterRetraction.meanings, hasLength(1));
      expect(afterRetraction.primaryCode, RelationCode.maternalUncle);
      expect(afterRetraction.primary.evidence, isA<ClaimEvidence>());
      final ClaimEvidence remainingEvidence =
          afterRetraction.primary.evidence! as ClaimEvidence;
      expect(remainingEvidence.claim.status, ClaimStatus.needsConfirmation);
      expect(remainingEvidence.claim.source, ClaimSource.userEntered);

      // Confirming keeps it visible as a declaration.
      final FamilyTree confirmed = acceptedTree(
        retracted.tryConfirmClaim(ClaimId('c1')),
      );
      expect(confirmed.claims.single.status, ClaimStatus.declared);
      final KinshipResolution afterConfirm = _resolve(
        confirmed,
        'ahmad',
        'saeed',
      );
      expect(afterConfirm.meanings, hasLength(1));
      expect(afterConfirm.primaryCode, RelationCode.maternalUncle);
      expect(afterConfirm.primary.evidence, isA<ClaimEvidence>());
      expect(
        (afterConfirm.primary.evidence! as ClaimEvidence).claim.status,
        ClaimStatus.declared,
      );

      // Withdrawing removes only the claim; people stay.
      final FamilyTree withdrawn = acceptedTree(
        confirmed.tryWithdrawClaim(ClaimId('c1')),
      );
      expect(withdrawn.claims, isEmpty);
      expect(withdrawn.people, hasLength(confirmed.people.length));
      expect(_resolve(withdrawn, 'ahmad', 'saeed').isUndetermined, isTrue);

      // Restoring the evidence re-verifies the retained claim.
      final FamilyTree restored = acceptedTree(
        retracted.tryAddParentLink(motherToAhmad),
      );
      expect(restored.claims.single.status, ClaimStatus.verified);
      expect(
        _resolve(restored, 'ahmad', 'saeed').primary.evidence,
        isA<LineagePathEvidence>(),
      );

      // Every earlier immutable state still resolves exactly as before, so
      // each choice can be undone by returning to its previous tree.
      expect(
        _resolve(beforeMotherTree, 'ahmad', 'saeed').primary.evidence,
        isA<ClaimEvidence>(),
      );
      expect(
        _resolve(verified, 'ahmad', 'saeed').primary.evidence,
        isA<LineagePathEvidence>(),
      );
      expect(
        _resolve(retracted, 'ahmad', 'saeed').primary.evidence,
        isA<ClaimEvidence>(),
      );
      expect(
        _resolve(confirmed, 'ahmad', 'saeed').primary.evidence,
        isA<ClaimEvidence>(),
      );
      expect(_resolve(withdrawn, 'ahmad', 'saeed').isUndetermined, isTrue);

      // Rejections leave the tree untouched.
      final FamilyTreeRejected duplicate =
          verified.tryAddClaim(claim) as FamilyTreeRejected;
      expect(
        duplicate.issues.map((GraphIssue issue) => issue.code),
        containsAll(<GraphIssueCode>[
          GraphIssueCode.duplicateClaimId,
          GraphIssueCode.duplicateClaim,
        ]),
      );
      final FamilyTreeRejected unknownWithdraw =
          verified.tryWithdrawClaim(ClaimId('missing')) as FamilyTreeRejected;
      expect(unknownWithdraw.issues.single.code, GraphIssueCode.unknownClaim);
      expect(verified.claims, hasLength(1));
    });
  });

  group('K06 disputed full sibling claim, duplicate suspicion and merge', () {
    late FamilyTree initialTree;

    setUpAll(() {
      initialTree = testTree(
        id: 'k06',
        people: <Person>[
          testPerson('ahmad', sex: PersonSex.male, name: 'أحمد'),
          testPerson('khalid', sex: PersonSex.male, name: 'خالد'),
          testPerson('father', sex: PersonSex.male, name: 'الأب'),
          testPerson('mother1', sex: PersonSex.female, name: 'الأم الأولى'),
          testPerson('mother2', sex: PersonSex.female, name: 'الأم الثانية'),
          testPerson('omar', sex: PersonSex.male, name: 'عمر'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('father', 'ahmad'),
          motherLink('mother1', 'ahmad'),
          fatherLink('father', 'khalid'),
          motherLink('mother2', 'khalid'),
          fatherLink('ahmad', 'omar'),
        ],
      );
    });

    test('shows under review, keeps both sources, then verifies after merging the mothers', () {
      expect(
        _resolve(initialTree, 'ahmad', 'khalid').primaryCode,
        RelationCode.paternalBrother,
      );
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 'ahmad',
        relativeId: 'khalid',
        relation: ClaimRelation.fullBrother,
      );
      FamilyTree tree = acceptedTree(initialTree.tryAddClaim(claim));
      expect(tree.claims.single.status, ClaimStatus.underReview);
      expect(tree.people, hasLength(initialTree.people.length));

      final KinshipResolution underReview = _resolve(tree, 'ahmad', 'khalid');
      expect(underReview.meanings, hasLength(1));
      expect(underReview.primaryCode, RelationCode.paternalBrother);
      expect(underReview.primary.claims, isEmpty);
      expect(underReview.pendingClaims, <RelationClaim>[tree.claims.single]);
      expect(
        underReview.meanings.where(
          (RelationMeaning meaning) => meaning.code == RelationCode.fullBrother,
        ),
        isEmpty,
      );

      final DuplicateSuspicion suspicion = testSuspicion(
        's1',
        'mother1',
        'mother2',
      );
      tree = acceptedTree(tree.tryRaiseDuplicateSuspicion(suspicion));
      expect(tree.duplicateSuspicions, <DuplicateSuspicion>[suspicion]);
      expect(tree.suspicionsOf(PersonId('mother1')), <DuplicateSuspicion>[
        suspicion,
      ]);
      expect(tree.people, hasLength(initialTree.people.length));
      expect(tree.claims.single.status, ClaimStatus.underReview);
      expect(_resolve(tree, 'ahmad', 'khalid').pendingClaims, <RelationClaim>[
        tree.claims.single,
      ]);
      expect(
        _resolve(tree, 'ahmad', 'khalid').primaryCode,
        RelationCode.paternalBrother,
      );

      // An incorrect merge is rejected and changes nothing.
      final FamilyTreeRejected wrongMerge = tree.tryMergePeople(
        keepId: PersonId('mother1'),
        duplicateId: PersonId('father'),
      ) as FamilyTreeRejected;
      expect(
        wrongMerge.issues.map((GraphIssue issue) => issue.code),
        contains(GraphIssueCode.parentRoleAmbiguous),
      );
      expect(tree.claims.single.status, ClaimStatus.underReview);

      final FamilyTree beforeMerge = tree;
      tree = acceptedTree(
        tree.tryMergePeople(
          keepId: PersonId('mother1'),
          duplicateId: PersonId('mother2'),
        ),
      );
      expect(tree.duplicateSuspicions, isEmpty);
      expect(tree.claims.single.status, ClaimStatus.verified);
      expect(
        tree.people.map((Person person) => person.id.value).toSet(),
        <String>{'ahmad', 'khalid', 'father', 'mother1', 'omar'},
      );

      final KinshipResolution resolved = _resolve(tree, 'ahmad', 'khalid');
      expect(resolved.meanings, hasLength(1));
      expect(resolved.primaryCode, RelationCode.fullBrother);
      expect(resolved.primary.evidence, isA<SiblingEvidence>());
      expect(
        (resolved.primary.evidence! as SiblingEvidence).kind,
        SiblingKind.full,
      );
      expect(resolved.primary.claims, hasLength(1));
      expect(resolved.primary.claims.single.id, ClaimId('c1'));
      expect(resolved.primary.claims.single.status, ClaimStatus.verified);
      expect(resolved.pendingClaims, isEmpty);

      // The confirmed full-sibling evidence now also yields the uncle for
      // Omar through ordinary lineage, and the reverse view stays symmetric.
      expect(
        _resolve(tree, 'khalid', 'ahmad').primaryCode,
        RelationCode.fullBrother,
      );
      final KinshipResolution uncle = _resolve(tree, 'omar', 'khalid');
      expect(uncle.primaryCode, RelationCode.paternalUncle);
      expect(uncle.primary.evidence, isA<LineagePathEvidence>());

      // The earlier tree still holds the open review.
      expect(beforeMerge.claims.single.status, ClaimStatus.underReview);
      expect(beforeMerge.duplicateSuspicions, hasLength(1));
      expect(
        _resolve(beforeMerge, 'ahmad', 'khalid').pendingClaims,
        hasLength(1),
      );
      expect(
        _resolve(beforeMerge, 'ahmad', 'khalid').primaryCode,
        RelationCode.paternalBrother,
      );
    });

    test(
      'a disputed claim alone never creates an uncle or a sibling meaning',
      () {
        FamilyTree tree = testTree(
          id: 'k06-disputed-only',
          people: <Person>[
            testPerson('center', sex: PersonSex.male, name: 'المركز'),
            testPerson('claimed', sex: PersonSex.male, name: 'المدعى عليه'),
            testPerson('child', sex: PersonSex.male, name: 'الابن'),
            testPerson('cf', sex: PersonSex.male),
            testPerson('cm', sex: PersonSex.female),
            testPerson('df', sex: PersonSex.male),
            testPerson('dm', sex: PersonSex.female),
          ],
          parentLinks: <ParentLink>[
            fatherLink('cf', 'center'),
            motherLink('cm', 'center'),
            fatherLink('df', 'claimed'),
            motherLink('dm', 'claimed'),
            fatherLink('center', 'child'),
          ],
        );
        tree = acceptedTree(
          tree.tryAddClaim(
            testClaim(
              'c1',
              subjectId: 'center',
              relativeId: 'claimed',
              relation: ClaimRelation.fullBrother,
            ),
          ),
        );
        expect(tree.claims.single.status, ClaimStatus.underReview);
        final KinshipResolution centerView = _resolve(
          tree,
          'center',
          'claimed',
        );
        expect(centerView.primaryCode, RelationCode.undetermined);
        expect(centerView.pendingClaims, <RelationClaim>[tree.claims.single]);
        expect(
          centerView.meanings.where(
            (RelationMeaning m) => m.code == RelationCode.fullBrother,
          ),
          isEmpty,
        );

        final KinshipResolution childView = _resolve(tree, 'child', 'claimed');
        expect(childView.isUndetermined, isTrue);
        expect(childView.pendingClaims, isEmpty);
        expect(
          childView.meanings.where(
            (RelationMeaning m) => m.code == RelationCode.paternalUncle,
          ),
          isEmpty,
        );
      },
    );
  });

  group('claims isolation, no shared unknown people and determinism', () {
    test(
      'claims do not create shared unknown persons or transitive siblings',
      () {
        FamilyTree tree = testTree(
          id: 'no-unknown',
          people: <Person>[
            testPerson('center', sex: PersonSex.male, name: 'المركز'),
            testPerson('b1', sex: PersonSex.male, name: 'الأول'),
            testPerson('b2', sex: PersonSex.male, name: 'الثاني'),
          ],
        );
        tree = acceptedTree(
          tree.tryAddClaim(
            testClaim(
              'c1',
              subjectId: 'center',
              relativeId: 'b1',
              relation: ClaimRelation.brotherUnspecified,
            ),
          ),
        );
        tree = acceptedTree(
          tree.tryAddClaim(
            testClaim(
              'c2',
              subjectId: 'center',
              relativeId: 'b2',
              relation: ClaimRelation.brotherUnspecified,
            ),
          ),
        );
        expect(tree.people, hasLength(3));
        expect(tree.parentLinks, isEmpty);
        expect(
          tree.claims.every(
            (RelationClaim claim) => claim.status == ClaimStatus.declared,
          ),
          isTrue,
        );

        final KinshipResolution first = _resolve(tree, 'center', 'b1');
        expect(first.meanings, hasLength(1));
        expect(first.primaryCode, RelationCode.brotherUnspecified);
        expect(first.primary.evidence, isA<ClaimEvidence>());

        expect(
          _resolve(tree, 'center', 'b2').primaryCode,
          RelationCode.brotherUnspecified,
        );
        expect(_resolve(tree, 'b1', 'b2').isUndetermined, isTrue);
      },
    );

    test('same identifiers in another tree stay isolated from claims', () {
      final FamilyTree first = testTree(
        id: 'first',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male),
          testPerson('p2', sex: PersonSex.male),
        ],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'p1',
            relativeId: 'p2',
            relation: ClaimRelation.maternalUncle,
          ),
        ],
      );
      final FamilyTree second = testTree(
        id: 'second',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male),
          testPerson('p2', sex: PersonSex.male),
        ],
      );
      expect(
        _resolve(first, 'p1', 'p2').primaryCode,
        RelationCode.maternalUncle,
      );
      expect(_resolve(second, 'p1', 'p2').isUndetermined, isTrue);

      final FamilyTreeRejected foreign = second.tryAddClaim(
        testClaim(
          'c1',
          subjectId: 'p1',
          relativeId: 'ghost',
          relation: ClaimRelation.maternalUncle,
        ),
      ) as FamilyTreeRejected;
      expect(
        foreign.issues.map((GraphIssue issue) => issue.code),
        contains(GraphIssueCode.unknownPerson),
      );
      expect(second.claims, isEmpty);
    });

    test(
      'claim and evidence results are unchanged when input order is reversed',
      () {
        final FamilyTree original = _verifiedK05Tree();
        final FamilyTree reordered = FamilyTree.fromParts(
          id: original.id,
          name: original.name,
          ownerId: original.ownerId,
          people: original.people.reversed.toList(),
          parentLinks: original.parentLinks.reversed.toList(),
          unions: original.unions.reversed.toList(),
          claims: original.claims.reversed.toList(),
          duplicateSuspicions: original.duplicateSuspicions.reversed.toList(),
        );
        final KinshipEngine originalEngine = KinshipEngine(original);
        final KinshipEngine reorderedEngine = KinshipEngine(reordered);
        for (final Person center in original.people) {
          for (final Person target in original.people) {
            expect(
              reorderedEngine.resolve(centerId: center.id, targetId: target.id),
              originalEngine.resolve(centerId: center.id, targetId: target.id),
              reason: '${center.id.value} -> ${target.id.value}',
            );
          }
        }
        expect(reordered.claims.single.status, ClaimStatus.verified);
      },
    );
  });
}
