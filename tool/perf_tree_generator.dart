import 'dart:math' as math;

import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

/// Deterministic synthetic tree used by the N33 performance checks (P01/P02).
///
/// The generator always produces exactly [personCount] people with fixed seed
/// [seed], including wide generations, explicit unions, cousin marriages and
/// synthetic photo references. It uses only synthetic names and identifiers.
class PerfTreeFixture {
  const PerfTreeFixture._({
    required this.tree,
    required this.seed,
    required this.personCount,
    required this.generationSizes,
    required this.unionCount,
    required this.cousinUnionCount,
    required this.photoCount,
  });

  final FamilyTree tree;
  final int seed;
  final int personCount;
  final List<int> generationSizes;
  final int unionCount;
  final int cousinUnionCount;
  final int photoCount;

  static const int defaultSeed = 20261228;
  static const int defaultPersonCount = 10000;

  /// Generation sizes summing to [defaultPersonCount].
  static const List<int> defaultGenerationSizes = <int>[
    300,
    700,
    1300,
    2000,
    2200,
    1800,
    1100,
    500,
    100,
  ];

  factory PerfTreeFixture.generate({
    int seed = defaultSeed,
    int personCount = defaultPersonCount,
    List<int>? generationSizes,
    String treeId = 'perf-10k',
    String treeName = 'شجرة الأداء الاصطناعية',
  }) {
    final List<int> sizes = generationSizes ?? _sizesFor(personCount);
    final int total = sizes.fold<int>(0, (int sum, int size) => sum + size);
    if (total != personCount) {
      throw ArgumentError.value(
        personCount,
        'personCount',
        'generation sizes sum to $total',
      );
    }
    final math.Random random = math.Random(seed);
    final List<_GeneratedPerson> people = <_GeneratedPerson>[];
    final List<ParentLink> links = <ParentLink>[];
    final List<UnionPeriod> unions = <UnionPeriod>[];
    final List<_Couple> allCouples = <_Couple>[];
    int personCounter = 0;
    int unionCounter = 0;
    int cousinUnions = 0;
    int photos = 0;

    final List<String> maleNames = <String>[
      'أحمد',
      'محمد',
      'علي',
      'حسن',
      'خالد',
      'عمر',
      'سالم',
      'فهد',
      'يوسف',
      'إبراهيم',
      'محمود',
      'عبدالله',
      'سعيد',
      'طارق',
      'ناصر',
      'بدر',
      'راشد',
      'وليد',
      'كريم',
      'نبيل',
    ];
    final List<String> femaleNames = <String>[
      'فاطمة',
      'مريم',
      'عائشة',
      'هدى',
      'نور',
      'سارة',
      'لولوة',
      'جوهرة',
      'زينب',
      'ليلى',
      'أمل',
      'ريم',
      'سلمى',
      'دانة',
      'شهد',
      'رنا',
      'منى',
      'عبير',
      'وفاء',
      'سمية',
    ];
    final List<String> familyNames = <String>[
      'القحطاني',
      'العتيبي',
      'الشمري',
      'الدوسري',
      'الغامدي',
      'الزهراني',
      'الحربي',
      'المطيري',
      'السبيعي',
      'العنزي',
      'الرشيدي',
      'البلوي',
    ];

    String nextId() {
      personCounter++;
      return 'p${personCounter.toString().padLeft(6, '0')}';
    }

    _GeneratedPerson addPerson(int generation, int indexInGeneration) {
      final PersonId id = PersonId(nextId());
      final bool female = indexInGeneration.isOdd;
      final String given = female
          ? femaleNames[random.nextInt(femaleNames.length)]
          : maleNames[random.nextInt(maleNames.length)];
      final String family = familyNames[random.nextInt(familyNames.length)];
      final String displayName =
          '$given $family ${personCounter.toString().padLeft(5, '0')}';
      final bool hasPhoto = random.nextInt(5) < 2;
      if (hasPhoto) {
        photos++;
      }
      final _GeneratedPerson person = _GeneratedPerson(
        id: id,
        generation: generation,
        sex: female ? PersonSex.female : PersonSex.male,
        person: Person(
          id: id,
          displayName: displayName,
          sex: female ? PersonSex.female : PersonSex.male,
          lifeStatus: generation <= 2
              ? PersonLifeStatus.deceased
              : PersonLifeStatus.alive,
          photoRef: hasPhoto ? 'synthetic-photo-${id.value}' : null,
        ),
      );
      people.add(person);
      return person;
    }

    final List<List<_GeneratedPerson>> generations = <List<_GeneratedPerson>>[];
    for (int g = 0; g < sizes.length; g++) {
      generations.add(<_GeneratedPerson>[
        for (int i = 0; i < sizes[g]; i++) addPerson(g, i),
      ]);
    }

    _Couple marry(
      _GeneratedPerson first,
      _GeneratedPerson second, {
      required bool cousin,
    }) {
      // Always keep a deterministic male/female order in the union id.
      final _GeneratedPerson a = first.sex == PersonSex.male ? first : second;
      final _GeneratedPerson b = first.sex == PersonSex.male ? second : first;
      unionCounter++;
      final UnionPeriod union = UnionPeriod(
        id: UnionId('u${unionCounter.toString().padLeft(6, '0')}'),
        personAId: a.id,
        personBId: b.id,
        state: UnionState.current,
      );
      unions.add(union);
      final _Couple couple = _Couple(
        id: union.id.value,
        a: a,
        b: b,
        cousin: cousin,
      );
      allCouples.add(couple);
      if (cousin) {
        cousinUnions++;
      }
      a.spouse = b.id;
      b.spouse = a.id;
      return couple;
    }

    // Generation 0: founding couples.
    final List<_Couple> couples = <_Couple>[];
    final List<_Couple> currentCouples = <_Couple>[];
    final List<_GeneratedPerson> gen0 = generations[0];
    for (int i = 0; i + 1 < gen0.length; i += 2) {
      currentCouples.add(marry(gen0[i], gen0[i + 1], cousin: false));
    }

    for (int g = 1; g < generations.length; g++) {
      final List<_GeneratedPerson> children = generations[g];
      // Attach every child to one couple of the previous generation.
      final Map<int, List<_GeneratedPerson>> childrenByParentCouple =
          <int, List<_GeneratedPerson>>{};
      for (int i = 0; i < children.length; i++) {
        final _Couple parents =
            currentCouples[random.nextInt(currentCouples.length)];
        final _GeneratedPerson child = children[i];
        child.parents = parents;
        parents.children.add(child);
        childrenByParentCouple
            .putIfAbsent(
              currentCouples.indexOf(parents),
              () => <_GeneratedPerson>[],
            )
            .add(child);
        links.add(
          ParentLink(
            parentId: parents.a.id,
            childId: child.id,
            role: ParentRole.father,
            type: ParentLinkType.biological,
            status: ParentLinkStatus.confirmed,
          ),
        );
        links.add(
          ParentLink(
            parentId: parents.b.id,
            childId: child.id,
            role: ParentRole.mother,
            type: ParentLinkType.biological,
            status: ParentLinkStatus.confirmed,
          ),
        );
      }

      // Pair the new generation. Prefer cousin marriages between children of
      // parents who are themselves siblings (share a parent couple).
      final List<_GeneratedPerson> unpaired = List<_GeneratedPerson>.of(
        children,
      );
      // Shuffle deterministically so both sexes are mixed.
      for (int i = unpaired.length - 1; i > 0; i--) {
        final int j = random.nextInt(i + 1);
        final _GeneratedPerson temp = unpaired[i];
        unpaired[i] = unpaired[j];
        unpaired[j] = temp;
      }
      final List<_Couple> nextCouples = <_Couple>[];
      final Map<String, List<_Couple>> siblingCoupleGroups =
          <String, List<_Couple>>{};
      final Map<_Couple, List<_GeneratedPerson>> unmarriedByCouple =
          <_Couple, List<_GeneratedPerson>>{};
      for (final _GeneratedPerson person in unpaired) {
        unmarriedByCouple
            .putIfAbsent(person.parents!, () => <_GeneratedPerson>[])
            .add(person);
      }
      for (final _Couple couple in currentCouples) {
        if (couple.a.parents == null || couple.b.parents == null) {
          continue;
        }
        // Sibling couples share at least one parent couple id of their members.
        final Set<String> groups = <String>{
          if (couple.a.parents != null) _coupleKey(couple.a.parents!),
          if (couple.b.parents != null) _coupleKey(couple.b.parents!),
        };
        for (final String key in groups) {
          siblingCoupleGroups.putIfAbsent(key, () => <_Couple>[]).add(couple);
        }
      }

      bool tryMarryPair(
        _GeneratedPerson first,
        _GeneratedPerson second,
        bool cousin,
      ) {
        if (first.sex == second.sex) {
          return false;
        }
        if (first.spouse != null || second.spouse != null) {
          return false;
        }
        nextCouples.add(marry(first, second, cousin: cousin));
        return true;
      }

      // Cousin matches: children of two distinct sibling couples.
      if (g >= 2) {
        final List<String> groupKeys = siblingCoupleGroups.keys.toList()
          ..sort();
        for (final String key in groupKeys) {
          final List<_Couple> group = siblingCoupleGroups[key]!;
          if (group.length < 2) {
            continue;
          }
          for (int i = 0; i + 1 < group.length; i += 2) {
            final _Couple coupleA = group[i];
            final _Couple coupleB = group[i + 1];
            final List<_GeneratedPerson> poolA =
                unmarriedByCouple[coupleA] ?? <_GeneratedPerson>[];
            final List<_GeneratedPerson> poolB =
                unmarriedByCouple[coupleB] ?? <_GeneratedPerson>[];
            if (poolA.isEmpty || poolB.isEmpty) {
              continue;
            }
            // Take one boy and one girl from opposite branches when possible.
            _GeneratedPerson? first;
            _GeneratedPerson? second;
            for (final _GeneratedPerson candidate in poolA) {
              if (candidate.spouse == null) {
                first = candidate;
                break;
              }
            }
            for (final _GeneratedPerson candidate in poolB) {
              if (candidate.spouse == null &&
                  first != null &&
                  candidate.sex != first.sex) {
                second = candidate;
                break;
              }
            }
            if (first != null &&
                second != null &&
                tryMarryPair(first, second, true)) {
              poolA.remove(first);
              poolB.remove(second);
            }
          }
        }
      }

      // Remaining marriages: pair as many remaining men and women as possible.
      final List<_GeneratedPerson> remainingMen = <_GeneratedPerson>[];
      final List<_GeneratedPerson> remainingWomen = <_GeneratedPerson>[];
      for (final _GeneratedPerson person in unpaired) {
        if (person.spouse != null) {
          continue;
        }
        if (person.sex == PersonSex.male) {
          remainingMen.add(person);
        } else {
          remainingWomen.add(person);
        }
      }
      final int pairs = math.min(remainingMen.length, remainingWomen.length);
      for (int i = 0; i < pairs; i++) {
        tryMarryPair(remainingMen[i], remainingWomen[i], false);
      }
      currentCouples
        ..clear()
        ..addAll(nextCouples);
      couples.addAll(nextCouples);
    }

    // Synthetic performance fixture: its fixed-seed statistics intentionally
    // remain unchanged; the strict mahram gate is tested on dedicated valid
    // large trees instead.
    final FamilyTree tree = FamilyTree.fromIllustrativeParts(
      id: FamilyTreeId(treeId),
      name: treeName,
      ownerId: people.isEmpty ? null : PersonId('p000001'),
      people: <Person>[
        for (final _GeneratedPerson person in people) person.person,
      ],
      parentLinks: links,
      unions: unions,
    );
    return PerfTreeFixture._(
      tree: tree,
      seed: seed,
      personCount: people.length,
      generationSizes: List<int>.unmodifiable(sizes),
      unionCount: unions.length,
      cousinUnionCount: cousinUnions,
      photoCount: photos,
    );
  }

  static List<int> _sizesFor(int personCount) {
    if (personCount == defaultPersonCount) {
      return defaultGenerationSizes;
    }
    // Distribute roughly like the default wide shape for other counts.
    final List<int> weights = <int>[3, 7, 13, 20, 22, 18, 11, 5, 1];
    final int weightSum = weights.fold<int>(0, (int a, int b) => a + b);
    int assigned = 0;
    final List<int> sizes = <int>[];
    for (int i = 0; i < weights.length; i++) {
      final int size = i == weights.length - 1
          ? personCount - assigned
          : (personCount * weights[i]) ~/ weightSum;
      sizes.add(size);
      assigned += size;
    }
    return sizes;
  }
}

class _GeneratedPerson {
  _GeneratedPerson({
    required this.id,
    required this.generation,
    required this.sex,
    required this.person,
  });

  final PersonId id;
  final int generation;
  final PersonSex sex;
  final Person person;
  PersonId? spouse;
  _Couple? parents;
}

class _Couple {
  _Couple({
    required this.id,
    required this.a,
    required this.b,
    required this.cousin,
  });

  final String id;
  final _GeneratedPerson a;
  final _GeneratedPerson b;
  final bool cousin;
  final List<_GeneratedPerson> children = <_GeneratedPerson>[];
}

String _coupleKey(_Couple couple) => couple.id;
