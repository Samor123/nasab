import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';

import '../../support/kinship_builders.dart';

KinshipResolution _resolve(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target));

List<RelationCode> _codes(FamilyTree tree, String center, String target) =>
    _resolve(
      tree,
      center,
      target,
    ).meanings.map((RelationMeaning m) => m.code).toList();

void main() {
  group('T04 affinity title persistence across union states', () {
    const List<UnionState> preservingStates = <UnionState>[
      UnionState.contracted,
      UnionState.current,
      UnionState.revocablyDivorced,
      UnionState.waitingPeriod,
      UnionState.widowed,
    ];

    for (final UnionState state in preservingStates) {
      test('wife and in-law labels remain in ${state.name}', () {
        final FamilyTree tree = testTree(
          id: 'state-${state.name}',
          people: <Person>[
            testPerson('husband', sex: PersonSex.male, name: 'زوج'),
            testPerson('wife', sex: PersonSex.female, name: 'زوجة'),
            testPerson('wifeFather', sex: PersonSex.male, name: 'والد الزوجة'),
          ],
          parentLinks: <ParentLink>[fatherLink('wifeFather', 'wife')],
          unions: <UnionPeriod>[
            testUnion('u1', 'husband', 'wife', state: state),
          ],
        );
        expect(
          _codes(tree, 'husband', 'wife'),
          contains(RelationCode.wife),
          reason: state.name,
        );
        expect(
          _codes(tree, 'wife', 'husband'),
          contains(RelationCode.husband),
          reason: state.name,
        );
        expect(
          _codes(tree, 'husband', 'wifeFather'),
          contains(RelationCode.wifesFather),
          reason: state.name,
        );
        expect(
          _codes(tree, 'wife', 'wifeFather'),
          contains(RelationCode.father),
        );
      });
    }

    test('irrevocablyDivorced removes affinity labels', () {
      final FamilyTree tree = testTree(
        id: 'ended',
        people: <Person>[
          testPerson('husband', sex: PersonSex.male),
          testPerson('wife', sex: PersonSex.female),
          testPerson('wifeFather', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[fatherLink('wifeFather', 'wife')],
        unions: <UnionPeriod>[
          testUnion(
            'u1',
            'husband',
            'wife',
            state: UnionState.irrevocablyDivorced,
          ),
        ],
      );
      expect(_resolve(tree, 'husband', 'wife').isUndetermined, isTrue);
      expect(_resolve(tree, 'husband', 'wife').provenRelationCount, 0);
      expect(
        _codes(tree, 'husband', 'wife'),
        isNot(contains(RelationCode.wife)),
      );
      expect(
        _codes(tree, 'husband', 'wifeFather'),
        isNot(contains(RelationCode.wifesFather)),
      );
    });

    test('unknown state never proves affinity', () {
      final FamilyTree tree = testTree(
        id: 'unknown-state',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.female),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'a', 'b', state: UnionState.unknown),
        ],
      );
      expect(_resolve(tree, 'a', 'b').isUndetermined, isTrue);
      expect(_resolve(tree, 'a', 'b').provenRelationCount, 0);
    });

    test('divorced mother of shared children keeps أم أبنائي only', () {
      final FamilyTree tree = testTree(
        id: 'mother-children',
        people: <Person>[
          testPerson('father', sex: PersonSex.male, name: 'الأب'),
          testPerson('mother', sex: PersonSex.female, name: 'الأم'),
          testPerson('son', sex: PersonSex.male, name: 'الابن'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('father', 'son'),
          motherLink('mother', 'son'),
        ],
        unions: <UnionPeriod>[
          testUnion(
            'u1',
            'father',
            'mother',
            state: UnionState.irrevocablyDivorced,
          ),
        ],
      );
      final KinshipResolution forward = _resolve(tree, 'father', 'mother');
      expect(forward.primaryCode, RelationCode.motherOfMyChildren);
      expect(forward.meanings, hasLength(1));
      expect(forward.provenRelationCount, 1);
      expect(
        _codes(tree, 'father', 'mother'),
        isNot(contains(RelationCode.wife)),
      );

      final KinshipResolution reverse = _resolve(tree, 'mother', 'father');
      expect(reverse.primaryCode, RelationCode.fatherOfMyChildren);
      expect(reverse.provenRelationCount, 1);
    });

    test('no أم أبنائي without shared biological child or divorce', () {
      final FamilyTree noChildren = testTree(
        id: 'no-children',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.female),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'a', 'b', state: UnionState.irrevocablyDivorced),
        ],
      );
      expect(
        _codes(noChildren, 'a', 'b'),
        isNot(contains(RelationCode.motherOfMyChildren)),
      );

      final FamilyTree noUnion = testTree(
        id: 'no-union',
        people: <Person>[
          testPerson('father', sex: PersonSex.male),
          testPerson('mother', sex: PersonSex.female),
          testPerson('child', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('father', 'child'),
          motherLink('mother', 'child'),
        ],
      );
      expect(
        _codes(noUnion, 'father', 'mother'),
        isNot(contains(RelationCode.motherOfMyChildren)),
      );
      expect(
        _codes(noUnion, 'father', 'mother'),
        isNot(contains(RelationCode.wife)),
      );
    });
  });

  group('T04 symmetric new symbols and foster labels', () {
    test('granddaughter husband and grandparents of spouse resolve in both directions', () {
      final FamilyTree tree = testTree(
        id: 'new-symbols',
        people: <Person>[
          testPerson('grandfather', sex: PersonSex.male, name: 'الجد'),
          testPerson('grandmother', sex: PersonSex.female, name: 'الجدة'),
          testPerson('child', sex: PersonSex.male, name: 'الابن'),
          testPerson('granddaughter', sex: PersonSex.female, name: 'الحفيدة'),
          testPerson(
            'granddaughterHusband',
            sex: PersonSex.male,
            name: 'زوج الحفيدة',
          ),
        ],
        parentLinks: <ParentLink>[
          fatherLink('grandfather', 'child'),
          motherLink('grandmother', 'child'),
          fatherLink('child', 'granddaughter'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'granddaughter', 'granddaughterHusband'),
        ],
      );
      expect(
        _codes(tree, 'grandfather', 'granddaughterHusband'),
        contains(RelationCode.granddaughtersHusband),
      );
      expect(
        _codes(tree, 'grandmother', 'granddaughterHusband'),
        contains(RelationCode.granddaughtersHusband),
      );
      // Husband of granddaughter sees wife's grandfather/grandmother.
      expect(
        _codes(tree, 'granddaughterHusband', 'grandfather'),
        contains(RelationCode.wifesGrandfather),
      );
      expect(
        _codes(tree, 'granddaughterHusband', 'grandmother'),
        contains(RelationCode.wifesGrandmother),
      );
    });

    test(
      'spouse grandparents resolve on both sides and for known/unknown sex',
      () {
        final FamilyTree tree = testTree(
          id: 'spouse-grandparents',
          people: <Person>[
            testPerson('husband', sex: PersonSex.male),
            testPerson('wife', sex: PersonSex.female),
            testPerson('husbandFather', sex: PersonSex.male),
            testPerson('husbandMother', sex: PersonSex.female),
            testPerson('husbandGrandfather', sex: PersonSex.male),
            testPerson('husbandGrandmother', sex: PersonSex.female),
            testPerson('wifeFather', sex: PersonSex.male),
            testPerson('wifeGrandfather', sex: PersonSex.male),
            testPerson('wifeGrandmother', sex: PersonSex.female),
          ],
          parentLinks: <ParentLink>[
            fatherLink('husbandFather', 'husband'),
            motherLink('husbandMother', 'husband'),
            fatherLink('husbandGrandfather', 'husbandFather'),
            motherLink('husbandGrandmother', 'husbandFather'),
            fatherLink('wifeFather', 'wife'),
            fatherLink('wifeGrandfather', 'wifeFather'),
            motherLink('wifeGrandmother', 'wifeFather'),
          ],
          unions: <UnionPeriod>[testUnion('u1', 'husband', 'wife')],
        );
        expect(
          _codes(tree, 'wife', 'husbandGrandfather'),
          contains(RelationCode.husbandsGrandfather),
        );
        expect(
          _codes(tree, 'wife', 'husbandGrandmother'),
          contains(RelationCode.husbandsGrandmother),
        );
        expect(
          _codes(tree, 'husband', 'wifeGrandfather'),
          contains(RelationCode.wifesGrandfather),
        );
        expect(
          _codes(tree, 'husband', 'wifeGrandmother'),
          contains(RelationCode.wifesGrandmother),
        );
      },
    );

    test('foster parent and foster child labels resolve without lineage', () {
      final FamilyTree tree = testTree(
        id: 'foster',
        people: <Person>[
          testPerson('child', sex: PersonSex.male, name: 'المكفول'),
          testPerson('fosterFather', sex: PersonSex.male, name: 'الكافل'),
          testPerson('fosterMother', sex: PersonSex.female, name: 'الكافلة'),
          testPerson('unknownChild', name: 'مجهول الجنس'),
          testPerson('fosterParent', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          testLink(
            parentId: 'fosterFather',
            childId: 'child',
            role: ParentRole.father,
            type: ParentLinkType.foster,
          ),
          testLink(
            parentId: 'fosterMother',
            childId: 'child',
            role: ParentRole.mother,
            type: ParentLinkType.foster,
          ),
          testLink(
            parentId: 'fosterParent',
            childId: 'unknownChild',
            role: ParentRole.father,
            type: ParentLinkType.foster,
          ),
        ],
      );
      expect(_codes(tree, 'child', 'fosterFather'), <RelationCode>[
        RelationCode.fosterFather,
      ]);
      expect(_codes(tree, 'child', 'fosterMother'), <RelationCode>[
        RelationCode.fosterMother,
      ]);
      expect(_codes(tree, 'fosterFather', 'child'), <RelationCode>[
        RelationCode.fosterChildMale,
      ]);
      expect(_codes(tree, 'fosterMother', 'child'), <RelationCode>[
        RelationCode.fosterChildMale,
      ]);
      expect(_codes(tree, 'unknownChild', 'fosterParent'), <RelationCode>[
        RelationCode.fosterFather,
      ]);
      expect(_codes(tree, 'fosterParent', 'unknownChild'), <RelationCode>[
        RelationCode.fosterChildUnspecified,
      ]);
      // Foster links never become biological lineage.
      expect(
        _codes(tree, 'child', 'fosterFather'),
        isNot(contains(RelationCode.father)),
      );
      expect(
        _codes(tree, 'fosterFather', 'child'),
        isNot(contains(RelationCode.son)),
      );
    });
  });

  group('T04 unknown sex never drops an affinity label', () {
    test('direct spouse with unknown target sex uses spouseUnspecified', () {
      final FamilyTree tree = testTree(
        id: 'unknown-spouse',
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'a', 'b')],
      );
      expect(_codes(tree, 'a', 'b'), <RelationCode>[
        RelationCode.spouseUnspecified,
      ]);
      // The reverse direction still resolves a clear label and never drops it
      // to undetermined when the recorded target sex is known.
      final KinshipResolution reverse = _resolve(tree, 'b', 'a');
      expect(reverse.isUndetermined, isFalse);
      expect(reverse.provenRelationCount, greaterThanOrEqualTo(1));
    });

    test(
      'spouse parent label uses the confirmed parent role when sex unknown',
      () {
        final FamilyTree tree = testTree(
          id: 'unknown-parent',
          people: <Person>[
            testPerson('husband', sex: PersonSex.male),
            testPerson('wife', sex: PersonSex.female),
            testPerson('wifeFather'),
          ],
          parentLinks: <ParentLink>[fatherLink('wifeFather', 'wife')],
          unions: <UnionPeriod>[testUnion('u1', 'husband', 'wife')],
        );
        expect(
          _codes(tree, 'husband', 'wifeFather'),
          contains(RelationCode.wifesFather),
        );
      },
    );

    test('unknown sibling spouse target still resolves to a clear label', () {
      final FamilyTree tree = testTree(
        id: 'unknown-brother-wife',
        people: <Person>[
          testPerson('center', sex: PersonSex.male),
          testPerson('brother', sex: PersonSex.male),
          testPerson('target'),
          testPerson('father', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('father', 'center'),
          fatherLink('father', 'brother'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'brother', 'target')],
      );
      final KinshipResolution resolution = _resolve(tree, 'center', 'target');
      expect(resolution.isUndetermined, isFalse);
      expect(resolution.provenRelationCount, greaterThanOrEqualTo(1));
    });
  });
}
