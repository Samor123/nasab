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

/// Synthetic asymmetric in-law family for F5 generation-row tests.
///
/// A married couple (`husband`, `wife`) has both sets of parents in row 1.
/// Only one side has grandparents in row 0, selected by [deeperOnHusbandSide].
/// Both sets of parents must still sit directly above the couple.
FamilyTree asymmetricInLawTree({
  required String id,
  required bool deeperOnHusbandSide,
}) => testTree(
  id: id,
  people: <Person>[
    testPerson('husband', sex: PersonSex.male, name: 'زوج'),
    testPerson('wife', sex: PersonSex.female, name: 'زوجة'),
    testPerson('husbandFather', sex: PersonSex.male, name: 'أبو الزوج'),
    testPerson('husbandMother', sex: PersonSex.female, name: 'أم الزوج'),
    testPerson('wifeFather', sex: PersonSex.male, name: 'أبو الزوجة'),
    testPerson('wifeMother', sex: PersonSex.female, name: 'أم الزوجة'),
    testPerson('husbandGrandfather', sex: PersonSex.male, name: 'جد الزوج'),
    testPerson('husbandGrandmother', sex: PersonSex.female, name: 'جدة الزوج'),
    testPerson('wifeGrandfather', sex: PersonSex.male, name: 'جد الزوجة'),
    testPerson('wifeGrandmother', sex: PersonSex.female, name: 'جدة الزوجة'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('husbandFather', 'husband'),
    motherLink('husbandMother', 'husband'),
    fatherLink('wifeFather', 'wife'),
    motherLink('wifeMother', 'wife'),
    if (deeperOnHusbandSide) ...<ParentLink>[
      fatherLink('husbandGrandfather', 'husbandFather'),
      motherLink('husbandGrandmother', 'husbandFather'),
    ] else ...<ParentLink>[
      fatherLink('wifeGrandfather', 'wifeFather'),
      motherLink('wifeGrandmother', 'wifeFather'),
    ],
  ],
  unions: <UnionPeriod>[
    testUnion('u-couple', 'husband', 'wife'),
    testUnion('u-husband-parents', 'husbandFather', 'husbandMother'),
    testUnion('u-wife-parents', 'wifeFather', 'wifeMother'),
    if (deeperOnHusbandSide)
      testUnion(
        'u-husband-grandparents',
        'husbandGrandfather',
        'husbandGrandmother',
      )
    else
      testUnion('u-wife-grandparents', 'wifeGrandfather', 'wifeGrandmother'),
  ],
);
