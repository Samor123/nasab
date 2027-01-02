import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'kinship_builders.dart';

/// L04 fixed family with two cross-married sibling groups.
///
/// Two parent couples `af+am` and `bf+bm` share two child couple units
/// `(a1+b2)` and `(a2+b1)`. Both parent groups route to children in both
/// couple units, creating overlapping sibling-bus spans in one row gap.
/// Synthetic and deterministic.
FamilyTree l04CrossMarriedFamiliesTree() => testTree(
  id: 'l04-cross-married',
  people: <Person>[
    testPerson('af', sex: PersonSex.male, name: 'أب أ'),
    testPerson('am', sex: PersonSex.female, name: 'أم أ'),
    testPerson('bf', sex: PersonSex.male, name: 'أب ب'),
    testPerson('bm', sex: PersonSex.female, name: 'أم ب'),
    testPerson('a1', sex: PersonSex.male, name: 'ابن أ الأول'),
    testPerson('a2', sex: PersonSex.female, name: 'ابنة أ الثانية'),
    testPerson('b1', sex: PersonSex.male, name: 'ابن ب الأول'),
    testPerson('b2', sex: PersonSex.female, name: 'ابنة ب الثانية'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('af', 'a1'),
    motherLink('am', 'a1'),
    fatherLink('af', 'a2'),
    motherLink('am', 'a2'),
    fatherLink('bf', 'b1'),
    motherLink('bm', 'b1'),
    fatherLink('bf', 'b2'),
    motherLink('bm', 'b2'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-a-parents', 'af', 'am'),
    testUnion('u-b-parents', 'bf', 'bm'),
    testUnion('u-a1-b2', 'a1', 'b2'),
    testUnion('u-a2-b1', 'b1', 'a2'),
  ],
);

/// L04 fixed family with two overlapping sibling-bus lanes where the initial
/// greedy lane rank has visible crossings that a vertical lane-rank swap
/// reduces while every card stays fixed. Synthetic.
FamilyTree l04LaneSwapTree() => testTree(
  id: 'l04-lane-swap',
  people: <Person>[
    testPerson('af', sex: PersonSex.male, name: 'والد الأسرة الأولى'),
    testPerson('bf', sex: PersonSex.male, name: 'والد الأسرة الثانية'),
    testPerson('c0', sex: PersonSex.female, name: 'بنت الوالد الأول'),
    testPerson('c1', sex: PersonSex.female, name: 'ابنة الوالد الأول'),
    testPerson('c2', sex: PersonSex.male, name: 'ابن الوالد الثاني'),
    testPerson('c3', sex: PersonSex.male, name: 'ابن الوالد الثاني الثاني'),
    testPerson('c4', sex: PersonSex.female, name: 'ابنة الوالد الأول الثالثة'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('af', 'c0'),
    fatherLink('af', 'c1'),
    fatherLink('af', 'c4'),
    fatherLink('bf', 'c2'),
    fatherLink('bf', 'c3'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-c0-c2', 'c0', 'c2'),
    testUnion('u-c1-c3', 'c1', 'c3'),
  ],
);

/// L04 co-parents without any union record: father `f` and mother `m` are
/// confirmed biological parents of `kid` only. No marriage may be drawn.
FamilyTree l04NoUnionParentsTree() => testTree(
  id: 'l04-no-union-parents',
  people: <Person>[
    testPerson('f', sex: PersonSex.male, name: 'الأب'),
    testPerson('m', sex: PersonSex.female, name: 'الأم'),
    testPerson('kid', sex: PersonSex.male, name: 'الابن'),
    testPerson('kid2', sex: PersonSex.female, name: 'الابنة'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('f', 'kid'),
    motherLink('m', 'kid'),
    fatherLink('f', 'kid2'),
    motherLink('m', 'kid2'),
  ],
);

/// Same co-parent family with an explicit current union record.
FamilyTree l04WithUnionParentsTree() => testTree(
  id: 'l04-with-union-parents',
  people: <Person>[
    testPerson('f', sex: PersonSex.male, name: 'الأب'),
    testPerson('m', sex: PersonSex.female, name: 'الأم'),
    testPerson('kid', sex: PersonSex.male, name: 'الابن'),
  ],
  parentLinks: <ParentLink>[fatherLink('f', 'kid'), motherLink('m', 'kid')],
  unions: <UnionPeriod>[testUnion('u-parents', 'f', 'm')],
);

/// L04 generation-cycle family producing a parent-row violation return path
/// alongside foreign cards in both rows. `a+b` and `c+d` are couples with
/// crossing links `a->c` and `d->b`; `x+y` adds an unrelated foreign couple.
FamilyTree l04CycleReturnTree() => testTree(
  id: 'l04-cycle-return',
  people: <Person>[
    testPerson('a', sex: PersonSex.male, name: 'أ'),
    testPerson('b', sex: PersonSex.female, name: 'ب'),
    testPerson('c', sex: PersonSex.male, name: 'ج'),
    testPerson('d', sex: PersonSex.female, name: 'د'),
    testPerson('x', sex: PersonSex.male, name: 'س'),
    testPerson('y', sex: PersonSex.female, name: 'ص'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-ab', 'a', 'b'),
    testUnion('u-cd', 'c', 'd'),
    testUnion('u-xy', 'x', 'y'),
  ],
  parentLinks: <ParentLink>[fatherLink('a', 'c'), fatherLink('d', 'b')],
);
