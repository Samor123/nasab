import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/search_limits.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

PerspectiveRequest _request({
  String treeId = 'base',
  int restoreGeneration = 0,
  int dataRevision = 0,
  String centerId = 'p3',
  int requestSequence = 1,
}) => PerspectiveRequest(
  treeId: FamilyTreeId(treeId),
  restoreGeneration: restoreGeneration,
  dataRevision: dataRevision,
  centerId: PersonId(centerId),
  requestSequence: requestSequence,
);

void main() {
  late FamilyTree base;

  setUpAll(() {
    base = domainTreeFromFixture(QaFamilyDataset.load().treeById('base')!);
  });

  test('PerspectiveRequest validates fields and compares every key part', () {
    final PerspectiveRequest request = _request();
    final PerspectiveRequest same = _request();

    expect(request, same);
    expect(request.hashCode, same.hashCode);
    expect(request.matches(same), isTrue);
    expect(request.matches(_request(treeId: 'other')), isFalse);
    expect(request.matches(_request(restoreGeneration: 1)), isFalse);
    expect(request.matches(_request(dataRevision: 1)), isFalse);
    expect(request.matches(_request(centerId: 'p7')), isFalse);
    expect(request.matches(_request(requestSequence: 2)), isFalse);
    expect(request.toString(), contains('base'));
    expect(request.toString(), contains('p3'));

    expect(
      () => PerspectiveRequest(
        treeId: FamilyTreeId('base'),
        restoreGeneration: -1,
        dataRevision: 0,
        centerId: PersonId('p3'),
        requestSequence: 1,
      ),
      throwsArgumentError,
    );
    expect(
      () => PerspectiveRequest(
        treeId: FamilyTreeId('base'),
        restoreGeneration: 0,
        dataRevision: -1,
        centerId: PersonId('p3'),
        requestSequence: 1,
      ),
      throwsArgumentError,
    );
    expect(
      () => PerspectiveRequest(
        treeId: FamilyTreeId('base'),
        restoreGeneration: 0,
        dataRevision: 0,
        centerId: PersonId('p3'),
        requestSequence: 0,
      ),
      throwsArgumentError,
    );
  });

  test(
    'PerspectiveComputer resolves every person for the requested center',
    () {
      const PerspectiveComputer computer = PerspectiveComputer();
      final PerspectiveRequest request = _request(centerId: 'p3');
      final PerspectiveSnapshot snapshot = computer.compute(base, request);

      expect(snapshot.request, request);
      expect(snapshot.treeId, FamilyTreeId('base'));
      expect(snapshot.restoreGeneration, 0);
      expect(snapshot.dataRevision, 0);
      expect(snapshot.centerId, PersonId('p3'));
      expect(snapshot.requestSequence, 1);
      expect(snapshot.resolutions, hasLength(base.people.length));
      expect(snapshot.targetIds, <PersonId>[
        for (int index = 1; index <= 8; index++) PersonId('p$index'),
      ]);
      expect(snapshot.isComplete, isTrue);
      expect(
        snapshot.coversAll(base.people.map((Person person) => person.id)),
        isTrue,
      );

      const Map<String, RelationCode> expected = <String, RelationCode>{
        'p1': RelationCode.father,
        'p2': RelationCode.mother,
        'p3': RelationCode.undetermined,
        'p4': RelationCode.fullBrother,
        'p5': RelationCode.fullSister,
        'p6': RelationCode.wife,
        'p7': RelationCode.son,
        'p8': RelationCode.daughter,
      };
      for (final MapEntry<String, RelationCode> entry in expected.entries) {
        final KinshipResolution? resolution = snapshot.resolutionFor(
          PersonId(entry.key),
        );
        expect(resolution, isNotNull, reason: entry.key);
        expect(resolution!.centerId, PersonId('p3'), reason: entry.key);
        expect(resolution.targetId, PersonId(entry.key));
        expect(resolution.primaryCode, entry.value, reason: entry.key);
      }

      final PerspectiveSnapshot omar = computer.compute(
        base,
        _request(centerId: 'p7', requestSequence: 2),
      );
      expect(
        omar.resolutionFor(PersonId('p3'))!.primaryCode,
        RelationCode.father,
      );
      expect(
        omar.resolutionFor(PersonId('p1'))!.primaryCode,
        RelationCode.paternalGrandfather,
      );
      expect(
        omar.resolutionFor(PersonId('p4'))!.primaryCode,
        RelationCode.paternalUncle,
      );
      expect(
        omar.resolutionFor(PersonId('p5'))!.primaryCode,
        RelationCode.paternalAunt,
      );
      expect(
        omar.resolutionFor(PersonId('p8'))!.primaryCode,
        RelationCode.fullSister,
      );
    },
  );

  test('PerspectiveComputer rejects a mismatched tree or unknown center', () {
    const PerspectiveComputer computer = PerspectiveComputer();

    expect(
      () => computer.compute(base, _request(treeId: 'affinity')),
      throwsArgumentError,
    );
    expect(
      () => computer.compute(base, _request(centerId: 'missing')),
      throwsArgumentError,
    );
    final FamilyTree empty = FamilyTree.create(
      id: FamilyTreeId('empty'),
      name: 'empty',
    );
    expect(
      () => computer.compute(empty, _request(treeId: 'empty')),
      throwsArgumentError,
    );
  });

  test('PerspectiveSnapshot validates resolutions and exact matching', () {
    final PerspectiveRequest request = _request();
    final PerspectiveSnapshot valid = const PerspectiveComputer().compute(
      base,
      request,
    );

    expect(valid.matches(_request()), isTrue);
    expect(valid.matches(_request(requestSequence: 2)), isFalse);
    expect(valid.resolutionFor(PersonId('missing')), isNull);
    expect(
      valid.coversAll(<PersonId>[PersonId('p1'), PersonId('p2')]),
      isFalse,
    );
    expect(
      () => PerspectiveSnapshot(
        request: request,
        resolutions: const <KinshipResolution>[],
      ),
      throwsArgumentError,
    );
    expect(
      () => PerspectiveSnapshot(
        request: request,
        resolutions: <KinshipResolution>[
          valid.resolutionFor(PersonId('p1'))!,
          valid.resolutionFor(PersonId('p1'))!,
        ],
      ),
      throwsArgumentError,
    );
    expect(
      () => PerspectiveSnapshot(
        request: request,
        resolutions: <KinshipResolution>[
          const PerspectiveComputer()
              .compute(base, _request(centerId: 'p7'))
              .resolutionFor(PersonId('p1'))!,
        ],
      ),
      throwsArgumentError,
    );
    expect(
      () => PerspectiveSnapshot(
        request: request,
        resolutions: <KinshipResolution>[valid.resolutionFor(PersonId('p1'))!],
      ),
      throwsArgumentError,
    );
  });

  test('PerspectiveSnapshot marks incomplete bounded searches', () {
    final FamilyTree chain = testTree(
      id: 'chain',
      people: <Person>[
        testPerson('c', sex: PersonSex.male),
        testPerson('g1', sex: PersonSex.male),
        testPerson('g2', sex: PersonSex.male),
        testPerson('g3', sex: PersonSex.male),
      ],
      parentLinks: <ParentLink>[
        fatherLink('g1', 'c'),
        fatherLink('g2', 'g1'),
        fatherLink('g3', 'g2'),
      ],
    );
    const PerspectiveComputer computer = PerspectiveComputer(
      searchLimits: KinshipSearchLimits(maxGenerations: 2),
    );
    final PerspectiveSnapshot snapshot = computer.compute(
      chain,
      _request(treeId: 'chain', centerId: 'c'),
    );

    expect(snapshot.isComplete, isFalse);
    expect(
      snapshot.resolutionFor(PersonId('g3'))!.primaryCode,
      RelationCode.searchIncomplete,
    );
    expect(
      snapshot.resolutionFor(PersonId('g1'))!.primaryCode,
      RelationCode.father,
    );
  });
}
