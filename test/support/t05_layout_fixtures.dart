import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import 'kinship_builders.dart';

Person _person(
  String id, {
  PersonSex? sex,
  String? name,
  int? birthYear,
  PartialDate? birthDate,
  int? deathYear,
  PersonLifeStatus lifeStatus = PersonLifeStatus.unknown,
}) => Person(
  id: PersonId(id),
  displayName: name ?? id,
  sex: sex,
  lifeStatus: lifeStatus,
  birthDate:
      birthDate ?? (birthYear == null ? null : PartialDate.year(birthYear)),
  deathDate: deathYear == null ? null : PartialDate.year(deathYear),
);

/// Core phone-open acceptance family: center, spouse, center's two parents
/// (one deceased with visible years), two children, and a long Arabic name.
/// Synthetic only; no real family data.
FamilyTree ownerCoreScenarioTree() => testTree(
  id: 't05-owner-core',
  ownerId: PersonId('me'),
  people: <Person>[
    _person(
      'me',
      sex: PersonSex.male,
      name: 'أحمد محمد عبد الرحمن الطويل',
      birthYear: 1985,
    ),
    _person(
      'wife',
      sex: PersonSex.female,
      name: 'فاطمة عبد الله السالم',
      birthYear: 1987,
    ),
    _person(
      'father',
      sex: PersonSex.male,
      name: 'محمد عبد الرحمن',
      birthYear: 1955,
      deathYear: 2021,
      lifeStatus: PersonLifeStatus.deceased,
    ),
    _person(
      'mother',
      sex: PersonSex.female,
      name: 'نورة سليمان',
      birthYear: 1958,
    ),
    _person(
      'son',
      sex: PersonSex.male,
      name: 'عبد الرحمن أحمد',
      birthYear: 2012,
    ),
    _person(
      'daughter',
      sex: PersonSex.female,
      name: 'سارة أحمد',
      birthYear: 2015,
    ),
  ],
  parentLinks: <ParentLink>[
    fatherLink('father', 'me'),
    motherLink('mother', 'me'),
    fatherLink('me', 'son'),
    motherLink('wife', 'son'),
    fatherLink('me', 'daughter'),
    motherLink('wife', 'daughter'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-parents', 'father', 'mother'),
    testUnion('u-couple', 'me', 'wife'),
  ],
);

/// Synthetic in-law family matching the owner's R13 scenario: wife's parents
/// sit on the same generation row as the husband's parents, while only the
/// husband's side has grandparents above.
FamilyTree ownerInLawScenarioTree() => testTree(
  id: 't05-owner-inlaw',
  ownerId: PersonId('me'),
  people: <Person>[
    _person('me', sex: PersonSex.male, name: 'أحمد', birthYear: 1985),
    _person('wife', sex: PersonSex.female, name: 'فاطمة', birthYear: 1987),
    _person('father', sex: PersonSex.male, name: 'محمد', birthYear: 1955),
    _person('mother', sex: PersonSex.female, name: 'نورة', birthYear: 1958),
    _person('gf', sex: PersonSex.male, name: 'عبد الرحمن', birthYear: 1930),
    _person('gm', sex: PersonSex.female, name: 'مريم', birthYear: 1933),
    _person(
      'wifeFather',
      sex: PersonSex.male,
      name: 'عبد الله',
      birthYear: 1956,
    ),
    _person(
      'wifeMother',
      sex: PersonSex.female,
      name: 'سالمة',
      birthYear: 1960,
    ),
    _person('son', sex: PersonSex.male, name: 'عبد الرحمن', birthYear: 2012),
    _person('daughter', sex: PersonSex.female, name: 'سارة', birthYear: 2015),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'father'),
    motherLink('gm', 'father'),
    fatherLink('father', 'me'),
    motherLink('mother', 'me'),
    fatherLink('wifeFather', 'wife'),
    motherLink('wifeMother', 'wife'),
    fatherLink('me', 'son'),
    motherLink('wife', 'son'),
    fatherLink('me', 'daughter'),
    motherLink('wife', 'daughter'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-gp', 'gf', 'gm'),
    testUnion('u-parents', 'father', 'mother'),
    testUnion('u-wife-parents', 'wifeFather', 'wifeMother'),
    testUnion('u-couple', 'me', 'wife'),
  ],
);

/// Paternal relatives must lead (right in RTL) the maternal side.
FamilyTree paternalMaternalTree() => testTree(
  id: 't05-paternal-maternal',
  people: <Person>[
    testPerson('pgf', sex: PersonSex.male, name: 'جد أب'),
    testPerson('pgm', sex: PersonSex.female, name: 'جدة أب'),
    testPerson('mgf', sex: PersonSex.male, name: 'جد أم'),
    testPerson('mgm', sex: PersonSex.female, name: 'جدة أم'),
    testPerson('father', sex: PersonSex.male, name: 'أب'),
    testPerson('mother', sex: PersonSex.female, name: 'أم'),
    testPerson('paternalUncle', sex: PersonSex.male, name: 'عم'),
    testPerson('maternalAunt', sex: PersonSex.female, name: 'خالة'),
    testPerson('kid', sex: PersonSex.male, name: 'ابن'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('pgf', 'father'),
    motherLink('pgm', 'father'),
    fatherLink('pgf', 'paternalUncle'),
    motherLink('pgm', 'paternalUncle'),
    fatherLink('mgf', 'mother'),
    motherLink('mgm', 'mother'),
    fatherLink('mgf', 'maternalAunt'),
    motherLink('mgm', 'maternalAunt'),
    fatherLink('father', 'kid'),
    motherLink('mother', 'kid'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-pgp', 'pgf', 'pgm'),
    testUnion('u-mgp', 'mgf', 'mgm'),
    testUnion('u-parents', 'father', 'mother'),
  ],
);

/// Definite birth years give a strict sibling age order; one sibling has no
/// date and two share the same year with unknown month (incomparable).
FamilyTree siblingAgeTree() => testTree(
  id: 't05-sibling-age',
  people: <Person>[
    testPerson('father', sex: PersonSex.male, name: 'أب'),
    testPerson('mother', sex: PersonSex.female, name: 'أم'),
    _person('older', sex: PersonSex.male, name: 'الأكبر', birthYear: 1990),
    _person('middle', sex: PersonSex.female, name: 'الوسطى', birthYear: 1995),
    _person('younger', sex: PersonSex.male, name: 'الأصغر', birthYear: 2000),
    _person(
      'sameYearA',
      sex: PersonSex.female,
      name: 'سنة واحدة أ',
      birthYear: 2003,
    ),
    _person(
      'sameYearB',
      sex: PersonSex.male,
      name: 'سنة واحدة ب',
      birthYear: 2003,
    ),
    testPerson('unknownDate', sex: PersonSex.female, name: 'بلا تاريخ'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('father', 'older'),
    motherLink('mother', 'older'),
    fatherLink('father', 'middle'),
    motherLink('mother', 'middle'),
    fatherLink('father', 'younger'),
    motherLink('mother', 'younger'),
    fatherLink('father', 'sameYearA'),
    motherLink('mother', 'sameYearA'),
    fatherLink('father', 'sameYearB'),
    motherLink('mother', 'sameYearB'),
    fatherLink('father', 'unknownDate'),
    motherLink('mother', 'unknownDate'),
  ],
  unions: <UnionPeriod>[testUnion('u-parents', 'father', 'mother')],
);

/// Cross-generational marriage with children on both sides: every occurrence
/// of the uncle/father must stay strictly above both of his children.
FamilyTree crossGenWithChildrenTree() => testTree(
  id: 't05-cross-gen-children',
  people: <Person>[
    testPerson('gf', sex: PersonSex.male, name: 'الجد'),
    testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
    testPerson('uncle', sex: PersonSex.male, name: 'العم'),
    testPerson('mother', sex: PersonSex.female, name: 'الأم'),
    testPerson('niece', sex: PersonSex.female, name: 'ابنة الأخ'),
    testPerson('peerWife', sex: PersonSex.female, name: 'زوجة الجيل'),
    testPerson('peerChild', sex: PersonSex.male, name: 'ابن العم'),
    testPerson('crossChild', sex: PersonSex.female, name: 'بنت'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'uncle'),
    motherLink('gm', 'uncle'),
    fatherLink('gf', 'mother'),
    motherLink('gm', 'mother'),
    motherLink('mother', 'niece'),
    fatherLink('uncle', 'peerChild'),
    motherLink('peerWife', 'peerChild'),
    fatherLink('uncle', 'crossChild'),
    motherLink('niece', 'crossChild'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-gp', 'gf', 'gm'),
    testUnion('u-cross', 'uncle', 'niece'),
    testUnion('u-peer', 'uncle', 'peerWife'),
  ],
);

/// The legacy cross-generational fixture without extra children (kept for
/// generation-row expectations compatibility).
FamilyTree legacyCrossGenTree() => testTree(
  id: 't05-legacy-cross-gen',
  people: <Person>[
    testPerson('gf', sex: PersonSex.male, name: 'الجد'),
    testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
    testPerson('uncle', sex: PersonSex.male, name: 'العم'),
    testPerson('mother', sex: PersonSex.female, name: 'الأم'),
    testPerson('niece', sex: PersonSex.female, name: 'ابنة الأخ'),
    testPerson('peerWife', sex: PersonSex.female, name: 'زوجة الجيل'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'uncle'),
    motherLink('gm', 'uncle'),
    fatherLink('gf', 'mother'),
    motherLink('gm', 'mother'),
    motherLink('mother', 'niece'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-gp', 'gf', 'gm'),
    testUnion('u-cross', 'uncle', 'niece'),
    testUnion('u-peer', 'uncle', 'peerWife'),
  ],
);

/// Isolated component containing a cross-generational marriage and a child,
/// next to a separate ordinary family component.
FamilyTree isolatedCrossGenTree() => testTree(
  id: 't05-isolated-cross-gen',
  people: <Person>[
    testPerson('gf', sex: PersonSex.male, name: 'جد'),
    testPerson('gm', sex: PersonSex.female, name: 'جدة'),
    testPerson('uncle', sex: PersonSex.male, name: 'عم'),
    testPerson('mother', sex: PersonSex.female, name: 'أم'),
    testPerson('niece', sex: PersonSex.female, name: 'بنت'),
    testPerson('peerWife', sex: PersonSex.female, name: 'زوجة'),
    testPerson('child', sex: PersonSex.male, name: 'ابن'),
    testPerson('otherFather', sex: PersonSex.male, name: 'أب آخر'),
    testPerson('otherMother', sex: PersonSex.female, name: 'أم أخرى'),
    testPerson('otherChild', sex: PersonSex.male, name: 'ابن آخر'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'uncle'),
    motherLink('gm', 'uncle'),
    fatherLink('gf', 'mother'),
    motherLink('gm', 'mother'),
    motherLink('mother', 'niece'),
    fatherLink('uncle', 'child'),
    motherLink('peerWife', 'child'),
    fatherLink('otherFather', 'otherChild'),
    motherLink('otherMother', 'otherChild'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-gp', 'gf', 'gm'),
    testUnion('u-cross', 'uncle', 'niece'),
    testUnion('u-peer', 'uncle', 'peerWife'),
    testUnion('u-other', 'otherFather', 'otherMother'),
  ],
);

/// Polygamy fixture from the F5 tests, exposed for layout quality checks.
FamilyTree polygamyTree() => testTree(
  id: 't05-polygamy',
  people: <Person>[
    testPerson('h', sex: PersonSex.male),
    testPerson('w1', sex: PersonSex.female),
    testPerson('w2', sex: PersonSex.female),
    testPerson('h2', sex: PersonSex.male),
    testPerson('hf', sex: PersonSex.male),
    testPerson('hm', sex: PersonSex.female),
    testPerson('w1f', sex: PersonSex.male),
    testPerson('w1m', sex: PersonSex.female),
    testPerson('w2f', sex: PersonSex.male),
    testPerson('w2m', sex: PersonSex.female),
    testPerson('hgf', sex: PersonSex.male),
    testPerson('hgm', sex: PersonSex.female),
    testPerson('c1', sex: PersonSex.male),
    testPerson('c2', sex: PersonSex.female),
    testPerson('c3', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('hgf', 'hf'),
    motherLink('hgm', 'hf'),
    fatherLink('hf', 'h'),
    motherLink('hm', 'h'),
    fatherLink('w1f', 'w1'),
    motherLink('w1m', 'w1'),
    fatherLink('w2f', 'w2'),
    motherLink('w2m', 'w2'),
    fatherLink('h', 'c1'),
    motherLink('w1', 'c1'),
    fatherLink('h', 'c2'),
    motherLink('w2', 'c2'),
    fatherLink('h2', 'c3'),
    motherLink('w1', 'c3'),
  ],
  unions: <UnionPeriod>[
    testUnion('u1', 'h', 'w1', state: UnionState.revocablyDivorced),
    testUnion('u2', 'h', 'w2'),
    testUnion('u3', 'h2', 'w1'),
    testUnion('u4', 'hgf', 'hgm'),
    testUnion('u5', 'hf', 'hm'),
    testUnion('u6', 'w1f', 'w1m'),
    testUnion('u7', 'w2f', 'w2m'),
  ],
);

/// Synthetic phone-open owner scenario with both spouse sides, one side's
/// grandparents, a repeated grandfather (second wife), a deceased parent, a
/// long Arabic name and two children. Synthetic only.
FamilyTree ownerPhoneScenarioTree() => testTree(
  id: 't05-owner-phone',
  ownerId: PersonId('me'),
  people: <Person>[
    _person(
      'me',
      sex: PersonSex.male,
      name: 'أحمد محمد عبد الرحمن الطويل',
      birthYear: 1985,
    ),
    _person(
      'wife',
      sex: PersonSex.female,
      name: 'فاطمة عبد الله السالم',
      birthYear: 1987,
    ),
    _person(
      'father',
      sex: PersonSex.male,
      name: 'محمد عبد الرحمن',
      birthYear: 1955,
      deathYear: 2021,
      lifeStatus: PersonLifeStatus.deceased,
    ),
    _person(
      'mother',
      sex: PersonSex.female,
      name: 'نورة سليمان',
      birthYear: 1958,
    ),
    _person(
      'gf',
      sex: PersonSex.male,
      name: 'عبد الرحمن عبد الله',
      birthYear: 1930,
    ),
    _person('gm', sex: PersonSex.female, name: 'مريم سعيد', birthYear: 1933),
    _person('gm2', sex: PersonSex.female, name: 'هند إبراهيم', birthYear: 1935),
    _person(
      'wifeFather',
      sex: PersonSex.male,
      name: 'عبد الله سالم',
      birthYear: 1956,
    ),
    _person(
      'wifeMother',
      sex: PersonSex.female,
      name: 'سالمة علي',
      birthYear: 1960,
    ),
    _person(
      'son',
      sex: PersonSex.male,
      name: 'عبد الرحمن أحمد',
      birthYear: 2012,
    ),
    _person(
      'daughter',
      sex: PersonSex.female,
      name: 'سارة أحمد',
      birthYear: 2015,
    ),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'father'),
    motherLink('gm', 'father'),
    fatherLink('father', 'me'),
    motherLink('mother', 'me'),
    fatherLink('wifeFather', 'wife'),
    motherLink('wifeMother', 'wife'),
    fatherLink('me', 'son'),
    motherLink('wife', 'son'),
    fatherLink('me', 'daughter'),
    motherLink('wife', 'daughter'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-gp', 'gf', 'gm'),
    testUnion('u-gp2', 'gf', 'gm2'),
    testUnion('u-parents', 'father', 'mother'),
    testUnion('u-wife-parents', 'wifeFather', 'wifeMother'),
    testUnion('u-couple', 'me', 'wife'),
  ],
);

/// Synthetic cousin marriage: the husbands' parents are a couple while the
/// cousins' other side is a single recorded parent (first cousins through the
/// shared grandparents in the top row).
FamilyTree cousinMarriageTree() => testTree(
  id: 't05-cousin-marriage',
  people: <Person>[
    _person('gf', sex: PersonSex.male, name: 'الجد', birthYear: 1940),
    _person('gm', sex: PersonSex.female, name: 'الجدة', birthYear: 1944),
    _person('uncle', sex: PersonSex.male, name: 'العم', birthYear: 1970),
    _person('aunt', sex: PersonSex.female, name: 'زوجة العم', birthYear: 1972),
    _person('mother', sex: PersonSex.female, name: 'الأم', birthYear: 1973),
    _person('cousinM', sex: PersonSex.male, name: 'ابن العم', birthYear: 1995),
    _person(
      'cousinF',
      sex: PersonSex.female,
      name: 'بنت العم',
      birthYear: 1997,
    ),
    _person('child', sex: PersonSex.male, name: 'الابن', birthYear: 2020),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'uncle'),
    motherLink('gm', 'uncle'),
    fatherLink('gf', 'mother'),
    motherLink('gm', 'mother'),
    fatherLink('uncle', 'cousinM'),
    motherLink('aunt', 'cousinM'),
    motherLink('mother', 'cousinF'),
    fatherLink('cousinM', 'child'),
    motherLink('cousinF', 'child'),
  ],
  unions: <UnionPeriod>[
    testUnion('u-gp', 'gf', 'gm'),
    testUnion('u-uncle', 'uncle', 'aunt'),
    testUnion('u-cousins', 'cousinM', 'cousinF'),
  ],
);

/// Fixed synthetic 100-person family matching decision 0042 section 5:
/// 93 people over six generations in a clean main component (polygamy,
/// half-siblings through the shared father, a first-cousin marriage with one
/// single-parent side, co-parents without a union, partial/same-year dates in
/// both Gregorian and Hijri calendars) plus the isolated 7-person
/// cross-generational component with its child.
FamilyTree hundredPersonTree() => _hundredPersonTree();

FamilyTree _hundredPersonTree() {
  final List<Person> people = <Person>[];
  final List<ParentLink> links = <ParentLink>[];
  final List<UnionPeriod> unions = <UnionPeriod>[];
  int counter = 0;

  Person add(
    String prefix, {
    required PersonSex sex,
    PartialDate? birthDate,
    bool deceased = false,
  }) {
    counter++;
    final String id = '${prefix}_${counter.toString().padLeft(3, '0')}';
    people.add(
      Person(
        id: PersonId(id),
        displayName: 'شخص $counter',
        sex: sex,
        lifeStatus: deceased
            ? PersonLifeStatus.deceased
            : PersonLifeStatus.unknown,
        birthDate: birthDate,
        deathDate: deceased ? PartialDate.year(2020) : null,
      ),
    );
    return people.last;
  }

  String idOf(Person person) => person.id.value;

  void fatherOf(Person father, Person child) {
    links.add(fatherLink(idOf(father), idOf(child)));
  }

  void motherOf(Person mother, Person child) {
    links.add(motherLink(idOf(mother), idOf(child)));
  }

  void childOf(Person father, Person mother, Person child) {
    fatherOf(father, child);
    motherOf(mother, child);
  }

  void unionOf(
    String id,
    Person first,
    Person second, {
    UnionState state = UnionState.current,
  }) {
    unions.add(testUnion(id, idOf(first), idOf(second), state: state));
  }

  // Row 0: two unrelated ancestor couples (4 people).
  final Person g0aM = add(
    'g0aM',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1935),
  );
  final Person g0aF = add(
    'g0aF',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1938),
  );
  final Person g0bM = add(
    'g0bM',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1377, calendar: CalendarSystem.hijri),
  );
  final Person g0bF = add(
    'g0bF',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1380, calendar: CalendarSystem.hijri),
  );
  unionOf('u_g0a', g0aM, g0aF);
  unionOf('u_g0b', g0bM, g0bF);

  // Row 1: two children of A (siblings), one child of B, polygamy for a1M,
  // and the husband of b1F. Six people.
  final Person a1M = add(
    'a1M',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1960),
  );
  final Person a2F = add(
    'a2F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1963),
  );
  final Person b1F = add(
    'b1F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1385, calendar: CalendarSystem.hijri),
  );
  childOf(g0aM, g0aF, a1M);
  childOf(g0aM, g0aF, a2F);
  childOf(g0bM, g0bF, b1F);
  final Person w1 = add(
    'w1',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1962),
  );
  final Person w2 = add(
    'w2',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1965),
  );
  final Person bH = add(
    'bH',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1958),
  );
  unionOf('u_a1_w1', a1M, w1);
  unionOf('u_a1_w2', a1M, w2, state: UnionState.revocablyDivorced);
  unionOf('u_b1_bH', b1F, bH);

  // Row 2: half-siblings c1M (with w1) and c2F (with w2), the cousin y1F
  // (single recorded mother a2F, no father), and the child d1M of b1F+bH with
  // his spouse f1F. Five people.
  final Person c1M = add(
    'c1M',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1980),
  );
  childOf(a1M, w1, c1M);
  final Person c2F = add(
    'c2F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1402, calendar: CalendarSystem.hijri),
  );
  childOf(a1M, w2, c2F);
  final Person y1F = add(
    'y1F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1985),
  );
  motherOf(a2F, y1F);
  final Person d1M = add(
    'd1M',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1405, calendar: CalendarSystem.hijri),
  );
  childOf(b1F, bH, d1M);
  final Person f1F = add(
    'f1F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1986),
  );
  unionOf('u_cousins', c1M, y1F);
  unionOf('u_d1_f1', d1M, f1F);

  // Row 3: two children of the cousin couple (e1 older, e2 younger, both
  // Gregorian), two children of d1M+f1F (g1/g2 same Hijri year), plus spouses
  // h1F and i1F. Six people.
  final Person e1M = add(
    'e1M',
    sex: PersonSex.male,
    birthDate: PartialDate.year(2005),
  );
  final Person e2F = add(
    'e2F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(2006),
  );
  childOf(c1M, y1F, e1M);
  childOf(c1M, y1F, e2F);
  final Person g1M = add(
    'g1M',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1426, calendar: CalendarSystem.hijri),
  );
  final Person g2F = add(
    'g2F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1426, calendar: CalendarSystem.hijri),
  );
  childOf(d1M, f1F, g1M);
  childOf(d1M, f1F, g2F);
  final Person h1F = add(
    'h1F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(2004),
  );
  final Person i1F = add(
    'i1F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1425, calendar: CalendarSystem.hijri),
  );
  unionOf('u_e1_h1', e1M, h1F);
  unionOf('u_g1_i1', g1M, i1F);

  // Row 4: j1M (son of e1M+h1F), k1M (son of g1M+i1F), the co-parent u1F
  // (no union with j1M) and the wife m1F. Four people.
  final Person j1M = add(
    'j1M',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1448, calendar: CalendarSystem.hijri),
  );
  childOf(e1M, h1F, j1M);
  final Person k1M = add(
    'k1M',
    sex: PersonSex.male,
    birthDate: PartialDate.year(2028),
  );
  childOf(g1M, i1F, k1M);
  final Person u1F = add(
    'u1F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1448, calendar: CalendarSystem.hijri),
  );
  final Person m1F = add(
    'm1F',
    sex: PersonSex.female,
    birthDate: PartialDate.year(2029),
  );
  unionOf('u_k1_m1', k1M, m1F);

  // Row 5: 68 single leaf children. Eight are children of the co-parent pair
  // j1M+u1F with two explicit parent links and no union; 60 are children of
  // k1M+m1F. Dates mix Gregorian and Hijri years, same-year ties and unknown
  // dates. 68 people.
  final List<Person> coParentChildren = <Person>[];
  for (int i = 0; i < 8; i++) {
    final Person child = add(
      'l${i + 1}M',
      sex: i.isEven ? PersonSex.male : PersonSex.female,
      birthDate: i % 3 == 0
          ? null
          : PartialDate.year(1450 + (i ~/ 2), calendar: CalendarSystem.hijri),
    );
    fatherOf(j1M, child);
    motherOf(u1F, child);
    coParentChildren.add(child);
  }
  final List<Person> marriedChildren = <Person>[];
  for (int i = 0; i < 60; i++) {
    final Person child = add(
      'm${i + 1}M',
      sex: i.isEven ? PersonSex.female : PersonSex.male,
      birthDate: i % 5 == 0
          ? null
          : (i.isEven
                ? PartialDate.year(2030 + (i ~/ 4))
                : PartialDate.year(
                    1450 + (i ~/ 4),
                    calendar: CalendarSystem.hijri,
                  )),
    );
    childOf(k1M, m1F, child);
    marriedChildren.add(child);
  }
  assert(coParentChildren.length == 8);
  assert(marriedChildren.length == 60);
  assert(counter == 93, 'expected 93 main-component people, got $counter');

  // Isolated 7-person cross-generational component with a child.
  final Person xgf = add(
    'x_gf',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1940),
  );
  final Person xgm = add(
    'x_gm',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1944),
  );
  final Person xUncle = add(
    'x_uncle',
    sex: PersonSex.male,
    birthDate: PartialDate.year(1965),
  );
  final Person xMother = add(
    'x_mother',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1968),
  );
  final Person xNiece = add(
    'x_niece',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1992),
  );
  final Person xPeerWife = add(
    'x_peer',
    sex: PersonSex.female,
    birthDate: PartialDate.year(1966),
  );
  final Person xChild = add(
    'x_child',
    sex: PersonSex.male,
    birthDate: PartialDate.year(2012),
  );
  childOf(xgf, xgm, xUncle);
  childOf(xgf, xgm, xMother);
  motherOf(xMother, xNiece);
  childOf(xUncle, xPeerWife, xChild);
  unionOf('u_x1', xgf, xgm);
  unionOf('u_x2', xUncle, xNiece);
  unionOf('u_x3', xUncle, xPeerWife);

  assert(counter == 100, 'expected exactly 100 synthetic people, got $counter');
  return testTree(
    id: 't05-hundred',
    people: people,
    parentLinks: links,
    unions: unions,
  );
}
