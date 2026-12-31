import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_ranker.dart';

import '../../../support/kinship_builders.dart';

LineageStep _up(ParentLink link) =>
    LineageStep(link: link, direction: LineageStepDirection.toParent);

LineageStep _down(ParentLink link) =>
    LineageStep(link: link, direction: LineageStepDirection.toChild);

LineagePathEvidence _path(int length, String root) {
  final List<LineageStep> steps = <LineageStep>[];
  String current = 'c';
  for (int index = 0; index < length - 1; index++) {
    final String parent = index == length - 2 ? root : 'p${index}_$root';
    steps.add(_up(fatherLink(parent, current)));
    current = parent;
  }
  steps.add(_down(fatherLink(root, 't')));
  return LineagePathEvidence(steps: steps);
}

void main() {
  group('RelationRanker', () {
    final SiblingEvidence siblingEvidence = SiblingEvidence(
      kind: SiblingKind.full,
      sharedParentIds: <PersonId>[PersonId('p')],
      centerParentLinks: <ParentLink>[fatherLink('p', 'c')],
      targetParentLinks: <ParentLink>[fatherLink('p', 'b')],
    );
    final RelationMeaning directSon = RelationMeaning.proven(
      code: RelationCode.son,
      evidence: DirectLineageEvidence(
        link: fatherLink('c', 's'),
        direction: LineageDirection.targetIsChildOfCenter,
      ),
    );
    final RelationMeaning directSpouse = RelationMeaning.proven(
      code: RelationCode.wife,
      evidence: SpouseEvidence(union: testUnion('u1', 'c', 'w')),
    );
    final RelationMeaning directSibling = RelationMeaning.proven(
      code: RelationCode.fullBrother,
      evidence: siblingEvidence,
    );
    final RelationMeaning bloodClose = RelationMeaning.proven(
      code: RelationCode.paternalGrandfather,
      evidence: _path(2, 'g1'),
    );
    final RelationMeaning bloodMiddle = RelationMeaning.proven(
      code: RelationCode.paternalUncle,
      evidence: _path(3, 'g2'),
    );
    final RelationMeaning bloodFar = RelationMeaning.proven(
      code: RelationCode.paternalUncleSon,
      evidence: _path(4, 'g3'),
    );
    final RelationMeaning affinity = RelationMeaning.proven(
      code: RelationCode.brothersWife,
      evidence: SiblingSpouseEvidence(
        siblingId: PersonId('b'),
        siblingEvidence: siblingEvidence,
        union: testUnion('u2', 'b', 'w'),
      ),
    );
    final RelationMeaning compound = RelationMeaning.proven(
      code: RelationCode.coWife,
      evidence: CoWifeEvidence(
        sharedSpouseId: PersonId('h'),
        centerUnion: testUnion('u3', 'h', 'c'),
        targetUnion: testUnion('u4', 'h', 't'),
      ),
    );
    final RelationMeaning historical = RelationMeaning.proven(
      code: RelationCode.coWife,
      evidence: CoWifeEvidence(
        sharedSpouseId: PersonId('h'),
        centerUnion: testUnion(
          'u5',
          'h',
          'c',
          state: UnionState.irrevocablyDivorced,
        ),
        targetUnion: testUnion(
          'u6',
          'h',
          't',
          state: UnionState.irrevocablyDivorced,
        ),
      ),
    );
    final RelationClaim declaredClaim = testClaim(
      'c1',
      subjectId: 'c',
      relativeId: 't',
      relation: ClaimRelation.maternalUncle,
    );
    final RelationMeaning declared = RelationMeaning.proven(
      code: RelationCode.maternalUncle,
      evidence: ClaimEvidence(claim: declaredClaim),
      claims: <RelationClaim>[declaredClaim],
    );

    test('orders current direct, closest blood, affinity, compound, historical and declared', () {
      const RelationRanker ranker = RelationRanker();
      final List<RelationMeaning> ranked = ranker.rank(<RelationMeaning>[
        declared,
        historical,
        compound,
        affinity,
        bloodFar,
        bloodMiddle,
        bloodClose,
        directSibling,
        directSpouse,
        directSon,
      ]);

      expect(ranked, <RelationMeaning>[
        directSon,
        directSpouse,
        directSibling,
        bloodClose,
        compound,
        historical,
        bloodMiddle,
        affinity,
        bloodFar,
        declared,
      ]);
      expect(ranked.map((RelationMeaning m) => m.code).toList(), <RelationCode>[
        RelationCode.son,
        RelationCode.wife,
        RelationCode.fullBrother,
        RelationCode.paternalGrandfather,
        RelationCode.coWife,
        RelationCode.coWife,
        RelationCode.paternalUncle,
        RelationCode.brothersWife,
        RelationCode.paternalUncleSon,
        RelationCode.maternalUncle,
      ]);

      expect(
        ranker.priorityOf(directSon),
        const RelationPriority(
          tier: RelationTier.direct,
          distance: 1,
          code: RelationCode.son,
        ),
      );
      expect(ranker.priorityOf(directSpouse).tier, RelationTier.direct);
      expect(ranker.priorityOf(directSibling).distance, 2);
      expect(ranker.priorityOf(bloodClose).tier, RelationTier.blood);
      expect(ranker.priorityOf(bloodClose).distance, 2);
      expect(ranker.priorityOf(bloodFar).distance, 4);
      expect(ranker.priorityOf(affinity).tier, RelationTier.affinity);
      expect(ranker.priorityOf(compound).tier, RelationTier.compoundAffinity);
      expect(ranker.priorityOf(historical).tier, RelationTier.historical);
      expect(ranker.priorityOf(declared).tier, RelationTier.declared);
      expect(() => ranked.add(declared), throwsUnsupportedError);
    });

    test('ranking is independent of input order and ranks ties by stable code order', () {
      const RelationRanker ranker = RelationRanker();
      final RelationMeaning brothersSon = RelationMeaning.proven(
        code: RelationCode.brothersSon,
        evidence: _path(3, 'r1'),
      );
      final RelationMeaning paternalUncle = RelationMeaning.proven(
        code: RelationCode.paternalUncle,
        evidence: _path(3, 'r2'),
      );

      expect(ranker.priorityOf(brothersSon).tier, RelationTier.blood);
      expect(
        ranker.priorityOf(brothersSon).distance,
        ranker.priorityOf(paternalUncle).distance,
      );
      expect(
        ranker.rank(<RelationMeaning>[paternalUncle, brothersSon]),
        <RelationMeaning>[brothersSon, paternalUncle],
      );
      expect(
        ranker.rank(<RelationMeaning>[brothersSon, paternalUncle]),
        <RelationMeaning>[brothersSon, paternalUncle],
      );

      final List<RelationMeaning> all = <RelationMeaning>[
        directSon,
        directSpouse,
        directSibling,
        bloodClose,
        bloodMiddle,
        bloodFar,
        affinity,
        compound,
        historical,
        declared,
      ];
      expect(ranker.rank(all.reversed), ranker.rank(all));
    });

    test('a declaration-only claim ranks after confirmed blood evidence even with a closer code', () {
      const RelationRanker ranker = RelationRanker();
      final RelationMeaning distantBlood = RelationMeaning.proven(
        code: RelationCode.paternalDistantCousinMale,
        evidence: _path(4, 'd'),
      );
      final RelationClaim claim = testClaim(
        'c2',
        subjectId: 'c',
        relativeId: 't',
        relation: ClaimRelation.fullBrother,
      );
      final RelationMeaning claimedBrother = RelationMeaning.proven(
        code: RelationCode.fullBrother,
        evidence: ClaimEvidence(claim: claim),
        claims: <RelationClaim>[claim],
      );

      expect(
        ranker.rank(<RelationMeaning>[claimedBrother, distantBlood]),
        <RelationMeaning>[distantBlood, claimedBrother],
      );
    });

    test('unproven meanings have no priority and stay after proven ones when ranked', () {
      const RelationRanker ranker = RelationRanker();
      expect(
        () => ranker.priorityOf(const RelationMeaning.undetermined()),
        throwsArgumentError,
      );
      expect(
        () => ranker.priorityOf(const RelationMeaning.searchIncomplete()),
        throwsArgumentError,
      );
      expect(
        ranker.rank(<RelationMeaning>[
          const RelationMeaning.undetermined(),
          directSon,
          const RelationMeaning.searchIncomplete(),
        ]),
        <RelationMeaning>[
          directSon,
          const RelationMeaning.searchIncomplete(),
          const RelationMeaning.undetermined(),
        ],
      );
    });

    test('RelationPriority is a value', () {
      const RelationPriority first = RelationPriority(
        tier: RelationTier.blood,
        distance: 3,
        code: RelationCode.paternalUncle,
      );
      const RelationPriority same = RelationPriority(
        tier: RelationTier.blood,
        distance: 3,
        code: RelationCode.paternalUncle,
      );
      const RelationPriority later = RelationPriority(
        tier: RelationTier.blood,
        distance: 4,
        code: RelationCode.paternalUncle,
      );
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first.compareTo(later), lessThan(0));
      expect(first.toString(), contains('paternal_uncle'));
    });
  });
}
