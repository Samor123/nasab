import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/evidence_merger.dart';

import '../../../support/kinship_builders.dart';

LineageStep _up(ParentLink link) =>
    LineageStep(link: link, direction: LineageStepDirection.toParent);

void main() {
  group('EvidenceMerger', () {
    test('merges repeated meanings of one code and keeps canonical distinct proofs', () {
      final LineagePathEvidence fatherPath = LineagePathEvidence(
        steps: <LineageStep>[
          _up(fatherLink('f', 'c')),
          _up(fatherLink('gf', 'f')),
        ],
      );
      final LineagePathEvidence motherPath = LineagePathEvidence(
        steps: <LineageStep>[
          _up(fatherLink('f', 'c')),
          _up(motherLink('gm', 'f')),
        ],
      );
      final RelationMeaning first = RelationMeaning.proven(
        code: RelationCode.paternalGrandfather,
        evidence: fatherPath,
      );
      final RelationMeaning second = RelationMeaning.proven(
        code: RelationCode.paternalGrandfather,
        evidence: motherPath,
      );
      final RelationMeaning duplicate = RelationMeaning.proven(
        code: RelationCode.paternalGrandfather,
        evidence: motherPath,
      );
      final RelationMeaning other = RelationMeaning.proven(
        code: RelationCode.father,
        evidence: DirectLineageEvidence(
          link: fatherLink('f', 'c'),
          direction: LineageDirection.targetIsParentOfCenter,
        ),
      );

      const EvidenceMerger merger = EvidenceMerger();
      final List<RelationMeaning> merged = merger.merge(<RelationMeaning>[
        second,
        other,
        first,
        duplicate,
      ]);

      expect(merged.map((RelationMeaning m) => m.code).toList(), <RelationCode>[
        RelationCode.father,
        RelationCode.paternalGrandfather,
      ]);
      final RelationMeaning grandfather = merged.last;
      expect(grandfather.evidenceCount, 2);
      expect(grandfather.evidences, <RelationEvidence>[fatherPath, motherPath]);
      expect(grandfather.evidence, fatherPath);
      expect(merged.first.evidenceCount, 1);
      expect(() => merged.add(other), throwsUnsupportedError);
      expect(
        () => grandfather.evidences.add(motherPath),
        throwsUnsupportedError,
      );
    });

    test(
      'merges claim sources sorted by id without repeating the derived proof',
      () {
        final RelationClaim claimB = testClaim(
          'c2',
          subjectId: 'c',
          relativeId: 'u',
          relation: ClaimRelation.paternalUncle,
          status: ClaimStatus.verified,
        );
        final RelationClaim claimA = testClaim(
          'c1',
          subjectId: 'c',
          relativeId: 'u',
          relation: ClaimRelation.fatherSiblingUnspecified,
          status: ClaimStatus.verified,
        );
        final LineagePathEvidence path = LineagePathEvidence(
          steps: <LineageStep>[
            _up(fatherLink('f', 'c')),
            _up(fatherLink('gf', 'f')),
          ],
        );
        final RelationMeaning derived = RelationMeaning.proven(
          code: RelationCode.paternalUncle,
          evidence: path,
          claims: <RelationClaim>[claimA],
        );
        final RelationMeaning claimOnly = RelationMeaning.proven(
          code: RelationCode.paternalUncle,
          evidence: ClaimEvidence(claim: claimB),
          claims: <RelationClaim>[claimB],
        );

        final List<RelationMeaning> merged = const EvidenceMerger().merge(
          <RelationMeaning>[claimOnly, derived],
        );
        expect(merged, hasLength(1));
        final RelationMeaning meaning = merged.single;
        expect(meaning.code, RelationCode.paternalUncle);
        expect(meaning.evidences, <RelationEvidence>[path]);
        expect(meaning.evidence, path);
        expect(meaning.evidenceCount, 1);
        expect(meaning.claims, <RelationClaim>[claimA, claimB]);
        expect(meaning.hasClaimSources, isTrue);
      },
    );

    test(
      'keeps declaration-only evidence only when no confirmed proof exists',
      () {
        final RelationClaim claimB = testClaim(
          'c2',
          subjectId: 'c',
          relativeId: 'u',
          relation: ClaimRelation.maternalUncle,
        );
        final RelationClaim claimA = testClaim(
          'c1',
          subjectId: 'c',
          relativeId: 'u',
          relation: ClaimRelation.maternalUncle,
        );
        final RelationMeaning first = RelationMeaning.proven(
          code: RelationCode.maternalUncle,
          evidence: ClaimEvidence(claim: claimB),
          claims: <RelationClaim>[claimB],
        );
        final RelationMeaning second = RelationMeaning.proven(
          code: RelationCode.maternalUncle,
          evidence: ClaimEvidence(claim: claimA),
          claims: <RelationClaim>[claimA],
        );

        final List<RelationMeaning> merged = const EvidenceMerger().merge(
          <RelationMeaning>[first, second],
        );
        expect(merged, hasLength(1));
        final RelationMeaning meaning = merged.single;
        expect(meaning.evidences, hasLength(2));
        expect(
          meaning.evidences.every((RelationEvidence e) => e is ClaimEvidence),
          isTrue,
        );
        expect(meaning.claims, <RelationClaim>[claimA, claimB]);
        expect(meaning.evidenceCount, 2);
      },
    );

    test(
      'keeps special meanings unproven and never merges them with proofs',
      () {
        final RelationMeaning proven = RelationMeaning.proven(
          code: RelationCode.father,
          evidence: DirectLineageEvidence(
            link: fatherLink('f', 'c'),
            direction: LineageDirection.targetIsParentOfCenter,
          ),
        );
        final List<RelationMeaning> merged = const EvidenceMerger().merge(
          <RelationMeaning>[
            const RelationMeaning.undetermined(),
            const RelationMeaning.undetermined(),
            const RelationMeaning.searchIncomplete(),
            proven,
          ],
        );
        expect(
          merged.map((RelationMeaning m) => m.code).toList(),
          <RelationCode>[
            RelationCode.father,
            RelationCode.searchIncomplete,
            RelationCode.undetermined,
          ],
        );
        expect(merged[0].isProven, isTrue);
        expect(merged[1].isProven, isFalse);
        expect(merged[2].isProven, isFalse);
      },
    );

    test('merge is idempotent and independent of input order', () {
      final RelationEvidence direct = DirectLineageEvidence(
        link: fatherLink('f', 'c'),
        direction: LineageDirection.targetIsParentOfCenter,
      );
      final RelationEvidence path = LineagePathEvidence(
        steps: <LineageStep>[
          _up(fatherLink('f', 'c')),
          _up(fatherLink('gf', 'f')),
        ],
      );
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 'c',
        relativeId: 'gf',
        relation: ClaimRelation.paternalUncle,
      );
      final List<RelationMeaning> candidates = <RelationMeaning>[
        RelationMeaning.proven(code: RelationCode.father, evidence: direct),
        RelationMeaning.proven(
          code: RelationCode.paternalGrandfather,
          evidence: path,
        ),
        RelationMeaning.proven(
          code: RelationCode.paternalGrandfather,
          evidence: path,
        ),
        RelationMeaning.proven(
          code: RelationCode.paternalUncle,
          evidence: ClaimEvidence(claim: claim),
          claims: <RelationClaim>[claim],
        ),
      ];
      const EvidenceMerger merger = EvidenceMerger();
      final List<RelationMeaning> forward = merger.merge(candidates);
      final List<RelationMeaning> reversed = merger.merge(candidates.reversed);
      expect(forward, reversed);
      expect(merger.merge(forward), forward);
    });

    test('compareRelationEvidence orders evidence kinds and records deterministically', () {
      final DirectLineageEvidence direct = DirectLineageEvidence(
        link: fatherLink('f', 'c'),
        direction: LineageDirection.targetIsParentOfCenter,
      );
      final LineagePathEvidence path = LineagePathEvidence(
        steps: <LineageStep>[
          _up(fatherLink('f', 'c')),
          _up(fatherLink('gf', 'f')),
        ],
      );
      final SpouseEvidence spouse = SpouseEvidence(
        union: testUnion('u1', 'c', 'w'),
      );
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 'c',
        relativeId: 'w',
        relation: ClaimRelation.maternalUncle,
      );
      final RelationEvidence claimEvidence = ClaimEvidence(claim: claim);

      expect(compareRelationEvidence(direct, direct), 0);
      expect(compareRelationEvidence(direct, path), lessThan(0));
      expect(compareRelationEvidence(path, spouse), lessThan(0));
      expect(compareRelationEvidence(spouse, claimEvidence), lessThan(0));
      expect(
        compareRelationEvidence(
          RelationEvidencePair.first,
          RelationEvidencePair.second,
        ),
        lessThan(0),
      );

      final List<RelationEvidence> sorted =
          EvidenceMerger.sortedUniqueEvidences(<RelationEvidence>[
            claimEvidence,
            spouse,
            path,
            direct,
            direct,
            spouse,
          ]);
      expect(sorted, <RelationEvidence>[direct, path, spouse, claimEvidence]);
    });
  });
}

/// Two direct evidences with different directions to prove record ordering.
abstract final class RelationEvidencePair {
  static final RelationEvidence first = DirectLineageEvidence(
    link: fatherLink('p1', 'c'),
    direction: LineageDirection.targetIsParentOfCenter,
  );
  static final RelationEvidence second = DirectLineageEvidence(
    link: fatherLink('p2', 'c'),
    direction: LineageDirection.targetIsParentOfCenter,
  );
}
