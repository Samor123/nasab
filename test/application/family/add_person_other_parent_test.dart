import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import '../../support/kinship_builders.dart';

Set<AddPersonProblemCode> _codes(AddPersonPlan plan) =>
    plan.problems.map((AddPersonProblem problem) => problem.code).toSet();

List<String> _partnerIds(AddPersonPlan plan) => plan.otherParentPartners
    .map((AddOtherParentPartnerOption option) => option.personId.value)
    .toList(growable: false);

List<String> _coParentIds(AddPersonPlan plan) => plan.otherParentCoParents
    .map((AddOtherParentCoParentOption option) => option.personId.value)
    .toList(growable: false);

void main() {
  group('F10 other-parent aware add flow', () {
    test('partner chips cover all states, pick one representative union, sort naturally, and ignore input order', () {
      final List<Person> people = <Person>[
        testPerson('s', sex: PersonSex.male, name: 'سالم'),
        testPerson('wA', sex: PersonSex.female, name: 'ألف'),
        testPerson('wB', sex: PersonSex.female, name: 'باء'),
        testPerson('wContracted', sex: PersonSex.female, name: 'معقود'),
        testPerson('maleP', sex: PersonSex.male, name: 'ذكر'),
        testPerson('wRevoc', sex: PersonSex.female, name: 'رجعي'),
        testPerson('wIrrev', sex: PersonSex.female, name: 'بائن'),
        testPerson('wWaiting', sex: PersonSex.female, name: 'عدة'),
        testPerson('wWidowed', sex: PersonSex.female, name: 'ترمل'),
        testPerson('wUnknown', sex: PersonSex.female, name: 'مجهولة'),
        testPerson('unknownP', name: 'مجهول الجنس'),
      ];
      final List<UnionPeriod> unions = <UnionPeriod>[
        testUnion('u10', 's', 'wB'),
        testUnion('u2', 's', 'wA'),
        // Same partner: lower-priority and later-id unions must not replace
        // the representative current u2.
        testUnion('u1', 's', 'wA', state: UnionState.contracted),
        testUnion('u11', 's', 'wA', state: UnionState.widowed),
        testUnion('u3', 's', 'wContracted', state: UnionState.contracted),
        testUnion('u12', 's', 'wContracted', state: UnionState.waitingPeriod),
        testUnion('u20', 's', 'maleP', state: UnionState.contracted),
        testUnion('u4', 's', 'wRevoc', state: UnionState.revocablyDivorced),
        testUnion('u5', 's', 'wIrrev', state: UnionState.irrevocablyDivorced),
        testUnion('u6', 's', 'wWaiting', state: UnionState.waitingPeriod),
        testUnion('u14', 's', 'wWidowed', state: UnionState.widowed),
        testUnion('u7', 's', 'wWidowed', state: UnionState.widowed),
        testUnion('u8', 's', 'wUnknown', state: UnionState.unknown),
        testUnion('u21', 's', 'unknownP', state: UnionState.unknown),
      ];
      final FamilyTree forward = testTree(
        id: 'partners-forward',
        people: people,
        unions: unions,
      );
      final FamilyTree reversed = testTree(
        id: 'partners-reversed',
        people: people.reversed.toList(),
        unions: unions.reversed.toList(),
      );

      const List<String> expectedOrder = <String>[
        'wA',
        'wB',
        'wContracted',
        'maleP',
        'wRevoc',
        'wIrrev',
        'wWaiting',
        'wWidowed',
        'wUnknown',
        'unknownP',
      ];
      for (final FamilyTree tree in <FamilyTree>[forward, reversed]) {
        final AddPersonSession session = AddPersonSession(
          tree: tree,
          subjectId: PersonId('s'),
        );
        session.setRelation(AddRelativeKind.son);
        final AddPersonPlan plan = session.plan;
        expect(plan.otherParentRole, ParentRole.mother);
        expect(_partnerIds(plan), expectedOrder);
        final Map<String, AddOtherParentPartnerOption> byId =
            <String, AddOtherParentPartnerOption>{
              for (final AddOtherParentPartnerOption option
                  in plan.otherParentPartners)
                option.personId.value: option,
            };
        expect(byId['wA']!.unionId, UnionId('u2'));
        expect(byId['wA']!.unionState, UnionState.current);
        expect(byId['wWidowed']!.unionId, UnionId('u7'));
        expect(
          byId.values.map((AddOtherParentPartnerOption o) => o.unionState),
          <UnionState>[
            UnionState.current,
            UnionState.current,
            UnionState.contracted,
            UnionState.contracted,
            UnionState.revocablyDivorced,
            UnionState.irrevocablyDivorced,
            UnionState.waitingPeriod,
            UnionState.widowed,
            UnionState.unknown,
            UnionState.unknown,
          ],
        );
        expect(byId['maleP']!.enabled, isFalse);
        expect(
          byId['maleP']!.disabledReason,
          AddPersonProblemCode.parentRoleConflict,
        );
        expect(byId['unknownP']!.enabled, isFalse);
        expect(
          byId['unknownP']!.disabledReason,
          AddPersonProblemCode.unknownParentSex,
        );
        expect(byId['wA']!.enabled, isTrue);
      }
    });

    test('co-parents use confirmed biological links only, exclude partners, and sort deterministically', () {
      final List<Person> people = <Person>[
        testPerson('s', sex: PersonSex.male, name: 'سالم'),
        testPerson('cpPartner', sex: PersonSex.female, name: 'شريكة'),
        testPerson('cp10', sex: PersonSex.female, name: 'آمنة'),
        testPerson('cp2', sex: PersonSex.female, name: 'آمنة'),
        testPerson('cpZ', sex: PersonSex.female, name: 'زينب'),
        testPerson('cpGhost', sex: PersonSex.female, name: 'وهمية'),
        testPerson('cpAdoptive', sex: PersonSex.female, name: 'متبناة'),
        for (int i = 1; i <= 7; i++)
          testPerson('c$i', sex: PersonSex.male, name: 'طفل $i'),
      ];
      final List<ParentLink> links = <ParentLink>[
        // cp10 and cp2 share children with s through confirmed links.
        fatherLink('s', 'c1'),
        motherLink('cp10', 'c1'),
        fatherLink('s', 'c2'),
        motherLink('cp2', 'c2'),
        // Duplicate co-parent across two children is unified once.
        fatherLink('s', 'c3'),
        motherLink('cp10', 'c3'),
        // cpPartner is already a partner and must not repeat as co-parent.
        fatherLink('s', 'c4'),
        motherLink('cpPartner', 'c4'),
        // cpZ is another confirmed co-parent.
        fatherLink('s', 'c5'),
        motherLink('cpZ', 'c5'),
        // Non-confirmed or non-biological links never create co-parents.
        fatherLink('s', 'c6'),
        testLink(
          parentId: 'cpGhost',
          childId: 'c6',
          role: ParentRole.mother,
          status: ParentLinkStatus.provisional,
        ),
        fatherLink('s', 'c7'),
        testLink(
          parentId: 'cpAdoptive',
          childId: 'c7',
          role: ParentRole.mother,
          type: ParentLinkType.adoptive,
        ),
      ];
      final FamilyTree tree = testTree(
        id: 'coparents',
        people: people,
        parentLinks: links,
        unions: <UnionPeriod>[testUnion('u1', 's', 'cpPartner')],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('s'),
      );
      session.setRelation(AddRelativeKind.son);
      final AddPersonPlan plan = session.plan;
      expect(_partnerIds(plan), <String>['cpPartner']);
      expect(_coParentIds(plan), <String>['cp2', 'cp10', 'cpZ']);
      expect(
        plan.otherParentCoParents
            .map((AddOtherParentCoParentOption option) => option.role)
            .toSet(),
        <ParentRole>{ParentRole.mother},
      );
      expect(
        plan.otherParentCoParents.every(
          (AddOtherParentCoParentOption option) => option.enabled,
        ),
        isTrue,
      );
      // No union or marriage is inferred for co-parents (K01).
      expect(plan.otherParentHasExistingCurrentUnion, isFalse);
      expect(plan.canLinkOtherParentsAsSpouse, isFalse);
    });

    test('new other parent requires a trimmed name, gets the opposite sex, warns on actionable similar names, and links biologically', () {
      final FamilyTree tree = testTree(
        id: 'new-parent',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('nura', sex: PersonSex.female, name: 'نورة'),
          testPerson('nuraMale', sex: PersonSex.male, name: 'نورة'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setNewPersonName('فهد');
      session.setOtherParentNewPerson();
      final AddPersonPlan blankPlan = session.plan;
      expect(blankPlan.canSave, isFalse);
      expect(
        _codes(blankPlan),
        contains(AddPersonProblemCode.otherParentNameRequired),
      );
      expect(
        blankPlan.problems
            .firstWhere(
              (AddPersonProblem problem) =>
                  problem.code == AddPersonProblemCode.otherParentNameRequired,
            )
            .field,
        AddPersonProblemField.otherParentNewName,
      );
      expect(blankPlan.otherParentRole, ParentRole.mother);
      expect(blankPlan.otherParentNewSex, PersonSex.female);

      // Whitespace only is still empty after trim.
      session.setOtherParentNewName('   ');
      expect(
        _codes(session.plan),
        contains(AddPersonProblemCode.otherParentNameRequired),
      );
      expect(session.plan.canSave, isFalse);

      session.setOtherParentNewName('  نورة  ');
      final AddPersonPlan plan = session.plan;
      expect(plan.canSave, isTrue, reason: '${plan.problems}');
      expect(plan.trimmedOtherParentNewName, 'نورة');
      expect(plan.otherParentNewSex, PersonSex.female);
      expect(
        plan.otherParentNewSimilarEntries.map((entry) => entry.person.id),
        <PersonId>[PersonId('nura')],
      );
      expect(
        plan.otherParentNewSimilarEntries.single.person.sex,
        PersonSex.female,
      );

      final AddPersonSaved saved =
          session.save(latestTree: tree) as AddPersonSaved;
      final FamilyTree result = saved.tree;
      expect(saved.createdPersonId, PersonId('p1'));
      expect(saved.savedOtherParentId, PersonId('p2'));
      final Person child = result.personById(PersonId('p1'))!;
      final Person otherParent = result.personById(PersonId('p2'))!;
      expect(child.displayName, 'فهد');
      expect(child.sex, PersonSex.male);
      expect(otherParent.displayName, 'نورة');
      expect(otherParent.sex, PersonSex.female);
      expect(
        result
            .parentLinksOfChild(PersonId('p1'))
            .map((link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('f'), ParentRole.father),
          (PersonId('p2'), ParentRole.mother),
        },
      );
      expect(result.unions, isEmpty);
      expect(saved.savedSpouseId, isNull);
    });

    test('existing target child adds linked existing and new other parents with deterministic first-gap ids', () {
      final FamilyTree base = testTree(
        id: 'existing-target-parent',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('p3', sex: PersonSex.male, name: 'فهد'),
          testPerson('m1', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final AddPersonSession existingParent = AddPersonSession(
        tree: base,
        subjectId: PersonId('f'),
      );
      existingParent.setRelation(AddRelativeKind.son);
      existingParent.setTargetMode(AddTargetMode.existingPerson);
      existingParent.setExistingTarget(PersonId('p3'));
      expect(
        existingParent.plan.canSave,
        isTrue,
        reason: '${existingParent.plan.problems}',
      );
      existingParent.setOtherParent(PersonId('m1'));
      final AddPersonSaved linked =
          existingParent.save(latestTree: base) as AddPersonSaved;
      expect(linked.createdPersonId, isNull);
      expect(linked.savedOtherParentId, PersonId('m1'));
      expect(linked.tree.people, hasLength(3));
      expect(
        linked.tree
            .parentLinksOfChild(PersonId('p3'))
            .map((link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('f'), ParentRole.father),
          (PersonId('m1'), ParentRole.mother),
        },
      );
      expect(linked.tree.personById(PersonId('p3'))!.displayName, 'فهد');
      expect(linked.tree.unions, isEmpty);

      // The same existing target with the union option on records one current
      // union with null dates and still adds the missing parent link.
      final AddPersonSession existingWithUnion = AddPersonSession(
        tree: base,
        subjectId: PersonId('f'),
      );
      existingWithUnion.setRelation(AddRelativeKind.son);
      existingWithUnion.setTargetMode(AddTargetMode.existingPerson);
      existingWithUnion.setExistingTarget(PersonId('p3'));
      existingWithUnion.setOtherParent(PersonId('m1'));
      expect(existingWithUnion.plan.willCreateOtherParentsUnion, isFalse);
      existingWithUnion.setLinkParentsAsCurrentSpouse(true);
      expect(existingWithUnion.plan.willCreateOtherParentsUnion, isTrue);
      expect(
        existingWithUnion.plan.canSave,
        isTrue,
        reason: '${existingWithUnion.plan.problems}',
      );
      final AddPersonSaved linkedUnion =
          existingWithUnion.save(latestTree: base) as AddPersonSaved;
      expect(linkedUnion.tree.unions, hasLength(1));
      final UnionPeriod union = linkedUnion.tree.unions.single;
      expect(union.id, UnionId('u1'));
      expect(union.state, UnionState.current);
      expect(union.start, isNull);
      expect(union.end, isNull);
      expect(union.involves(PersonId('f')), isTrue);
      expect(union.involves(PersonId('m1')), isTrue);
      expect(
        linkedUnion.tree
            .parentLinksOfChild(PersonId('p3'))
            .map((link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('f'), ParentRole.father),
          (PersonId('m1'), ParentRole.mother),
        },
      );
      expect(existingWithUnion.draft.linkParentsAsCurrentSpouse, isFalse);

      // New other parent with an existing child uses the first free pM id.
      final AddPersonSession newParent = AddPersonSession(
        tree: base,
        subjectId: PersonId('f'),
      );
      newParent.setRelation(AddRelativeKind.son);
      newParent.setTargetMode(AddTargetMode.existingPerson);
      newParent.setExistingTarget(PersonId('p3'));
      newParent.setOtherParentNewPerson();
      newParent.setOtherParentNewName('  أم جديدة  ');
      expect(
        newParent.plan.canSave,
        isTrue,
        reason: '${newParent.plan.problems}',
      );
      final AddPersonSaved created =
          newParent.save(latestTree: base) as AddPersonSaved;
      expect(created.createdPersonId, isNull);
      expect(created.savedOtherParentId, PersonId('p1'));
      expect(
        created.tree.people.map((Person p) => p.id.value).toSet(),
        <String>{'f', 'p3', 'm1', 'p1'},
      );
      final Person newMother = created.tree.personById(PersonId('p1'))!;
      expect(newMother.displayName, 'أم جديدة');
      expect(newMother.sex, PersonSex.female);
      expect(
        created.tree
            .parentLinksOfChild(PersonId('p3'))
            .map((link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('f'), ParentRole.father),
          (PersonId('p1'), ParentRole.mother),
        },
      );
      expect(created.tree.unions, isEmpty);
    });

    test('existing target child rejects conflicting, duplicate, same-subject, and wrong-sex other parents', () {
      final FamilyTree tree = testTree(
        id: 'existing-conflicts',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('c', sex: PersonSex.male, name: 'فهد'),
          testPerson('m1', sex: PersonSex.female, name: 'نورة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
          testPerson('x', sex: PersonSex.male, name: 'خالد'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 'c'), motherLink('m1', 'c')],
      );
      AddPersonSession session() {
        final AddPersonSession s = AddPersonSession(
          tree: tree,
          subjectId: PersonId('f'),
        );
        s.setRelation(AddRelativeKind.son);
        s.setTargetMode(AddTargetMode.existingPerson);
        s.setExistingTarget(PersonId('c'));
        return s;
      }

      final AddPersonSession different = session();
      different.setOtherParent(PersonId('m2'));
      expect(
        _codes(different.plan),
        contains(AddPersonProblemCode.conflictingBiologicalParent),
      );

      final AddPersonSession duplicate = session();
      duplicate.setOtherParent(PersonId('m1'));
      expect(
        _codes(duplicate.plan),
        contains(AddPersonProblemCode.duplicateParentLink),
      );

      final AddPersonSession newParent = session();
      newParent.setOtherParentNewPerson();
      newParent.setOtherParentNewName('أم ثالثة');
      expect(
        _codes(newParent.plan),
        contains(AddPersonProblemCode.conflictingBiologicalParent),
      );

      final AddPersonSession sameSubject = session();
      sameSubject.setOtherParent(PersonId('f'));
      expect(
        _codes(sameSubject.plan),
        contains(AddPersonProblemCode.otherParentSameAsSubject),
      );

      final AddPersonSession wrongSex = session();
      wrongSex.setOtherParent(PersonId('x'));
      expect(
        _codes(wrongSex.plan),
        contains(AddPersonProblemCode.parentRoleConflict),
      );

      final AddPersonSession targetItself = session();
      targetItself.setExistingTarget(PersonId('m2'));
      targetItself.setOtherParent(PersonId('m2'));
      expect(
        _codes(targetItself.plan),
        contains(AddPersonProblemCode.otherParentIsTarget),
      );
    });

    test('opposite parent row unifies with matching other parent, rejects conflicts with rowKey, and stays allowed alone with unknown', () {
      final FamilyTree tree = testTree(
        id: 'rows-f10',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'نورة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
        ],
      );
      final AddPersonSession conflict = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      conflict.setRelation(AddRelativeKind.son);
      conflict.setNewPersonName('فهد');
      final int rowKey = conflict.addRow(AddPersonRelativeKind.mother);
      conflict.setRowExistingPerson(rowKey, PersonId('m1'));
      conflict.setOtherParent(PersonId('m2'));
      final AddPersonProblem rowProblem = conflict.plan.problems.firstWhere(
        (AddPersonProblem problem) =>
            problem.code == AddPersonProblemCode.conflictingBiologicalParent,
      );
      expect(rowProblem.rowKey, rowKey);

      final AddPersonSession unknownOnly = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      unknownOnly.setRelation(AddRelativeKind.son);
      unknownOnly.setNewPersonName('فهد');
      final int unknownRowKey = unknownOnly.addRow(
        AddPersonRelativeKind.mother,
      );
      unknownOnly.setRowName(unknownRowKey, 'أم من صف');
      expect(
        unknownOnly.plan.canSave,
        isTrue,
        reason: '${unknownOnly.plan.problems}',
      );
      final AddPersonSaved saved =
          unknownOnly.save(latestTree: tree) as AddPersonSaved;
      expect(saved.createdPersonId, PersonId('p1'));
      expect(saved.tree.personById(PersonId('p2'))!.displayName, 'أم من صف');
      expect(
        saved.tree
            .parentLinksOfChild(PersonId('p1'))
            .map((link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('f'), ParentRole.father),
          (PersonId('p2'), ParentRole.mother),
        },
      );
      expect(saved.savedOtherParentId, isNull);
      expect(unknownOnly.sameOtherParentSuggestion, isNull);
    });

    test('ids skip gaps and atomic rejection keeps the tree untouched', () {
      final FamilyTree gapTree = testTree(
        id: 'ids-f10',
        people: <Person>[
          testPerson('p1', sex: PersonSex.male, name: 'سالم'),
          testPerson('p3', sex: PersonSex.female, name: 'نورة'),
          testPerson('p5', sex: PersonSex.female, name: 'عائشة'),
        ],
        unions: <UnionPeriod>[
          testUnion('u1', 'p1', 'p3'),
          testUnion('u3', 'p1', 'p5', state: UnionState.widowed),
        ],
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'p1',
            relativeId: 'p3',
            relation: ClaimRelation.maternalAunt,
          ),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: gapTree,
        subjectId: PersonId('p1'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setNewPersonName('فهد');
      session.setOtherParentNewPerson();
      session.setOtherParentNewName('أم فهد');
      session.setLinkParentsAsCurrentSpouse(true);
      final int brotherKey = session.addRow(AddPersonRelativeKind.brother);
      session.setRowName(brotherKey, 'سامر');
      expect(session.plan.canSave, isTrue, reason: '${session.plan.problems}');
      final AddPersonSaved saved =
          session.save(latestTree: gapTree) as AddPersonSaved;
      final FamilyTree tree = saved.tree;
      expect(saved.createdPersonId, PersonId('p2'));
      expect(saved.savedOtherParentId, PersonId('p4'));
      expect(tree.personById(PersonId('p6'))!.displayName, 'سامر');
      expect(saved.linkedPersonId, PersonId('p2'));
      expect(
        tree.claims.map((RelationClaim claim) => claim.id.value),
        containsAll(<String>['claim-1', 'claim-2']),
      );
      final UnionPeriod newUnion = tree.unions.firstWhere(
        (UnionPeriod union) => union.id == UnionId('u2'),
      );
      expect(newUnion.state, UnionState.current);
      expect(newUnion.start, isNull);
      expect(newUnion.end, isNull);
      expect(newUnion.involves(PersonId('p1')), isTrue);
      expect(newUnion.involves(PersonId('p4')), isTrue);

      // Union limit rejection with a new parent stays atomic.
      final FamilyTree womanTree = testTree(
        id: 'atomic-limit',
        people: <Person>[
          testPerson('w', sex: PersonSex.female, name: 'مريم'),
          testPerson('h1', sex: PersonSex.male, name: 'أحمد'),
          testPerson('p5', sex: PersonSex.female, name: 'فجوة'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'w', 'h1')],
      );
      final AddPersonSession rejected = AddPersonSession(
        tree: womanTree,
        subjectId: PersonId('w'),
      );
      rejected.setRelation(AddRelativeKind.son);
      rejected.setNewPersonName('فهد');
      rejected.setOtherParentNewPerson();
      rejected.setOtherParentNewName('أب جديد');
      rejected.setLinkParentsAsCurrentSpouse(true);
      expect(
        _codes(rejected.plan),
        contains(AddPersonProblemCode.unionLimitExceeded),
      );
      expect(rejected.save(latestTree: womanTree), isA<AddPersonRejected>());
      expect(rejected.tree.people, hasLength(3));
      expect(rejected.tree.unions, hasLength(1));
      expect(rejected.tree.parentLinks, isEmpty);
      expect(rejected.isDirty, isTrue);

      // Turning the union option off saves the same draft cleanly.
      rejected.setLinkParentsAsCurrentSpouse(false);
      final AddPersonSaved savedWithoutUnion =
          rejected.save(latestTree: womanTree) as AddPersonSaved;
      expect(savedWithoutUnion.tree.people, hasLength(5));
      expect(savedWithoutUnion.tree.unions, hasLength(1));
      expect(savedWithoutUnion.createdPersonId, PersonId('p1'));
      expect(savedWithoutUnion.savedOtherParentId, PersonId('p2'));

      // Blank new-parent name also rejects without consuming anything.
      final AddPersonSession blank = AddPersonSession(
        tree: womanTree,
        subjectId: PersonId('w'),
      );
      blank.setRelation(AddRelativeKind.son);
      blank.setNewPersonName('فهد');
      blank.setOtherParentNewPerson();
      blank.setOtherParentNewName('   ');
      expect(blank.save(latestTree: womanTree), isA<AddPersonRejected>());
      expect(blank.tree.people, hasLength(3));
      expect(blank.tree.parentLinks, isEmpty);
    });

    test('single union option is unified, resets, and never invents a union', () {
      final FamilyTree tree = testTree(
        id: 'union-option',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'نورة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
          testPerson('p1', sex: PersonSex.male, name: 'فهد'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 'f', 'm1')],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      session.setRelation(AddRelativeKind.son);
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
      session.setNewPersonName('بدر');
      session.setOtherParent(PersonId('m2'));
      expect(session.plan.willCreateOtherParentsUnion, isFalse);
      session.setLinkParentsAsCurrentSpouse(true);
      expect(session.plan.willCreateOtherParentsUnion, isTrue);
      // Changing the other parent resets the union option.
      session.setOtherParent(PersonId('m1'));
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
      expect(session.plan.otherParentHasExistingCurrentUnion, isTrue);
      expect(session.plan.willCreateOtherParentsUnion, isFalse);
      // Even if forced on programmatically, an existing current union rejects.
      session.setLinkParentsAsCurrentSpouse(true);
      expect(
        _codes(session.plan),
        contains(AddPersonProblemCode.duplicateCurrentUnion),
      );
      // Target-mode change and relation change reset the option too.
      session.setTargetMode(AddTargetMode.existingPerson);
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
      session.setRelation(AddRelativeKind.daughter);
      expect(
        session.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
      expect(session.draft.otherParentId, isNull);
      expect(session.draft.otherParentNewName, '');

      // Existing other parent + new child + explicit union creates one u2 only.
      session.setTargetMode(AddTargetMode.newPerson);
      session.setNewPersonName('هدى');
      session.setOtherParent(PersonId('m2'));
      session.setLinkParentsAsCurrentSpouse(true);
      final FamilyTree before = session.tree;
      final AddPersonSaved saved =
          session.save(latestTree: before) as AddPersonSaved;
      expect(saved.tree.unions.where((u) => u.isCurrent), hasLength(2));
      final List<UnionPeriod> added = saved.tree.unions
          .where(
            (UnionPeriod union) =>
                !before.unions.any((UnionPeriod old) => old.id == union.id),
          )
          .toList();
      expect(added, hasLength(1));
      expect(added.single.id, UnionId('u2'));
      expect(added.single.state, UnionState.current);
      expect(added.single.start, isNull);
      expect(added.single.end, isNull);
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
    });

    test('same-parent suggestion lifecycle stays independent from draft reset and typing', () {
      final FamilyTree tree = testTree(
        id: 'suggestion',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('m1', sex: PersonSex.female, name: 'نورة'),
          testPerson('m2', sex: PersonSex.female, name: 'عائشة'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setNewPersonName('فهد');
      session.setOtherParent(PersonId('m1'));
      final AddPersonSaved first =
          session.save(latestTree: tree) as AddPersonSaved;
      expect(first.savedOtherParentId, PersonId('m1'));
      expect(session.draft.relation, AddRelativeKind.son);
      expect(
        session.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
      expect(session.draft.otherParentId, isNull);
      expect(session.draft.otherParentNewName, '');
      expect(session.isDirty, isFalse);
      expect(
        session.sameOtherParentSuggestion,
        AddSameOtherParentSuggestion(
          otherParentId: PersonId('m1'),
          role: ParentRole.mother,
        ),
      );

      // Typing does not clear the suggestion and does not select it.
      session.setNewPersonName('لولوة');
      expect(session.sameOtherParentSuggestion, isNotNull);
      expect(
        session.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
      expect(session.isDirty, isTrue);

      // Saving without touching the suggestion saves without an other parent.
      final AddPersonSaved second =
          session.save(latestTree: session.tree) as AddPersonSaved;
      final PersonId secondId = second.createdPersonId!;
      expect(
        second.tree
            .parentLinksOfChild(secondId)
            .map((ParentLink link) => link.role)
            .toSet(),
        <ParentRole>{ParentRole.father},
      );
      expect(session.sameOtherParentSuggestion, isNull);

      // Fresh save, then explicitly using the suggestion.
      final AddPersonSession useSession = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      useSession.setRelation(AddRelativeKind.son);
      useSession.setNewPersonName('فهد');
      useSession.setOtherParent(PersonId('m1'));
      useSession.save(latestTree: tree);
      expect(useSession.isDirty, isFalse);
      expect(useSession.useSameOtherParentSuggestion(), isTrue);
      expect(useSession.sameOtherParentSuggestion, isNull);
      expect(
        useSession.draft.otherParentChoice,
        AddPersonOtherParentChoice.existing,
      );
      expect(useSession.draft.otherParentId, PersonId('m1'));
      expect(useSession.isDirty, isTrue);
      // A missing or invalid suggestion cannot be touched again.
      expect(useSession.useSameOtherParentSuggestion(), isFalse);
      useSession.setNewPersonName('لولوة');
      final AddPersonSaved withMother =
          useSession.save(latestTree: useSession.tree) as AddPersonSaved;
      expect(
        withMother.tree
            .parentLinksOfChild(withMother.createdPersonId!)
            .map((ParentLink link) => link.parentId)
            .toSet(),
        <PersonId>{PersonId('f'), PersonId('m1')},
      );
      expect(useSession.sameOtherParentSuggestion, isNotNull);

      // Dismiss keeps unknown and does not return until a new save.
      expect(useSession.dismissSameOtherParentSuggestion(), isTrue);
      expect(useSession.dismissSameOtherParentSuggestion(), isFalse);
      expect(useSession.sameOtherParentSuggestion, isNull);
      expect(
        useSession.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
      expect(useSession.isDirty, isFalse);
      useSession.setNewPersonName('بدر');
      expect(useSession.sameOtherParentSuggestion, isNull);

      // Manual other-parent choice clears the suggestion.
      useSession.save(
        latestTree: useSession.tree,
      ); // unknown child, no suggestion
      expect(useSession.sameOtherParentSuggestion, isNull);
      useSession.setOtherParent(PersonId('m1'));
      useSession.setNewPersonName('سعود');
      useSession.save(latestTree: useSession.tree);
      expect(useSession.sameOtherParentSuggestion, isNotNull);
      useSession.setOtherParent(PersonId('m2'));
      expect(useSession.sameOtherParentSuggestion, isNull);

      // Saving a child with a different known parent replaces the suggestion.
      useSession.setNewPersonName('ماجد');
      useSession.save(latestTree: useSession.tree);
      expect(
        useSession.sameOtherParentSuggestion,
        AddSameOtherParentSuggestion(
          otherParentId: PersonId('m2'),
          role: ParentRole.mother,
        ),
      );

      // Leaving child relation clears permanently; returning does not restore.
      useSession.setRelation(AddRelativeKind.daughter);
      // Staying within child relations keeps the suggestion.
      expect(useSession.sameOtherParentSuggestion, isNotNull);
      useSession.setRelation(AddRelativeKind.wife);
      expect(useSession.sameOtherParentSuggestion, isNull);
      useSession.setRelation(AddRelativeKind.son);
      expect(useSession.sameOtherParentSuggestion, isNull);

      // treeMismatch and failed save keep suggestion and draft intact.
      final AddPersonSession rejectSession = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      rejectSession.setRelation(AddRelativeKind.son);
      rejectSession.setNewPersonName('فهد');
      rejectSession.setOtherParent(PersonId('m1'));
      rejectSession.save(latestTree: tree);
      expect(rejectSession.sameOtherParentSuggestion, isNotNull);
      final AddPersonDraft beforeReject = rejectSession.draft;
      expect(rejectSession.save(latestTree: null), isA<AddPersonRejected>());
      expect(rejectSession.draft, beforeReject);
      expect(rejectSession.sameOtherParentSuggestion, isNotNull);
      rejectSession.setNewPersonName('   ');
      expect(
        rejectSession.save(latestTree: rejectSession.tree),
        isA<AddPersonRejected>(),
      );
      expect(rejectSession.sameOtherParentSuggestion, isNotNull);
      expect(
        rejectSession.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );
    });

    test('spouse shortcuts require opposite known sex, apply child draft, hide on edit, and add no extra union', () {
      final FamilyTree tree = testTree(
        id: 'shortcuts',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'سالم'),
          testPerson('w', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      session.setRelation(AddRelativeKind.wife);
      session.setTargetMode(AddTargetMode.existingPerson);
      session.setExistingTarget(PersonId('w'));
      final AddPersonSaved saved =
          session.save(latestTree: tree) as AddPersonSaved;
      expect(saved.savedSpouseId, PersonId('w'));
      expect(session.spouseShortcutSpouseId, PersonId('w'));
      expect(session.draft.relation, AddRelativeKind.wife);
      expect(session.isDirty, isFalse);
      final int unionsAfterSpouse = saved.tree.unions.length;

      expect(session.useSpouseShortcut(AddRelativeKind.father), isFalse);
      expect(session.spouseShortcutSpouseId, PersonId('w'));
      expect(session.useSpouseShortcut(AddRelativeKind.son), isTrue);
      expect(session.spouseShortcutSpouseId, isNull);
      expect(session.draft.relation, AddRelativeKind.son);
      expect(session.draft.targetMode, AddTargetMode.newPerson);
      expect(
        session.draft.otherParentChoice,
        AddPersonOtherParentChoice.existing,
      );
      expect(session.draft.otherParentId, PersonId('w'));
      expect(session.draft.linkParentsAsCurrentSpouse, isFalse);
      expect(session.isDirty, isTrue);
      session.setNewPersonName('فهد');
      final AddPersonSaved childSaved =
          session.save(latestTree: session.tree) as AddPersonSaved;
      expect(childSaved.tree.unions, hasLength(unionsAfterSpouse));
      expect(
        childSaved.tree
            .parentLinksOfChild(childSaved.createdPersonId!)
            .map((link) => (link.parentId, link.role))
            .toSet(),
        <(PersonId, ParentRole)>{
          (PersonId('f'), ParentRole.father),
          (PersonId('w'), ParentRole.mother),
        },
      );
      expect(session.sameOtherParentSuggestion?.otherParentId, PersonId('w'));

      // First manual edit or relation change hides shortcuts.
      final AddPersonSession hidden = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      hidden.setRelation(AddRelativeKind.wife);
      hidden.setTargetMode(AddTargetMode.existingPerson);
      hidden.setExistingTarget(PersonId('w'));
      hidden.save(latestTree: tree);
      expect(hidden.spouseShortcutSpouseId, PersonId('w'));
      hidden.setNewPersonName('اسم');
      expect(hidden.spouseShortcutSpouseId, isNull);
      expect(hidden.useSpouseShortcut(AddRelativeKind.son), isFalse);

      // A manual other-parent choice hides shortcuts even when the draft
      // already has the unknown choice (after the spouse save reset).
      final AddPersonSession manualHidden = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      manualHidden.setRelation(AddRelativeKind.wife);
      manualHidden.setTargetMode(AddTargetMode.existingPerson);
      manualHidden.setExistingTarget(PersonId('w'));
      manualHidden.save(latestTree: tree);
      expect(manualHidden.spouseShortcutSpouseId, PersonId('w'));
      expect(manualHidden.setOtherParentUnknown(), isTrue);
      expect(manualHidden.spouseShortcutSpouseId, isNull);
      expect(manualHidden.sameOtherParentSuggestion, isNull);

      final AddPersonSession relationHidden = AddPersonSession(
        tree: tree,
        subjectId: PersonId('f'),
      );
      relationHidden.setRelation(AddRelativeKind.wife);
      relationHidden.setTargetMode(AddTargetMode.existingPerson);
      relationHidden.setExistingTarget(PersonId('w'));
      relationHidden.save(latestTree: tree);
      relationHidden.setRelation(AddRelativeKind.husband);
      expect(relationHidden.spouseShortcutSpouseId, isNull);

      // A same-sex saved spouse never exposes child shortcuts.
      final FamilyTree sameSex = testTree(
        id: 'shortcuts-same-sex',
        people: <Person>[
          testPerson('f2', sex: PersonSex.female, name: 'مريم'),
          testPerson('w2', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final AddPersonSession sameSexSession = AddPersonSession(
        tree: sameSex,
        subjectId: PersonId('f2'),
      );
      sameSexSession.setRelation(AddRelativeKind.wife);
      sameSexSession.setTargetMode(AddTargetMode.existingPerson);
      sameSexSession.setExistingTarget(PersonId('w2'));
      final AddPersonSaveResult sameSexResult = sameSexSession.save(
        latestTree: sameSex,
      );
      expect(sameSexResult, isA<AddPersonSaved>(), reason: '$sameSexResult');
      expect(sameSexSession.spouseShortcutSpouseId, isNull);
      expect(sameSexSession.useSpouseShortcut(AddRelativeKind.son), isFalse);

      // Unknown center sex hides the shortcuts.
      final FamilyTree unknownCenter = testTree(
        id: 'shortcuts-unknown-center',
        people: <Person>[
          testPerson('u', name: 'مركز'),
          testPerson('w', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      final AddPersonSession unknown = AddPersonSession(
        tree: unknownCenter,
        subjectId: PersonId('u'),
      );
      unknown.setRelation(AddRelativeKind.wife);
      unknown.setTargetMode(AddTargetMode.existingPerson);
      unknown.setExistingTarget(PersonId('w'));
      final AddPersonSaveResult unknownResult = unknown.save(
        latestTree: unknownCenter,
      );
      expect(unknownResult, isA<AddPersonSaved>());
      expect(unknown.spouseShortcutSpouseId, isNull);
      expect(unknown.useSpouseShortcut(AddRelativeKind.son), isFalse);
    });

    test('plan cache invalidates on every new field, is deterministic, and never scans every person into chips', () {
      final List<Person> many = <Person>[
        testPerson('s', sex: PersonSex.male, name: 'سالم'),
        for (int i = 1; i <= 2000; i++)
          testPerson(
            'p$i',
            sex: i.isEven ? PersonSex.female : PersonSex.male,
            name: 'شخص $i',
          ),
      ];
      final FamilyTree tree = testTree(id: 'large-f10', people: many);
      final AddPersonSession session = AddPersonSession(
        tree: tree,
        subjectId: PersonId('s'),
      );
      expect(identical(session.plan, session.plan), isTrue);
      session.setRelation(AddRelativeKind.son);
      expect(identical(session.plan, session.plan), isTrue);
      final AddPersonPlan initial = session.plan;
      expect(initial.otherParentPartners, isEmpty);
      expect(initial.otherParentCoParents, isEmpty);
      expect(
        session.draft.otherParentChoice,
        AddPersonOtherParentChoice.unknown,
      );

      final Map<String, void Function()> mutations = <String, void Function()>{
        'relation': () => session.setRelation(AddRelativeKind.daughter),
        'name': () => session.setNewPersonName('فهد'),
        'targetMode': () => session.setTargetMode(AddTargetMode.existingPerson),
        'existingTarget': () => session.setExistingTarget(PersonId('p2')),
        'otherParentNew': session.setOtherParentNewPerson,
        'otherParentNewName': () => session.setOtherParentNewName('نورة'),
        'otherParentUnknown': session.setOtherParentUnknown,
        'union': () => session.setLinkParentsAsCurrentSpouse(true),
      };
      AddPersonPlan previous = session.plan;
      for (final MapEntry<String, void Function()> entry in mutations.entries) {
        entry.value();
        final AddPersonPlan next = session.plan;
        expect(identical(next, previous), isFalse, reason: entry.key);
        previous = next;
      }

      // Repeated text edits on a 2000-person tree stay fast enough and do not
      // create a chip per person.
      final Stopwatch stopwatch = Stopwatch()..start();
      for (int i = 0; i < 40; i++) {
        session.setNewPersonName('اسم $i');
        expect(session.plan.trimmedNewName, 'اسم $i');
        expect(session.plan.otherParentPartners, isEmpty);
        expect(session.plan.otherParentCoParents, isEmpty);
      }
      stopwatch.stop();
      expect(stopwatch.elapsedMilliseconds, lessThan(5000));

      // Model fields participate in ==, hashCode and copyWith.
      const AddPersonDraft draftA = AddPersonDraft(
        relation: AddRelativeKind.son,
        otherParentChoice: AddPersonOtherParentChoice.newPerson,
        otherParentNewName: 'نورة',
      );
      final AddPersonDraft draftB = draftA.copyWith(
        otherParentChoice: AddPersonOtherParentChoice.existing,
        otherParentId: PersonId('p2'),
        otherParentNewName: '',
      );
      expect(draftB.otherParentChoice, AddPersonOtherParentChoice.existing);
      expect(draftB.otherParentId, PersonId('p2'));
      expect(draftB.otherParentNewName, '');
      expect(draftA == draftB, isFalse);
      expect(draftA == draftA.copyWith(otherParentNewName: 'نورة'), isTrue);
      expect(
        draftA.hashCode,
        draftA.copyWith(otherParentNewName: 'نورة').hashCode,
      );
    });
  });
}
