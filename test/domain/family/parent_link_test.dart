import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';

void main() {
  final PersonId father = PersonId('p1');
  final PersonId child = PersonId('p2');

  group('ParentLink', () {
    test('only confirmed biological links establish biological lineage', () {
      ParentLink link(ParentLinkType type, ParentLinkStatus status) =>
          ParentLink(
            parentId: father,
            childId: child,
            role: ParentRole.father,
            type: type,
            status: status,
          );

      expect(
        link(
          ParentLinkType.biological,
          ParentLinkStatus.confirmed,
        ).establishesBiologicalLineage,
        isTrue,
      );
      expect(
        link(
          ParentLinkType.biological,
          ParentLinkStatus.provisional,
        ).establishesBiologicalLineage,
        isFalse,
      );
      expect(
        link(
          ParentLinkType.biological,
          ParentLinkStatus.underReview,
        ).establishesBiologicalLineage,
        isFalse,
      );
      expect(
        link(
          ParentLinkType.adoptive,
          ParentLinkStatus.confirmed,
        ).establishesBiologicalLineage,
        isFalse,
      );
      expect(
        link(
          ParentLinkType.foster,
          ParentLinkStatus.confirmed,
        ).establishesBiologicalLineage,
        isFalse,
      );
    });

    test('is a value object over all fields', () {
      final ParentLink base = ParentLink(
        parentId: father,
        childId: child,
        role: ParentRole.mother,
        type: ParentLinkType.biological,
        status: ParentLinkStatus.confirmed,
      );
      final ParentLink same = ParentLink(
        parentId: PersonId('p1'),
        childId: PersonId('p2'),
        role: ParentRole.mother,
        type: ParentLinkType.biological,
        status: ParentLinkStatus.confirmed,
      );
      expect(base, same);
      expect(base.hashCode, same.hashCode);
      expect(
        base,
        isNot(
          ParentLink(
            parentId: father,
            childId: child,
            role: ParentRole.father,
            type: ParentLinkType.biological,
            status: ParentLinkStatus.confirmed,
          ),
        ),
      );
      expect(
        base,
        isNot(
          ParentLink(
            parentId: father,
            childId: child,
            role: ParentRole.mother,
            type: ParentLinkType.adoptive,
            status: ParentLinkStatus.confirmed,
          ),
        ),
      );
    });
  });
}
