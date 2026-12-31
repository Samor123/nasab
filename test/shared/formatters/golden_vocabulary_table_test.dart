import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

Map<String, String> _goldenFromDoc() {
  final List<String> lines = File(
    'docs/decisions/0022-golden-vocabulary-table.md',
  ).readAsLinesSync();
  final Map<String, String> result = <String, String>{};
  for (final String line in lines) {
    if (!line.startsWith('| `')) {
      continue;
    }
    final List<String> cells = line
        .trim()
        .replaceFirst(RegExp(r'^\|'), '')
        .replaceFirst(RegExp(r'\|$'), '')
        .split('|')
        .map((String c) => c.trim())
        .toList();
    if (cells.length < 7) {
      continue;
    }
    final String symbol = cells[0].replaceAll('`', '');
    result[symbol] = cells[3];
  }
  return result;
}

void main() {
  final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final KinshipLabelFormatter arabic = KinshipLabelFormatter(ar);
  final KinshipLabelFormatter english = KinshipLabelFormatter(en);

  test('every golden table label matches the Arabic app label literally', () {
    final Map<String, String> golden = _goldenFromDoc();
    expect(golden, hasLength(114));
    final Map<String, RelationCode> byCode = <String, RelationCode>{
      for (final RelationCode code in RelationCode.values) code.code: code,
    };
    for (final MapEntry<String, String> entry in golden.entries) {
      final RelationCode? code = byCode[entry.key];
      expect(code, isNotNull, reason: entry.key);
      expect(
        arabic.labelForCode(code!),
        entry.value,
        reason: entry.key,
      );
      expect(english.labelForCode(code).trim(), isNotEmpty, reason: entry.key);
    }
    for (final String forbidden in <String>[
      'قريب بعيد',
      'قريبة بعيدة',
      'أخي لأبي',
      'أختي لأبي',
      'جدي لأبي',
      'جدتي لأبي',
      'أخي لأمي',
      'جدي لأمي',
    ]) {
      for (final RelationCode code in RelationCode.values) {
        expect(
          arabic.labelForCode(code),
          isNot(contains(forbidden)),
          reason: '${code.code} contains $forbidden',
        );
      }
    }
  });

  test('new T04 symbols have approved literal Arabic labels', () {
    expect(
      arabic.labelForCode(RelationCode.motherOfMyChildren),
      'أم أبنائي',
    );
    expect(arabic.labelForCode(RelationCode.fatherOfMyChildren), 'أبو أبنائي');
    expect(
      arabic.labelForCode(RelationCode.granddaughtersHusband),
      'زوج حفيدتي',
    );
    expect(arabic.labelForCode(RelationCode.husbandsGrandfather), 'جدّ زوجي');
    expect(arabic.labelForCode(RelationCode.husbandsGrandmother), 'جدّة زوجي');
    expect(arabic.labelForCode(RelationCode.wifesGrandfather), 'جدّ زوجتي');
    expect(arabic.labelForCode(RelationCode.wifesGrandmother), 'جدّة زوجتي');
    expect(arabic.labelForCode(RelationCode.fosterFather), 'كافلي');
    expect(arabic.labelForCode(RelationCode.fosterMother), 'كافلتي');
    expect(arabic.labelForCode(RelationCode.fosterChildMale), 'مكفولي');
    expect(arabic.labelForCode(RelationCode.fosterChildFemale), 'مكفولتي');
    expect(
      arabic.labelForCode(RelationCode.fosterChildUnspecified),
      'مكفولي أو مكفولتي',
    );
    for (final RelationCode code in <RelationCode>[
      RelationCode.motherOfMyChildren,
      RelationCode.fatherOfMyChildren,
      RelationCode.granddaughtersHusband,
      RelationCode.husbandsGrandfather,
      RelationCode.husbandsGrandmother,
      RelationCode.wifesGrandfather,
      RelationCode.wifesGrandmother,
      RelationCode.fosterFather,
      RelationCode.fosterMother,
      RelationCode.fosterChildMale,
      RelationCode.fosterChildFemale,
      RelationCode.fosterChildUnspecified,
    ]) {
      expect(
        KinshipLabelFormatter.dictionaryGroups.containsKey(code),
        isTrue,
        reason: code.code,
      );
      expect(english.labelForCode(code).trim(), isNotEmpty);
    }
  });
}
