import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';
import '../../support/t05_layout_fixtures.dart';

FamilyTree _reversed(FamilyTree tree) => FamilyTree.fromIllustrativeParts(
  id: tree.id,
  name: tree.name,
  ownerId: tree.ownerId,
  people: tree.people.reversed.toList(),
  parentLinks: tree.parentLinks.reversed.toList(),
  unions: tree.unions.reversed.toList(),
  claims: tree.claims.reversed.toList(),
  duplicateSuspicions: tree.duplicateSuspicions.reversed.toList(),
);

FamilyTree _spouseSiblingTree() => testTree(
  id: 't12-spouse-siblings',
  people: <Person>[
    testPerson('hpF', sex: PersonSex.male),
    testPerson('hpM', sex: PersonSex.female),
    testPerson('wpF', sex: PersonSex.male),
    testPerson('wpM', sex: PersonSex.female),
    testPerson('husband', sex: PersonSex.male),
    testPerson('hSister', sex: PersonSex.female),
    testPerson('wife', sex: PersonSex.female),
    testPerson('wBrother', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('hpF', 'husband'),
    motherLink('hpM', 'husband'),
    fatherLink('hpF', 'hSister'),
    motherLink('hpM', 'hSister'),
    fatherLink('wpF', 'wife'),
    motherLink('wpM', 'wife'),
    fatherLink('wpF', 'wBrother'),
    motherLink('wpM', 'wBrother'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-hp', 'hpF', 'hpM'),
    testUnion('u-wp', 'wpF', 'wpM'),
    testUnion('u-couple', 'husband', 'wife'),
  ],
);

FamilyTree _bilateralSpouseSiblingTree() => testTree(
  id: 't12-bilateral',
  people: <Person>[
    testPerson('hpF', sex: PersonSex.male),
    testPerson('hpM', sex: PersonSex.female),
    testPerson('wpF', sex: PersonSex.male),
    testPerson('wpM', sex: PersonSex.female),
    testPerson('husband', sex: PersonSex.male),
    testPerson('hSister', sex: PersonSex.female),
    testPerson('wife', sex: PersonSex.female),
    testPerson('wBrother', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('hpF', 'husband'),
    motherLink('hpM', 'husband'),
    fatherLink('hpF', 'hSister'),
    motherLink('hpM', 'hSister'),
    fatherLink('wpF', 'wife'),
    motherLink('wpM', 'wife'),
    fatherLink('wpF', 'wBrother'),
    motherLink('wpM', 'wBrother'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-hp', 'hpF', 'hpM'),
    testUnion('u-wp', 'wpF', 'wpM'),
    testUnion('u-couple', 'husband', 'wife'),
  ],
);

FamilyTree _repeatedSpouseSiblingTree() => testTree(
  id: 't12-repeated-spouse-siblings',
  people: <Person>[
    testPerson('gf', sex: PersonSex.male),
    testPerson('gm', sex: PersonSex.female),
    testPerson('sister', sex: PersonSex.female),
    testPerson('wife', sex: PersonSex.female),
    testPerson('h1', sex: PersonSex.male),
    testPerson('h2', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'sister'),
    motherLink('gm', 'sister'),
    fatherLink('gf', 'wife'),
    motherLink('gm', 'wife'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-grandparents', 'gf', 'gm'),
    testUnion('u-h1', 'h1', 'wife'),
    testUnion('u-h2', 'h2', 'wife'),
  ],
);

FamilyTree _twoChildDateTree({
  required PartialDate? firstDate,
  required PartialDate? secondDate,
}) => testTree(
  id: 't12-two-child-dates',
  people: <Person>[
    testPerson('father', sex: PersonSex.male),
    testPerson('mother', sex: PersonSex.female),
    Person(
      id: PersonId('aa'),
      displayName: 'الطفل أ',
      sex: PersonSex.male,
      birthDate: firstDate,
    ),
    Person(
      id: PersonId('zz'),
      displayName: 'الطفل ب',
      sex: PersonSex.female,
      birthDate: secondDate,
    ),
  ],
  parentLinks: <ParentLink>[
    fatherLink('father', 'aa'),
    motherLink('mother', 'aa'),
    fatherLink('father', 'zz'),
    motherLink('mother', 'zz'),
  ],
  unions: <UnionPeriod>[testUnion('u-parents', 'father', 'mother')],
);

FamilyTree _calendarSiblingTree() => testTree(
  id: 't12-calendar-siblings',
  people: <Person>[
    testPerson('father', sex: PersonSex.male),
    testPerson('mother', sex: PersonSex.female),
    Person(
      id: PersonId('olderG'),
      displayName: 'أكبر ميلادي',
      sex: PersonSex.male,
      birthDate: PartialDate.year(2000),
    ),
    Person(
      id: PersonId('youngerG'),
      displayName: 'أصغر ميلادي',
      sex: PersonSex.female,
      birthDate: PartialDate.year(2005),
    ),
    Person(
      id: PersonId('olderH'),
      displayName: 'أكبر هجري',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1400, calendar: CalendarSystem.hijri),
    ),
    Person(
      id: PersonId('youngerH'),
      displayName: 'أصغر هجري',
      sex: PersonSex.female,
      birthDate: PartialDate.year(1405, calendar: CalendarSystem.hijri),
    ),
    Person(
      id: PersonId('monthOlder'),
      displayName: 'أقدم شهرًا',
      sex: PersonSex.male,
      birthDate: PartialDate.month(2008, 2),
    ),
    Person(
      id: PersonId('monthYounger'),
      displayName: 'أحدث شهرًا',
      sex: PersonSex.female,
      birthDate: PartialDate.month(2008, 9),
    ),
    Person(
      id: PersonId('sameG1'),
      displayName: 'سنة واحدة ١',
      sex: PersonSex.male,
      birthDate: PartialDate.year(2010),
    ),
    Person(
      id: PersonId('sameG2'),
      displayName: 'سنة واحدة ٢',
      sex: PersonSex.female,
      birthDate: PartialDate.year(2010),
    ),
    Person(
      id: PersonId('unknownDate'),
      displayName: 'بلا تاريخ',
      sex: PersonSex.male,
    ),
    Person(
      id: PersonId('crossGreg'),
      displayName: 'ميلادي ١٤٠٠',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1400),
    ),
    Person(
      id: PersonId('crossHijri'),
      displayName: 'هجري ٢٠٠٠',
      sex: PersonSex.female,
      birthDate: PartialDate.year(2000, calendar: CalendarSystem.hijri),
    ),
  ],
  parentLinks: <ParentLink>[
    for (final String child in <String>[
      'olderG',
      'youngerG',
      'olderH',
      'youngerH',
      'monthOlder',
      'monthYounger',
      'sameG1',
      'sameG2',
      'unknownDate',
      'crossGreg',
      'crossHijri',
    ]) ...<ParentLink>[
      fatherLink('father', child),
      motherLink('mother', child),
    ],
  ],
  unions: <UnionPeriod>[testUnion('u-parents', 'father', 'mother')],
);

double _center(TreeLayout layout, String id) =>
    layout.primaryOccurrenceOf(PersonId(id))!.bounds.centerX;

/// Independent check of unit ordering, sibling age ordering from raw tree
/// data, and non-overlap (does not read LayoutStats.hardConstraintViolations).
void _expectIndependentGeometry(FamilyTree tree, TreeLayout layout) {
  for (final LayoutUnit unit in layout.units) {
    if (unit.occurrenceIds.length < 2) {
      continue;
    }
    final NodePosition first = layout.registry.occurrenceById(
      unit.occurrenceIds.first,
    )!;
    final NodePosition second = layout.registry.occurrenceById(
      unit.occurrenceIds.last,
    )!;
    expect(first.bounds.centerX, lessThan(second.bounds.centerX - 1e-9));
  }
  final Map<String, List<PersonId>> siblings = <String, List<PersonId>>{};
  final Map<PersonId, Set<String>> parents = <PersonId, Set<String>>{};
  for (final ParentLink link in tree.parentLinks) {
    parents
        .putIfAbsent(link.childId, () => <String>{})
        .add(link.parentId.value);
  }
  for (final MapEntry<PersonId, Set<String>> entry in parents.entries) {
    final List<String> sorted = entry.value.toList()..sort();
    siblings.putIfAbsent(sorted.join('+'), () => <PersonId>[]).add(entry.key);
  }
  for (final List<PersonId> group in siblings.values) {
    for (int i = 0; i < group.length; i++) {
      for (int j = i + 1; j < group.length; j++) {
        final PersonId a = group[i];
        final PersonId b = group[j];
        final Person? pa = tree.personById(a);
        final Person? pb = tree.personById(b);
        if (pa?.birthDate == null || pb?.birthDate == null) {
          continue;
        }
        final NodePosition? na = layout.primaryOccurrenceOf(a);
        final NodePosition? nb = layout.primaryOccurrenceOf(b);
        if (na == null ||
            nb == null ||
            na.generation != nb.generation ||
            na.occurrenceId == nb.occurrenceId) {
          continue;
        }
        if (pa!.birthDate!.isDefinitelyBefore(pb!.birthDate!)) {
          expect(
            _center(layout, a.value),
            greaterThan(_center(layout, b.value)),
            reason: '$a older than $b',
          );
        } else if (pb.birthDate!.isDefinitelyBefore(pa.birthDate!)) {
          expect(
            _center(layout, b.value),
            greaterThan(_center(layout, a.value)),
            reason: '$b older than $a',
          );
        }
      }
    }
  }
  for (int i = 0; i < layout.nodes.length; i++) {
    for (int j = i + 1; j < layout.nodes.length; j++) {
      expect(
        layout.nodes[i].bounds.overlaps(layout.nodes[j].bounds),
        isFalse,
        reason:
            'overlap ${layout.nodes[i].occurrenceId.value} '
            '${layout.nodes[j].occurrenceId.value}',
      );
    }
  }
}

void main() {
  test('wife siblings precede and husband siblings follow the couple unit', () {
    final FamilyTree tree = _spouseSiblingTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    final double wBrother = _center(layout, 'wBrother');
    final double couple =
        (layout.primaryOccurrenceOf(PersonId('husband'))!.bounds.centerX +
            layout.primaryOccurrenceOf(PersonId('wife'))!.bounds.centerX) /
        2;
    final double hSister = _center(layout, 'hSister');
    expect(wBrother, lessThan(couple - 1e-6));
    expect(couple, lessThan(hSister - 1e-6));
    expect(layout.stats.siblingSplits, 0);
    expect(layout.stats.hardConstraintViolations, 0);
  });

  test(
    '3b still applies to a bilateral couple unit without sibling conflict',
    () {
      final FamilyTree tree = _bilateralSpouseSiblingTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      final double wBrother = _center(layout, 'wBrother');
      final double couple =
          (layout.primaryOccurrenceOf(PersonId('husband'))!.bounds.centerX +
              layout.primaryOccurrenceOf(PersonId('wife'))!.bounds.centerX) /
          2;
      final double hSister = _center(layout, 'hSister');
      expect(wBrother, lessThan(couple - 1e-6));
      expect(couple, lessThan(hSister - 1e-6));
      expect(layout.stats.siblingSplits, 0);
      expect(layout.stats.hardConstraintViolations, 0);
    },
  );

  test(
    '3b skips the repeated spouse self unit and keeps sister constraints',
    () {
      final FamilyTree tree = _repeatedSpouseSiblingTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      final double sister = _center(layout, 'sister');
      final double h1 = layout
          .primaryOccurrenceOf(PersonId('h1'))!
          .bounds
          .centerX;
      final double h2 = layout
          .primaryOccurrenceOf(PersonId('h2'))!
          .bounds
          .centerX;
      // The wife's sister is a known sibling of both couple occurrences and
      // must precede both; the repeated wife herself must not add a self-unit
      // edge between the two couple units.
      expect(sister, lessThan(h1 - 1e-6));
      expect(sister, lessThan(h2 - 1e-6));
      expect(layout.registry.occurrenceCountOf(PersonId('wife')), 2);
      expect(layout.stats.siblingSplits, 0);
      expect(layout.stats.hardConstraintViolations, 0);
    },
  );

  test('definite same-calendar dates add age order; unknown/cross calendar/same year do not', () {
    // Positive control: aa (2000) is older than zz (2005) and must lead right.
    final TreeLayout dated = TreeLayout.compute(
      _twoChildDateTree(
        firstDate: PartialDate.year(2000),
        secondDate: PartialDate.year(2005),
      ),
    );
    expect(_center(dated, 'aa'), greaterThan(_center(dated, 'zz')));

    // Unknown date: no age edge; default deterministic key order puts aa left.
    final TreeLayout unknown = TreeLayout.compute(
      _twoChildDateTree(firstDate: PartialDate.year(2000), secondDate: null),
    );
    expect(_center(unknown, 'aa'), lessThan(_center(unknown, 'zz')));

    // Gregorian 2000 vs Hijri 1400: numeric values would make the Hijri child
    // older (right) but different calendars must not compare; key order keeps
    // the Hijri child (aa) left.
    final TreeLayout crossCalendar = TreeLayout.compute(
      _twoChildDateTree(
        firstDate: PartialDate.year(1400, calendar: CalendarSystem.hijri),
        secondDate: PartialDate.year(2000),
      ),
    );
    expect(
      _center(crossCalendar, 'aa'),
      lessThan(_center(crossCalendar, 'zz')),
    );

    // Same Gregorian year: no invented month/day order; aa stays left.
    final TreeLayout sameYear = TreeLayout.compute(
      _twoChildDateTree(
        firstDate: PartialDate.year(2010),
        secondDate: PartialDate.year(2010),
      ),
    );
    expect(_center(sameYear, 'aa'), lessThan(_center(sameYear, 'zz')));
    expect(sameYear.stats.hardConstraintViolations, 0);
    final TreeLayout reversed = TreeLayout.compute(
      _reversed(
        _twoChildDateTree(
          firstDate: PartialDate.year(2010),
          secondDate: PartialDate.year(2010),
        ),
      ),
    );
    expect(reversed.nodes, sameYear.nodes);
  });

  test(
    'both calendars, partial precision and unknown dates order siblings',
    () {
      final FamilyTree tree = _calendarSiblingTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      expect(
        _center(layout, 'olderG'),
        greaterThan(_center(layout, 'youngerG')),
      );
      expect(
        _center(layout, 'olderH'),
        greaterThan(_center(layout, 'youngerH')),
      );
      expect(
        _center(layout, 'monthOlder'),
        greaterThan(_center(layout, 'monthYounger')),
      );
      expect(_center(layout, 'sameG1'), isNot(_center(layout, 'sameG2')));
      expect(layout.stats.hardConstraintViolations, 0);
      expect(layout.stats.siblingSplits, 0);
      final TreeLayout reversed = TreeLayout.compute(_reversed(tree));
      expect(reversed.nodes, layout.nodes);
      expect(reversed.edges, layout.edges);
      _expectIndependentGeometry(tree, layout);
    },
  );

  test(
    'independent geometry and age constraints hold on all fixed families',
    () {
      final QaFamilyDataset dataset = QaFamilyDataset.load();
      final Map<String, FamilyTree> families = <String, FamilyTree>{
        'base': domainTreeFromFixture(dataset.treeById('base')!),
        'affinity': domainTreeFromFixture(dataset.treeById('affinity')!),
        'ownerCore': ownerCoreScenarioTree(),
        'ownerInLaw': ownerInLawScenarioTree(),
        'ownerPhone': ownerPhoneScenarioTree(),
        'cousin': cousinMarriageTree(),
        'paternal': paternalMaternalTree(),
        'siblingAge': siblingAgeTree(),
        'crossGen': crossGenWithChildrenTree(),
        'isolated': isolatedCrossGenTree(),
        'multi': multiMarriageTree(),
        'polygamy': polygamyTree(),
        'hundred': hundredPersonTree(),
      };
      for (final MapEntry<String, FamilyTree> entry in families.entries) {
        final TreeLayout layout = TreeLayout.compute(entry.value);
        _expectIndependentGeometry(entry.value, layout);
        expect(layout.stats.hardConstraintViolations, 0, reason: entry.key);
      }
    },
  );

  test('ownerPhone fixture contains both sides, repetition and deceased', () {
    final FamilyTree tree = ownerPhoneScenarioTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    expect(tree.people, hasLength(11));
    expect(layout.registry.distinctPersonCount, 11);
    expect(layout.registry.totalOccurrenceCount, 12);
    expect(layout.isRepeated(PersonId('gf')), isTrue);
    expect(
      tree.personById(PersonId('father'))!.lifeStatus,
      PersonLifeStatus.deceased,
    );
    expect(layout.stats.centeringMax, lessThanOrEqualTo(80 + 1e-6));
    expect(layout.stats.centeringMean, lessThanOrEqualTo(40 + 1e-6));
  });
}
