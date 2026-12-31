import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/domain/kinship/resolution/relation_ranker.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/kinship_builders.dart';

LineagePathEvidence _path(int length) {
  final List<LineageStep> steps = <LineageStep>[];
  String child = 'center';
  for (int i = 0; i < length - 1; i++) {
    final String parent = 'p$i';
    steps.add(
      LineageStep(
        link: fatherLink(parent, child),
        direction: LineageStepDirection.toParent,
      ),
    );
    child = parent;
  }
  steps.add(
    LineageStep(
      link: fatherLink('root', 'target'),
      direction: LineageStepDirection.toChild,
    ),
  );
  return LineagePathEvidence(steps: steps);
}

void main() {
  final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
  final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);

  test('five R07 affinity evidence types get explicit non-declared priority and explanation', () {
    const RelationRanker ranker = RelationRanker();
    final UnionPeriod union = testUnion('u1', 'center', 'spouse');
    final SpouseParentEvidence spouseParent = SpouseParentEvidence(
      spouseId: PersonId('spouse'),
      union: union,
      parentLink: fatherLink('fatherInLaw', 'spouse'),
    );
    final RelationMeaning wifeFather = RelationMeaning.proven(
      code: RelationCode.wifesFather,
      evidence: spouseParent,
    );
    expect(ranker.priorityOf(wifeFather).tier, isNot(RelationTier.declared));
    expect(ranker.priorityOf(wifeFather).distance, 2);

    final List<RelationExplanation> explanations = const RelationExplainer()
        .explain(
          meaning: wifeFather,
          centerId: PersonId('center'),
          targetId: PersonId('fatherInLaw'),
        );
    expect(explanations.single.steps, hasLength(2));
    expect(
      explanations.single.steps.first.kind,
      RelationExplanationStepKind.spouse,
    );

    final SpouseSiblingEvidence spouseSibling = SpouseSiblingEvidence(
      spouseId: PersonId('spouse'),
      union: union,
      siblingId: PersonId('brotherInLaw'),
      siblingEvidence: SiblingEvidence(
        kind: SiblingKind.full,
        sharedParentIds: <PersonId>[PersonId('fatherInLaw')],
        centerParentLinks: <ParentLink>[fatherLink('fatherInLaw', 'spouse')],
        targetParentLinks: <ParentLink>[
          fatherLink('fatherInLaw', 'brotherInLaw'),
        ],
      ),
    );
    final RelationMeaning wifeBrother = RelationMeaning.proven(
      code: RelationCode.wifesBrother,
      evidence: spouseSibling,
    );
    expect(ranker.priorityOf(wifeBrother).tier, isNot(RelationTier.declared));
    expect(ranker.priorityOf(wifeBrother).distance, 3);
    expect(
      const RelationExplainer()
          .explain(
            meaning: wifeBrother,
            centerId: PersonId('center'),
            targetId: PersonId('brotherInLaw'),
          )
          .single
          .steps,
      hasLength(3),
    );
  });

  test('closest relation wins and blood wins only on equal distance', () {
    const RelationRanker ranker = RelationRanker();
    final RelationMeaning distantBlood = RelationMeaning.proven(
      code: RelationCode.paternalDistantCousinMale,
      evidence: _path(5),
    );
    final RelationMeaning closeAffinity = RelationMeaning.proven(
      code: RelationCode.wifesFather,
      evidence: SpouseParentEvidence(
        spouseId: PersonId('spouse'),
        union: testUnion('u1', 'center', 'spouse'),
        parentLink: fatherLink('fatherInLaw', 'spouse'),
      ),
    );
    final RelationMeaning equalDistanceBlood = RelationMeaning.proven(
      code: RelationCode.paternalGrandfather,
      evidence: _path(2),
    );
    final List<RelationMeaning> ranked = ranker.rank(<RelationMeaning>[
      distantBlood,
      closeAffinity,
      equalDistanceBlood,
    ]);
    expect(ranked.first, equalDistanceBlood);
    expect(ranked[1], closeAffinity);
    expect(ranked[2], distantBlood);
  });

  test(
    'historical labels are hidden from current card and counter stays truthful',
    () {
      final UnionPeriod historicalUnion = testUnion(
        'u1',
        'h',
        'target',
        state: UnionState.irrevocablyDivorced,
      );
      final RelationMeaning historical = RelationMeaning.proven(
        code: RelationCode.coWife,
        evidence: CoWifeEvidence(
          sharedSpouseId: PersonId('h'),
          centerUnion: testUnion(
            'u2',
            'h',
            'center',
            state: UnionState.irrevocablyDivorced,
          ),
          targetUnion: historicalUnion,
        ),
      );
      final RelationMeaning currentWife = RelationMeaning.proven(
        code: RelationCode.wife,
        evidence: SpouseEvidence(union: testUnion('u3', 'center', 'target')),
      );
      final KinshipResolution resolution = KinshipResolution(
        centerId: PersonId('center'),
        targetId: PersonId('target'),
        meanings: <RelationMeaning>[historical, currentWife],
        pendingClaims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'center',
            relativeId: 'target',
            relation: ClaimRelation.fullSister,
            status: ClaimStatus.underReview,
          ),
        ],
      );
      final KinshipDisplayLabel label = arabic.formatResolution(resolution);
      expect(label.primary, 'زوجتي');
      expect(label.allLabels, <String>['زوجتي']);
      expect(label.historicalLabels, <String>['ضرّتي (زوجة أخرى لزوجي)']);
      expect(label.additionalBadge, isNull);
      expect(label.pendingClaims, hasLength(1));
    },
  );

  test('historical-only relation is not shown as a current card label', () {
    final RelationMeaning historical = RelationMeaning.proven(
      code: RelationCode.coWife,
      evidence: CoWifeEvidence(
        sharedSpouseId: PersonId('h'),
        centerUnion: testUnion(
          'u2',
          'h',
          'center',
          state: UnionState.irrevocablyDivorced,
        ),
        targetUnion: testUnion(
          'u1',
          'h',
          'target',
          state: UnionState.irrevocablyDivorced,
        ),
      ),
    );
    final KinshipResolution resolution = KinshipResolution(
      centerId: PersonId('center'),
      targetId: PersonId('target'),
      meanings: <RelationMeaning>[historical],
    );
    final KinshipDisplayLabel label = arabic.formatResolution(resolution);
    expect(label.allLabels, isEmpty);
    expect(label.historicalLabels, hasLength(1));
    expect(label.additionalBadge, isNull);
    expect(label.primary, isNot('ضرّتي (زوجة أخرى لزوجي)'));
  });
}
