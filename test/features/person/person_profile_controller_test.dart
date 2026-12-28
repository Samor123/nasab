import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/person_profile.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/person/state/person_controller.dart';

FamilyTree _tree({String id = 'profile-tree', bool includeTarget = true}) =>
    FamilyTree.fromParts(
      id: FamilyTreeId(id),
      name: 'شجرة تجريبية',
      ownerId: PersonId(includeTarget ? 'p1' : 'p2'),
      people: <Person>[
        if (includeTarget) Person(id: PersonId('p1'), displayName: 'سالم'),
        Person(id: PersonId('p2'), displayName: 'فاطمة'),
      ],
    );

void main() {
  group('PersonProfileController', () {
    test('initializes from the pinned person and notifies once per change', () {
      final PersonProfileController controller = PersonProfileController(
        tree: _tree(),
        personId: PersonId('p1'),
      );
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.personId, PersonId('p1'));
      expect(controller.treeId, FamilyTreeId('profile-tree'));
      expect(controller.person?.displayName, 'سالم');
      expect(controller.draft.displayName, 'سالم');
      expect(controller.draft.birthDate.hasDate, isFalse);

      controller.setDisplayName('سالم');
      expect(notifications, 0);
      controller.setDisplayName('سالم المحدّث');
      expect(controller.draft.displayName, 'سالم المحدّث');
      expect(notifications, 1);

      controller.setSex(PersonSex.male);
      controller.setSex(null);
      controller.setSex(null);
      expect(controller.draft.sex, isNull);
      expect(notifications, 3);

      controller.setLifeStatus(PersonLifeStatus.deceased);
      controller.setBirthPlace('جدة');
      controller.setDeathPlace('مكة');
      controller.setOccupation('مهندس');
      controller.setEducation('جامعي');
      controller.setResidence('الرياض');
      controller.setBio('سيرة');
      controller.setNotes('ملاحظة');
      controller.setPhotoRef('synthetic-photo');
      expect(controller.draft.birthPlace, 'جدة');
      expect(controller.draft.deathPlace, 'مكة');
      expect(controller.draft.occupation, 'مهندس');
      expect(controller.draft.education, 'جامعي');
      expect(controller.draft.residence, 'الرياض');
      expect(controller.draft.bio, 'سيرة');
      expect(controller.draft.notes, 'ملاحظة');
      expect(controller.draft.photoRef, 'synthetic-photo');
      expect(notifications, 12);
    });

    test('saves against latest tree and clears result on next edit', () {
      final FamilyTree tree = _tree();
      final PersonProfileController controller = PersonProfileController(
        tree: tree,
        personId: PersonId('p1'),
      );
      addTearDown(controller.dispose);

      controller.setDisplayName('سالم المحدّث');
      final PersonProfileSaveResult result = controller.save(latestTree: tree);
      expect(result, isA<PersonProfileSaved>());
      expect(controller.lastSaved, isA<PersonProfileSaved>());
      expect(controller.lastProblems, isEmpty);
      expect(controller.lastSaved!.person.displayName, 'سالم المحدّث');

      controller.setDisplayName('اسم آخر');
      expect(controller.lastSaved, isNull);
      expect(controller.lastProblems, isEmpty);
    });

    test(
      'rejects null, mismatched or missing latest tree without redirect',
      () {
        final FamilyTree tree = _tree();
        final PersonProfileController controller = PersonProfileController(
          tree: tree,
          personId: PersonId('p1'),
        );
        addTearDown(controller.dispose);

        expect(controller.save(latestTree: null), isA<PersonProfileRejected>());
        expect(controller.lastProblems, <PersonProfileProblem>[
          const PersonProfileProblem(PersonProfileProblemCode.treeMismatch),
        ]);
        expect(controller.lastSaved, isNull);

        expect(
          controller.save(latestTree: _tree(id: 'other-tree')),
          isA<PersonProfileRejected>(),
        );
        expect(
          controller.lastProblems.single.code,
          PersonProfileProblemCode.treeMismatch,
        );

        expect(
          controller.save(latestTree: _tree(includeTarget: false)),
          isA<PersonProfileRejected>(),
        );
        expect(
          controller.lastProblems.single.code,
          PersonProfileProblemCode.personMissing,
        );
        expect(controller.personId, PersonId('p1'));
      },
    );
  });
}
