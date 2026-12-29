import 'package:flutter/widgets.dart';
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
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_explanation_formatter.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

KinshipResolution _resolve(FamilyTree tree, String centerId, String targetId) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;
  late KinshipExplanationFormatter arabic;
  late KinshipExplanationFormatter english;
  late FamilyTree base;
  late FamilyTree affinity;
  late FamilyTree unknown;

  setUpAll(() {
    ar = lookupAppLocalizations(const Locale('ar'));
    en = lookupAppLocalizations(const Locale('en'));
    arabic = KinshipExplanationFormatter(ar);
    english = KinshipExplanationFormatter(en);
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  test(
    'formats Omar to Khalid with both named grandfather and grandmother paths',
    () {
      final KinshipResolution resolution = _resolve(base, 'p7', 'p4');
      expect(resolution.primaryCode, RelationCode.paternalUncle);
      expect(resolution.explanations, hasLength(2));

      expect(
        arabic.describe(resolution.explanations[0], base),
        'أبي أحمد، أبوه محمد، ابنه خالد. إذن خالد عمي.',
      );
      expect(
        arabic.describe(resolution.explanations[1], base),
        'أبي أحمد، أمه فاطمة، ابنها خالد. إذن خالد عمي.',
      );
      expect(
        english.describe(resolution.explanations[0], base),
        'My father أحمد, his father محمد, his son خالد. '
        'So خالد is my paternal uncle.',
      );
      expect(
        english.describe(resolution.explanations[1], base),
        'My father أحمد, his mother فاطمة, her son خالد. '
        'So خالد is my paternal uncle.',
      );
    },
  );

  test('formats B02 affinity paths as distinct son-in-law and co-brother-in-law chains', () {
    final KinshipResolution resolution = _resolve(affinity, 'p1', 'p5');
    expect(
      resolution.meanings.map((RelationMeaning m) => m.code).toList(),
      <RelationCode>[
        RelationCode.sistersHusband,
        RelationCode.wifesSistersHusband,
      ],
    );
    expect(resolution.explanations, hasLength(2));

    expect(
      arabic.describe(resolution.explanations[0], affinity),
      'أبي عادل، ابنته ندى، زوجها باسل. إذن باسل صهري (زوج أختي).',
    );
    expect(
      arabic.describe(resolution.explanations[1], affinity),
      'زوجتي مريم، أبوها حسن، ابنته هدى، زوجها باسل. إذن باسل عديلي (زوج أخت زوجتي).',
    );
    expect(
      english.describe(resolution.explanations[0], affinity),
      'My father عادل, his daughter ندى, her husband باسل. '
      "So باسل is my sister's husband.",
    );
    expect(
      english.describe(resolution.explanations[1], affinity),
      'My wife مريم, her father حسن, his daughter هدى, her husband باسل. '
      "So باسل is my wife's sister's husband.",
    );
  });

  test('formats direct and sibling chains through their recorded parents', () {
    final KinshipResolution son = _resolve(base, 'p3', 'p7');
    expect(
      arabic.describe(son.explanations.single, base),
      'ابني عمر. إذن عمر ابني.',
    );
    final KinshipResolution brother = _resolve(base, 'p3', 'p4');
    expect(brother.primaryCode, RelationCode.fullBrother);
    expect(brother.explanations, hasLength(1));
    expect(
      arabic.describe(brother.explanations.single, base),
      'أبي محمد، ابنه خالد. إذن خالد أخي الشقيق.',
    );
    expect(
      english.describe(brother.explanations.single, base),
      'My father محمد, his son خالد. So خالد is my full brother.',
    );
  });

  test(
    'does not guess unknown sex or sibling type in the path or conclusion',
    () {
      final KinshipResolution resolution = _resolve(unknown, 'p2', 'p1');
      expect(resolution.primaryCode, RelationCode.siblingUnspecified);
      expect(
        arabic.describe(resolution.explanations.single, unknown),
        'أبي أحمد، ابنه أو ابنته نور. '
        'إذن نور أخي أو أختي (نوع الأخوّة غير محدد).',
      );

      final FamilyTree unknownChildTree = testTree(
        id: 'unknown_child',
        people: <Person>[
          testPerson('me', sex: PersonSex.male, name: 'أحمد'),
          testPerson('child', name: 'نور'),
        ],
        parentLinks: <ParentLink>[fatherLink('me', 'child')],
      );
      final KinshipResolution childResolution = _resolve(
        unknownChildTree,
        'me',
        'child',
      );
      expect(childResolution.primaryCode, RelationCode.childUnspecified);
      expect(
        arabic.describe(childResolution.explanations.single, unknownChildTree),
        'ابني أو ابنتي نور. إذن نور ابني أو ابنتي.',
      );
    },
  );

  test('declaration-only evidence keeps the explicit notice without inventing a path', () {
    FamilyTree tree = testTree(
      id: 'claim_only',
      people: <Person>[
        testPerson('me', sex: PersonSex.male, name: 'أحمد'),
        testPerson('uncle', sex: PersonSex.male, name: 'سعيد'),
      ],
    );
    tree = acceptedTree(
      tree.tryAddClaim(
        testClaim(
          'c1',
          subjectId: 'me',
          relativeId: 'uncle',
          relation: ClaimRelation.maternalUncle,
        ),
      ),
    );
    final KinshipResolution resolution = _resolve(tree, 'me', 'uncle');
    expect(resolution.primaryCode, RelationCode.maternalUncle);
    expect(resolution.primary.evidence, isA<ClaimEvidence>());
    expect(resolution.explanations.single.isClaimOnly, isTrue);
    expect(
      arabic.describe(resolution.explanations.single, tree),
      ar.relationDeclaredOnlyNotice,
    );
    expect(
      english.describe(resolution.explanations.single, tree),
      en.relationDeclaredOnlyNotice,
    );
  });

  test('falls back explicitly for missing target or untraced steps', () {
    final RelationExplanation untraced = RelationExplanation(
      centerId: PersonId('p3'),
      targetId: PersonId('p4'),
      code: RelationCode.paternalUncle,
      evidence: _resolve(base, 'p7', 'p4').primary.evidence!,
    );
    expect(arabic.describe(untraced, base), ar.relationUndetermined);
    final RelationExplanation missingTarget = RelationExplanation(
      centerId: PersonId('p3'),
      targetId: PersonId('missing'),
      code: RelationCode.paternalUncle,
      evidence: _resolve(base, 'p7', 'p4').primary.evidence!,
    );
    expect(arabic.describe(missingTarget, base), ar.relationUndetermined);
  });
}
