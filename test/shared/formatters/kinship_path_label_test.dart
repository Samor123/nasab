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
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';
import 'package:nasab/shared/formatters/kinship_path_label.dart';

import '../../support/kinship_builders.dart';

RelationExplanationStep _upTo(String child, String parent, ParentRole role) =>
    RelationExplanationStep(
      fromPersonId: PersonId(child),
      toPersonId: PersonId(parent),
      kind: RelationExplanationStepKind.toParent,
      parentLink: ParentLink(
        parentId: PersonId(parent),
        childId: PersonId(child),
        role: role,
        type: ParentLinkType.biological,
        status: ParentLinkStatus.confirmed,
      ),
    );

RelationExplanationStep _downTo(String parent, String child, ParentRole role) =>
    RelationExplanationStep(
      fromPersonId: PersonId(parent),
      toPersonId: PersonId(child),
      kind: RelationExplanationStepKind.toChild,
      parentLink: ParentLink(
        parentId: PersonId(parent),
        childId: PersonId(child),
        role: role,
        type: ParentLinkType.biological,
        status: ParentLinkStatus.confirmed,
      ),
    );

RelationExplanationStep _spouseStep(String from, String to) =>
    RelationExplanationStep(
      fromPersonId: PersonId(from),
      toPersonId: PersonId(to),
      kind: RelationExplanationStepKind.spouse,
      union: testUnion('u_${from}_$to', from, to),
    );

RelationExplanationStep _siblingStep(String from, String to) =>
    RelationExplanationStep(
      fromPersonId: PersonId(from),
      toPersonId: PersonId(to),
      kind: RelationExplanationStepKind.sibling,
    );

FamilyTree _inLawTree() => testTree(
  id: 'in_laws',
  people: <Person>[
    testPerson('me', sex: PersonSex.male),
    testPerson('wife', sex: PersonSex.female),
    testPerson('wifeFather', sex: PersonSex.male),
    testPerson('wifeMother', sex: PersonSex.female),
    testPerson('wifeBrother', sex: PersonSex.male),
    testPerson('wifeSister', sex: PersonSex.female),
    testPerson('wifeSisterHusband', sex: PersonSex.male),
    testPerson('son', sex: PersonSex.male),
    testPerson('daughter', sex: PersonSex.female),
    testPerson('sonsWife', sex: PersonSex.female),
    testPerson('daughtersHusband', sex: PersonSex.male),
    testPerson('myFather', sex: PersonSex.male),
    testPerson('myMother', sex: PersonSex.female),
    testPerson('myBrother', sex: PersonSex.male),
    testPerson('mySister', sex: PersonSex.female),
    testPerson('mySisterHusband', sex: PersonSex.male),
    testPerson('myBrotherWife', sex: PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    fatherLink('wifeFather', 'wife'),
    motherLink('wifeMother', 'wife'),
    fatherLink('wifeFather', 'wifeBrother'),
    motherLink('wifeMother', 'wifeBrother'),
    fatherLink('wifeFather', 'wifeSister'),
    motherLink('wifeMother', 'wifeSister'),
    fatherLink('myFather', 'me'),
    motherLink('myMother', 'me'),
    fatherLink('myFather', 'myBrother'),
    motherLink('myMother', 'myBrother'),
    fatherLink('myFather', 'mySister'),
    motherLink('myMother', 'mySister'),
    fatherLink('me', 'son'),
    fatherLink('me', 'daughter'),
  ],
  unions: <UnionPeriod>[
    testUnion('u_me_wife', 'me', 'wife'),
    testUnion('u_ws_wsh', 'wifeSister', 'wifeSisterHusband'),
    testUnion('u_son_wife', 'son', 'sonsWife'),
    testUnion('u_daughter_h', 'daughter', 'daughtersHusband'),
    testUnion('u_ms_msh', 'mySister', 'mySisterHusband'),
    testUnion('u_mb_mbw', 'myBrother', 'myBrotherWife'),
  ],
);

FamilyTree _otherTree() => testTree(
  id: 'other_relations',
  people: <Person>[
    testPerson('w', sex: PersonSex.female),
    testPerson('h', sex: PersonSex.male),
    testPerson('bro', sex: PersonSex.male),
    testPerson('sisInLaw', sex: PersonSex.female),
    testPerson('hSister', sex: PersonSex.female),
    testPerson('hSisterHusband', sex: PersonSex.male),
    testPerson('wb', sex: PersonSex.male),
    testPerson('wbWife', sex: PersonSex.female),
    testPerson('hp', sex: PersonSex.male),
    testPerson('hm', sex: PersonSex.female),
    testPerson('wp', sex: PersonSex.male),
    testPerson('wm', sex: PersonSex.female),
    testPerson('mom', sex: PersonSex.female),
    testPerson('dad', sex: PersonSex.male),
    testPerson('stepdad', sex: PersonSex.male),
    testPerson('stepmom', sex: PersonSex.female),
    testPerson('childM', sex: PersonSex.male),
    testPerson('childF', sex: PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    fatherLink('hp', 'h'),
    motherLink('hm', 'h'),
    fatherLink('hp', 'bro'),
    motherLink('hm', 'bro'),
    fatherLink('hp', 'hSister'),
    motherLink('hm', 'hSister'),
    fatherLink('wp', 'w'),
    motherLink('wm', 'w'),
    fatherLink('wp', 'wb'),
    motherLink('wm', 'wb'),
    motherLink('mom', 'childM'),
    fatherLink('dad', 'childM'),
    motherLink('mom', 'childF'),
    fatherLink('dad', 'childF'),
  ],
  unions: <UnionPeriod>[
    testUnion('u_wh', 'w', 'h'),
    testUnion('u_bro_sil', 'bro', 'sisInLaw'),
    testUnion('u_h_hs', 'hSister', 'hSisterHusband'),
    testUnion('u_wb_wbw', 'wb', 'wbWife'),
    testUnion('u_mom_stepdad', 'mom', 'stepdad'),
    testUnion('u_dad_stepmom', 'dad', 'stepmom'),
  ],
);

FamilyTree _familyTree() => testTree(
  id: 'extended_family',
  people: <Person>[
    testPerson('me', sex: PersonSex.male),
    testPerson('wife', sex: PersonSex.female),
    testPerson('son', sex: PersonSex.male),
    testPerson('daughter', sex: PersonSex.female),
    testPerson('sonWife', sex: PersonSex.female),
    testPerson('daughterHusband', sex: PersonSex.male),
    testPerson('sonWifeFather', sex: PersonSex.male),
    testPerson('sonWifeMother', sex: PersonSex.female),
    testPerson('daughterHusbandFather', sex: PersonSex.male),
    testPerson('daughterHusbandMother', sex: PersonSex.female),
    testPerson('grandson', sex: PersonSex.male),
    testPerson('granddaughter', sex: PersonSex.female),
    testPerson('grandsonWife', sex: PersonSex.female),
    testPerson('granddaughterHusband', sex: PersonSex.male),
    testPerson('myFather', sex: PersonSex.male),
    testPerson('myMother', sex: PersonSex.female),
    testPerson('myBrother', sex: PersonSex.male),
    testPerson('mySister', sex: PersonSex.female),
    testPerson('brotherWife', sex: PersonSex.female),
    testPerson('sisterHusband', sex: PersonSex.male),
    testPerson('pgf', sex: PersonSex.male),
    testPerson('uncle', sex: PersonSex.male),
    testPerson('uncleWife', sex: PersonSex.female),
    testPerson('aunt', sex: PersonSex.female),
    testPerson('auntHusband', sex: PersonSex.male),
    testPerson('mgm', sex: PersonSex.female),
    testPerson('maternalUncle', sex: PersonSex.male),
    testPerson('maternalUncleWife', sex: PersonSex.female),
    testPerson('maternalAunt', sex: PersonSex.female),
    testPerson('maternalAuntHusband', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('myFather', 'me'),
    motherLink('myMother', 'me'),
    fatherLink('myFather', 'myBrother'),
    motherLink('myMother', 'myBrother'),
    fatherLink('myFather', 'mySister'),
    motherLink('myMother', 'mySister'),
    fatherLink('pgf', 'myFather'),
    fatherLink('pgf', 'uncle'),
    fatherLink('pgf', 'aunt'),
    motherLink('mgm', 'myMother'),
    motherLink('mgm', 'maternalUncle'),
    motherLink('mgm', 'maternalAunt'),
    fatherLink('me', 'son'),
    motherLink('wife', 'son'),
    fatherLink('me', 'daughter'),
    motherLink('wife', 'daughter'),
    fatherLink('son', 'grandson'),
    motherLink('sonWife', 'grandson'),
    fatherLink('son', 'granddaughter'),
    motherLink('sonWife', 'granddaughter'),
    fatherLink('sonWifeFather', 'sonWife'),
    motherLink('sonWifeMother', 'sonWife'),
    fatherLink('daughterHusbandFather', 'daughterHusband'),
    motherLink('daughterHusbandMother', 'daughterHusband'),
  ],
  unions: <UnionPeriod>[
    testUnion('u_me_wife', 'me', 'wife'),
    testUnion('u_son_wife', 'son', 'sonWife'),
    testUnion('u_daughter_h', 'daughter', 'daughterHusband'),
    testUnion('u_grandson_wife', 'grandson', 'grandsonWife'),
    testUnion('u_granddaughter_h', 'granddaughter', 'granddaughterHusband'),
    testUnion('u_uncle_wife', 'uncle', 'uncleWife'),
    testUnion('u_aunt_h', 'aunt', 'auntHusband'),
    testUnion('u_mu_wife', 'maternalUncle', 'maternalUncleWife'),
    testUnion('u_ma_h', 'maternalAunt', 'maternalAuntHusband'),
    testUnion('u_brother_wife', 'myBrother', 'brotherWife'),
    testUnion('u_sister_h', 'mySister', 'sisterHusband'),
  ],
);

FamilyTree _distantTree() => testTree(
  id: 'distant_generations',
  people: <Person>[
    testPerson('c', sex: PersonSex.male),
    testPerson('f', sex: PersonSex.male),
    testPerson('m', sex: PersonSex.female),
    testPerson('gf', sex: PersonSex.male),
    testPerson('ggf', sex: PersonSex.male),
    testPerson('gggf', sex: PersonSex.male),
    testPerson('u', sex: PersonSex.male),
    testPerson('u2', sex: PersonSex.male),
    testPerson('fcousin', sex: PersonSex.male),
    testPerson('mm', sex: PersonSex.female),
    testPerson('mgf', sex: PersonSex.male),
    testPerson('mmm', sex: PersonSex.female),
    testPerson('p4', sex: PersonSex.female),
    testPerson('mu', sex: PersonSex.male),
    testPerson('muc', sex: PersonSex.male),
    testPerson('mu2', sex: PersonSex.male),
    testPerson('uncleC', sex: PersonSex.male),
    testPerson('cousinD', sex: PersonSex.female),
    testPerson('cousinDS', sex: PersonSex.male),
    testPerson('maternalUncleC', sex: PersonSex.male),
    testPerson('muc1', sex: PersonSex.male),
    testPerson('muc2', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('f', 'c'),
    motherLink('m', 'c'),
    fatherLink('gf', 'f'),
    fatherLink('ggf', 'gf'),
    fatherLink('gggf', 'ggf'),
    fatherLink('ggf', 'u'),
    fatherLink('gggf', 'u2'),
    fatherLink('u', 'fcousin'),
    motherLink('mm', 'm'),
    fatherLink('mgf', 'm'),
    motherLink('mmm', 'mm'),
    motherLink('mmm', 'mu'),
    fatherLink('mu', 'muc'),
    motherLink('p4', 'mmm'),
    motherLink('p4', 'mu2'),
    fatherLink('gf', 'uncleC'),
    fatherLink('uncleC', 'cousinD'),
    motherLink('cousinD', 'cousinDS'),
    fatherLink('mgf', 'maternalUncleC'),
    fatherLink('maternalUncleC', 'muc1'),
    fatherLink('muc1', 'muc2'),
  ],
);

void main() {
  late KinshipPathLabelFormatter arabicPath;
  late KinshipPathLabelFormatter englishPath;
  late KinshipLabelFormatter arabicLabels;

  setUpAll(() {
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
    arabicPath = KinshipPathLabelFormatter(ar);
    englishPath = KinshipPathLabelFormatter(en);
    arabicLabels = KinshipLabelFormatter(ar);
  });

  group('affinity paths from both perspectives', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _inLawTree();
    });

    test('spouse parents and children in-laws work in both directions', () {
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('me', 'wife'),
          _upTo('wife', 'wifeFather', ParentRole.father),
        ], tree),
        'أبو زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('wifeFather', 'wife', ParentRole.father),
          _spouseStep('wife', 'me'),
        ], tree),
        'زوج ابنتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('me', 'wife'),
          _upTo('wife', 'wifeMother', ParentRole.mother),
        ], tree),
        'أم زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('wifeMother', 'wife', ParentRole.mother),
          _spouseStep('wife', 'me'),
        ], tree),
        'زوج ابنتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'son', ParentRole.father),
          _spouseStep('son', 'sonsWife'),
        ], tree),
        'زوجة ابني',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('sonsWife', 'son'),
          _upTo('son', 'me', ParentRole.father),
        ], tree),
        'أبو زوجي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('sonsWife', 'son'),
          _upTo('son', 'wife', ParentRole.mother),
        ], tree),
        'أم زوجي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'daughter', ParentRole.father),
          _spouseStep('daughter', 'daughtersHusband'),
        ], tree),
        'زوج ابنتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('daughtersHusband', 'daughter'),
          _upTo('daughter', 'me', ParentRole.father),
        ], tree),
        'أبو زوجتي',
      );
    });
  });

  group('in-law and extended-family paths in both directions', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _inLawTree();
    });

    test('spouse siblings, sister husbands and brother wives', () {
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('me', 'wife'),
          _siblingStep('wife', 'wifeBrother'),
        ], tree),
        'أخو زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('me', 'wife'),
          _siblingStep('wife', 'wifeSister'),
        ], tree),
        'أخت زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _siblingStep('wifeBrother', 'wife'),
          _spouseStep('wife', 'me'),
        ], tree),
        'زوج أختي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('me', 'wife'),
          _siblingStep('wife', 'wifeSister'),
          _spouseStep('wifeSister', 'wifeSisterHusband'),
        ], tree),
        'زوج أخت زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('wifeSisterHusband', 'wifeSister'),
          _siblingStep('wifeSister', 'wife'),
          _spouseStep('wife', 'me'),
        ], tree),
        'زوج أخت زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('me', 'myFather', ParentRole.father),
          _downTo('myFather', 'myBrother', ParentRole.father),
          _spouseStep('myBrother', 'myBrotherWife'),
        ], tree),
        'زوجة أخي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('me', 'myFather', ParentRole.father),
          _downTo('myFather', 'mySister', ParentRole.father),
          _spouseStep('mySister', 'mySisterHusband'),
        ], tree),
        'زوج أختي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('mySisterHusband', 'mySister'),
          _siblingStep('mySister', 'me'),
        ], tree),
        'أخو زوجتي',
      );
    });
  });

  group('uncles, aunts and grandchildren composition', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _familyTree();
    });

    test('uncle and aunt wives and grandparents of in-laws', () {
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('me', 'myFather', ParentRole.father),
          _upTo('myFather', 'pgf', ParentRole.father),
          _downTo('pgf', 'uncle', ParentRole.father),
          _spouseStep('uncle', 'uncleWife'),
        ], tree),
        'زوجة عمي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('me', 'myFather', ParentRole.father),
          _upTo('myFather', 'pgf', ParentRole.father),
          _downTo('pgf', 'aunt', ParentRole.father),
          _spouseStep('aunt', 'auntHusband'),
        ], tree),
        'زوج عمتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('me', 'myMother', ParentRole.mother),
          _upTo('myMother', 'mgm', ParentRole.mother),
          _downTo('mgm', 'maternalUncle', ParentRole.mother),
          _spouseStep('maternalUncle', 'maternalUncleWife'),
        ], tree),
        'زوجة خالي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('me', 'myMother', ParentRole.mother),
          _upTo('myMother', 'mgm', ParentRole.mother),
          _downTo('mgm', 'maternalAunt', ParentRole.mother),
          _spouseStep('maternalAunt', 'maternalAuntHusband'),
        ], tree),
        'زوج خالتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'son', ParentRole.father),
          _spouseStep('son', 'sonWife'),
          _upTo('sonWife', 'sonWifeFather', ParentRole.father),
        ], tree),
        'أبو زوجة ابني',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'son', ParentRole.father),
          _spouseStep('son', 'sonWife'),
          _upTo('sonWife', 'sonWifeMother', ParentRole.mother),
        ], tree),
        'أم زوجة ابني',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'daughter', ParentRole.father),
          _spouseStep('daughter', 'daughterHusband'),
          _upTo('daughterHusband', 'daughterHusbandFather', ParentRole.father),
        ], tree),
        'أبو زوج ابنتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'daughter', ParentRole.father),
          _spouseStep('daughter', 'daughterHusband'),
          _upTo('daughterHusband', 'daughterHusbandMother', ParentRole.mother),
        ], tree),
        'أم زوج ابنتي',
      );
    });

    test('grandson and granddaughter spouses through a son', () {
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'son', ParentRole.father),
          _downTo('son', 'grandson', ParentRole.father),
          _spouseStep('grandson', 'grandsonWife'),
        ], tree),
        'زوجة حفيدي من ابني',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _downTo('me', 'son', ParentRole.father),
          _downTo('son', 'granddaughter', ParentRole.father),
          _spouseStep('granddaughter', 'granddaughterHusband'),
        ], tree),
        'زوج حفيدتي من ابني',
      );
    });
  });

  group('other relations and missing evidence', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _otherTree();
    });

    test('step-parents and stepchildren compose in both directions', () {
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('childM', 'mom', ParentRole.mother),
          _spouseStep('mom', 'stepdad'),
        ], tree),
        'زوج أمي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('stepdad', 'mom'),
          _downTo('mom', 'childM', ParentRole.mother),
        ], tree),
        'ابن زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('stepdad', 'mom'),
          _downTo('mom', 'childF', ParentRole.mother),
        ], tree),
        'ابنة زوجتي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _upTo('childM', 'dad', ParentRole.father),
          _spouseStep('dad', 'stepmom'),
        ], tree),
        'زوجة أبي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('stepmom', 'dad'),
          _downTo('dad', 'childM', ParentRole.father),
        ], tree),
        'ابن زوجي',
      );
    });

    test('husband and wife extended in-laws compose with grammatical case', () {
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('w', 'h'),
          _siblingStep('h', 'bro'),
          _spouseStep('bro', 'sisInLaw'),
        ], tree),
        'زوجة أخي زوجي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('w', 'h'),
          _siblingStep('h', 'hSister'),
          _spouseStep('hSister', 'hSisterHusband'),
        ], tree),
        'زوج أخت زوجي',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('h', 'w'),
          _siblingStep('w', 'wb'),
          _spouseStep('wb', 'wbWife'),
        ], tree),
        'زوجة أخي زوجتي',
      );
    });

    test('missing and malformed evidence use clear fallbacks', () {
      expect(
        arabicPath.labelForPath(const <RelationExplanationStep>[], tree),
        'لم تتحدد القرابة من البيانات المتاحة',
      );
      expect(
        arabicPath.labelForPath(<RelationExplanationStep>[
          RelationExplanationStep(
            fromPersonId: PersonId('w'),
            toPersonId: PersonId('h'),
            kind: RelationExplanationStepKind.toParent,
          ),
        ], tree),
        'لم تتحدد القرابة من البيانات المتاحة',
      );
      final RelationExplanation claimOnly = RelationExplanation(
        centerId: PersonId('w'),
        targetId: PersonId('h'),
        code: RelationCode.maternalUncle,
        evidence: ClaimEvidence(
          claim: testClaim(
            'claim-path',
            subjectId: 'w',
            relativeId: 'h',
            relation: ClaimRelation.maternalUncle,
          ),
        ),
      );
      expect(
        arabicPath.labelForExplanation(claimOnly, tree),
        'إفادة مسجلة من المستخدم دون مسار مثبت',
      );
      final RelationExplanation emptySteps = RelationExplanation(
        centerId: PersonId('w'),
        targetId: PersonId('h'),
        code: RelationCode.wife,
        evidence: SpouseEvidence(union: testUnion('u_wh', 'w', 'h')),
      );
      expect(
        arabicPath.labelForExplanation(emptySteps, tree),
        'لم تتحدد القرابة من البيانات المتاحة',
      );
    });

    test('English path composition remains grammatical', () {
      final FamilyTree inLawTree = _inLawTree();
      expect(
        englishPath.labelForPath(<RelationExplanationStep>[
          _spouseStep('me', 'wife'),
          _upTo('wife', 'wifeFather', ParentRole.father),
        ], inLawTree),
        'father of my wife',
      );
    });
  });

  group('further generations compose the documented role path', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _distantTree();
    });

    void expectPair(
      String from,
      String to,
      String expectedPath,
      RelationCode expectedCode,
      String expectedReversePath,
    ) {
      final KinshipResolution forward = KinshipEngine(tree)
          .resolve(centerId: PersonId(from), targetId: PersonId(to));
      expect(forward.primaryCode, expectedCode, reason: '$from -> $to');
      expect(
        arabicPath.labelForExplanation(forward.explanations.single, tree),
        expectedPath,
        reason: '$from -> $to',
      );
      expect(arabicLabels.labelForMeaning(forward.primary), isNotEmpty);

      final KinshipResolution reverse = KinshipEngine(tree)
          .resolve(centerId: PersonId(to), targetId: PersonId(from));
      expect(
        arabicPath.labelForExplanation(reverse.explanations.single, tree),
        expectedReversePath,
        reason: '$to -> $from',
      );
    }

    test('paternal father cousin branch and its reverse', () {
      expectPair(
        'c',
        'fcousin',
        'ابن عم أبي',
        RelationCode.paternalDistantCousinMale,
        'ابن ابن عمي',
      );
    });

    test('maternal mother uncle branch and its reverse', () {
      expectPair(
        'c',
        'muc',
        'ابن خال أمي',
        RelationCode.maternalDistantCousinMale,
        'ابن ابنة عمتي',
      );
    });

    test('grandfather uncle and grandmother uncle with reverses', () {
      expectPair(
        'c',
        'u2',
        'عم جدي لأبي',
        RelationCode.paternalGreatUncle,
        'ابن ابن ابن أخي',
      );
      expectPair(
        'c',
        'mu2',
        'خال جدتي لأمي',
        RelationCode.maternalGreatUncle,
        'ابن ابنة ابنة أختي',
      );
    });

    test('distant cousin descendants keep the exact descending chain', () {
      expectPair(
        'c',
        'cousinDS',
        'ابن ابنة عمي',
        RelationCode.paternalDistantCousinMale,
        'ابن عم أمي',
      );
      expectPair(
        'c',
        'muc2',
        'ابن ابن خالي',
        RelationCode.maternalDistantCousinMale,
        'ابن عمة أبي',
      );
    });
  });
}
