import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/merge_record.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/validation/graph_validator.dart';

import '../../support/kinship_builders.dart';

FamilyTree _baseTree() => FamilyTree.fromParts(
  id: FamilyTreeId('merge-tree'),
  name: 'شجرة الدمج',
  people: <Person>[
    testPerson('father', sex: PersonSex.male, name: 'الأب'),
    testPerson('mother', sex: PersonSex.female, name: 'الأم'),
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

FamilyTreeChanged _changed(FamilyTreeChange change) {
  expect(change, isA<FamilyTreeChanged>(), reason: '$change');
  return change as FamilyTreeChanged;
}

FamilyTreeRejected _rejected(FamilyTreeChange change) {
  expect(change, isA<FamilyTreeRejected>(), reason: '$change');
  return change as FamilyTreeRejected;
}

void main() {
  test('later edits survive split and are not erased by the merge record', () {
    final FamilyTree base = _baseTree();
    final FamilyTree merged = _changed(
      base.tryMergePeople(
        keepId: PersonId('sarah1'),
        duplicateId: PersonId('sarah2'),
      ),
    ).tree;
    expect(merged.mergeRecords, hasLength(1));

    FamilyTree edited = _changed(
      merged.tryUpdatePerson(
        testPerson('sarah1', sex: PersonSex.female, name: 'سارة المعدلة'),
      ),
    ).tree;
    expect(edited.mergeRecords, hasLength(1));
    edited = _changed(
      edited.tryAddPerson(
        testPerson('extra', sex: PersonSex.male, name: 'شخص جديد'),
      ),
    ).tree;
    expect(edited.mergeRecords, hasLength(1));
    edited = _changed(
      edited.tryAddClaim(
        testClaim(
          'c1',
          subjectId: 'sarah1',
          relativeId: 'extra',
          relation: ClaimRelation.maternalAunt,
        ),
      ),
    ).tree;
    expect(edited.mergeRecords, hasLength(1));

    final FamilyTree split = _changed(
      edited.trySplitPerson(
        keepId: PersonId('sarah1'),
        duplicateId: PersonId('sarah2'),
      ),
    ).tree;
    expect(split.hasPerson(PersonId('sarah2')), isTrue);
    expect(split.personById(PersonId('sarah1'))!.displayName, 'سارة المعدلة');
    expect(split.personById(PersonId('sarah2'))!.displayName, 'سارة');
    expect(split.hasPerson(PersonId('extra')), isTrue);
    expect(split.claims, hasLength(1));
    expect(
      split.unions.where((UnionPeriod u) => u.involves(PersonId('sarah2'))),
      hasLength(1),
    );
    expect(
      split.parentLinks.where(
        (ParentLink l) => l.childId == PersonId('sarah2'),
      ),
      hasLength(2),
    );
    expect(
      split.parentLinks.where(
        (ParentLink l) => l.childId == PersonId('sarah1'),
      ),
      hasLength(2),
    );
    expect(split.mergeRecords, isEmpty);
  });

  test('split preserves records added after merge and removes moved ones from kept', () {
    final FamilyTree merged = _changed(
      _baseTree().tryMergePeople(
        keepId: PersonId('sarah1'),
        duplicateId: PersonId('sarah2'),
      ),
    ).tree;
    FamilyTree edited = _changed(
      merged.tryAddPerson(testPerson('extraChild', sex: PersonSex.male)),
    ).tree;
    edited = _changed(
      edited.tryAddParentLink(fatherLink('father', 'extraChild')),
    ).tree;
    edited = _changed(
      edited.tryAddPerson(testPerson('extraSpouse', sex: PersonSex.female)),
    ).tree;
    edited = _changed(
      edited.tryAddUnion(testUnion('u2', 'extraChild', 'extraSpouse')),
    ).tree;
    final FamilyTree split = _changed(
      edited.trySplitPerson(
        keepId: PersonId('sarah1'),
        duplicateId: PersonId('sarah2'),
      ),
    ).tree;
    expect(
      split.parentLinks.where(
        (ParentLink l) =>
            l.parentId == PersonId('father') &&
            l.childId == PersonId('extraChild'),
      ),
      hasLength(1),
    );
    expect(
      split.unions.where((UnionPeriod u) => u.id == UnionId('u2')),
      hasLength(1),
    );
    // The duplicate's original union moved back to her and is not duplicated.
    expect(
      split.unions.where((UnionPeriod u) => u.id == UnionId('u1')),
      hasLength(1),
    );
    expect(
      split.unions
          .singleWhere((UnionPeriod u) => u.id == UnionId('u1'))
          .involves(PersonId('sarah2')),
      isTrue,
    );
    expect(
      split.unions
          .singleWhere((UnionPeriod u) => u.id == UnionId('u1'))
          .involves(PersonId('sarah1')),
      isFalse,
    );
  });

  test('split rejects when duplicate id already exists', () {
    final FamilyTree merged = _changed(
      _baseTree().tryMergePeople(
        keepId: PersonId('sarah1'),
        duplicateId: PersonId('sarah2'),
      ),
    ).tree;
    final FamilyTree withDuplicate = _changed(
      merged.tryAddPerson(
        testPerson('sarah2', sex: PersonSex.female, name: 'جديدة'),
      ),
    ).tree;
    final FamilyTreeRejected rejected = _rejected(
      withDuplicate.trySplitPerson(
        keepId: PersonId('sarah1'),
        duplicateId: PersonId('sarah2'),
      ),
    );
    expect(
      rejected.issues.map((GraphIssue i) => i.code),
      contains(GraphIssueCode.duplicatePersonId),
    );
  });

  test('two merge records coexist and splitting one keeps the other', () {
    final FamilyTree base = FamilyTree.fromParts(
      id: FamilyTreeId('two-records'),
      name: 'سجلان',
      people: <Person>[
        testPerson('a1', sex: PersonSex.female, name: 'أ'),
        testPerson('a2', sex: PersonSex.female, name: 'أ'),
        testPerson('b1', sex: PersonSex.male, name: 'ب'),
        testPerson('b2', sex: PersonSex.male, name: 'ب'),
      ],
    );
    FamilyTree merged = _changed(
      base.tryMergePeople(keepId: PersonId('a1'), duplicateId: PersonId('a2')),
    ).tree;
    merged = _changed(
      merged.tryMergePeople(
        keepId: PersonId('b1'),
        duplicateId: PersonId('b2'),
      ),
    ).tree;
    expect(merged.mergeRecords, hasLength(2));
    final FamilyTree splitA = _changed(
      merged.trySplitPerson(
        keepId: PersonId('a1'),
        duplicateId: PersonId('a2'),
      ),
    ).tree;
    expect(splitA.hasPerson(PersonId('a2')), isTrue);
    expect(splitA.hasPerson(PersonId('b2')), isFalse);
    expect(splitA.mergeRecords, hasLength(1));
    final FamilyTree splitB = _changed(
      splitA.trySplitPerson(
        keepId: PersonId('b1'),
        duplicateId: PersonId('b2'),
      ),
    ).tree;
    expect(splitB.hasPerson(PersonId('b2')), isTrue);
    expect(splitB.mergeRecords, isEmpty);
  });

  test('MergeRecord delta does not contain a nested tree', () {
    final FamilyTree merged = _changed(
      _baseTree().tryMergePeople(
        keepId: PersonId('sarah1'),
        duplicateId: PersonId('sarah2'),
      ),
    ).tree;
    final MergeRecord record = merged.mergeRecords.single;
    expect(record.duplicatePerson.displayName, 'سارة');
    expect(record.previousTree, isNull);
  });
}
