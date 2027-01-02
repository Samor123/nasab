import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'kinship_builders.dart';

/// Fixed synthetic deep family for L02 ancestor-spine alignment (0046).
///
/// Five ancestor/descendant generations around `me`: parents, two grandparent
/// couples with collaterals on both sides, four great-grandparent couples, a
/// fifth-generation single ancestral couple, a repeated grandfather with a
/// second wife, and siblings/cousins in the lateral branches. No real data.
FamilyTree l02ComplaintTree() {
  final List<Person> people = <Person>[
    testPerson('me', sex: PersonSex.male),
    testPerson('wife', sex: PersonSex.female),
    testPerson('son', sex: PersonSex.male),
    testPerson('daughter', sex: PersonSex.female),
    testPerson('father', sex: PersonSex.male),
    testPerson('mother', sex: PersonSex.female),
    testPerson('pgf', sex: PersonSex.male),
    testPerson('pgm', sex: PersonSex.female),
    testPerson('pgfW2', sex: PersonSex.female),
    testPerson('mgf', sex: PersonSex.male),
    testPerson('mgm', sex: PersonSex.female),
    testPerson('pggf', sex: PersonSex.male),
    testPerson('pggm', sex: PersonSex.female),
    testPerson('pgmf', sex: PersonSex.male),
    testPerson('pgmm', sex: PersonSex.female),
    testPerson('mggf', sex: PersonSex.male),
    testPerson('mggm', sex: PersonSex.female),
    testPerson('mgmf', sex: PersonSex.male),
    testPerson('mgmm', sex: PersonSex.female),
    testPerson('pgggf', sex: PersonSex.male),
    testPerson('pgggm', sex: PersonSex.female),
    testPerson('pUncle', sex: PersonSex.male),
    testPerson('pUncleW', sex: PersonSex.female),
    testPerson('pAunt', sex: PersonSex.female),
    testPerson('pAuntH', sex: PersonSex.male),
    testPerson('pCousinM', sex: PersonSex.male),
    testPerson('pCousinF', sex: PersonSex.female),
    testPerson('pCousin2', sex: PersonSex.male),
    testPerson('mUncle', sex: PersonSex.male),
    testPerson('mUncleW', sex: PersonSex.female),
    testPerson('mAunt', sex: PersonSex.female),
    testPerson('mAuntH', sex: PersonSex.male),
    testPerson('mCousinM', sex: PersonSex.male),
    testPerson('mCousinF', sex: PersonSex.female),
    testPerson('mCousin2', sex: PersonSex.female),
    testPerson('pgGreatUncle', sex: PersonSex.male),
    testPerson('pgGreatUncleW', sex: PersonSex.female),
    testPerson('pgGreatCousin', sex: PersonSex.male),
    testPerson('mgGreatAunt', sex: PersonSex.female),
    testPerson('mgGreatAuntH', sex: PersonSex.male),
    testPerson('mgGreatCousin', sex: PersonSex.male),
  ];

  final List<ParentLink> links = <ParentLink>[
    fatherLink('father', 'me'),
    motherLink('mother', 'me'),
    fatherLink('me', 'son'),
    motherLink('wife', 'son'),
    fatherLink('me', 'daughter'),
    motherLink('wife', 'daughter'),
    fatherLink('pgf', 'father'),
    motherLink('pgm', 'father'),
    fatherLink('pgf', 'pUncle'),
    motherLink('pgm', 'pUncle'),
    fatherLink('pgf', 'pAunt'),
    motherLink('pgm', 'pAunt'),
    fatherLink('mgf', 'mother'),
    motherLink('mgm', 'mother'),
    fatherLink('mgf', 'mUncle'),
    motherLink('mgm', 'mUncle'),
    fatherLink('mgf', 'mAunt'),
    motherLink('mgm', 'mAunt'),
    fatherLink('pggf', 'pgf'),
    motherLink('pggm', 'pgf'),
    fatherLink('pggf', 'pgGreatUncle'),
    motherLink('pggm', 'pgGreatUncle'),
    fatherLink('pgmf', 'pgm'),
    motherLink('pgmm', 'pgm'),
    fatherLink('mggf', 'mgf'),
    motherLink('mggm', 'mgf'),
    fatherLink('mggf', 'mgGreatAunt'),
    motherLink('mggm', 'mgGreatAunt'),
    fatherLink('mgmf', 'mgm'),
    motherLink('mgmm', 'mgm'),
    fatherLink('pgggf', 'pggf'),
    motherLink('pgggm', 'pggf'),
    fatherLink('pUncle', 'pCousinM'),
    motherLink('pUncleW', 'pCousinM'),
    fatherLink('pUncle', 'pCousinF'),
    motherLink('pUncleW', 'pCousinF'),
    fatherLink('pAunt', 'pCousin2'),
    motherLink('pAuntH', 'pCousin2'),
    fatherLink('mUncle', 'mCousinM'),
    motherLink('mUncleW', 'mCousinM'),
    fatherLink('mUncle', 'mCousinF'),
    motherLink('mUncleW', 'mCousinF'),
    fatherLink('mAunt', 'mCousin2'),
    motherLink('mAuntH', 'mCousin2'),
    fatherLink('pgGreatUncle', 'pgGreatCousin'),
    motherLink('pgGreatUncleW', 'pgGreatCousin'),
    fatherLink('mgGreatAunt', 'mgGreatCousin'),
    motherLink('mgGreatAuntH', 'mgGreatCousin'),
  ];

  final List<UnionPeriod> unions = <UnionPeriod>[
    testUnion('u-me-wife', 'me', 'wife'),
    testUnion('u-parents', 'father', 'mother'),
    testUnion('u-pgp', 'pgf', 'pgm'),
    testUnion('u-pgf2', 'pgf', 'pgfW2'),
    testUnion('u-mgp', 'mgf', 'mgm'),
    testUnion('u-pggp', 'pggf', 'pggm'),
    testUnion('u-pgmp', 'pgmf', 'pgmm'),
    testUnion('u-mggp', 'mggf', 'mggm'),
    testUnion('u-mgmp', 'mgmf', 'mgmm'),
    testUnion('u-pgggp', 'pgggf', 'pgggm'),
    testUnion('u-pUncle', 'pUncle', 'pUncleW'),
    testUnion('u-pAunt', 'pAunt', 'pAuntH'),
    testUnion('u-mUncle', 'mUncle', 'mUncleW'),
    testUnion('u-mAunt', 'mAunt', 'mAuntH'),
    testUnion('u-pgGreatUncle', 'pgGreatUncle', 'pgGreatUncleW'),
    testUnion('u-mgGreatAunt', 'mgGreatAunt', 'mgGreatAuntH'),
  ];

  return testTree(
    id: 'l02-complaint',
    people: people,
    parentLinks: links,
    unions: unions,
  );
}

/// Single-parent four-generation chain with center in a couple unit: proves
/// direct alignment targets the center's own card, not the couple midpoint.
FamilyTree l02SingleSpineTree() => testTree(
  id: 'l02-single-spine',
  people: <Person>[
    testPerson('me', sex: PersonSex.male),
    testPerson('spouse', sex: PersonSex.female),
    testPerson('p1', sex: PersonSex.male),
    testPerson('p2', sex: PersonSex.female),
    testPerson('p3', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('p1', 'me'),
    motherLink('p2', 'p1'),
    fatherLink('p3', 'p2'),
  ],
  unions: <UnionPeriod>[testUnion('u-me-spouse', 'me', 'spouse')],
);

/// Parents of unknown sex with ids that keep the maternal card trailing
/// (left in RTL), plus one grandparent couple on each side.
FamilyTree l02UnknownSexParentsTree() => testTree(
  id: 'l02-unknown-sex',
  people: <Person>[
    testPerson('me'),
    testPerson('a', name: 'parent a'),
    testPerson('z', name: 'parent z'),
    testPerson('af', name: 'a father'),
    testPerson('am', name: 'a mother'),
    testPerson('zf', name: 'z father'),
    testPerson('zm', name: 'z mother'),
  ],
  parentLinks: <ParentLink>[
    // `a` is the confirmed mother and `z` the confirmed father, both unknown sex.
    motherLink('a', 'me'),
    fatherLink('z', 'me'),
    fatherLink('af', 'a'),
    motherLink('am', 'a'),
    fatherLink('zf', 'z'),
    motherLink('zm', 'z'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-parents', 'a', 'z'),
    testUnion('u-a', 'af', 'am'),
    testUnion('u-z', 'zf', 'zm'),
  ],
);

/// Unknown-sex parents whose ids place the father on the trailing (left)
/// card while the local P2a rule still keeps the mother's branch leading
/// (left in RTL); the conflicting local branch edge must be counted as a
/// cycle break instead of silently dropping a constraint.
FamilyTree l02RoleCardConflictTree() => testTree(
  id: 'l02-role-card-conflict',
  people: <Person>[
    testPerson('me'),
    testPerson('a', name: 'father a'),
    testPerson('z', name: 'mother z'),
    testPerson('af', name: 'a father'),
    testPerson('am', name: 'a mother'),
    testPerson('zf', name: 'z father'),
    testPerson('zm', name: 'z mother'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('a', 'me'),
    motherLink('z', 'me'),
    fatherLink('af', 'a'),
    motherLink('am', 'a'),
    fatherLink('zf', 'z'),
    motherLink('zm', 'z'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-parents', 'a', 'z'),
    testUnion('u-a', 'af', 'am'),
    testUnion('u-z', 'zf', 'zm'),
  ],
);

/// Center with two occurrences (current and irrevocably divorced marriages)
/// and one biological parent couple, plus a child per marriage.
FamilyTree l02RepeatedCenterTree() => testTree(
  id: 'l02-repeated-center',
  people: <Person>[
    testPerson('me', sex: PersonSex.male),
    testPerson('w1', sex: PersonSex.female),
    testPerson('w2', sex: PersonSex.female),
    testPerson('child1', sex: PersonSex.male),
    testPerson('child2', sex: PersonSex.female),
    testPerson('father', sex: PersonSex.male),
    testPerson('mother', sex: PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    fatherLink('father', 'me'),
    motherLink('mother', 'me'),
    fatherLink('me', 'child1'),
    motherLink('w1', 'child1'),
    fatherLink('me', 'child2'),
    motherLink('w2', 'child2'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-me-w1', 'me', 'w1'),
    testUnion(
      'u-me-w2',
      'me',
      'w2',
      state: UnionState.irrevocablyDivorced,
    ),
    testUnion('u-parents', 'father', 'mother'),
  ],
);

/// Foster, adoptive and under-review links around a biological chain plus a
/// declaration claim; none of them may enter the ancestor spine or create a
/// spouse/union that was not recorded, while every link stays drawn.
FamilyTree l02NonBiologicalTree() => testTree(
  id: 'l02-non-biological',
  people: <Person>[
    testPerson('me', sex: PersonSex.male),
    testPerson('mother', sex: PersonSex.female),
    testPerson('adoptive', sex: PersonSex.male),
    testPerson('foster', sex: PersonSex.female),
    testPerson('reviewed', sex: PersonSex.male),
    testPerson('gm', sex: PersonSex.female),
    testPerson('claimedUncle', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    motherLink('mother', 'me'),
    fatherLink('adoptive', 'me', type: ParentLinkType.adoptive),
    motherLink('foster', 'me', type: ParentLinkType.foster),
    fatherLink(
      'reviewed',
      'me',
      type: ParentLinkType.biological,
      status: ParentLinkStatus.underReview,
    ),
    motherLink('gm', 'mother'),
  ],
  claims: <RelationClaim>[
    testClaim(
      'c-claimed-uncle',
      subjectId: 'me',
      relativeId: 'claimedUncle',
      relation: ClaimRelation.maternalUncle,
    ),
  ],
);

/// Foster-only ancestry has no biological spine at all.
FamilyTree l02FosterOnlyTree() => testTree(
  id: 'l02-foster-only',
  people: <Person>[
    testPerson('me', sex: PersonSex.male),
    testPerson('fosterer', sex: PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    motherLink('fosterer', 'me', type: ParentLinkType.foster),
  ],
);

/// Long single-parent chain with more than 500 drawing units: exercises the
/// `> 500` unit path while keeping direct ancestor alignment active.
FamilyTree l02LargeSpineTree({int length = 620}) {
  assert(length > 500);
  final List<Person> people = <Person>[
    for (int i = 0; i < length; i++)
      testPerson('p$i', sex: i.isEven ? PersonSex.male : PersonSex.female),
  ];
  final List<ParentLink> links = <ParentLink>[
    for (int i = 1; i < length; i++)
      i.isEven
          ? fatherLink('p${i - 1}', 'p$i')
          : motherLink('p${i - 1}', 'p$i'),
  ];
  return testTree(
    id: 'l02-large-spine',
    people: people,
    parentLinks: links,
  );
}
