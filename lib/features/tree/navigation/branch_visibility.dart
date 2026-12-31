import '../../../domain/family/person.dart';
import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';

/// Visibility of cards and edges after collapsing branches of one layout.
///
/// Collapsing works on whole drawing units (0042): every unit containing a
/// descendant of a collapsed root is hidden, so no orphan spouse or half couple
/// unit remains. Units containing a collapsed root itself stay visible. People
/// whose every occurrence is hidden count as hidden people; counts are distinct
/// persons, never drawn cards. Collapse reflow in the controller recomputes a
/// layout from visible people only, so no empty slots remain.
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
    final Map<PersonId, Set<PersonId>> childrenByPerson =
        <PersonId, Set<PersonId>>{};
    final Set<PersonId> childBearingPersonIds = <PersonId>{};
    for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
      final PersonId? parent = layout.registry.personOfOccurrence(
        edge.parentOccurrenceId,
      );
      final PersonId? child = layout.registry.personOfOccurrence(
        edge.childOccurrenceId,
      );
      final PersonId parentId = parent ?? edge.parentId;
      final PersonId childId = child ?? edge.childId;
      childrenByPerson.putIfAbsent(parentId, () => <PersonId>{}).add(childId);
      childBearingPersonIds.add(parentId);
    }
    if (collapsedPersonIds.isEmpty) {
      return BranchVisibility._(
        const <OccurrenceId>{},
        const <PersonId>{},
        Set<PersonId>.unmodifiable(childBearingPersonIds),
        const <PersonId, int>{},
      );
    }

    final Map<PersonId, List<OccurrenceId>> occurrencesByPerson =
        <PersonId, List<OccurrenceId>>{
          for (final PersonId personId in layout.registry.people)
            personId: <OccurrenceId>[
              for (final NodePosition node in layout.registry.occurrencesOf(
                personId,
              ))
                node.occurrenceId,
            ],
        };
    final Map<String, List<OccurrenceId>> occurrencesByUnit =
        <String, List<OccurrenceId>>{
          for (final LayoutUnit unit in layout.units)
            unit.key: unit.occurrenceIds,
        };

    Set<OccurrenceId> hiddenUnitsForRoot(PersonId root) {
      final Set<PersonId> descendants = <PersonId>{};
      final List<PersonId> queue = <PersonId>[...?childrenByPerson[root]];
      int head = 0;
      while (head < queue.length) {
        final PersonId current = queue[head++];
        if (current == root || !descendants.add(current)) {
          continue;
        }
        queue.addAll(childrenByPerson[current] ?? const <PersonId>{});
      }
      final Set<OccurrenceId> hiddenOccurrences = <OccurrenceId>{};
      for (final LayoutUnit unit in layout.units) {
        bool containsDescendant = false;
        bool containsRoot = false;
        for (final OccurrenceId occurrenceId in unit.occurrenceIds) {
          final PersonId? personId = layout.registry.personOfOccurrence(
            occurrenceId,
          );
          if (personId == null) {
            continue;
          }
          if (personId == root) {
            containsRoot = true;
          }
          if (descendants.contains(personId)) {
            containsDescendant = true;
          }
        }
        if (containsDescendant && !containsRoot) {
          hiddenOccurrences.addAll(occurrencesByUnit[unit.key]!);
        }
      }
      // Hide any descendant whose whole unit was kept only because it also
      // held a collapsed root (not possible in valid trees, but safe).
      for (final PersonId descendant in descendants) {
        final List<OccurrenceId> occurrences =
            occurrencesByPerson[descendant] ?? const <OccurrenceId>[];
        if (occurrences.isNotEmpty &&
            occurrences.every(hiddenOccurrences.contains)) {
          hiddenOccurrences.addAll(occurrences);
        }
      }
      return hiddenOccurrences;
    }

    final Set<OccurrenceId> allHiddenOccurrences = <OccurrenceId>{};
    final Map<PersonId, int> hiddenDescendantCounts = <PersonId, int>{};
    final Set<PersonId> roots = collapsedPersonIds.toSet();
    for (final PersonId root in roots) {
      if (!layout.registry.containsPerson(root)) {
        hiddenDescendantCounts[root] = 0;
        continue;
      }
      final Set<OccurrenceId> rootHidden = hiddenUnitsForRoot(root);
      allHiddenOccurrences.addAll(rootHidden);
      final int count = layout.registry.people.where((PersonId personId) {
        if (personId == root) {
          return false;
        }
        final List<OccurrenceId> occurrences =
            occurrencesByPerson[personId] ?? const <OccurrenceId>[];
        return occurrences.isNotEmpty && occurrences.every(rootHidden.contains);
      }).length;
      hiddenDescendantCounts[root] = count;
    }

    final Set<PersonId> hiddenPersons = <PersonId>{};
    for (final PersonId personId in layout.registry.people) {
      final List<OccurrenceId> occurrences =
          occurrencesByPerson[personId] ?? const <OccurrenceId>[];
      if (occurrences.isNotEmpty &&
          occurrences.every(allHiddenOccurrences.contains)) {
        hiddenPersons.add(personId);
      }
    }

    return BranchVisibility._(
      Set<OccurrenceId>.unmodifiable(allHiddenOccurrences),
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

  /// Distinct hidden people caused by collapsing [personId]'s branch.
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
