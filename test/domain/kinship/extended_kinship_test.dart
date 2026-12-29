import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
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

LineagePathEvidence _path(FamilyTree tree, String centerId, String targetId) {
  final RelationMeaning meaning = _resolve(tree, centerId, targetId).primary;
  expect(meaning.evidence, isA<LineagePathEvidence>());
  return meaning.evidence! as LineagePathEvidence;
}

LineageStep _up(ParentLink link) =>
    LineageStep(link: link, direction: LineageStepDirection.toParent);

LineageStep _down(ParentLink link) =>
    LineageStep(link: link, direction: LineageStepDirection.toChild);

/// B03: two children whose fathers are full brothers and whose mothers are
/// full sisters. They are cousins on both sides, and every shared grandparent
/// pair must not multiply the relation.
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
  late QaFamilyTree baseSource;
  late FamilyTree base;
  late FamilyTree unknown;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
    baseSource = dataset.treeById('base')!;
    base = domainTreeFromFixture(baseSource);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  group('base and unknown fixture expectations after N10', () {
    test(
      'resolves all twelve base expectations including wife and in-laws',
      () {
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

        expect(_codes(base, 'p3', 'p6'), <RelationCode>[RelationCode.wife]);
        expect(_codes(base, 'p4', 'p6'), <RelationCode>[
          RelationCode.brothersWife,
        ]);
        // Marriage is still never inferred from shared children alone; F7
        // returns only the confirmed composed route through the child.
        final KinshipResolution parents = _resolve(base, 'p1', 'p2');
        expect(parents.primaryCode, RelationCode.composedPath);
        expect(
          parents.meanings.map((RelationMeaning meaning) => meaning.code),
          isNot(contains(RelationCode.wife)),
        );
      },
    );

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
    });
  });

  group('A01-A05 kinship acceptance examples', () {
    test('A01 Ahmad sees every blood relative and his wife', () {
      const Map<String, RelationCode> expected = <String, RelationCode>{
        'p1': RelationCode.father,
        'p2': RelationCode.mother,
        'p4': RelationCode.fullBrother,
        'p5': RelationCode.fullSister,
        'p6': RelationCode.wife,
        'p7': RelationCode.son,
        'p8': RelationCode.daughter,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        final KinshipResolution resolution = _resolve(base, 'p3', entry.key);
        expect(resolution.meanings, hasLength(1), reason: entry.key);
        expect(resolution.primaryCode, entry.value, reason: entry.key);
      }
      expect(_codes(base, 'p3', 'p6'), <RelationCode>[RelationCode.wife]);
    });

    test(
      'A02 Omar sees parents, paternal grandparents, uncle, aunt and sister',
      () {
        const Map<String, RelationCode> expected = <String, RelationCode>{
          'p3': RelationCode.father,
          'p6': RelationCode.mother,
          'p1': RelationCode.paternalGrandfather,
          'p2': RelationCode.paternalGrandmother,
          'p4': RelationCode.paternalUncle,
          'p5': RelationCode.paternalAunt,
          'p8': RelationCode.fullSister,
        };
        for (final MapEntry<String, RelationCode> entry in expected.entries) {
          final KinshipResolution resolution = _resolve(base, 'p7', entry.key);
          expect(resolution.meanings, hasLength(1), reason: entry.key);
          expect(resolution.primaryCode, entry.value, reason: entry.key);
        }

        expect(_path(base, 'p7', 'p1').steps, <LineageStep>[
          _up(fatherLink('p3', 'p7')),
          _up(fatherLink('p1', 'p3')),
        ]);
        expect(_path(base, 'p7', 'p2').steps, <LineageStep>[
          _up(fatherLink('p3', 'p7')),
          _up(motherLink('p2', 'p3')),
        ]);
        expect(_path(base, 'p7', 'p4').steps, <LineageStep>[
          _up(fatherLink('p3', 'p7')),
          _up(fatherLink('p1', 'p3')),
          _down(fatherLink('p1', 'p4')),
        ]);
        expect(_path(base, 'p7', 'p5').steps, <LineageStep>[
          _up(fatherLink('p3', 'p7')),
          _up(fatherLink('p1', 'p3')),
          _down(fatherLink('p1', 'p5')),
        ]);
      },
    );

    test('A03 and A04 switch perspective between Khalid, Sara and Omar', () {
      // A03: Khalid sees his brother's son and daughter, and his brother's
      // wife is his brothers_wife by explicit union.
      expect(_codes(base, 'p4', 'p7'), <RelationCode>[
        RelationCode.brothersSon,
      ]);
      expect(_codes(base, 'p4', 'p8'), <RelationCode>[
        RelationCode.brothersDaughter,
      ]);
      expect(_codes(base, 'p4', 'p6'), <RelationCode>[
        RelationCode.brothersWife,
      ]);

      // A04: from Sara, Omar is her brother's son; from Omar, Sara is his
      // paternal aunt. The brother's daughter follows the same sister branch.
      expect(_codes(base, 'p5', 'p7'), <RelationCode>[
        RelationCode.brothersSon,
      ]);
      expect(_codes(base, 'p5', 'p8'), <RelationCode>[
        RelationCode.brothersDaughter,
      ]);
      expect(_codes(base, 'p7', 'p5'), <RelationCode>[
        RelationCode.paternalAunt,
      ]);

      // Repeated switching always reflects the last center only.
      for (int round = 0; round < 5; round++) {
        expect(_codes(base, 'p5', 'p7'), <RelationCode>[
          RelationCode.brothersSon,
        ]);
        final KinshipResolution last = _resolve(base, 'p7', 'p5');
        expect(last.centerId, PersonId('p7'));
        expect(last.targetId, PersonId('p5'));
        expect(last.primaryCode, RelationCode.paternalAunt);
        expect(last.primaryCode, isNot(RelationCode.brothersSon));
      }
    });

    test(
      'A05 Mahmoud as Ahmad full brother becomes uncle and grandson links',
      () {
        FamilyTree tree = acceptedTree(
          base.tryAddPerson(testPerson('p9', sex: PersonSex.male)),
        );
        tree = acceptedTree(tree.tryAddParentLink(fatherLink('p1', 'p9')));
        tree = acceptedTree(tree.tryAddParentLink(motherLink('p2', 'p9')));

        expect(_codes(tree, 'p3', 'p9'), <RelationCode>[
          RelationCode.fullBrother,
        ]);
        expect(_codes(tree, 'p9', 'p3'), <RelationCode>[
          RelationCode.fullBrother,
        ]);
        expect(_codes(tree, 'p1', 'p9'), <RelationCode>[RelationCode.son]);
        expect(_codes(tree, 'p2', 'p9'), <RelationCode>[RelationCode.son]);

        // Ahmad's children see Mahmoud as a paternal uncle.
        for (final String child in <String>['p7', 'p8']) {
          final KinshipResolution resolution = _resolve(tree, child, 'p9');
          expect(
            resolution.meanings.map((RelationMeaning m) => m.code).toList(),
            <RelationCode>[RelationCode.paternalUncle],
            reason: child,
          );
          final LineagePathEvidence path =
              resolution.primary.evidence! as LineagePathEvidence;
          expect(path.steps, <LineageStep>[
            _up(fatherLink('p3', child)),
            _up(fatherLink('p1', 'p3')),
            _down(fatherLink('p1', 'p9')),
          ]);
        }

        // A child of Sara sees Mahmoud as a maternal uncle.
        tree = acceptedTree(
          tree.tryAddPerson(testPerson('p10', sex: PersonSex.male)),
        );
        tree = acceptedTree(tree.tryAddParentLink(motherLink('p5', 'p10')));
        final KinshipResolution saraChild = _resolve(tree, 'p10', 'p9');
        expect(
          saraChild.meanings.map((RelationMeaning m) => m.code).toList(),
          <RelationCode>[RelationCode.maternalUncle],
        );
        expect(
          (saraChild.primary.evidence! as LineagePathEvidence).steps,
          <LineageStep>[
            _up(motherLink('p5', 'p10')),
            _up(fatherLink('p1', 'p5')),
            _down(fatherLink('p1', 'p9')),
          ],
        );

        // The grandparents see Ahmad's children as grandchildren through a son.
        expect(_codes(tree, 'p1', 'p7'), <RelationCode>[RelationCode.sonsSon]);
        expect(_codes(tree, 'p1', 'p8'), <RelationCode>[
          RelationCode.sonsDaughter,
        ]);
        expect(_codes(tree, 'p2', 'p7'), <RelationCode>[RelationCode.sonsSon]);
        expect(_codes(tree, 'p2', 'p8'), <RelationCode>[
          RelationCode.sonsDaughter,
        ]);

        // The shared base tree is untouched.
        expect(base.hasPerson(PersonId('p9')), isFalse);
      },
    );
  });

  group('B01, B03 and K08 scenarios', () {
    test('B01 paternal and maternal half-brothers stay unrelated', () {
      final FamilyTree tree = testTree(
        id: 'b01',
        people: <Person>[
          testPerson('f', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
          testPerson('c', sex: PersonSex.male),
          testPerson('h1', sex: PersonSex.male),
          testPerson('h2', sex: PersonSex.male),
          testPerson('om', sex: PersonSex.female),
          testPerson('of', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'c'),
          motherLink('m', 'c'),
          fatherLink('f', 'h1'),
          motherLink('om', 'h1'),
          fatherLink('of', 'h2'),
          motherLink('m', 'h2'),
        ],
      );

      expect(_codes(tree, 'c', 'h1'), <RelationCode>[
        RelationCode.paternalBrother,
      ]);
      expect(_codes(tree, 'c', 'h2'), <RelationCode>[
        RelationCode.maternalBrother,
      ]);
      expect(_resolve(tree, 'h1', 'h2').primaryCode, RelationCode.composedPath);
      expect(_resolve(tree, 'h2', 'h1').primaryCode, RelationCode.composedPath);
      expect(
        _resolve(
          tree,
          'h1',
          'h2',
        ).meanings.map((RelationMeaning meaning) => meaning.code),
        isNot(contains(RelationCode.fullBrother)),
      );
    });

    test('B03 two cousins through brothers and sisters keep two meanings', () {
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
      expect(() => resolution.meanings.clear(), throwsUnsupportedError);

      // The father-side path is preferred over the mother-side path when both
      // shared grandfathers prove the same relation.
      expect(
        (resolution.meanings.first.evidence! as LineagePathEvidence).steps,
        <LineageStep>[
          _up(fatherLink('f1', 'c')),
          _up(fatherLink('g1f', 'f1')),
          _down(fatherLink('g1f', 'f2')),
          _down(fatherLink('f2', 't')),
        ],
      );
      expect(
        (resolution.meanings.last.evidence! as LineagePathEvidence).steps,
        <LineageStep>[
          _up(motherLink('m1', 'c')),
          _up(fatherLink('g2f', 'm1')),
          _down(fatherLink('g2f', 'm2')),
          _down(motherLink('m2', 't')),
        ],
      );

      expect(_codes(tree, 'c', 'td'), <RelationCode>[
        RelationCode.paternalUncleDaughter,
        RelationCode.maternalAuntDaughter,
      ]);
      expect(_codes(tree, 't', 'c'), <RelationCode>[
        RelationCode.paternalUncleSon,
        RelationCode.maternalAuntSon,
      ]);
    });

    test('B03 result is independent of input order', () {
      final FamilyTree original = _b03Tree();
      final FamilyTree reordered = testTree(
        id: original.id.value,
        people: original.people.reversed.toList(),
        parentLinks: original.parentLinks.reversed.toList(),
      );
      final KinshipEngine originalEngine = KinshipEngine(original);
      final KinshipEngine reorderedEngine = KinshipEngine(reordered);

      for (final Person center in original.people) {
        for (final Person target in original.people) {
          expect(
            reorderedEngine.resolve(centerId: center.id, targetId: target.id),
            originalEngine.resolve(centerId: center.id, targetId: target.id),
            reason: '${center.id.value} -> ${target.id.value}',
          );
        }
      }
    });

    test('K08 Maryam as Ahmad paternal cousin before and after marriage', () {
      FamilyTree tree = acceptedTree(
        base.tryAddPerson(testPerson('p9', sex: PersonSex.male)),
      );
      tree = acceptedTree(
        tree.tryAddPerson(testPerson('p10', sex: PersonSex.male)),
      );
      tree = acceptedTree(tree.tryAddParentLink(fatherLink('p10', 'p1')));
      tree = acceptedTree(tree.tryAddParentLink(fatherLink('p10', 'p9')));
      tree = acceptedTree(tree.tryAddParentLink(fatherLink('p9', 'p6')));

      final KinshipResolution cousins = _resolve(tree, 'p3', 'p6');
      expect(
        cousins.meanings.map((RelationMeaning m) => m.code).toList(),
        <RelationCode>[RelationCode.wife, RelationCode.paternalUncleDaughter],
      );
      // N12 ranking puts the current direct spouse before the blood cousin.
      expect(cousins.primaryCode, RelationCode.wife);
      expect(cousins.primary.evidence, isA<SpouseEvidence>());
      final RelationMeaning cousinMeaning = cousins.meanings.singleWhere(
        (RelationMeaning meaning) =>
            meaning.code == RelationCode.paternalUncleDaughter,
      );
      final LineagePathEvidence path =
          cousinMeaning.evidence! as LineagePathEvidence;
      expect(path.steps, <LineageStep>[
        _up(fatherLink('p1', 'p3')),
        _up(fatherLink('p10', 'p1')),
        _down(fatherLink('p10', 'p9')),
        _down(fatherLink('p9', 'p6')),
      ]);
      expect(path.ascentLength, 2);
      expect(path.descentLength, 2);

      expect(_codes(tree, 'p6', 'p3'), <RelationCode>[
        RelationCode.husband,
        RelationCode.paternalUncleSon,
      ]);
      expect(_resolve(tree, 'p6', 'p3').primaryCode, RelationCode.husband);
      expect(_codes(tree, 'p3', 'p9'), <RelationCode>[
        RelationCode.paternalUncle,
        RelationCode.wifesFather,
      ]);

      // The shared children add no third relation between the parents: they
      // are cousins and spouses only, so the counter shows one extra relation.
      expect(cousins.meanings, hasLength(2));
      expect(cousins.provenRelationCount, 2);
      expect(cousins.additionalRelationCount, 1);
      expect(cousins.hasAdditionalRelations, isTrue);
      // A child of a cousin marriage is both a direct child and, through the
      // other parent, a distant blood cousin; the direct meaning stays first.
      expect(_codes(tree, 'p3', 'p7'), <RelationCode>[
        RelationCode.son,
        RelationCode.paternalDistantCousinMale,
      ]);
      expect(_resolve(tree, 'p3', 'p7').primaryCode, RelationCode.son);
      expect(_codes(tree, 'p3', 'p8'), <RelationCode>[
        RelationCode.daughter,
        RelationCode.paternalDistantCousinFemale,
      ]);
      expect(_resolve(tree, 'p3', 'p8').primaryCode, RelationCode.daughter);

      // Removing the marriage only keeps the blood tie and the parenthood.
      final FamilyTree withoutUnion = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        ownerId: tree.ownerId,
        people: tree.people,
        parentLinks: tree.parentLinks,
      );
      expect(withoutUnion.unions, isEmpty);
      expect(_codes(withoutUnion, 'p3', 'p6'), <RelationCode>[
        RelationCode.paternalUncleDaughter,
      ]);
      expect(_codes(withoutUnion, 'p3', 'p7'), <RelationCode>[
        RelationCode.son,
        RelationCode.paternalDistantCousinMale,
      ]);
      expect(_resolve(withoutUnion, 'p3', 'p7').primaryCode, RelationCode.son);
      expect(_codes(withoutUnion, 'p6', 'p7'), <RelationCode>[
        RelationCode.son,
        RelationCode.paternalDistantCousinMale,
      ]);
      expect(_resolve(withoutUnion, 'p6', 'p7').primaryCode, RelationCode.son);
      expect(_codes(withoutUnion, 'p6', 'p8'), <RelationCode>[
        RelationCode.daughter,
        RelationCode.paternalDistantCousinFemale,
      ]);
      expect(
        _resolve(withoutUnion, 'p6', 'p8').primaryCode,
        RelationCode.daughter,
      );

      // The base tree keeps its single union and never gained the new people.
      expect(base.unions, hasLength(1));
      expect(base.hasPerson(PersonId('p9')), isFalse);
    });
  });

  group('distant generations', () {
    test('resolves five generations and cross-branch relatives', () {
      final FamilyTree tree = testTree(
        id: 'deep',
        people: <Person>[
          testPerson('r00', sex: PersonSex.male),
          testPerson('r0', sex: PersonSex.male),
          testPerson('b1', sex: PersonSex.male),
          testPerson('r1', sex: PersonSex.male),
          testPerson('r2', sex: PersonSex.male),
          testPerson('r3', sex: PersonSex.male),
          testPerson('r4', sex: PersonSex.male),
          testPerson('r5', sex: PersonSex.male),
          testPerson('b2', sex: PersonSex.male),
          testPerson('b3', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('r00', 'r0'),
          fatherLink('r0', 'r1'),
          fatherLink('r0', 'b1'),
          fatherLink('r1', 'r2'),
          fatherLink('r2', 'r3'),
          fatherLink('r3', 'r4'),
          fatherLink('r4', 'r5'),
          fatherLink('b1', 'b2'),
          fatherLink('b2', 'b3'),
        ],
      );

      expect(_codes(tree, 'r3', 'r2'), <RelationCode>[RelationCode.father]);
      expect(_codes(tree, 'r3', 'r1'), <RelationCode>[
        RelationCode.paternalGrandfather,
      ]);
      expect(_codes(tree, 'r3', 'r0'), <RelationCode>[
        RelationCode.paternalGreatGrandfather,
      ]);
      expect(_codes(tree, 'r3', 'r00'), <RelationCode>[
        RelationCode.paternalGreatGrandfather,
      ]);
      expect(_path(tree, 'r3', 'r00').ascentLength, 4);
      expect(_path(tree, 'r3', 'r00').descentLength, 0);

      expect(_codes(tree, 'r3', 'b1'), <RelationCode>[
        RelationCode.paternalGreatUncle,
      ]);
      expect(_codes(tree, 'r3', 'b2'), <RelationCode>[
        RelationCode.paternalDistantCousinMale,
      ]);
      expect(_codes(tree, 'r3', 'b3'), <RelationCode>[
        RelationCode.paternalDistantCousinMale,
      ]);
      expect(_path(tree, 'r3', 'b3').ascentLength, 3);
      expect(_path(tree, 'r3', 'b3').descentLength, 3);

      expect(_codes(tree, 'r3', 'r4'), <RelationCode>[RelationCode.son]);
      expect(_codes(tree, 'r3', 'r5'), <RelationCode>[RelationCode.sonsSon]);
      expect(_codes(tree, 'r0', 'r5'), <RelationCode>[
        RelationCode.greatGrandson,
      ]);
      expect(_codes(tree, 'r00', 'r5'), <RelationCode>[
        RelationCode.greatGrandson,
      ]);
      expect(_path(tree, 'r0', 'r5').steps, hasLength(5));
      expect(_path(tree, 'r00', 'r5').steps, hasLength(6));
    });
  });
}
