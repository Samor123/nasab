import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Map<String, Object?> contract;
  late Map<String, Object?> checklist;

  setUpAll(() {
    contract = _readJsonObject('qa/contract.json');
    checklist = _readJsonObject('qa/checklist.json');
  });

  test('contract vocabulary matches qa/checks.md baseline', () {
    expect(contract['format'], 'nasab-test-contract-1');
    final Map<String, Object?> status =
        contract['status']! as Map<String, Object?>;
    final Map<String, Object?> values =
        status['values']! as Map<String, Object?>;
    final String baseline = status['baselineLabel']! as String;
    final String defaultStatus = status['default']! as String;

    expect(baseline, 'لم يُنفذ على تطبيق');
    expect(values[defaultStatus], baseline);
    expect(values.keys, contains('not_run'));
    expect(values.values, contains(baseline));
    expect(File('qa/checks.md').readAsStringSync(), contains('«$baseline»'));
  });

  test('dataset contract points at the existing fixture', () {
    final Map<String, Object?> dataset =
        contract['dataset']! as Map<String, Object?>;
    expect(dataset['path'], 'qa/family.json');
    expect(File(dataset['path']! as String).existsSync(), isTrue);
    expect(dataset['identifierScope'], 'tree');
    expect(dataset['noImplicitUnionFromParenthood'], isTrue);
    expect(dataset['format'], 'nasab-synthetic-test-1');
  });

  test('checklist mirrors all 52 criteria from the three sources', () {
    final Map<String, Object?> contractChecklist =
        contract['checklist']! as Map<String, Object?>;
    expect(checklist['format'], contractChecklist['format']);
    expect(checklist['contract'], 'qa/contract.json');
    final List<Object?> items = checklist['items']! as List<Object?>;
    expect(items.length, 52);
    expect(items.length, contractChecklist['totalItems']);

    final List<Map<String, Object?>> expectedItems =
        _expectedItemsFromSources();
    expect(expectedItems.length, 52);
    final List<Object?> groups = contractChecklist['groups']! as List<Object?>;

    final Map<String, int> expectedCounts = <String, int>{};
    for (final Map<String, Object?> item in expectedItems) {
      final String group = item['id']! as String;
      final String prefix = group.substring(0, 1);
      expectedCounts[prefix] = (expectedCounts[prefix] ?? 0) + 1;
    }
    expect(groups.length, 7);
    expect(
      groups
          .map((Object? raw) => (raw! as Map<String, Object?>)['prefix'])
          .toList(),
      <String>['A', 'B', 'K', 'U', 'D', 'P', 'W'],
    );
    for (final Object? rawGroup in groups) {
      final Map<String, Object?> group = rawGroup! as Map<String, Object?>;
      final String prefix = group['prefix']! as String;
      final String source = group['source']! as String;
      final String section = group['section']! as String;
      expect(File(source).existsSync(), isTrue);
      expect(group['count'], expectedCounts[prefix]);
      final List<Map<String, Object?>> matching = expectedItems
          .where(
            (Map<String, Object?> item) =>
                (item['id']! as String).startsWith(prefix) &&
                item['source'] == source &&
                item['section'] == section,
          )
          .toList();
      expect(matching.length, expectedCounts[prefix]);
    }

    for (int index = 0; index < expectedItems.length; index++) {
      final Map<String, Object?> actual = items[index]! as Map<String, Object?>;
      final Map<String, Object?> expected = expectedItems[index];
      expect(actual['id'], expected['id'], reason: 'item order $index');
      expect(actual['group'], (expected['id']! as String).substring(0, 1));
      expect(actual['source'], expected['source']);
      expect(actual['section'], expected['section']);
      expect(actual['criterion'], expected['criterion']);
      if (expected.containsKey('scenario')) {
        expect(actual['scenario'], expected['scenario']);
        expect(actual['expected'], expected['expected']);
        expect(
          actual['criterion'],
          '${expected['scenario']} ← ${expected['expected']}',
        );
      } else {
        expect(actual.containsKey('scenario'), isFalse);
        expect(actual.containsKey('expected'), isFalse);
      }
      if (expected['id'] == 'B02') {
        expect(actual['note'], isA<String>());
        expect(actual['note']! as String, contains('affinity'));
      }
    }
  });

  test('checklist statuses and plan links are valid and cover N07-N36', () {
    final Map<String, Object?> status =
        contract['status']! as Map<String, Object?>;
    final Set<String> allowedStatuses =
        (status['values']! as Map<String, Object?>).keys.toSet();
    final Set<String> planRows = _planRowIds();
    expect(
      planRows,
      containsAll(<String>[
        for (int number = 1; number <= 36; number++)
          'N${number.toString().padLeft(2, '0')}',
      ]),
    );

    final List<Object?> items = checklist['items']! as List<Object?>;
    final Set<String> itemIds = <String>{};
    final Set<String> coveredPlanRows = <String>{};
    for (final Object? raw in items) {
      final Map<String, Object?> item = raw! as Map<String, Object?>;
      final String id = item['id']! as String;
      expect(itemIds.add(id), isTrue, reason: 'duplicate checklist id $id');
      expect(allowedStatuses, contains(item['status']));

      final List<Object?> planItems = item['planItems']! as List<Object?>;
      expect(planItems, isNotEmpty, reason: '$id must link to plan rows');
      final Set<String> perItem = <String>{};
      for (final Object? rawPlan in planItems) {
        expect(rawPlan, isA<String>());
        final String planId = rawPlan! as String;
        expect(RegExp(r'^N\d\d$').hasMatch(planId), isTrue);
        expect(planRows, contains(planId), reason: '$id links to $planId');
        final int number = int.parse(planId.substring(1));
        expect(
          number,
          inInclusiveRange(7, 36),
          reason: '$id links to implementation row $planId',
        );
        expect(perItem.add(planId), isTrue, reason: '$id repeats $planId');
        coveredPlanRows.add(planId);
      }
    }

    expect(itemIds.length, 52);
    expect(coveredPlanRows, <String>{
      for (int number = 7; number <= 36; number++)
        'N${number.toString().padLeft(2, '0')}',
    }, reason: 'every implementation row N07-N36 must link to a check');
  });
}

List<Map<String, Object?>> _expectedItemsFromSources() {
  final List<Map<String, Object?>> items = <Map<String, Object?>>[];

  final List<String> aLines = _sectionLines(
    File('docs/Nasab.md').readAsStringSync(),
    'اختبارات قبول محرك القرابة',
  );
  final List<String> aCriteria = aLines
      .where((String line) => line.startsWith('- [ ] '))
      .map((String line) => _normalize(line.substring('- [ ] '.length)))
      .toList();
  expect(aCriteria.length, 11);
  for (int index = 0; index < aCriteria.length; index++) {
    items.add(<String, Object?>{
      'id': 'A${(index + 1).toString().padLeft(2, '0')}',
      'source': 'docs/Nasab.md',
      'section': 'اختبارات قبول محرك القرابة',
      'criterion': aCriteria[index],
    });
  }

  final List<String> bLines = _sectionLines(
    File('docs/Nasab-Review.md').readAsStringSync(),
    'اختبارات إضافية قبل الإطلاق',
  );
  final List<List<String>> bRows = <List<String>>[];
  for (final String line in bLines) {
    final String trimmed = line.trim();
    if (!trimmed.startsWith('|')) {
      continue;
    }
    final List<String> cells = trimmed
        .substring(1, trimmed.length - 1)
        .split('|')
        .map(_normalize)
        .toList();
    if (cells.length != 2 ||
        cells[0] == 'الاختبار' ||
        cells[0].replaceAll('-', '').trim().isEmpty) {
      continue;
    }
    bRows.add(cells);
  }
  expect(bRows.length, 14);
  for (int index = 0; index < bRows.length; index++) {
    final String scenario = bRows[index][0];
    final String expected = bRows[index][1];
    items.add(<String, Object?>{
      'id': 'B${(index + 1).toString().padLeft(2, '0')}',
      'source': 'docs/Nasab-Review.md',
      'section': 'اختبارات إضافية قبل الإطلاق',
      'scenario': scenario,
      'expected': expected,
      'criterion': '$scenario ← $expected',
    });
  }

  final String checks = File('qa/checks.md').readAsStringSync();
  const List<(String, String)> sections = <(String, String)>[
    ('K', 'دقة القرابة'),
    ('U', 'واجهة الهاتف'),
    ('D', 'البيانات والخصوصية'),
    ('P', 'الأداء وإعادة الإنتاج'),
    ('W', 'الأداء وإعادة الإنتاج'),
  ];
  final RegExp bullet = RegExp(r'^- ([A-Z])(\d\d) • (.+)$');
  final Set<String> seen = <String>{};
  for (final (String prefix, String heading) in sections) {
    for (final String line in _sectionLines(checks, heading)) {
      final RegExpMatch? match = bullet.firstMatch(line);
      if (match == null || match.group(1) != prefix) {
        continue;
      }
      final String id = '${match.group(1)}${match.group(2)}';
      expect(seen.add(id), isTrue, reason: 'duplicate source id $id');
      items.add(<String, Object?>{
        'id': id,
        'source': 'qa/checks.md',
        'section': heading,
        'criterion': _normalize(match.group(3)!),
      });
    }
  }
  return items;
}

List<String> _sectionLines(String text, String heading) {
  final List<String> lines = const LineSplitter().convert(text);
  final List<String> result = <String>[];
  bool inside = false;
  for (final String line in lines) {
    if (line.startsWith('## ')) {
      inside = line.substring(3).trim() == heading;
      continue;
    }
    if (inside) {
      result.add(line);
    }
  }
  return result;
}

Set<String> _planRowIds() {
  final String plan = File('Plan.md').readAsStringSync();
  final RegExp row = RegExp(r'^\|\s*(N\d\d)\s*\|', multiLine: true);
  return row
      .allMatches(plan)
      .map((RegExpMatch match) => match.group(1)!)
      .toSet();
}

String _normalize(String text) {
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

Map<String, Object?> _readJsonObject(String path) {
  final Object? decoded = jsonDecode(File(path).readAsStringSync());
  return decoded! as Map<String, Object?>;
}
