import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/f7_reference_family.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

void main() {
  group('F7 regression: composed path labels for confirmed routes', () {
    test('co-brother-in-law sees the owner father as composed path', () {
      final FamilyTree tree = f7ReferenceFamily();
      final KinshipResolution resolution = KinshipEngine(tree)
          .resolve(centerId: PersonId('salem'), targetId: PersonId('mohamed'));
      expect(resolution.isUndetermined, isFalse);
      expect(resolution.primaryCode.code, 'composed_path');
      expect(
        KinshipLabelFormatter(lookupAppLocalizations(const Locale('ar')))
            .formatResolution(resolution, tree: tree)
            .primary,
        'والد زوج أخت زوجتي',
      );
      expect(
        KinshipLabelFormatter(lookupAppLocalizations(const Locale('en')))
            .formatResolution(resolution, tree: tree)
            .primary,
        'father of husband of sister of my wife',
      );
    });

    test('owner son keeps the shorter route when the mother link exists', () {
      final FamilyTree withMother = f7ReferenceFamily(sonHasMotherLink: true);
      final FamilyTree withoutMother = f7ReferenceFamily();
      final KinshipResolution shorter = KinshipEngine(withMother)
          .resolve(centerId: PersonId('salem'), targetId: PersonId('son'));
      final KinshipResolution longer = KinshipEngine(withoutMother)
          .resolve(centerId: PersonId('salem'), targetId: PersonId('son'));
      expect(shorter.primaryCode.code, 'composed_path');
      expect(longer.primaryCode.code, 'composed_path');
      final KinshipLabelFormatter arabic = KinshipLabelFormatter(
        lookupAppLocalizations(const Locale('ar')),
      );
      expect(
        arabic.formatResolution(shorter, tree: withMother).primary,
        'ابن أخت زوجتي',
      );
      expect(
        arabic.formatResolution(longer, tree: withoutMother).primary,
        'ابن زوج أخت زوجتي',
      );
    });

    test('known base parents are not turned into an inferred marriage', () {
      final FamilyTree base = domainTreeFromFixture(
        QaFamilyDataset.load().treeById('base')!,
      );
      final KinshipResolution resolution = KinshipEngine(base)
          .resolve(centerId: PersonId('p1'), targetId: PersonId('p2'));
      expect(resolution.isUndetermined, isFalse);
      expect(resolution.primaryCode.code, 'composed_path');
      expect(
        resolution.meanings.map((meaning) => meaning.code.code),
        isNot(contains('wife')),
      );
    });
  });
}
