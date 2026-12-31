import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/domain/kinship/search_limits.dart';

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

List<RelationCode> _codes(FamilyTree tree, String centerId, String targetId) =>
    _resolve(
      tree,
      centerId,
      targetId,
    ).meanings.map((RelationMeaning meaning) => meaning.code).toList();

FamilyTree _replaceUnions(FamilyTree source, List<UnionPeriod> unions) =>
    FamilyTree.fromParts(
      id: source.id,
      name: source.name,
      ownerId: source.ownerId,
      people: source.people,
      parentLinks: source.parentLinks,
      unions: unions,
    );

UnionPeriod _endedUnion(UnionPeriod source) => UnionPeriod(
  id: source.id,
  personAId: source.personAId,
  personBId: source.personBId,
  state: UnionState.irrevocablyDivorced,
  start: source.start,
  end: source.end,
);

RelationExplanationStep _step(
  String from,
  String to,
  RelationExplanationStepKind kind, {
  ParentLink? parentLink,
  UnionPeriod? union,
}) => RelationExplanationStep(
  fromPersonId: PersonId(from),
  toPersonId: PersonId(to),
  kind: kind,
  parentLink: parentLink,
  union: union,
);

/// K08: Maryam's father is a brother of Muhammad in `base`, so Maryam is
/// Ahmad's paternal cousin while remaining his wife.
FamilyTree _k08Tree(FamilyTree base) {
  FamilyTree tree = acceptedTree(
    base.tryAddPerson(testPerson('p9', sex: PersonSex.male)),
  );
  tree = acceptedTree(
    tree.tryAddPerson(testPerson('p10', sex: PersonSex.male)),
  );
  tree = acceptedTree(tree.tryAddParentLink(fatherLink('p10', 'p1')));
  tree = acceptedTree(tree.tryAddParentLink(fatherLink('p10', 'p9')));
  tree = acceptedTree(tree.tryAddParentLink(fatherLink('p9', 'p6')));
  return tree;
}

/// A08: Maryam is Ahmad's wife, paternal uncle's daughter and maternal
/// aunt's daughter. She stays one person record with three distinct relations.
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

/// B03: fathers are full brothers and mothers are full sisters, so the two
/// shared grandparent couples must not multiply the relation count.
FamilyTree _b03Tree() => testTree(
  id: 'b03',
  people: <Person>[
    testPerson('g1f', sex: PersonSex.male),
    testPerson('g1m', sex: PersonSex.female),
    testPerson('f1', sex: PersonSex.male),
    testPerson('f2', sex: PersonSex.male),
    testPerson('g2f', sex: PersonSex.male),
    testPerson('g2m', sex: PersonSex.female),
    testPerson('m1', sex: PersonSex.female),
    testPerson('m2', sex: PersonSex.female),
    testPerson('c', sex: PersonSex.male),
    testPerson('t', sex: PersonSex.male),
    testPerson('td', sex: PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    fatherLink('g1f', 'f1'),
    motherLink('g1m', 'f1'),
    fatherLink('g1f', 'f2'),
    motherLink('g1m', 'f2'),
    fatherLink('g2f', 'm1'),
    motherLink('g2m', 'm1'),
    fatherLink('g2f', 'm2'),
    motherLink('g2m', 'm2'),
    fatherLink('f1', 'c'),
    motherLink('m1', 'c'),
    fatherLink('f2', 't'),
    motherLink('m2', 't'),
    fatherLink('f2', 'td'),
    motherLink('m2', 'td'),
  ],
);

void main() {
  late QaFamilyDataset dataset;
  late FamilyTree base;
  late FamilyTree affinity;
  late FamilyTree unknown;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  group('N12 acceptance scenarios', () {
    test('K08 wife and paternal cousin show two relations, +1 counter and independent paths', () {
      final FamilyTree tree = _k08Tree(base);
      final KinshipResolution resolution = _resolve(tree, 'p3', 'p6');

      expect(
        resolution.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[RelationCode.wife, RelationCode.paternalUncleDaughter],
      );
      expect(resolution.primaryCode, RelationCode.wife);
      expect(resolution.provenRelationCount, 2);
      expect(resolution.additionalRelationCount, 1);
      expect(resolution.hasAdditionalRelations, isTrue);
      expect(resolution.explanations, hasLength(2));

      final RelationExplanation wifePath = resolution.explanations[0];
      expect(wifePath.code, RelationCode.wife);
      expect(wifePath.evidence, isA<SpouseEvidence>());
      expect(wifePath.steps, <RelationExplanationStep>[
        _step(
          'p3',
          'p6',
          RelationExplanationStepKind.spouse,
          union: testUnion('u1', 'p3', 'p6'),
        ),
      ]);

      final RelationExplanation cousinPath = resolution.explanations[1];
      expect(cousinPath.code, RelationCode.paternalUncleDaughter);
      expect(cousinPath.evidence, isA<LineagePathEvidence>());
      expect(cousinPath.steps, <RelationExplanationStep>[
        _step(
          'p3',
          'p1',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p1', 'p3'),
        ),
        _step(
          'p1',
          'p10',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p10', 'p1'),
        ),
        _step(
          'p10',
          'p9',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p10', 'p9'),
        ),
        _step(
          'p9',
          'p6',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p9', 'p6'),
        ),
      ]);
      expect(cousinPath.steps, isNot(wifePath.steps));

      // The two shared children do not add a third relation between the
      // parents: the counter stays at one extra relation.
      expect(_codes(tree, 'p3', 'p7'), <RelationCode>[
        RelationCode.son,
        RelationCode.paternalDistantCousinMale,
      ]);
      expect(_codes(tree, 'p3', 'p8'), <RelationCode>[
        RelationCode.daughter,
        RelationCode.paternalDistantCousinFemale,
      ]);
      final KinshipResolution again = _resolve(tree, 'p3', 'p6');
      expect(again.meanings, hasLength(2));
      expect(again.additionalRelationCount, 1);

      // Removing the marriage alone keeps the cousin relation and both
      // children's mother while dropping the extra counter.
      final FamilyTree withoutUnion = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        ownerId: tree.ownerId,
        people: tree.people,
        parentLinks: tree.parentLinks,
      );
      expect(withoutUnion.unions, isEmpty);
      final KinshipResolution bloodOnly = _resolve(withoutUnion, 'p3', 'p6');
      expect(
        bloodOnly.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[RelationCode.paternalUncleDaughter],
      );
      expect(bloodOnly.provenRelationCount, 1);
      expect(bloodOnly.additionalRelationCount, 0);
      expect(bloodOnly.hasAdditionalRelations, isFalse);
      expect(bloodOnly.explanations, hasLength(1));
      expect(bloodOnly.explanations.single.steps, cousinPath.steps);
      expect(bloodOnly.explanations.single.evidence, cousinPath.evidence);
      // Motherhood stays primary; the maternal cousin path through Ahmad's
      // side remains as a second distant-blood meaning already derived in N09.
      expect(_codes(withoutUnion, 'p7', 'p6'), <RelationCode>[
        RelationCode.mother,
        RelationCode.paternalDistantCousinFemale,
      ]);
      expect(
        _resolve(withoutUnion, 'p7', 'p6').primaryCode,
        RelationCode.mother,
      );
      expect(_codes(withoutUnion, 'p8', 'p6'), <RelationCode>[
        RelationCode.mother,
        RelationCode.paternalDistantCousinFemale,
      ]);
      expect(
        _resolve(withoutUnion, 'p8', 'p6').primaryCode,
        RelationCode.mother,
      );
      expect(_codes(withoutUnion, 'p6', 'p7'), <RelationCode>[
        RelationCode.son,
        RelationCode.paternalDistantCousinMale,
      ]);
      expect(_codes(withoutUnion, 'p6', 'p8'), <RelationCode>[
        RelationCode.daughter,
        RelationCode.paternalDistantCousinFemale,
      ]);

      // The ranked result with two independent paths is input-order invariant.
      final FamilyTree reordered = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        ownerId: tree.ownerId,
        people: tree.people.reversed.toList(),
        parentLinks: tree.parentLinks.reversed.toList(),
        unions: tree.unions.reversed.toList(),
      );
      expect(_resolve(reordered, 'p3', 'p6'), resolution);
      expect(_resolve(reordered, 'p6', 'p3').meanings, hasLength(2));
      expect(_codes(tree, 'p6', 'p3'), <RelationCode>[
        RelationCode.husband,
        RelationCode.paternalUncleSon,
      ]);
      expect(base.people, hasLength(8));
      expect(base.hasPerson(PersonId('p9')), isFalse);
    });

    test('A08 three distinct relations show a +2 counter without duplicating her profile', () {
      final FamilyTree tree = _a08Tree();
      expect(
        tree.people.where((Person p) => p.id == PersonId('maryam')),
        hasLength(1),
      );
      final KinshipResolution resolution = _resolve(tree, 'ahmad', 'maryam');

      expect(
        resolution.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[
          RelationCode.wife,
          RelationCode.paternalUncleDaughter,
          RelationCode.maternalAuntDaughter,
        ],
      );
      expect(resolution.targetId, PersonId('maryam'));
      expect(resolution.provenRelationCount, 3);
      expect(resolution.additionalRelationCount, 2);
      expect(resolution.hasAdditionalRelations, isTrue);
      expect(resolution.explanations, hasLength(5));
      expect(
        resolution.explanations.where(
          (RelationExplanation e) => e.code == RelationCode.wife,
        ),
        hasLength(1),
      );
      expect(
        resolution.explanations
            .where(
              (RelationExplanation e) =>
                  e.code == RelationCode.paternalUncleDaughter,
            )
            .length,
        2,
      );
      expect(
        resolution.explanations
            .where(
              (RelationExplanation e) =>
                  e.code == RelationCode.maternalAuntDaughter,
            )
            .length,
        2,
      );
      for (final RelationExplanation explanation in resolution.explanations) {
        expect(explanation.centerId, PersonId('ahmad'));
        expect(explanation.targetId, PersonId('maryam'));
        expect(explanation.steps.first.fromPersonId, PersonId('ahmad'));
        expect(explanation.steps.last.toPersonId, PersonId('maryam'));
      }
      for (final RelationMeaning meaning in resolution.meanings) {
        expect(
          meaning.evidences.toSet().length,
          meaning.evidenceCount,
          reason: meaning.code.code,
        );
      }

      final FamilyTree reordered = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        ownerId: tree.ownerId,
        people: tree.people.reversed.toList(),
        parentLinks: tree.parentLinks.reversed.toList(),
        unions: tree.unions.reversed.toList(),
      );
      expect(_resolve(reordered, 'ahmad', 'maryam'), resolution);
    });

    test(
      'B03 shared grandparents keep two meanings, four proofs and a +1 counter',
      () {
        final FamilyTree tree = _b03Tree();
        final KinshipResolution resolution = _resolve(tree, 'c', 't');

        expect(
          resolution.meanings.map((RelationMeaning m) => m.code).toList(),
          <RelationCode>[
            RelationCode.paternalUncleSon,
            RelationCode.maternalAuntSon,
          ],
        );
        expect(resolution.meanings, hasLength(2));
        expect(resolution.provenRelationCount, 2);
        expect(resolution.additionalRelationCount, 1);
        expect(resolution.hasAdditionalRelations, isTrue);
        for (final RelationMeaning meaning in resolution.meanings) {
          expect(meaning.evidenceCount, 2);
          expect(meaning.evidences, hasLength(2));
          expect(meaning.evidences.toSet(), hasLength(2));
        }
        expect(resolution.explanations, hasLength(4));

        expect(_codes(tree, 'c', 'td'), <RelationCode>[
          RelationCode.paternalUncleDaughter,
          RelationCode.maternalAuntDaughter,
        ]);
        expect(_resolve(tree, 'c', 'td').additionalRelationCount, 1);
        expect(_codes(tree, 't', 'c'), <RelationCode>[
          RelationCode.paternalUncleSon,
          RelationCode.maternalAuntSon,
        ]);

        final FamilyTree reordered = FamilyTree.fromParts(
          id: tree.id,
          name: tree.name,
          ownerId: tree.ownerId,
          people: tree.people.reversed.toList(),
          parentLinks: tree.parentLinks.reversed.toList(),
          unions: tree.unions.reversed.toList(),
        );
        expect(_resolve(reordered, 'c', 't'), resolution);
      },
    );

    test('B02 two independent paths; ending either marriage changes only its relation', () {
      final KinshipResolution both = _resolve(affinity, 'p1', 'p5');
      expect(
        both.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[
          RelationCode.sistersHusband,
          RelationCode.wifesSistersHusband,
        ],
      );
      expect(both.additionalRelationCount, 1);
      expect(both.explanations, hasLength(2));
      final RelationExplanation sistersPath = both.explanations[0];
      final RelationExplanation adilPath = both.explanations[1];
      expect(sistersPath.code, RelationCode.sistersHusband);
      expect(adilPath.code, RelationCode.wifesSistersHusband);
      expect(sistersPath.steps, isNot(adilPath.steps));
      expect(sistersPath.evidence, isNot(adilPath.evidence));
      expect(sistersPath.steps.last.union, testUnion('u2', 'p3', 'p5'));
      expect(adilPath.steps.first.union, testUnion('u1', 'p1', 'p2'));
      expect(adilPath.steps.last.union, testUnion('u3', 'p4', 'p5'));

      // Ending Huda–Basel (u3) drops only the adil relation and keeps the
      // sister's-husband path exactly.
      final FamilyTree endedHuda = _replaceUnions(affinity, <UnionPeriod>[
        for (final UnionPeriod union in affinity.unions)
          if (union.involves(PersonId('p4')) && union.involves(PersonId('p5')))
            _endedUnion(union)
          else
            union,
      ]);
      final KinshipResolution afterHuda = _resolve(endedHuda, 'p1', 'p5');
      expect(
        afterHuda.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[RelationCode.sistersHusband],
      );
      expect(afterHuda.explanations, hasLength(1));
      expect(afterHuda.explanations.single, sistersPath);
      expect(afterHuda.additionalRelationCount, 0);
      expect(
        _resolve(endedHuda, 'p4', 'p5').primaryCode,
        RelationCode.composedPath,
      );

      // Ending Nada–Basel (u2) instead drops only the sister's-husband
      // relation; the adil relation stays current and unchanged.
      final FamilyTree endedNada = _replaceUnions(affinity, <UnionPeriod>[
        for (final UnionPeriod union in affinity.unions)
          if (union.involves(PersonId('p3')) && union.involves(PersonId('p5')))
            _endedUnion(union)
          else
            union,
      ]);
      final KinshipResolution afterNada = _resolve(endedNada, 'p1', 'p5');
      expect(
        afterNada.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[RelationCode.wifesSistersHusband],
      );
      expect(afterNada.explanations, hasLength(1));
      expect(afterNada.explanations.single, adilPath);
      expect(afterNada.additionalRelationCount, 0);
      expect(
        _resolve(endedNada, 'p3', 'p5').primaryCode,
        RelationCode.composedPath,
      );

      // Ending both marriages leaves no relation between Ahmad and Basil.
      final FamilyTree endedBoth = _replaceUnions(affinity, <UnionPeriod>[
        for (final UnionPeriod union in affinity.unions)
          if (union.involves(PersonId('p5'))) _endedUnion(union) else union,
      ]);
      expect(_resolve(endedBoth, 'p1', 'p5').isUndetermined, isTrue);
      expect(endedBoth.people, hasLength(affinity.people.length));
    });
  });

  group('counter, incomplete search and claims', () {
    test('counter is exact only when complete and null when incomplete', () {
      final KinshipResolution unrelated = _resolve(unknown, 'p1', 'p4');
      expect(unrelated.isUndetermined, isTrue);
      expect(unrelated.provenRelationCount, 0);
      expect(unrelated.additionalRelationCount, 0);
      expect(unrelated.hasAdditionalRelations, isFalse);
      expect(unrelated.explanations, isEmpty);

      final KinshipResolution single = _resolve(base, 'p3', 'p1');
      expect(single.provenRelationCount, 1);
      expect(single.additionalRelationCount, 0);
      expect(single.hasAdditionalRelations, isFalse);
      expect(single.explanations, hasLength(1));

      final FamilyTree chain = testTree(
        id: 'chain',
        people: <Person>[
          testPerson('c', sex: PersonSex.male),
          testPerson('g1', sex: PersonSex.male),
          testPerson('g2', sex: PersonSex.male),
          testPerson('g3', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('g1', 'c'),
          fatherLink('g2', 'g1'),
          fatherLink('g3', 'g2'),
        ],
      );
      final KinshipResolution incompleteOnly = _resolve(
        chain,
        'c',
        'g3',
        limits: const KinshipSearchLimits(maxGenerations: 2),
      );
      expect(incompleteOnly.isComplete, isFalse);
      expect(incompleteOnly.primaryCode, RelationCode.searchIncomplete);
      expect(incompleteOnly.provenRelationCount, 0);
      expect(incompleteOnly.additionalRelationCount, isNull);
      expect(incompleteOnly.hasAdditionalRelations, isTrue);
      expect(incompleteOnly.explanations, isEmpty);

      final FamilyTree doublePath = testTree(
        id: 'double-path',
        people: <Person>[
          testPerson('c', sex: PersonSex.male),
          testPerson('t', sex: PersonSex.male),
          testPerson('f1', sex: PersonSex.male),
          testPerson('f2', sex: PersonSex.male),
          testPerson('g1', sex: PersonSex.male),
          testPerson('g2', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('g1', 'f1'),
          motherLink('g2', 'f1'),
          fatherLink('g1', 'f2'),
          motherLink('g2', 'f2'),
          fatherLink('f1', 'c'),
          fatherLink('f2', 't'),
        ],
      );
      final KinshipResolution incompleteWithProof = _resolve(
        doublePath,
        'c',
        't',
        limits: const KinshipSearchLimits(maxCandidatePaths: 1),
      );
      expect(incompleteWithProof.isComplete, isFalse);
      expect(incompleteWithProof.primaryCode, RelationCode.paternalUncleSon);
      expect(incompleteWithProof.provenRelationCount, 1);
      expect(incompleteWithProof.additionalRelationCount, isNull);
      expect(incompleteWithProof.hasAdditionalRelations, isTrue);
      expect(incompleteWithProof.explanations, hasLength(1));
      expect(
        incompleteWithProof.explanations.single.code,
        RelationCode.paternalUncleSon,
      );
    });

    test('claim sources stay separate from evidence count and counter', () {
      FamilyTree claimOnlyTree = testTree(
        id: 'claim-only',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
      );
      final RelationClaim claim = testClaim(
        'c1',
        subjectId: 'a',
        relativeId: 'b',
        relation: ClaimRelation.maternalUncle,
      );
      claimOnlyTree = acceptedTree(claimOnlyTree.tryAddClaim(claim));
      final KinshipResolution claimOnly = _resolve(claimOnlyTree, 'a', 'b');
      expect(claimOnly.meanings, hasLength(1));
      expect(claimOnly.primary.code, RelationCode.maternalUncle);
      expect(claimOnly.primary.evidenceCount, 1);
      expect(claimOnly.primary.evidence, isA<ClaimEvidence>());
      expect(claimOnly.additionalRelationCount, 0);
      expect(claimOnly.hasAdditionalRelations, isFalse);
      expect(claimOnly.explanations, hasLength(1));
      expect(claimOnly.explanations.single.steps, isEmpty);

      FamilyTree verifiedTree = testTree(
        id: 'verified-claim',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('f', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'a'),
          motherLink('m', 'a'),
          fatherLink('f', 'b'),
          motherLink('m', 'b'),
        ],
      );
      verifiedTree = acceptedTree(
        verifiedTree.tryAddClaim(
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullBrother,
          ),
        ),
      );
      expect(verifiedTree.claims.single.status, ClaimStatus.verified);
      final KinshipResolution verified = _resolve(verifiedTree, 'a', 'b');
      expect(verified.meanings, hasLength(1));
      expect(verified.primary.code, RelationCode.fullBrother);
      expect(verified.primary.evidence, isA<SiblingEvidence>());
      expect(verified.primary.evidenceCount, 1);
      expect(verified.primary.claims, hasLength(1));
      expect(verified.additionalRelationCount, 0);
      expect(verified.explanations, hasLength(1));
      expect(verified.explanations.single.steps, hasLength(2));
    });
  });

  group('fixture expectations and determinism after N12', () {
    test('all seventeen fixture expectations keep their order and no pair repeats a code', () {
      int checked = 0;
      for (final QaFamilyTree source in dataset.trees) {
        final FamilyTree tree = domainTreeFromFixture(source);
        for (final QaExpectation expectation in source.expectations) {
          final KinshipResolution resolution = _resolve(
            tree,
            expectation.centerId,
            expectation.targetId,
          );
          expect(
            resolution.meanings
                .map((RelationMeaning m) => m.code.code)
                .toList(),
            expectation.requiredMeanings,
            reason:
                '${source.id}: ${expectation.centerId} -> '
                '${expectation.targetId}',
          );
          expect(
            resolution.additionalRelationCount,
            expectation.requiredMeanings.length - 1,
          );
          checked++;
        }
        for (final Person center in tree.people) {
          for (final Person target in tree.people) {
            final KinshipResolution resolution = _resolve(
              tree,
              center.id.value,
              target.id.value,
            );
            final List<RelationCode> codes = resolution.meanings
                .map((RelationMeaning m) => m.code)
                .toList();
            expect(
              codes.toSet().length,
              codes.length,
              reason:
                  '${source.id}: ${center.id.value} -> '
                  '${target.id.value}',
            );
            expect(
              resolution.provenRelationCount,
              codes
                  .where(
                    (RelationCode code) =>
                        code != RelationCode.undetermined &&
                        code != RelationCode.searchIncomplete,
                  )
                  .length,
            );
            expect(
              resolution.explanations.length,
              resolution.meanings.fold<int>(
                0,
                (int total, RelationMeaning meaning) =>
                    total + meaning.evidenceCount,
              ),
            );
          }
        }
      }
      expect(checked, 17);
      expect(unknown.people, hasLength(4));
    });
  });
}
