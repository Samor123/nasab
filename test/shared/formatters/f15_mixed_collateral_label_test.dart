import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_explanation_formatter.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';
import 'package:nasab/shared/formatters/kinship_path_label.dart';

import '../../support/f15_mixed_collateral_oracle.dart';
import '../../support/kinship_builders.dart';

class _BuiltCase {
  const _BuiltCase(this.tree, this.centerId, this.targetId);

  final FamilyTree tree;
  final PersonId centerId;
  final PersonId targetId;
}

_BuiltCase _buildCase(
  F15MixedCollateralOracleCase oracle, {
  Map<String, String> names = const <String, String>{},
}) {
  final List<Person> people = <Person>[
    testPerson('c', sex: PersonSex.male, name: names['c'] ?? 'c'),
  ];
  final List<ParentLink> links = <ParentLink>[];
  String currentId = 'c';
  for (int index = 0; index < oracle.ascentRoles.length; index++) {
    final ParentRole role = oracle.ascentRoles[index];
    final String parentId = 'p${index + 1}';
    final String? parentName = names[parentId];
    people.add(
      testPerson(
        parentId,
        sex: role == ParentRole.father ? PersonSex.male : PersonSex.female,
        name: parentName ?? parentId,
      ),
    );
    links.add(testLink(parentId: parentId, childId: currentId, role: role));
    currentId = parentId;
  }
  for (int index = 0; index < oracle.descentSexes.length; index++) {
    final PersonSex? sex = oracle.descentSexes[index];
    final String childId = 'd${index + 1}';
    final String? childName = names[childId];
    people.add(testPerson(childId, sex: sex, name: childName ?? childId));
    final ParentRole role = switch (people
        .firstWhere((Person person) => person.id == PersonId(currentId))
        .sex) {
      PersonSex.male => ParentRole.father,
      PersonSex.female => ParentRole.mother,
      null => ParentRole.father,
    };
    links.add(testLink(parentId: currentId, childId: childId, role: role));
    currentId = childId;
  }
  final FamilyTree tree = testTree(
    id: oracle.id,
    people: people,
    parentLinks: links,
  );
  return _BuiltCase(
    tree,
    PersonId('c'),
    PersonId('d${oracle.descentSexes.length}'),
  );
}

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

String _joinAlternatives(List<String> alternatives, {required bool arabic}) =>
    alternatives.join(arabic ? ' أو ' : ' or ');

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;
  late KinshipLabelFormatter arabic;
  late KinshipLabelFormatter english;
  late KinshipPathLabelFormatter arabicPath;
  late KinshipPathLabelFormatter englishPath;

  setUpAll(() {
    ar = lookupAppLocalizations(const Locale('ar'));
    en = lookupAppLocalizations(const Locale('en'));
    arabic = KinshipLabelFormatter(ar);
    english = KinshipLabelFormatter(en);
    arabicPath = KinshipPathLabelFormatter(ar);
    englishPath = KinshipPathLabelFormatter(en);
  });

  test('F15 oracle: mixed collateral labels and paths match every literal row in Arabic and English', () {
    for (final F15MixedCollateralOracleCase oracle
        in f15MixedCollateralOracle) {
      final _BuiltCase built = _buildCase(oracle);
      final KinshipResolution resolution = KinshipEngine(built.tree)
          .resolve(centerId: built.centerId, targetId: built.targetId);
      expect(resolution.primaryCode, oracle.code, reason: '${oracle.id} code');
      expect(resolution.meanings, hasLength(1), reason: oracle.id);
      expect(
        arabic.formatResolution(resolution, tree: built.tree).primary,
        oracle.arabic,
        reason: '${oracle.id} ar card',
      );
      expect(
        english.formatResolution(resolution, tree: built.tree).primary,
        oracle.english,
        reason: '${oracle.id} en card',
      );
      expect(
        arabicPath.labelForExplanation(
          resolution.explanations.single,
          built.tree,
        ),
        oracle.arabic,
        reason: '${oracle.id} ar path',
      );
      expect(
        englishPath.labelForExplanation(
          resolution.explanations.single,
          built.tree,
        ),
        oracle.english,
        reason: '${oracle.id} en path',
      );

      // Reversing every input list must never change the code or wording.
      final FamilyTree reversed = _reversed(built.tree);
      final KinshipResolution reversedResolution = KinshipEngine(reversed)
          .resolve(centerId: built.centerId, targetId: built.targetId);
      expect(
        reversedResolution.primaryCode,
        oracle.code,
        reason: '${oracle.id} reversed code',
      );
      expect(
        arabic.formatResolution(reversedResolution, tree: reversed).primary,
        oracle.arabic,
        reason: '${oracle.id} reversed ar',
      );
      expect(
        english.formatResolution(reversedResolution, tree: reversed).primary,
        oracle.english,
        reason: '${oracle.id} reversed en',
      );
    }
  });

  test('F15 oracle: tree-less great uncle/aunt labels compose while distant cousins fall back to labelForCode', () {
    for (final F15MixedCollateralOracleCase oracle in f15TreeNullOracle) {
      final _BuiltCase built = _buildCase(oracle);
      final KinshipResolution resolution = KinshipEngine(built.tree)
          .resolve(centerId: built.centerId, targetId: built.targetId);
      expect(resolution.primaryCode, oracle.code, reason: '${oracle.id} code');
      final RelationEvidence? evidence = resolution.primary.evidence;
      expect(evidence, isA<LineagePathEvidence>(), reason: oracle.id);
      expect(
        arabic.labelForProven(oracle.code, evidence),
        oracle.arabic,
        reason: '${oracle.id} ar',
      );
      expect(
        english.labelForProven(oracle.code, evidence),
        oracle.english,
        reason: '${oracle.id} en',
      );
      if (oracle.id == 'tree-null-distant-cousin-fallback') {
        expect(
          arabic.labelForProven(oracle.code, evidence),
          arabic.labelForCode(oracle.code),
        );
        expect(
          english.labelForProven(oracle.code, evidence),
          english.labelForCode(oracle.code),
        );
      }
    }
  });

  test('F15 owner sample: card, explanation and path agree on خالة أبي while the code stays paternalGreatAunt', () {
    final F15MixedCollateralOracleCase owner = f15MixedCollateralOracle.first;
    final _BuiltCase built = _buildCase(
      owner,
      names: const <String, String>{
        'c': 'أنا',
        'p1': 'أبي',
        'p2': 'جدتي',
        'p3': 'أبو الجدة',
        'd1': 'سعاد',
      },
    );
    final KinshipResolution resolution = KinshipEngine(built.tree)
        .resolve(centerId: built.centerId, targetId: built.targetId);
    expect(resolution.primaryCode, RelationCode.paternalGreatAunt);
    expect(resolution.additionalRelationCount, 0);
    final KinshipDisplayLabel label = arabic.formatResolution(
      resolution,
      tree: built.tree,
    );
    expect(label.primary, 'خالة أبي');
    expect(label.allLabels, <String>['خالة أبي']);
    expect(label.additionalBadge, isNull);
    final String sentence = KinshipExplanationFormatter(ar)
        .describe(resolution.explanations.single, built.tree);
    expect(sentence, endsWith('إذن سعاد خالة أبي.'));
    expect(sentence, isNot(contains('أحد أسلافي')));
    expect(
      arabicPath.labelForExplanation(
        resolution.explanations.single,
        built.tree,
      ),
      'خالة أبي',
    );
    final String englishSentence = KinshipExplanationFormatter(en)
        .describe(resolution.explanations.single, built.tree);
    expect(englishSentence, endsWith('So سعاد is maternal aunt of my father.'));
  });

  test('F15 reverse sample is computed from a new inverted path and keeps the 0022 card label', () {
    final F15MixedCollateralOracleCase owner = f15MixedCollateralOracle.first;
    final _BuiltCase built = _buildCase(
      owner,
      names: const <String, String>{
        'c': 'أنا',
        'p1': 'أبي',
        'p2': 'جدتي',
        'p3': 'أبو الجدة',
        'd1': 'سعاد',
      },
    );
    final KinshipResolution reverse = KinshipEngine(built.tree)
        .resolve(centerId: built.targetId, targetId: built.centerId);
    expect(reverse.primaryCode, RelationCode.siblingsDescendantMale);
    expect(reverse.additionalRelationCount, 0);
    expect(
      arabic.formatResolution(reverse, tree: built.tree).primary,
      f15ReverseOwnerArabic,
    );
    expect(
      english.formatResolution(reverse, tree: built.tree).primary,
      f15ReverseOwnerEnglish,
    );
    final String sentence = KinshipExplanationFormatter(ar)
        .describe(reverse.explanations.single, built.tree);
    expect(sentence, endsWith('إذن أنا حفيد أحد إخوتي.'));
    expect(sentence, isNot(contains('ابن ابن أختي')));
    expect(
      arabicPath.labelForExplanation(reverse.explanations.single, built.tree),
      isNot('حفيد أحد إخوتي'),
      reason: 'the role-by-role explanation path still shows the exact roles',
    );
  });

  test('F15 multiple evidences of one code keep deterministic card wording and render each path with its own phrase', () {
    FamilyTree build({required bool reverse}) {
      final List<Person> people = <Person>[
        testPerson('c', sex: PersonSex.male, name: 'أنا'),
        testPerson('f', sex: PersonSex.male, name: 'أبي'),
        testPerson('pgf', sex: PersonSex.male, name: 'جدي'),
        testPerson('pgm', sex: PersonSex.female, name: 'جدتي'),
        testPerson('g1', sex: PersonSex.male, name: 'أبو الجد'),
        testPerson('x', sex: PersonSex.female, name: 'زوجة أبي الجد'),
        testPerson('y', sex: PersonSex.male, name: 'أبو الجدة'),
        testPerson('g3', sex: PersonSex.female, name: 'أم الجدة'),
        testPerson('t', sex: PersonSex.female, name: 'سعاد'),
      ];
      final List<ParentLink> links = <ParentLink>[
        fatherLink('f', 'c'),
        fatherLink('pgf', 'f'),
        motherLink('pgm', 'f'),
        fatherLink('g1', 'pgf'),
        motherLink('x', 'pgf'),
        fatherLink('y', 'pgm'),
        motherLink('g3', 'pgm'),
        fatherLink('g1', 't'),
        motherLink('g3', 't'),
      ];
      return testTree(
        id: 'f15-multi-evidence',
        people: reverse ? people.reversed.toList() : people,
        parentLinks: reverse ? links.reversed.toList() : links,
      );
    }

    final FamilyTree tree = build(reverse: false);
    final KinshipResolution resolution = KinshipEngine(tree)
        .resolve(centerId: PersonId('c'), targetId: PersonId('t'));
    expect(resolution.meanings, hasLength(1));
    expect(resolution.primaryCode, RelationCode.paternalGreatAunt);
    expect(resolution.additionalRelationCount, 0);
    final RelationMeaning meaning = resolution.primary;
    expect(meaning.evidenceCount, 2);
    expect(resolution.explanations, hasLength(2));
    expect(
      resolution.explanations
          .map(
            (RelationExplanation explanation) => arabic.labelForProven(
              explanation.code,
              explanation.evidence,
              tree: tree,
            ),
          )
          .toSet(),
      <String>{'عمة أبي', 'خالة أبي'},
    );
    final List<String> sentences = <String>[
      for (final RelationExplanation explanation in resolution.explanations)
        KinshipExplanationFormatter(ar).describe(explanation, tree),
    ];
    expect(sentences, hasLength(2));
    expect(
      sentences.any((String text) => text.endsWith('إذن سعاد عمة أبي.')),
      isTrue,
    );
    expect(
      sentences.any((String text) => text.endsWith('إذن سعاد خالة أبي.')),
      isTrue,
    );
    final String primaryCard = arabic
        .formatResolution(resolution, tree: tree)
        .primary;
    expect(primaryCard, anyOf('عمة أبي', 'خالة أبي'));

    final FamilyTree reversed = build(reverse: true);
    final KinshipResolution reversedResolution = KinshipEngine(reversed)
        .resolve(centerId: PersonId('c'), targetId: PersonId('t'));
    expect(reversedResolution, resolution);
    expect(
      arabic.formatResolution(reversedResolution, tree: reversed).primary,
      primaryCard,
    );
  });

  test('F15 unknown genders are distributed onto every alternative without pronouns or slash forms', () {
    final F15MixedCollateralOracleCase unknownBranchCase =
        f15MixedCollateralOracle.firstWhere(
          (F15MixedCollateralOracleCase item) =>
              item.id == 'distant-unknown-branch-male',
        );
    final _BuiltCase built = _buildCase(unknownBranchCase);
    final KinshipResolution resolution = KinshipEngine(built.tree)
        .resolve(centerId: built.centerId, targetId: built.targetId);
    expect(
      arabic.formatResolution(resolution, tree: built.tree).primary,
      'ابن خال أبي أو ابن خالة أبي',
    );
    expect(
      arabic.formatResolution(resolution, tree: built.tree).primary,
      isNot('ابن خال أبي أو خالة أبي'),
    );
    for (final F15MixedCollateralOracleCase oracle
        in f15MixedCollateralOracle.where(
          (F15MixedCollateralOracleCase item) =>
              item.descentSexes.contains(null),
        )) {
      final _BuiltCase unknownBuilt = _buildCase(oracle);
      final KinshipResolution unknownResolution =
          KinshipEngine(unknownBuilt.tree).resolve(
            centerId: unknownBuilt.centerId,
            targetId: unknownBuilt.targetId,
          );
      final String label = arabic
          .formatResolution(unknownResolution, tree: unknownBuilt.tree)
          .primary;
      expect(label, oracle.arabic, reason: oracle.id);
      expect(label, isNot(contains('/')), reason: oracle.id);
      expect(label, isNot(contains('ابنه')), reason: oracle.id);
      expect(label, isNot(contains('ابنته')), reason: oracle.id);
      expect(label, isNot(contains('أخته')), reason: oracle.id);
      expect(label, isNot(contains('عمته')), reason: oracle.id);
      expect(label, isNot(contains('خالته')), reason: oracle.id);
    }
    final F15MixedCollateralOracleCase bothUnknown = f15MixedCollateralOracle
        .firstWhere(
          (F15MixedCollateralOracleCase item) =>
              item.id == 'distant-unknown-branch-and-target',
        );
    expect(
      bothUnknown.arabic,
      _joinAlternatives(<String>[
        'ابن خال أبي',
        'ابنة خال أبي',
        'ابن خالة أبي',
        'ابنة خالة أبي',
      ], arabic: true),
    );
  });
}
