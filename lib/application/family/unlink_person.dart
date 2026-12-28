import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';

/// Immutable preview of the people that become separated when one parent link
/// is removed from a tree.
///
/// The preview is computed before the edit is applied, so the user can confirm
/// the unlink with an exact count and later find the same people through search
/// and reconnect them without creating duplicates.
final class UnlinkPersonPreview {
  const UnlinkPersonPreview({
    required this.link,
    required this.separatedPersonIds,
  });

  /// Link that would be removed.
  final ParentLink link;

  /// People that end up in the component on the child side of [link] once it
  /// is removed, including the child itself.
  final List<PersonId> separatedPersonIds;

  int get separatedCount => separatedPersonIds.length;

  bool get hasSeparatedPeople => separatedPersonIds.isNotEmpty;
}

/// Pure application helper for cutting one parent link and previewing the
/// separated branch.
///
/// No widget or storage dependency is involved: the helper only reads the
/// immutable [FamilyTree] and delegates the actual edit to
/// [FamilyTree.tryRemoveParentLink].
class UnlinkPersonPlanner {
  const UnlinkPersonPlanner();

  /// Computes which people become separated when [link] is removed.
  ///
  /// Returns `null` when [link] is not an exact link of [tree].
  UnlinkPersonPreview? preview(FamilyTree tree, ParentLink link) {
    if (!tree.parentLinks.contains(link)) {
      return null;
    }
    final Set<PersonId> separated = _componentOnChildSide(tree, link);
    return UnlinkPersonPreview(
      link: link,
      separatedPersonIds: List<PersonId>.unmodifiable(separated),
    );
  }

  /// Removes [link] from [tree], reconciling claims as the domain requires.
  ///
  /// Returns the domain result unchanged; callers should refresh the tree from
  /// [FamilyTreeChanged.tree] only when the edit is accepted.
  FamilyTreeChange apply(FamilyTree tree, ParentLink link) {
    return tree.tryRemoveParentLink(link);
  }

  Set<PersonId> _componentOnChildSide(FamilyTree tree, ParentLink link) {
    // Build adjacency without the removed link.
    final Map<PersonId, Set<PersonId>> adjacency =
        <PersonId, Set<PersonId>>{};
    for (final Person person in tree.people) {
      adjacency.putIfAbsent(person.id, () => <PersonId>{});
    }
    for (final ParentLink candidate in tree.parentLinks) {
      if (candidate == link) {
        continue;
      }
      adjacency.putIfAbsent(candidate.parentId, () => <PersonId>{});
      adjacency.putIfAbsent(candidate.childId, () => <PersonId>{});
      adjacency[candidate.parentId]!.add(candidate.childId);
      adjacency[candidate.childId]!.add(candidate.parentId);
    }
    // Traverse from the child of the removed link.
    final Set<PersonId> visited = <PersonId>{};
    final List<PersonId> stack = <PersonId>[link.childId];
    while (stack.isNotEmpty) {
      final PersonId current = stack.removeLast();
      if (!visited.add(current)) {
        continue;
      }
      for (final PersonId neighbour in adjacency[current] ?? const <PersonId>{}) {
        if (!visited.contains(neighbour)) {
          stack.add(neighbour);
        }
      }
    }
    return visited;
  }
}

/// Convenience result type used by screens that show the separated count.
final class UnlinkPersonResult {
  const UnlinkPersonResult({
    required this.preview,
    required this.change,
  });

  final UnlinkPersonPreview? preview;
  final FamilyTreeChange change;
}