import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

FamilyTree _personTree(String name, PersonSex? sex) => testTree(
  id: 'add',
  people: <Person>[Person(id: PersonId('p1'), displayName: name, sex: sex)],
);

void main() {
  group('N21 quick add application service', () {
    test('adds the first person to an empty tree and rejects blank names', () {
      final FamilyTree empty = FamilyTree.create(
        id: FamilyTreeId('empty'),
        name: 'عائلة',
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: empty,
        subjectId: null,
      );
      expect(session.plan.isFirstPerson, isTrue);
      expect(session.plan.canSave, isFalse);

      session.setNewPersonName('  أحمد  ');
      final AddRelativePlan plan = session.plan;
      expect(plan.trimmedNewName, 'أحمد');
      expect(plan.canSave, isTrue);

      final AddRelativeSaveResult result = session.save(latestTree: empty);
      expect(result, isA<AddRelativeSaved>());
      final AddRelativeSaved saved = result as AddRelativeSaved;
      expect(saved.firstPerson, isTrue);
      expect(saved.createdPersonId, PersonId('p1'));
      expect(saved.tree.people, hasLength(1));
      expect(saved.tree.people.single.displayName, 'أحمد');
      expect(saved.tree.people.single.sex, isNull);
      expect(saved.tree.parentLinks, isEmpty);
      expect(saved.tree.unions, isEmpty);
      expect(empty.people, isEmpty);

      session.setNewPersonName('   ');
      final AddRelativeSaveResult blank = session.save(latestTree: empty);
      expect(blank, isA<AddRelativeRejected>());
      expect(
        (blank as AddRelativeRejected).problems.map((p) => p.code),
        contains(AddRelativeProblemCode.blankName),
      );
    });

    test('adds a new parent and links an existing parent atomically', () {
      final FamilyTree tree = testTree(
        id: 'parents',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.female, name: 'فاطمة'),
        ],
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.mother);
      session.setNewPersonName('نورة');
      expect(session.plan.canSave, isTrue);
      final AddRelativeSaved first =
          session.save(latestTree: tree) as AddRelativeSaved;
      expect(first.createdPersonId, PersonId('p3'));
      final Person mother = first.tree.personById(PersonId('p3'))!;
      expect(mother.sex, PersonSex.female);
      expect(first.tree.parentLinks, hasLength(1));
      final ParentLink link = first.tree.parentLinks.single;
      expect(link.parentId, PersonId('p3'));
      expect(link.childId, PersonId('p1'));
      expect(link.role, ParentRole.mother);
      expect(link.establishesBiologicalLineage, isTrue);

      // Linking the same role to another existing confirmed mother is rejected
      // without leaving the newly generated person behind.
      final AddRelativeSession conflict = AddRelativeSession(
        tree: first.tree,
        subjectId: PersonId('p1'),
      );
      conflict.setRelation(AddRelativeKind.mother);
      conflict.setNewPersonName('أخرى');
      expect(
        conflict.plan.problems.map(
          (AddRelativeProblem problem) => problem.code,
        ),
        contains(AddRelativeProblemCode.conflictingBiologicalParent),
      );
      final AddRelativeSaveResult rejected = conflict.save(
        latestTree: first.tree,
      );
      expect(rejected, isA<AddRelativeRejected>());
      expect(first.tree.people, hasLength(3));

      // Link an existing person as father without creating a duplicate.
      final AddRelativeSession existing = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      existing.setRelation(AddRelativeKind.father);
      existing.setTargetMode(AddTargetMode.existingPerson);
      existing.setExistingTarget(PersonId('p2'));
      expect(
        existing.plan.problems.map(
          (AddRelativeProblem problem) => problem.code,
        ),
        contains(AddRelativeProblemCode.targetSexConflict),
      );

      final FamilyTree withFather = testTree(
        id: 'parents2',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'محمد'),
        ],
      );
      final AddRelativeSession linkExisting = AddRelativeSession(
        tree: withFather,
        subjectId: PersonId('p1'),
      );
      linkExisting.setRelation(AddRelativeKind.father);
      linkExisting.setTargetMode(AddTargetMode.existingPerson);
      linkExisting.setExistingTarget(PersonId('p2'));
      final AddRelativeSaved linked =
          linkExisting.save(latestTree: withFather) as AddRelativeSaved;
      expect(linked.createdPersonId, isNull);
      expect(linked.linkedPersonId, PersonId('p2'));
      expect(linked.tree.people, hasLength(2));
      expect(linked.tree.parentLinks.single.role, ParentRole.father);
      expect(linked.tree.parentLinks.single.parentId, PersonId('p2'));

      final AddRelativeSession self = AddRelativeSession(
        tree: withFather,
        subjectId: PersonId('p1'),
      );
      self.setRelation(AddRelativeKind.father);
      self.setTargetMode(AddTargetMode.existingPerson);
      self.setExistingTarget(PersonId('p1'));
      expect(
        self.plan.problems.map((p) => p.code),
        contains(AddRelativeProblemCode.targetIsSubject),
      );
    });

    test('B05 adds three children with the recorded mother and resets the other parent', () {
      final FamilyTree tree = testTree(
        id: 'b05',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'جوهرة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
        ],
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setOtherParent(PersonId('m1'));
      session.setNewPersonName('فهد');
      final AddRelativeSaved first =
          session.save(latestTree: tree) as AddRelativeSaved;
      expect(session.subjectId, PersonId('f'));
      expect(session.draft.otherParentId, isNull);
      expect(session.draft.relation, AddRelativeKind.son);
      expect(first.tree.personById(PersonId('p1'))!.sex, PersonSex.male);

      session.setOtherParent(PersonId('m2'));
      session.setNewPersonName('لولوة');
      final AddRelativeSaveResult secondResult = session.save(
        latestTree: first.tree,
      );
      final AddRelativeSaved second = secondResult as AddRelativeSaved;
      expect(session.draft.otherParentId, isNull);

      // Third child: no other parent is chosen, so no step-sibling mother is
      // silently carried over from the previous child.
      session.setNewPersonName('بدر');
      final AddRelativeSaveResult thirdResult = session.save(
        latestTree: second.tree,
      );
      final AddRelativeSaved third = thirdResult as AddRelativeSaved;
      expect(third.tree.people, hasLength(6));
      expect(third.tree.unions, isEmpty);

      List<ParentLink> linksOf(String childId) => third.tree.parentLinks
          .where((ParentLink link) => link.childId == PersonId(childId))
          .toList(growable: false);
      expect(
        linksOf('p1').map((l) => (l.parentId.value, l.role)),
        <(String, ParentRole)>[
          ('f', ParentRole.father),
          ('m1', ParentRole.mother),
        ],
      );
      expect(
        linksOf('p2').map((l) => (l.parentId.value, l.role)),
        <(String, ParentRole)>[
          ('f', ParentRole.father),
          ('m2', ParentRole.mother),
        ],
      );
      expect(
        linksOf('p3').map((l) => (l.parentId.value, l.role)),
        <(String, ParentRole)>[('f', ParentRole.father)],
      );

      // Linking an existing person as a daughter adds only the missing link,
      // and repeating the exact link is rejected.
      final AddRelativeSession linkExisting = AddRelativeSession(
        tree: third.tree,
        subjectId: PersonId('f'),
      );
      linkExisting.setRelation(AddRelativeKind.daughter);
      linkExisting.setTargetMode(AddTargetMode.existingPerson);
      linkExisting.setExistingTarget(PersonId('m2'));
      final AddRelativeSaved linked =
          linkExisting.save(latestTree: third.tree) as AddRelativeSaved;
      expect(linked.tree.people, hasLength(6));
      expect(linked.linkedPersonId, PersonId('m2'));
      expect(
        linked.tree.parentLinks
            .where(
              (ParentLink link) =>
                  link.childId == PersonId('m2') &&
                  link.parentId == PersonId('f') &&
                  link.role == ParentRole.father,
            )
            .length,
        1,
      );
      final AddRelativeSession duplicateLink = AddRelativeSession(
        tree: linked.tree,
        subjectId: PersonId('f'),
      );
      duplicateLink.setRelation(AddRelativeKind.daughter);
      duplicateLink.setTargetMode(AddTargetMode.existingPerson);
      duplicateLink.setExistingTarget(PersonId('m2'));
      expect(
        duplicateLink.plan.problems.map((p) => p.code),
        contains(AddRelativeProblemCode.duplicateParentLink),
      );
    });

    test('unknown parent sex requires explicit roles and never guesses', () {
      final FamilyTree tree = testTree(
        id: 'unknown-sex',
        people: <Person>[
          testPerson('u', name: 'نور'),
          testPerson('o', name: 'سامر'),
        ],
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('u'),
      );
      session.setRelation(AddRelativeKind.daughter);
      session.setOtherParent(PersonId('o'));
      session.setNewPersonName('ليان');
      AddRelativePlan plan = session.plan;
      expect(plan.needsSubjectParentRole, isTrue);
      expect(plan.needsOtherParentRole, isTrue);
      expect(
        plan.problems.map((p) => p.code),
        containsAll(<AddRelativeProblemCode>[
          AddRelativeProblemCode.subjectParentRoleRequired,
          AddRelativeProblemCode.otherParentRoleRequired,
        ]),
      );
      expect(session.save(latestTree: tree), isA<AddRelativeRejected>());

      session.setSubjectParentRole(ParentRole.father);
      session.setOtherParentRole(ParentRole.father);
      plan = session.plan;
      expect(
        plan.problems.map((p) => p.code),
        contains(AddRelativeProblemCode.parentRoleConflict),
      );

      session.setOtherParentRole(ParentRole.mother);
      plan = session.plan;
      expect(plan.canSave, isTrue);
      final AddRelativeSaved saved =
          session.save(latestTree: tree) as AddRelativeSaved;
      final Person child = saved.tree.personById(PersonId('p1'))!;
      expect(child.displayName, 'ليان');
      expect(child.sex, PersonSex.female);
      expect(
        saved.tree.parentLinks.map((l) => (l.parentId.value, l.role)).toSet(),
        <(String, ParentRole)>{
          ('u', ParentRole.father),
          ('o', ParentRole.mother),
        },
      );
    });

    test('spouse relation adds a current union and rejects a duplicate current union', () {
      final FamilyTree tree = testTree(
        id: 'spouse',
        people: <Person>[
          testPerson('s1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('s2', sex: PersonSex.female, name: 'مريم'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 's1', 's2')],
      );
      final AddRelativeSession duplicate = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('s1'),
      );
      duplicate.setRelation(AddRelativeKind.wife);
      duplicate.setTargetMode(AddTargetMode.existingPerson);
      duplicate.setExistingTarget(PersonId('s2'));
      expect(
        duplicate.plan.problems.map((p) => p.code),
        contains(AddRelativeProblemCode.duplicateCurrentUnion),
      );

      final AddRelativeSession add = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('s1'),
      );
      add.setRelation(AddRelativeKind.wife);
      add.setNewPersonName('هدى');
      final AddRelativeSaved saved =
          add.save(latestTree: tree) as AddRelativeSaved;
      final Person wife = saved.tree.personById(PersonId('p1'))!;
      expect(wife.sex, PersonSex.female);
      expect(saved.tree.unions, hasLength(2));
      expect(saved.tree.unions.last.id, UnionId('u2'));
      expect(saved.tree.unions.last.isCurrent, isTrue);
      expect(saved.tree.unions.last.involves(PersonId('p1')), isTrue);
      expect(saved.tree.parentLinks, isEmpty);
    });

    test('siblings use existing confirmed parents or stay explicit claims', () {
      final FamilyTree withParents = testTree(
        id: 'with-parents',
        people: <Person>[
          testPerson('ahmad', sex: PersonSex.male, name: 'أحمد'),
          testPerson('father', sex: PersonSex.male, name: 'محمد'),
          testPerson('mother', sex: PersonSex.female, name: 'فاطمة'),
        ],
        parentLinks: <ParentLink>[
          fatherLink('father', 'ahmad'),
          motherLink('mother', 'ahmad'),
        ],
      );
      final AddRelativeSession sibling = AddRelativeSession(
        tree: withParents,
        subjectId: PersonId('ahmad'),
      );
      sibling.setRelation(AddRelativeKind.fullBrother);
      sibling.setNewPersonName('محمود');
      final AddRelativeSaved saved =
          sibling.save(latestTree: withParents) as AddRelativeSaved;
      final Person mahmoud = saved.tree.personById(PersonId('p1'))!;
      expect(mahmoud.sex, PersonSex.male);
      expect(saved.tree.claims, isEmpty);
      expect(saved.tree.parentLinksOfChild(PersonId('p1')).length, 2);
      final KinshipResolution resolution = KinshipEngine(saved.tree)
          .resolve(centerId: PersonId('ahmad'), targetId: PersonId('p1'));
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primaryCode, RelationCode.fullBrother);

      final FamilyTree noParents = _personTree('سامر', PersonSex.male);
      final AddRelativeSession claimOnly = AddRelativeSession(
        tree: noParents,
        subjectId: PersonId('p1'),
      );
      claimOnly.setRelation(AddRelativeKind.maternalSister);
      claimOnly.setNewPersonName('ليان');
      final AddRelativeSaved claimed =
          claimOnly.save(latestTree: noParents) as AddRelativeSaved;
      expect(claimed.tree.people, hasLength(2));
      expect(claimed.tree.parentLinks, isEmpty);
      expect(claimed.tree.unions, isEmpty);
      expect(claimed.tree.claims, hasLength(1));
      expect(claimed.tree.claims.single.relation, ClaimRelation.maternalSister);
      expect(claimed.tree.claims.single.status, ClaimStatus.declared);
      expect(claimed.tree.personById(PersonId('p2'))!.sex, PersonSex.female);

      final AddRelativeSession sexConflict = AddRelativeSession(
        tree: withParents,
        subjectId: PersonId('ahmad'),
      );
      sexConflict.setRelation(AddRelativeKind.fullBrother);
      sexConflict.setTargetMode(AddTargetMode.existingPerson);
      sexConflict.setExistingTarget(PersonId('mother'));
      expect(
        sexConflict.plan.problems.map((p) => p.code),
        contains(AddRelativeProblemCode.targetSexConflict),
      );
    });

    test('B04 adds a maternal uncle, then mother, confirms siblinghood without fake people or duplicate uncle', () {
      final FamilyTree tree = _personTree('أحمد', PersonSex.male);
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.maternalUncle);
      session.setNewPersonName('سعيد');
      final AddRelativeSaved uncle =
          session.save(latestTree: tree) as AddRelativeSaved;
      expect(uncle.createdPersonId, PersonId('p2'));
      expect(uncle.tree.people, hasLength(2));
      expect(uncle.tree.parentLinks, isEmpty);
      expect(uncle.tree.unions, isEmpty);
      expect(uncle.tree.claims.single.relation, ClaimRelation.maternalUncle);
      expect(uncle.tree.claims.single.status, ClaimStatus.declared);

      session.setRelation(AddRelativeKind.mother);
      session.setNewPersonName('فاطمة');
      final AddRelativeSaved mother =
          session.save(latestTree: uncle.tree) as AddRelativeSaved;
      expect(mother.createdPersonId, PersonId('p3'));
      expect(mother.tree.people, hasLength(3));
      expect(mother.tree.parentLinks, hasLength(1));
      expect(mother.tree.parentLinks.single.role, ParentRole.mother);
      expect(mother.tree.parentLinks.single.childId, PersonId('p1'));
      final AddRelativePlan afterMother = session.plan;
      expect(afterMother.canSave, isFalse);
      expect(afterMother.siblingSuggestions, hasLength(1));
      final AddRelativeSiblingSuggestion suggestion =
          afterMother.siblingSuggestions.single;
      expect(suggestion.parentId, PersonId('p3'));
      expect(suggestion.relativeId, PersonId('p2'));
      expect(suggestion.sourceClaimId, ClaimId('claim-1'));

      final AddRelativeSaveResult confirmResult = session.confirmSibling(
        parentId: suggestion.parentId,
        relativeId: suggestion.relativeId,
        latestTree: mother.tree,
      );
      expect(confirmResult, isA<AddRelativeSaved>());
      final AddRelativeSaved confirmed = confirmResult as AddRelativeSaved;
      expect(confirmed.siblingConfirmed, isTrue);
      expect(confirmed.tree.people, hasLength(3));
      expect(confirmed.tree.parentLinks, hasLength(1));
      expect(confirmed.tree.claims, hasLength(2));
      final RelationClaim siblingClaim = confirmed.tree.claims.last;
      expect(siblingClaim.subjectId, PersonId('p3'));
      expect(siblingClaim.relativeId, PersonId('p2'));
      expect(siblingClaim.relation, ClaimRelation.brotherUnspecified);
      expect(siblingClaim.status, ClaimStatus.declared);
      expect(session.plan.siblingSuggestions, isEmpty);
      expect(session.siblingConfirmedNotice, isTrue);

      final KinshipResolution resolution = KinshipEngine(confirmed.tree)
          .resolve(centerId: PersonId('p1'), targetId: PersonId('p2'));
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primaryCode, RelationCode.maternalUncle);
      expect(
        resolution.meanings
            .where((meaning) => meaning.code == RelationCode.maternalUncle)
            .length,
        1,
      );

      final AddRelativeSaveResult again = session.confirmSibling(
        parentId: suggestion.parentId,
        relativeId: suggestion.relativeId,
        latestTree: confirmed.tree,
      );
      expect(again, isA<AddRelativeRejected>());
    });

    test('U01 pins the second Ahmad, shows identity and similar-name cues, and preserves the first Ahmad', () {
      final QaFamilyDataset dataset = QaFamilyDataset.load();
      final FamilyTree unknown = domainTreeFromFixture(
        dataset.treeById('unknown')!,
      );
      expect(unknown.personById(PersonId('p3'))!.displayName, 'أحمد');
      expect(unknown.personById(PersonId('p4'))!.displayName, 'أحمد');

      final AddRelativeSession session = AddRelativeSession(
        tree: unknown,
        subjectId: PersonId('p4'),
      );
      final AddRelativePlan plan = session.plan;
      expect(plan.subjectId, PersonId('p4'));
      expect(plan.subjectEntry?.person.displayName, 'أحمد');
      expect(plan.subjectHasSimilarName, isTrue);
      expect(
        plan.subjectSimilarEntries.map((entry) => entry.person.id),
        contains(PersonId('p3')),
      );

      session.setRelation(AddRelativeKind.daughter);
      session.setNewPersonName('هدى');
      final AddRelativeSaved saved =
          session.save(latestTree: unknown) as AddRelativeSaved;
      expect(saved.subjectId, PersonId('p4'));
      expect(saved.createdPersonId, PersonId('p5'));
      expect(saved.tree.people, hasLength(5));
      expect(
        saved.tree
            .parentLinksOfChild(PersonId('p1'))
            .map((link) => link.parentId),
        <PersonId>[PersonId('p3')],
      );
      expect(
        saved.tree
            .parentLinksOfChild(PersonId('p2'))
            .map((link) => link.parentId),
        <PersonId>[PersonId('p3')],
      );
      expect(
        saved.tree
            .parentLinksOfChild(PersonId('p5'))
            .map((link) => link.parentId),
        <PersonId>[PersonId('p4')],
      );
      expect(saved.tree.parentLinksOfChild(PersonId('p4')), isEmpty);
      expect(saved.tree.personById(PersonId('p3'))!.displayName, 'أحمد');
      expect(saved.tree.personById(PersonId('p4'))!.displayName, 'أحمد');
    });

    test(
      'U01 stops without redirect when the pinned owner disappears before save',
      () {
        final QaFamilyDataset dataset = QaFamilyDataset.load();
        final FamilyTree unknown = domainTreeFromFixture(
          dataset.treeById('unknown')!,
        );
        final FamilyTree withoutSecondAhmad = FamilyTree.fromParts(
          id: unknown.id,
          name: unknown.name,
          people: unknown.people
              .where((person) => person.id != PersonId('p4'))
              .toList(growable: false),
          parentLinks: unknown.parentLinks,
          unions: unknown.unions,
        );
        final AddRelativeSession session = AddRelativeSession(
          tree: unknown,
          subjectId: PersonId('p4'),
        );
        session.setRelation(AddRelativeKind.son);
        session.setNewPersonName('ابن');
        expect(session.plan.canSave, isTrue);

        final AddRelativeSaveResult result = session.save(
          latestTree: withoutSecondAhmad,
        );
        expect(result, isA<AddRelativeRejected>());
        final AddRelativeRejected rejected = result as AddRelativeRejected;
        expect(
          rejected.problems.map((problem) => problem.code),
          contains(AddRelativeProblemCode.subjectMissing),
        );
        expect(withoutSecondAhmad.people, hasLength(3));
        expect(
          withoutSecondAhmad.people.any(
            (person) => person.id == PersonId('p5'),
          ),
          isFalse,
        );
        expect(session.subjectId, PersonId('p4'));
        expect(session.tree.people, hasLength(4));

        final FamilyTree otherTree = FamilyTree.fromParts(
          id: FamilyTreeId('other'),
          name: 'other',
          people: unknown.people,
        );
        final AddRelativeSaveResult mismatch = session.save(
          latestTree: otherTree,
        );
        expect(
          (mismatch as AddRelativeRejected).problems.single.code,
          AddRelativeProblemCode.treeMismatch,
        );
      },
    );

    test('similar-name cues include identifiers and confirmed parent names and can link existing', () {
      final FamilyTree tree = testTree(
        id: 'similar',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p2', sex: PersonSex.male, name: 'محمد'),
          testPerson('p3', sex: PersonSex.male, name: 'سامر'),
        ],
        parentLinks: <ParentLink>[fatherLink('p2', 'p1')],
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('p3'),
      );
      session.setRelation(AddRelativeKind.brotherUnspecified);
      session.setNewPersonName('احمد');
      final AddRelativePlan plan = session.plan;
      expect(plan.hasSimilarNewName, isTrue);
      final entry = plan.similarNewNameEntries.single;
      expect(entry.person.id, PersonId('p1'));
      expect(entry.fatherNames, <String>['محمد']);
      expect(entry.motherNames, isEmpty);

      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('p1'));
      final AddRelativeSaved saved =
          session.save(latestTree: tree) as AddRelativeSaved;
      expect(saved.createdPersonId, isNull);
      expect(saved.linkedPersonId, PersonId('p1'));
      expect(saved.tree.people, hasLength(3));
      expect(saved.tree.claims.single.relativeId, PersonId('p1'));
      expect(
        saved.tree.claims.single.relation,
        ClaimRelation.brotherUnspecified,
      );

      final AddRelativeSession missing = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('p3'),
      );
      missing.setRelation(AddRelativeKind.brotherUnspecified);
      missing.setTargetMode(AddTargetMode.existingPerson);
      expect(
        missing.plan.problems.map((p) => p.code),
        contains(AddRelativeProblemCode.targetMissing),
      );
    });
  });
}
