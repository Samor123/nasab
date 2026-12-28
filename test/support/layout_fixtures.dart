import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'kinship_builders.dart';

/// Synthetic multi-marriage family for layout and rendering tests.
///
/// `f1` is married to both `w1` and `w2`, and `w2` is also married to `h2`.
/// `f1` and `w2` therefore need repeated occurrences while all other people
/// keep one occurrence. `c4` has a single known parent to cover single-parent
/// attachment. No real or fixture family data is copied here.
FamilyTree multiMarriageTree() => testTree(
  id: 'multi-marriage',
  people: <Person>[
    testPerson('g1', sex: PersonSex.male, name: 'سالم'),
    testPerson('g2', sex: PersonSex.female, name: 'جوهرة'),
    testPerson('f1', sex: PersonSex.male, name: 'فهد'),
    testPerson('f2', sex: PersonSex.female, name: 'لولوة'),
    testPerson('w1', sex: PersonSex.female, name: 'مها'),
    testPerson('w2', sex: PersonSex.female, name: 'عائشة'),
    testPerson('h2', sex: PersonSex.male, name: 'راكان'),
    testPerson('c1', sex: PersonSex.male, name: 'بدر'),
    testPerson('c2', sex: PersonSex.female, name: 'دانة'),
    testPerson('c3', sex: PersonSex.male, name: 'وليد'),
    testPerson('c4', sex: PersonSex.female, name: 'شهد'),
    testPerson('c5', sex: PersonSex.male, name: 'زياد'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('g1', 'f1'),
    motherLink('g2', 'f1'),
    fatherLink('g1', 'f2'),
    motherLink('g2', 'f2'),
    fatherLink('f1', 'c1'),
    motherLink('w1', 'c1'),
    fatherLink('f1', 'c2'),
    motherLink('w1', 'c2'),
    fatherLink('f1', 'c3'),
    motherLink('w2', 'c3'),
    fatherLink('h2', 'c5'),
    motherLink('w2', 'c5'),
    fatherLink('f1', 'c4'),
  ],
  unions: <UnionPeriod>[
    testUnion('u1', 'g1', 'g2'),
    testUnion('u2', 'f1', 'w1'),
    testUnion('u3', 'f1', 'w2'),
    testUnion('u4', 'h2', 'w2', state: UnionState.revocablyDivorced),
  ],
);
