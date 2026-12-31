import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';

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
      id: FamilyTreeId('lineage-test'),
      name: 'شجرة النسب',
      people: people,
      parentLinks: links,
    );

RelationMeaning _singleMeaning(
  KinshipEngine engine,
  String centerId,
  String targetId,
) {
  final KinshipResolution resolution = engine.resolve(
    centerId: PersonId(centerId),
    targetId: PersonId(targetId),
  );
  expect(resolution.meanings, hasLength(1));
  return resolution.primary;
}

void main() {
  group('direct biological lineage', () {
    late FamilyTree tree;
    late KinshipEngine engine;

    setUpAll(() {
      tree = _tree(
        <Person>[
          _person('father', sex: PersonSex.male, name: 'الأب'),
          _person('mother', sex: PersonSex.female, name: 'الأم'),
          _person('son', sex: PersonSex.male, name: 'الابن'),
          _person('daughter', sex: PersonSex.female, name: 'الابنة'),
          _person('unknownChild', name: 'طفل بلا جنس مسجل'),
        ],
        <ParentLink>[
          _link('father', 'son', ParentRole.father),
          _link('mother', 'son', ParentRole.mother),
          _link('father', 'daughter', ParentRole.father),
          _link('mother', 'daughter', ParentRole.mother),
          _link('father', 'unknownChild', ParentRole.father),
          _link('mother', 'unknownChild', ParentRole.mother),
        ],
      );
      engine = KinshipEngine(tree);
    });

    test('resolves father and mother from the child center', () {
      final RelationMeaning toFather = _singleMeaning(engine, 'son', 'father');
      expect(toFather.code, RelationCode.father);
      expect(
        toFather.evidence,
        DirectLineageEvidence(
          link: _link('father', 'son', ParentRole.father),
          direction: LineageDirection.targetIsParentOfCenter,
        ),
      );

      final RelationMeaning toMother = _singleMeaning(
        engine,
        'daughter',
        'mother',
      );
      expect(toMother.code, RelationCode.mother);
      expect(
        toMother.evidence,
        DirectLineageEvidence(
          link: _link('mother', 'daughter', ParentRole.mother),
          direction: LineageDirection.targetIsParentOfCenter,
        ),
      );
    });

    test('reverses to son, daughter or child without guessing sex', () {
      final RelationMeaning son = _singleMeaning(engine, 'father', 'son');
      expect(son.code, RelationCode.son);
      expect(
        son.evidence,
        DirectLineageEvidence(
          link: _link('father', 'son', ParentRole.father),
          direction: LineageDirection.targetIsChildOfCenter,
        ),
      );

      final RelationMeaning daughter = _singleMeaning(
        engine,
        'mother',
        'daughter',
      );
      expect(daughter.code, RelationCode.daughter);
      expect(
        (daughter.evidence! as DirectLineageEvidence).direction,
        LineageDirection.targetIsChildOfCenter,
      );

      final RelationMeaning unknownFromFather = _singleMeaning(
        engine,
        'father',
        'unknownChild',
      );
      final RelationMeaning unknownFromMother = _singleMeaning(
        engine,
        'mother',
        'unknownChild',
      );
      expect(unknownFromFather.code, RelationCode.childUnspecified);
      expect(unknownFromMother.code, RelationCode.childUnspecified);

      // The unknown-sex child still knows both parents: roles come from links.
      expect(
        _singleMeaning(engine, 'unknownChild', 'father').code,
        RelationCode.father,
      );
      expect(
        _singleMeaning(engine, 'unknownChild', 'mother').code,
        RelationCode.mother,
      );
    });

    test('returns undetermined for self and for unrelated people', () {
      final KinshipResolution self = engine.resolve(
        centerId: PersonId('son'),
        targetId: PersonId('son'),
      );
      expect(self.isUndetermined, isTrue);
      expect(self.primaryCode, RelationCode.undetermined);
      expect(self.primary.evidence, isNull);

      // Co-parents with no explicit union record are never spouses or
      // siblings; F7 returns only the confirmed composed path via the child.
      expect(
        _singleMeaning(engine, 'father', 'mother').code,
        RelationCode.composedPath,
      );
      expect(
        _singleMeaning(engine, 'mother', 'father').code,
        RelationCode.composedPath,
      );
    });
  });

  group('lineage evidence gates', () {
    test('one confirmed parent link is the direct proof', () {
      final FamilyTree tree = _tree(
        <Person>[
          _person('father', sex: PersonSex.male),
          _person('child', sex: PersonSex.male),
        ],
        <ParentLink>[_link('father', 'child', ParentRole.father)],
      );
      final KinshipEngine engine = KinshipEngine(tree);
      final RelationMeaning meaning = _singleMeaning(engine, 'child', 'father');
      final DirectLineageEvidence evidence =
          meaning.evidence! as DirectLineageEvidence;

      expect(meaning.code, RelationCode.father);
      expect(tree.parentLinks, contains(evidence.link));
      expect(evidence.link.establishesBiologicalLineage, isTrue);
      expect(evidence.link.type, ParentLinkType.biological);
      expect(evidence.link.status, ParentLinkStatus.confirmed);
    });

    test('ignores adoptive, foster, provisional and under-review links', () {
      final FamilyTree tree = _tree(
        <Person>[
          _person('bioFather', sex: PersonSex.male),
          _person('bioMother', sex: PersonSex.female),
          _person('adoptiveFather', sex: PersonSex.male),
          _person('fosterMother', sex: PersonSex.female),
          _person('reviewedFather', sex: PersonSex.male),
          _person('provisionalMother', sex: PersonSex.female),
          _person('child', sex: PersonSex.male),
        ],
        <ParentLink>[
          _link('bioFather', 'child', ParentRole.father),
          _link('bioMother', 'child', ParentRole.mother),
          _link(
            'adoptiveFather',
            'child',
            ParentRole.father,
            type: ParentLinkType.adoptive,
          ),
          _link(
            'fosterMother',
            'child',
            ParentRole.mother,
            type: ParentLinkType.foster,
          ),
          _link(
            'reviewedFather',
            'child',
            ParentRole.father,
            status: ParentLinkStatus.underReview,
          ),
          _link(
            'provisionalMother',
            'child',
            ParentRole.mother,
            status: ParentLinkStatus.provisional,
          ),
        ],
      );
      final KinshipEngine engine = KinshipEngine(tree);

      expect(
        _singleMeaning(engine, 'child', 'bioFather').code,
        RelationCode.father,
      );
      expect(
        _singleMeaning(engine, 'child', 'bioMother').code,
        RelationCode.mother,
      );
      expect(
        _singleMeaning(engine, 'bioFather', 'child').code,
        RelationCode.son,
      );

      for (final String parentId in <String>[
        'adoptiveFather',
        'reviewedFather',
        'provisionalMother',
      ]) {
        expect(
          _singleMeaning(engine, 'child', parentId).code,
          RelationCode.undetermined,
          reason: 'child center -> $parentId',
        );
        expect(
          _singleMeaning(engine, parentId, 'child').code,
          RelationCode.undetermined,
          reason: '$parentId center -> child',
        );
      }
      // A confirmed foster link yields only the foster label, never father or
      // mother lineage.
      expect(
        _singleMeaning(engine, 'child', 'fosterMother').code,
        RelationCode.fosterMother,
      );
      expect(
        _singleMeaning(engine, 'fosterMother', 'child').code,
        RelationCode.fosterChildMale,
      );
    });
  });
}
