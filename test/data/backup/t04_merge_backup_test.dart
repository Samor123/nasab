import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/export/redact_tree.dart';
import 'package:nasab/data/backup/backup_serializer.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import '../../support/kinship_builders.dart';

FamilyTree _mergedTree() {
  FamilyTree tree = FamilyTree.fromParts(
    id: FamilyTreeId('backup-merge'),
    name: 'نسخة دمج',
    people: <Person>[
      testPerson('father', sex: PersonSex.male, name: 'الأب السري'),
      testPerson('mother', sex: PersonSex.female, name: 'الأم السرية'),
      testPerson('sarah1', sex: PersonSex.female, name: 'سارة'),
      testPerson('sarah2', sex: PersonSex.female, name: 'سارة'),
      testPerson('husband', sex: PersonSex.male, name: 'زوج'),
    ],
    parentLinks: <ParentLink>[
      fatherLink('father', 'sarah1'),
      motherLink('mother', 'sarah1'),
      fatherLink('father', 'sarah2'),
      motherLink('mother', 'sarah2'),
    ],
    unions: <UnionPeriod>[testUnion('u1', 'sarah2', 'husband')],
  );
  return (tree.tryMergePeople(
    keepId: PersonId('sarah1'),
    duplicateId: PersonId('sarah2'),
  ) as FamilyTreeChanged).tree;
}

FamilyTree _treeWithLegacyMergeRecord() {
  final FamilyTree previous = FamilyTree.fromParts(
    id: FamilyTreeId('legacy-merge'),
    name: 'قديمة',
    people: <Person>[
      testPerson('p1', sex: PersonSex.female, name: 'سارة'),
      testPerson('p2', sex: PersonSex.female, name: 'سارة'),
    ],
  );
  final FamilyTree current = FamilyTree.fromParts(
    id: FamilyTreeId('legacy-merge'),
    name: 'قديمة',
    people: <Person>[testPerson('p1', sex: PersonSex.female, name: 'سارة')],
  );
  final Map<String, dynamic> json = const BackupSerializer().serializeTree(
    current,
  );
  json['mergeRecords'] = <Map<String, dynamic>>[
    <String, dynamic>{
      'keptPersonId': 'p1',
      'duplicatePersonId': 'p2',
      'previousTree': const BackupSerializer().serializeTree(previous),
    },
  ];
  return const BackupSerializer().deserializeTree(json);
}

void main() {
  test('serializer round-trips flat merge records with later edits', () {
    const BackupSerializer serializer = BackupSerializer();
    final FamilyTree merged = _mergedTree();
    final FamilyTree edited = (merged.tryUpdatePerson(
      testPerson('sarah1', sex: PersonSex.female, name: 'سارة المعدلة'),
    ) as FamilyTreeChanged).tree;
    final Map<String, dynamic> json = serializer.serializeTree(edited);
    final Map<String, dynamic> record =
        (json['mergeRecords'] as List<dynamic>).single as Map<String, dynamic>;
    expect(record.containsKey('previousTree'), isFalse);
    final FamilyTree decoded = serializer.deserializeTree(json);
    expect(decoded.mergeRecords, hasLength(1));
    expect(decoded.mergeRecords.single.duplicatePerson.displayName, 'سارة');
    expect(decoded.personById(PersonId('sarah1'))!.displayName, 'سارة المعدلة');
    final split = decoded.trySplitPerson(
      keepId: PersonId('sarah1'),
      duplicateId: PersonId('sarah2'),
    ) as FamilyTreeChanged;
    expect(split.tree.hasPerson(PersonId('sarah2')), isTrue);
  });

  test('legacy previousTree merge record is converted to a usable delta', () {
    final FamilyTree decoded = _treeWithLegacyMergeRecord();
    expect(decoded.mergeRecords, hasLength(1));
    expect(decoded.mergeRecords.single.duplicatePerson.id, PersonId('p2'));
    final split = decoded.trySplitPerson(
      keepId: PersonId('p1'),
      duplicateId: PersonId('p2'),
    ) as FamilyTreeChanged;
    expect(split.tree.people, hasLength(2));
    expect(split.tree.hasPerson(PersonId('p2')), isTrue);
  });

  test('redacted tree drops merge records and private snapshots', () {
    final FamilyTree merged = _mergedTree();
    final FamilyTree redacted = redactTree(merged);
    expect(redacted.mergeRecords, isEmpty);
  });
}
