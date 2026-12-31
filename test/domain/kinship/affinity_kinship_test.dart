import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

KinshipResolution _resolve(FamilyTree tree, String centerId, String targetId) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

List<RelationCode> _codes(FamilyTree tree, String centerId, String targetId) =>
    _resolve(
      tree,
      centerId,
      targetId,
    ).meanings.map((RelationMeaning meaning) => meaning.code).toList();

RelationMeaning _meaningFor(
  FamilyTree tree,
  String centerId,
  String targetId,
  RelationCode code,
) {
  final List<RelationMeaning> matches = _resolve(
    tree,
    centerId,
    targetId,
  ).meanings.where((RelationMeaning meaning) => meaning.code == code).toList();
  expect(matches, hasLength(1), reason: '$centerId -> $targetId ${code.code}');
  return matches.single;
}

FamilyTree _replaceUnions(FamilyTree source, List<UnionPeriod> unions) =>
    FamilyTree.fromParts(
      id: source.id,
      name: source.name,
      ownerId: source.ownerId,
      people: source.people,
      parentLinks: source.parentLinks,
      unions: unions,
    );

UnionPeriod _endedUnion(
  UnionPeriod source, {
  UnionState state = UnionState.irrevocablyDivorced,
  PartialDate? start,
  PartialDate? end,
}) => UnionPeriod(
  id: source.id,
  personAId: source.personAId,
  personBId: source.personBId,
  state: state,
  start: start,
  end: end,
);

void main() {
  late QaFamilyDataset dataset;
  late QaFamilyTree baseSource;
  late FamilyTree base;
  late FamilyTree affinity;
  late FamilyTree unknown;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
    baseSource = dataset.treeById('base')!;
    base = domainTreeFromFixture(baseSource);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  group('fixtures after N10', () {
    test('resolves every base expectation including spouse and in-laws', () {
      expect(baseSource.expectations, hasLength(12));
      for (final QaExpectation expectation in baseSource.expectations) {
        final KinshipResolution resolution = _resolve(
          base,
          expectation.centerId,
          expectation.targetId,
        );
        expect(
          resolution.meanings,
          hasLength(1),
          reason: '${expectation.centerId} -> ${expectation.targetId}',
        );
        expect(
          resolution.primaryCode.code,
          expectation.requiredMeanings.single,
          reason: '${expectation.centerId} -> ${expectation.targetId}',
        );
        expect(resolution.primary.evidence, isNotNull);
        expect(resolution.isUndetermined, isFalse);
      }

      final RelationMeaning wife = _meaningFor(
        base,
        'p3',
        'p6',
        RelationCode.wife,
      );
      expect(wife.evidence, isA<SpouseEvidence>());
      expect(
        (wife.evidence! as SpouseEvidence).union,
        testUnion('u1', 'p3', 'p6'),
      );

      final RelationMeaning brothersWife = _meaningFor(
        base,
        'p4',
        'p6',
        RelationCode.brothersWife,
      );
      final SiblingSpouseEvidence evidence =
          brothersWife.evidence! as SiblingSpouseEvidence;
      expect(evidence.siblingId, PersonId('p3'));
      expect(evidence.siblingEvidence.kind, SiblingKind.full);
      expect(evidence.union, testUnion('u1', 'p3', 'p6'));

      // Parenthood still never creates a marriage between the parents; F7
      // returns only the confirmed composed path through their shared child.
      final KinshipResolution parents = _resolve(base, 'p1', 'p2');
      expect(parents.primaryCode, RelationCode.composedPath);
      expect(
        parents.meanings.map((RelationMeaning meaning) => meaning.code),
        isNot(contains(RelationCode.wife)),
      );
    });

    test('resolves every affinity expectation with two independent proofs', () {
      final QaFamilyTree affinitySource = dataset.treeById('affinity')!;
      expect(affinitySource.expectations, hasLength(2));
      for (final QaExpectation expectation in affinitySource.expectations) {
        final KinshipResolution resolution = _resolve(
          affinity,
          expectation.centerId,
          expectation.targetId,
        );
        expect(
          resolution.meanings.map((RelationMeaning m) => m.code.code).toList(),
          orderedEquals(expectation.requiredMeanings),
          reason: '${expectation.centerId} -> ${expectation.targetId}',
        );
        for (final RelationMeaning meaning in resolution.meanings) {
          expect(meaning.evidence, isNotNull);
        }
      }

      expect(_codes(affinity, 'p1', 'p5'), <RelationCode>[
        RelationCode.sistersHusband,
        RelationCode.wifesSistersHusband,
      ]);
      final RelationMeaning sistersHusband = _meaningFor(
        affinity,
        'p1',
        'p5',
        RelationCode.sistersHusband,
      );
      final SiblingSpouseEvidence sistersHusbandEvidence =
          sistersHusband.evidence! as SiblingSpouseEvidence;
      expect(sistersHusbandEvidence.siblingId, PersonId('p3'));
      expect(sistersHusbandEvidence.union, testUnion('u2', 'p3', 'p5'));

      final RelationMeaning wifesSistersHusband = _meaningFor(
        affinity,
        'p1',
        'p5',
        RelationCode.wifesSistersHusband,
      );
      final SpousesSiblingSpouseEvidence adilEvidence =
          wifesSistersHusband.evidence! as SpousesSiblingSpouseEvidence;
      expect(adilEvidence.centerUnion, testUnion('u1', 'p1', 'p2'));
      expect(adilEvidence.spouseId, PersonId('p2'));
      expect(adilEvidence.spouseSiblingId, PersonId('p4'));
      expect(adilEvidence.siblingUnion, testUnion('u3', 'p4', 'p5'));
      expect(adilEvidence.spouseSiblingEvidence.sharedParentIds, <PersonId>[
        PersonId('p7'),
      ]);

      final RelationMeaning coWife = _meaningFor(
        affinity,
        'p3',
        'p4',
        RelationCode.coWife,
      );
      expect(
        coWife.evidence,
        CoWifeEvidence(
          sharedSpouseId: PersonId('p5'),
          centerUnion: testUnion('u2', 'p3', 'p5'),
          targetUnion: testUnion('u3', 'p4', 'p5'),
        ),
      );
      expect(_codes(affinity, 'p4', 'p3'), <RelationCode>[RelationCode.coWife]);
    });

    test('keeps every unknown tree fixture expectation resolved', () {
      final QaFamilyTree unknownSource = dataset.treeById('unknown')!;
      expect(unknownSource.expectations, hasLength(3));
      for (final QaExpectation expectation in unknownSource.expectations) {
        final KinshipResolution resolution = _resolve(
          unknown,
          expectation.centerId,
          expectation.targetId,
        );
        expect(resolution.meanings, hasLength(1));
        expect(
          resolution.primaryCode.code,
          expectation.requiredMeanings.single,
          reason: '${expectation.centerId} -> ${expectation.targetId}',
        );
      }
      expect(_resolve(unknown, 'p1', 'p1').isUndetermined, isTrue);
    });
  });

  group('K02 affinity and ending one marriage', () {
    test('Basil is both sister-in-law and co-brother-in-law, then only the first remains', () {
      expect(_codes(affinity, 'p1', 'p5'), <RelationCode>[
        RelationCode.sistersHusband,
        RelationCode.wifesSistersHusband,
      ]);

      final UnionPeriod hudaBasel = affinity.unions.singleWhere(
        (UnionPeriod union) =>
            union.involves(PersonId('p4')) && union.involves(PersonId('p5')),
      );
      final FamilyTree endedHudaOnly = _replaceUnions(affinity, <UnionPeriod>[
        for (final UnionPeriod union in affinity.unions)
          if (union.id == hudaBasel.id)
            _endedUnion(union, state: UnionState.irrevocablyDivorced)
          else
            union,
      ]);

      expect(_codes(endedHudaOnly, 'p1', 'p5'), <RelationCode>[
        RelationCode.sistersHusband,
      ]);
      final RelationMeaning remaining = _resolve(
        endedHudaOnly,
        'p1',
        'p5',
      ).primary;
      expect(remaining.evidence, isA<SiblingSpouseEvidence>());
      expect(
        (remaining.evidence! as SiblingSpouseEvidence).union,
        testUnion('u2', 'p3', 'p5'),
      );
      expect(
        _resolve(endedHudaOnly, 'p4', 'p5').primaryCode,
        RelationCode.composedPath,
      );

      // Khalid in base is untouched and still sees his brother's wife.
      expect(_codes(base, 'p4', 'p6'), <RelationCode>[
        RelationCode.brothersWife,
      ]);
      expect(base.people, hasLength(8));
      expect(base.unions, hasLength(1));
      expect(_codes(affinity, 'p4', 'p6'), <RelationCode>[
        RelationCode.composedPath,
      ]);
    });
  });

  group('K04 marriages across time', () {
    UnionPeriod unionOf(FamilyTree source, String a, String b) =>
        source.unions.singleWhere(
          (UnionPeriod union) =>
              union.involves(PersonId(a)) && union.involves(PersonId(b)),
        );

    test(
      'non-overlapping marriage periods never make Ahmad and Basil adil',
      () {
        final UnionPeriod ahmadMaryam = unionOf(affinity, 'p1', 'p2');
        final UnionPeriod baselHuda = unionOf(affinity, 'p4', 'p5');
        final FamilyTree separated = _replaceUnions(affinity, <UnionPeriod>[
          for (final UnionPeriod union in affinity.unions)
            if (union.id == ahmadMaryam.id)
              _endedUnion(
                union,
                state: UnionState.irrevocablyDivorced,
                start: PartialDate.year(2000),
                end: PartialDate.year(2005),
              )
            else if (union.id == baselHuda.id)
              _endedUnion(
                union,
                state: UnionState.irrevocablyDivorced,
                start: PartialDate.year(2010),
                end: PartialDate.year(2015),
              )
            else
              union,
        ]);

        expect(_codes(separated, 'p1', 'p5'), <RelationCode>[
          RelationCode.sistersHusband,
        ]);
        expect(_resolve(separated, 'p1', 'p2').isUndetermined, isTrue);
      },
    );

    test('touching start and end years leave overlap undetermined', () {
      final UnionPeriod ahmadMaryam = unionOf(affinity, 'p1', 'p2');
      final UnionPeriod baselHuda = unionOf(affinity, 'p4', 'p5');
      final FamilyTree touching = _replaceUnions(affinity, <UnionPeriod>[
        for (final UnionPeriod union in affinity.unions)
          if (union.id == ahmadMaryam.id)
            _endedUnion(
              union,
              state: UnionState.revocablyDivorced,
              start: PartialDate.year(2000),
              end: PartialDate.year(2005),
            )
          else if (union.id == baselHuda.id)
            _endedUnion(
              union,
              state: UnionState.revocablyDivorced,
              start: PartialDate.year(2005),
              end: PartialDate.year(2010),
            )
          else
            union,
      ]);

      expect(
        _meaningFor(touching, 'p1', 'p5', RelationCode.sistersHusband).code,
        RelationCode.sistersHusband,
      );
      expect(
        _resolve(touching, 'p1', 'p5').meanings
            .where(
              (RelationMeaning meaning) =>
                  meaning.code == RelationCode.wifesSistersHusband,
            )
            .toList(),
        isEmpty,
      );
    });

    test('definite historical overlap proves the co-brother-in-law tie', () {
      final UnionPeriod ahmadMaryam = unionOf(affinity, 'p1', 'p2');
      final UnionPeriod baselHuda = unionOf(affinity, 'p4', 'p5');
      final FamilyTree overlapped = _replaceUnions(affinity, <UnionPeriod>[
        for (final UnionPeriod union in affinity.unions)
          if (union.id == ahmadMaryam.id)
            _endedUnion(
              union,
              state: UnionState.revocablyDivorced,
              start: PartialDate.year(2000),
              end: PartialDate.year(2006),
            )
          else if (union.id == baselHuda.id)
            _endedUnion(
              union,
              state: UnionState.revocablyDivorced,
              start: PartialDate.year(2005),
              end: PartialDate.year(2010),
            )
          else
            union,
      ]);

      expect(_codes(overlapped, 'p1', 'p5'), <RelationCode>[
        RelationCode.sistersHusband,
        RelationCode.wifesSistersHusband,
      ]);
      final RelationMeaning adil = _meaningFor(
        overlapped,
        'p1',
        'p5',
        RelationCode.wifesSistersHusband,
      );
      final SpousesSiblingSpouseEvidence evidence =
          adil.evidence! as SpousesSiblingSpouseEvidence;
      expect(evidence.centerUnion.state, UnionState.revocablyDivorced);
      expect(evidence.centerUnion.start, PartialDate.year(2000));
      expect(evidence.centerUnion.end, PartialDate.year(2006));
      expect(evidence.siblingUnion.state, UnionState.revocablyDivorced);
      expect(evidence.siblingUnion.start, PartialDate.year(2005));
      expect(evidence.siblingUnion.end, PartialDate.year(2010));
    });

    test('two consecutive wives then remarriage to the first: no co-wife and no duplicate wife', () {
      Person man() => testPerson('h', sex: PersonSex.male, name: 'الزوج');
      Person firstWife() =>
          testPerson('w1', sex: PersonSex.female, name: 'الزوجة الأولى');
      Person secondWife() =>
          testPerson('w2', sex: PersonSex.female, name: 'الزوجة الثانية');

      final FamilyTree consecutiveThenRemarried = testTree(
        id: 'remarriage',
        people: <Person>[man(), firstWife(), secondWife()],
        unions: <UnionPeriod>[
          testUnion(
            'u1',
            'h',
            'w1',
            state: UnionState.irrevocablyDivorced,
            start: PartialDate.year(2000),
            end: PartialDate.year(2005),
          ),
          testUnion(
            'u2',
            'h',
            'w2',
            state: UnionState.irrevocablyDivorced,
            start: PartialDate.year(2006),
            end: PartialDate.year(2010),
          ),
          testUnion('u3', 'h', 'w1', start: PartialDate.year(2011)),
        ],
      );

      final List<RelationMeaning> wifeMeanings = _resolve(
        consecutiveThenRemarried,
        'h',
        'w1',
      ).meanings;
      expect(wifeMeanings, hasLength(1));
      expect(wifeMeanings.single.code, RelationCode.wife);
      expect(
        (wifeMeanings.single.evidence! as SpouseEvidence).union,
        testUnion('u3', 'h', 'w1', start: PartialDate.year(2011)),
      );
      expect(
        _resolve(consecutiveThenRemarried, 'h', 'w2').isUndetermined,
        isTrue,
      );
      expect(
        _resolve(consecutiveThenRemarried, 'w1', 'w2').isUndetermined,
        isTrue,
      );
      expect(
        _resolve(consecutiveThenRemarried, 'w2', 'w1').isUndetermined,
        isTrue,
      );

      // Even two historical marriages whose boundary years touch do not prove
      // a co-wife relation.
      final FamilyTree touchingWives = testTree(
        id: 'touching-wives',
        people: <Person>[man(), firstWife(), secondWife()],
        unions: <UnionPeriod>[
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
        ],
      );
      expect(
        _resolve(
          touchingWives,
          'w1',
          'w2',
        ).meanings.map((RelationMeaning m) => m.code),
        isNot(contains(RelationCode.coWife)),
      );
    });
  });

  group('A06 and A07 acceptance examples', () {
    test('A06 wife sister husband is adil; daughter and sister husbands are distinct sons-in-law', () {
      // Adil (wife's sister's husband) and the sister's husband are different
      // meanings with independent proofs.
      final RelationMeaning adil = _meaningFor(
        affinity,
        'p1',
        'p5',
        RelationCode.wifesSistersHusband,
      );
      final RelationMeaning sistersHusband = _meaningFor(
        affinity,
        'p1',
        'p5',
        RelationCode.sistersHusband,
      );
      expect(adil.evidence, isA<SpousesSiblingSpouseEvidence>());
      expect(sistersHusband.evidence, isA<SiblingSpouseEvidence>());
      expect(adil.code, isNot(sistersHusband.code));
      expect(adil.evidence, isNot(sistersHusband.evidence));

      final FamilyTree tree = FamilyTree.fromParts(
        id: FamilyTreeId('a06'),
        name: 'a06',
        people: <Person>[
          ...base.people,
          testPerson('p9', sex: PersonSex.male, name: 'زوج الابنة'),
          testPerson('p10', sex: PersonSex.male, name: 'زوج الأخت'),
        ],
        parentLinks: base.parentLinks,
        unions: <UnionPeriod>[
          ...base.unions,
          testUnion('u2', 'p8', 'p9'),
          testUnion('u3', 'p5', 'p10'),
        ],
      );

      // p3 Ahmad: p8 is his confirmed biological daughter; p9 her husband.
      final RelationMeaning daughterHusband = _meaningFor(
        tree,
        'p3',
        'p9',
        RelationCode.daughtersHusband,
      );
      expect(_codes(tree, 'p3', 'p9'), <RelationCode>[
        RelationCode.daughtersHusband,
      ]);
      final ChildSpouseEvidence daughterEvidence =
          daughterHusband.evidence! as ChildSpouseEvidence;
      expect(daughterEvidence.childId, PersonId('p8'));
      expect(daughterEvidence.union, testUnion('u2', 'p8', 'p9'));
      expect(
        daughterEvidence.childLineage,
        DirectLineageEvidence(
          link: fatherLink('p3', 'p8'),
          direction: LineageDirection.targetIsChildOfCenter,
        ),
      );

      // p5 Sara is Ahmad's full sister; p10 her husband.
      final RelationMeaning sisterHusband = _meaningFor(
        tree,
        'p3',
        'p10',
        RelationCode.sistersHusband,
      );
      expect(_codes(tree, 'p3', 'p10'), <RelationCode>[
        RelationCode.sistersHusband,
      ]);
      final SiblingSpouseEvidence sisterEvidence =
          sisterHusband.evidence! as SiblingSpouseEvidence;
      expect(sisterEvidence.siblingId, PersonId('p5'));
      expect(sisterEvidence.siblingEvidence.kind, SiblingKind.full);
      expect(sisterEvidence.union, testUnion('u3', 'p5', 'p10'));

      // Both are distinct son-in-law meanings with different explanations.
      expect(daughterHusband.code, isNot(sisterHusband.code));
      expect(daughterHusband.evidence, isNot(sisterHusband.evidence));
    });

    test('A07 husband brother wife is silfa; simultaneous wives are co-wives; consecutive are not', () {
      final FamilyTree silfaTree = testTree(
        id: 'silfa',
        people: <Person>[
          testPerson('zaynab', sex: PersonSex.female, name: 'زينب'),
          testPerson('ali', sex: PersonSex.male, name: 'علي'),
          testPerson('fahad', sex: PersonSex.male, name: 'فهد'),
          testPerson('haya', sex: PersonSex.female, name: 'هيا'),
          testPerson('hassan', sex: PersonSex.male, name: 'حسن'),
          testPerson('salma', sex: PersonSex.female, name: 'سلمى'),
          testPerson('khalid', sex: PersonSex.male, name: 'خالد'),
          testPerson('muna', sex: PersonSex.female, name: 'منى'),
          testPerson('zaynabFather', sex: PersonSex.male, name: 'والد زينب'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('fahad', 'ali'),
          motherLink('haya', 'ali'),
          fatherLink('fahad', 'hassan'),
          motherLink('haya', 'hassan'),
          fatherLink('zaynabFather', 'zaynab'),
          fatherLink('zaynabFather', 'khalid'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'zaynab', 'ali'),
          testUnion('u2', 'hassan', 'salma'),
          testUnion('u3', 'khalid', 'muna'),
        ],
      );

      final RelationMeaning silfa = _meaningFor(
        silfaTree,
        'zaynab',
        'salma',
        RelationCode.husbandsBrothersWife,
      );
      expect(_codes(silfaTree, 'zaynab', 'salma'), <RelationCode>[
        RelationCode.husbandsBrothersWife,
      ]);
      final SpousesSiblingSpouseEvidence evidence =
          silfa.evidence! as SpousesSiblingSpouseEvidence;
      expect(evidence.centerUnion, testUnion('u1', 'zaynab', 'ali'));
      expect(evidence.spouseId, PersonId('ali'));
      expect(evidence.spouseSiblingId, PersonId('hassan'));
      expect(evidence.siblingUnion, testUnion('u2', 'hassan', 'salma'));
      expect(evidence.spouseSiblingEvidence.kind, SiblingKind.full);
      expect(evidence.spouseSiblingEvidence.sharedParentIds, <PersonId>[
        PersonId('fahad'),
        PersonId('haya'),
      ]);
      expect(_codes(silfaTree, 'salma', 'zaynab'), <RelationCode>[
        RelationCode.husbandsBrothersWife,
      ]);

      // The wife's own brother's wife is the ordinary brothers_wife meaning,
      // not silfa.
      expect(_codes(silfaTree, 'zaynab', 'muna'), <RelationCode>[
        RelationCode.brothersWife,
      ]);
      final SiblingSpouseEvidence ownBrotherWife =
          _resolve(silfaTree, 'zaynab', 'muna').primary.evidence!
              as SiblingSpouseEvidence;
      expect(ownBrotherWife.siblingId, PersonId('khalid'));
      expect(ownBrotherWife.union, testUnion('u3', 'khalid', 'muna'));

      // Two current wives of one man are co-wives in both directions.
      final FamilyTree polygamy = testTree(
        id: 'co-wives',
        people: <Person>[
          testPerson('h', sex: PersonSex.male, name: 'الزوج'),
          testPerson('w1', sex: PersonSex.female, name: 'الزوجة الأولى'),
          testPerson('w2', sex: PersonSex.female, name: 'الزوجة الثانية'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'h', 'w1'),
          testUnion('u2', 'h', 'w2'),
        ],
      );
      expect(_codes(polygamy, 'w1', 'w2'), <RelationCode>[RelationCode.coWife]);
      expect(
        _meaningFor(polygamy, 'w1', 'w2', RelationCode.coWife).evidence,
        CoWifeEvidence(
          sharedSpouseId: PersonId('h'),
          centerUnion: testUnion('u1', 'h', 'w1'),
          targetUnion: testUnion('u2', 'h', 'w2'),
        ),
      );
      expect(
        _meaningFor(polygamy, 'w2', 'w1', RelationCode.coWife).evidence,
        CoWifeEvidence(
          sharedSpouseId: PersonId('h'),
          centerUnion: testUnion('u2', 'h', 'w2'),
          targetUnion: testUnion('u1', 'h', 'w1'),
        ),
      );
      expect(_codes(polygamy, 'h', 'w1'), <RelationCode>[RelationCode.wife]);
      expect(_codes(polygamy, 'h', 'w2'), <RelationCode>[RelationCode.wife]);

      // Consecutive marriages never establish co-wifehood.
      final FamilyTree consecutive = testTree(
        id: 'consecutive-wives',
        people: polygamy.people,
        unions: <UnionPeriod>[
          testUnion(
            'u1',
            'h',
            'w1',
            state: UnionState.irrevocablyDivorced,
            start: PartialDate.year(2000),
            end: PartialDate.year(2005),
          ),
          testUnion(
            'u2',
            'h',
            'w2',
            state: UnionState.irrevocablyDivorced,
            start: PartialDate.year(2006),
            end: PartialDate.year(2010),
          ),
        ],
      );
      expect(_resolve(consecutive, 'w1', 'w2').isUndetermined, isTrue);
      expect(_resolve(consecutive, 'w2', 'w1').isUndetermined, isTrue);
      expect(_resolve(consecutive, 'h', 'w1').isUndetermined, isTrue);
      expect(_resolve(consecutive, 'h', 'w2').isUndetermined, isTrue);
    });
  });

  group('determinism and isolation', () {
    test('affinity results are unchanged when people, links and unions are reordered', () {
      final FamilyTree reordered = FamilyTree.fromParts(
        id: affinity.id,
        name: affinity.name,
        ownerId: affinity.ownerId,
        people: affinity.people.reversed.toList(),
        parentLinks: affinity.parentLinks.reversed.toList(),
        unions: affinity.unions.reversed.toList(),
      );
      final KinshipEngine original = KinshipEngine(affinity);
      final KinshipEngine shuffled = KinshipEngine(reordered);

      for (final Person center in affinity.people) {
        for (final Person target in affinity.people) {
          expect(
            shuffled.resolve(centerId: center.id, targetId: target.id),
            original.resolve(centerId: center.id, targetId: target.id),
            reason: '${center.id.value} -> ${target.id.value}',
          );
        }
      }
    });

    test('same identifiers in base and affinity stay isolated', () {
      expect(_codes(base, 'p1', 'p3'), <RelationCode>[RelationCode.son]);
      expect(_codes(affinity, 'p1', 'p3'), <RelationCode>[
        RelationCode.sisterUnspecified,
      ]);
      expect(_codes(base, 'p4', 'p6'), <RelationCode>[
        RelationCode.brothersWife,
      ]);
      expect(_codes(affinity, 'p4', 'p6'), <RelationCode>[
        RelationCode.composedPath,
      ]);
    });
  });
}
