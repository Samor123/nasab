import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'kinship_builders.dart';

/// L03 fixed family for half-sibling convergence without full-sibling merger.
///
/// `f` is married to `w1` (ended) and `w2` (current); `w1` is also married to
/// `b`. `a1`/`a2` are full siblings of `f+w1`, `c1` is the half-sibling of
/// `a1`/`a2` through father `f` (mother `w2`), and `d1` is their half-sibling
/// through mother `w1` (father `b`). `c1` and `d1` share no parent. Synthetic.
FamilyTree l03HalfSiblingTree() => testTree(
  id: 'l03-half-siblings',
  people: <Person>[
    testPerson('f', sex: PersonSex.male, name: 'الأب'),
    testPerson('w1', sex: PersonSex.female, name: 'الزوجة الأولى'),
    testPerson('w2', sex: PersonSex.female, name: 'الزوجة الثانية'),
    testPerson('b', sex: PersonSex.male, name: 'الزوج الآخر'),
    testPerson('ff', sex: PersonSex.male, name: 'أبو الأب'),
    testPerson('fm', sex: PersonSex.female, name: 'أم الأب'),
    testPerson('w1f', sex: PersonSex.male, name: 'أبو الأولى'),
    testPerson('w1m', sex: PersonSex.female, name: 'أم الأولى'),
    testPerson('w2f', sex: PersonSex.male, name: 'أبو الثانية'),
    testPerson('w2m', sex: PersonSex.female, name: 'أم الثانية'),
    testPerson('a1', sex: PersonSex.male, name: 'ابن الأولى الأول'),
    testPerson('a2', sex: PersonSex.female, name: 'ابنة الأولى الثانية'),
    testPerson('c1', sex: PersonSex.male, name: 'ابن الثانية'),
    testPerson('d1', sex: PersonSex.female, name: 'ابنة الأخرى'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('ff', 'f'),
    motherLink('fm', 'f'),
    fatherLink('w1f', 'w1'),
    motherLink('w1m', 'w1'),
    fatherLink('w2f', 'w2'),
    motherLink('w2m', 'w2'),
    fatherLink('f', 'a1'),
    motherLink('w1', 'a1'),
    fatherLink('f', 'a2'),
    motherLink('w1', 'a2'),
    fatherLink('f', 'c1'),
    motherLink('w2', 'c1'),
    fatherLink('b', 'd1'),
    motherLink('w1', 'd1'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-fp', 'ff', 'fm'),
    testUnion('u-w1p', 'w1f', 'w1m'),
    testUnion('u-w2p', 'w2f', 'w2m'),
    testUnion('u-f-w1', 'f', 'w1', state: UnionState.irrevocablyDivorced),
    testUnion('u-f-w2', 'f', 'w2'),
    testUnion('u-b-w1', 'b', 'w1'),
  ],
);

/// L03 harder half-sibling convergence family: repeated father `p03` with two
/// wives (`p00` current, `p01` revocably divorced), `p00` also in a current
/// union with `p04` (who is also married to `p05`), their children `p06`,
/// `p07`, `p08`, a separate ordinary family `p09+p10 -> p11`, and `p12+p13`
/// parents of `p00`. It exposes remaining shared-parent gaps after the base
/// constraints and requires the soft convergence refinement. Synthetic.
FamilyTree l03HalfSiblingConvergenceTree() => testTree(
  id: 'l03-half-sibling-convergence',
  people: <Person>[
    testPerson('p00', sex: PersonSex.female, name: 'الزوجة القائمة'),
    testPerson('p01', sex: PersonSex.female, name: 'الزوجة السابقة'),
    testPerson('p02', sex: PersonSex.female, name: 'شخص منفصل'),
    testPerson('p03', sex: PersonSex.male, name: 'الأب متعدد الزوجات'),
    testPerson('p04', sex: PersonSex.male, name: 'الزوج الثاني'),
    testPerson('p05', sex: PersonSex.female, name: 'زوجة الزوج الثاني'),
    testPerson('p06', sex: PersonSex.male, name: 'ابن الأولى'),
    testPerson('p07', sex: PersonSex.female, name: 'ابنة السابقة'),
    testPerson('p08', sex: PersonSex.male, name: 'ابن الثانية'),
    testPerson('p09', sex: PersonSex.male, name: 'أب أسرة أخرى'),
    testPerson('p10', sex: PersonSex.female, name: 'أم أسرة أخرى'),
    testPerson('p11', sex: PersonSex.male, name: 'ابن الأسرة الأخرى'),
    testPerson('p12', sex: PersonSex.male, name: 'جد الزوجة القائمة'),
    testPerson('p13', sex: PersonSex.female, name: 'جدة الزوجة القائمة'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('p03', 'p06'),
    motherLink('p00', 'p06'),
    fatherLink('p03', 'p07'),
    motherLink('p01', 'p07'),
    fatherLink('p04', 'p08'),
    motherLink('p00', 'p08'),
    fatherLink('p09', 'p11'),
    motherLink('p10', 'p11'),
    fatherLink('p12', 'p00'),
    motherLink('p13', 'p00'),
  ],
  unions: <UnionPeriod>[
    testUnion('u0', 'p03', 'p00'),
    testUnion('u1', 'p03', 'p01', state: UnionState.revocablyDivorced),
    testUnion('u3', 'p04', 'p00'),
    testUnion('u4', 'p04', 'p05'),
    testUnion('ux', 'p09', 'p10'),
    testUnion('up', 'p12', 'p13'),
  ],
);

/// L03 polygamy primary-occurrence family.
///
/// `zzh` has an irrevocably divorced wife `aaex` (whose couple unit key sorts
/// first technically) and a current wife `bbcur`. `cchild` is the biological
/// child of `zzh+aaex`; `schild` is recorded with only its confirmed father.
/// The primary occurrence of `zzh` must follow the current union, while every
/// child keeps its own real parent anchor without a guessed partner/period.
FamilyTree l03PrimaryWifeTree() => testTree(
  id: 'l03-primary-wife',
  people: <Person>[
    testPerson('zzh', sex: PersonSex.male, name: 'الأب'),
    testPerson('aaex', sex: PersonSex.female, name: 'المطلقة'),
    testPerson('bbcur', sex: PersonSex.female, name: 'الزوجة القائمة'),
    testPerson('cchild', sex: PersonSex.male, name: 'ابن المطلقة'),
    testPerson('schild', sex: PersonSex.female, name: 'ابنة بلا أم مسجلة'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('zzh', 'cchild'),
    motherLink('aaex', 'cchild'),
    fatherLink('zzh', 'schild'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-old', 'aaex', 'zzh', state: UnionState.irrevocablyDivorced),
    testUnion('u-current', 'zzh', 'bbcur'),
  ],
);

/// L03 family with a non-current/unknown union whose technical key sorts first
/// next to a current union; only the current union may become the home.
FamilyTree l03UnknownVsCurrentWifeTree() => testTree(
  id: 'l03-unknown-current-wife',
  people: <Person>[
    testPerson('zzh', sex: PersonSex.male, name: 'الأب'),
    testPerson('aaunk', sex: PersonSex.female, name: 'زوجة مجهولة الحالة'),
    testPerson('bbcur', sex: PersonSex.female, name: 'الزوجة القائمة'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-unknown', 'aaunk', 'zzh', state: UnionState.unknown),
    testUnion('u-current', 'zzh', 'bbcur'),
  ],
);

/// L03 non-biological links next to a confirmed biological lineage.
///
/// `kid` has confirmed biological mother `mother` and also adoptive father
/// `adopt`, foster mother `foster`, and an under-review biological father
/// `review`. `mother` and `adopt` have a real recorded current union, which may
/// create their couple unit only, while the non-lineage links must stay drawn
/// from each parent's own card and never move `kid`'s lineage row or create a
/// fake pair. `adopt` has his own biological parent `adoptParent`.
FamilyTree l03NonBiologicalLinksTree() => testTree(
  id: 'l03-non-biological-links',
  people: <Person>[
    testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
    testPerson('mother', sex: PersonSex.female, name: 'الأم'),
    testPerson('adopt', sex: PersonSex.male, name: 'الأب المتبني'),
    testPerson('adoptParent', sex: PersonSex.male, name: 'والد المتبني'),
    testPerson('foster', sex: PersonSex.female, name: 'الكافلة'),
    testPerson('review', sex: PersonSex.male, name: 'أب قيد المراجعة'),
    testPerson('kid', sex: PersonSex.male, name: 'الطفل'),
  ],
  parentLinks: <ParentLink>[
    motherLink('gm', 'mother'),
    motherLink('mother', 'kid'),
    fatherLink('adopt', 'kid', type: ParentLinkType.adoptive),
    motherLink('foster', 'kid', type: ParentLinkType.foster),
    fatherLink(
      'review',
      'kid',
      type: ParentLinkType.biological,
      status: ParentLinkStatus.underReview,
    ),
    fatherLink('adoptParent', 'adopt'),
  ],
  unions: <UnionPeriod>[testUnion('u-mother-adopt', 'mother', 'adopt')],
);

/// L03 child with no confirmed biological lineage and two non-lineage parents
/// with no recorded union between them: no fake couple unit may be created,
/// both parents stay above the child, and both links remain single-card.
FamilyTree l03NonBiologicalOnlyTree() => testTree(
  id: 'l03-non-biological-only',
  people: <Person>[
    testPerson('fosterFather', sex: PersonSex.male, name: 'كافل'),
    testPerson('adoptiveMother', sex: PersonSex.female, name: 'متبنية'),
    testPerson('child', sex: PersonSex.female, name: 'طفلة'),
  ],
  parentLinks: <ParentLink>[
    fatherLink(
      'fosterFather',
      'child',
      type: ParentLinkType.foster,
      status: ParentLinkStatus.confirmed,
    ),
    motherLink(
      'adoptiveMother',
      'child',
      type: ParentLinkType.adoptive,
      status: ParentLinkStatus.confirmed,
    ),
  ],
);

/// L03 sister-marriage age conflict isolated to its own component.
///
/// Sisters `s1` (1990, older) and `s2` (1995) are married to brothers `b1`
/// (1998, younger) and `b2` (1993, older): the sister age direction and the
/// brother age direction form a cycle between the two couple units. The
/// optional separate component (`u1` 1980 older, `u2` 1982) stays in the same
/// row and must keep its own age constraint and order unaffected.
FamilyTree l03SisterAgeConflictTree({bool includeOtherComponent = true}) =>
    testTree(
      id: includeOtherComponent
          ? 'l03-sister-age-conflict-with-other'
          : 'l03-sister-age-conflict',
      people: <Person>[
        testPerson('sf', sex: PersonSex.male, name: 'أبو الأختين'),
        testPerson('sm', sex: PersonSex.female, name: 'أم الأختين'),
        Person(
          id: PersonId('s1'),
          displayName: 'الأخت الكبرى',
          sex: PersonSex.female,
          birthDate: PartialDate.year(1990),
        ),
        Person(
          id: PersonId('s2'),
          displayName: 'الأخت الصغرى',
          sex: PersonSex.female,
          birthDate: PartialDate.year(1995),
        ),
        testPerson('bf', sex: PersonSex.male, name: 'أبو الأخوين'),
        testPerson('bm', sex: PersonSex.female, name: 'أم الأخوين'),
        Person(
          id: PersonId('b1'),
          displayName: 'الأخ الأصغر',
          sex: PersonSex.male,
          birthDate: PartialDate.year(1998),
        ),
        Person(
          id: PersonId('b2'),
          displayName: 'الأخ الأكبر',
          sex: PersonSex.male,
          birthDate: PartialDate.year(1993),
        ),
        if (includeOtherComponent) ...<Person>[
          testPerson('pf', sex: PersonSex.male, name: 'أبو الأسرة الأخرى'),
          testPerson('pm', sex: PersonSex.female, name: 'أم الأسرة الأخرى'),
          Person(
            id: PersonId('u1'),
            displayName: 'الابن الأكبر',
            sex: PersonSex.male,
            birthDate: PartialDate.year(1980),
          ),
          Person(
            id: PersonId('u2'),
            displayName: 'الابن الأصغر',
            sex: PersonSex.male,
            birthDate: PartialDate.year(1982),
          ),
        ],
      ],
      parentLinks: <ParentLink>[
        fatherLink('sf', 's1'),
        motherLink('sm', 's1'),
        fatherLink('sf', 's2'),
        motherLink('sm', 's2'),
        fatherLink('bf', 'b1'),
        motherLink('bm', 'b1'),
        fatherLink('bf', 'b2'),
        motherLink('bm', 'b2'),
        if (includeOtherComponent) ...<ParentLink>[
          fatherLink('pf', 'u1'),
          motherLink('pm', 'u1'),
          fatherLink('pf', 'u2'),
          motherLink('pm', 'u2'),
        ],
      ],
      unions: <UnionPeriod>[
        testUnion('u-sisters-parents', 'sf', 'sm'),
        testUnion('u-brothers-parents', 'bf', 'bm'),
        testUnion('u-b1-s1', 'b1', 's1'),
        testUnion('u-b2-s2', 'b2', 's2'),
        if (includeOtherComponent) testUnion('u-other-parents', 'pf', 'pm'),
      ],
    );

/// Ordinary separate dated-sibling component used to prove L03 conflict
/// isolation; it has no conflict and zero age-cycle breaks.
FamilyTree l03NormalSiblingAgeTree() => testTree(
  id: 'l03-normal-sibling-age',
  people: <Person>[
    testPerson('pf', sex: PersonSex.male, name: 'أبو الأسرة الأخرى'),
    testPerson('pm', sex: PersonSex.female, name: 'أم الأسرة الأخرى'),
    Person(
      id: PersonId('u1'),
      displayName: 'الابن الأكبر',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1980),
    ),
    Person(
      id: PersonId('u2'),
      displayName: 'الابن الأصغر',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1982),
    ),
  ],
  parentLinks: <ParentLink>[
    fatherLink('pf', 'u1'),
    motherLink('pm', 'u1'),
    fatherLink('pf', 'u2'),
    motherLink('pm', 'u2'),
  ],
  unions: <UnionPeriod>[testUnion('u-other-parents', 'pf', 'pm')],
);

/// L03 raw-reference fixture with six top-row parent couples `pa..pf` (ranks
/// 0, 0.2, 0.4, 0.6, 0.8, 1). Full siblings `cs01` (single, priority 0) and
/// `cs02` (married to `cy01` child of parent `pf`, unit priority 0.5) form a
/// sibling block whose block-average priority is 0.25. The foreign child
/// `cf01` of parent `pb` has priority 0.2. A post-hoc first-appearance
/// grouping would put the sibling block (first seen at priority 0) before
/// `cf01`, while the clean constraint-block order puts `cf01` (0.2) before the
/// block (0.25); the two raw measurements differ without splitting siblings.
FamilyTree l03RawReferenceTree() => testTree(
  id: 'l03-raw-reference',
  people: <Person>[
    testPerson('paa1', sex: PersonSex.male, name: 'أب أ'),
    testPerson('paa2', sex: PersonSex.female, name: 'أم أ'),
    testPerson('pbb1', sex: PersonSex.male, name: 'أب ب'),
    testPerson('pbb2', sex: PersonSex.female, name: 'أم ب'),
    testPerson('pcc1', sex: PersonSex.male, name: 'أب ج'),
    testPerson('pcc2', sex: PersonSex.female, name: 'أم ج'),
    testPerson('pdd1', sex: PersonSex.male, name: 'أب د'),
    testPerson('pdd2', sex: PersonSex.female, name: 'أم د'),
    testPerson('pee1', sex: PersonSex.male, name: 'أب هـ'),
    testPerson('pee2', sex: PersonSex.female, name: 'أم هـ'),
    testPerson('pff1', sex: PersonSex.male, name: 'أب و'),
    testPerson('pff2', sex: PersonSex.female, name: 'أم و'),
    testPerson('cs01', sex: PersonSex.male, name: 'ابن أ الأول'),
    testPerson('cs02', sex: PersonSex.female, name: 'ابنة أ الثانية'),
    testPerson('cy01', sex: PersonSex.male, name: 'زوج الابنة'),
    testPerson('cf01', sex: PersonSex.male, name: 'ابن ب'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('paa1', 'cs01'),
    motherLink('paa2', 'cs01'),
    fatherLink('paa1', 'cs02'),
    motherLink('paa2', 'cs02'),
    fatherLink('pff1', 'cy01'),
    motherLink('pff2', 'cy01'),
    fatherLink('pbb1', 'cf01'),
    motherLink('pbb2', 'cf01'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-a', 'paa1', 'paa2'),
    testUnion('u-b', 'pbb1', 'pbb2'),
    testUnion('u-c', 'pcc1', 'pcc2'),
    testUnion('u-d', 'pdd1', 'pdd2'),
    testUnion('u-e', 'pee1', 'pee2'),
    testUnion('u-f', 'pff1', 'pff2'),
    testUnion('u-cs02-cy01', 'cs02', 'cy01'),
  ],
);
