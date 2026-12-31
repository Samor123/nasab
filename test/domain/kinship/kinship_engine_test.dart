import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

const Set<RelationCode> _directAndSiblingCodes = <RelationCode>{
  RelationCode.father,
  RelationCode.mother,
  RelationCode.son,
  RelationCode.daughter,
  RelationCode.fullBrother,
  RelationCode.fullSister,
};

KinshipResolution _resolve(
  KinshipEngine engine,
  String centerId,
  String targetId,
) => engine.resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

FamilyTree _acceptedTree(FamilyTreeChange change) {
  expect(change, isA<FamilyTreeChanged>());
  return (change as FamilyTreeChanged).tree;
}

ParentLink _link(String parentId, String childId, ParentRole role) =>
    ParentLink(
      parentId: PersonId(parentId),
      childId: PersonId(childId),
      role: role,
      type: ParentLinkType.biological,
      status: ParentLinkStatus.confirmed,
    );

void main() {
  late QaFamilyDataset dataset;
  late QaFamilyTree baseSource;
  late FamilyTree base;
  late FamilyTree affinity;
  late FamilyTree unknown;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
    baseSource = dataset.treeById('base')!;
    base = domainTreeFromFixture(baseSource);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  group('K01 base expectations for direct lineage and siblings', () {
    test('passes every fixture expectation in this stage range', () {
      final KinshipEngine engine = KinshipEngine(base);
      final List<QaExpectation> supported = baseSource.expectations
          .where(
            (QaExpectation expectation) =>
                expectation.requiredMeanings.length == 1 &&
                _directAndSiblingCodes.any(
                  (RelationCode code) =>
                      code.code == expectation.requiredMeanings.single,
                ),
          )
          .toList();

      expect(supported, hasLength(6));
      for (final QaExpectation expectation in supported) {
        final KinshipResolution resolution = _resolve(
          engine,
          expectation.centerId,
          expectation.targetId,
        );
        expect(
          resolution.primaryCode.code,
          expectation.requiredMeanings.single,
          reason: '${expectation.centerId} -> ${expectation.targetId}',
        );
        expect(resolution.meanings, hasLength(1));
        expect(resolution.primary.evidence, isNotNull);
        expect(resolution.isUndetermined, isFalse);
      }
    });

    test('returns the reverse meanings when the center changes', () {
      final KinshipEngine engine = KinshipEngine(base);
      const Map<(String, String), RelationCode> expected =
          <(String, String), RelationCode>{
            ('p1', 'p3'): RelationCode.son,
            ('p2', 'p3'): RelationCode.son,
            ('p4', 'p3'): RelationCode.fullBrother,
            ('p5', 'p3'): RelationCode.fullBrother,
            ('p7', 'p3'): RelationCode.father,
            ('p8', 'p3'): RelationCode.father,
            ('p1', 'p4'): RelationCode.son,
            ('p1', 'p5'): RelationCode.daughter,
            ('p2', 'p4'): RelationCode.son,
            ('p2', 'p5'): RelationCode.daughter,
            ('p4', 'p5'): RelationCode.fullSister,
            ('p5', 'p4'): RelationCode.fullBrother,
            ('p7', 'p6'): RelationCode.mother,
            ('p8', 'p6'): RelationCode.mother,
          };

      for (final MapEntry<(String, String), RelationCode> entry
          in expected.entries) {
        expect(
          _resolve(engine, entry.key.$1, entry.key.$2).primaryCode,
          entry.value,
          reason: '${entry.key.$1} -> ${entry.key.$2}',
        );
      }
    });

    test('keeps supporting links in deterministic role order', () {
      final KinshipEngine engine = KinshipEngine(base);

      final KinshipResolution father = _resolve(engine, 'p3', 'p1');
      final DirectLineageEvidence fatherEvidence =
          father.primary.evidence! as DirectLineageEvidence;
      expect(fatherEvidence.direction, LineageDirection.targetIsParentOfCenter);
      expect(fatherEvidence.link, _link('p1', 'p3', ParentRole.father));

      final KinshipResolution son = _resolve(engine, 'p3', 'p7');
      final DirectLineageEvidence sonEvidence =
          son.primary.evidence! as DirectLineageEvidence;
      expect(sonEvidence.direction, LineageDirection.targetIsChildOfCenter);
      expect(sonEvidence.link, _link('p3', 'p7', ParentRole.father));

      final KinshipResolution sibling = _resolve(engine, 'p3', 'p4');
      final SiblingEvidence siblingEvidence =
          sibling.primary.evidence! as SiblingEvidence;
      expect(siblingEvidence.kind, SiblingKind.full);
      expect(siblingEvidence.sharedParentIds, <PersonId>[
        PersonId('p1'),
        PersonId('p2'),
      ]);
      expect(siblingEvidence.centerParentLinks, <ParentLink>[
        _link('p1', 'p3', ParentRole.father),
        _link('p2', 'p3', ParentRole.mother),
      ]);
      expect(siblingEvidence.targetParentLinks, <ParentLink>[
        _link('p1', 'p4', ParentRole.father),
        _link('p2', 'p4', ParentRole.mother),
      ]);
    });

    test('does not infer a marriage between parents of shared children', () {
      final KinshipEngine engine = KinshipEngine(base);

      expect(base.unions, hasLength(1));
      expect(base.unionsOf(PersonId('p1')), isEmpty);
      expect(base.unionsOf(PersonId('p2')), isEmpty);

      final KinshipResolution parents = _resolve(engine, 'p1', 'p2');
      expect(parents.primaryCode, RelationCode.composedPath);
      expect(parents.isUndetermined, isFalse);
      expect(parents.primary.evidence, isA<ComposedPathEvidence>());
      expect(
        parents.meanings.map((RelationMeaning meaning) => meaning.code),
        isNot(contains(RelationCode.wife)),
      );
    });

    test('is unchanged when people, links and unions are reordered', () {
      final QaFamilyTree reorderedSource = QaFamilyTree(
        id: baseSource.id,
        people: baseSource.people.reversed.toList(),
        parents: baseSource.parents.reversed.toList(),
        unions: baseSource.unions.reversed.toList(),
        expectations: baseSource.expectations,
      );
      final FamilyTree reordered = domainTreeFromFixture(reorderedSource);
      final KinshipEngine originalEngine = KinshipEngine(base);
      final KinshipEngine reorderedEngine = KinshipEngine(reordered);

      expect(reordered.parentLinks, isNot(base.parentLinks));
      expect(reordered.parentLinks.toSet(), base.parentLinks.toSet());
      expect(reordered.people, isNot(base.people));

      for (final Person center in base.people) {
        for (final Person target in base.people) {
          expect(
            reorderedEngine.resolve(centerId: center.id, targetId: target.id),
            originalEngine.resolve(centerId: center.id, targetId: target.id),
            reason: '${center.id.value} -> ${target.id.value}',
          );
        }
      }
    });
  });

  group('K03 unknown tree', () {
    test('does not guess Noor sex, sibling type or name-based links', () {
      expect(unknown.personById(PersonId('p1'))!.sex, isNull);
      final KinshipEngine engine = KinshipEngine(unknown);

      final KinshipResolution noorToSamer = _resolve(engine, 'p1', 'p2');
      expect(noorToSamer.primaryCode, RelationCode.brotherUnspecified);
      final SiblingEvidence forwardEvidence =
          noorToSamer.primary.evidence! as SiblingEvidence;
      expect(forwardEvidence.kind, SiblingKind.unspecified);
      expect(forwardEvidence.sharedParentIds, <PersonId>[PersonId('p3')]);
      expect(forwardEvidence.centerParentLinks, hasLength(1));
      expect(forwardEvidence.targetParentLinks, hasLength(1));

      // Samer is male, but Noor's sex is unknown: never say brother or sister.
      final KinshipResolution samerToNoor = _resolve(engine, 'p2', 'p1');
      expect(samerToNoor.primaryCode, RelationCode.siblingUnspecified);
      expect(samerToNoor.primaryCode, isNot(RelationCode.brotherUnspecified));
      expect(samerToNoor.primaryCode, isNot(RelationCode.sisterUnspecified));
      expect(
        (samerToNoor.primary.evidence! as SiblingEvidence).kind,
        SiblingKind.unspecified,
      );

      // p4 shares a name with p3 but has no parent links.
      expect(
        _resolve(engine, 'p1', 'p4').primaryCode,
        RelationCode.undetermined,
      );
      expect(
        _resolve(engine, 'p2', 'p4').primaryCode,
        RelationCode.undetermined,
      );
      expect(
        _resolve(engine, 'p4', 'p2').primaryCode,
        RelationCode.undetermined,
      );
      expect(
        _resolve(engine, 'p3', 'p4').primaryCode,
        RelationCode.undetermined,
      );

      // The parent link itself still resolves in the reverse direction.
      expect(_resolve(engine, 'p1', 'p3').primaryCode, RelationCode.father);
      expect(_resolve(engine, 'p2', 'p3').primaryCode, RelationCode.father);
    });

    test('adding one mother affects only that sibling pair side', () {
      FamilyTree tree = _acceptedTree(
        unknown.tryAddPerson(
          Person(id: PersonId('p5'), displayName: 'هند', sex: PersonSex.female),
        ),
      );
      tree = _acceptedTree(
        tree.tryAddParentLink(_link('p5', 'p2', ParentRole.mother)),
      );
      final KinshipEngine engine = KinshipEngine(tree);

      // Samer now has a known mother, Noor's mother is still unknown.
      final KinshipResolution noorToSamer = _resolve(engine, 'p1', 'p2');
      expect(noorToSamer.primaryCode, RelationCode.brotherUnspecified);
      final SiblingEvidence evidence =
          noorToSamer.primary.evidence! as SiblingEvidence;
      expect(evidence.kind, SiblingKind.unspecified);
      expect(evidence.centerParentLinks, hasLength(1));
      expect(evidence.targetParentLinks, hasLength(2));
      expect(evidence.sharedParentIds, <PersonId>[PersonId('p3')]);

      expect(
        _resolve(engine, 'p2', 'p1').primaryCode,
        RelationCode.siblingUnspecified,
      );
      expect(
        _resolve(engine, 'p1', 'p4').primaryCode,
        RelationCode.undetermined,
      );
      expect(
        _resolve(engine, 'p2', 'p4').primaryCode,
        RelationCode.undetermined,
      );
      expect(unknown.parentLinks, hasLength(2));
    });

    test('adding the same mother to Noor keeps her sex unknown', () {
      FamilyTree tree = _acceptedTree(
        unknown.tryAddPerson(
          Person(id: PersonId('p5'), displayName: 'هند', sex: PersonSex.female),
        ),
      );
      tree = _acceptedTree(
        tree.tryAddParentLink(_link('p5', 'p2', ParentRole.mother)),
      );
      tree = _acceptedTree(
        tree.tryAddParentLink(_link('p5', 'p1', ParentRole.mother)),
      );
      final KinshipEngine engine = KinshipEngine(tree);

      final KinshipResolution noorToSamer = _resolve(engine, 'p1', 'p2');
      expect(noorToSamer.primaryCode, RelationCode.fullBrother);
      final SiblingEvidence forward =
          noorToSamer.primary.evidence! as SiblingEvidence;
      expect(forward.kind, SiblingKind.full);
      expect(forward.sharedParentIds, <PersonId>[
        PersonId('p3'),
        PersonId('p5'),
      ]);

      final KinshipResolution samerToNoor = _resolve(engine, 'p2', 'p1');
      expect(samerToNoor.primaryCode, RelationCode.fullSiblingUnspecified);
      expect(
        samerToNoor.primaryCode,
        isNot(anyOf(RelationCode.fullBrother, RelationCode.fullSister)),
      );
      expect(
        (samerToNoor.primary.evidence! as SiblingEvidence).kind,
        SiblingKind.full,
      );
      expect(
        _resolve(engine, 'p1', 'p4').primaryCode,
        RelationCode.undetermined,
      );
      expect(_resolve(engine, 'p1', 'p5').primaryCode, RelationCode.mother);
    });
  });

  group('engine boundaries', () {
    test('same identifiers in different trees stay isolated', () {
      final KinshipResolution inBase = _resolve(
        KinshipEngine(base),
        'p1',
        'p3',
      );
      final KinshipResolution inAffinity = _resolve(
        KinshipEngine(affinity),
        'p1',
        'p3',
      );

      // base: Muhammad -> Ahmad (son). affinity: Ahmad -> Nada (sister with
      // only a shared father recorded, sex known female for the target).
      expect(inBase.primaryCode, RelationCode.son);
      expect(inAffinity.primaryCode, RelationCode.sisterUnspecified);
      expect(inBase, isNot(inAffinity));
    });

    test('rejects unknown identifiers and undetermined self relation', () {
      final KinshipEngine engine = KinshipEngine(base);

      expect(
        () => _resolve(engine, 'missing', 'p1'),
        throwsA(
          isA<ArgumentError>().having(
            (ArgumentError error) => error.name,
            'name',
            'centerId',
          ),
        ),
      );
      expect(
        () => _resolve(engine, 'p1', 'missing'),
        throwsA(
          isA<ArgumentError>().having(
            (ArgumentError error) => error.name,
            'name',
            'targetId',
          ),
        ),
      );

      final KinshipResolution self = _resolve(engine, 'p1', 'p1');
      expect(self.isUndetermined, isTrue);
      expect(self.primaryCode, RelationCode.undetermined);
      expect(self.primary.evidence, isNull);
      expect(self.meanings, hasLength(1));
    });

    test('resolutions are values and require at least one meaning', () {
      final KinshipEngine engine = KinshipEngine(base);
      final KinshipResolution first = _resolve(engine, 'p3', 'p1');
      final KinshipResolution second = _resolve(engine, 'p3', 'p1');
      final KinshipResolution other = _resolve(engine, 'p3', 'p2');

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(other));
      expect(first.centerId, PersonId('p3'));
      expect(first.targetId, PersonId('p1'));
      expect(
        () => first.meanings.add(const RelationMeaning.undetermined()),
        throwsUnsupportedError,
      );
      expect(
        () => KinshipResolution(
          centerId: PersonId('p3'),
          targetId: PersonId('p1'),
          meanings: const <RelationMeaning>[],
        ),
        throwsArgumentError,
      );
      expect(
        () => RelationMeaning.proven(
          code: RelationCode.undetermined,
          evidence: DirectLineageEvidence(
            link: _link('p1', 'p3', ParentRole.father),
            direction: LineageDirection.targetIsParentOfCenter,
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('K09 evidence retraction and foster links', () {
    late FamilyTree family;

    setUpAll(() {
      family = testTree(
        id: 'k09',
        people: <Person>[
          testPerson('child', sex: PersonSex.male, name: 'الطفل'),
          testPerson('father', sex: PersonSex.male, name: 'الأب'),
          testPerson('mother', sex: PersonSex.female, name: 'الأم'),
          testPerson('paternalUncle', sex: PersonSex.male, name: 'العم'),
          testPerson('maternalUncle', sex: PersonSex.male, name: 'الخال'),
          testPerson('gf', sex: PersonSex.male),
          testPerson('gm', sex: PersonSex.female),
          testPerson('mgf', sex: PersonSex.male),
          testPerson('mgm', sex: PersonSex.female),
        ],
        parentLinks: <ParentLink>[
          fatherLink('father', 'child'),
          motherLink('mother', 'child'),
          fatherLink('gf', 'father'),
          motherLink('gm', 'father'),
          fatherLink('gf', 'paternalUncle'),
          motherLink('gm', 'paternalUncle'),
          fatherLink('mgf', 'mother'),
          motherLink('mgm', 'mother'),
          fatherLink('mgf', 'maternalUncle'),
          motherLink('mgm', 'maternalUncle'),
        ],
      );
    });

    test(
      'separating a biological parent removes only derived paternal lineage',
      () {
        expect(
          _resolve(KinshipEngine(family), 'child', 'father').primaryCode,
          RelationCode.father,
        );
        expect(
          _resolve(KinshipEngine(family), 'child', 'paternalUncle').primaryCode,
          RelationCode.paternalUncle,
        );
        expect(
          _resolve(KinshipEngine(family), 'child', 'maternalUncle').primaryCode,
          RelationCode.maternalUncle,
        );

        final ParentLink fatherToChild = fatherLink('father', 'child');
        final FamilyTree separated = acceptedTree(
          family.tryRemoveParentLink(fatherToChild),
        );
        expect(separated.parentLinks, hasLength(family.parentLinks.length - 1));
        expect(separated.people, hasLength(family.people.length));
        expect(family.parentLinks, contains(fatherToChild));

        expect(
          _resolve(KinshipEngine(separated), 'child', 'father').isUndetermined,
          isTrue,
        );
        expect(
          _resolve(KinshipEngine(separated), 'father', 'child').isUndetermined,
          isTrue,
        );
        expect(
          _resolve(
            KinshipEngine(separated),
            'child',
            'paternalUncle',
          ).isUndetermined,
          isTrue,
        );
        // The maternal branch and direct mother relation remain untouched.
        expect(
          _resolve(KinshipEngine(separated), 'child', 'mother').primaryCode,
          RelationCode.mother,
        );
        expect(
          _resolve(
            KinshipEngine(separated),
            'child',
            'maternalUncle',
          ).primaryCode,
          RelationCode.maternalUncle,
        );
      },
    );

    test('repeating the separation with a foster link never turns care into lineage', () {
      final ParentLink fatherToChild = fatherLink('father', 'child');
      final FamilyTree separated = acceptedTree(
        family.tryRemoveParentLink(fatherToChild),
      );
      final ParentLink foster = fatherLink(
        'father',
        'child',
        type: ParentLinkType.foster,
      );
      final FamilyTree withFoster = acceptedTree(
        separated.tryAddParentLink(foster),
      );
      expect(withFoster.parentLinks, contains(foster));
      expect(foster.establishesBiologicalLineage, isFalse);
      expect(
        _resolve(KinshipEngine(withFoster), 'child', 'father').primaryCode,
        RelationCode.fosterFather,
      );
      expect(
        _resolve(KinshipEngine(withFoster), 'father', 'child').primaryCode,
        RelationCode.fosterChildMale,
      );
      expect(
        _resolve(
          KinshipEngine(withFoster),
          'child',
          'paternalUncle',
        ).isUndetermined,
        isTrue,
      );
      expect(
        _resolve(KinshipEngine(withFoster), 'child', 'mother').primaryCode,
        RelationCode.mother,
      );
      expect(
        _resolve(
          KinshipEngine(withFoster),
          'child',
          'maternalUncle',
        ).primaryCode,
        RelationCode.maternalUncle,
      );

      final FamilyTree withoutFoster = acceptedTree(
        withFoster.tryRemoveParentLink(foster),
      );
      expect(
        withoutFoster.parentLinks,
        hasLength(separated.parentLinks.length),
      );
      expect(
        _resolve(
          KinshipEngine(withoutFoster),
          'child',
          'father',
        ).isUndetermined,
        isTrue,
      );

      final FamilyTree fosterOnly = testTree(
        id: 'foster-only',
        people: <Person>[
          testPerson('fosterFather', sex: PersonSex.male),
          testPerson('child', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[
          fatherLink('fosterFather', 'child', type: ParentLinkType.foster),
        ],
      );
      expect(
        _resolve(
          KinshipEngine(fosterOnly),
          'child',
          'fosterFather',
        ).primaryCode,
        RelationCode.fosterFather,
      );
      expect(
        _resolve(
          KinshipEngine(fosterOnly),
          'fosterFather',
          'child',
        ).primaryCode,
        RelationCode.fosterChildMale,
      );
    });
  });
}
