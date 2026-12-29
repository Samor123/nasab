import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';

import '../../support/kinship_builders.dart';

FamilyTree _treeWithConfirmedParents() => testTree(
  id: 'fab',
  people: <Person>[
    testPerson('s', sex: PersonSex.male, name: 'أحمد'),
    testPerson('f', sex: PersonSex.male, name: 'محمد'),
    testPerson('m', sex: PersonSex.female, name: 'فاطمة'),
  ],
  parentLinks: <ParentLink>[fatherLink('f', 's'), motherLink('m', 's')],
);

void main() {
  group('R11 no fabricated lineage on quick add', () {
    test(
      'paternal brother copies only the confirmed father, never the mother',
      () {
        final FamilyTree tree = _treeWithConfirmedParents();
        final AddRelativeSession session = AddRelativeSession(
          tree: tree,
          subjectId: PersonId('s'),
        );
        session.setRelation(AddRelativeKind.paternalBrother);
        session.setNewPersonName('محمود');
        final AddRelativeSaved saved =
            session.save(latestTree: tree) as AddRelativeSaved;
        final List<ParentLink> links = saved.tree.parentLinksOfChild(
          saved.linkedPersonId!,
        );
        expect(links, hasLength(1));
        expect(links.single.parentId, PersonId('f'));
        expect(links.single.role, ParentRole.father);
        // No mother link fabricated.
        expect(
          links.any((ParentLink l) => l.role == ParentRole.mother),
          isFalse,
        );
      },
    );

    test(
      'maternal brother copies only the confirmed mother, never the father',
      () {
        final FamilyTree tree = _treeWithConfirmedParents();
        final AddRelativeSession session = AddRelativeSession(
          tree: tree,
          subjectId: PersonId('s'),
        );
        session.setRelation(AddRelativeKind.maternalBrother);
        session.setNewPersonName('محمود');
        final AddRelativeSaved saved =
            session.save(latestTree: tree) as AddRelativeSaved;
        final List<ParentLink> links = saved.tree.parentLinksOfChild(
          saved.linkedPersonId!,
        );
        expect(links, hasLength(1));
        expect(links.single.parentId, PersonId('m'));
        expect(links.single.role, ParentRole.mother);
        expect(
          links.any((ParentLink l) => l.role == ParentRole.father),
          isFalse,
        );
      },
    );

    test(
      'unspecified sibling never fabricates a shared parent (claim only)',
      () {
        final FamilyTree tree = _treeWithConfirmedParents();
        final AddRelativeSession session = AddRelativeSession(
          tree: tree,
          subjectId: PersonId('s'),
        );
        session.setRelation(AddRelativeKind.brotherUnspecified);
        session.setNewPersonName('محمود');
        final AddRelativeSaved saved =
            session.save(latestTree: tree) as AddRelativeSaved;
        expect(saved.tree.parentLinksOfChild(saved.linkedPersonId!), isEmpty);
        expect(saved.tree.claims, hasLength(1));
        expect(
          saved.tree.claims.single.relation,
          ClaimRelation.brotherUnspecified,
        );
      },
    );

    test('full brother copies every confirmed parent (no fabrication beyond claims)', () {
      final FamilyTree tree = _treeWithConfirmedParents();
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('s'),
      );
      session.setRelation(AddRelativeKind.fullBrother);
      session.setNewPersonName('محمود');
      final AddRelativeSaved saved =
          session.save(latestTree: tree) as AddRelativeSaved;
      final List<ParentLink> links = saved.tree.parentLinksOfChild(
        saved.linkedPersonId!,
      );
      expect(links, hasLength(2));
      expect(links.map((l) => l.role).toSet(), <ParentRole>{
        ParentRole.father,
        ParentRole.mother,
      });
    });

    test('full brother with only a confirmed father copies the father only', () {
      final FamilyTree tree = testTree(
        id: 'fab2',
        people: <Person>[
          testPerson('s', sex: PersonSex.male, name: 'أحمد'),
          testPerson('f', sex: PersonSex.male, name: 'محمد'),
        ],
        parentLinks: <ParentLink>[fatherLink('f', 's')],
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('s'),
      );
      session.setRelation(AddRelativeKind.fullBrother);
      session.setNewPersonName('محمود');
      final AddRelativeSaved saved =
          session.save(latestTree: tree) as AddRelativeSaved;
      final List<ParentLink> links = saved.tree.parentLinksOfChild(
        saved.linkedPersonId!,
      );
      expect(links, hasLength(1));
      expect(links.single.role, ParentRole.father);
      // No fabricated mother link.
      expect(
        saved.tree
            .parentLinksOfChild(saved.linkedPersonId!)
            .any((l) => l.role == ParentRole.mother),
        isFalse,
      );
      // Missing parent is never invented: explicit full-sibling claim instead.
      expect(saved.tree.claims, hasLength(1));
      expect(saved.tree.claims.single.relation, ClaimRelation.fullBrother);
      expect(saved.tree.claims.single.status, ClaimStatus.declared);
    });

    test('maternal uncle is a claim only: no mother or father fabricated', () {
      final FamilyTree tree = _treeWithConfirmedParents();
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('s'),
      );
      session.setRelation(AddRelativeKind.maternalUncle);
      session.setNewPersonName('سعيد');
      final AddRelativeSaved saved =
          session.save(latestTree: tree) as AddRelativeSaved;
      expect(saved.tree.parentLinks, hasLength(2)); // only original two
      expect(saved.tree.unions, isEmpty);
      expect(saved.tree.claims.single.relation, ClaimRelation.maternalUncle);
    });

    test('adding a child does not auto-attribute a step-parent/spouse', () {
      final FamilyTree tree = testTree(
        id: 'child',
        people: <Person>[
          testPerson('s', sex: PersonSex.male, name: 'أحمد'),
          testPerson('w', sex: PersonSex.female, name: 'مريم'),
        ],
        unions: <UnionPeriod>[testUnion('u1', 's', 'w')],
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('s'),
      );
      session.setRelation(AddRelativeKind.son);
      session.setNewPersonName('فهد');
      // otherParent left unknown
      final AddRelativeSaved saved =
          session.save(latestTree: tree) as AddRelativeSaved;
      final List<ParentLink> links = saved.tree.parentLinksOfChild(
        saved.linkedPersonId!,
      );
      expect(links, hasLength(1));
      expect(links.single.parentId, PersonId('s'));
      expect(links.single.role, ParentRole.father);
      // spouse not added as parent
      expect(links.any((l) => l.parentId == PersonId('w')), isFalse);
    });

    test(
      'adding a father creates only a parent link, no union or other parent',
      () {
        final FamilyTree tree = testTree(
          id: 'father',
          people: <Person>[testPerson('s', sex: PersonSex.male, name: 'أحمد')],
        );
        final AddRelativeSession session = AddRelativeSession(
          tree: tree,
          subjectId: PersonId('s'),
        );
        session.setRelation(AddRelativeKind.father);
        session.setNewPersonName('محمد');
        final AddRelativeSaved saved =
            session.save(latestTree: tree) as AddRelativeSaved;
        expect(saved.tree.parentLinks, hasLength(1));
        expect(saved.tree.parentLinks.single.childId, PersonId('s'));
        expect(saved.tree.parentLinks.single.role, ParentRole.father);
        expect(saved.tree.unions, isEmpty);
        // No fabricated mother link.
        expect(
          saved.tree.parentLinks.any((l) => l.role == ParentRole.mother),
          isFalse,
        );
      },
    );

    test('adding a spouse creates only a union, no children', () {
      final FamilyTree tree = testTree(
        id: 'spouse',
        people: <Person>[testPerson('s', sex: PersonSex.male, name: 'أحمد')],
      );
      final AddRelativeSession session = AddRelativeSession(
        tree: tree,
        subjectId: PersonId('s'),
      );
      session.setRelation(AddRelativeKind.wife);
      session.setNewPersonName('مريم');
      final AddRelativeSaved saved =
          session.save(latestTree: tree) as AddRelativeSaved;
      expect(saved.tree.unions, hasLength(1));
      expect(saved.tree.parentLinks, isEmpty);
      expect(saved.tree.people, hasLength(2));
    });
  });
}
