import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';

Person _person(String id, {PersonSex? sex, String? name}) =>
    Person(id: PersonId(id), displayName: name ?? id, sex: sex);

ParentLink _link(
  String parentId,
  String childId,
  ParentRole role, {
  ParentLinkType type = ParentLinkType.biological,
  ParentLinkStatus status = ParentLinkStatus.confirmed,
}) => ParentLink(
  parentId: PersonId(parentId),
  childId: PersonId(childId),
  role: role,
  type: type,
  status: status,
);

FamilyTree _tree(List<Person> people, List<ParentLink> links) =>
    FamilyTree.fromParts(
      id: FamilyTreeId('sibling-test'),
      name: 'شجرة الإخوة',
      people: people,
      parentLinks: links,
    );

KinshipResolution _resolve(
  KinshipEngine engine,
  String centerId,
  String targetId,
) => engine.resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

RelationCode _code(KinshipEngine engine, String centerId, String targetId) =>
    _resolve(engine, centerId, targetId).primaryCode;

SiblingEvidence _siblingEvidence(
  KinshipEngine engine,
  String centerId,
  String targetId,
) {
  final KinshipResolution resolution = _resolve(engine, centerId, targetId);
  expect(resolution.meanings, hasLength(1));
  return resolution.primary.evidence! as SiblingEvidence;
}

FamilyTree _extendedFamily() {
  return _tree(
    <Person>[
      _person('fA', sex: PersonSex.male, name: 'الأب أ'),
      _person('mA', sex: PersonSex.female, name: 'الأم أ'),
      _person('fB', sex: PersonSex.male, name: 'الأب ب'),
      _person('mB', sex: PersonSex.female, name: 'الأم ب'),
      _person('fullM', sex: PersonSex.male, name: 'شقيق'),
      _person('fullF', sex: PersonSex.female, name: 'شقيقة'),
      _person('fullU', name: 'شقيق بلا جنس مسجل'),
      _person('patM', sex: PersonSex.male, name: 'أخ لأب'),
      _person('patF', sex: PersonSex.female, name: 'أخت لأب'),
      _person('patU', name: 'أخ لأب بلا جنس مسجل'),
      _person('matM', sex: PersonSex.male, name: 'أخ لأم'),
      _person('matF', sex: PersonSex.female, name: 'أخت لأم'),
      _person('matU', name: 'أخ لأم بلا جنس مسجل'),
      _person('genF', sex: PersonSex.male, name: 'أخ عام من الأب'),
      _person('genM', sex: PersonSex.female, name: 'أخت عامة من الأم'),
      _person('noParents', sex: PersonSex.female, name: 'بلا والدين'),
    ],
    <ParentLink>[
      _link('fA', 'fullM', ParentRole.father),
      _link('mA', 'fullM', ParentRole.mother),
      _link('fA', 'fullF', ParentRole.father),
      _link('mA', 'fullF', ParentRole.mother),
      _link('fA', 'fullU', ParentRole.father),
      _link('mA', 'fullU', ParentRole.mother),
      _link('fA', 'patM', ParentRole.father),
      _link('mB', 'patM', ParentRole.mother),
      _link('fA', 'patF', ParentRole.father),
      _link('mB', 'patF', ParentRole.mother),
      _link('fA', 'patU', ParentRole.father),
      _link('mB', 'patU', ParentRole.mother),
      _link('fB', 'matM', ParentRole.father),
      _link('mA', 'matM', ParentRole.mother),
      _link('fB', 'matF', ParentRole.father),
      _link('mA', 'matF', ParentRole.mother),
      _link('fB', 'matU', ParentRole.father),
      _link('mA', 'matU', ParentRole.mother),
      _link('fA', 'genF', ParentRole.father),
      _link('mA', 'genM', ParentRole.mother),
    ],
  );
}

void main() {
  group('sibling classification', () {
    late FamilyTree family;
    late KinshipEngine engine;

    setUpAll(() {
      family = _extendedFamily();
      engine = KinshipEngine(family);
    });

    test('full siblings require both confirmed shared parents', () {
      expect(_code(engine, 'fullM', 'fullF'), RelationCode.fullSister);
      expect(_code(engine, 'fullF', 'fullM'), RelationCode.fullBrother);
      expect(
        _code(engine, 'fullM', 'fullU'),
        RelationCode.fullSiblingUnspecified,
      );
      expect(
        _code(engine, 'fullF', 'fullU'),
        RelationCode.fullSiblingUnspecified,
      );
      expect(_code(engine, 'fullU', 'fullM'), RelationCode.fullBrother);
      expect(_code(engine, 'fullU', 'fullF'), RelationCode.fullSister);
      expect(_siblingEvidence(engine, 'fullM', 'fullU').kind, SiblingKind.full);

      final SiblingEvidence evidence = _siblingEvidence(
        engine,
        'fullM',
        'fullF',
      );
      expect(evidence.kind, SiblingKind.full);
      expect(evidence.sharedParentIds, <PersonId>[
        PersonId('fA'),
        PersonId('mA'),
      ]);
      expect(evidence.centerParentLinks, <ParentLink>[
        _link('fA', 'fullM', ParentRole.father),
        _link('mA', 'fullM', ParentRole.mother),
      ]);
      expect(evidence.targetParentLinks, <ParentLink>[
        _link('fA', 'fullF', ParentRole.father),
        _link('mA', 'fullF', ParentRole.mother),
      ]);
    });

    test(
      'paternal half-siblings need a shared father and two known mothers',
      () {
        expect(_code(engine, 'fullM', 'patM'), RelationCode.paternalBrother);
        expect(_code(engine, 'fullM', 'patF'), RelationCode.paternalSister);
        expect(
          _resolve(engine, 'fullM', 'patU').primaryCode,
          RelationCode.paternalSiblingUnspecified,
        );
        expect(
          _siblingEvidence(engine, 'fullM', 'patU').kind,
          SiblingKind.paternal,
        );
        expect(_code(engine, 'patF', 'fullF'), RelationCode.paternalSister);
        expect(_code(engine, 'patM', 'fullM'), RelationCode.paternalBrother);
        expect(_code(engine, 'patU', 'fullM'), RelationCode.paternalBrother);

        final SiblingEvidence evidence = _siblingEvidence(
          engine,
          'fullM',
          'patM',
        );
        expect(evidence.kind, SiblingKind.paternal);
        expect(evidence.sharedParentIds, <PersonId>[PersonId('fA')]);
        expect(evidence.centerParentLinks, hasLength(2));
        expect(evidence.targetParentLinks, hasLength(2));
        expect(
          evidence.centerParentLinks.map((ParentLink link) => link.parentId),
          <PersonId>[PersonId('fA'), PersonId('mA')],
        );
        expect(
          evidence.targetParentLinks.map((ParentLink link) => link.parentId),
          <PersonId>[PersonId('fA'), PersonId('mB')],
        );
      },
    );

    test(
      'maternal half-siblings need a shared mother and two known fathers',
      () {
        expect(_code(engine, 'fullM', 'matM'), RelationCode.maternalBrother);
        expect(_code(engine, 'fullM', 'matF'), RelationCode.maternalSister);
        expect(
          _resolve(engine, 'fullM', 'matU').primaryCode,
          RelationCode.maternalSiblingUnspecified,
        );
        expect(
          _siblingEvidence(engine, 'fullM', 'matU').kind,
          SiblingKind.maternal,
        );
        expect(_code(engine, 'matF', 'fullF'), RelationCode.maternalSister);
        expect(_code(engine, 'matU', 'fullF'), RelationCode.maternalSister);

        final SiblingEvidence evidence = _siblingEvidence(
          engine,
          'fullM',
          'matF',
        );
        expect(evidence.kind, SiblingKind.maternal);
        expect(evidence.sharedParentIds, <PersonId>[PersonId('mA')]);
        expect(
          evidence.centerParentLinks.map((ParentLink link) => link.parentId),
          <PersonId>[PersonId('fA'), PersonId('mA')],
        );
        expect(
          evidence.targetParentLinks.map((ParentLink link) => link.parentId),
          <PersonId>[PersonId('fB'), PersonId('mA')],
        );
      },
    );

    test('missing second parent keeps the sibling general', () {
      expect(_code(engine, 'fullM', 'genF'), RelationCode.brotherUnspecified);
      expect(_code(engine, 'genF', 'fullM'), RelationCode.brotherUnspecified);
      expect(_code(engine, 'genF', 'patF'), RelationCode.sisterUnspecified);
      expect(_code(engine, 'fullF', 'genM'), RelationCode.sisterUnspecified);
      expect(_code(engine, 'genM', 'fullF'), RelationCode.sisterUnspecified);

      final SiblingEvidence throughFather = _siblingEvidence(
        engine,
        'fullM',
        'genF',
      );
      expect(throughFather.kind, SiblingKind.unspecified);
      expect(throughFather.sharedParentIds, <PersonId>[PersonId('fA')]);
      expect(throughFather.centerParentLinks, hasLength(2));
      expect(throughFather.targetParentLinks, hasLength(1));

      final SiblingEvidence throughMother = _siblingEvidence(
        engine,
        'fullF',
        'genM',
      );
      expect(throughMother.kind, SiblingKind.unspecified);
      expect(throughMother.sharedParentIds, <PersonId>[PersonId('mA')]);
      expect(throughMother.centerParentLinks, hasLength(2));
      expect(throughMother.targetParentLinks, hasLength(1));
    });

    test('never infers siblinghood transitively without a shared parent', () {
      // Both are linked to fullM, one through the father and one through the
      // mother, but they share no parent with each other. F7 still exposes the
      // confirmed composed route through fullM rather than siblinghood.
      expect(_code(engine, 'genF', 'genM'), RelationCode.composedPath);
      expect(_code(engine, 'genM', 'genF'), RelationCode.composedPath);
      expect(_code(engine, 'noParents', 'fullM'), RelationCode.undetermined);
      expect(_code(engine, 'fullM', 'noParents'), RelationCode.undetermined);
    });
  });

  group('B01 paternal and maternal half-brothers', () {
    test('are not siblings to each other without shared parents', () {
      final FamilyTree tree = _tree(
        <Person>[
          _person('x', sex: PersonSex.male, name: 'سامر'),
          _person('paternalBrother', sex: PersonSex.male, name: 'أخ لأب'),
          _person('maternalBrother', sex: PersonSex.male, name: 'أخ لأم'),
          _person('father', sex: PersonSex.male, name: 'الأب'),
          _person('mother', sex: PersonSex.female, name: 'الأم'),
          _person(
            'paternalBrotherMother',
            sex: PersonSex.female,
            name: 'أم أخ لأب',
          ),
          _person(
            'maternalBrotherFather',
            sex: PersonSex.male,
            name: 'أب أخ لأم',
          ),
        ],
        <ParentLink>[
          _link('father', 'x', ParentRole.father),
          _link('mother', 'x', ParentRole.mother),
          _link('father', 'paternalBrother', ParentRole.father),
          _link('paternalBrotherMother', 'paternalBrother', ParentRole.mother),
          _link('mother', 'maternalBrother', ParentRole.mother),
          _link('maternalBrotherFather', 'maternalBrother', ParentRole.father),
        ],
      );
      final KinshipEngine engine = KinshipEngine(tree);

      expect(
        _code(engine, 'x', 'paternalBrother'),
        RelationCode.paternalBrother,
      );
      expect(
        _code(engine, 'x', 'maternalBrother'),
        RelationCode.maternalBrother,
      );
      expect(
        _siblingEvidence(engine, 'x', 'paternalBrother').kind,
        SiblingKind.paternal,
      );
      expect(
        _siblingEvidence(engine, 'x', 'maternalBrother').kind,
        SiblingKind.maternal,
      );

      // No parent is shared between the two half-brothers of X; F7 keeps them
      // out of sibling classification and exposes only the confirmed route.
      expect(
        _code(engine, 'paternalBrother', 'maternalBrother'),
        RelationCode.composedPath,
      );
      expect(
        _code(engine, 'maternalBrother', 'paternalBrother'),
        RelationCode.composedPath,
      );
      expect(
        _code(engine, 'paternalBrother', 'x'),
        RelationCode.paternalBrother,
      );
      expect(
        _code(engine, 'maternalBrother', 'x'),
        RelationCode.maternalBrother,
      );
    });
  });

  group('non-lineage sibling evidence', () {
    test('adoptive, foster, provisional and under-review links never create siblings', () {
      final FamilyTree tree = _tree(
        <Person>[
          _person('baseFather', sex: PersonSex.male),
          _person('baseMother', sex: PersonSex.female),
          _person('otherFather', sex: PersonSex.male),
          _person('otherMother', sex: PersonSex.female),
          _person('c1', sex: PersonSex.male, name: 'الابن الأول'),
          _person('c2', sex: PersonSex.male, name: 'ابن آخر'),
          _person('adopted', sex: PersonSex.male, name: 'متبنى'),
          _person('fostered', sex: PersonSex.female, name: 'مكفولة'),
          _person('reviewed', sex: PersonSex.male, name: 'قيد المراجعة'),
          _person('provisional', sex: PersonSex.male, name: 'رابط مؤقت'),
          _person('halfThroughFather', sex: PersonSex.male, name: 'أخ من الأب'),
        ],
        <ParentLink>[
          _link('baseFather', 'c1', ParentRole.father),
          _link('baseMother', 'c1', ParentRole.mother),
          _link('otherFather', 'c2', ParentRole.father),
          _link('otherMother', 'c2', ParentRole.mother),
          _link(
            'baseFather',
            'adopted',
            ParentRole.father,
            type: ParentLinkType.adoptive,
          ),
          _link(
            'baseMother',
            'fostered',
            ParentRole.mother,
            type: ParentLinkType.foster,
          ),
          _link(
            'baseFather',
            'reviewed',
            ParentRole.father,
            status: ParentLinkStatus.underReview,
          ),
          _link(
            'baseMother',
            'provisional',
            ParentRole.mother,
            status: ParentLinkStatus.provisional,
          ),
          _link('baseFather', 'halfThroughFather', ParentRole.father),
        ],
      );
      final KinshipEngine engine = KinshipEngine(tree);

      for (final String nonLineageSibling in <String>[
        'adopted',
        'fostered',
        'reviewed',
        'provisional',
        'c2',
      ]) {
        expect(
          _code(engine, 'c1', nonLineageSibling),
          RelationCode.undetermined,
          reason: 'c1 center -> $nonLineageSibling',
        );
        expect(
          _code(engine, nonLineageSibling, 'c1'),
          RelationCode.undetermined,
          reason: '$nonLineageSibling center -> c1',
        );
      }

      // A confirmed biological shared father is still enough for a general
      // brother, while the provisional/under-review links above add nothing.
      final KinshipResolution general = _resolve(
        engine,
        'c1',
        'halfThroughFather',
      );
      expect(general.primaryCode, RelationCode.brotherUnspecified);
      final SiblingEvidence evidence =
          general.primary.evidence! as SiblingEvidence;
      expect(evidence.kind, SiblingKind.unspecified);
      expect(evidence.sharedParentIds, <PersonId>[PersonId('baseFather')]);
      expect(
        evidence.targetParentLinks.every(
          (ParentLink link) => link.establishesBiologicalLineage,
        ),
        isTrue,
      );
      expect(_code(engine, 'c1', 'adopted'), RelationCode.undetermined);
    });
  });
}
