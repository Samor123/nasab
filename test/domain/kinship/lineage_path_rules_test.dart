import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/rules/lineage_path_rules.dart';

import '../../support/kinship_builders.dart';

List<RelationMeaning> _ruleMeanings(
  FamilyTree tree,
  String centerId,
  String targetId,
) => const LineagePathRules().evaluateAll(
  tree: tree,
  centerId: PersonId(centerId),
  targetId: PersonId(targetId),
);

List<RelationCode> _codes(FamilyTree tree, String centerId, String targetId) =>
    _ruleMeanings(
      tree,
      centerId,
      targetId,
    ).map((RelationMeaning meaning) => meaning.code).toList();

RelationMeaning _meaning(
  FamilyTree tree,
  String centerId,
  String targetId,
  RelationCode code,
) {
  final List<RelationMeaning> matches = _ruleMeanings(
    tree,
    centerId,
    targetId,
  ).where((RelationMeaning meaning) => meaning.code == code).toList();
  expect(matches, hasLength(1), reason: '$centerId -> $targetId ${code.code}');
  return matches.single;
}

LineagePathEvidence _pathFor(
  FamilyTree tree,
  String centerId,
  String targetId,
  RelationCode code,
) {
  final RelationMeaning meaning = _meaning(tree, centerId, targetId, code);
  expect(meaning.evidence, isA<LineagePathEvidence>());
  return meaning.evidence! as LineagePathEvidence;
}

LineageStep _up(ParentLink link) =>
    LineageStep(link: link, direction: LineageStepDirection.toParent);

LineageStep _down(ParentLink link) =>
    LineageStep(link: link, direction: LineageStepDirection.toChild);

/// Five generations on the paternal side, three on the maternal side, and
/// collateral branches through grandparents and parents.
FamilyTree _collateralTree() {
  final List<Person> people = <Person>[
    testPerson('g00f', sex: PersonSex.male),
    testPerson('g00m', sex: PersonSex.female),
    testPerson('g0f', sex: PersonSex.male),
    testPerson('g0m', sex: PersonSex.female),
    testPerson('g1a', sex: PersonSex.male),
    testPerson('g1b', sex: PersonSex.male),
    testPerson('g1c', sex: PersonSex.female),
    testPerson('gm2', sex: PersonSex.female),
    testPerson('f', sex: PersonSex.male),
    testPerson('a', sex: PersonSex.female),
    testPerson('u', sex: PersonSex.male),
    testPerson('m', sex: PersonSex.female),
    testPerson('c', sex: PersonSex.male),
    testPerson('us', sex: PersonSex.male),
    testPerson('ud', sex: PersonSex.female),
    testPerson('usSon', sex: PersonSex.male),
    testPerson('as', sex: PersonSex.male),
    testPerson('ad', sex: PersonSex.female),
    testPerson('mgf', sex: PersonSex.male),
    testPerson('mgm', sex: PersonSex.female),
    testPerson('mggf', sex: PersonSex.male),
    testPerson('mggm', sex: PersonSex.female),
    testPerson('mu', sex: PersonSex.male),
    testPerson('ma', sex: PersonSex.female),
    testPerson('mgu', sex: PersonSex.male),
    testPerson('mga', sex: PersonSex.female),
    testPerson('mus', sex: PersonSex.male),
    testPerson('mud', sex: PersonSex.female),
    testPerson('mas', sex: PersonSex.male),
    testPerson('mad', sex: PersonSex.female),
    testPerson('masSon', sex: PersonSex.male),
    testPerson('g1bs', sex: PersonSex.male),
    testPerson('g2bs', sex: PersonSex.male),
    testPerson('g2bd', sex: PersonSex.female),
  ];
  final List<ParentLink> links = <ParentLink>[
    fatherLink('g00f', 'g0f'),
    motherLink('g00m', 'g0f'),
    fatherLink('g0f', 'g1a'),
    motherLink('g0m', 'g1a'),
    fatherLink('g0f', 'g1b'),
    motherLink('g0m', 'g1b'),
    fatherLink('g0f', 'g1c'),
    motherLink('g0m', 'g1c'),
    fatherLink('g1a', 'f'),
    motherLink('gm2', 'f'),
    fatherLink('g1a', 'u'),
    motherLink('gm2', 'u'),
    fatherLink('g1a', 'a'),
    motherLink('gm2', 'a'),
    fatherLink('f', 'c'),
    motherLink('m', 'c'),
    fatherLink('u', 'us'),
    fatherLink('u', 'ud'),
    fatherLink('us', 'usSon'),
    fatherLink('a', 'as'),
    fatherLink('a', 'ad'),
    fatherLink('mgf', 'm'),
    motherLink('mgm', 'm'),
    fatherLink('mgf', 'mu'),
    motherLink('mgm', 'mu'),
    fatherLink('mgf', 'ma'),
    motherLink('mgm', 'ma'),
    fatherLink('mggf', 'mgm'),
    motherLink('mggm', 'mgm'),
    fatherLink('mggf', 'mgu'),
    motherLink('mggm', 'mgu'),
    fatherLink('mggf', 'mga'),
    motherLink('mggm', 'mga'),
    fatherLink('mu', 'mus'),
    fatherLink('mu', 'mud'),
    fatherLink('ma', 'mas'),
    fatherLink('ma', 'mad'),
    fatherLink('mas', 'masSon'),
    fatherLink('g1b', 'g1bs'),
    fatherLink('g1bs', 'g2bs'),
    fatherLink('g1bs', 'g2bd'),
  ];
  return testTree(id: 'collateral', people: people, parentLinks: links);
}

/// Center c with children of known and unknown sex, grandchildren through
/// each of them, a great-grandchild, and siblings of every sex with their
/// own descendants.
FamilyTree _branchTree() {
  final List<Person> people = <Person>[
    testPerson('c', sex: PersonSex.male),
    testPerson('f', sex: PersonSex.male),
    testPerson('m', sex: PersonSex.female),
    testPerson('s1', sex: PersonSex.male),
    testPerson('d1', sex: PersonSex.female),
    testPerson('u1'),
    testPerson('ss', sex: PersonSex.male),
    testPerson('sd', sex: PersonSex.female),
    testPerson('su'),
    testPerson('ds', sex: PersonSex.male),
    testPerson('dd', sex: PersonSex.female),
    testPerson('du'),
    testPerson('us', sex: PersonSex.male),
    testPerson('ud', sex: PersonSex.female),
    testPerson('uu'),
    testPerson('sss', sex: PersonSex.male),
    testPerson('ssd', sex: PersonSex.female),
    testPerson('ssu'),
    testPerson('b', sex: PersonSex.male),
    testPerson('si', sex: PersonSex.female),
    testPerson('n'),
    testPerson('bs', sex: PersonSex.male),
    testPerson('bd', sex: PersonSex.female),
    testPerson('bu'),
    testPerson('sis', sex: PersonSex.male),
    testPerson('sid', sex: PersonSex.female),
    testPerson('siu'),
    testPerson('ns', sex: PersonSex.male),
    testPerson('nd', sex: PersonSex.female),
    testPerson('nu'),
    testPerson('bss', sex: PersonSex.male),
    testPerson('bssDau', sex: PersonSex.female),
    testPerson('bssU'),
  ];
  final List<ParentLink> links = <ParentLink>[
    for (final String sibling in <String>['c', 'b', 'si', 'n']) ...<ParentLink>[
      fatherLink('f', sibling),
      motherLink('m', sibling),
    ],
    fatherLink('c', 's1'),
    fatherLink('c', 'd1'),
    fatherLink('c', 'u1'),
    fatherLink('s1', 'ss'),
    fatherLink('s1', 'sd'),
    fatherLink('s1', 'su'),
    fatherLink('d1', 'ds'),
    fatherLink('d1', 'dd'),
    fatherLink('d1', 'du'),
    fatherLink('u1', 'us'),
    fatherLink('u1', 'ud'),
    fatherLink('u1', 'uu'),
    fatherLink('ss', 'sss'),
    fatherLink('ss', 'ssd'),
    fatherLink('ss', 'ssu'),
    fatherLink('b', 'bs'),
    fatherLink('b', 'bd'),
    fatherLink('b', 'bu'),
    fatherLink('si', 'sis'),
    fatherLink('si', 'sid'),
    fatherLink('si', 'siu'),
    fatherLink('n', 'ns'),
    fatherLink('n', 'nd'),
    fatherLink('n', 'nu'),
    fatherLink('bs', 'bss'),
    fatherLink('bs', 'bssDau'),
    fatherLink('bs', 'bssU'),
  ];
  return testTree(id: 'branches', people: people, parentLinks: links);
}

/// Same shape as the collateral tree but with missing recorded sex on parent
/// siblings, cousins and great-uncles, and unknown-sex children of known
/// aunts and uncles.
FamilyTree _missingSexTree() {
  final List<Person> people = <Person>[
    testPerson('c', sex: PersonSex.male),
    testPerson('f', sex: PersonSex.male),
    testPerson('m', sex: PersonSex.female),
    testPerson('gf', sex: PersonSex.male),
    testPerson('gm', sex: PersonSex.female),
    testPerson('sx'),
    testPerson('u2', sex: PersonSex.male),
    testPerson('a2', sex: PersonSex.female),
    testPerson('sxs', sex: PersonSex.male),
    testPerson('sxd', sex: PersonSex.female),
    testPerson('sxu'),
    testPerson('sxsChild'),
    testPerson('u2c'),
    testPerson('a2c'),
    testPerson('ggf', sex: PersonSex.male),
    testPerson('ggm', sex: PersonSex.female),
    testPerson('gux'),
    testPerson('mgf', sex: PersonSex.male),
    testPerson('mgm', sex: PersonSex.female),
    testPerson('sy'),
    testPerson('mu2', sex: PersonSex.male),
    testPerson('ma2', sex: PersonSex.female),
    testPerson('sys', sex: PersonSex.male),
    testPerson('syd', sex: PersonSex.female),
    testPerson('syu'),
    testPerson('sysChild'),
    testPerson('mu2c'),
    testPerson('ma2c'),
    testPerson('mggf', sex: PersonSex.male),
    testPerson('mggm', sex: PersonSex.female),
    testPerson('muy'),
  ];
  final List<ParentLink> links = <ParentLink>[
    fatherLink('f', 'c'),
    motherLink('m', 'c'),
    fatherLink('gf', 'f'),
    motherLink('gm', 'f'),
    fatherLink('gf', 'sx'),
    motherLink('gm', 'sx'),
    fatherLink('gf', 'u2'),
    motherLink('gm', 'u2'),
    fatherLink('gf', 'a2'),
    motherLink('gm', 'a2'),
    fatherLink('sx', 'sxs'),
    fatherLink('sx', 'sxd'),
    fatherLink('sx', 'sxu'),
    fatherLink('sxs', 'sxsChild'),
    fatherLink('u2', 'u2c'),
    motherLink('a2', 'a2c'),
    fatherLink('ggf', 'gf'),
    motherLink('ggm', 'gf'),
    fatherLink('ggf', 'gux'),
    motherLink('ggm', 'gux'),
    fatherLink('mgf', 'm'),
    motherLink('mgm', 'm'),
    fatherLink('mgf', 'sy'),
    motherLink('mgm', 'sy'),
    fatherLink('mgf', 'mu2'),
    motherLink('mgm', 'mu2'),
    fatherLink('mgf', 'ma2'),
    motherLink('mgm', 'ma2'),
    fatherLink('sy', 'sys'),
    fatherLink('sy', 'syd'),
    fatherLink('sy', 'syu'),
    fatherLink('sys', 'sysChild'),
    fatherLink('mu2', 'mu2c'),
    motherLink('ma2', 'ma2c'),
    fatherLink('mggf', 'mgm'),
    motherLink('mggm', 'mgm'),
    fatherLink('mggf', 'muy'),
    motherLink('mggm', 'muy'),
  ];
  return testTree(id: 'missing-sex', people: people, parentLinks: links);
}

/// Adoptive, foster, provisional and under-review links mixed into a family
/// whose confirmed biological links stay valid.
FamilyTree _mixedEvidenceTree() {
  final List<Person> people = <Person>[
    testPerson('gf', sex: PersonSex.male),
    testPerson('gm', sex: PersonSex.female),
    testPerson('f', sex: PersonSex.male),
    testPerson('u', sex: PersonSex.male),
    testPerson('m', sex: PersonSex.female),
    testPerson('c', sex: PersonSex.male),
    testPerson('au', sex: PersonSex.male),
    testPerson('ac', sex: PersonSex.male),
    testPerson('fc', sex: PersonSex.male),
    testPerson('p', sex: PersonSex.male),
    testPerson('pp', sex: PersonSex.male),
    testPerson('ur', sex: PersonSex.female),
    testPerson('urm', sex: PersonSex.female),
    testPerson('fosterMom', sex: PersonSex.female),
  ];
  final List<ParentLink> links = <ParentLink>[
    fatherLink('gf', 'f'),
    motherLink('gm', 'f'),
    fatherLink('gf', 'u'),
    motherLink('gm', 'u'),
    fatherLink('f', 'c'),
    motherLink('m', 'c'),
    // Adoptive brother of f, adoptive child of f, foster child of u.
    fatherLink('gf', 'au', type: ParentLinkType.adoptive),
    fatherLink('f', 'ac', type: ParentLinkType.adoptive),
    fatherLink('u', 'fc', type: ParentLinkType.foster),
    // Provisional and under-review second parents plus their own ancestors.
    fatherLink('p', 'f', status: ParentLinkStatus.provisional),
    fatherLink('pp', 'p'),
    motherLink('ur', 'f', status: ParentLinkStatus.underReview),
    motherLink('urm', 'ur'),
    // Foster mother of m.
    motherLink('fosterMom', 'm', type: ParentLinkType.foster),
  ];
  return testTree(id: 'mixed-evidence', people: people, parentLinks: links);
}

void main() {
  group('LineagePathEvidence', () {
    test('requires a step, stays immutable and compares by value', () {
      expect(
        () => LineagePathEvidence(steps: const <LineageStep>[]),
        throwsArgumentError,
      );

      final ParentLink link = fatherLink('p1', 'p2');
      final LineageStep up = LineageStep(
        link: link,
        direction: LineageStepDirection.toParent,
      );
      final LineageStep down = LineageStep(
        link: link,
        direction: LineageStepDirection.toChild,
      );
      final LineagePathEvidence first = LineagePathEvidence(
        steps: <LineageStep>[up, down],
      );
      final LineagePathEvidence second = LineagePathEvidence(
        steps: <LineageStep>[up, down],
      );

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first.ascentLength, 1);
      expect(first.descentLength, 1);
      expect(first.ascendingSteps.toList(), <LineageStep>[up]);
      expect(first.descendingSteps.toList(), <LineageStep>[down]);
      expect(() => first.steps.add(up), throwsUnsupportedError);
      expect(first, isNot(LineagePathEvidence(steps: <LineageStep>[up])));
      expect(up, isNot(down));
    });
  });

  group('ancestors and collateral relatives across generations', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _collateralTree();
    });

    test('resolves grandparents and further ancestors with role evidence', () {
      const Map<String, RelationCode> expected = <String, RelationCode>{
        'g1a': RelationCode.paternalGrandfather,
        'gm2': RelationCode.paternalGrandmother,
        'g0f': RelationCode.paternalGreatGrandfather,
        'g0m': RelationCode.paternalGreatGrandmother,
        'g00f': RelationCode.paternalGreatGrandfather,
        'g00m': RelationCode.paternalGreatGrandmother,
        'mgf': RelationCode.maternalGrandfather,
        'mgm': RelationCode.maternalGrandmother,
        'mggf': RelationCode.maternalGreatGrandfather,
        'mggm': RelationCode.maternalGreatGrandmother,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        final List<RelationCode> codes = _codes(tree, 'c', entry.key);
        expect(codes, <RelationCode>[entry.value], reason: entry.key);
        final LineagePathEvidence path = _pathFor(
          tree,
          'c',
          entry.key,
          entry.value,
        );
        expect(path.descentLength, 0, reason: entry.key);
        expect(path.ascentLength, greaterThanOrEqualTo(2), reason: entry.key);
        for (final LineageStep step in path.steps) {
          expect(step.direction, LineageStepDirection.toParent);
          expect(step.link.establishesBiologicalLineage, isTrue);
        }
      }

      final LineagePathEvidence greatGrandfather = _pathFor(
        tree,
        'c',
        'g0f',
        RelationCode.paternalGreatGrandfather,
      );
      expect(greatGrandfather.steps, <LineageStep>[
        _up(fatherLink('f', 'c')),
        _up(fatherLink('g1a', 'f')),
        _up(fatherLink('g0f', 'g1a')),
      ]);
      expect(
        _pathFor(
          tree,
          'c',
          'g00f',
          RelationCode.paternalGreatGrandfather,
        ).steps,
        hasLength(4),
      );
      expect(
        _pathFor(tree, 'c', 'mgm', RelationCode.maternalGrandmother).steps,
        <LineageStep>[_up(motherLink('m', 'c')), _up(motherLink('mgm', 'm'))],
      );
    });

    test('resolves uncles, aunts and cousins on both sides', () {
      const Map<String, RelationCode> expected = <String, RelationCode>{
        'u': RelationCode.paternalUncle,
        'a': RelationCode.paternalAunt,
        'mu': RelationCode.maternalUncle,
        'ma': RelationCode.maternalAunt,
        'us': RelationCode.paternalUncleSon,
        'ud': RelationCode.paternalUncleDaughter,
        'as': RelationCode.paternalAuntSon,
        'ad': RelationCode.paternalAuntDaughter,
        'mus': RelationCode.maternalUncleSon,
        'mud': RelationCode.maternalUncleDaughter,
        'mas': RelationCode.maternalAuntSon,
        'mad': RelationCode.maternalAuntDaughter,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        expect(_codes(tree, 'c', entry.key), <RelationCode>[
          entry.value,
        ], reason: entry.key);
      }

      // Father's brother: the evidence prefers the father-role ascent when
      // the same relation is reachable through both grandparents.
      expect(
        _pathFor(tree, 'c', 'u', RelationCode.paternalUncle).steps,
        <LineageStep>[
          _up(fatherLink('f', 'c')),
          _up(fatherLink('g1a', 'f')),
          _down(fatherLink('g1a', 'u')),
        ],
      );
      expect(
        _pathFor(tree, 'c', 'mu', RelationCode.maternalUncle).steps,
        <LineageStep>[
          _up(motherLink('m', 'c')),
          _up(fatherLink('mgf', 'm')),
          _down(fatherLink('mgf', 'mu')),
        ],
      );
      final LineagePathEvidence cousin = _pathFor(
        tree,
        'c',
        'us',
        RelationCode.paternalUncleSon,
      );
      expect(cousin.ascentLength, 2);
      expect(cousin.descentLength, 2);
      expect(cousin.steps, <LineageStep>[
        _up(fatherLink('f', 'c')),
        _up(fatherLink('g1a', 'f')),
        _down(fatherLink('g1a', 'u')),
        _down(fatherLink('u', 'us')),
      ]);
    });

    test('resolves great-uncles, great-aunts and distant cousins', () {
      const Map<String, RelationCode> expected = <String, RelationCode>{
        'g1b': RelationCode.paternalGreatUncle,
        'g1c': RelationCode.paternalGreatAunt,
        'mgu': RelationCode.maternalGreatUncle,
        'mga': RelationCode.maternalGreatAunt,
        'g1bs': RelationCode.paternalDistantCousinMale,
        'g2bs': RelationCode.paternalDistantCousinMale,
        'g2bd': RelationCode.paternalDistantCousinFemale,
        'usSon': RelationCode.paternalDistantCousinMale,
        'masSon': RelationCode.maternalDistantCousinMale,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        expect(_codes(tree, 'c', entry.key), <RelationCode>[
          entry.value,
        ], reason: entry.key);
      }

      final LineagePathEvidence greatUncle = _pathFor(
        tree,
        'c',
        'g1b',
        RelationCode.paternalGreatUncle,
      );
      expect(greatUncle.ascentLength, 3);
      expect(greatUncle.descentLength, 1);

      final LineagePathEvidence maternalGreatUncle = _pathFor(
        tree,
        'c',
        'mgu',
        RelationCode.maternalGreatUncle,
      );
      expect(maternalGreatUncle.steps, <LineageStep>[
        _up(motherLink('m', 'c')),
        _up(motherLink('mgm', 'm')),
        _up(fatherLink('mggf', 'mgm')),
        _down(fatherLink('mggf', 'mgu')),
      ]);

      final LineagePathEvidence secondCousin = _pathFor(
        tree,
        'c',
        'g2bs',
        RelationCode.paternalDistantCousinMale,
      );
      expect(secondCousin.ascentLength, 3);
      expect(secondCousin.descentLength, 3);

      final LineagePathEvidence onceRemoved = _pathFor(
        tree,
        'c',
        'usSon',
        RelationCode.paternalDistantCousinMale,
      );
      expect(onceRemoved.ascentLength, 2);
      expect(onceRemoved.descentLength, 3);
    });
  });

  group('descendants and sibling branches', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _branchTree();
    });

    test('resolves grandchildren four ways and deeper descendants', () {
      const Map<String, RelationCode> expected = <String, RelationCode>{
        'ss': RelationCode.sonsSon,
        'sd': RelationCode.sonsDaughter,
        'su': RelationCode.sonsChildUnspecified,
        'ds': RelationCode.daughtersSon,
        'dd': RelationCode.daughtersDaughter,
        'du': RelationCode.daughtersChildUnspecified,
        'us': RelationCode.grandson,
        'ud': RelationCode.granddaughter,
        'uu': RelationCode.grandchildUnspecified,
        'sss': RelationCode.greatGrandson,
        'ssd': RelationCode.greatGranddaughter,
        'ssu': RelationCode.greatGrandchildUnspecified,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        expect(_codes(tree, 'c', entry.key), <RelationCode>[
          entry.value,
        ], reason: entry.key);
        final LineagePathEvidence path = _pathFor(
          tree,
          'c',
          entry.key,
          entry.value,
        );
        expect(path.ascentLength, 0, reason: entry.key);
        expect(path.descentLength, greaterThanOrEqualTo(2), reason: entry.key);
      }

      expect(
        _pathFor(tree, 'c', 'sd', RelationCode.sonsDaughter).steps,
        <LineageStep>[
          _down(fatherLink('c', 's1')),
          _down(fatherLink('s1', 'sd')),
        ],
      );
      expect(
        _pathFor(tree, 'c', 'sss', RelationCode.greatGrandson).steps,
        hasLength(3),
      );
    });

    test('resolves siblings children and deeper sibling branches', () {
      const Map<String, RelationCode> expected = <String, RelationCode>{
        'bs': RelationCode.brothersSon,
        'bd': RelationCode.brothersDaughter,
        'bu': RelationCode.brothersChildUnspecified,
        'sis': RelationCode.sistersSon,
        'sid': RelationCode.sistersDaughter,
        'siu': RelationCode.sistersChildUnspecified,
        'ns': RelationCode.siblingsSon,
        'nd': RelationCode.siblingsDaughter,
        'nu': RelationCode.siblingsChildUnspecified,
        'bss': RelationCode.siblingsDescendantMale,
        'bssDau': RelationCode.siblingsDescendantFemale,
        'bssU': RelationCode.siblingsDescendantUnspecified,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        expect(_codes(tree, 'c', entry.key), <RelationCode>[
          entry.value,
        ], reason: entry.key);
      }

      expect(
        _pathFor(tree, 'c', 'bs', RelationCode.brothersSon).steps,
        <LineageStep>[
          _up(fatherLink('f', 'c')),
          _down(fatherLink('f', 'b')),
          _down(fatherLink('b', 'bs')),
        ],
      );
      final LineagePathEvidence siblingGreatNephew = _pathFor(
        tree,
        'c',
        'bss',
        RelationCode.siblingsDescendantMale,
      );
      expect(siblingGreatNephew.ascentLength, 1);
      expect(siblingGreatNephew.descentLength, 3);
    });
  });

  group('missing sex never guessed', () {
    late FamilyTree tree;

    setUpAll(() {
      tree = _missingSexTree();
    });

    test('uses unspecified and generic fallbacks instead of guessing sex', () {
      const Map<String, RelationCode> expected = <String, RelationCode>{
        'sx': RelationCode.fatherSiblingUnspecified,
        'sy': RelationCode.motherSiblingUnspecified,
        'sxs': RelationCode.paternalCousinMale,
        'sxd': RelationCode.paternalCousinFemale,
        'sxu': RelationCode.paternalCousinUnspecified,
        'sys': RelationCode.maternalCousinMale,
        'syd': RelationCode.maternalCousinFemale,
        'syu': RelationCode.maternalCousinUnspecified,
        'u2c': RelationCode.paternalUncleChildUnspecified,
        'a2c': RelationCode.paternalAuntChildUnspecified,
        'mu2c': RelationCode.maternalUncleChildUnspecified,
        'ma2c': RelationCode.maternalAuntChildUnspecified,
        'gux': RelationCode.paternalGreatSiblingUnspecified,
        'muy': RelationCode.maternalGreatSiblingUnspecified,
        'sxsChild': RelationCode.paternalDistantCousinUnspecified,
        'sysChild': RelationCode.maternalDistantCousinUnspecified,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        final List<RelationCode> codes = _codes(tree, 'c', entry.key);
        expect(codes, <RelationCode>[entry.value], reason: entry.key);
        expect(
          codes.single,
          isNot(
            anyOf(
              RelationCode.paternalUncle,
              RelationCode.paternalAunt,
              RelationCode.maternalUncle,
              RelationCode.maternalAunt,
            ),
          ),
          reason: entry.key,
        );
      }
    });
  });

  group('non-lineage links never create extended blood relations', () {
    test('ignores adoptive, foster, provisional and under-review links', () {
      final FamilyTree tree = _mixedEvidenceTree();

      // Confirmed biological relations still resolve normally.
      expect(_codes(tree, 'c', 'gf'), <RelationCode>[
        RelationCode.paternalGrandfather,
      ]);
      expect(_codes(tree, 'c', 'gm'), <RelationCode>[
        RelationCode.paternalGrandmother,
      ]);
      expect(_codes(tree, 'c', 'u'), <RelationCode>[
        RelationCode.paternalUncle,
      ]);

      for (final String target in <String>[
        'au',
        'ac',
        'fc',
        'p',
        'pp',
        'ur',
        'urm',
        'fosterMom',
      ]) {
        expect(
          _codes(tree, 'c', target),
          isEmpty,
          reason: 'non-lineage target $target',
        );
        expect(
          _codes(tree, target, 'gf'),
          isEmpty,
          reason: 'non-lineage center $target -> gf',
        );
      }
      // The foster child of the paternal uncle is not a cousin.
      expect(_codes(tree, 'c', 'fc'), isEmpty);
      expect(tree.personById(PersonId('c'))!.sex, PersonSex.male);
    });
  });

  group('rule ownership and boundaries', () {
    test('leaves direct lineage and siblings to their own rules', () {
      final FamilyTree tree = testTree(
        id: 'ownership',
        people: <Person>[
          testPerson('f', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
          testPerson('c', sex: PersonSex.male),
          testPerson('s', sex: PersonSex.female),
          testPerson('k', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('f', 'c'),
          motherLink('m', 'c'),
          fatherLink('f', 's'),
          motherLink('m', 's'),
          fatherLink('c', 'k'),
        ],
      );

      for (final (String, String) pair in <(String, String)>[
        ('c', 'f'),
        ('c', 'm'),
        ('c', 's'),
        ('c', 'k'),
        ('k', 'c'),
        ('c', 'c'),
      ]) {
        expect(
          _codes(tree, pair.$1, pair.$2),
          isEmpty,
          reason: '${pair.$1} -> ${pair.$2}',
        );
      }
    });

    test(
      'F15 keeps the stable great-aunt code on the mixed paternal branch',
      () {
        final FamilyTree tree = testTree(
          id: 'f15-mixed-code',
          people: <Person>[
            testPerson('c', sex: PersonSex.male, name: 'أنا'),
            testPerson('f', sex: PersonSex.male, name: 'أبي'),
            testPerson('pgm', sex: PersonSex.female, name: 'جدتي'),
            testPerson('pgf2', sex: PersonSex.male, name: 'أبو الجدة'),
            testPerson('aunt', sex: PersonSex.female, name: 'سعاد'),
          ],
          parentLinks: <ParentLink>[
            fatherLink('f', 'c'),
            motherLink('pgm', 'f'),
            fatherLink('pgf2', 'pgm'),
            fatherLink('pgf2', 'aunt'),
          ],
        );
        expect(_codes(tree, 'c', 'aunt'), <RelationCode>[
          RelationCode.paternalGreatAunt,
        ]);
      },
    );
  });
}
