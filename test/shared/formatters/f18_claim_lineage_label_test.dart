import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_explanation_formatter.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';
import 'package:nasab/shared/formatters/kinship_path_label.dart';

import '../../support/f18_claim_lineage_oracle.dart';
import '../../support/kinship_builders.dart';

FamilyTree _ownerTree({
  ClaimRelation relation = ClaimRelation.brotherUnspecified,
  String? nullSexPersonId,
}) => testTree(
  id: 'f18-formatters',
  people: <Person>[
    for (final MapEntry<String, String> entry in f18OwnerNames.entries)
      testPerson(
        entry.key,
        sex: entry.key == 'mom'
            ? PersonSex.female
            : entry.key == nullSexPersonId
            ? null
            : PersonSex.male,
        name: entry.value,
      ),
  ],
  parentLinks: <ParentLink>[
    motherLink('mom', 'me'),
    fatherLink('mgf', 'mom'),
    fatherLink('uncle', 'son'),
  ],
  claims: <RelationClaim>[
    testClaim(
      'claim-1',
      subjectId: 'mgf',
      relativeId: 'uncle',
      relation: relation,
    ),
  ],
);

void main() {
  final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
  final KinshipLabelFormatter english = KinshipLabelFormatter(en);
  final KinshipPathLabelFormatter arabicPath = KinshipPathLabelFormatter(ar);
  final KinshipPathLabelFormatter englishPath = KinshipPathLabelFormatter(en);

  test('F18 labels for every oracle row match literally through labelForMeaning and path label', () {
    final FamilyTree tree = _ownerTree();
    final KinshipEngine engine = KinshipEngine(tree);
    for (final F18ClaimLineageOracleRow row in f18OwnerOracle) {
      final KinshipResolution resolution = engine.resolve(
        centerId: PersonId(row.centerId),
        targetId: PersonId(row.targetId),
      );
      final RelationMeaning meaning = resolution.primary;
      expect(
        arabic.labelForMeaning(meaning, tree: tree),
        row.arabic,
        reason: '${row.centerId}->${row.targetId} ar meaning',
      );
      expect(
        english.labelForMeaning(meaning, tree: tree),
        row.english,
        reason: '${row.centerId}->${row.targetId} en meaning',
      );
      if (resolution.explanations.isNotEmpty &&
          !resolution.explanations.single.isClaimOnly) {
        final RelationExplanation explanation = resolution.explanations.single;
        expect(
          arabicPath.labelForExplanation(explanation, tree),
          row.arabic,
          reason: '${row.centerId}->${row.targetId} ar path',
        );
        expect(
          englishPath.labelForExplanation(explanation, tree),
          row.english,
          reason: '${row.centerId}->${row.targetId} en path',
        );
        if (row.composedLayout) {
          expect(
            arabicPath.labelForPath(explanation.steps, tree),
            row.arabic,
            reason: '${row.centerId}->${row.targetId} ar labelForPath',
          );
          expect(
            englishPath.labelForPath(explanation.steps, tree),
            row.english,
            reason: '${row.centerId}->${row.targetId} en labelForPath',
          );
        } else {
          expect(
            arabicPath.labelForPath(explanation.steps, tree),
            isNot(ar.relationUndetermined),
            reason: '${row.centerId}->${row.targetId} ar labelForPath',
          );
          expect(
            englishPath.labelForPath(explanation.steps, tree),
            isNot(en.relationUndetermined),
            reason: '${row.centerId}->${row.targetId} en labelForPath',
          );
        }
      }
    }
  });

  test('F18 tree-less labelForProven composes great collateral and falls back for distant cousins', () {
    final FamilyTree tree = _ownerTree();
    final KinshipEngine engine = KinshipEngine(tree);
    final KinshipResolution greatUncle = engine.resolve(
      centerId: PersonId('me'),
      targetId: PersonId('uncle'),
    );
    expect(greatUncle.primaryCode, RelationCode.maternalGreatUncle);
    expect(
      arabic.labelForProven(
        greatUncle.primaryCode,
        greatUncle.primary.evidence,
      ),
      'عم أمي',
    );
    expect(
      english.labelForProven(
        greatUncle.primaryCode,
        greatUncle.primary.evidence,
      ),
      'paternal uncle of my mother',
    );
    final KinshipResolution distant = engine.resolve(
      centerId: PersonId('me'),
      targetId: PersonId('son'),
    );
    expect(distant.primaryCode, RelationCode.maternalDistantCousinMale);
    expect(
      arabic.labelForProven(distant.primaryCode, distant.primary.evidence),
      arabic.labelForCode(RelationCode.maternalDistantCousinMale),
    );
    expect(
      english.labelForProven(distant.primaryCode, distant.primary.evidence),
      english.labelForCode(RelationCode.maternalDistantCousinMale),
    );
  });

  test('F18 explanation step templates cover full, paternal, maternal and unspecified declarations', () {
    final Map<ClaimRelation, (String, String)> expectedBridges =
        <ClaimRelation, (String, String)>{
          ClaimRelation.fullBrother: (
            'إفادة أخوة شقيقة مسجلة بين خالد ومحمد',
            'Recorded full-sibling declaration between خالد and محمد',
          ),
          ClaimRelation.paternalBrother: (
            'إفادة أخوة لأب مسجلة بين خالد ومحمد',
            'Recorded paternal half-sibling declaration between خالد and محمد',
          ),
          ClaimRelation.maternalBrother: (
            'إفادة أخوة لأم مسجلة بين خالد ومحمد',
            'Recorded maternal half-sibling declaration between خالد and محمد',
          ),
          ClaimRelation.brotherUnspecified: (
            'إفادة أخوة مسجلة بين خالد ومحمد (نوع الأخوة غير محدد)',
            'Recorded sibling declaration between خالد and محمد (sibling type unspecified)',
          ),
        };
    for (final MapEntry<ClaimRelation, (String, String)> entry
        in expectedBridges.entries) {
      final FamilyTree tree = _ownerTree(relation: entry.key);
      final KinshipResolution resolution = KinshipEngine(tree)
          .resolve(centerId: PersonId('son'), targetId: PersonId('me'));
      expect(
        resolution.primaryCode,
        RelationCode.paternalDistantCousinMale,
        reason: entry.key.name,
      );
      final String arabicSentence = KinshipExplanationFormatter(ar)
          .describe(resolution.explanations.single, tree);
      expect(
        arabicSentence,
        contains(entry.value.$1),
        reason: '${entry.key.name} ar',
      );
      expect(
        arabicSentence,
        endsWith('إذن أنا ابن ابنة عمي.'),
        reason: '${entry.key.name} ar',
      );
      final String englishSentence = KinshipExplanationFormatter(en)
          .describe(resolution.explanations.single, tree);
      expect(
        englishSentence,
        contains(entry.value.$2),
        reason: '${entry.key.name} en',
      );
      expect(
        englishSentence,
        endsWith('So أنا is son of daughter of my paternal uncle.'),
        reason: '${entry.key.name} en',
      );
    }
  });

  test('F18 missing display names fall back to neutral undetermined wording without raw ids', () {
    final FamilyTree tree = _ownerTree();
    final KinshipResolution resolution = KinshipEngine(tree)
        .resolve(centerId: PersonId('son'), targetId: PersonId('me'));
    final FamilyTree empty = FamilyTree.create(
      id: FamilyTreeId('empty'),
      name: 'empty',
    );
    final String sentence = KinshipExplanationFormatter(ar)
        .describe(resolution.explanations.single, empty);
    expect(sentence, ar.relationUndetermined);
    expect(sentence, isNot(contains('son')));
    expect(sentence, isNot(contains('me')));
    expect(sentence, isNot(contains('claim-1')));
  });

  test('F18 composed layout flag follows great-collateral and distant-cousin rules', () {
    final FamilyTree tree = _ownerTree();
    final KinshipEngine engine = KinshipEngine(tree);
    for (final F18ClaimLineageOracleRow row in f18OwnerOracle) {
      final KinshipResolution resolution = engine.resolve(
        centerId: PersonId(row.centerId),
        targetId: PersonId(row.targetId),
      );
      expect(
        arabic.formatResolution(resolution, tree: tree).usesComposedLayout,
        row.composedLayout,
        reason: '${row.centerId}->${row.targetId}',
      );
    }
    final KinshipResolution greatUncle = engine.resolve(
      centerId: PersonId('me'),
      targetId: PersonId('uncle'),
    );
    expect(
      arabic.formatResolution(greatUncle).usesComposedLayout,
      isTrue,
      reason: 'great collateral composes even without a tree',
    );
    final KinshipResolution distant = engine.resolve(
      centerId: PersonId('me'),
      targetId: PersonId('son'),
    );
    expect(
      arabic.formatResolution(distant).usesComposedLayout,
      isFalse,
      reason: 'distant cousin falls back without a tree',
    );
  });

  test('F18 path label formatter keeps unrelated existing paths unchanged', () {
    final FamilyTree tree = _ownerTree();
    final KinshipResolution resolution = KinshipEngine(tree)
        .resolve(centerId: PersonId('uncle'), targetId: PersonId('mom'));
    final RelationExplanation explanation = resolution.explanations.single;
    expect(explanation.isClaimDerived, isTrue);
    expect(arabicPath.labelForPath(explanation.steps, tree), 'ابنة أخي');
    expect(
      englishPath.labelForPath(explanation.steps, tree),
      'daughter of my brother',
    );
    final List<RelationExplanationStep> malformed = <RelationExplanationStep>[
      ...explanation.steps,
      explanation.steps.first,
    ];
    expect(arabicPath.labelForPath(malformed, tree), isNot('ابنة أخي'));
  });
}
