import 'package:flutter_test/flutter_test.dart';

import 'package:nasab/application/export/export_snapshot.dart';
import 'package:nasab/application/export/redact_tree.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  test('creates safe title and file name without private data', () {
    final FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('t'),
      name: 'Secret Family',
      people: [
        Person(
          id: PersonId('p'),
          displayName: 'Secret Person',
          lifeStatus: PersonLifeStatus.alive,
        ),
      ],
    );
    final snapshot = ExportSnapshot.create(tree: tree);
    expect(snapshot.title, 'Family tree');
    expect(snapshot.fileName, 'nasab-tree-export.png');
    expect(
      snapshot.metadata.toMap().values.join(' '),
      isNot(contains('Secret')),
    );
    expect(
      snapshot.redactedTree.people.single.displayName,
      redactedPersonLabel,
    );
  });

  test('sanitizes caller supplied file name', () {
    final FamilyTree tree = FamilyTree.fromParts(
      id: FamilyTreeId('t'),
      name: 'Family',
      people: const [],
    );
    final snapshot = ExportSnapshot.create(
      tree: tree,
      fileName: 'my family?.png',
    );
    expect(snapshot.fileName, 'myfamily.png');
  });
}
