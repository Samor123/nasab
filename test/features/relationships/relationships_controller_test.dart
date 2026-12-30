import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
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

        final AddPersonSaved saved =
            controller.save(latestTree: tree) as AddPersonSaved;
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

      final AddPersonSaveResult unavailable = controller.save(latestTree: null);
      expect(unavailable, isA<AddPersonRejected>());
      expect(
        controller.lastProblems.single.code,
        AddPersonProblemCode.treeMismatch,
      );
      expect(controller.lastSaved, isNull);

      final FamilyTree withoutOwner = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        people: tree.people
            .where((person) => person.id != PersonId('p1'))
            .toList(growable: false),
      );
      final AddPersonSaveResult stale = controller.save(
        latestTree: withoutOwner,
      );
      expect(stale, isA<AddPersonRejected>());
      expect(
        controller.lastProblems.single.code,
        AddPersonProblemCode.subjectMissing,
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
      final AddPersonSaved first =
          controller.save(latestTree: tree) as AddPersonSaved;
      expect(controller.draft.otherParentId, isNull);
      expect(controller.plan.otherParent, isNull);
      expect(first.tree.people, hasLength(4));
      expect(
        controller.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
      expect(
        controller.sameOtherParentSuggestion?.otherParentId,
        PersonId('m1'),
      );
      expect(controller.lastSaved, isNotNull);

      // Normal draft edits clear the saved banner but keep the independent
      // suggestion so typing the next child name does not hide it.
      controller.setNewPersonName('لولوة');
      expect(controller.lastSaved, isNull);
      expect(controller.lastProblems, isEmpty);
      expect(
        controller.sameOtherParentSuggestion?.otherParentId,
        PersonId('m1'),
      );
      expect(
        controller.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
      expect(controller.isDirty, isTrue);

      expect(controller.useSameOtherParentSuggestion(), isTrue);
      expect(controller.sameOtherParentSuggestion, isNull);
      expect(controller.draft.otherParentId, PersonId('m1'));
      expect(
        controller.draft.otherParentChoice,
        AddPersonOtherParentChoice.existing,
      );
      expect(controller.useSameOtherParentSuggestion(), isFalse);
      final AddPersonSaved second =
          controller.save(latestTree: controller.tree) as AddPersonSaved;
      expect(
        controller.sameOtherParentSuggestion?.otherParentId,
        PersonId('m1'),
      );
      expect(controller.lastSaved, second);
      expect(controller.dismissSameOtherParentSuggestion(), isTrue);
      expect(controller.sameOtherParentSuggestion, isNull);
      expect(controller.lastSaved, second);
      controller.setOtherParentNewPerson();
      expect(controller.lastSaved, isNull);
      controller.setOtherParentNewName('أم');
      expect(controller.plan.trimmedOtherParentNewName, 'أم');
      controller.setOtherParentUnknown();
      expect(
        controller.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
    });

    test('F13 shared-parent controller notifies once per effective change and clears results', () {
      final FamilyTree tree = testTree(
        id: 'controller-shared',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'نورة'),
          testPerson('p3', sex: PersonSex.male, name: 'خالد'),
          testPerson('p4', sex: PersonSex.female, name: 'سلمى'),
        ],
      );
      final RelationshipsController controller = RelationshipsController(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);
      controller.setRelation(AddRelativeKind.fullSister);
      expect(notifications, 1);
      controller.setSharedParentUnknown(ParentRole.father);
      expect(notifications, 2);
      controller.setSharedParentUnknown(ParentRole.father);
      expect(notifications, 2);
      controller.setSharedParentNewPerson(ParentRole.father);
      expect(notifications, 3);
      controller.setSharedParentNewPerson(ParentRole.father);
      expect(notifications, 3);
      controller.setSharedParentNewName(ParentRole.father, 'أب');
      expect(notifications, 4);
      controller.setSharedParentNewName(ParentRole.father, 'أب');
      expect(notifications, 4);
      controller.setSharedParentNewName(ParentRole.father, 'أب ثانٍ');
      expect(notifications, 5);
      controller.setSharedParentExisting(ParentRole.mother, PersonId('p4'));
      expect(notifications, 6);
      controller.setSharedParentExisting(ParentRole.mother, PersonId('p4'));
      expect(notifications, 6);
      controller.setSharedParentExisting(ParentRole.mother, PersonId('p2'));
      expect(notifications, 7);
      controller.setTargetMode(AddTargetMode.existingPerson);
      expect(notifications, 8);
      controller.setExistingTarget(PersonId('p2'));
      expect(notifications, 9);
      expect(
        controller.draft.sharedFatherChoice,
        AddPersonSharedParentChoice.unset,
      );
      expect(
        controller.draft.sharedMotherChoice,
        AddPersonSharedParentChoice.unset,
      );

      // Result invalidation on an effective change and clearing on rejection.
      controller.setSharedParentUnknown(ParentRole.father);
      controller.setSharedParentUnknown(ParentRole.mother);
      final AddPersonSaved saved =
          controller.save(latestTree: tree) as AddPersonSaved;
      expect(controller.lastSaved, saved);
      expect(controller.lastProblems, isEmpty);
      controller.setSharedParentNewPerson(ParentRole.father);
      expect(controller.lastSaved, isNull);
      controller.setSharedParentNewName(ParentRole.father, 'أب');
      expect(controller.save(latestTree: null), isA<AddPersonRejected>());
      expect(
        controller.lastProblems.single.code,
        AddPersonProblemCode.treeMismatch,
      );
      controller.setSharedParentUnknown(ParentRole.father);
      expect(controller.lastProblems, isEmpty);
      expect(controller.lastSaved, isNull);
    });

    test(
      'spouse shortcuts and transient state update through the controller',
      () {
        final FamilyTree tree = testTree(
          id: 'controller-spouse',
          people: <Person>[
            testPerson('f', sex: PersonSex.male, name: 'سالم'),
            testPerson('w', sex: PersonSex.female, name: 'نورة'),
          ],
        );
        final RelationshipsController controller = RelationshipsController(
          tree: tree,
          subjectId: PersonId('f'),
        );
        addTearDown(controller.dispose);
        controller.setRelation(AddRelativeKind.wife);
        controller.setTargetMode(AddTargetMode.existingPerson);
        controller.setExistingTarget(PersonId('w'));
        controller.save(latestTree: tree);
        expect(controller.spouseShortcutSpouseId, PersonId('w'));
        expect(controller.lastSaved?.savedSpouseId, PersonId('w'));
        expect(controller.isDirty, isFalse);

        controller.setNewPersonName('اسم');
        expect(controller.spouseShortcutSpouseId, isNull);
        expect(controller.lastSaved, isNull);
        expect(controller.useSpouseShortcut(AddRelativeKind.son), isFalse);

        final RelationshipsController second = RelationshipsController(
          tree: tree,
          subjectId: PersonId('f'),
        );
        addTearDown(second.dispose);
        second.setRelation(AddRelativeKind.wife);
        second.setTargetMode(AddTargetMode.existingPerson);
        second.setExistingTarget(PersonId('w'));
        second.save(latestTree: tree);
        expect(second.useSpouseShortcut(AddRelativeKind.son), isTrue);
        expect(second.spouseShortcutSpouseId, isNull);
        expect(second.lastSaved, isNull);
        expect(second.draft.relation, AddRelativeKind.son);
        expect(second.draft.targetMode, AddTargetMode.newPerson);
        expect(second.draft.otherParentId, PersonId('w'));
        expect(second.isDirty, isTrue);

        // Leaving child relation clears suggestion and shortcuts at session level.
        second.setNewPersonName('فهد');
        second.save(latestTree: second.tree);
        expect(second.sameOtherParentSuggestion?.otherParentId, PersonId('w'));
        second.setRelation(AddRelativeKind.daughter);
        second.setRelation(AddRelativeKind.wife);
        expect(second.sameOtherParentSuggestion, isNull);
      },
    );
  });
}
