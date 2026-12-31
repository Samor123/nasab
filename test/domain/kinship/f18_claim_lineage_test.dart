import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/domain/kinship/resolution/relation_ranker.dart';
import 'package:nasab/domain/kinship/rules/claim_sibling_bridge_index.dart';
import 'package:nasab/domain/kinship/search_limits.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_explanation_formatter.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/f18_claim_lineage_oracle.dart';
import '../../support/kinship_builders.dart';

FamilyTree _ownerTree({
  ClaimRelation relation = ClaimRelation.brotherUnspecified,
  bool forward = true,
  bool reverse = false,
  String? nullSexPersonId,
}) => testTree(
  id: 'f18-engine',
  people: <Person>[
    for (final MapEntry<String, String> entry in f18OwnerNames.entries)
      testPerson(
        entry.key,
        sex: entry.key == 'mom'
            ? PersonSex.female
            : entry.key == nullSexPersonId
            ? null
            : PersonSex.male,
        name: entry.value,
      ),
  ],
  parentLinks: <ParentLink>[
    motherLink('mom', 'me'),
    fatherLink('mgf', 'mom'),
    fatherLink('uncle', 'son'),
  ],
  claims: <RelationClaim>[
    if (forward)
      testClaim(
        'claim-1',
        subjectId: 'mgf',
        relativeId: 'uncle',
        relation: relation,
      ),
    if (reverse)
      testClaim(
        'claim-2',
        subjectId: 'uncle',
        relativeId: 'mgf',
        relation: relation,
      ),
  ],
);

FamilyTree _reversed(FamilyTree tree) => FamilyTree.fromParts(
  id: tree.id,
  name: tree.name,
  ownerId: tree.ownerId,
  people: tree.people.reversed.toList(),
  parentLinks: tree.parentLinks.reversed.toList(),
  unions: tree.unions.reversed.toList(),
  claims: tree.claims.reversed.toList(),
  duplicateSuspicions: tree.duplicateSuspicions.reversed.toList(),
);

void main() {
  final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
  final KinshipLabelFormatter english = KinshipLabelFormatter(en);

  test('F18 resolution leaves the tree, layout and perspective untouched and creates no fake identities', () {
    final FamilyTree tree = _ownerTree();
    final List<Person> peopleBefore = tree.people.toList();
    final List<ParentLink> linksBefore = tree.parentLinks.toList();
    final List<RelationClaim> claimsBefore = tree.claims.toList();
    final TreeLayout layoutBefore = TreeLayout.compute(tree);
    final PerspectiveRequest request = PerspectiveRequest(
      treeId: tree.id,
      restoreGeneration: 0,
      dataRevision: 0,
      centerId: PersonId('son'),
      requestSequence: 1,
    );
    final PerspectiveSnapshot snapshotBefore = const PerspectiveComputer()
        .compute(tree, request);
    final List<KinshipResolution> resolutionsBefore = snapshotBefore.resolutions
        .toList();

    final KinshipEngine engine = KinshipEngine(tree);
    for (final F18ClaimLineageOracleRow row in f18OwnerOracle) {
      engine.resolve(
        centerId: PersonId(row.centerId),
        targetId: PersonId(row.targetId),
      );
    }
    final KinshipResolution sonToMe = engine.resolve(
      centerId: PersonId('son'),
      targetId: PersonId('me'),
    );
    expect(sonToMe.primaryCode, RelationCode.paternalDistantCousinMale);

    expect(tree.people, peopleBefore);
    expect(tree.parentLinks, linksBefore);
    expect(tree.claims, claimsBefore);
    expect(tree.unions, isEmpty);
    expect(tree.people, hasLength(5));
    expect(tree.parentLinks, hasLength(3));
    expect(tree.claims.single.status, ClaimStatus.declared);
    final TreeLayout layoutAfter = TreeLayout.compute(tree);
    expect(layoutAfter.nodes, layoutBefore.nodes);
    expect(layoutAfter.edges, layoutBefore.edges);
    final PerspectiveSnapshot snapshotAfter = const PerspectiveComputer()
        .compute(tree, request);
    expect(snapshotAfter.resolutions.toList(), resolutionsBefore);

    final ClaimDerivedLineageEvidence evidence =
        sonToMe.primary.evidence! as ClaimDerivedLineageEvidence;
    expect(evidence, isA<RelationEvidence>());
    expect(sonToMe.primary.claims, isEmpty);
    expect(sonToMe.primary.supportingClaimIds, <ClaimId>[ClaimId('claim-1')]);
    expect(sonToMe.meanings.single.isProven, isTrue);
    expect(sonToMe.additionalRelationCount, 0);
    expect(sonToMe.explanations.single.isClaimOnly, isFalse);
    expect(sonToMe.explanations.single.isClaimDerived, isTrue);
    expect(
      const RelationRanker().priorityOf(sonToMe.primary),
      const RelationPriority(
        tier: RelationTier.blood,
        distance: 5,
        code: RelationCode.paternalDistantCousinMale,
      ),
    );
    final Set<PersonId> realIds = tree.people
        .map((Person person) => person.id)
        .toSet();
    for (final RelationExplanationStep step
        in sonToMe.explanations.single.steps) {
      expect(realIds, contains(step.fromPersonId));
      expect(realIds, contains(step.toPersonId));
      expect(step.kind, isNot(RelationExplanationStepKind.sibling));
    }
    final RelationPathHighlight highlight =
        RelationPathHighlight.forExplanation(
          layoutBefore,
          sonToMe.explanations.single,
        );
    expect(realIds.containsAll(highlight.personIds), isTrue);
    final Set<String> edgeIds = <String>{
      for (final ParentChildEdgeRoute route in layoutBefore.parentChildEdges)
        route.id.value,
      for (final UnionEdgeRoute route in layoutBefore.unionEdges)
        route.id.value,
    };
    for (final edge in highlight.edgeIds) {
      expect(edgeIds, contains(edge.value));
    }
    expect(highlight.edgeIds, hasLength(3));
  });

  test('underReview sibling claims are excluded and do not derive third-party relations', () {
    final FamilyTree tree = testTree(
      id: 'f18-under-review',
      people: <Person>[
        testPerson('me', sex: PersonSex.male, name: 'أنا'),
        testPerson('mom', sex: PersonSex.female, name: 'سارة'),
        testPerson('mgf', sex: PersonSex.male, name: 'محمد'),
        testPerson('uncle', sex: PersonSex.male, name: 'خالد'),
        testPerson('son', sex: PersonSex.male, name: 'عمر'),
        testPerson('f1', sex: PersonSex.male),
        testPerson('m1', sex: PersonSex.female),
        testPerson('f2', sex: PersonSex.male),
        testPerson('m2', sex: PersonSex.female),
      ],
      parentLinks: <ParentLink>[
        motherLink('mom', 'me'),
        fatherLink('mgf', 'mom'),
        fatherLink('uncle', 'son'),
        fatherLink('f1', 'mgf'),
        motherLink('m1', 'mgf'),
        fatherLink('f2', 'uncle'),
        motherLink('m2', 'uncle'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'claim-1',
          subjectId: 'mgf',
          relativeId: 'uncle',
          relation: ClaimRelation.fullBrother,
        ),
      ],
    );
    expect(tree.claims.single.status, ClaimStatus.underReview);
    expect(ClaimSiblingBridgeIndex.forTree(tree).bridges, isEmpty);
    final KinshipResolution thirdParty = KinshipEngine(tree)
        .resolve(centerId: PersonId('son'), targetId: PersonId('mom'));
    expect(thirdParty.isUndetermined, isTrue);
    expect(thirdParty.pendingClaims, isEmpty);
    final KinshipResolution direct = KinshipEngine(tree)
        .resolve(centerId: PersonId('mgf'), targetId: PersonId('uncle'));
    expect(direct.primaryCode, RelationCode.undetermined);
    expect(direct.pendingClaims, <RelationClaim>[tree.claims.single]);
  });

  test('verified claim whose supporting parent links were retracted stays needsConfirmation and feeds the bridge', () {
    final FamilyTree initial = testTree(
      id: 'f18-needs-confirmation',
      people: <Person>[
        testPerson('me', sex: PersonSex.male, name: 'أنا'),
        testPerson('mom', sex: PersonSex.female, name: 'سارة'),
        testPerson('mgf', sex: PersonSex.male, name: 'محمد'),
        testPerson('uncle', sex: PersonSex.male, name: 'خالد'),
        testPerson('son', sex: PersonSex.male, name: 'عمر'),
        testPerson('gf', sex: PersonSex.male, name: 'جد'),
        testPerson('gm', sex: PersonSex.female, name: 'جدة'),
      ],
      parentLinks: <ParentLink>[
        motherLink('mom', 'me'),
        fatherLink('mgf', 'mom'),
        fatherLink('uncle', 'son'),
        fatherLink('gf', 'mgf'),
        motherLink('gm', 'mgf'),
        fatherLink('gf', 'uncle'),
        motherLink('gm', 'uncle'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'claim-1',
          subjectId: 'mgf',
          relativeId: 'uncle',
          relation: ClaimRelation.fullBrother,
        ),
      ],
    );
    expect(initial.claims.single.status, ClaimStatus.verified);
    FamilyTree tree = acceptedTree(
      initial.tryRemoveParentLink(motherLink('gm', 'uncle')),
    );
    expect(tree.claims.single.status, ClaimStatus.needsConfirmation);
    tree = acceptedTree(tree.tryRemoveParentLink(fatherLink('gf', 'uncle')));
    expect(tree.claims.single.status, ClaimStatus.needsConfirmation);
    expect(ClaimSiblingBridgeIndex.forTree(tree).bridges, hasLength(1));
    final KinshipResolution resolution = KinshipEngine(tree)
        .resolve(centerId: PersonId('son'), targetId: PersonId('me'));
    expect(resolution.primaryCode, RelationCode.paternalDistantCousinMale);
    expect(
      arabic.formatResolution(resolution, tree: tree).primary,
      'ابن ابنة عمي',
    );
    expect(
      KinshipExplanationFormatter(ar)
          .describe(resolution.explanations.single, tree),
      contains('إفادة أخوة شقيقة مسجلة بين خالد ومحمد'),
    );
    expect(tree.claims.single.status, ClaimStatus.needsConfirmation);
  });

  test('unilateral reverse claim leaves the opposite direct pair undetermined but feeds third-party pairs', () {
    final FamilyTree tree = _ownerTree(forward: false, reverse: true);
    final KinshipEngine engine = KinshipEngine(tree);
    final KinshipResolution directReverse = engine.resolve(
      centerId: PersonId('uncle'),
      targetId: PersonId('mgf'),
    );
    expect(directReverse.primaryCode, RelationCode.brotherUnspecified);
    expect(directReverse.primary.evidence, isA<ClaimEvidence>());
    final KinshipResolution directForward = engine.resolve(
      centerId: PersonId('mgf'),
      targetId: PersonId('uncle'),
    );
    expect(directForward.primaryCode, RelationCode.undetermined);
    expect(directForward.isUndetermined, isTrue);
    final KinshipResolution thirdParty = engine.resolve(
      centerId: PersonId('son'),
      targetId: PersonId('me'),
    );
    expect(thirdParty.primaryCode, RelationCode.paternalDistantCousinMale);
    expect(
      arabic.formatResolution(thirdParty, tree: tree).primary,
      'ابن ابنة عمي',
    );
  });

  test('fullSister claim wording never fills an unknown target sex', () {
    final FamilyTree tree = _ownerTree(
      relation: ClaimRelation.fullSister,
      nullSexPersonId: 'uncle',
    );
    final KinshipEngine engine = KinshipEngine(tree);
    expect(tree.personById(PersonId('uncle'))!.sex, isNull);
    for (final F18UnknownSexOracleRow row in f18UnknownSexOracle.where(
      (F18UnknownSexOracleRow item) => item.nullSexPersonId == 'uncle',
    )) {
      final KinshipResolution resolution = engine.resolve(
        centerId: PersonId(row.centerId),
        targetId: PersonId(row.targetId),
      );
      expect(resolution.primaryCode, row.code, reason: row.id);
      expect(
        arabic.formatResolution(resolution, tree: tree).primary,
        row.arabic,
        reason: row.id,
      );
      expect(
        english.formatResolution(resolution, tree: tree).primary,
        row.english,
        reason: row.id,
      );
    }
  });

  test('withdrawing a bridge claim removes F18 relations and a new tree rebuilds the index', () {
    final FamilyTree tree = _ownerTree();
    final ClaimSiblingBridgeIndex oldIndex = ClaimSiblingBridgeIndex.forTree(
      tree,
    );
    expect(
      KinshipEngine(tree)
          .resolve(centerId: PersonId('son'), targetId: PersonId('me'))
          .primaryCode,
      RelationCode.paternalDistantCousinMale,
    );
    final FamilyTree withdrawn = acceptedTree(
      tree.tryWithdrawClaim(ClaimId('claim-1')),
    );
    expect(withdrawn.claims, isEmpty);
    expect(ClaimSiblingBridgeIndex.forTree(withdrawn), isNot(same(oldIndex)));
    final KinshipResolution after = KinshipEngine(withdrawn)
        .resolve(centerId: PersonId('son'), targetId: PersonId('me'));
    expect(after.isUndetermined, isTrue);
    expect(after.isComplete, isTrue);
  });

  test('reversing every input list yields equal meanings and evidence', () {
    final FamilyTree tree = _ownerTree(reverse: true);
    final FamilyTree reversed = _reversed(tree);
    for (final F18ClaimLineageOracleRow row in f18OwnerOracle) {
      final KinshipResolution forward = KinshipEngine(tree).resolve(
        centerId: PersonId(row.centerId),
        targetId: PersonId(row.targetId),
      );
      final KinshipResolution backward = KinshipEngine(reversed).resolve(
        centerId: PersonId(row.centerId),
        targetId: PersonId(row.targetId),
      );
      expect(backward, forward, reason: '${row.centerId}->${row.targetId}');
    }
  });

  test('two independent bridges can yield two ranked meanings with one shared source each', () {
    FamilyTree build({bool reverse = false}) {
      final List<Person> people = <Person>[
        testPerson('c', sex: PersonSex.male, name: 'أنا'),
        testPerson('f', sex: PersonSex.male, name: 'أبي'),
        testPerson('m', sex: PersonSex.female, name: 'أمي'),
        testPerson('b1', sex: PersonSex.female, name: 'عمة'),
        testPerson('b2', sex: PersonSex.male, name: 'خال'),
        testPerson('t', sex: PersonSex.male, name: 'الهدف'),
      ];
      final List<ParentLink> links = <ParentLink>[
        fatherLink('f', 'c'),
        motherLink('m', 'c'),
        motherLink('b1', 't'),
        fatherLink('b2', 't'),
      ];
      final List<RelationClaim> claims = <RelationClaim>[
        testClaim(
          'claim-1',
          subjectId: 'f',
          relativeId: 'b1',
          relation: ClaimRelation.sisterUnspecified,
        ),
        testClaim(
          'claim-2',
          subjectId: 'm',
          relativeId: 'b2',
          relation: ClaimRelation.brotherUnspecified,
        ),
      ];
      return testTree(
        id: 'f18-two-bridges',
        people: reverse ? people.reversed.toList() : people,
        parentLinks: reverse ? links.reversed.toList() : links,
        claims: reverse ? claims.reversed.toList() : claims,
      );
    }

    final FamilyTree tree = build();
    final KinshipResolution resolution = KinshipEngine(tree)
        .resolve(centerId: PersonId('c'), targetId: PersonId('t'));
    expect(resolution.isComplete, isTrue);
    expect(resolution.meanings, hasLength(2));
    expect(
      resolution.meanings
          .map((RelationMeaning meaning) => meaning.code)
          .toSet(),
      <RelationCode>{
        RelationCode.paternalAuntSon,
        RelationCode.maternalUncleSon,
      },
    );
    expect(resolution.additionalRelationCount, 1);
    expect(
      resolution.meanings
          .map((RelationMeaning meaning) => meaning.supportingClaimIds.single)
          .toSet(),
      <ClaimId>{ClaimId('claim-1'), ClaimId('claim-2')},
    );
    expect(resolution.explanations, hasLength(2));
    final List<String> labels = <String>[
      for (final RelationMeaning meaning in resolution.meanings)
        arabic
            .formatResolution(
              KinshipResolution(
                centerId: resolution.centerId,
                targetId: resolution.targetId,
                meanings: <RelationMeaning>[meaning],
              ),
              tree: tree,
            )
            .primary,
    ];
    expect(labels.toSet(), <String>{'ابن عمتي', 'ابن خالي'});
    final KinshipResolution reversed = KinshipEngine(build(reverse: true))
        .resolve(centerId: PersonId('c'), targetId: PersonId('t'));
    expect(reversed, resolution);
  });

  test('integration: AddRelativeSession confirmSibling unilateral claim feeds F18 without touching the stored claim', () {
    final FamilyTree base = testTree(
      id: 'f18-integration',
      people: <Person>[
        testPerson('p1', sex: PersonSex.male, name: 'أنا'),
        testPerson('p2', sex: PersonSex.male, name: 'خالد'),
        testPerson('p4', sex: PersonSex.male, name: 'عمر'),
      ],
      parentLinks: <ParentLink>[fatherLink('p2', 'p4')],
    );
    final AddRelativeSession session = AddRelativeSession(
      tree: base,
      subjectId: PersonId('p1'),
    );
    session.setRelation(AddRelativeKind.maternalUncle);
    session.setTargetMode(AddTargetMode.existingPerson);
    session.setExistingTarget(PersonId('p2'));
    final AddRelativeSaved uncle =
        session.save(latestTree: base) as AddRelativeSaved;
    expect(uncle.tree.claims.single.relation, ClaimRelation.maternalUncle);

    session.setRelation(AddRelativeKind.mother);
    session.setNewPersonName('سارة');
    final AddRelativeSaved mother =
        session.save(latestTree: uncle.tree) as AddRelativeSaved;
    expect(mother.createdPersonId, PersonId('p3'));
    final AddRelativeSiblingSuggestion suggestion =
        session.plan.siblingSuggestions.single;
    expect(suggestion.parentId, PersonId('p3'));
    expect(suggestion.relativeId, PersonId('p2'));
    final AddRelativeSaveResult confirmResult = session.confirmSibling(
      parentId: suggestion.parentId,
      relativeId: suggestion.relativeId,
      latestTree: mother.tree,
    );
    expect(confirmResult, isA<AddRelativeSaved>());
    final AddRelativeSaved confirmed = confirmResult as AddRelativeSaved;
    expect(confirmed.siblingConfirmed, isTrue);
    final FamilyTree tree = confirmed.tree;
    expect(tree.claims, hasLength(2));
    expect(
      tree.claims.every(
        (RelationClaim claim) => claim.status == ClaimStatus.declared,
      ),
      isTrue,
    );
    final RelationClaim siblingClaim = tree.claims.firstWhere(
      (RelationClaim claim) =>
          claim.subjectId == PersonId('p3') &&
          claim.relativeId == PersonId('p2'),
    );
    expect(siblingClaim.relation, ClaimRelation.brotherUnspecified);
    expect(
      tree.claimsBetween(PersonId('p2'), PersonId('p3')),
      isEmpty,
      reason: 'the stored declaration stays unilateral',
    );
    final List<ParentLink> linksBefore = tree.parentLinks.toList();
    final List<RelationClaim> claimsBefore = tree.claims.toList();
    final List<Person> peopleBefore = tree.people.toList();

    final KinshipResolution forward = KinshipEngine(tree)
        .resolve(centerId: PersonId('p1'), targetId: PersonId('p4'));
    expect(forward.primaryCode, RelationCode.maternalUncleSon);
    expect(arabic.formatResolution(forward, tree: tree).primary, 'ابن خالي');
    expect(
      english.formatResolution(forward, tree: tree).primary,
      "My maternal uncle's son",
    );
    expect(
      KinshipExplanationFormatter(ar)
          .describe(forward.explanations.single, tree),
      'أمي سارة، إفادة أخوة مسجلة بين سارة وخالد (نوع الأخوة غير محدد)، ابنه عمر. إذن عمر ابن خالي.',
    );
    final KinshipResolution reverse = KinshipEngine(tree)
        .resolve(centerId: PersonId('p4'), targetId: PersonId('p3'));
    expect(reverse.primaryCode, RelationCode.paternalAunt);
    expect(arabic.formatResolution(reverse, tree: tree).primary, 'عمتي');
    final KinshipResolution otherSide = KinshipEngine(tree)
        .resolve(centerId: PersonId('p3'), targetId: PersonId('p4'));
    expect(otherSide.primaryCode, RelationCode.brothersSon);
    expect(arabic.formatResolution(otherSide, tree: tree).primary, 'ابن أخي');
    expect(tree.parentLinks, linksBefore);
    expect(tree.claims, claimsBefore);
    expect(tree.people, peopleBefore);
    expect(siblingClaim.status, ClaimStatus.declared);
  });

  test('performance: 2000 people and 3000 claims build the bridge index once and resolve quickly', () {
    final List<Person> people = <Person>[
      for (final MapEntry<String, String> entry in f18OwnerNames.entries)
        testPerson(
          entry.key,
          sex: entry.key == 'mom' ? PersonSex.female : PersonSex.male,
          name: entry.value,
        ),
    ];
    final List<RelationClaim> claims = <RelationClaim>[
      testClaim(
        'owner-claim',
        subjectId: 'mgf',
        relativeId: 'uncle',
        relation: ClaimRelation.brotherUnspecified,
      ),
    ];
    for (int index = 0; index < 995; index++) {
      final String a = 'a$index';
      final String b = 'b$index';
      people.add(testPerson(a, sex: PersonSex.male, name: a));
      people.add(testPerson(b, sex: PersonSex.female, name: b));
      claims.addAll(<RelationClaim>[
        testClaim(
          'c${index}a',
          subjectId: a,
          relativeId: b,
          relation: ClaimRelation.brotherUnspecified,
        ),
        testClaim(
          'c${index}b',
          subjectId: b,
          relativeId: a,
          relation: ClaimRelation.brotherUnspecified,
        ),
        testClaim(
          'c${index}c',
          subjectId: a,
          relativeId: b,
          relation: ClaimRelation.fullBrother,
        ),
        if (index < 14)
          testClaim(
            'c${index}d',
            subjectId: a,
            relativeId: b,
            relation: ClaimRelation.sisterUnspecified,
          ),
      ]);
    }
    for (int index = 0; index < 5; index++) {
      people.add(testPerson('isolated$index', sex: PersonSex.male));
    }
    final FamilyTree tree = testTree(
      id: 'f18-perf-2000',
      people: people,
      parentLinks: <ParentLink>[
        motherLink('mom', 'me'),
        fatherLink('mgf', 'mom'),
        fatherLink('uncle', 'son'),
      ],
      claims: claims,
    );
    expect(tree.people, hasLength(2000));
    expect(tree.claims, hasLength(3000));

    final int buildsBefore = ClaimSiblingBridgeIndex.buildCount;
    final Stopwatch combinedWatch = Stopwatch()..start();
    final Stopwatch buildWatch = Stopwatch()..start();
    final ClaimSiblingBridgeIndex index = ClaimSiblingBridgeIndex.forTree(tree);
    buildWatch.stop();
    expect(ClaimSiblingBridgeIndex.buildCount, buildsBefore + 1);
    expect(index.bridges, hasLength(996));
    // ignore: avoid_print
    print('F18_BENCH_2000_3000_build_ms=${buildWatch.elapsedMilliseconds}');
    expect(buildWatch.elapsedMilliseconds, lessThan(20000));

    final KinshipEngine firstEngine = KinshipEngine(tree);
    final Stopwatch resolveWatch = Stopwatch()..start();
    final KinshipResolution resolution = firstEngine.resolve(
      centerId: PersonId('son'),
      targetId: PersonId('me'),
    );
    resolveWatch.stop();
    combinedWatch.stop();
    expect(resolution.isComplete, isTrue);
    expect(resolution.primaryCode, RelationCode.paternalDistantCousinMale);
    expect(
      arabic.formatResolution(resolution, tree: tree).primary,
      'ابن ابنة عمي',
    );
    // ignore: avoid_print
    print('F18_BENCH_2000_3000_resolve_ms=${resolveWatch.elapsedMilliseconds}');
    // ignore: avoid_print
    print(
      'F18_BENCH_2000_3000_build_plus_resolve_ms=${combinedWatch.elapsedMilliseconds}',
    );
    expect(resolveWatch.elapsedMilliseconds, lessThan(5000));
    expect(combinedWatch.elapsedMilliseconds, lessThan(5000));

    final int buildsAfterFirst = ClaimSiblingBridgeIndex.buildCount;
    final KinshipEngine secondEngine = KinshipEngine(tree);
    expect(
      secondEngine.resolve(centerId: PersonId('son'), targetId: PersonId('me')),
      resolution,
    );
    expect(ClaimSiblingBridgeIndex.buildCount, buildsAfterFirst);
  });

  test(
    'dense claim star under reduced limits returns incomplete without blow-up',
    () {
      final List<Person> people = <Person>[
        testPerson('c', sex: PersonSex.male, name: 'c'),
      ];
      final List<ParentLink> links = <ParentLink>[];
      final List<RelationClaim> claims = <RelationClaim>[];
      for (int index = 0; index < 200; index++) {
        final String bridge = 'b${index.toString().padLeft(3, '0')}';
        final String target = 't${index.toString().padLeft(3, '0')}';
        people.add(testPerson(bridge, sex: PersonSex.male, name: bridge));
        people.add(testPerson(target, sex: PersonSex.male, name: target));
        links.add(fatherLink(bridge, target));
        claims.add(
          testClaim(
            'claim-$index',
            subjectId: 'c',
            relativeId: bridge,
            relation: ClaimRelation.brotherUnspecified,
          ),
        );
      }
      final FamilyTree tree = testTree(
        id: 'f18-star',
        people: people,
        parentLinks: links,
        claims: claims,
      );
      final Stopwatch watch = Stopwatch()..start();
      final KinshipResolution resolution = KinshipEngine(
        tree,
        searchLimits: const KinshipSearchLimits(
          maxVisitedNodes: 40,
          maxCandidatePaths: 8,
          maxGenerations: 8,
        ),
      ).resolve(centerId: PersonId('c'), targetId: PersonId('t199'));
      watch.stop();
      expect(resolution.isComplete, isFalse);
      expect(resolution.isSearchIncomplete, isTrue);
      expect(resolution.primaryCode, RelationCode.searchIncomplete);
      // ignore: avoid_print
      print('F18_BENCH_dense_star_ms=${watch.elapsedMilliseconds}');
      expect(watch.elapsedMilliseconds, lessThan(2000));
    },
  );

  test('minimal F18 result with reduced limits stays incomplete instead of undetermined', () {
    final FamilyTree tree = _ownerTree();
    final KinshipResolution limited = KinshipEngine(
      tree,
      searchLimits: const KinshipSearchLimits(maxVisitedNodes: 6),
    ).resolve(centerId: PersonId('son'), targetId: PersonId('me'));
    expect(limited.isComplete, isFalse);
    expect(limited.primaryCode, RelationCode.searchIncomplete);
    expect(limited.isUndetermined, isFalse);
    final KinshipResolution noGeneration = KinshipEngine(
      tree,
      searchLimits: const KinshipSearchLimits(maxGenerations: 4),
    ).resolve(centerId: PersonId('son'), targetId: PersonId('me'));
    expect(noGeneration.isComplete, isFalse);
    expect(noGeneration.primaryCode, RelationCode.searchIncomplete);
  });
}
