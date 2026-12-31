import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_explanation_formatter.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';
import 'package:nasab/shared/formatters/kinship_path_label.dart';

import '../../support/f18_claim_lineage_oracle.dart';
import '../../support/kinship_builders.dart';

FamilyTree _ownerTree({
  ClaimRelation claimRelation = ClaimRelation.brotherUnspecified,
  String? nullSexPersonId,
  ClaimStatus claimStatus = ClaimStatus.declared,
  bool reverseClaim = false,
  bool withParentsForClaim = false,
}) {
  final List<Person> people = <Person>[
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
  ];
  final List<ParentLink> links = <ParentLink>[
    motherLink('mom', 'me'),
    fatherLink('mgf', 'mom'),
    fatherLink('uncle', 'son'),
  ];
  if (withParentsForClaim) {
    people.addAll(<Person>[
      testPerson('gf', sex: PersonSex.male, name: 'جد'),
      testPerson('gm', sex: PersonSex.female, name: 'جدة'),
    ]);
    links.addAll(<ParentLink>[
      fatherLink('gf', 'mgf'),
      motherLink('gm', 'mgf'),
      fatherLink('gf', 'uncle'),
      motherLink('gm', 'uncle'),
    ]);
  }
  return testTree(
    id: 'f18-oracle',
    people: people,
    parentLinks: links,
    claims: <RelationClaim>[
      testClaim(
        'claim-1',
        subjectId: 'mgf',
        relativeId: 'uncle',
        relation: claimRelation,
        status: claimStatus,
      ),
      if (reverseClaim)
        testClaim(
          'claim-2',
          subjectId: 'uncle',
          relativeId: 'mgf',
          relation: claimRelation,
          status: claimStatus,
        ),
    ],
  );
}

void main() {
  final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
  final KinshipLabelFormatter english = KinshipLabelFormatter(en);
  final KinshipPathLabelFormatter arabicPath = KinshipPathLabelFormatter(ar);
  final KinshipPathLabelFormatter englishPath = KinshipPathLabelFormatter(en);

  test('F18 owner oracle inputs keep all five people and exactly one declared claim', () {
    final FamilyTree tree = _ownerTree();
    expect(tree.people, hasLength(5));
    expect(tree.parentLinks, hasLength(3));
    expect(tree.claims, hasLength(1));
    expect(tree.claims.single.relation, ClaimRelation.brotherUnspecified);
    expect(tree.claims.single.status, ClaimStatus.declared);
  });

  for (final F18ClaimLineageOracleRow row in f18OwnerOracle) {
    test(
      'F18 owner oracle ${row.centerId}->${row.targetId} yields ${row.code.code} with literal labels',
      () {
        final FamilyTree tree = _ownerTree();
        final KinshipResolution resolution = KinshipEngine(tree).resolve(
          centerId: PersonId(row.centerId),
          targetId: PersonId(row.targetId),
        );
        expect(resolution.isComplete, isTrue, reason: 'complete');
        expect(resolution.primaryCode, row.code, reason: 'code');
        expect(resolution.meanings, hasLength(1), reason: 'one meaning');
        final KinshipDisplayLabel arLabel = arabic.formatResolution(
          resolution,
          tree: tree,
        );
        final KinshipDisplayLabel enLabel = english.formatResolution(
          resolution,
          tree: tree,
        );
        expect(arLabel.primary, row.arabic, reason: 'ar card');
        expect(enLabel.primary, row.english, reason: 'en card');
        expect(
          arLabel.usesComposedLayout,
          row.composedLayout,
          reason: 'composed layout',
        );
        if (row.code != RelationCode.undetermined &&
            row.code != RelationCode.brotherUnspecified) {
          final explanation = resolution.explanations.single;
          expect(
            arabicPath.labelForExplanation(explanation, tree),
            row.arabic,
            reason: 'ar path label',
          );
          expect(
            englishPath.labelForExplanation(explanation, tree),
            row.english,
            reason: 'en path label',
          );
        }
      },
    );
  }

  for (final F18UnknownSexOracleRow row in f18UnknownSexOracle) {
    test(
      'F18 unknown-sex oracle ${row.id} yields ${row.code.code} with literal labels',
      () {
        final FamilyTree tree = _ownerTree(
          nullSexPersonId: row.nullSexPersonId,
        );
        expect(tree.personById(PersonId(row.nullSexPersonId))!.sex, isNull);
        final KinshipResolution resolution = KinshipEngine(tree).resolve(
          centerId: PersonId(row.centerId),
          targetId: PersonId(row.targetId),
        );
        expect(resolution.primaryCode, row.code, reason: row.id);
        expect(resolution.meanings, hasLength(1), reason: row.id);
        final KinshipDisplayLabel arLabel = arabic.formatResolution(
          resolution,
          tree: tree,
        );
        final KinshipDisplayLabel enLabel = english.formatResolution(
          resolution,
          tree: tree,
        );
        expect(arLabel.primary, row.arabic, reason: '${row.id} ar');
        expect(enLabel.primary, row.english, reason: '${row.id} en');
        expect(
          arLabel.usesComposedLayout,
          row.composedLayout,
          reason: '${row.id} composed',
        );
        final explanation = resolution.explanations.single;
        expect(
          arabicPath.labelForExplanation(explanation, tree),
          row.arabic,
          reason: '${row.id} ar path',
        );
        expect(
          englishPath.labelForExplanation(explanation, tree),
          row.english,
          reason: '${row.id} en path',
        );
      },
    );
  }

  test('F18 owner frozen explanation sentences match literally in Arabic and English', () {
    final FamilyTree tree = _ownerTree();
    final KinshipEngine engine = KinshipEngine(tree);
    final KinshipResolution sonToMe = engine.resolve(
      centerId: PersonId('son'),
      targetId: PersonId('me'),
    );
    final KinshipResolution meToSon = engine.resolve(
      centerId: PersonId('me'),
      targetId: PersonId('son'),
    );
    final KinshipExplanationFormatter arFormatter = KinshipExplanationFormatter(
      ar,
    );
    final KinshipExplanationFormatter enFormatter = KinshipExplanationFormatter(
      en,
    );
    expect(
      arFormatter.describe(sonToMe.explanations.single, tree),
      f18SonToMeExplanationArabic,
    );
    expect(
      enFormatter.describe(sonToMe.explanations.single, tree),
      f18SonToMeExplanationEnglish,
    );
    expect(
      arFormatter.describe(meToSon.explanations.single, tree),
      f18MeToSonExplanationArabic,
    );
    expect(
      enFormatter.describe(meToSon.explanations.single, tree),
      f18MeToSonExplanationEnglish,
    );
  });

  test(
    'F18 direct pair remains declaration-only with ClaimEvidence and notice',
    () {
      final FamilyTree tree = _ownerTree();
      final KinshipResolution direct = KinshipEngine(tree)
          .resolve(centerId: PersonId('mgf'), targetId: PersonId('uncle'));
      expect(direct.primaryCode, RelationCode.brotherUnspecified);
      expect(direct.primary.evidence, isA<ClaimEvidence>());
      expect(direct.explanations.single.isClaimOnly, isTrue);
      expect(
        KinshipExplanationFormatter(ar)
            .describe(direct.explanations.single, tree),
        ar.relationDeclaredOnlyNotice,
      );
      expect(
        arabic.formatResolution(direct, tree: tree).notice,
        ar.relationDeclaredOnlyNotice,
      );
    },
  );

  test('F18 fullBrother claim keeps the same non-direct labels and shows full-sibling type', () {
    final FamilyTree tree = _ownerTree(
      claimRelation: ClaimRelation.fullBrother,
    );
    final KinshipEngine engine = KinshipEngine(tree);
    expect(
      engine
          .resolve(centerId: PersonId('mgf'), targetId: PersonId('uncle'))
          .primaryCode,
      RelationCode.fullBrother,
    );
    expect(
      arabic
          .formatResolution(
            engine.resolve(
              centerId: PersonId('mgf'),
              targetId: PersonId('uncle'),
            ),
            tree: tree,
          )
          .primary,
      'أخي الشقيق',
    );
    expect(
      english
          .formatResolution(
            engine.resolve(
              centerId: PersonId('mgf'),
              targetId: PersonId('uncle'),
            ),
            tree: tree,
          )
          .primary,
      'My full brother',
    );
    expect(
      engine
          .resolve(centerId: PersonId('son'), targetId: PersonId('me'))
          .primaryCode,
      RelationCode.paternalDistantCousinMale,
    );
    expect(
      arabic
          .formatResolution(
            engine.resolve(centerId: PersonId('son'), targetId: PersonId('me')),
            tree: tree,
          )
          .primary,
      'ابن ابنة عمي',
    );
  });

  test('F18 bidirectional compatible claims keep reverse claim direct and non-direct rows unchanged', () {
    final FamilyTree tree = _ownerTree(reverseClaim: true);
    expect(tree.claims, hasLength(2));
    final KinshipEngine engine = KinshipEngine(tree);
    expect(
      engine
          .resolve(centerId: PersonId('uncle'), targetId: PersonId('mgf'))
          .primaryCode,
      RelationCode.brotherUnspecified,
    );
    expect(
      engine
          .resolve(centerId: PersonId('uncle'), targetId: PersonId('mgf'))
          .primary
          .evidence,
      isA<ClaimEvidence>(),
    );
    expect(
      engine
          .resolve(centerId: PersonId('son'), targetId: PersonId('me'))
          .primaryCode,
      RelationCode.paternalDistantCousinMale,
    );
    expect(
      engine
          .resolve(centerId: PersonId('uncle'), targetId: PersonId('me'))
          .primaryCode,
      RelationCode.siblingsDescendantMale,
    );
  });
}
