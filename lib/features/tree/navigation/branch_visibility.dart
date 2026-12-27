import '../../../domain/family/person.dart';
import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';

/// Visibility of cards and edges after collapsing branches of one layout.
///
/// Collapsing a person hides every descendant occurrence reachable through
/// parent-child routes of the immutable [TreeLayout] without moving any other
/// card or edge. A person is hidden only when all of their occurrences are
/// hidden, and union routes are hidden whenever one of their endpoint cards is
/// hidden. The collapsed root itself stays visible.
class BranchVisibility {
  const BranchVisibility._(
    this._hiddenOccurrenceIds,
    this._hiddenPersonIds,
    this._childBearingPersonIds,
    this._hiddenDescendantCounts,
  );

  factory BranchVisibility.resolve(
    TreeLayout layout,
    Set<PersonId> collapsedPersonIds,
  ) {
    final Map<OccurrenceId, List<OccurrenceId>> childrenByOccurrence =
        <OccurrenceId, List<OccurrenceId>>{};
    final Set<PersonId> childBearingPersonIds = <PersonId>{};
    for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
      childrenByOccurrence
          .putIfAbsent(edge.parentOccurrenceId, () => <OccurrenceId>[])
          .add(edge.childOccurrenceId);
      final PersonId parentPerson =
          layout.registry.personOfOccurrence(edge.parentOccurrenceId) ??
          edge.parentId;
      childBearingPersonIds.add(parentPerson);
    }
    if (collapsedPersonIds.isEmpty) {
      return BranchVisibility._(
        const <OccurrenceId>{},
        const <PersonId>{},
        Set<PersonId>.unmodifiable(childBearingPersonIds),
        const <PersonId, int>{},
      );
    }

    final Set<OccurrenceId> hiddenOccurrences = <OccurrenceId>{};
    final Map<PersonId, int> hiddenDescendantCounts = <PersonId, int>{};
    for (final PersonId collapsedPerson in collapsedPersonIds) {
      final List<NodePosition> roots = layout.registry.occurrencesOf(
        collapsedPerson,
      );
      if (roots.isEmpty) {
        continue;
      }
      final Set<OccurrenceId> branchHidden = <OccurrenceId>{};
      final Set<OccurrenceId> expanded = <OccurrenceId>{};
      final List<OccurrenceId> queue = <OccurrenceId>[
        for (final NodePosition root in roots) root.occurrenceId,
      ];
      while (queue.isNotEmpty) {
        final OccurrenceId current = queue.removeLast();
        if (!expanded.add(current)) {
          continue;
        }
        for (final OccurrenceId child
            in childrenByOccurrence[current] ?? const <OccurrenceId>[]) {
          if (branchHidden.add(child)) {
            hiddenOccurrences.add(child);
          }
          if (!expanded.contains(child)) {
            queue.add(child);
          }
        }
      }
      hiddenDescendantCounts[collapsedPerson] = branchHidden.length;
    }

    final Set<PersonId> hiddenPersons = <PersonId>{};
    for (final PersonId personId in layout.registry.people) {
      final List<NodePosition> occurrences = layout.registry.occurrencesOf(
        personId,
      );
      if (occurrences.isNotEmpty &&
          occurrences.every(
            (NodePosition node) =>
                hiddenOccurrences.contains(node.occurrenceId),
          )) {
        hiddenPersons.add(personId);
      }
    }

    return BranchVisibility._(
      Set<OccurrenceId>.unmodifiable(hiddenOccurrences),
      Set<PersonId>.unmodifiable(hiddenPersons),
      Set<PersonId>.unmodifiable(childBearingPersonIds),
      Map<PersonId, int>.unmodifiable(hiddenDescendantCounts),
    );
  }

  final Set<OccurrenceId> _hiddenOccurrenceIds;
  final Set<PersonId> _hiddenPersonIds;
  final Set<PersonId> _childBearingPersonIds;
  final Map<PersonId, int> _hiddenDescendantCounts;

  Set<OccurrenceId> get hiddenOccurrenceIds => _hiddenOccurrenceIds;
  Set<PersonId> get hiddenPersonIds => _hiddenPersonIds;
  Set<PersonId> get childBearingPersonIds => _childBearingPersonIds;
  Map<PersonId, int> get hiddenDescendantCounts => _hiddenDescendantCounts;

  bool isOccurrenceVisible(OccurrenceId occurrenceId) =>
      !_hiddenOccurrenceIds.contains(occurrenceId);

  bool isPersonVisible(PersonId personId) =>
      !_hiddenPersonIds.contains(personId);

  bool hasChildren(PersonId personId) =>
      _childBearingPersonIds.contains(personId);

  int hiddenDescendantCountOf(PersonId personId) =>
      _hiddenDescendantCounts[personId] ?? 0;

  bool isEdgeVisible(LayoutEdgeRoute edge) {
    if (_hiddenOccurrenceIds.isEmpty) {
      return true;
    }
    return switch (edge) {
      ParentChildEdgeRoute(
        :final parentOccurrenceId,
        :final childOccurrenceId,
      ) =>
        !_hiddenOccurrenceIds.contains(parentOccurrenceId) &&
            !_hiddenOccurrenceIds.contains(childOccurrenceId),
      UnionEdgeRoute(:final personAOccurrenceId, :final personBOccurrenceId) =>
        !_hiddenOccurrenceIds.contains(personAOccurrenceId) &&
            !_hiddenOccurrenceIds.contains(personBOccurrenceId),
    };
  }
}
