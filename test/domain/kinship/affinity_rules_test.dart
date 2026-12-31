import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/rules/affinity_rules.dart';

import '../../support/kinship_builders.dart';

List<RelationMeaning> _meanings(
  FamilyTree tree,
  String centerId,
  String targetId,
) => const AffinityRules().evaluateAll(
  tree: tree,
  centerId: PersonId(centerId),
  targetId: PersonId(targetId),
);

List<RelationCode> _codes(FamilyTree tree, String centerId, String targetId) =>
    _meanings(
      tree,
      centerId,
      targetId,
    ).map((RelationMeaning meaning) => meaning.code).toList();

RelationMeaning _single(FamilyTree tree, String centerId, String targetId) {
  final List<RelationMeaning> meanings = _meanings(tree, centerId, targetId);
  expect(meanings, hasLength(1), reason: '$centerId -> $targetId');
  return meanings.single;
}

void main() {
  group('direct spouse and sibling in-laws', () {
    test(
      'direct spouse follows explicit target sex and current state only',
      () {
        final FamilyTree tree = testTree(
          id: 'spouses',
          people: <Person>[
            testPerson('center', sex: PersonSex.male, name: 'المركز'),
            testPerson('wife', sex: PersonSex.female, name: 'الزوجة'),
            testPerson('husband', sex: PersonSex.male, name: 'الزوج'),
            testPerson('unknownSpouse', name: 'زوج بلا جنس مسجل'),
            testPerson('exWife', sex: PersonSex.female, name: 'طليقة'),
          ],
          unions: <UnionPeriod>[
            testUnion('u1', 'center', 'wife'),
            testUnion('u2', 'center', 'husband'),
            testUnion('u3', 'center', 'unknownSpouse'),
            testUnion(
              'u4',
              'center',
              'exWife',
              state: UnionState.irrevocablyDivorced,
            ),
          ],
        );

        final RelationMeaning wife = _single(tree, 'center', 'wife');
        expect(wife.code, RelationCode.wife);
        expect(
          wife.evidence,
          SpouseEvidence(union: testUnion('u1', 'center', 'wife')),
        );
        expect(_single(tree, 'wife', 'center').code, RelationCode.husband);
        expect(_single(tree, 'center', 'husband').code, RelationCode.husband);
        expect(
          _single(tree, 'center', 'unknownSpouse').code,
          RelationCode.spouseUnspecified,
        );
        expect(_meanings(tree, 'center', 'exWife'), isEmpty);
        expect(_meanings(tree, 'exWife', 'center'), isEmpty);
        expect(tree.personById(PersonId('unknownSpouse'))!.sex, isNull);
      },
    );

    test('sibling spouses need explicit sexes, confirmed lineage and a current union', () {
      final FamilyTree tree = testTree(
        id: 'siblings-spouses',
        people: <Person>[
          testPerson('f', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
          testPerson('center', sex: PersonSex.male),
          testPerson('brother', sex: PersonSex.male),
          testPerson('brotherWife', sex: PersonSex.female),
          testPerson('sister', sex: PersonSex.female),
          testPerson('sisterHusband', sex: PersonSex.male),
          testPerson('unknownSibling'),
          testPerson('unknownSiblingSpouse', sex: PersonSex.female),
          testPerson('adoptedBrother', sex: PersonSex.male),
          testPerson('adoptedWife', sex: PersonSex.female),
          testPerson('malePartnerOfBrother', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'center'),
          motherLink('m', 'center'),
          fatherLink('f', 'brother'),
          motherLink('m', 'brother'),
          fatherLink('f', 'sister'),
          motherLink('m', 'sister'),
          fatherLink('f', 'unknownSibling'),
          fatherLink('f', 'adoptedBrother', type: ParentLinkType.adoptive),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'brother', 'brotherWife'),
          testUnion('u2', 'sister', 'sisterHusband'),
          testUnion('u3', 'unknownSibling', 'unknownSiblingSpouse'),
          testUnion('u4', 'adoptedBrother', 'adoptedWife'),
          testUnion('u5', 'brother', 'malePartnerOfBrother'),
        ],
      );

      final RelationMeaning brotherInLaw = _single(
        tree,
        'center',
        'brotherWife',
      );
      expect(brotherInLaw.code, RelationCode.brothersWife);
      final SiblingSpouseEvidence brotherEvidence =
          brotherInLaw.evidence! as SiblingSpouseEvidence;
      expect(brotherEvidence.siblingId, PersonId('brother'));
      expect(brotherEvidence.union, testUnion('u1', 'brother', 'brotherWife'));
      expect(brotherEvidence.siblingEvidence.kind, SiblingKind.full);
      expect(brotherEvidence.siblingEvidence.sharedParentIds, <PersonId>[
        PersonId('f'),
        PersonId('m'),
      ]);

      final RelationMeaning sisterInLaw = _single(
        tree,
        'center',
        'sisterHusband',
      );
      expect(sisterInLaw.code, RelationCode.sistersHusband);
      final SiblingSpouseEvidence sisterEvidence =
          sisterInLaw.evidence! as SiblingSpouseEvidence;
      expect(sisterEvidence.siblingId, PersonId('sister'));
      expect(sisterEvidence.union, testUnion('u2', 'sister', 'sisterHusband'));
      expect(sisterEvidence.siblingEvidence.kind, SiblingKind.full);

      // Unknown sibling sex, adoptive siblinghood and a brother's male
      // partner never produce a wife or husband label.
      expect(_meanings(tree, 'center', 'unknownSiblingSpouse'), isEmpty);
      expect(_meanings(tree, 'center', 'adoptedWife'), isEmpty);
      expect(_meanings(tree, 'center', 'malePartnerOfBrother'), isEmpty);

      final FamilyTree ended = testTree(
        id: 'ended-sibling-spouse',
        people: tree.people,
        parentLinks: tree.parentLinks,
        unions: <UnionPeriod>[
          testUnion(
            'u1',
            'brother',
            'brotherWife',
            state: UnionState.irrevocablyDivorced,
          ),
          testUnion('u2', 'sister', 'sisterHusband'),
        ],
      );
      expect(_meanings(ended, 'center', 'brotherWife'), isEmpty);
      expect(_codes(ended, 'center', 'sisterHusband'), <RelationCode>[
        RelationCode.sistersHusband,
      ]);
    });

    test('child spouses need confirmed biological child and current union', () {
      final FamilyTree tree = testTree(
        id: 'child-spouses',
        people: <Person>[
          testPerson('parent', sex: PersonSex.male),
          testPerson('son', sex: PersonSex.male),
          testPerson('sonWife', sex: PersonSex.female),
          testPerson('daughter', sex: PersonSex.female),
          testPerson('daughterHusband', sex: PersonSex.male),
          testPerson('unknownChild'),
          testPerson('unknownChildSpouse', sex: PersonSex.female),
          testPerson('adoptedSon', sex: PersonSex.male),
          testPerson('adoptedWife', sex: PersonSex.female),
          testPerson('fosterDaughter', sex: PersonSex.female),
          testPerson('fosterHusband', sex: PersonSex.male),
          testPerson('provisionalSon', sex: PersonSex.male),
          testPerson('provisionalWife', sex: PersonSex.female),
          testPerson('reviewDaughter', sex: PersonSex.female),
          testPerson('reviewHusband', sex: PersonSex.male),
          testPerson('daughterWife', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('parent', 'son'),
          motherLink('parent', 'unknownChild'),
          fatherLink('parent', 'daughter'),
          fatherLink('parent', 'adoptedSon', type: ParentLinkType.adoptive),
          fatherLink('parent', 'fosterDaughter', type: ParentLinkType.foster),
          fatherLink(
            'parent',
            'provisionalSon',
            status: ParentLinkStatus.provisional,
          ),
          fatherLink(
            'parent',
            'reviewDaughter',
            status: ParentLinkStatus.underReview,
          ),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'son', 'sonWife'),
          testUnion('u2', 'daughter', 'daughterHusband'),
          testUnion('u3', 'unknownChild', 'unknownChildSpouse'),
          testUnion('u4', 'adoptedSon', 'adoptedWife'),
          testUnion('u5', 'fosterDaughter', 'fosterHusband'),
          testUnion('u6', 'provisionalSon', 'provisionalWife'),
          testUnion('u7', 'reviewDaughter', 'reviewHusband'),
          testUnion('u8', 'daughter', 'daughterWife'),
        ],
      );

      final RelationMeaning sonInLaw = _single(tree, 'parent', 'sonWife');
      expect(sonInLaw.code, RelationCode.sonsWife);
      final ChildSpouseEvidence sonEvidence =
          sonInLaw.evidence! as ChildSpouseEvidence;
      expect(sonEvidence.childId, PersonId('son'));
      expect(sonEvidence.union, testUnion('u1', 'son', 'sonWife'));
      expect(
        sonEvidence.childLineage,
        DirectLineageEvidence(
          link: fatherLink('parent', 'son'),
          direction: LineageDirection.targetIsChildOfCenter,
        ),
      );

      final RelationMeaning daughterInLaw = _single(
        tree,
        'parent',
        'daughterHusband',
      );
      expect(daughterInLaw.code, RelationCode.daughtersHusband);
      final ChildSpouseEvidence daughterEvidence =
          daughterInLaw.evidence! as ChildSpouseEvidence;
      expect(daughterEvidence.childId, PersonId('daughter'));
      expect(
        daughterEvidence.union,
        testUnion('u2', 'daughter', 'daughterHusband'),
      );

      for (final String spouse in <String>[
        'unknownChildSpouse',
        'adoptedWife',
        'fosterHusband',
        'provisionalWife',
        'reviewHusband',
        'daughterWife',
      ]) {
        expect(_meanings(tree, 'parent', spouse), isEmpty, reason: spouse);
      }

      final FamilyTree ended = testTree(
        id: 'ended-child-spouse',
        people: tree.people,
        parentLinks: tree.parentLinks,
        unions: <UnionPeriod>[
          testUnion(
            'u1',
            'son',
            'sonWife',
            state: UnionState.irrevocablyDivorced,
          ),
          testUnion('u2', 'daughter', 'daughterHusband'),
        ],
      );
      expect(_meanings(ended, 'parent', 'sonWife'), isEmpty);
      expect(_codes(ended, 'parent', 'daughterHusband'), <RelationCode>[
        RelationCode.daughtersHusband,
      ]);
    });
  });

  group('compound affinity and co-wives', () {
    test('co-brother-in-law and co-sister-in-law carry both unions and the sibling proof', () {
      final FamilyTree tree = testTree(
        id: 'compound',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('w', sex: PersonSex.female),
          testPerson('fw', sex: PersonSex.male),
          testPerson('mw', sex: PersonSex.female),
          testPerson('s', sex: PersonSex.female),
          testPerson('t', sex: PersonSex.male),
          testPerson('h', sex: PersonSex.male),
          testPerson('zb', sex: PersonSex.female),
          testPerson('fh', sex: PersonSex.male),
          testPerson('mh', sex: PersonSex.female),
          testPerson('b', sex: PersonSex.male),
          testPerson('salma', sex: PersonSex.female),
          testPerson('a2', sex: PersonSex.male),
          testPerson('w2', sex: PersonSex.female),
          testPerson('b2', sex: PersonSex.male),
          testPerson('t2', sex: PersonSex.male),
          testPerson('adoptedSister', sex: PersonSex.female),
          testPerson('t3', sex: PersonSex.male),
          testPerson('fosterBrother', sex: PersonSex.male),
          testPerson('salma2', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('fw', 'w'),
          motherLink('mw', 'w'),
          fatherLink('fw', 's'),
          motherLink('mw', 's'),
          fatherLink('fh', 'h'),
          motherLink('mh', 'h'),
          fatherLink('fh', 'b'),
          motherLink('mh', 'b'),
          fatherLink('fw', 'adoptedSister', type: ParentLinkType.adoptive),
          fatherLink('fh', 'fosterBrother', type: ParentLinkType.foster),
          fatherLink('fw', 'w2'),
          motherLink('mw', 'w2'),
          fatherLink('fw', 'b2'),
          motherLink('mw', 'b2'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'a', 'w'),
          testUnion('u2', 's', 't'),
          testUnion('u3', 'zb', 'h'),
          testUnion('u4', 'b', 'salma'),
          testUnion('u5', 'a2', 'w2'),
          testUnion('u6', 'b2', 't2'),
          testUnion('u7', 'adoptedSister', 't3'),
          testUnion('u8', 'fosterBrother', 'salma2'),
        ],
      );

      final RelationMeaning adil = _single(tree, 'a', 't');
      expect(adil.code, RelationCode.wifesSistersHusband);
      final SpousesSiblingSpouseEvidence adilEvidence =
          adil.evidence! as SpousesSiblingSpouseEvidence;
      expect(adilEvidence.centerUnion, testUnion('u1', 'a', 'w'));
      expect(adilEvidence.spouseId, PersonId('w'));
      expect(adilEvidence.spouseSiblingId, PersonId('s'));
      expect(adilEvidence.siblingUnion, testUnion('u2', 's', 't'));
      expect(adilEvidence.spouseSiblingEvidence.kind, SiblingKind.full);
      expect(adilEvidence.spouseSiblingEvidence.sharedParentIds, <PersonId>[
        PersonId('fw'),
        PersonId('mw'),
      ]);

      final RelationMeaning silfa = _single(tree, 'zb', 'salma');
      expect(silfa.code, RelationCode.husbandsBrothersWife);
      final SpousesSiblingSpouseEvidence silfaEvidence =
          silfa.evidence! as SpousesSiblingSpouseEvidence;
      expect(silfaEvidence.centerUnion, testUnion('u3', 'zb', 'h'));
      expect(silfaEvidence.spouseId, PersonId('h'));
      expect(silfaEvidence.spouseSiblingId, PersonId('b'));
      expect(silfaEvidence.siblingUnion, testUnion('u4', 'b', 'salma'));
      expect(silfaEvidence.spouseSiblingEvidence.kind, SiblingKind.full);

      // A wife's brother's husband is not the wife's sister's husband, and an
      // adopted sister or foster brother never creates a compound in-law.
      expect(_meanings(tree, 'a2', 't2'), isEmpty);
      expect(_meanings(tree, 'a', 't3'), isEmpty);
      expect(_meanings(tree, 'zb', 'salma2'), isEmpty);

      // The sibling tie itself belongs to SiblingRules, not to affinity rules.
      expect(_single(tree, 'a', 'w').code, RelationCode.wife);
      expect(_meanings(tree, 'w', 's'), isEmpty);
    });

    test('co-wife requires two unions with the same male spouse', () {
      final FamilyTree tree = testTree(
        id: 'co-wife',
        people: <Person>[
          testPerson('h', sex: PersonSex.male),
          testPerson('w1', sex: PersonSex.female),
          testPerson('w2', sex: PersonSex.female),
          testPerson('w3', sex: PersonSex.female),
          testPerson('maleTarget', sex: PersonSex.male),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'h', 'w1'),
          testUnion('u2', 'h', 'w2'),
          testUnion('u3', 'h', 'w3', state: UnionState.unknown),
          testUnion('u4', 'h', 'maleTarget'),
        ],
      );

      final RelationMeaning fromFirst = _single(tree, 'w1', 'w2');
      expect(fromFirst.code, RelationCode.coWife);
      expect(
        fromFirst.evidence,
        CoWifeEvidence(
          sharedSpouseId: PersonId('h'),
          centerUnion: testUnion('u1', 'h', 'w1'),
          targetUnion: testUnion('u2', 'h', 'w2'),
        ),
      );
      expect(
        _single(tree, 'w2', 'w1').evidence,
        CoWifeEvidence(
          sharedSpouseId: PersonId('h'),
          centerUnion: testUnion('u2', 'h', 'w2'),
          targetUnion: testUnion('u1', 'h', 'w1'),
        ),
      );

      expect(_codes(tree, 'h', 'w1'), <RelationCode>[RelationCode.wife]);
      expect(_codes(tree, 'h', 'w2'), <RelationCode>[RelationCode.wife]);
      expect(_codes(tree, 'w1', 'h'), <RelationCode>[RelationCode.husband]);
      expect(_meanings(tree, 'w1', 'w3'), isEmpty);
      expect(_meanings(tree, 'w2', 'w3'), isEmpty);
      expect(_meanings(tree, 'w1', 'maleTarget'), isEmpty);
      expect(_meanings(tree, 'h', 'w3'), isEmpty);
    });

    test(
      'overlapping periods prove co-wife, unknown or disjoint periods never do',
      () {
        FamilyTree pair(UnionPeriod first, UnionPeriod second) => testTree(
          id: 'temporal',
          people: <Person>[
            testPerson('h', sex: PersonSex.male),
            testPerson('w1', sex: PersonSex.female),
            testPerson('w2', sex: PersonSex.female),
          ],
          unions: <UnionPeriod>[first, second],
        );

        // Historical marriages that definitely overlap.
        expect(
          _codes(
            pair(
              testUnion(
                'u1',
                'h',
                'w1',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2006),
              ),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2003),
                end: PartialDate.year(2008),
              ),
            ),
            'w1',
            'w2',
          ),
          <RelationCode>[RelationCode.coWife],
        );

        // Consecutive marriages do not overlap.
        expect(
          _meanings(
            pair(
              testUnion(
                'u1',
                'h',
                'w1',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              ),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2006),
                end: PartialDate.year(2010),
              ),
            ),
            'w1',
            'w2',
          ),
          isEmpty,
        );

        // The end year of one and the start year of the other only touch:
        // year precision cannot establish an overlap.
        expect(
          _meanings(
            pair(
              testUnion(
                'u1',
                'h',
                'w1',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              ),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2005),
                end: PartialDate.year(2010),
              ),
            ),
            'w1',
            'w2',
          ),
          isEmpty,
        );

        // A current marriage with a recorded start overlaps a past marriage
        // only when the known boundaries prove it.
        expect(
          _codes(
            pair(
              testUnion('u1', 'h', 'w1', start: PartialDate.year(2003)),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              ),
            ),
            'w1',
            'w2',
          ),
          <RelationCode>[RelationCode.coWife],
        );
        expect(
          _meanings(
            pair(
              testUnion('u1', 'h', 'w1', start: PartialDate.year(2006)),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              ),
            ),
            'w1',
            'w2',
          ),
          isEmpty,
        );
        expect(
          _meanings(
            pair(
              testUnion('u1', 'h', 'w1', start: PartialDate.year(2005)),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              ),
            ),
            'w1',
            'w2',
          ),
          isEmpty,
        );

        // Exact day boundaries that share a day overlap; month precision with
        // the same month alone does not.
        expect(
          _codes(
            pair(
              testUnion(
                'u1',
                'h',
                'w1',
                state: UnionState.revocablyDivorced,
                start: PartialDate.day(2005, 6, 1),
                end: PartialDate.day(2005, 6, 15),
              ),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.day(2005, 6, 15),
                end: PartialDate.day(2005, 7, 1),
              ),
            ),
            'w1',
            'w2',
          ),
          <RelationCode>[RelationCode.coWife],
        );
        expect(
          _meanings(
            pair(
              testUnion(
                'u1',
                'h',
                'w1',
                state: UnionState.revocablyDivorced,
                start: PartialDate.month(2005, 1),
                end: PartialDate.month(2005, 6),
              ),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.month(2005, 6),
                end: PartialDate.month(2005, 12),
              ),
            ),
            'w1',
            'w2',
          ),
          isEmpty,
        );

        // Different calendars are never compared, and an unknown end is never
        // treated as continuing into another marriage.
        expect(
          _meanings(
            pair(
              testUnion(
                'u1',
                'h',
                'w1',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              ),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000, calendar: CalendarSystem.hijri),
                end: PartialDate.year(2005, calendar: CalendarSystem.hijri),
              ),
            ),
            'w1',
            'w2',
          ),
          isEmpty,
        );
        expect(
          _meanings(
            pair(
              testUnion(
                'u1',
                'h',
                'w1',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
              ),
              testUnion(
                'u2',
                'h',
                'w2',
                state: UnionState.revocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              ),
            ),
            'w1',
            'w2',
          ),
          isEmpty,
        );
      },
    );
  });

  group('determinism and boundaries', () {
    test(
      'chooses one deterministic proof independent of union input order',
      () {
        FamilyTree build(List<UnionPeriod> unions) => testTree(
          id: 'deterministic',
          people: <Person>[
            testPerson('f', sex: PersonSex.male),
            testPerson('center', sex: PersonSex.male),
            testPerson('b1', sex: PersonSex.male),
            testPerson('b2', sex: PersonSex.male),
            testPerson('target', sex: PersonSex.female),
            testPerson('other', sex: PersonSex.female),
          ],
          parentLinks: <ParentLink>[
            fatherLink('f', 'center'),
            fatherLink('f', 'b1'),
            fatherLink('f', 'b2'),
          ],
          unions: unions,
        );

        final UnionPeriod u1 = testUnion('u1', 'b1', 'target');
        final UnionPeriod u2 = testUnion('u2', 'b2', 'target');
        final FamilyTree forward = build(<UnionPeriod>[u1, u2]);
        final FamilyTree reversed = build(<UnionPeriod>[u2, u1]);

        final RelationMeaning first = _single(forward, 'center', 'target');
        final RelationMeaning second = _single(reversed, 'center', 'target');
        expect(first.code, RelationCode.brothersWife);
        expect(first, second);
        final SiblingSpouseEvidence evidence =
            first.evidence! as SiblingSpouseEvidence;
        expect(evidence.siblingId, PersonId('b1'));
        expect(evidence.union, u1);
        expect(_single(reversed, 'center', 'target').evidence, evidence);

        // A self pair never produces an affinity meaning.
        expect(_meanings(forward, 'center', 'center'), isEmpty);
        expect(_meanings(forward, 'target', 'target'), isEmpty);
      },
    );

    test('evidence values compare by value and stay immutable', () {
      final UnionPeriod u1 = testUnion('u1', 'h', 'w1');
      final UnionPeriod u2 = testUnion('u2', 'h', 'w2');
      expect(SpouseEvidence(union: u1), SpouseEvidence(union: u1));
      expect(
        SpouseEvidence(union: u1).hashCode,
        SpouseEvidence(union: u1).hashCode,
      );
      expect(SpouseEvidence(union: u1), isNot(SpouseEvidence(union: u2)));
      expect(
        SpouseEvidence(union: u1).toString(),
        contains('SpouseEvidence(u1)'),
      );
      final CoWifeEvidence coWife = CoWifeEvidence(
        sharedSpouseId: PersonId('h'),
        centerUnion: u1,
        targetUnion: u2,
      );
      expect(
        coWife,
        CoWifeEvidence(
          sharedSpouseId: PersonId('h'),
          centerUnion: u1,
          targetUnion: u2,
        ),
      );
      expect(coWife.hashCode, coWife.hashCode);
      expect(coWife.toString(), contains('CoWifeEvidence(h, u1, u2)'));
    });
  });
}
