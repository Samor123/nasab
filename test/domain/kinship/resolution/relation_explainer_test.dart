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

import '../../../support/kinship_builders.dart';
import '../../../support/qa_domain_tree.dart';
import '../../../support/qa_family.dart';

KinshipResolution _resolve(FamilyTree tree, String centerId, String targetId) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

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
  ],
);

void main() {
  late QaFamilyDataset dataset;
  late FamilyTree base;
  late FamilyTree affinity;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
  });

  group('relation explanations from engine evidence', () {
    test('traces direct lineage, sibling and lineage path steps', () {
      final KinshipResolution father = _resolve(base, 'p3', 'p1');
      expect(father.explanations, hasLength(1));
      expect(father.explanations.single.centerId, PersonId('p3'));
      expect(father.explanations.single.targetId, PersonId('p1'));
      expect(father.explanations.single.code, RelationCode.father);
      expect(father.explanations.single.evidence, isA<DirectLineageEvidence>());
      expect(father.explanations.single.steps, <RelationExplanationStep>[
        _step(
          'p3',
          'p1',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p1', 'p3'),
        ),
      ]);

      final KinshipResolution son = _resolve(base, 'p1', 'p3');
      expect(son.explanations.single.steps, <RelationExplanationStep>[
        _step(
          'p1',
          'p3',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p1', 'p3'),
        ),
      ]);

      final KinshipResolution sibling = _resolve(base, 'p3', 'p4');
      expect(sibling.explanations.single.code, RelationCode.fullBrother);
      expect(sibling.explanations.single.evidence, isA<SiblingEvidence>());
      expect(sibling.explanations.single.steps, <RelationExplanationStep>[
        _step(
          'p3',
          'p1',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p1', 'p3'),
        ),
        _step(
          'p1',
          'p4',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p1', 'p4'),
        ),
      ]);

      final KinshipResolution uncle = _resolve(base, 'p7', 'p4');
      // The paternal uncle is reachable through both shared grandparents, so
      // one merged meaning carries two independent explanations.
      expect(uncle.explanations, hasLength(2));
      expect(uncle.explanations.first.code, RelationCode.paternalUncle);
      expect(uncle.explanations.first.steps, <RelationExplanationStep>[
        _step(
          'p7',
          'p3',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p3', 'p7'),
        ),
        _step(
          'p3',
          'p1',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p1', 'p3'),
        ),
        _step(
          'p1',
          'p4',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p1', 'p4'),
        ),
      ]);
      expect(uncle.explanations[1].steps, <RelationExplanationStep>[
        _step(
          'p7',
          'p3',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p3', 'p7'),
        ),
        _step(
          'p3',
          'p2',
          RelationExplanationStepKind.toParent,
          parentLink: motherLink('p2', 'p3'),
        ),
        _step(
          'p2',
          'p4',
          RelationExplanationStepKind.toChild,
          parentLink: motherLink('p2', 'p4'),
        ),
      ]);
      for (final RelationExplanation explanation in uncle.explanations) {
        expect(explanation.steps.first.fromPersonId, PersonId('p7'));
        expect(explanation.steps.last.toPersonId, PersonId('p4'));
      }

      final KinshipResolution wife = _resolve(base, 'p3', 'p6');
      expect(wife.explanations.single.code, RelationCode.wife);
      expect(wife.explanations.single.evidence, isA<SpouseEvidence>());
      expect(wife.explanations.single.steps, <RelationExplanationStep>[
        _step(
          'p3',
          'p6',
          RelationExplanationStepKind.spouse,
          union: testUnion('u1', 'p3', 'p6'),
        ),
      ]);
    });

    test('traces sister husband, wife sister husband, child spouse and co-wife independently', () {
      final KinshipResolution basil = _resolve(affinity, 'p1', 'p5');
      expect(basil.meanings, hasLength(2));
      expect(basil.explanations, hasLength(2));
      expect(basil.explanations[0].code, RelationCode.sistersHusband);
      expect(basil.explanations[0].evidence, isA<SiblingSpouseEvidence>());
      expect(basil.explanations[0].steps, <RelationExplanationStep>[
        _step(
          'p1',
          'p6',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p6', 'p1'),
        ),
        _step(
          'p6',
          'p3',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p6', 'p3'),
        ),
        _step(
          'p3',
          'p5',
          RelationExplanationStepKind.spouse,
          union: testUnion('u2', 'p3', 'p5'),
        ),
      ]);

      expect(basil.explanations[1].code, RelationCode.wifesSistersHusband);
      expect(
        basil.explanations[1].evidence,
        isA<SpousesSiblingSpouseEvidence>(),
      );
      expect(basil.explanations[1].steps, <RelationExplanationStep>[
        _step(
          'p1',
          'p2',
          RelationExplanationStepKind.spouse,
          union: testUnion('u1', 'p1', 'p2'),
        ),
        _step(
          'p2',
          'p7',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('p7', 'p2'),
        ),
        _step(
          'p7',
          'p4',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p7', 'p4'),
        ),
        _step(
          'p4',
          'p5',
          RelationExplanationStepKind.spouse,
          union: testUnion('u3', 'p4', 'p5'),
        ),
      ]);

      final KinshipResolution coWives = _resolve(affinity, 'p3', 'p4');
      expect(coWives.explanations, hasLength(1));
      expect(coWives.explanations.single.code, RelationCode.coWife);
      expect(coWives.explanations.single.steps, <RelationExplanationStep>[
        _step(
          'p3',
          'p5',
          RelationExplanationStepKind.spouse,
          union: testUnion('u2', 'p3', 'p5'),
        ),
        _step(
          'p5',
          'p4',
          RelationExplanationStepKind.spouse,
          union: testUnion('u3', 'p4', 'p5'),
        ),
      ]);

      final FamilyTree withInLaws = FamilyTree.fromParts(
        id: FamilyTreeId('in-laws'),
        name: 'in-laws',
        people: <Person>[
          ...base.people,
          testPerson('p9', sex: PersonSex.male, name: 'زوج الابنة'),
          testPerson('p10', sex: PersonSex.female, name: 'زوجة الابن'),
        ],
        parentLinks: base.parentLinks,
        unions: <UnionPeriod>[
          ...base.unions,
          testUnion('u2', 'p8', 'p9'),
          testUnion('u3', 'p7', 'p10'),
        ],
      );

      final KinshipResolution daughterHusband = _resolve(
        withInLaws,
        'p3',
        'p9',
      );
      expect(
        daughterHusband.explanations.single.code,
        RelationCode.daughtersHusband,
      );
      expect(
        daughterHusband.explanations.single.steps,
        <RelationExplanationStep>[
          _step(
            'p3',
            'p8',
            RelationExplanationStepKind.toChild,
            parentLink: fatherLink('p3', 'p8'),
          ),
          _step(
            'p8',
            'p9',
            RelationExplanationStepKind.spouse,
            union: testUnion('u2', 'p8', 'p9'),
          ),
        ],
      );

      final KinshipResolution sonWife = _resolve(withInLaws, 'p3', 'p10');
      expect(sonWife.explanations.single.code, RelationCode.sonsWife);
      expect(sonWife.explanations.single.steps, <RelationExplanationStep>[
        _step(
          'p3',
          'p7',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('p3', 'p7'),
        ),
        _step(
          'p7',
          'p10',
          RelationExplanationStepKind.spouse,
          union: testUnion('u3', 'p7', 'p10'),
        ),
      ]);
    });

    test(
      'claim-only explanation invents no path and unproven meanings have none',
      () {
        FamilyTree tree = testTree(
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
        tree = acceptedTree(tree.tryAddClaim(claim));
        final KinshipResolution resolution = _resolve(tree, 'a', 'b');
        expect(resolution.meanings, hasLength(1));
        expect(resolution.explanations, hasLength(1));
        final RelationExplanation explanation = resolution.explanations.single;
        expect(explanation.code, RelationCode.maternalUncle);
        expect(explanation.evidence, ClaimEvidence(claim: tree.claims.single));
        expect(explanation.steps, isEmpty);
        expect(explanation.hasSteps, isFalse);
        expect(explanation.isClaimOnly, isTrue);

        const RelationExplainer explainer = RelationExplainer();
        expect(
          explainer.explain(
            meaning: const RelationMeaning.undetermined(),
            centerId: PersonId('a'),
            targetId: PersonId('b'),
          ),
          isEmpty,
        );
        expect(
          explainer.explain(
            meaning: const RelationMeaning.searchIncomplete(),
            centerId: PersonId('a'),
            targetId: PersonId('b'),
          ),
          isEmpty,
        );
      },
    );

    test('one merged meaning keeps an independent explanation per shared-grandparent path', () {
      final FamilyTree tree = _b03Tree();
      final KinshipResolution resolution = _resolve(tree, 'c', 't');
      expect(resolution.meanings, hasLength(2));
      for (final RelationMeaning meaning in resolution.meanings) {
        expect(meaning.evidenceCount, 2);
      }
      expect(resolution.explanations, hasLength(4));
      final List<RelationExplanation> paternal = resolution.explanations
          .where(
            (RelationExplanation e) => e.code == RelationCode.paternalUncleSon,
          )
          .toList();
      expect(paternal, hasLength(2));
      expect(paternal[0].evidence, isNot(paternal[1].evidence));
      expect(paternal[0].steps, <RelationExplanationStep>[
        _step(
          'c',
          'f1',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('f1', 'c'),
        ),
        _step(
          'f1',
          'g1f',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('g1f', 'f1'),
        ),
        _step(
          'g1f',
          'f2',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('g1f', 'f2'),
        ),
        _step(
          'f2',
          't',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('f2', 't'),
        ),
      ]);
      expect(paternal[1].steps, <RelationExplanationStep>[
        _step(
          'c',
          'f1',
          RelationExplanationStepKind.toParent,
          parentLink: fatherLink('f1', 'c'),
        ),
        _step(
          'f1',
          'g1m',
          RelationExplanationStepKind.toParent,
          parentLink: motherLink('g1m', 'f1'),
        ),
        _step(
          'g1m',
          'f2',
          RelationExplanationStepKind.toChild,
          parentLink: motherLink('g1m', 'f2'),
        ),
        _step(
          'f2',
          't',
          RelationExplanationStepKind.toChild,
          parentLink: fatherLink('f2', 't'),
        ),
      ]);

      final List<RelationExplanation> maternal = resolution.explanations
          .where(
            (RelationExplanation e) => e.code == RelationCode.maternalAuntSon,
          )
          .toList();
      expect(maternal, hasLength(2));
      expect(maternal[0].steps.first.toPersonId, PersonId('m1'));
      expect(maternal[0].steps[1].toPersonId, PersonId('g2f'));
      expect(maternal[1].steps[1].toPersonId, PersonId('g2m'));
      for (final RelationExplanation explanation in resolution.explanations) {
        expect(explanation.steps.first.fromPersonId, PersonId('c'));
        expect(explanation.steps.last.toPersonId, PersonId('t'));
      }
    });

    test('explanations and steps compare by value and stay immutable', () {
      final ParentLink link = fatherLink('p1', 'c');
      final RelationExplanationStep first = _step(
        'c',
        'p1',
        RelationExplanationStepKind.toParent,
        parentLink: link,
      );
      final RelationExplanationStep second = _step(
        'c',
        'p1',
        RelationExplanationStepKind.toParent,
        parentLink: link,
      );
      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first.toString(), contains('toParent'));

      final DirectLineageEvidence evidence = DirectLineageEvidence(
        link: link,
        direction: LineageDirection.targetIsParentOfCenter,
      );
      final RelationExplanation explanationA = RelationExplanation(
        centerId: PersonId('c'),
        targetId: PersonId('p1'),
        code: RelationCode.father,
        evidence: evidence,
        steps: <RelationExplanationStep>[first],
      );
      final RelationExplanation explanationB = RelationExplanation(
        centerId: PersonId('c'),
        targetId: PersonId('p1'),
        code: RelationCode.father,
        evidence: evidence,
        steps: <RelationExplanationStep>[second],
      );
      expect(explanationA, explanationB);
      expect(explanationA.hashCode, explanationB.hashCode);
      expect(explanationA.toString(), contains('father'));
      expect(() => explanationA.steps.add(first), throwsUnsupportedError);
    });
  });
}
