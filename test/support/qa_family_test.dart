import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'qa_family.dart';

void main() {
  group('qa/family.json contract', () {
    late QaFamilyDataset dataset;
    late Map<String, Object?> contract;

    setUpAll(() {
      dataset = QaFamilyDataset.load();
      contract = _readJsonObject('qa/contract.json');
    });

    test('matches the locked format, columns, trees and counts', () {
      final Map<String, Object?> datasetContract =
          contract['dataset']! as Map<String, Object?>;

      expect(dataset.format, qaFamilyFormat);
      expect(dataset.format, datasetContract['format']);
      expect(dataset.columns['people'], qaPeopleColumns);
      expect(dataset.columns['parents'], qaParentsColumns);
      expect(dataset.columns['unions'], qaUnionsColumns);
      expect(dataset.columns['expect'], qaExpectColumns);
      expect(dataset.columns, datasetContract['columns']);

      expect(
        dataset.trees.map((QaFamilyTree tree) => tree.id).toList(),
        <String>['base', 'affinity', 'unknown'],
      );
      expect(dataset.trees.length, datasetContract['totalTrees']);
      expect(dataset.totalExpectations, 17);
      expect(dataset.totalExpectations, datasetContract['totalExpectations']);

      final List<Object?> treeContracts =
          datasetContract['trees']! as List<Object?>;
      expect(treeContracts.length, dataset.trees.length);
      for (int index = 0; index < dataset.trees.length; index++) {
        final QaFamilyTree tree = dataset.trees[index];
        final Map<String, Object?> summary =
            treeContracts[index]! as Map<String, Object?>;
        expect(tree.id, summary['id']);
        expect(tree.people.length, summary['people']);
        expect(tree.parents.length, summary['parents']);
        expect(tree.unions.length, summary['unions']);
        expect(tree.expectations.length, summary['expect']);
      }
    });

    test('every row references identifiers from its own tree only', () {
      for (final QaFamilyTree tree in dataset.trees) {
        final Set<String> ids = tree.people
            .map((QaPerson person) => person.id)
            .toSet();
        expect(
          ids.length,
          tree.people.length,
          reason: 'duplicate person ids in ${tree.id}',
        );
        expect(
          tree.people.where((QaPerson person) => person.name.trim().isEmpty),
          isEmpty,
        );
        for (final QaParentLink link in tree.parents) {
          expect(tree.hasPerson(link.childId), isTrue);
          if (link.fatherId != null) {
            expect(tree.hasPerson(link.fatherId!), isTrue);
          }
          if (link.motherId != null) {
            expect(tree.hasPerson(link.motherId!), isTrue);
          }
        }
        for (final QaUnion union in tree.unions) {
          expect(tree.hasPerson(union.personAId), isTrue);
          expect(tree.hasPerson(union.personBId), isTrue);
          expect(union.personAId, isNot(union.personBId));
        }
        for (final QaExpectation expectation in tree.expectations) {
          expect(tree.hasPerson(expectation.centerId), isTrue);
          expect(tree.hasPerson(expectation.targetId), isTrue);
          expect(expectation.requiredMeanings, isNotEmpty);
          expect(
            expectation.requiredMeanings.toSet().length,
            expectation.requiredMeanings.length,
          );
          for (final String meaning in expectation.requiredMeanings) {
            expect(qaMeaningCodePattern.hasMatch(meaning), isTrue);
          }
        }
      }
    });

    test('sex codes stay M, F or unknown null', () {
      final Set<String> used = <String>{};
      bool sawNull = false;
      for (final QaFamilyTree tree in dataset.trees) {
        for (final QaPerson person in tree.people) {
          if (person.sex == null) {
            sawNull = true;
          } else {
            used.add(person.sex!);
          }
        }
      }
      final Map<String, Object?> datasetContract =
          contract['dataset']! as Map<String, Object?>;
      expect(qaSexCodes, <String>{'M', 'F'});
      expect(
        (datasetContract['sexCodes']! as List<Object?>).toSet(),
        qaSexCodes,
      );
      expect(datasetContract['nullSexAllowed'], sawNull);
      expect(used.difference(qaSexCodes), isEmpty);
    });

    test('meaning codes match the contract vocabulary', () {
      final Set<String> used = <String>{
        for (final QaFamilyTree tree in dataset.trees)
          for (final QaExpectation expectation in tree.expectations)
            ...expectation.requiredMeanings,
      };
      final Map<String, Object?> datasetContract =
          contract['dataset']! as Map<String, Object?>;
      final List<String> declared =
          (datasetContract['meaningCodes']! as List<Object?>).cast<String>();
      expect(declared.toSet().length, declared.length);
      expect(declared, orderedEquals(declared.toList()..sort()));
      expect(used, declared.toSet());
      expect(
        (datasetContract['meaningCodePattern']! as String),
        qaMeaningCodePattern.pattern,
      );
      final String undetermined =
          datasetContract['undeterminedMeaning']! as String;
      expect(undetermined, 'undetermined');
      expect(used, contains(undetermined));
    });

    test('identifiers stay local when the same id repeats across trees', () {
      final Map<String, Object?> raw = _readJsonObject('qa/family.json');
      final List<Object?> rawTrees = raw['trees']! as List<Object?>;

      for (int index = 0; index < dataset.trees.length; index++) {
        final QaFamilyTree tree = dataset.trees[index];
        final Map<String, Object?> rawTree =
            rawTrees[index]! as Map<String, Object?>;
        expect(tree.id, rawTree['id']);
        final List<Object?> rawPeople = rawTree['people']! as List<Object?>;
        final Map<String, String> rawNames = <String, String>{
          for (final Object? row in rawPeople)
            (row! as List<Object?>)[0]! as String:
                (row as List<Object?>)[1]! as String,
        };
        for (final MapEntry<String, String> entry in rawNames.entries) {
          expect(tree.personById(entry.key)?.name, entry.value);
        }
      }

      final QaFamilyTree base = dataset.treeById('base')!;
      final QaFamilyTree affinity = dataset.treeById('affinity')!;
      final QaFamilyTree unknown = dataset.treeById('unknown')!;
      expect(base.personById('p1'), isNotNull);
      expect(affinity.personById('p1'), isNotNull);
      expect(unknown.personById('p1'), isNotNull);
      expect(
        identical(base.personById('p1'), affinity.personById('p1')),
        isFalse,
      );
      expect(
        identical(base.personById('p1'), unknown.personById('p1')),
        isFalse,
      );
      expect(
        <String>{
          base.personById('p1')!.name,
          affinity.personById('p1')!.name,
          unknown.personById('p1')!.name,
        }.length,
        3,
        reason: 'the three p1 records are different people',
      );

      final Set<String> baseIds = base.people
          .map((QaPerson person) => person.id)
          .toSet();
      final Set<String> affinityIds = affinity.people
          .map((QaPerson person) => person.id)
          .toSet();
      final String baseOnlyId = baseIds.difference(affinityIds).first;
      expect(base.hasPerson(baseOnlyId), isTrue);
      expect(affinity.hasPerson(baseOnlyId), isFalse);
      expect(affinity.personById(baseOnlyId), isNull);

      final Set<String> unknownIds = unknown.people
          .map((QaPerson person) => person.id)
          .toSet();
      final String affinityOnlyId = affinityIds.difference(unknownIds).first;
      expect(affinity.hasPerson(affinityOnlyId), isTrue);
      expect(unknown.hasPerson(affinityOnlyId), isFalse);
      expect(unknown.personById(affinityOnlyId), isNull);
      expect(dataset.treeById('missing'), isNull);
    });

    test('explicit unions only; parenthood never creates a marriage', () {
      final Map<String, Object?> raw = _readJsonObject('qa/family.json');
      final List<Object?> rawTrees = raw['trees']! as List<Object?>;
      for (int index = 0; index < dataset.trees.length; index++) {
        final QaFamilyTree tree = dataset.trees[index];
        final List<Object?> rawUnions =
            (rawTrees[index]! as Map<String, Object?>)['unions']!
                as List<Object?>;
        expect(tree.unions.length, rawUnions.length);
        for (int unionIndex = 0; unionIndex < rawUnions.length; unionIndex++) {
          final List<Object?> row = rawUnions[unionIndex]! as List<Object?>;
          final QaUnion union = tree.unions[unionIndex];
          expect(union.personAId, row[0]);
          expect(union.personBId, row[1]);
          expect(union.state, row[2]);
        }
      }

      final QaFamilyTree base = dataset.treeById('base')!;
      expect(base.unions, hasLength(1));
      final Map<String, int> sharedParentPairCounts = <String, int>{};
      for (final QaParentLink link in base.parents) {
        if (link.fatherId == null || link.motherId == null) {
          continue;
        }
        final String father = link.fatherId!;
        final String mother = link.motherId!;
        final String key = father.compareTo(mother) < 0
            ? '$father|$mother'
            : '$mother|$father';
        sharedParentPairCounts[key] = (sharedParentPairCounts[key] ?? 0) + 1;
      }
      final List<String> coParentPairs = sharedParentPairCounts.entries
          .where((MapEntry<String, int> entry) => entry.value > 1)
          .map((MapEntry<String, int> entry) => entry.key)
          .toList();
      final List<String> coParentsWithoutUnion = coParentPairs.where((
        String pair,
      ) {
        final List<String> ids = pair.split('|');
        return !base.hasUnionBetween(ids[0], ids[1]);
      }).toList();
      expect(
        coParentsWithoutUnion,
        isNotEmpty,
        reason: 'base must contain co-parents without a union record',
      );
      for (final String pair in coParentsWithoutUnion) {
        final List<String> ids = pair.split('|');
        expect(base.hasUnionBetween(ids[0], ids[1]), isFalse);
      }
      final QaUnion onlyUnion = base.unions.single;
      expect(
        base.hasUnionBetween(onlyUnion.personAId, onlyUnion.personBId),
        isTrue,
      );
      expect(dataset.treeById('unknown')!.unions, isEmpty);
    });
  });

  group('qa_family parser rejects broken or mixed fixtures', () {
    test('rejects invalid JSON text and wrong formats', () {
      expect(
        () => QaFamilyDataset.parseJson('{not json'),
        throwsA(isA<QaFamilyFormatException>()),
      );
      final Map<String, dynamic> wrongFormat = _copyFixture();
      wrongFormat['format'] = 'other-format';
      expect(
        () => QaFamilyDataset.parse(wrongFormat),
        throwsA(isA<QaFamilyFormatException>()),
      );
    });

    test('rejects changed columns or extra keys', () {
      final Map<String, dynamic> columns = _copyFixture();
      final Map<String, dynamic> columnMap =
          columns['columns']! as Map<String, dynamic>;
      columnMap['people'] = <String>['name', 'id', 'sex'];
      expect(
        () => QaFamilyDataset.parse(columns),
        throwsA(isA<QaFamilyFormatException>()),
      );

      final Map<String, dynamic> extraKey = _copyFixture();
      extraKey['unexpected'] = true;
      expect(
        () => QaFamilyDataset.parse(extraKey),
        throwsA(isA<QaFamilyFormatException>()),
      );
    });

    test('rejects a parent or expectation pointing across trees', () {
      final Map<String, dynamic> raw = _copyFixture();
      final List<dynamic> trees = raw['trees']! as List<dynamic>;
      final Map<String, dynamic> base = trees[0] as Map<String, dynamic>;
      final Map<String, dynamic> affinity = trees[1] as Map<String, dynamic>;
      final Set<String> baseIds = _personIds(base);
      final Set<String> affinityIds = _personIds(affinity);
      final String baseOnlyId = baseIds.difference(affinityIds).first;

      final Map<String, dynamic> mixedParent = _copyFixture();
      final Map<String, dynamic> affinityTree =
          (mixedParent['trees']! as List<dynamic>)[1] as Map<String, dynamic>;
      final List<dynamic> parents = affinityTree['parents']! as List<dynamic>;
      final List<dynamic> parentRow = parents.first as List<dynamic>;
      parentRow[1] = baseOnlyId;
      expect(
        () => QaFamilyDataset.parse(mixedParent),
        throwsA(
          isA<QaFamilyFormatException>().having(
            (QaFamilyFormatException error) => error.message,
            'message',
            contains('unknown person "$baseOnlyId"'),
          ),
        ),
      );

      final Map<String, dynamic> mixedExpectation = _copyFixture();
      final Map<String, dynamic> affinityTree2 =
          (mixedExpectation['trees']! as List<dynamic>)[1]
              as Map<String, dynamic>;
      final List<dynamic> expectRows =
          affinityTree2['expect']! as List<dynamic>;
      final List<dynamic> expectRow = expectRows.first as List<dynamic>;
      expectRow[1] = baseOnlyId;
      expect(
        () => QaFamilyDataset.parse(mixedExpectation),
        throwsA(isA<QaFamilyFormatException>()),
      );
    });

    test('rejects duplicate ids, bad sex, self links and bad meanings', () {
      final Map<String, dynamic> duplicate = _copyFixture();
      final Map<String, dynamic> base =
          (duplicate['trees']! as List<dynamic>)[0] as Map<String, dynamic>;
      final List<dynamic> people = base['people']! as List<dynamic>;
      (people[1] as List<dynamic>)[0] = (people[0] as List<dynamic>)[0];
      expect(
        () => QaFamilyDataset.parse(duplicate),
        throwsA(isA<QaFamilyFormatException>()),
      );

      final Map<String, dynamic> badSex = _copyFixture();
      final Map<String, dynamic> base2 =
          (badSex['trees']! as List<dynamic>)[0] as Map<String, dynamic>;
      ((base2['people']! as List<dynamic>).first as List<dynamic>)[2] = 'X';
      expect(
        () => QaFamilyDataset.parse(badSex),
        throwsA(isA<QaFamilyFormatException>()),
      );

      final Map<String, dynamic> selfParent = _copyFixture();
      final Map<String, dynamic> base3 =
          (selfParent['trees']! as List<dynamic>)[0] as Map<String, dynamic>;
      final List<dynamic> parentRow =
          (base3['parents']! as List<dynamic>).first as List<dynamic>;
      parentRow[1] = parentRow[0];
      expect(
        () => QaFamilyDataset.parse(selfParent),
        throwsA(isA<QaFamilyFormatException>()),
      );

      final Map<String, dynamic> badMeaning = _copyFixture();
      final Map<String, dynamic> base4 =
          (badMeaning['trees']! as List<dynamic>)[0] as Map<String, dynamic>;
      final List<dynamic> expectRow =
          (base4['expect']! as List<dynamic>).first as List<dynamic>;
      expectRow[2] = <String>['Bad Meaning'];
      expect(
        () => QaFamilyDataset.parse(badMeaning),
        throwsA(isA<QaFamilyFormatException>()),
      );

      final Map<String, dynamic> emptyMeanings = _copyFixture();
      final Map<String, dynamic> base5 =
          (emptyMeanings['trees']! as List<dynamic>)[0] as Map<String, dynamic>;
      final List<dynamic> expectRow2 =
          (base5['expect']! as List<dynamic>).first as List<dynamic>;
      expectRow2[2] = <String>[];
      expect(
        () => QaFamilyDataset.parse(emptyMeanings),
        throwsA(isA<QaFamilyFormatException>()),
      );
    });

    test('accepts an explicit null sex without inventing a value', () {
      final Map<String, dynamic> raw = _copyFixture();
      final Map<String, dynamic> base =
          (raw['trees']! as List<dynamic>)[0] as Map<String, dynamic>;
      final String personId =
          ((base['people']! as List<dynamic>).first as List<dynamic>)[0]
              as String;
      ((base['people']! as List<dynamic>).first as List<dynamic>)[2] = null;
      final QaFamilyDataset parsed = QaFamilyDataset.parse(raw);
      expect(parsed.treeById('base')!.personById(personId)!.sex, isNull);
    });
  });
}

Map<String, Object?> _readJsonObject(String path) {
  final Object? decoded = jsonDecode(File(path).readAsStringSync());
  return decoded! as Map<String, Object?>;
}

Map<String, dynamic> _copyFixture() {
  final Object? decoded = jsonDecode(File('qa/family.json').readAsStringSync());
  return jsonDecode(jsonEncode(decoded)) as Map<String, dynamic>;
}

Set<String> _personIds(Map<String, dynamic> tree) {
  return (tree['people']! as List<dynamic>)
      .map((dynamic row) => (row as List<dynamic>)[0]! as String)
      .toSet();
}
