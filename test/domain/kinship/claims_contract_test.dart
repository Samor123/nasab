import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';

import '../../support/kinship_builders.dart';

void main() {
  group('R04 claims specification contract', () {
    test('allowed claim types count matches RelationClaimRelation enum', () {
      expect(ClaimRelation.values.length, 18);
    });

    test('a claim is directional: subject -> relative', () {
      final FamilyTree tree = testTree(
        id: 'dir',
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
          ),
        ],
      );
      expect(tree.claimsBetween(PersonId('a'), PersonId('b')), hasLength(1));
      expect(tree.claimsBetween(PersonId('b'), PersonId('a')), isEmpty);
    });

    test('full brother claim plus sibling unspecified claim yield one meaning, both directions', () {
      // Direction a -> b
      final FamilyTree forward = testTree(
        id: 'fwd',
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
          ),
          testClaim(
            'c2',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      final KinshipResolution rf = KinshipEngine(forward)
          .resolve(centerId: PersonId('a'), targetId: PersonId('b'));
      expect(
        rf.provenRelationCount,
        1,
        reason: 'forward: one connection, not two',
      );

      // Direction b -> a
      final FamilyTree reverse = testTree(
        id: 'rev',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'b',
            relativeId: 'a',
            relation: ClaimRelation.fullBrother,
          ),
          testClaim(
            'c2',
            subjectId: 'b',
            relativeId: 'a',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      final KinshipResolution rr = KinshipEngine(reverse)
          .resolve(centerId: PersonId('b'), targetId: PersonId('a'));
      expect(
        rr.provenRelationCount,
        1,
        reason: 'reverse: one connection, not two',
      );
    });

    test('conflicting parents put a full brother claim under review', () {
      final FamilyTree tree = testTree(
        id: 'conflict',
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
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullBrother,
          ),
        ],
      );
      expect(tree.claims.single.status, ClaimStatus.underReview);
      final KinshipResolution r = KinshipEngine(tree)
          .resolve(centerId: PersonId('a'), targetId: PersonId('b'));
      expect(r.pendingClaims, hasLength(1));
      expect(
        r.meanings.where(
          (RelationMeaning m) => m.code == RelationCode.fullBrother,
        ),
        isEmpty,
      );
    });

    test('claim never creates placeholder people or links', () {
      final FamilyTree tree = testTree(
        id: 'no-placeholder',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.maternalUncle,
          ),
        ],
      );
      expect(tree.people, hasLength(2));
      expect(tree.parentLinks, isEmpty);
      expect(tree.unions, isEmpty);
    });
  });
}
