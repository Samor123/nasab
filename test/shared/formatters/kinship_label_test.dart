import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/search_limits.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';
import 'package:nasab/shared/formatters/localized_digits.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

KinshipResolution _resolve(
  FamilyTree tree,
  String centerId,
  String targetId, {
  KinshipSearchLimits limits = const KinshipSearchLimits(),
}) => KinshipEngine(
  tree,
  searchLimits: limits,
).resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

String _primaryLabel(
  KinshipLabelFormatter formatter,
  FamilyTree tree,
  String centerId,
  String targetId,
) => formatter.formatResolution(_resolve(tree, centerId, targetId)).primary;

FamilyTree _a08Tree() => testTree(
  id: 'a08',
  people: <Person>[
    testPerson('ahmad', sex: PersonSex.male, name: 'أحمد'),
    testPerson('maryam', sex: PersonSex.female, name: 'مريم'),
    testPerson('f', sex: PersonSex.male, name: 'والد أحمد'),
    testPerson('m', sex: PersonSex.female, name: 'والدة أحمد'),
    testPerson('gf', sex: PersonSex.male),
    testPerson('gm', sex: PersonSex.female),
    testPerson('uncle', sex: PersonSex.male),
    testPerson('mgf', sex: PersonSex.male),
    testPerson('mgm', sex: PersonSex.female),
    testPerson('aunt', sex: PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    fatherLink('f', 'ahmad'),
    motherLink('m', 'ahmad'),
    fatherLink('gf', 'f'),
    motherLink('gm', 'f'),
    fatherLink('gf', 'uncle'),
    motherLink('gm', 'uncle'),
    fatherLink('uncle', 'maryam'),
    fatherLink('mgf', 'm'),
    motherLink('mgm', 'm'),
    fatherLink('mgf', 'aunt'),
    motherLink('mgm', 'aunt'),
    motherLink('aunt', 'maryam'),
  ],
  unions: <UnionPeriod>[testUnion('u1', 'ahmad', 'maryam')],
);

FamilyTree _ancestorChainTree() => testTree(
  id: 'chain',
  people: <Person>[
    for (int index = 0; index < 5; index++)
      testPerson('p$index', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    for (int index = 0; index < 4; index++)
      fatherLink('p${index + 1}', 'p$index'),
  ],
);

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;
  late KinshipLabelFormatter arabic;
  late KinshipLabelFormatter english;
  late FamilyTree base;
  late FamilyTree affinity;
  late FamilyTree unknown;

  setUpAll(() {
    ar = lookupAppLocalizations(const Locale('ar'));
    en = lookupAppLocalizations(const Locale('en'));
    arabic = KinshipLabelFormatter(ar);
    english = KinshipLabelFormatter(en);
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  group('Arabic dictionary coverage', () {
    test('maps every proven relation code to exactly one dictionary group', () {
      final Set<RelationCode> expected = RelationCode.values
          .where(
            (RelationCode code) =>
                code != RelationCode.undetermined &&
                code != RelationCode.searchIncomplete,
          )
          .toSet();
      expect(KinshipLabelFormatter.dictionaryGroups.keys.toSet(), expected);
      expect(KinshipLabelFormatter.dictionaryGroups.length, expected.length);
      for (final KinshipDictionaryGroup group
          in KinshipDictionaryGroup.values) {
        expect(
          KinshipLabelFormatter.codesInGroup(group),
          isNotEmpty,
          reason: group.name,
        );
        expect(arabic.groupLabel(group).trim(), isNotEmpty);
        expect(english.groupLabel(group).trim(), isNotEmpty);
      }
      for (final RelationCode code in expected) {
        final String label = arabic.labelForCode(code);
        expect(label.trim(), isNotEmpty, reason: code.code);
        expect(label, isNot(code.code), reason: code.code);
        expect(label.contains('_'), isFalse, reason: code.code);
      }
    });

    test('uses the documented Arabic terms across every group', () {
      expect(arabic.labelForCode(RelationCode.father), 'أبي');
      expect(arabic.labelForCode(RelationCode.mother), 'أمي');
      expect(arabic.labelForCode(RelationCode.son), 'ابني');
      expect(arabic.labelForCode(RelationCode.daughter), 'ابنتي');
      expect(arabic.labelForCode(RelationCode.wife), 'زوجتي');
      expect(arabic.labelForCode(RelationCode.husband), 'زوجي');
      expect(arabic.labelForCode(RelationCode.fullBrother), 'أخي الشقيق');
      expect(arabic.labelForCode(RelationCode.fullSister), 'أختي الشقيقة');
      expect(arabic.labelForCode(RelationCode.paternalBrother), 'أخي لأبي');
      expect(arabic.labelForCode(RelationCode.paternalSister), 'أختي لأبي');
      expect(arabic.labelForCode(RelationCode.maternalBrother), 'أخي لأمي');
      expect(arabic.labelForCode(RelationCode.maternalSister), 'أختي لأمي');
      expect(arabic.labelForCode(RelationCode.paternalGrandfather), 'جدي لأبي');
      expect(
        arabic.labelForCode(RelationCode.maternalGrandmother),
        'جدتي لأمي',
      );
      expect(
        arabic.labelForCode(RelationCode.paternalGreatGrandfather),
        'جدي الأكبر لأبي',
      );
      expect(
        arabic.labelForCode(RelationCode.maternalGreatGrandmother),
        'جدتي الكبرى لأمي',
      );
      expect(arabic.labelForCode(RelationCode.sonsSon), 'حفيدي من ابني');
      expect(
        arabic.labelForCode(RelationCode.daughtersDaughter),
        'حفيدتي من ابنتي',
      );
      expect(arabic.labelForCode(RelationCode.greatGrandson), 'ابن حفيدي');
      expect(arabic.labelForCode(RelationCode.brothersSon), 'ابن أخي');
      expect(arabic.labelForCode(RelationCode.brothersDaughter), 'ابنة أخي');
      expect(arabic.labelForCode(RelationCode.sistersSon), 'ابن أختي');
      expect(arabic.labelForCode(RelationCode.sistersDaughter), 'ابنة أختي');
      expect(
        arabic.labelForCode(RelationCode.siblingsDescendantMale),
        'حفيد أحد إخوتي',
      );
      expect(arabic.labelForCode(RelationCode.paternalUncle), 'عمي');
      expect(arabic.labelForCode(RelationCode.paternalAunt), 'عمتي');
      expect(arabic.labelForCode(RelationCode.maternalUncle), 'خالي');
      expect(arabic.labelForCode(RelationCode.maternalAunt), 'خالتي');
      expect(arabic.labelForCode(RelationCode.paternalUncleSon), 'ابن عمي');
      expect(
        arabic.labelForCode(RelationCode.paternalUncleDaughter),
        'ابنة عمي',
      );
      expect(arabic.labelForCode(RelationCode.paternalAuntSon), 'ابن عمتي');
      expect(arabic.labelForCode(RelationCode.maternalUncleSon), 'ابن خالي');
      expect(
        arabic.labelForCode(RelationCode.maternalAuntDaughter),
        'ابنة خالتي',
      );
      expect(
        arabic.labelForCode(RelationCode.paternalDistantCousinMale),
        'قريب بعيد من جهة أبي',
      );
      expect(
        arabic.labelForCode(RelationCode.maternalDistantCousinFemale),
        'قريبة بعيدة من جهة أمي',
      );
      expect(
        arabic.labelForCode(RelationCode.paternalGreatUncle),
        isNot('عمي'),
      );
      expect(arabic.labelForCode(RelationCode.sonsWife), 'كنّتي (زوجة ابني)');
      expect(arabic.labelForCode(RelationCode.brothersWife), 'زوجة أخي');
      expect(
        arabic.labelForCode(RelationCode.sistersHusband),
        'صهري (زوج أختي)',
      );
      expect(
        arabic.labelForCode(RelationCode.daughtersHusband),
        'صهري (زوج ابنتي)',
      );
      expect(
        arabic.labelForCode(RelationCode.wifesSistersHusband),
        'عديلي (زوج أخت زوجتي)',
      );
      expect(
        arabic.labelForCode(RelationCode.husbandsBrothersWife),
        'سِلفتي (زوجة أخ زوجي)',
      );
      expect(
        arabic.labelForCode(RelationCode.coWife),
        'ضرّتي (زوجة أخرى لزوجي)',
      );
    });

    test('never guesses sex or sibling type when evidence is missing', () {
      expect(arabic.labelForCode(RelationCode.brotherUnspecified), 'أخي');
      expect(arabic.labelForCode(RelationCode.sisterUnspecified), 'أختي');
      expect(
        arabic.labelForCode(RelationCode.siblingUnspecified),
        'أخي أو أختي',
      );
      for (final RelationCode code in <RelationCode>[
        RelationCode.brotherUnspecified,
        RelationCode.sisterUnspecified,
        RelationCode.siblingUnspecified,
      ]) {
        expect(
          arabic.labelForCode(code),
          isNot(contains('غير محدد')),
          reason: code.code,
        );
        expect(
          arabic.labelForCode(code),
          isNot(contains('نوع الأخوّة')),
          reason: code.code,
        );
      }
      expect(
        arabic.labelForCode(RelationCode.brotherUnspecified),
        isNot(contains('شقيق')),
      );
      expect(
        arabic.labelForCode(RelationCode.brotherUnspecified),
        isNot(contains('لأبي')),
      );
      expect(
        arabic.labelForCode(RelationCode.brotherUnspecified),
        isNot(contains('لأمي')),
      );
      expect(
        arabic.labelForCode(RelationCode.childUnspecified),
        contains('أو'),
      );
      expect(
        arabic.labelForCode(RelationCode.spouseUnspecified),
        contains('أو'),
      );
      expect(
        arabic.labelForCode(RelationCode.paternalUncle),
        isNot(arabic.labelForCode(RelationCode.maternalUncle)),
      );
    });

    test('special meanings and English localization stay explicit', () {
      expect(
        arabic.labelForCode(RelationCode.undetermined),
        'لم تتحدد القرابة من البيانات المتاحة',
      );
      expect(
        arabic.labelForCode(RelationCode.searchIncomplete),
        'لم يكتمل تحديد القرابة',
      );
      expect(english.labelForCode(RelationCode.father), 'My father');
      expect(english.labelForCode(RelationCode.wife), 'My wife');
      expect(
        english.labelForCode(RelationCode.undetermined),
        'Kinship could not be determined from the available data',
      );
      expect(english.groupLabel(KinshipDictionaryGroup.family), 'Family');
      expect(
        english.groupLabel(KinshipDictionaryGroup.distantGenerations),
        'Distant generations',
      );
    });
  });

  group('counter and digits', () {
    test('formats Western and Arabic-Indic digits and rejects negatives', () {
      expect(formatLocalizedDigits(0, useArabicIndicDigits: true), '٠');
      expect(formatLocalizedDigits(12, useArabicIndicDigits: true), '١٢');
      expect(formatLocalizedDigits(2026, useArabicIndicDigits: true), '٢٠٢٦');
      expect(formatLocalizedDigits(12, useArabicIndicDigits: false), '12');
      expect(
        () => formatLocalizedDigits(-1, useArabicIndicDigits: true),
        throwsArgumentError,
      );
      expect(arabic.formatAdditionalCount(0), '');
      expect(arabic.formatAdditionalCount(1), '+١');
      expect(arabic.formatAdditionalCount(2), '+٢');
      expect(english.formatAdditionalCount(2), '+2');
    });

    test(
      'A08 three relations show +٢ while single relations show no badge',
      () {
        final KinshipDisplayLabel label = arabic.formatResolution(
          _resolve(_a08Tree(), 'ahmad', 'maryam'),
        );
        expect(label.primary, 'زوجتي');
        expect(label.allLabels, <String>['زوجتي', 'ابنة عمي', 'ابنة خالتي']);
        expect(label.additionalBadge, '+٢');
        expect(label.isUndetermined, isFalse);
        expect(label.isIncomplete, isFalse);
        expect(label.isDeclaredOnly, isFalse);
        expect(label.notice, isNull);

        final KinshipDisplayLabel single = arabic.formatResolution(
          _resolve(base, 'p3', 'p1'),
        );
        expect(single.primary, 'أبي');
        expect(single.additionalBadge, isNull);
      },
    );

    test('incomplete search shows other relations and never a count', () {
      final KinshipResolution resolution = _resolve(
        _ancestorChainTree(),
        'p0',
        'p4',
        limits: const KinshipSearchLimits(maxGenerations: 2),
      );
      expect(resolution.isComplete, isFalse);
      expect(resolution.primaryCode, RelationCode.searchIncomplete);
      expect(resolution.additionalRelationCount, isNull);
      final KinshipDisplayLabel label = arabic.formatResolution(resolution);
      expect(label.primary, 'لم يكتمل تحديد القرابة');
      expect(label.primaryCode, RelationCode.searchIncomplete);
      expect(label.additionalBadge, 'صلات أخرى');
      expect(label.isIncomplete, isTrue);
      expect(label.isUndetermined, isFalse);
      expect(label.allLabels, <String>['لم يكتمل تحديد القرابة']);
    });
  });

  group('resolutions from the center perspective', () {
    test('labels all twelve base expectations', () {
      const Map<String, String> expected = <String, String>{
        'p3->p1': 'أبي',
        'p3->p2': 'أمي',
        'p3->p4': 'أخي الشقيق',
        'p3->p5': 'أختي الشقيقة',
        'p3->p6': 'زوجتي',
        'p3->p7': 'ابني',
        'p3->p8': 'ابنتي',
        'p7->p4': 'عمي',
        'p7->p5': 'عمتي',
        'p7->p1': 'جدي لأبي',
        'p4->p6': 'زوجة أخي',
        'p5->p7': 'ابن أخي',
      };
      for (final MapEntry<String, String> entry in expected.entries) {
        final List<String> pair = entry.key.split('->');
        expect(
          _primaryLabel(arabic, base, pair[0], pair[1]),
          entry.value,
          reason: entry.key,
        );
      }
    });

    test('formats both directions of direct and sibling relations', () {
      final List<(String, String, String, String)> pairs =
          <(String, String, String, String)>[
            ('p3', 'p1', 'أبي', 'ابني'),
            ('p3', 'p2', 'أمي', 'ابني'),
            ('p3', 'p4', 'أخي الشقيق', 'أخي الشقيق'),
            ('p3', 'p5', 'أختي الشقيقة', 'أخي الشقيق'),
            ('p3', 'p6', 'زوجتي', 'زوجي'),
            ('p3', 'p7', 'ابني', 'أبي'),
            ('p3', 'p8', 'ابنتي', 'أبي'),
            ('p7', 'p1', 'جدي لأبي', 'حفيدي من ابني'),
            ('p7', 'p2', 'جدتي لأبي', 'حفيدي من ابني'),
            ('p7', 'p4', 'عمي', 'ابن أخي'),
            ('p7', 'p5', 'عمتي', 'ابن أخي'),
          ];
      for (final (String center, String target, String forward, String reverse)
          in pairs) {
        expect(
          _primaryLabel(arabic, base, center, target),
          forward,
          reason: '$center -> $target',
        );
        expect(
          _primaryLabel(arabic, base, target, center),
          reverse,
          reason: '$target -> $center',
        );
      }
    });

    test(
      'shows in-law labels, alignment and co-wife labels in both directions',
      () {
        final KinshipDisplayLabel inLaw = arabic.formatResolution(
          _resolve(affinity, 'p1', 'p5'),
        );
        expect(inLaw.primary, 'صهري (زوج أختي)');
        expect(inLaw.allLabels, <String>[
          'صهري (زوج أختي)',
          'عديلي (زوج أخت زوجتي)',
        ]);
        expect(inLaw.additionalBadge, '+١');

        expect(
          _primaryLabel(arabic, affinity, 'p3', 'p4'),
          'ضرّتي (زوجة أخرى لزوجي)',
        );
        expect(
          _primaryLabel(arabic, affinity, 'p4', 'p3'),
          'ضرّتي (زوجة أخرى لزوجي)',
        );
      },
    );

    test('unknown sex and missing evidence keep clear fallbacks', () {
      final KinshipDisplayLabel unknownBrother = arabic.formatResolution(
        _resolve(unknown, 'p1', 'p2'),
      );
      expect(unknownBrother.primary, 'أخي');
      expect(unknownBrother.primary, isNot(contains('غير محدد')));
      expect(unknownBrother.primary, isNot(contains('شقيق')));
      expect(unknownBrother.additionalBadge, isNull);

      final KinshipDisplayLabel unknownSibling = arabic.formatResolution(
        _resolve(unknown, 'p2', 'p1'),
      );
      expect(unknownSibling.primary, 'أخي أو أختي');
      expect(unknownSibling.primary, isNot(contains('غير محدد')));

      final KinshipDisplayLabel undetermined = arabic.formatResolution(
        _resolve(unknown, 'p1', 'p4'),
      );
      expect(undetermined.primary, 'لم تتحدد القرابة من البيانات المتاحة');
      expect(undetermined.primaryCode, RelationCode.undetermined);
      expect(undetermined.isUndetermined, isTrue);
      expect(undetermined.additionalBadge, isNull);
      expect(undetermined.allLabels, <String>[
        'لم تتحدد القرابة من البيانات المتاحة',
      ]);
    });

    test('a declaration-only meaning is marked without inventing a path', () {
      final FamilyTree tree = acceptedTree(
        base.tryAddClaim(
          testClaim(
            'claim1',
            subjectId: 'p1',
            relativeId: 'p2',
            relation: ClaimRelation.maternalAunt,
          ),
        ),
      );
      final KinshipResolution resolution = _resolve(tree, 'p1', 'p2');
      expect(resolution.primaryCode, RelationCode.maternalAunt);
      expect(resolution.primary.evidence, isA<ClaimEvidence>());
      final KinshipDisplayLabel label = arabic.formatResolution(resolution);
      expect(label.primary, 'خالتي');
      expect(label.isDeclaredOnly, isTrue);
      expect(label.notice, 'إفادة مسجلة من المستخدم دون مسار مثبت');
      expect(resolution.explanations.single.isClaimOnly, isTrue);
      expect(resolution.explanations.single.steps, isEmpty);
    });
  });
}
