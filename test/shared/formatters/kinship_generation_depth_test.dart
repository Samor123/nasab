import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_explanation_formatter.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/kinship_builders.dart';

KinshipResolution _resolve(FamilyTree tree, String centerId, String targetId) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));

FamilyTree _patrilinealChain({int generations = 6}) => testTree(
  id: 'generation-depth-chain',
  people: <Person>[
    for (int index = 0; index < generations; index++)
      testPerson('p$index', sex: PersonSex.male, name: 'شخص $index'),
  ],
  parentLinks: <ParentLink>[
    for (int index = 0; index + 1 < generations; index++)
      fatherLink('p$index', 'p${index + 1}'),
  ],
);

/// Synthetic tree whose third-generation descendant is a daughter, with a son
/// and an unknown-sex child below her.
FamilyTree _branchThroughGranddaughterTree() => testTree(
  id: 'generation-depth-branch',
  people: <Person>[
    testPerson('root', sex: PersonSex.male, name: 'الجذر'),
    testPerson('s1', sex: PersonSex.male, name: 'الابن'),
    testPerson('s2', sex: PersonSex.male, name: 'الحفيد'),
    testPerson('d3', sex: PersonSex.female, name: 'ابنة الحفيد'),
    testPerson('s4', sex: PersonSex.male, name: 'سامي'),
    testPerson('d5', sex: PersonSex.female, name: 'ابنة سامي'),
    testPerson('u4', name: 'مجهول الجنس'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('root', 's1'),
    fatherLink('s1', 's2'),
    fatherLink('s2', 'd3'),
    motherLink('d3', 's4'),
    motherLink('d3', 'u4'),
    fatherLink('s4', 'd5'),
  ],
);

FamilyTree _matrilinealChain() => testTree(
  id: 'generation-depth-maternal',
  people: <Person>[
    for (final String id in <String>['kidDelta', 'm1', 'm2', 'm3', 'm4', 'm5'])
      testPerson(id, sex: id == 'kidDelta' ? PersonSex.male : PersonSex.female),
  ],
  parentLinks: <ParentLink>[
    motherLink('m1', 'kidDelta'),
    motherLink('m2', 'm1'),
    motherLink('m3', 'm2'),
    motherLink('m4', 'm3'),
    motherLink('m5', 'm4'),
  ],
);

FamilyTree _reversedTree(FamilyTree tree) => FamilyTree.fromParts(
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
  late AppLocalizations ar;
  late AppLocalizations en;
  late KinshipLabelFormatter arabic;
  late KinshipLabelFormatter english;

  setUpAll(() {
    ar = lookupAppLocalizations(const Locale('ar'));
    en = lookupAppLocalizations(const Locale('en'));
    arabic = KinshipLabelFormatter(ar);
    english = KinshipLabelFormatter(en);
  });

  test(
    'F6: descendant labels distinguish the third, fourth and fifth generations',
    () {
      final FamilyTree tree = _patrilinealChain();

      final Map<String, String> expectedArabic = <String, String>{
        'p3': 'ابن حفيدي',
        'p4': 'ابن ابن حفيدي',
        'p5': 'ابن ابن ابن حفيدي',
      };
      final Map<String, String> expectedEnglish = <String, String>{
        'p3': 'My great-grandson',
        'p4': 'son of my great-grandson',
        'p5': 'son of son of my great-grandson',
      };

      for (final String targetId in expectedArabic.keys) {
        final KinshipResolution resolution = _resolve(tree, 'p0', targetId);
        // The stable contract code stays generic for all deep descendants.
        expect(
          resolution.primaryCode,
          RelationCode.greatGrandson,
          reason: targetId,
        );
        expect(
          arabic.formatResolution(resolution).primary,
          expectedArabic[targetId],
          reason: 'ar $targetId',
        );
        expect(
          english.formatResolution(resolution).primary,
          expectedEnglish[targetId],
          reason: 'en $targetId',
        );
      }
    },
  );

  test('F6: deep descendants follow the recorded branch sex, target sex and unknown sex', () {
    final FamilyTree tree = _branchThroughGranddaughterTree();
    final Map<String, (RelationCode, String, String)> expected =
        <String, (RelationCode, String, String)>{
          'd3': (
            RelationCode.greatGranddaughter,
            'ابنة حفيدي',
            'My great-granddaughter',
          ),
          's4': (
            RelationCode.greatGrandson,
            'ابن ابنة حفيدي',
            'son of my great-granddaughter',
          ),
          'd5': (
            RelationCode.greatGranddaughter,
            'ابنة ابن ابنة حفيدي',
            'daughter of son of my great-granddaughter',
          ),
          'u4': (
            RelationCode.greatGrandchildUnspecified,
            'ابن أو ابنة ابنة حفيدي',
            'son or daughter of my great-granddaughter',
          ),
        };
    for (final MapEntry<String, (RelationCode, String, String)> entry
        in expected.entries) {
      final KinshipResolution resolution = _resolve(tree, 'root', entry.key);
      final (RelationCode code, String arabicLabel, String englishLabel) =
          entry.value;
      expect(resolution.primaryCode, code, reason: entry.key);
      expect(
        arabic.formatResolution(resolution, tree: tree).primary,
        arabicLabel,
        reason: 'ar ${entry.key}',
      );
      expect(
        english.formatResolution(resolution, tree: tree).primary,
        englishLabel,
        reason: 'en ${entry.key}',
      );
    }
  });

  test(
    'F6: deep ancestors compose the exact chain and keep the reverse codes',
    () {
      final FamilyTree tree = _patrilinealChain();
      final Map<String, (String, String)> expected = <String, (String, String)>{
        'p3->p0': ('جدي الأكبر لأبي', 'My paternal great-grandfather'),
        'p4->p0': (
          'أبو جدي الأكبر لأبي',
          'father of my paternal great-grandfather',
        ),
        'p5->p0': (
          'أبو أبي جدي الأكبر لأبي',
          'father of father of my paternal great-grandfather',
        ),
      };
      for (final MapEntry<String, (String, String)> entry in expected.entries) {
        final List<String> pair = entry.key.split('->');
        final KinshipResolution resolution = _resolve(tree, pair[0], pair[1]);
        expect(
          resolution.primaryCode,
          RelationCode.paternalGreatGrandfather,
          reason: entry.key,
        );
        expect(
          arabic.formatResolution(resolution, tree: tree).primary,
          entry.value.$1,
          reason: 'ar ${entry.key}',
        );
        expect(
          english.formatResolution(resolution, tree: tree).primary,
          entry.value.$2,
          reason: 'en ${entry.key}',
        );
      }
    },
  );

  test('F6: maternal ancestor chain composes generations four and five', () {
    final FamilyTree tree = _matrilinealChain();
    final Map<String, (String, String)> expected = <String, (String, String)>{
      'kidDelta->m3': ('جدتي الكبرى لأمي', 'My maternal great-grandmother'),
      'kidDelta->m4': (
        'أم جدتي الكبرى لأمي',
        'mother of my maternal great-grandmother',
      ),
      'kidDelta->m5': (
        'أم أم جدتي الكبرى لأمي',
        'mother of mother of my maternal great-grandmother',
      ),
    };
    for (final MapEntry<String, (String, String)> entry in expected.entries) {
      final List<String> pair = entry.key.split('->');
      final KinshipResolution resolution = _resolve(tree, pair[0], pair[1]);
      expect(
        resolution.primaryCode,
        RelationCode.maternalGreatGrandmother,
        reason: entry.key,
      );
      expect(
        arabic.formatResolution(resolution, tree: tree).primary,
        entry.value.$1,
        reason: 'ar ${entry.key}',
      );
      expect(
        english.formatResolution(resolution, tree: tree).primary,
        entry.value.$2,
        reason: 'en ${entry.key}',
      );
    }
  });

  test('F6: explanation sentences use the same depth-aware label as cards', () {
    final FamilyTree tree = _branchThroughGranddaughterTree();
    final KinshipResolution resolution = _resolve(tree, 'root', 's4');
    final String sentence = KinshipExplanationFormatter(ar)
        .describe(resolution.explanations.single, tree);
    final String card = arabic.formatResolution(resolution, tree: tree).primary;
    expect(card, 'ابن ابنة حفيدي');
    expect(sentence, endsWith('إذن سامي ابن ابنة حفيدي.'));
    expect(sentence, isNot(contains('الجيل الثالث')));
  });

  test('F6: deep labels and relation codes do not depend on input order', () {
    final FamilyTree tree = _branchThroughGranddaughterTree();
    final FamilyTree reversed = _reversedTree(tree);
    for (final String targetId in <String>['d3', 's4', 'd5', 'u4']) {
      final KinshipResolution forward = _resolve(tree, 'root', targetId);
      final KinshipResolution backward = _resolve(reversed, 'root', targetId);
      expect(backward.primaryCode, forward.primaryCode, reason: targetId);
      expect(
        arabic.formatResolution(backward, tree: reversed).primary,
        arabic.formatResolution(forward, tree: tree).primary,
        reason: 'ar $targetId',
      );
      expect(
        english.formatResolution(backward, tree: reversed).primary,
        english.formatResolution(forward, tree: tree).primary,
        reason: 'en $targetId',
      );
    }
  });
}
