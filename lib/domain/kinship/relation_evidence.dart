import '../family/parent_link.dart';
import '../family/person.dart';

/// Direction of one confirmed biological parent-child link from the center.
enum LineageDirection { targetIsParentOfCenter, targetIsChildOfCenter }

/// Proof kept with a derived meaning so the UI can explain and verify it.
///
/// Evidence always references records that exist in the same [FamilyTree] the
/// calculation ran on. It never stores an Arabic label.
sealed class RelationEvidence {
  const RelationEvidence();
}

/// Evidence for a direct parent-child meaning: one confirmed biological link.
final class DirectLineageEvidence extends RelationEvidence {
  const DirectLineageEvidence({required this.link, required this.direction});

  final ParentLink link;
  final LineageDirection direction;

  @override
  bool operator ==(Object other) =>
      other is DirectLineageEvidence &&
      other.link == link &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(link, direction);

  @override
  String toString() => 'DirectLineageEvidence(${direction.name}, $link)';
}

/// Strength of the sibling evidence available for a pair.
///
/// [paternal] means a shared confirmed father with two different confirmed
/// mothers; [maternal] means a shared confirmed mother with two different
/// confirmed fathers. A known shared parent with the other parent missing on
/// either side is only [unspecified], never guessed to be full or half.
enum SiblingKind { full, paternal, maternal, unspecified }

/// Evidence for a sibling meaning.
///
/// [centerParentLinks] and [targetParentLinks] hold every confirmed biological
/// parent link of each side, sorted by role and parent id. [sharedParentIds]
/// holds the confirmed parents shared by both sides in that same order.
/// Including the non-shared links keeps a full, paternal, maternal or
/// unspecified classification auditable.
final class SiblingEvidence extends RelationEvidence {
  SiblingEvidence({
    required this.kind,
    required Iterable<PersonId> sharedParentIds,
    required Iterable<ParentLink> centerParentLinks,
    required Iterable<ParentLink> targetParentLinks,
  }) : sharedParentIds = List<PersonId>.unmodifiable(sharedParentIds),
       centerParentLinks = List<ParentLink>.unmodifiable(centerParentLinks),
       targetParentLinks = List<ParentLink>.unmodifiable(targetParentLinks);

  final SiblingKind kind;
  final List<PersonId> sharedParentIds;
  final List<ParentLink> centerParentLinks;
  final List<ParentLink> targetParentLinks;

  @override
  bool operator ==(Object other) =>
      other is SiblingEvidence &&
      other.kind == kind &&
      _listEquals(other.sharedParentIds, sharedParentIds) &&
      _listEquals(other.centerParentLinks, centerParentLinks) &&
      _listEquals(other.targetParentLinks, targetParentLinks);

  @override
  int get hashCode => Object.hash(
    kind,
    Object.hashAll(sharedParentIds),
    Object.hashAll(centerParentLinks),
    Object.hashAll(targetParentLinks),
  );

  @override
  String toString() =>
      'SiblingEvidence(${kind.name}, shared: '
      '${sharedParentIds.map((PersonId id) => id.value).join(', ')})';
}

bool _listEquals<T>(List<T> first, List<T> second) {
  if (first.length != second.length) {
    return false;
  }
  for (int index = 0; index < first.length; index++) {
    if (first[index] != second[index]) {
      return false;
    }
  }
  return true;
}
