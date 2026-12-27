import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/search_limits.dart';

import '../../support/kinship_builders.dart';

FamilyTree _chain() => testTree(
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

FamilyTree _doublePathTree() => testTree(
  id: 'double-path',
  people: <Person>[
    testPerson('c', sex: PersonSex.male),
    testPerson('t', sex: PersonSex.male),
    testPerson('f1', sex: PersonSex.male),
    testPerson('f2', sex: PersonSex.male),
    testPerson('g1', sex: PersonSex.male),
    testPerson('g2', sex: PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    fatherLink('g1', 'f1'),
    motherLink('g2', 'f1'),
    fatherLink('g1', 'f2'),
    motherLink('g2', 'f2'),
    fatherLink('f1', 'c'),
    fatherLink('f2', 't'),
  ],
);

void main() {
  group('bounded lineage search', () {
    test('default limits resolve a deep ancestor as complete', () {
      final KinshipResolution resolution = KinshipEngine(_chain())
          .resolve(centerId: PersonId('c'), targetId: PersonId('g3'));
      expect(resolution.isComplete, isTrue);
      expect(resolution.isUndetermined, isFalse);
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primaryCode, RelationCode.paternalGreatGrandfather);
      final LineagePathEvidence evidence =
          resolution.primary.evidence! as LineagePathEvidence;
      expect(evidence.ascentLength, 3);
      expect(evidence.descentLength, 0);
    });

    test(
      'exceeding the generation limit reports incompleteness not absence',
      () {
        final FamilyTree tree = _chain();
        final KinshipEngine limited = KinshipEngine(
          tree,
          searchLimits: const KinshipSearchLimits(maxGenerations: 2),
        );
        final KinshipResolution tooFar = limited.resolve(
          centerId: PersonId('c'),
          targetId: PersonId('g3'),
        );
        expect(tooFar.isComplete, isFalse);
        expect(tooFar.isSearchIncomplete, isTrue);
        expect(tooFar.isUndetermined, isFalse);
        expect(tooFar.meanings, hasLength(1));
        expect(tooFar.primaryCode, RelationCode.searchIncomplete);
        expect(tooFar.primary.evidence, isNull);
        expect(tooFar.pendingClaims, isEmpty);

        final KinshipResolution within = limited.resolve(
          centerId: PersonId('c'),
          targetId: PersonId('g2'),
        );
        expect(within.isComplete, isTrue);
        expect(within.isUndetermined, isFalse);
        expect(within.primaryCode, RelationCode.paternalGrandfather);
        expect(within.primary.evidence, isA<LineagePathEvidence>());

        final KinshipResolution direct = limited.resolve(
          centerId: PersonId('c'),
          targetId: PersonId('g1'),
        );
        expect(direct.isComplete, isTrue);
        expect(direct.primaryCode, RelationCode.father);
        expect(direct.primary.evidence, isA<DirectLineageEvidence>());

        final KinshipResolution withOneGeneration = KinshipEngine(
          tree,
          searchLimits: const KinshipSearchLimits(maxGenerations: 1),
        ).resolve(centerId: PersonId('c'), targetId: PersonId('g1'));
        expect(withOneGeneration.isComplete, isTrue);
        expect(withOneGeneration.primaryCode, RelationCode.father);
      },
    );

    test('exhausting the node budget reports incomplete search', () {
      final KinshipResolution resolution = KinshipEngine(
        _chain(),
        searchLimits: const KinshipSearchLimits(maxVisitedNodes: 1),
      ).resolve(centerId: PersonId('c'), targetId: PersonId('g3'));
      expect(resolution.isComplete, isFalse);
      expect(resolution.isUndetermined, isFalse);
      expect(resolution.primaryCode, RelationCode.searchIncomplete);
      expect(resolution.primary.evidence, isNull);
    });

    test(
      'candidate path limit flags incompleteness while keeping proven meanings',
      () {
        final FamilyTree tree = _doublePathTree();
        final KinshipResolution full = KinshipEngine(tree)
            .resolve(centerId: PersonId('c'), targetId: PersonId('t'));
        expect(full.isComplete, isTrue);
        expect(full.primaryCode, RelationCode.paternalUncleSon);
        expect(full.primary.evidence, isA<LineagePathEvidence>());

        final KinshipResolution capped = KinshipEngine(
          tree,
          searchLimits: const KinshipSearchLimits(maxCandidatePaths: 1),
        ).resolve(centerId: PersonId('c'), targetId: PersonId('t'));
        expect(capped.isComplete, isFalse);
        expect(capped.isSearchIncomplete, isTrue);
        expect(capped.isUndetermined, isFalse);
        expect(capped.primaryCode, RelationCode.paternalUncleSon);
        expect(capped.primary.evidence, isA<LineagePathEvidence>());
        expect(capped.meanings, hasLength(1));
      },
    );

    test('searchIncomplete is a separate meaning value', () {
      const RelationMeaning incomplete = RelationMeaning.searchIncomplete();
      expect(incomplete.code, RelationCode.searchIncomplete);
      expect(incomplete.evidence, isNull);
      expect(incomplete.claims, isEmpty);
      expect(incomplete, isNot(const RelationMeaning.undetermined()));
    });
  });
}
