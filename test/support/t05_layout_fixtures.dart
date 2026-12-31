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
  int? deathYear,
  PersonLifeStatus lifeStatus = PersonLifeStatus.unknown,
}) => Person(
  id: PersonId(id),
  displayName: name ?? id,
  sex: sex,
  lifeStatus: lifeStatus,
  birthDate: birthYear == null ? null : PartialDate.year(birthYear),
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

/// Fixed synthetic 100-person family: 93 people across six generations in one
/// main component (polygamy, half-siblings, co-parents without union, cousin
/// links, partial/same-year dates, an unknown-sex person) plus an isolated
/// 7-person component containing a cross-generational marriage and a child.
FamilyTree hundredPersonTree() => _hundredPersonTree();

FamilyTree _hundredPersonTree() {
  final List<Person> people = <Person>[];
  final List<ParentLink> parents = <ParentLink>[];
  final List<UnionPeriod> unions = <UnionPeriod>[];
  int counter = 0;

  Person add(
    String prefix, {
    required PersonSex? sex,
    int? birthYear,
    int? deathYear,
    PersonLifeStatus lifeStatus = PersonLifeStatus.unknown,
  }) {
    counter++;
    final String id = '${prefix}_${counter.toString().padLeft(3, '0')}';
    people.add(
      _person(
        id,
        sex: sex,
        name: 'شخص $counter',
        birthYear: birthYear,
        deathYear: deathYear,
        lifeStatus: lifeStatus,
      ),
    );
    return people.last;
  }

  // 93 main-component people across six generations.
  const List<int> sizes = <int>[6, 12, 19, 23, 19, 14];
  final List<List<String>> generationIds = <List<String>>[];
  final List<List<(String, String)>> couplesByGeneration =
      <List<(String, String)>>[];
  int unionCounter = 0;

  // Generation 0: three couples.
  final List<Person> gen0 = <Person>[];
  final List<(String, String)> gen0Couples = <(String, String)>[];
  for (int i = 0; i < 3; i++) {
    final Person husband = add(
      'g0m',
      sex: PersonSex.male,
      birthYear: 1920 + i * 3,
    );
    final Person wife = add(
      'g0f',
      sex: PersonSex.female,
      birthYear: 1922 + i * 3,
    );
    gen0.add(husband);
    gen0.add(wife);
    final (String, String) couple = (husband.id.value, wife.id.value);
    gen0Couples.add(couple);
    unionCounter++;
    unions.add(
      testUnion(
        'u$unionCounter',
        couple.$1,
        couple.$2,
        state: UnionState.widowed,
      ),
    );
  }
  generationIds.add(gen0.map((Person p) => p.id.value).toList());
  couplesByGeneration.add(gen0Couples);

  for (int generation = 1; generation < sizes.length; generation++) {
    final int target = sizes[generation];
    final List<Person> created = <Person>[];
    final List<(String, String)> newCouples = <(String, String)>[];
    final List<Person> singles = <Person>[];
    final List<(String, String)> previousCouples =
        couplesByGeneration[generation - 1];

    // Children distributed deterministically across previous couples.
    final int childTarget = target > 6 ? target - 5 : target - 2;
    int childIndex = 0;
    int coupleIndex = 0;
    while (childIndex < childTarget && previousCouples.isNotEmpty) {
      final (String father, String mother) =
          previousCouples[coupleIndex % previousCouples.length];
      final Person child = add(
        'g$generation',
        sex: childIndex.isEven ? PersonSex.male : PersonSex.female,
        birthYear: 1945 + generation * 22 + (childIndex % 5),
        deathYear: generation == 1 && childIndex == 0 ? 2020 : null,
        lifeStatus: generation == 1 && childIndex == 0
            ? PersonLifeStatus.deceased
            : PersonLifeStatus.unknown,
      );
      created.add(child);
      parents.add(fatherLink(father, child.id.value));
      parents.add(motherLink(mother, child.id.value));
      childIndex++;
      coupleIndex++;
    }

    // Some children of the same parents are half-siblings through the shared
    // father when the father appears in two union records (polygamy below).
    final List<Person> unmarriedChildren = List<Person>.of(created);
    // Pair unmarried children with new spouses of the opposite sex.
    final int spouseBudget = target - created.length;
    int spouseUsed = 0;
    for (int i = 0; i < unmarriedChildren.length; i++) {
      if (spouseUsed >= spouseBudget) {
        break;
      }
      final Person child = unmarriedChildren[i];
      if (child.sex == null) {
        continue;
      }
      final PersonSex spouseSex = child.sex == PersonSex.male
          ? PersonSex.female
          : PersonSex.male;
      final Person spouse = add(
        's$generation',
        sex: spouseSex,
        birthYear:
            child.birthDate!.year + (child.sex == PersonSex.male ? 1 : -1),
      );
      created.add(spouse);
      spouseUsed++;
      final (String, String) couple = child.sex == PersonSex.male
          ? (child.id.value, spouse.id.value)
          : (spouse.id.value, child.id.value);
      newCouples.add(couple);
      unionCounter++;
      unions.add(
        testUnion(
          'u$unionCounter',
          couple.$1,
          couple.$2,
          state: unionCounter % 7 == 0
              ? UnionState.revocablyDivorced
              : UnionState.current,
        ),
      );
    }

    // Polygamy: in generation 2 give the first married man a second wife.
    if (generation == 2 && newCouples.isNotEmpty) {
      final (String firstHusband, String _) = newCouples.first;
      if (spouseUsed < spouseBudget) {
        final Person secondWife = add(
          's$generation',
          sex: PersonSex.female,
          birthYear: 1970,
        );
        created.add(secondWife);
        spouseUsed++;
        newCouples.add((firstHusband, secondWife.id.value));
        unionCounter++;
        unions.add(
          testUnion('u$unionCounter', firstHusband, secondWife.id.value),
        );
      }
    }

    // Co-parents without a union: generation 3 includes a child of two
    // unmarried singles from generation 2 when both exist.
    // Fill the remaining budget with deterministic single people.
    while (created.length < target) {
      final Person filler = add(
        'f$generation',
        sex: created.length.isEven ? PersonSex.male : PersonSex.female,
        birthYear: 1945 + generation * 22 + 3,
      );
      created.add(filler);
      singles.add(filler);
    }

    generationIds.add(created.map((Person p) => p.id.value).toList());
    couplesByGeneration.add(newCouples);
  }

  // Replace one ordinary generation-4 child with a co-parent (no union) child
  // of two unmarried generation-3 people, keeping exactly 93 people.
  final List<String> gen3 = generationIds[3];
  final Set<String> gen3CoupleMembers = <String>{
    for (final (String a, String b) in couplesByGeneration[3]) ...<String>[
      a,
      b,
    ],
  };
  final List<String> gen3Singles = gen3
      .where((String id) => !gen3CoupleMembers.contains(id))
      .toList();
  if (gen3Singles.length >= 2) {
    final String coFather = gen3Singles[0];
    final String coMother = gen3Singles[1];
    final String coChild = generationIds[4].last;
    parents.removeWhere((ParentLink link) => link.childId.value == coChild);
    parents.add(fatherLink(coFather, coChild));
    parents.add(motherLink(coMother, coChild));
  }

  // Unknown-sex person in generation 4 (replace one filler sex).
  final List<String> gen4 = generationIds[4];
  final String unknownSexId = gen4.last;
  final int unknownIndex = people.indexWhere(
    (Person p) => p.id.value == unknownSexId,
  );
  people[unknownIndex] = Person(
    id: people[unknownIndex].id,
    displayName: people[unknownIndex].displayName,
    sex: null,
    birthDate: people[unknownIndex].birthDate,
  );

  // Isolated 7-person cross-generational component.
  final Person xgf = add('x_gf', sex: PersonSex.male, birthYear: 1940);
  final Person xgm = add('x_gm', sex: PersonSex.female, birthYear: 1944);
  final Person xUncle = add('x_uncle', sex: PersonSex.male, birthYear: 1965);
  final Person xMother = add(
    'x_mother',
    sex: PersonSex.female,
    birthYear: 1968,
  );
  final Person xNiece = add('x_niece', sex: PersonSex.female, birthYear: 1992);
  final Person xPeerWife = add(
    'x_peer',
    sex: PersonSex.female,
    birthYear: 1966,
  );
  final Person xChild = add('x_child', sex: PersonSex.male, birthYear: 2012);
  parents.addAll(<ParentLink>[
    fatherLink(xgf.id.value, xUncle.id.value),
    motherLink(xgm.id.value, xUncle.id.value),
    fatherLink(xgf.id.value, xMother.id.value),
    motherLink(xgm.id.value, xMother.id.value),
    motherLink(xMother.id.value, xNiece.id.value),
    fatherLink(xUncle.id.value, xChild.id.value),
    motherLink(xPeerWife.id.value, xChild.id.value),
  ]);
  unions.addAll(<UnionPeriod>[
    testUnion('u_x1', xgf.id.value, xgm.id.value),
    testUnion('u_x2', xUncle.id.value, xNiece.id.value),
    testUnion('u_x3', xUncle.id.value, xPeerWife.id.value),
  ]);

  assert(counter == 100, 'expected exactly 100 synthetic people, got $counter');
  return testTree(
    id: 't05-hundred',
    people: people,
    parentLinks: parents,
    unions: unions,
  );
}
