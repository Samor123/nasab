import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/relationships/state/relationships_controller.dart';

import '../../support/kinship_builders.dart';

void main() {
  group('N21 relationships controller', () {
    test(
      'notifies once per effective change and ignores identical updates',
      () {
        final FamilyTree tree = testTree(
          id: 'controller',
          people: <Person>[testPerson('p1', sex: PersonSex.male, name: 'أحمد')],
        );
        final RelationshipsController controller = RelationshipsController(
          tree: tree,
          subjectId: PersonId('p1'),
        );
        addTearDown(controller.dispose);
        int notifications = 0;
        controller.addListener(() => notifications++);

        controller.setRelation(AddRelativeKind.son);
        controller.setRelation(AddRelativeKind.son);
        expect(notifications, 1);
        expect(controller.plan.relation, AddRelativeKind.son);

        controller.setNewPersonName('عمر');
        controller.setNewPersonName('عمر');
        expect(notifications, 2);
        expect(controller.plan.canSave, isTrue);

        final AddRelativeSaved saved =
            controller.save(latestTree: tree) as AddRelativeSaved;
        expect(saved.createdPersonId, PersonId('p2'));
        expect(controller.lastProblems, isEmpty);
        expect(controller.lastSaved?.tree.people, hasLength(2));
        expect(controller.draft.newPersonName, isEmpty);
        expect(controller.draft.relation, AddRelativeKind.son);

        controller.setTargetMode(AddTargetMode.existingPerson);
        expect(notifications, greaterThan(2));
      },
    );

    test('rejects a null latest tree and a disappeared pinned owner', () {
      final FamilyTree tree = testTree(
        id: 'stale',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'محمد'),
        ],
      );
      final RelationshipsController controller = RelationshipsController(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      addTearDown(controller.dispose);
      controller.setRelation(AddRelativeKind.daughter);
      controller.setNewPersonName('ليان');

      final AddRelativeSaveResult unavailable = controller.save(
        latestTree: null,
      );
      expect(unavailable, isA<AddRelativeRejected>());
      expect(
        controller.lastProblems.single.code,
        AddRelativeProblemCode.treeMismatch,
      );
      expect(controller.lastSaved, isNull);

      final FamilyTree withoutOwner = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: tree.people
            .where((person) => person.id != PersonId('p1'))
            .toList(growable: false),
      );
      final AddRelativeSaveResult stale = controller.save(
        latestTree: withoutOwner,
      );
      expect(stale, isA<AddRelativeRejected>());
      expect(
        controller.lastProblems.single.code,
        AddRelativeProblemCode.subjectMissing,
      );
      expect(controller.subjectId, PersonId('p1'));
      controller.setNewPersonName('ليان أخرى');
      expect(controller.lastProblems, isEmpty);
    });

    test('saves children repeatedly and clears the other parent selection', () {
      final FamilyTree tree = testTree(
        id: 'children',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'جوهرة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
        ],
      );
      final RelationshipsController controller = RelationshipsController(
        tree: tree,
        subjectId: PersonId('f'),
      );
      addTearDown(controller.dispose);
      controller.setRelation(AddRelativeKind.son);
      controller.setOtherParent(PersonId('m1'));
      controller.setNewPersonName('فهد');
      final AddRelativeSaved first =
          controller.save(latestTree: tree) as AddRelativeSaved;
      expect(controller.draft.otherParentId, isNull);
      expect(controller.plan.otherParent, isNull);
      expect(first.tree.people, hasLength(4));
    });
  });
}
