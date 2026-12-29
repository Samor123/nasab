import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/family/union_period.dart';
import '../../domain/kinship/kinship_engine.dart';
import '../../domain/kinship/relation_evidence.dart';
import '../../domain/kinship/resolution/relation_explainer.dart';
import '../../domain/layout/edge_route.dart';
import '../../domain/layout/tree_layout.dart';
import 'perspective_snapshot.dart';

/// Immutable binding of an open relation explanation to both endpoints.
///
/// Opening an explanation captures the exact perspective request (tree
/// identity, restore generation, data revision, center and request sequence)
/// together with the target person. Any later center change, edit, restore or
/// replacement produces a different request, so [resolutionIn] returns `null`
/// instead of pairing old paths with a new perspective. The selected
/// explanation index slides over [KinshipResolution.explanations].
class RelationExplanationSelection {
  RelationExplanationSelection({
    required this.request,
    required this.targetId,
    this.selectedExplanationIndex = 0,
  }) {
    if (targetId == request.centerId) {
      throw ArgumentError.value(
        targetId.value,
        'targetId',
        'the center person has no relation to explain to itself',
      );
    }
    if (selectedExplanationIndex < 0) {
      throw ArgumentError.value(
        selectedExplanationIndex,
        'selectedExplanationIndex',
        'selected explanation index must not be negative',
      );
    }
  }

  /// Opens a selection against [snapshot] for [targetId].
  ///
  /// Throws [ArgumentError] when the target is the center or is not covered by
  /// the snapshot.
  factory RelationExplanationSelection.open({
    required PerspectiveSnapshot snapshot,
    required PersonId targetId,
  }) {
    if (targetId == snapshot.centerId) {
      throw ArgumentError.value(
        targetId.value,
        'targetId',
        'the center person has no relation to explain to itself',
      );
    }
    if (snapshot.resolutionFor(targetId) == null) {
      throw ArgumentError.value(
        targetId.value,
        'targetId',
        'target person is not covered by the perspective snapshot',
      );
    }
    return RelationExplanationSelection(
      request: snapshot.request,
      targetId: targetId,
    );
  }

  /// The full perspective request this explanation belongs to.
  final PerspectiveRequest request;
  final PersonId targetId;
  final int selectedExplanationIndex;

  PersonId get centerId => request.centerId;

  /// Whether this selection still belongs to [currentRequest].
  bool matches(PerspectiveRequest currentRequest) =>
      request.matches(currentRequest);

  /// Returns the resolution for [targetId] only when [snapshot] matches the
  /// captured request exactly; otherwise returns `null`.
  KinshipResolution? resolutionIn(PerspectiveSnapshot? snapshot) {
    if (snapshot == null || !snapshot.matches(request)) {
      return null;
    }
    if (targetId == request.centerId) {
      return null;
    }
    return snapshot.resolutionFor(targetId);
  }

  RelationExplanationSelection copyWith({int? selectedExplanationIndex}) =>
      RelationExplanationSelection(
        request: request,
        targetId: targetId,
        selectedExplanationIndex:
            selectedExplanationIndex ?? this.selectedExplanationIndex,
      );

  @override
  bool operator ==(Object other) =>
      other is RelationExplanationSelection &&
      other.request == request &&
      other.targetId == targetId &&
      other.selectedExplanationIndex == selectedExplanationIndex;

  @override
  int get hashCode => Object.hash(request, targetId, selectedExplanationIndex);

  @override
  String toString() =>
      'RelationExplanationSelection(${centerId.value} -> '
      '${targetId.value}, index $selectedExplanationIndex, $request)';
}

/// Persons and layout routes that form one documented explanation path.
///
/// The renderer only paints these identifiers. Which links belong to a path
/// comes from the domain explanation steps, never from geometry or a new
/// kinship calculation in the UI.
class RelationPathHighlight {
  RelationPathHighlight({
    required Iterable<PersonId> personIds,
    required Iterable<LayoutEdgeId> edgeIds,
  }) : personIds = Set<PersonId>.unmodifiable(personIds),
       edgeIds = Set<LayoutEdgeId>.unmodifiable(edgeIds);

  factory RelationPathHighlight.empty() =>
      RelationPathHighlight(personIds: const [], edgeIds: const []);

  /// Highlights only both endpoints, used for declaration-only explanations
  /// and results without a traced chain of steps.
  factory RelationPathHighlight.endpoints(
    PersonId centerId,
    PersonId targetId,
  ) => RelationPathHighlight(
    personIds: <PersonId>[centerId, targetId],
    edgeIds: const <LayoutEdgeId>[],
  );

  /// Maps every step of [explanation] to the routed edges that carry its
  /// recorded parent link or union, and collects every person on the chain.
  factory RelationPathHighlight.forExplanation(
    TreeLayout layout,
    RelationExplanation explanation,
  ) {
    final Set<PersonId> persons = <PersonId>{
      explanation.centerId,
      explanation.targetId,
    };
    final Set<LayoutEdgeId> edges = <LayoutEdgeId>{};
    for (final RelationExplanationStep step in explanation.steps) {
      persons.add(step.fromPersonId);
      persons.add(step.toPersonId);
      final ParentLink? link = step.parentLink;
      if (link != null) {
        persons.add(link.parentId);
        persons.add(link.childId);
        for (final ParentChildEdgeRoute route in layout.parentChildEdges) {
          if (route.parentLink == link) {
            edges.add(route.id);
          }
        }
      }
      final UnionPeriod? union = step.union;
      if (union != null) {
        persons.add(union.personAId);
        persons.add(union.personBId);
        for (final UnionEdgeRoute route in layout.unionEdges) {
          if (route.union == union) {
            edges.add(route.id);
          }
        }
      }
      final SiblingEvidence? sibling = step.siblingEvidence;
      if (sibling != null) {
        persons.addAll(sibling.sharedParentIds);
        if (sibling.sharedParentIds.isNotEmpty) {
          final PersonId sharedParentId = sibling.sharedParentIds.first;
          final Iterable<ParentLink> links = <ParentLink>[
            ...sibling.centerParentLinks,
            ...sibling.targetParentLinks,
          ].where((ParentLink link) => link.parentId == sharedParentId);
          for (final ParentLink link in links) {
            persons.add(link.parentId);
            persons.add(link.childId);
            for (final ParentChildEdgeRoute route in layout.parentChildEdges) {
              if (route.parentLink == link) {
                edges.add(route.id);
              }
            }
          }
        }
      }
    }
    return RelationPathHighlight(personIds: persons, edgeIds: edges);
  }

  final Set<PersonId> personIds;
  final Set<LayoutEdgeId> edgeIds;

  bool get isEmpty => personIds.isEmpty && edgeIds.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is RelationPathHighlight &&
      _setEquals(other.personIds, personIds) &&
      _setEquals(other.edgeIds, edgeIds);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(personIds),
    Object.hashAllUnordered(edgeIds),
  );

  @override
  String toString() =>
      'RelationPathHighlight(${personIds.length} people, '
      '${edgeIds.length} edges)';
}

/// Pure view data handed from the tree feature to the relationships
/// explanation panel.
///
/// Keeping this contract in the application layer lets `features/tree` depend
/// on it without importing another feature; the app layer wires the actual
/// `features/relationships` panel builder into the tree screen.
class RelationExplanationViewData {
  const RelationExplanationViewData({
    required this.tree,
    required this.centerId,
    required this.targetId,
    required this.resolution,
    required this.selectedExplanationIndex,
    required this.onSelectExplanation,
    required this.onClose,
  });

  final FamilyTree tree;
  final PersonId centerId;
  final PersonId targetId;
  final KinshipResolution resolution;
  final int selectedExplanationIndex;
  final void Function(int index) onSelectExplanation;
  final void Function() onClose;
}

bool _setEquals<T>(Set<T> first, Set<T> second) {
  if (identical(first, second)) {
    return true;
  }
  if (first.length != second.length) {
    return false;
  }
  for (final T value in first) {
    if (!second.contains(value)) {
      return false;
    }
  }
  return true;
}
