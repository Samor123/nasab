import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/rules/claim_lineage_path_rules.dart';
import 'package:nasab/domain/kinship/search_limits.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/kinship_builders.dart';

FamilyTree _ownerTree() => testTree(
  id: 'f18-owner',
  people: <Person>[
    testPerson('me', sex: PersonSex.male, name: 'أنا'),
    testPerson('mom', sex: PersonSex.female, name: 'سارة'),
    testPerson('mgf', sex: PersonSex.male, name: 'محمد'),
    testPerson('uncle', sex: PersonSex.male, name: 'خالد'),
    testPerson('son', sex: PersonSex.male, name: 'عمر'),
  ],
  parentLinks: <ParentLink>[
    motherLink('mom', 'me'),
    fatherLink('mgf', 'mom'),
    fatherLink('uncle', 'son'),
  ],
  claims: <RelationClaim>[
    testClaim(
      'claim-1',
      subjectId: 'mgf',
      relativeId: 'uncle',
      relation: ClaimRelation.brotherUnspecified,
    ),
  ],
);

class _Shape {
  const _Shape(
    this.realAscent,
    this.realDescent, {
    this.branchSex = PersonSex.male,
    this.intermediateSex = PersonSex.female,
    this.targetSex = PersonSex.male,
  });

  final int realAscent;
  final int realDescent;
  final PersonSex? branchSex;
  final PersonSex? intermediateSex;
  final PersonSex? targetSex;
}

(String, FamilyTree) _bridgeTree(_Shape shape) {
  final List<Person> people = <Person>[
    testPerson('c', sex: PersonSex.male, name: 'c'),
  ];
  final List<ParentLink> links = <ParentLink>[];
  String current = 'c';
  for (int index = 0; index < shape.realAscent; index++) {
    final ParentRole role = index.isEven
        ? ParentRole.father
        : ParentRole.mother;
    final String parentId = 'a${index + 1}';
    people.add(
      testPerson(
        parentId,
        sex: role == ParentRole.father ? PersonSex.male : PersonSex.female,
        name: parentId,
      ),
    );
    links.add(testLink(parentId: parentId, childId: current, role: role));
    current = parentId;
  }
  final String a = current;
  people.add(testPerson('b', sex: shape.branchSex, name: 'b'));
  if (shape.realDescent == 0) {
    // Target is b itself.
  } else {
    current = 'b';
    for (int index = 0; index < shape.realDescent; index++) {
      final bool isLast = index == shape.realDescent - 1;
      final PersonSex? sex = isLast ? shape.targetSex : shape.intermediateSex;
      final String childId = 'd${index + 1}';
      people.add(testPerson(childId, sex: sex, name: childId));
      final ParentRole role = index.isEven
          ? ParentRole.father
          : ParentRole.mother;
      links.add(testLink(parentId: current, childId: childId, role: role));
      current = childId;
    }
  }
  final ClaimRelation claimRelation = switch (shape.branchSex) {
    PersonSex.male => ClaimRelation.brotherUnspecified,
    PersonSex.female => ClaimRelation.sisterUnspecified,
    null => ClaimRelation.siblingUnspecified,
  };
  final FamilyTree tree = testTree(
    id: 'shape-bridge',
    people: people,
    parentLinks: links,
    claims: <RelationClaim>[
      testClaim(
        'claim-1',
        subjectId: a,
        relativeId: 'b',
        relation: claimRelation,
      ),
    ],
  );
  final String target = shape.realDescent == 0 ? 'b' : 'd${shape.realDescent}';
  return (target, tree);
}

(String, FamilyTree) _realEquivalentTree(_Shape shape) {
  final List<Person> people = <Person>[
    testPerson('c', sex: PersonSex.male, name: 'c'),
  ];
  final List<ParentLink> links = <ParentLink>[];
  String current = 'c';
  for (int index = 0; index < shape.realAscent; index++) {
    final ParentRole role = index.isEven
        ? ParentRole.father
        : ParentRole.mother;
    final String parentId = 'a${index + 1}';
    people.add(
      testPerson(
        parentId,
        sex: role == ParentRole.father ? PersonSex.male : PersonSex.female,
        name: parentId,
      ),
    );
    links.add(testLink(parentId: parentId, childId: current, role: role));
    current = parentId;
  }
  final String a = current;
  people.add(testPerson('p', sex: PersonSex.male, name: 'p'));
  links.add(fatherLink('p', a));
  people.add(testPerson('b', sex: shape.branchSex, name: 'b'));
  links.add(fatherLink('p', 'b'));
  if (shape.realDescent != 0) {
    current = 'b';
    for (int index = 0; index < shape.realDescent; index++) {
      final bool isLast = index == shape.realDescent - 1;
      final PersonSex? sex = isLast ? shape.targetSex : shape.intermediateSex;
      final String childId = 'd${index + 1}';
      people.add(testPerson(childId, sex: sex, name: childId));
      final ParentRole role = index.isEven
          ? ParentRole.father
          : ParentRole.mother;
      links.add(testLink(parentId: current, childId: childId, role: role));
      current = childId;
    }
  }
  final FamilyTree tree = testTree(
    id: 'shape-real',
    people: people,
    parentLinks: links,
  );
  final String target = shape.realDescent == 0 ? 'b' : 'd${shape.realDescent}';
  return (target, tree);
}

void main() {
  final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
  final KinshipLabelFormatter english = KinshipLabelFormatter(en);

  test('pure rules shape (1,1) direct bridge produces no code while engine keeps the direct claim', () {
    final FamilyTree tree = _ownerTree();
    final ClaimLineagePathEvaluation direct = const ClaimLineagePathRules()
        .evaluateWithLimits(
          tree: tree,
          centerId: PersonId('mgf'),
          targetId: PersonId('uncle'),
          limits: const KinshipSearchLimits(),
        );
    expect(direct.meanings, isEmpty);
    expect(direct.isComplete, isTrue);
    final KinshipResolution resolution = KinshipEngine(tree)
        .resolve(centerId: PersonId('mgf'), targetId: PersonId('uncle'));
    expect(resolution.primaryCode, RelationCode.brotherUnspecified);
    expect(resolution.primary.evidence, isA<ClaimEvidence>());
  });

  test('bridge classification and labels match equivalent real lineage paths across ascent/descent depths and sexes', () {
    final List<_Shape> shapes = <_Shape>[];
    for (int ascent = 0; ascent <= 3; ascent++) {
      for (int descent = 0; descent <= 3; descent++) {
        if (ascent == 0 && descent == 0) continue;
        shapes.add(_Shape(ascent, descent));
        shapes.add(
          _Shape(
            ascent,
            descent,
            branchSex: null,
            intermediateSex: null,
            targetSex: null,
          ),
        );
        shapes.add(
          _Shape(
            ascent,
            descent,
            branchSex: PersonSex.female,
            intermediateSex: PersonSex.male,
            targetSex: PersonSex.female,
          ),
        );
      }
    }
    int compared = 0;
    for (final _Shape shape in shapes) {
      final (String target, FamilyTree bridgeTree) = _bridgeTree(shape);
      final (String realTarget, FamilyTree realTree) = _realEquivalentTree(
        shape,
      );
      expect(target, realTarget);
      final KinshipResolution bridgeResolution = KinshipEngine(bridgeTree)
          .resolve(centerId: PersonId('c'), targetId: PersonId(target));
      final KinshipResolution realResolution = KinshipEngine(realTree)
          .resolve(centerId: PersonId('c'), targetId: PersonId(target));
      expect(
        bridgeResolution.isComplete,
        isTrue,
        reason: '${shape.realAscent}/${shape.realDescent}',
      );
      expect(
        realResolution.isComplete,
        isTrue,
        reason: '${shape.realAscent}/${shape.realDescent}',
      );
      expect(
        bridgeResolution.primaryCode,
        realResolution.primaryCode,
        reason:
            '${shape.realAscent}/${shape.realDescent} ${shape.branchSex} ${shape.targetSex}',
      );
      expect(
        bridgeResolution.meanings,
        hasLength(1),
        reason: '${shape.realAscent}/${shape.realDescent}',
      );
      final RelationEvidence evidence = bridgeResolution.primary.evidence!;
      expect(evidence, isA<ClaimDerivedLineageEvidence>());
      final ClaimDerivedLineageEvidence claimEvidence =
          evidence as ClaimDerivedLineageEvidence;
      expect(claimEvidence.realAscentLength, shape.realAscent);
      expect(claimEvidence.realDescentLength, shape.realDescent);
      expect(bridgeResolution.primary.supportingClaimIds, <ClaimId>[
        ClaimId('claim-1'),
      ]);
      expect(bridgeResolution.primary.claims, isEmpty);
      expect(
        arabic.formatResolution(bridgeResolution, tree: bridgeTree).primary,
        arabic.formatResolution(realResolution, tree: realTree).primary,
        reason: 'ar ${shape.realAscent}/${shape.realDescent}',
      );
      expect(
        english.formatResolution(bridgeResolution, tree: bridgeTree).primary,
        english.formatResolution(realResolution, tree: realTree).primary,
        reason: 'en ${shape.realAscent}/${shape.realDescent}',
      );
      compared++;
    }
    expect(compared, 45);
  });

  test('tree-less labels compose great collateral codes and fall back to labelForCode for distant cousins', () {
    final List<_Shape> shapes = <_Shape>[
      const _Shape(2, 0), // maternal/paternal great uncle? computed (3,1)
      const _Shape(2, 1), // computed (3,2) distant cousin
    ];
    for (final _Shape shape in shapes) {
      final (String target, FamilyTree tree) = _bridgeTree(shape);
      final KinshipResolution resolution = KinshipEngine(tree)
          .resolve(centerId: PersonId('c'), targetId: PersonId(target));
      final RelationEvidence evidence = resolution.primary.evidence!;
      final RelationCode code = resolution.primaryCode;
      final String arLabel = arabic.labelForProven(code, evidence);
      final String enLabel = english.labelForProven(code, evidence);
      if (code == RelationCode.paternalGreatUncle ||
          code == RelationCode.maternalGreatUncle ||
          code == RelationCode.paternalGreatAunt ||
          code == RelationCode.maternalGreatAunt ||
          code == RelationCode.paternalGreatSiblingUnspecified ||
          code == RelationCode.maternalGreatSiblingUnspecified) {
        expect(arLabel, isNot(arabic.labelForCode(code)));
        expect(enLabel, isNot(english.labelForCode(code)));
      } else {
        expect(arLabel, arabic.labelForCode(code));
        expect(enLabel, english.labelForCode(code));
      }
    }
  });

  test(
    'search limits flag incompleteness before, at and after the F18 target',
    () {
      final FamilyTree tree = _ownerTree();
      // son -> me needs realAscent=1 + bridge + realDescent=2 => length 5.
      final ClaimLineagePathEvaluation tooSmall = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('son'),
            targetId: PersonId('me'),
            limits: const KinshipSearchLimits(maxGenerations: 4),
          );
      expect(tooSmall.meanings, isEmpty);
      expect(tooSmall.isComplete, isFalse);

      final ClaimLineagePathEvaluation exact = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('son'),
            targetId: PersonId('me'),
            limits: const KinshipSearchLimits(maxGenerations: 5),
          );
      expect(
        exact.meanings.single.code,
        RelationCode.paternalDistantCousinMale,
      );
      expect(exact.isComplete, isTrue);

      final ClaimLineagePathEvaluation larger = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('son'),
            targetId: PersonId('me'),
            limits: const KinshipSearchLimits(maxGenerations: 6),
          );
      expect(
        larger.meanings.single.code,
        RelationCode.paternalDistantCousinMale,
      );
      expect(larger.isComplete, isTrue);

      // Node budget: 7 nodes stop just before the target; 8 reach it.
      final ClaimLineagePathEvaluation nodeSmall = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('son'),
            targetId: PersonId('me'),
            limits: const KinshipSearchLimits(maxVisitedNodes: 7),
          );
      expect(nodeSmall.meanings, isEmpty);
      expect(nodeSmall.isComplete, isFalse);
      final ClaimLineagePathEvaluation nodeExact = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('son'),
            targetId: PersonId('me'),
            limits: const KinshipSearchLimits(maxVisitedNodes: 8),
          );
      expect(
        nodeExact.meanings.single.code,
        RelationCode.paternalDistantCousinMale,
      );
      expect(nodeExact.isComplete, isTrue);

      // Engine maps an incomplete empty F18 search to searchIncomplete, not
      // undetermined (baseline path search stays complete under this budget).
      final KinshipResolution engineLimited = KinshipEngine(
        tree,
        searchLimits: const KinshipSearchLimits(maxVisitedNodes: 6),
      ).resolve(centerId: PersonId('son'), targetId: PersonId('me'));
      expect(engineLimited.isComplete, isFalse);
      expect(engineLimited.primaryCode, RelationCode.searchIncomplete);
    },
  );

  test(
    'candidate path limit keeps the meaning and marks the search incomplete',
    () {
      // Two real descent paths from b to target through two parents.
      final FamilyTree tree = testTree(
        id: 'f18-multipath',
        people: <Person>[
          testPerson('c', sex: PersonSex.male, name: 'c'),
          testPerson('b', sex: PersonSex.male, name: 'b'),
          testPerson('x', sex: PersonSex.male, name: 'x'),
          testPerson('y', sex: PersonSex.female, name: 'y'),
          testPerson('t', sex: PersonSex.male, name: 't'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('b', 'x'),
          fatherLink('b', 'y'),
          fatherLink('x', 't'),
          motherLink('y', 't'),
        ],
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'c',
            relativeId: 'b',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      final ClaimLineagePathEvaluation full = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('c'),
            targetId: PersonId('t'),
            limits: const KinshipSearchLimits(),
          );
      expect(full.isComplete, isTrue);
      expect(full.meanings.single.code, RelationCode.siblingsDescendantMale);
      expect(full.meanings.single.evidenceCount, 2);

      final ClaimLineagePathEvaluation capped = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('c'),
            targetId: PersonId('t'),
            limits: const KinshipSearchLimits(maxCandidatePaths: 1),
          );
      expect(capped.isComplete, isFalse);
      expect(capped.meanings.single.code, RelationCode.siblingsDescendantMale);
      expect(capped.meanings.single.evidenceCount, 1);

      final ClaimLineagePathEvaluation exact = const ClaimLineagePathRules()
          .evaluateWithLimits(
            tree: tree,
            centerId: PersonId('c'),
            targetId: PersonId('t'),
            limits: const KinshipSearchLimits(maxCandidatePaths: 2),
          );
      expect(exact.isComplete, isTrue);
      expect(exact.meanings.single.evidenceCount, 2);
    },
  );

  test('ClaimDerivedLineageEvidence validates chains, compares deterministically and hides names', () {
    final FamilyTree tree = _ownerTree();
    final KinshipResolution resolution = KinshipEngine(tree)
        .resolve(centerId: PersonId('son'), targetId: PersonId('me'));
    final ClaimDerivedLineageEvidence evidence =
        resolution.primary.evidence! as ClaimDerivedLineageEvidence;
    expect(evidence.ascendingSteps, hasLength(1));
    expect(evidence.descendingSteps, hasLength(2));
    expect(evidence.bridgeKind, SiblingKind.unspecified);
    expect(evidence.bridgeClaimIds, <ClaimId>[ClaimId('claim-1')]);
    expect(evidence.distance, 5);
    expect(evidence.bridgeFromPersonId, PersonId('uncle'));
    expect(evidence.bridgeToPersonId, PersonId('mgf'));
    expect(
      evidence.toString(),
      isNot(
        anyOf(
          contains('أنا'),
          contains('سارة'),
          contains('محمد'),
          contains('خالد'),
          contains('عمر'),
        ),
      ),
    );
    final ClaimDerivedLineageEvidence same = ClaimDerivedLineageEvidence(
      ascendingSteps: evidence.ascendingSteps,
      bridgeFromPersonId: evidence.bridgeFromPersonId,
      bridgeToPersonId: evidence.bridgeToPersonId,
      bridge: DeclaredSiblingBridge(
        firstPersonId: evidence.bridge.firstPersonId,
        secondPersonId: evidence.bridge.secondPersonId,
        kind: evidence.bridge.kind,
        claimIds: evidence.bridge.claimIds,
      ),
      descendingSteps: evidence.descendingSteps,
    );
    expect(same, evidence);
    expect(same.hashCode, evidence.hashCode);
    expect(
      () => ClaimDerivedLineageEvidence(
        ascendingSteps: evidence.ascendingSteps,
        bridgeFromPersonId: PersonId('wrong'),
        bridgeToPersonId: evidence.bridgeToPersonId,
        bridge: evidence.bridge,
        descendingSteps: evidence.descendingSteps,
      ),
      throwsArgumentError,
    );
  });
}
