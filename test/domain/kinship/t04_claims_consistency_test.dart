import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';

import '../../support/kinship_builders.dart';

KinshipResolution _resolve(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target));

void main() {
  test('claim contradicting confirmed parent-child becomes underReview', () {
    final FamilyTree base = testTree(
      id: 'claim-parent-child',
      people: <Person>[
        testPerson('father', sex: PersonSex.male, name: 'الأب'),
        testPerson('son', sex: PersonSex.male, name: 'الابن'),
      ],
      parentLinks: <ParentLink>[fatherLink('father', 'son')],
    );
    final FamilyTree tree = acceptedTree(
      base.tryAddClaim(
        testClaim(
          'c1',
          subjectId: 'son',
          relativeId: 'father',
          relation: ClaimRelation.fullBrother,
        ),
      ),
    );
    final RelationClaim claim = tree.claims.single;
    expect(claim.status, ClaimStatus.underReview);
    final KinshipResolution resolution = _resolve(tree, 'son', 'father');
    expect(resolution.primaryCode, RelationCode.father);
    expect(
      resolution.meanings.where(
        (RelationMeaning m) => m.code == RelationCode.fullBrother,
      ),
      isEmpty,
    );
    expect(resolution.pendingClaims, <RelationClaim>[claim]);
    expect(resolution.provenRelationCount, 1);
  });

  test('claim contradicting a recorded spouse union becomes underReview', () {
    final FamilyTree base = testTree(
      id: 'claim-spouse',
      people: <Person>[
        testPerson('husband', sex: PersonSex.male),
        testPerson('wife', sex: PersonSex.female),
      ],
      unions: <UnionPeriod>[testUnion('u1', 'husband', 'wife')],
    );
    final FamilyTree tree = acceptedTree(
      base.tryAddClaim(
        testClaim(
          'c1',
          subjectId: 'husband',
          relativeId: 'wife',
          relation: ClaimRelation.fullSister,
        ),
      ),
    );
    expect(tree.claims.single.status, ClaimStatus.underReview);
    final KinshipResolution resolution = _resolve(tree, 'husband', 'wife');
    expect(resolution.primaryCode, RelationCode.wife);
    expect(resolution.pendingClaims, hasLength(1));
    expect(
      resolution.meanings.where(
        (RelationMeaning m) => m.code == RelationCode.fullSister,
      ),
      isEmpty,
    );
  });

  test(
    'uncle claim contradicting confirmed maternal uncle side is underReview',
    () {
      final FamilyTree base = testTree(
        id: 'claim-uncle-side',
        people: <Person>[
          testPerson('center', sex: PersonSex.male),
          testPerson('mother', sex: PersonSex.female),
          testPerson('uncle', sex: PersonSex.male),
          testPerson('gf', sex: PersonSex.male),
          testPerson('gm', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          motherLink('mother', 'center'),
          fatherLink('gf', 'mother'),
          motherLink('gm', 'mother'),
          fatherLink('gf', 'uncle'),
          motherLink('gm', 'uncle'),
        ],
      );
      expect(
        _resolve(base, 'center', 'uncle').primaryCode,
        RelationCode.maternalUncle,
      );
      final FamilyTree tree = acceptedTree(
        base.tryAddClaim(
          testClaim(
            'c1',
            subjectId: 'center',
            relativeId: 'uncle',
            relation: ClaimRelation.paternalUncle,
          ),
        ),
      );
      final RelationClaim claim = tree.claims.single;
      expect(claim.status, ClaimStatus.underReview);
      final KinshipResolution resolution = _resolve(tree, 'center', 'uncle');
      expect(resolution.primaryCode, RelationCode.maternalUncle);
      expect(resolution.pendingClaims, <RelationClaim>[claim]);
      expect(
        resolution.meanings.any(
          (RelationMeaning m) => m.evidence is ClaimEvidence,
        ),
        isFalse,
      );
    },
  );

  test('mutually contradictory claims do not create two meanings', () {
    final FamilyTree base = testTree(
      id: 'claim-conflict',
      people: <Person>[
        testPerson('a', sex: PersonSex.male),
        testPerson('b', sex: PersonSex.male),
      ],
    );
    FamilyTree tree = acceptedTree(
      base.tryAddClaim(
        testClaim(
          'c1',
          subjectId: 'a',
          relativeId: 'b',
          relation: ClaimRelation.fullBrother,
        ),
      ),
    );
    tree = acceptedTree(
      tree.tryAddClaim(
        testClaim(
          'c2',
          subjectId: 'a',
          relativeId: 'b',
          relation: ClaimRelation.paternalBrother,
        ),
      ),
    );
    expect(
      tree.claims.every(
        (RelationClaim c) => c.status == ClaimStatus.underReview,
      ),
      isTrue,
    );
    final KinshipResolution resolution = _resolve(tree, 'a', 'b');
    expect(resolution.primaryCode, RelationCode.undetermined);
    expect(resolution.provenRelationCount, 0);
    expect(resolution.pendingClaims, hasLength(2));
  });

  test('generic and specific compatible claims merge deterministically in both id orders', () {
    for (final List<String> ids in <List<String>>[
      <String>['c1', 'c2'],
      <String>['c2', 'c1'],
    ]) {
      final FamilyTree base = testTree(
        id: 'claim-merge-${ids.join('-')}',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
      );
      FamilyTree tree = acceptedTree(
        base.tryAddClaim(
          testClaim(
            ids[0],
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ),
      );
      tree = acceptedTree(
        tree.tryAddClaim(
          testClaim(
            ids[1],
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullBrother,
          ),
        ),
      );
      final KinshipResolution resolution = _resolve(tree, 'a', 'b');
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primaryCode, RelationCode.fullBrother);
      expect(resolution.primary.claims, hasLength(2));
      expect(resolution.provenRelationCount, 1);
      expect(resolution.additionalRelationCount, 0);
    }
  });

  test('a declared claim does not hide a confirmed composed path', () {
    final FamilyTree base = testTree(
      id: 'claim-not-hide-path',
      people: <Person>[
        testPerson('father', sex: PersonSex.male),
        testPerson('mother', sex: PersonSex.female),
        testPerson('child', sex: PersonSex.male),
      ],
      parentLinks: <ParentLink>[
        fatherLink('father', 'child'),
        motherLink('mother', 'child'),
      ],
    );
    final FamilyTree tree = acceptedTree(
      base.tryAddClaim(
        testClaim(
          'c1',
          subjectId: 'father',
          relativeId: 'mother',
          relation: ClaimRelation.maternalAunt,
        ),
      ),
    );
    final KinshipResolution resolution = _resolve(tree, 'father', 'mother');
    expect(
      resolution.meanings.map((RelationMeaning m) => m.code),
      contains(RelationCode.composedPath),
    );
    expect(resolution.isUndetermined, isFalse);
  });
}
