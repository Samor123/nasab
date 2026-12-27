import 'person.dart';

/// Role filled by a parent link for one child.
enum ParentRole { father, mother }

/// Kind of parenthood relationship. Only [biological] links confer lineage;
/// [adoptive] and [foster] links never become biological ancestry.
enum ParentLinkType { biological, adoptive, foster }

/// Confirmation state of a parent link.
///
/// [underReview] marks conflicting evidence that is kept for review but is not
/// used to derive lineage or kinship.
enum ParentLinkStatus { confirmed, provisional, underReview }

/// Directed parenthood link between one parent and one child.
///
/// A parent link never implies a marriage between parents. Self links, role
/// conflicts and ancestry cycles are rejected by `GraphValidator` and the
/// safe edit operations on `FamilyTree`.
class ParentLink {
  const ParentLink({
    required this.parentId,
    required this.childId,
    required this.role,
    required this.type,
    required this.status,
  });

  final PersonId parentId;
  final PersonId childId;
  final ParentRole role;
  final ParentLinkType type;
  final ParentLinkStatus status;

  /// Whether this link may be used for biological lineage derivation.
  bool get establishesBiologicalLineage =>
      type == ParentLinkType.biological && status == ParentLinkStatus.confirmed;

  @override
  bool operator ==(Object other) =>
      other is ParentLink &&
      other.parentId == parentId &&
      other.childId == childId &&
      other.role == role &&
      other.type == type &&
      other.status == status;

  @override
  int get hashCode => Object.hash(parentId, childId, role, type, status);

  @override
  String toString() =>
      'ParentLink(${parentId.value} -${role.name}/${type.name}/'
      '${status.name}-> ${childId.value})';
}
