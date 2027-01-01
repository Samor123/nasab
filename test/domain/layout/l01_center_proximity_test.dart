import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/t05_layout_fixtures.dart';

/// Fixed synthetic family for L01 kinship distances from `me`.
FamilyTree _distanceTree() => testTree(
  id: 'l01-distances',
  people: <Person>[
    testPerson('ggf', sex: PersonSex.male),
    testPerson('ggm', sex: PersonSex.female),
    testPerson('gf', sex: PersonSex.male),
    testPerson('gm', sex: PersonSex.female),
    testPerson('greatUncle', sex: PersonSex.male),
    testPerson('mgf', sex: PersonSex.male),
    testPerson('mgm', sex: PersonSex.female),
    testPerson('father', sex: PersonSex.male),
    testPerson('mother', sex: PersonSex.female),
    testPerson('me', sex: PersonSex.male),
    testPerson('wife', sex: PersonSex.female),
    testPerson('exWife', sex: PersonSex.female),
    testPerson('brother', sex: PersonSex.male),
    testPerson('halfBrother', sex: PersonSex.male),
    testPerson('otherMother', sex: PersonSex.female),
    testPerson('brotherWife', sex: PersonSex.female),
    testPerson('nephew', sex: PersonSex.male),
    testPerson('uncle', sex: PersonSex.male),
    testPerson('cousin', sex: PersonSex.male),
    testPerson('son', sex: PersonSex.male),
    testPerson('exSon', sex: PersonSex.male),
    testPerson('adopted', sex: PersonSex.male),
    testPerson('fostered', sex: PersonSex.male),
    testPerson('reviewed', sex: PersonSex.male),
    testPerson('wifeSister', sex: PersonSex.female),
    testPerson('wifeSisterChild', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('ggf', 'gf'),
    motherLink('ggm', 'gf'),
    fatherLink('ggf', 'greatUncle'),
    motherLink('ggm', 'greatUncle'),
    fatherLink('gf', 'father'),
    motherLink('gm', 'father'),
    fatherLink('mgf', 'mother'),
    motherLink('mgm', 'mother'),
    fatherLink('gf', 'uncle'),
    motherLink('gm', 'uncle'),
    fatherLink('father', 'me'),
    motherLink('mother', 'me'),
    fatherLink('father', 'brother'),
    motherLink('mother', 'brother'),
    fatherLink('father', 'halfBrother'),
    motherLink('otherMother', 'halfBrother'),
    fatherLink('brother', 'nephew'),
    motherLink('brotherWife', 'nephew'),
    fatherLink('uncle', 'cousin'),
    fatherLink('me', 'son'),
    motherLink('wife', 'son'),
    fatherLink('me', 'exSon'),
    motherLink('exWife', 'exSon'),
    fatherLink('me', 'adopted', type: ParentLinkType.adoptive),
    fatherLink('me', 'fostered', type: ParentLinkType.foster),
    fatherLink(
      'me',
      'reviewed',
      type: ParentLinkType.biological,
      status: ParentLinkStatus.underReview,
    ),
    // Wife's sister's child sits in the same generation as center's children.
    fatherLink('wifeSister', 'wifeSisterChild'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-gg', 'ggf', 'ggm'),
    testUnion('u-gp', 'gf', 'gm'),
    testUnion('u-mgp', 'mgf', 'mgm'),
    testUnion('u-parents', 'father', 'mother'),
    testUnion('u-half-mother', 'father', 'otherMother'),
    testUnion('u-me-wife', 'me', 'wife'),
    testUnion('u-me-ex', 'me', 'exWife', state: UnionState.irrevocablyDivorced),
    testUnion('u-brother', 'brother', 'brotherWife'),
  ],
);

String _unitKeyOf(TreeLayout layout, String personId) {
  final NodePosition node = layout.primaryOccurrenceOf(PersonId(personId))!;
  for (final LayoutUnit unit in layout.units) {
    if (unit.occurrenceIds.contains(node.occurrenceId)) {
      return unit.key;
    }
  }
  fail('unit not found for $personId');
}

double _centerX(TreeLayout layout, String personId) =>
    layout.primaryOccurrenceOf(PersonId(personId))!.bounds.centerX;

double _unitCenterX(TreeLayout layout, LayoutUnit unit) {
  double sum = 0;
  for (final OccurrenceId occurrenceId in unit.occurrenceIds) {
    sum += layout.registry.occurrenceById(occurrenceId)!.bounds.centerX;
  }
  return sum / unit.occurrenceIds.length;
}

LayoutUnit _unitContainingOccurrence(TreeLayout layout, OccurrenceId id) =>
    layout.units.firstWhere(
      (LayoutUnit unit) => unit.occurrenceIds.contains(id),
    );

int _countInversions(TreeLayout layout) {
  final LayoutUnit centerUnit = _unitContainingOccurrence(
    layout,
    layout.centerOccurrenceId!,
  );
  final double centerX = _unitCenterX(layout, centerUnit);
  final Map<int, List<LayoutUnit>> rows = <int, List<LayoutUnit>>{};
  for (final LayoutUnit unit in layout.units) {
    rows.putIfAbsent(unit.generation, () => <LayoutUnit>[]).add(unit);
  }
  int inversions = 0;
  for (final List<LayoutUnit> row in rows.values) {
    final List<({double distance, double offset})> items =
        <({double distance, double offset})>[];
    for (final LayoutUnit unit in row) {
      items.add((
        distance: layout.unitDistanceOf(unit.key),
        offset: (_unitCenterX(layout, unit) - centerX).abs(),
      ));
    }
    for (int i = 0; i < items.length; i++) {
      for (int j = i + 1; j < items.length; j++) {
        final first = items[i];
        final second = items[j];
        if (first.distance < second.distance &&
            first.offset > second.offset + 1e-9) {
          inversions++;
        } else if (second.distance < first.distance &&
            second.offset > first.offset + 1e-9) {
          inversions++;
        }
      }
    }
  }
  return inversions;
}

void main() {
  test('kinship distances follow confirmed biological lineage and current union only', () {
    final TreeLayout layout = TreeLayout.compute(
      _distanceTree(),
      centerId: PersonId('me'),
    );
    expect(layout.centerId, PersonId('me'));
    expect(layout.centerOccurrenceId, isNotNull);
    expect(layout.kinshipDistanceOf(PersonId('me')), 0);
    expect(layout.kinshipDistanceOf(PersonId('wife')), 1);
    expect(layout.kinshipDistanceOf(PersonId('father')), 1);
    expect(layout.kinshipDistanceOf(PersonId('mother')), 1);
    expect(layout.kinshipDistanceOf(PersonId('son')), 1);
    expect(layout.kinshipDistanceOf(PersonId('exSon')), 1);
    expect(layout.kinshipDistanceOf(PersonId('brother')), 2);
    expect(layout.kinshipDistanceOf(PersonId('halfBrother')), 2);
    expect(layout.kinshipDistanceOf(PersonId('gf')), 2);
    expect(layout.kinshipDistanceOf(PersonId('exWife')), 2);
    expect(layout.kinshipDistanceOf(PersonId('nephew')), 3);
    expect(layout.kinshipDistanceOf(PersonId('brotherWife')), 3);
    expect(layout.kinshipDistanceOf(PersonId('uncle')), 3);
    expect(layout.kinshipDistanceOf(PersonId('cousin')), 4);
    expect(layout.kinshipDistanceOf(PersonId('adopted')), double.infinity);
    expect(layout.kinshipDistanceOf(PersonId('fostered')), double.infinity);
    expect(layout.kinshipDistanceOf(PersonId('reviewed')), double.infinity);
    // Unit distance is the nearest side of a couple unit.
    expect(
      layout.unitDistanceOf(_unitKeyOf(layout, 'me')),
      lessThanOrEqualTo(layout.unitDistanceOf(_unitKeyOf(layout, 'brother'))),
    );
    expect(layout.unitDistanceOf(_unitKeyOf(layout, 'brother')), 2);
    expect(layout.unitDistanceOf(_unitKeyOf(layout, 'father')), 1);
    expect(
      layout.unitDistanceOf(_unitKeyOf(layout, 'adopted')),
      double.infinity,
    );
  });

  test(
    'foster row is lineage row when present else fosterer generation plus one',
    () {
      // Fostered child has confirmed biological parents in row 0; fosterer is
      // in generation 1 (child of fg). Lineage row must win (row 1, not 2).
      final FamilyTree withLineage = testTree(
        id: 'l01-foster-lineage',
        people: <Person>[
          testPerson('bf', sex: PersonSex.male),
          testPerson('bm', sex: PersonSex.female),
          testPerson('fg', sex: PersonSex.male),
          testPerson('fosterer', sex: PersonSex.female),
          testPerson('fostered', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('bf', 'fostered'),
          motherLink('bm', 'fostered'),
          fatherLink('fg', 'fosterer'),
          motherLink('fosterer', 'fostered', type: ParentLinkType.foster),
        ],
      );
      final TreeLayout lineageLayout = TreeLayout.compute(withLineage);
      final int bioRow = lineageLayout
          .primaryOccurrenceOf(PersonId('fostered'))!
          .generation;
      expect(bioRow, 1);
      expect(
        lineageLayout.primaryOccurrenceOf(PersonId('fosterer'))!.generation,
        1,
      );
      expect(lineageLayout.parentChildEdges, hasLength(4));

      // No biological lineage: child sits at fosterer generation + 1.
      final FamilyTree withoutLineage = testTree(
        id: 'l01-foster-no-lineage',
        people: <Person>[
          testPerson('fg', sex: PersonSex.male),
          testPerson('fosterer', sex: PersonSex.female),
          testPerson('fostered', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('fg', 'fosterer'),
          motherLink('fosterer', 'fostered', type: ParentLinkType.foster),
        ],
      );
      final TreeLayout fosterLayout = TreeLayout.compute(withoutLineage);
      expect(
        fosterLayout.primaryOccurrenceOf(PersonId('fosterer'))!.generation,
        1,
      );
      expect(
        fosterLayout.primaryOccurrenceOf(PersonId('fostered'))!.generation,
        2,
      );
    },
  );

  test('center and occurrence anchor invalidate the previous layout cache', () {
    final FamilyTree tree = _distanceTree();
    final TreeLayout centeredMe = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
    );
    final TreeLayout same = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
      previous: centeredMe,
    );
    expect(identical(same, centeredMe), isTrue);
    final TreeLayout centeredEx = TreeLayout.compute(
      tree,
      centerId: PersonId('exWife'),
      previous: centeredMe,
    );
    expect(identical(centeredEx, centeredMe), isFalse);
    expect(centeredEx.centerId, PersonId('exWife'));

    final FamilyTree multi = multiMarriageTree();
    final List<NodePosition> f1Occurrences = TreeLayout.compute(multi)
        .occurrencesOf(PersonId('f1'));
    expect(f1Occurrences.length, greaterThanOrEqualTo(2));
    final OccurrenceId first = f1Occurrences[0].occurrenceId;
    final OccurrenceId second = f1Occurrences[1].occurrenceId;
    final TreeLayout anchoredFirst = TreeLayout.compute(
      multi,
      centerId: PersonId('f1'),
      centerOccurrenceId: first,
    );
    expect(anchoredFirst.centerOccurrenceId, first);
    final TreeLayout anchoredSecond = TreeLayout.compute(
      multi,
      centerId: PersonId('f1'),
      centerOccurrenceId: second,
      previous: anchoredFirst,
    );
    expect(identical(anchoredSecond, anchoredFirst), isFalse);
    expect(anchoredSecond.centerOccurrenceId, second);
  });

  test('ancestor rows keep paternal right and maternal left with proximity within each side and full English mirror', () {
    final FamilyTree tree = _distanceTree();
    final TreeLayout rtl = TreeLayout.compute(tree, centerId: PersonId('me'));
    final TreeLayout ltr = TreeLayout.compute(
      tree,
      centerId: PersonId('me'),
      direction: LayoutDirection.ltr,
    );
    final int centerGen = rtl.primaryOccurrenceOf(PersonId('me'))!.generation;
    final int ancestorRow = rtl.primaryOccurrenceOf(PersonId('gf'))!.generation;
    expect(ancestorRow, lessThan(centerGen));
    final double maternal = (_centerX(rtl, 'mgf') + _centerX(rtl, 'mgm')) / 2;
    final double paternal = _centerX(rtl, 'gf');
    final double greatUncle = _centerX(rtl, 'greatUncle');
    expect(paternal, greaterThan(maternal));
    expect(greatUncle, greaterThan(maternal));
    // Paternal-side proximity: grandfather distance 2 is closer than
    // great-uncle (grandfather's brother) distance 4.
    final String grandUnit = _unitKeyOf(rtl, 'gf');
    final String uncleUnit = _unitKeyOf(rtl, 'greatUncle');
    expect(rtl.unitDistanceOf(grandUnit), 2);
    expect(rtl.unitDistanceOf(uncleUnit), 4);
    double unitCenter(TreeLayout layout, String unitKey) => _unitCenterX(
      layout,
      layout.units.firstWhere(
        (LayoutUnit candidate) => candidate.key == unitKey,
      ),
    );

    final double centerX = unitCenter(rtl, _unitKeyOf(rtl, 'me'));
    final double grandOffset = (unitCenter(rtl, grandUnit) - centerX).abs();
    final double uncleOffset = (unitCenter(rtl, uncleUnit) - centerX).abs();
    expect(grandOffset, lessThanOrEqualTo(uncleOffset + 1e-6));

    // English layout is the exact horizontal mirror.
    for (final NodePosition node in rtl.nodes) {
      final NodePosition mirrored = ltr.registry.occurrenceById(
        node.occurrenceId,
      )!;
      expect(
        mirrored.bounds.left + node.bounds.right,
        closeTo(rtl.canvasWidth, 1e-6),
      );
    }
    expect(ltr.canvasWidth, closeTo(rtl.canvasWidth, 1e-6));
    expect(ltr.stats.proximityInversions, rtl.stats.proximityInversions);
    expect(
      (_centerX(ltr, 'gf') + _centerX(ltr, 'gm')) / 2,
      lessThan((_centerX(ltr, 'mgf') + _centerX(ltr, 'mgm')) / 2),
    );
  });

  test('proximity inversions decrease or stay and match independent count', () {
    for (final FamilyTree tree in <FamilyTree>[
      _distanceTree(),
      ownerCoreScenarioTree(),
      ownerPhoneScenarioTree(),
      paternalMaternalTree(),
      polygamyTree(),
      hundredPersonTree(),
    ]) {
      final PersonId center = tree.people.first.id;
      final TreeLayout layout = TreeLayout.compute(tree, centerId: center);
      expect(
        layout.stats.proximityInversions,
        lessThanOrEqualTo(layout.stats.initialProximityInversions),
      );
      expect(
        layout.stats.proximityInversions,
        _countInversions(layout),
        reason: '${tree.id.value} proximity inversion counter',
      );
      expect(layout.stats.hardConstraintViolations, 0);
      expect(layout.stats.siblingSplits, 0);
      expect(layout.stats.parentRowViolations, 0);
    }
  });

  test(
    'each wife children stay centered on her unit with proximity enabled',
    () {
      final FamilyTree tree = polygamyTree();
      final TreeLayout layout = TreeLayout.compute(
        tree,
        centerId: PersonId('h'),
      );
      expect(layout.stats.centeringMax, lessThanOrEqualTo(80 + 1e-3));
      expect(layout.stats.centeringMean, lessThanOrEqualTo(160 / 7 + 1e-3));
      String coupleUnitWith(String first, String second) {
        final PersonId firstId = PersonId(first);
        final PersonId secondId = PersonId(second);
        for (final LayoutUnit unit in layout.units) {
          final Set<PersonId> members = <PersonId>{
            for (final OccurrenceId occurrenceId in unit.occurrenceIds)
              layout.registry.personOfOccurrence(occurrenceId)!,
          };
          if (members.contains(firstId) && members.contains(secondId)) {
            return unit.key;
          }
        }
        fail('unit not found for $first+$second');
      }

      double unitCenter(String key) {
        final LayoutUnit unit = layout.units.firstWhere(
          (LayoutUnit candidate) => candidate.key == key,
        );
        return _unitCenterX(layout, unit);
      }

      final String w1Unit = coupleUnitWith('h', 'w1');
      final String w2Unit = coupleUnitWith('h', 'w2');
      expect(w1Unit, isNot(w2Unit));

      // c1 is child of h+w1, c2 child of h+w2; each child centers under its
      // mother's own unit.
      expect(
        (_centerX(layout, 'c1') - unitCenter(w1Unit)).abs(),
        lessThanOrEqualTo(80 + 1e-3),
      );
      expect(
        (_centerX(layout, 'c2') - unitCenter(w2Unit)).abs(),
        lessThanOrEqualTo(80 + 1e-3),
      );
    },
  );

  test('controller changes center alone immediately with fresh labels and occurrence anchor', () {
    final FamilyTree tree = multiMarriageTree();
    final TreeController controller = TreeController(
      tree: tree,
      initialCenterId: PersonId('g1'),
    );
    addTearDown(controller.dispose);
    final TreeLayout initial = controller.layout;
    expect(initial.centerId, PersonId('g1'));
    final List<NodePosition> f1Occurrences = initial.registry.occurrencesOf(
      PersonId('f1'),
    );
    final OccurrenceId first = f1Occurrences[0].occurrenceId;
    final OccurrenceId second = f1Occurrences[1].occurrenceId;

    controller.selectCenter(PersonId('f1'), occurrenceId: first);
    final TreeLayout afterFirst = controller.layout;
    expect(identical(afterFirst, initial), isFalse);
    expect(afterFirst.centerId, PersonId('f1'));
    expect(afterFirst.centerOccurrenceId, first);
    expect(controller.centerId, PersonId('f1'));
    final int requestAfterFirst = controller.requestSequence;

    // Same person, another occurrence: anchor and layout change, perspective
    // request does not because the center person is unchanged.
    controller.selectCenter(PersonId('f1'), occurrenceId: second);
    expect(identical(controller.layout, afterFirst), isFalse);
    expect(controller.layout.centerOccurrenceId, second);
    expect(controller.requestSequence, requestAfterFirst);

    // Re-selecting the same occurrence is a no-op.
    final TreeLayout afterSecond = controller.layout;
    controller.selectCenter(PersonId('f1'), occurrenceId: second);
    expect(identical(controller.layout, afterSecond), isTrue);

    // Zoom and explanation still never recompute the layout.
    controller.setZoom(1.5);
    expect(identical(controller.layout, afterSecond), isTrue);
    controller.openExplanation(PersonId('g1'));
    expect(identical(controller.layout, afterSecond), isTrue);
    controller.closeExplanation();
    expect(identical(controller.layout, afterSecond), isTrue);
  });
}
