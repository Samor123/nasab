import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_ranker.dart';
import 'package:nasab/domain/kinship/rules/composed_path_rules.dart';
import 'package:nasab/domain/kinship/search_limits.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_explanation_formatter.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';
import 'package:nasab/shared/formatters/kinship_path_label.dart';

import '../../support/f7_composed_path_oracle.dart';
import '../../support/f7_reference_family.dart';
import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

KinshipResolution _resolve(
  FamilyTree tree,
  String centerId,
  String targetId, {
  KinshipSearchLimits limits = const KinshipSearchLimits(),
}) => KinshipEngine(
  tree,
  searchLimits: limits,
).resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

FamilyTree _replaceUnions(FamilyTree source, List<UnionPeriod> unions) =>
    FamilyTree.fromParts(
      id: source.id,
      name: source.name,
      ownerId: source.ownerId,
      people: source.people,
      parentLinks: source.parentLinks,
      unions: unions,
      claims: source.claims,
    );

FamilyTree _replaceLinks(FamilyTree source, List<ParentLink> links) =>
    FamilyTree.fromParts(
      id: source.id,
      name: source.name,
      ownerId: source.ownerId,
      people: source.people,
      parentLinks: links,
      unions: source.unions,
      claims: source.claims,
    );

FamilyTree _reversedTree(FamilyTree source) => FamilyTree.fromParts(
  id: source.id,
  name: source.name,
  ownerId: source.ownerId,
  people: source.people.reversed.toList(),
  parentLinks: source.parentLinks.reversed.toList(),
  unions: source.unions.reversed.toList(),
  claims: source.claims.reversed.toList(),
);

String _primaryLabel(
  AppLocalizations localizations,
  FamilyTree tree,
  String centerId,
  String targetId,
) {
  final KinshipLabelFormatter formatter = KinshipLabelFormatter(localizations);
  return formatter
      .formatResolution(_resolve(tree, centerId, targetId), tree: tree)
      .primary;
}

void main() {
  late QaFamilyDataset dataset;
  late Map<String, FamilyTree> trees;
  late AppLocalizations arabicLocalizations;
  late AppLocalizations englishLocalizations;
  late KinshipLabelFormatter arabic;
  late KinshipLabelFormatter english;
  late KinshipExplanationFormatter arabicExplanation;
  late KinshipExplanationFormatter englishExplanation;

  setUpAll(() {
    dataset = QaFamilyDataset.load();
    trees = <String, FamilyTree>{
      for (final QaFamilyTree source in dataset.trees)
        source.id: domainTreeFromFixture(source),
    };
    arabicLocalizations = lookupAppLocalizations(const Locale('ar'));
    englishLocalizations = lookupAppLocalizations(const Locale('en'));
    arabic = KinshipLabelFormatter(arabicLocalizations);
    english = KinshipLabelFormatter(englishLocalizations);
    arabicExplanation = KinshipExplanationFormatter(arabicLocalizations);
    englishExplanation = KinshipExplanationFormatter(englishLocalizations);
  });

  group('F7 migration oracle', () {
    test('migrates exactly the connected previously undetermined pairs', () {
      for (final F7MigrationOracle item in f7MigrationOracle) {
        final FamilyTree tree = trees[item.treeId]!;
        final KinshipResolution resolution = _resolve(
          tree,
          item.centerId,
          item.targetId,
        );
        expect(
          resolution.primaryCode,
          RelationCode.composedPath,
          reason: '${item.treeId}: ${item.centerId} -> ${item.targetId}',
        );
        expect(resolution.isComplete, isTrue);
        expect(resolution.isUndetermined, isFalse);
        expect(resolution.provenRelationCount, 1);
        expect(resolution.meanings, hasLength(1));
        expect(resolution.primary.evidence, isA<ComposedPathEvidence>());
        expect(resolution.pendingClaims, isEmpty);
      }
    });

    test('disconnected, self and single-claim pairs stay undetermined', () {
      for (final F7MigrationOracle item in f7StillUndeterminedOracle) {
        final KinshipResolution resolution = _resolve(
          trees[item.treeId]!,
          item.centerId,
          item.targetId,
        );
        expect(
          resolution.isUndetermined,
          isTrue,
          reason: '${item.treeId}: ${item.centerId} -> ${item.targetId}',
        );
        expect(resolution.primaryCode, RelationCode.undetermined);
      }
      final FamilyTree reference = f7ReferenceFamily();
      expect(_resolve(reference, 'salem', 'salem').isUndetermined, isTrue);
      expect(
        _resolve(reference, 'salem', 'salem').primaryCode,
        RelationCode.undetermined,
      );

      FamilyTree claimOnly = testTree(
        id: 'claim_only',
        people: <Person>[
          testPerson('me', sex: PersonSex.male),
          testPerson('other', sex: PersonSex.female),
        ],
      );
      claimOnly = acceptedTree(
        claimOnly.tryAddClaim(
          testClaim(
            'c1',
            subjectId: 'me',
            relativeId: 'other',
            relation: ClaimRelation.fullBrother,
          ),
        ),
      );
      expect(claimOnly.claims.single.status, ClaimStatus.underReview);
      final KinshipResolution pending = _resolve(claimOnly, 'me', 'other');
      expect(pending.isUndetermined, isTrue);
      expect(pending.pendingClaims, hasLength(1));
    });
  });

  group('F7 fallback exclusivity and claims', () {
    test(
      'all named fixture relations keep exact codes and no composed path',
      () {
        for (final QaFamilyTree source in dataset.trees) {
          final FamilyTree tree = trees[source.id]!;
          for (final QaExpectation expectation in source.expectations) {
            final KinshipResolution resolution = _resolve(
              tree,
              expectation.centerId,
              expectation.targetId,
            );
            expect(
              resolution.meanings
                  .map((RelationMeaning meaning) => meaning.code.code)
                  .toList(),
              expectation.requiredMeanings,
              reason:
                  '${source.id}: ${expectation.centerId} -> '
                  '${expectation.targetId}',
            );
            expect(
              resolution.meanings.where(
                (RelationMeaning meaning) =>
                    meaning.code == RelationCode.composedPath,
              ),
              isEmpty,
              reason:
                  '${source.id}: ${expectation.centerId} -> '
                  '${expectation.targetId}',
            );
          }
        }
      },
    );

    test(
      'a declaration-only claim does not hide a confirmed composed route',
      () {
        final FamilyTree base = trees['base']!;
        final FamilyTree claimed = acceptedTree(
          base.tryAddClaim(
            testClaim(
              'claim1',
              subjectId: 'p1',
              relativeId: 'p2',
              relation: ClaimRelation.maternalAunt,
            ),
          ),
        );
        final KinshipResolution resolution = _resolve(claimed, 'p1', 'p2');
        expect(resolution.meanings, hasLength(2));
        expect(resolution.primaryCode, RelationCode.composedPath);
        expect(resolution.primary.evidence, isA<ComposedPathEvidence>());
        expect(
          resolution.meanings.any(
            (RelationMeaning meaning) =>
                meaning.code == RelationCode.composedPath,
          ),
          isTrue,
        );
        expect(
          resolution.meanings.any(
            (RelationMeaning meaning) =>
                meaning.code == RelationCode.maternalAunt &&
                meaning.evidence is ClaimEvidence,
          ),
          isTrue,
        );
      },
    );

    test('a pending claim stays pending alongside a composed route', () {
      final FamilyTree base = trees['base']!;
      final FamilyTree claimed = acceptedTree(
        base.tryAddClaim(
          testClaim(
            'conflict1',
            subjectId: 'p1',
            relativeId: 'p2',
            relation: ClaimRelation.fullBrother,
          ),
        ),
      );
      expect(claimed.claims.single.status, ClaimStatus.underReview);
      final KinshipResolution resolution = _resolve(claimed, 'p1', 'p2');
      expect(resolution.primaryCode, RelationCode.composedPath);
      expect(resolution.pendingClaims, <dynamic>[claimed.claims.single]);
      expect(
        resolution.meanings.where(
          (RelationMeaning meaning) => meaning.code == RelationCode.fullBrother,
        ),
        isEmpty,
      );
    });
  });

  group('F7 graph, evidence and determinism', () {
    test('shared children never infer a marriage', () {
      final FamilyTree base = trees['base']!;
      final KinshipResolution resolution = _resolve(base, 'p1', 'p2');
      expect(resolution.primaryCode, RelationCode.composedPath);
      expect(
        resolution.meanings.map((RelationMeaning meaning) => meaning.code),
        isNot(contains(RelationCode.wife)),
      );
      expect(
        resolution.meanings.map((RelationMeaning meaning) => meaning.code),
        isNot(contains(RelationCode.husband)),
      );
      expect(
        resolution.meanings.map((RelationMeaning meaning) => meaning.code),
        isNot(contains(RelationCode.spouseUnspecified)),
      );
      final ComposedPathEvidence evidence =
          resolution.primary.evidence! as ComposedPathEvidence;
      expect(
        evidence.steps.every(
          (ComposedPathStep step) =>
              step.kind == ComposedPathStepKind.toChild ||
              step.kind == ComposedPathStepKind.toParent,
        ),
        isTrue,
      );
    });

    test(
      'only unions that preserve affinity titles are composed route edges',
      () {
        final FamilyTree reference = f7ReferenceFamily();
        for (final UnionState state in <UnionState>[
          UnionState.contracted,
          UnionState.revocablyDivorced,
          UnionState.waitingPeriod,
          UnionState.widowed,
        ]) {
          final FamilyTree stateTree = _replaceUnions(reference, <UnionPeriod>[
            for (final UnionPeriod union in reference.unions)
              union.id.value == 'u_ahmad_maryam'
                  ? UnionPeriod(
                      id: union.id,
                      personAId: union.personAId,
                      personBId: union.personBId,
                      state: state,
                    )
                  : union,
          ]);
          final KinshipResolution resolution = _resolve(
            stateTree,
            'salem',
            'mohamed',
          );
          expect(resolution.isUndetermined, isFalse, reason: state.name);
          expect(
            resolution.meanings.any(
              (RelationMeaning meaning) =>
                  meaning.code == RelationCode.composedPath,
            ),
            isTrue,
            reason: state.name,
          );
        }
        for (final UnionState state in <UnionState>[
          UnionState.irrevocablyDivorced,
          UnionState.unknown,
        ]) {
          final FamilyTree stateTree = _replaceUnions(reference, <UnionPeriod>[
            for (final UnionPeriod union in reference.unions)
              union.id.value == 'u_ahmad_maryam'
                  ? UnionPeriod(
                      id: union.id,
                      personAId: union.personAId,
                      personBId: union.personBId,
                      state: state,
                    )
                  : union,
          ]);
          expect(
            _resolve(stateTree, 'salem', 'mohamed').isUndetermined,
            isTrue,
            reason: state.name,
          );
        }
      },
    );

    test(
      'adoptive, foster, provisional and under-review links are ignored',
      () {
        final FamilyTree reference = f7ReferenceFamily();
        for (final (ParentLinkType type, ParentLinkStatus status)
            in <(ParentLinkType, ParentLinkStatus)>[
              (ParentLinkType.adoptive, ParentLinkStatus.confirmed),
              (ParentLinkType.foster, ParentLinkStatus.confirmed),
              (ParentLinkType.biological, ParentLinkStatus.provisional),
              (ParentLinkType.biological, ParentLinkStatus.underReview),
            ]) {
          final FamilyTree blocked = _replaceLinks(reference, <ParentLink>[
            for (final ParentLink link in reference.parentLinks)
              if (link.parentId == PersonId('mohamed') &&
                  link.childId == PersonId('ahmad'))
                ParentLink(
                  parentId: link.parentId,
                  childId: link.childId,
                  role: link.role,
                  type: type,
                  status: status,
                )
              else
                link,
          ]);
          expect(
            _resolve(blocked, 'salem', 'mohamed').isUndetermined,
            isTrue,
            reason: '$type $status',
          );
        }
      },
    );

    test(
      'duplicate current unions for the same couple do not repeat a path',
      () {
        final FamilyTree reference = f7ReferenceFamily();
        final FamilyTree duplicated = _replaceUnions(reference, <UnionPeriod>[
          ...reference.unions,
          testUnion('u_salem_hind_2', 'salem', 'hind'),
        ]);
        final FamilyTree reversedDuplicated = _replaceUnions(
          reference,
          <UnionPeriod>[
            testUnion('u_salem_hind_2', 'salem', 'hind'),
            ...reference.unions,
          ],
        );
        final KinshipResolution first = _resolve(
          duplicated,
          'salem',
          'mohamed',
        );
        final KinshipResolution second = _resolve(
          reversedDuplicated,
          'salem',
          'mohamed',
        );
        expect(first.primaryCode, RelationCode.composedPath);
        expect(first, second);
        final ComposedPathEvidence evidence =
            first.primary.evidence! as ComposedPathEvidence;
        expect(evidence.steps, hasLength(4));
        expect(evidence.steps.first.kind, ComposedPathStepKind.spouse);
        expect(evidence.steps.first.union!.id, UnionId('u_salem_hind'));
      },
    );

    test('input order never changes route, evidence or label', () {
      final FamilyTree reference = f7ReferenceFamily();
      final FamilyTree reversed = _reversedTree(reference);
      for (final String target in <String>[
        'mohamed',
        'fatima',
        'son',
        'maryam',
        'ahmad',
      ]) {
        final KinshipResolution forward = _resolve(reference, 'salem', target);
        final KinshipResolution backward = _resolve(reversed, 'salem', target);
        expect(forward, backward, reason: target);
        expect(
          arabic.formatResolution(forward, tree: reference).primary,
          arabic.formatResolution(backward, tree: reversed).primary,
          reason: target,
        );
        expect(
          english.formatResolution(forward, tree: reference).primary,
          english.formatResolution(backward, tree: reversed).primary,
          reason: target,
        );
      }
    });

    test('cycles and multiple paths keep a simple deterministic route', () {
      final FamilyTree affinity = trees['affinity']!;
      final KinshipResolution resolution = _resolve(affinity, 'p6', 'p7');
      expect(resolution.primaryCode, RelationCode.composedPath);
      final ComposedPathEvidence evidence =
          resolution.primary.evidence! as ComposedPathEvidence;
      final List<PersonId> visited = <PersonId>[
        evidence.steps.first.fromPersonId,
        for (final ComposedPathStep step in evidence.steps) step.toPersonId,
      ];
      expect(visited.toSet(), hasLength(visited.length));
      expect(evidence.centerId, PersonId('p6'));
      expect(evidence.targetId, PersonId('p7'));
      for (int index = 1; index < evidence.steps.length; index++) {
        expect(
          evidence.steps[index].fromPersonId,
          evidence.steps[index - 1].toPersonId,
        );
      }
      expect(evidence.steps.length, lessThanOrEqualTo(4));
    });

    test('claims are never used as intermediate composed route edges', () {
      FamilyTree tree = testTree(
        id: 'claim_not_edge',
        people: <Person>[
          testPerson('center', sex: PersonSex.male),
          testPerson('bridge', sex: PersonSex.male),
          testPerson('target', sex: PersonSex.male),
        ],
        parentLinks: <ParentLink>[fatherLink('bridge', 'target')],
      );
      tree = acceptedTree(
        tree.tryAddClaim(
          testClaim(
            'c1',
            subjectId: 'center',
            relativeId: 'bridge',
            relation: ClaimRelation.maternalUncle,
          ),
        ),
      );
      final KinshipResolution resolution = _resolve(tree, 'center', 'target');
      expect(resolution.isUndetermined, isTrue);
      expect(resolution.primaryCode, RelationCode.undetermined);
    });

    test('evidence compares canonically and ranks in the composed tier', () {
      final FamilyTree reference = f7ReferenceFamily();
      final ComposedPathEvidence evidence =
          _resolve(reference, 'salem', 'mohamed').primary.evidence!
              as ComposedPathEvidence;
      final RelationMeaning meaning = RelationMeaning.proven(
        code: RelationCode.composedPath,
        evidence: evidence,
      );
      expect(
        const RelationRanker().priorityOf(meaning).tier,
        RelationTier.composed,
      );
      expect(compareRelationEvidence(evidence, evidence), 0);
      expect(evidence.toString(), contains('salem'));
      expect(evidence.toString(), contains('mohamed'));
      expect(evidence.toString(), isNot(contains('سالم')));
      expect(evidence.toString(), isNot(contains('محمد')));
      expect(
        () => RelationMeaning.proven(
          code: RelationCode.composedPath,
          evidence: DirectLineageEvidence(
            link: fatherLink('salem', 'mohamed'),
            direction: LineageDirection.targetIsParentOfCenter,
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('F7 search limits and cache', () {
    test(
      'tiny visited limits return incomplete, target level returns path',
      () {
        final FamilyTree reference = f7ReferenceFamily();
        final KinshipResolution tooSmall = _resolve(
          reference,
          'salem',
          'mohamed',
          limits: const KinshipSearchLimits(maxComposedVisitedNodes: 5),
        );
        expect(tooSmall.isComplete, isFalse);
        expect(tooSmall.isSearchIncomplete, isTrue);
        expect(tooSmall.primaryCode, RelationCode.searchIncomplete);
        expect(tooSmall.isUndetermined, isFalse);

        final KinshipResolution enough = _resolve(
          reference,
          'salem',
          'mohamed',
          limits: const KinshipSearchLimits(maxComposedVisitedNodes: 6),
        );
        expect(enough.primaryCode, RelationCode.composedPath);
        expect(enough.provenRelationCount, 1);

        final KinshipResolution named = _resolve(
          reference,
          'salem',
          'hind',
          limits: const KinshipSearchLimits(maxComposedVisitedNodes: 1),
        );
        expect(named.primaryCode, RelationCode.wife);
        expect(named.isComplete, isTrue);
        expect(named.additionalRelationCount, 0);
      },
    );

    test('path-length limit separates incomplete from undetermined', () {
      const KinshipSearchLimits defaults = KinshipSearchLimits();
      expect(defaults.maxComposedVisitedNodes, 20000);
      expect(defaults.maxComposedPathLength, 10000);
      final FamilyTree reference = f7ReferenceFamily();
      final KinshipResolution tooShort = _resolve(
        reference,
        'salem',
        'mohamed',
        limits: const KinshipSearchLimits(maxComposedPathLength: 4),
      );
      expect(tooShort.primaryCode, RelationCode.searchIncomplete);
      expect(tooShort.isComplete, isFalse);

      final KinshipResolution exact = _resolve(
        reference,
        'salem',
        'mohamed',
        limits: const KinshipSearchLimits(maxComposedPathLength: 5),
      );
      expect(exact.primaryCode, RelationCode.composedPath);

      final KinshipResolution exhausted = _resolve(
        reference,
        'salem',
        'son',
        limits: const KinshipSearchLimits(maxComposedVisitedNodes: 3),
      );
      expect(exhausted.primaryCode, RelationCode.searchIncomplete);
    });

    test(
      'lineage incompleteness still allows non-canonical composed route',
      () {
        final FamilyTree tree = testTree(
          id: 'lineage_incomplete_composed',
          people: <Person>[
            testPerson('center', sex: PersonSex.male),
            testPerson('parent', sex: PersonSex.male),
            testPerson('grandparent', sex: PersonSex.male),
            testPerson('coParent', sex: PersonSex.female),
            testPerson('child', sex: PersonSex.male),
          ],
          parentLinks: <ParentLink>[
            fatherLink('parent', 'center'),
            fatherLink('grandparent', 'parent'),
            fatherLink('center', 'child'),
            motherLink('coParent', 'child'),
          ],
        );
        final KinshipResolution resolution = _resolve(
          tree,
          'center',
          'coParent',
          limits: const KinshipSearchLimits(maxGenerations: 1),
        );
        expect(resolution.primaryCode, RelationCode.composedPath);
        expect(resolution.isComplete, isFalse);
        expect(resolution.primary.evidence, isA<ComposedPathEvidence>());

        final FamilyTree isolated = testTree(
          id: 'isolated_visit_limit',
          people: <Person>[
            testPerson('root', sex: PersonSex.male),
            testPerson('isolated', sex: PersonSex.female),
          ],
        );
        final KinshipResolution bounded = _resolve(
          isolated,
          'root',
          'isolated',
          limits: const KinshipSearchLimits(maxVisitedNodes: 1),
        );
        expect(bounded.primaryCode, RelationCode.searchIncomplete);
        expect(bounded.isComplete, isFalse);
      },
    );

    test('one center BFS is reused and named targets build none', () {
      final FamilyTree reference = f7ReferenceFamily();
      final KinshipEngine namedOnly = KinshipEngine(reference);
      expect(
        namedOnly
            .resolve(centerId: PersonId('salem'), targetId: PersonId('hind'))
            .primaryCode,
        RelationCode.wife,
      );
      expect(namedOnly.composedSearchBuildCount, 0);

      final KinshipEngine engine = KinshipEngine(reference);
      for (final String target in <String>[
        'mohamed',
        'fatima',
        'ahmad',
        'maryam',
        'parentsFather',
      ]) {
        expect(
          engine
              .resolve(centerId: PersonId('salem'), targetId: PersonId(target))
              .isUndetermined,
          isFalse,
        );
      }
      expect(engine.composedSearchBuildCount, 1);

      engine.resolve(centerId: PersonId('hind'), targetId: PersonId('fatima'));
      expect(engine.composedSearchBuildCount, 2);

      engine.resolve(
        centerId: PersonId('salem'),
        targetId: PersonId('mohamed'),
      );
      expect(engine.composedSearchBuildCount, 3);
    });

    test('adjacency cache follows tree identity, not tree id', () {
      ComposedPathRules.resetDebugAdjacencyBuildCount();
      final FamilyTree first = f7ReferenceFamily();
      const ComposedPathRules rules = ComposedPathRules();
      const KinshipSearchLimits limits = KinshipSearchLimits();
      final ComposedPathSearch searchFirst = rules.search(
        tree: first,
        centerId: PersonId('salem'),
        limits: limits,
      );
      expect(searchFirst.evidenceFor(PersonId('mohamed')), isNotNull);
      expect(ComposedPathRules.debugAdjacencyBuildCount, 1);
      rules.search(tree: first, centerId: PersonId('ahmad'), limits: limits);
      expect(ComposedPathRules.debugAdjacencyBuildCount, 1);

      final FamilyTree sameIdCopy = _replaceUnions(
        first,
        List<UnionPeriod>.of(first.unions),
      );
      expect(sameIdCopy.id, first.id);
      expect(identical(sameIdCopy, first), isFalse);
      rules.search(
        tree: sameIdCopy,
        centerId: PersonId('salem'),
        limits: limits,
      );
      expect(ComposedPathRules.debugAdjacencyBuildCount, 2);
    });

    test('editing, undoing and replacing trees rebuilds routes', () {
      final FamilyTree reference = f7ReferenceFamily();
      expect(
        _resolve(reference, 'salem', 'mohamed').primaryCode,
        RelationCode.composedPath,
      );

      final FamilyTree edited = acceptedTree(
        reference.tryRemoveParentLink(fatherLink('mohamed', 'ahmad')),
      );
      expect(edited.id, reference.id);
      expect(identical(edited, reference), isFalse);
      final KinshipResolution afterEdit = _resolve(edited, 'salem', 'mohamed');
      expect(afterEdit.isUndetermined, isTrue);

      expect(
        _resolve(reference, 'salem', 'mohamed').primaryCode,
        RelationCode.composedPath,
      );
      final FamilyTree restored = FamilyTree.fromParts(
        id: reference.id,
        name: reference.name,
        ownerId: reference.ownerId,
        people: reference.people,
        parentLinks: reference.parentLinks,
        unions: reference.unions,
      );
      expect(
        _resolve(restored, 'salem', 'mohamed').primaryCode,
        RelationCode.composedPath,
      );
    });
  });

  group('F7 labels and explanation', () {
    test('reference family labels and explanations match literally', () {
      final FamilyTree tree = f7ReferenceFamily();
      final KinshipResolution father = _resolve(tree, 'salem', 'mohamed');
      final String arLabel = arabic
          .formatResolution(father, tree: tree)
          .primary;
      expect(arLabel, 'والد زوج أخت زوجتي');
      expect(
        arabicExplanation.describe(father.explanations.single, tree),
        'زوجتي هند، أختها الشقيقة مريم، زوجها أحمد، أبوه محمد. '
        'إذن محمد والد زوج أخت زوجتي.',
      );
      final String enLabel = english
          .formatResolution(father, tree: tree)
          .primary;
      expect(enLabel, 'father of husband of sister of my wife');
      expect(
        KinshipPathLabelFormatter(arabicLocalizations)
            .labelForExplanation(father.explanations.single, tree),
        arLabel,
      );
      expect(
        englishExplanation.describe(father.explanations.single, tree),
        'My wife هند, her sister (full) مريم, her husband أحمد, '
        'his father محمد. So محمد is father of husband of sister of my wife.',
      );
      expect(
        arabic
            .formatResolution(_resolve(tree, 'salem', 'fatima'), tree: tree)
            .primary,
        'والدة زوج أخت زوجتي',
      );
      expect(
        arabic
            .formatResolution(
              _resolve(tree, 'salem', 'grandfather'),
              tree: tree,
            )
            .primary,
        'والد والد زوج أخت زوجتي',
      );
    });

    test('owner son shorter path with mother link and longer without it', () {
      final FamilyTree withMother = f7ReferenceFamily(sonHasMotherLink: true);
      final FamilyTree withoutMother = f7ReferenceFamily();
      final KinshipResolution shorter = _resolve(withMother, 'salem', 'son');
      final KinshipResolution longer = _resolve(withoutMother, 'salem', 'son');
      expect(
        arabic.formatResolution(shorter, tree: withMother).primary,
        'ابن أخت زوجتي',
      );
      expect(
        arabic.formatResolution(longer, tree: withoutMother).primary,
        'ابن زوج أخت زوجتي',
      );
      expect(
        english.formatResolution(shorter, tree: withMother).primary,
        'son of sister of my wife',
      );
      expect(
        english.formatResolution(longer, tree: withoutMother).primary,
        'son of husband of sister of my wife',
      );
      expect(
        (shorter.primary.evidence! as ComposedPathEvidence).steps,
        hasLength(3),
      );
      expect(
        (longer.primary.evidence! as ComposedPathEvidence).steps,
        hasLength(4),
      );
    });

    test('composed dictionary group is other relations and label fallback', () {
      expect(
        KinshipLabelFormatter.dictionaryGroups[RelationCode.composedPath],
        KinshipDictionaryGroup.otherRelations,
      );
      expect(arabic.labelForCode(RelationCode.composedPath), 'صلة مركّبة');
      expect(
        english.labelForCode(RelationCode.composedPath),
        'Composed relation',
      );
    });

    test('unknown sex uses explicit alternatives without guessing', () {
      FamilyTree tree = acceptedTree(
        f7ReferenceFamily(sonHasMotherLink: true)
            .tryUpdatePerson(testPerson('son', name: 'نور')),
      );
      final KinshipResolution resolution = _resolve(tree, 'salem', 'son');
      expect(
        arabic.formatResolution(resolution, tree: tree).primary,
        'ابن أو ابنة أخت زوجتي',
      );
      expect(
        english.formatResolution(resolution, tree: tree).primary,
        'son or daughter of sister of my wife',
      );
      expect(
        arabicExplanation.describe(resolution.explanations.single, tree),
        contains('ابنها أو ابنتها'),
      );
      tree = acceptedTree(
        f7ReferenceFamily().tryUpdatePerson(
          testPerson('parentsFather', name: 'نور'),
        ),
      );
      expect(
        _primaryLabel(arabicLocalizations, tree, 'salem', 'parentsFather'),
        isNot(contains('جدي')),
      );
    });
  });
}
