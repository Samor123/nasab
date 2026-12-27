import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../application/perspective/change_center.dart';
import '../../../application/perspective/perspective_snapshot.dart';
import '../../../application/perspective/relation_explanation.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/kinship/kinship_engine.dart';
import '../../../domain/kinship/resolution/relation_explainer.dart';
import '../../../domain/layout/tree_layout.dart';

/// Holds the tree layout and current perspective of one displayed tree.
///
/// The controller derives the layout once per tree or metric change; center
/// changes never move cards or edges, so branch positions stay stable. Every
/// center change, tree edit and restore invalidates the old snapshot in the
/// same state transition before a new lookup is dispatched. A late result is
/// accepted only when its request matches the current tree identity, restore
/// generation, data revision, center and request sequence; stale results are
/// ignored and never emit a notification.
class TreeController extends ChangeNotifier {
  TreeController({
    required FamilyTree tree,
    PersonId? initialCenterId,
    TreeLayoutMetrics metrics = const TreeLayoutMetrics(),
    PerspectiveResolver? resolver,
    int restoreGeneration = 0,
  }) : _metrics = metrics,
       _resolver = resolver ?? _computeSynchronously,
       _layout = TreeLayout.compute(tree, metrics: metrics),
       _coordinator = PerspectiveCoordinator(
         tree: tree,
         initialCenterId: initialCenterId,
         restoreGeneration: restoreGeneration,
       ) {
    final PerspectiveRequest? initial = _coordinator.currentRequest;
    if (initial != null) {
      _resolveRequest(initial, notifyPending: false);
    }
  }

  final TreeLayoutMetrics _metrics;
  final PerspectiveResolver _resolver;
  late final PerspectiveCoordinator _coordinator;
  TreeLayout _layout;
  RelationExplanationSelection? _explanationSelection;
  Object? _resolutionError;
  bool _disposed = false;

  FamilyTree get tree => _coordinator.tree;
  TreeLayout get layout => _layout;
  TreeLayoutMetrics get metrics => _metrics;
  PersonId? get centerId => _coordinator.centerId;
  int get restoreGeneration => _coordinator.restoreGeneration;
  int get dataRevision => _coordinator.dataRevision;
  int get requestSequence => _coordinator.requestSequence;
  PerspectiveRequest? get currentRequest => _coordinator.currentRequest;

  /// Valid snapshot for the current request, or `null` while pending/empty.
  PerspectiveSnapshot? get snapshot => _coordinator.snapshot;

  bool get isPending => _coordinator.isPending;

  /// Last error reported by the resolver for the current request, if any.
  Object? get resolutionError => _resolutionError;

  /// Resolution of [targetId] seen from the current center, or `null` until a
  /// snapshot matching the current request is available.
  KinshipResolution? resolutionFor(PersonId targetId) =>
      _coordinator.snapshot?.resolutionFor(targetId);

  /// Valid open explanation selection bound to both endpoints, or `null`.
  RelationExplanationSelection? get explanationSelection {
    final RelationExplanationSelection? selection = _explanationSelection;
    if (selection == null) {
      return null;
    }
    final PerspectiveSnapshot? snapshot = this.snapshot;
    final PerspectiveRequest? request = currentRequest;
    if (snapshot == null ||
        request == null ||
        !selection.matches(request) ||
        !snapshot.matches(selection.request)) {
      return null;
    }
    if (selection.targetId == selection.centerId ||
        !tree.hasPerson(selection.targetId)) {
      return null;
    }
    if (snapshot.resolutionFor(selection.targetId) == null) {
      return null;
    }
    return selection;
  }

  bool get hasOpenExplanation => explanationSelection != null;

  PersonId? get explainedTargetId => explanationSelection?.targetId;

  int get selectedExplanationIndex =>
      explanationSelection?.selectedExplanationIndex ?? 0;

  /// Resolution for the open explanation's target, or `null` when closed.
  KinshipResolution? get explainedResolution =>
      explanationSelection?.resolutionIn(snapshot);

  /// Every independent explanation of the open target in ranked meaning order.
  List<RelationExplanation> get explanations =>
      explainedResolution?.explanations ?? const <RelationExplanation>[];

  /// Explanation currently selected for path highlighting, or `null` when no
  /// open result carries a traced explanation.
  RelationExplanation? get selectedExplanation {
    final List<RelationExplanation> entries = explanations;
    if (entries.isEmpty) {
      return null;
    }
    final int index = selectedExplanationIndex;
    if (index < 0 || index >= entries.length) {
      return entries.first;
    }
    return entries[index];
  }

  /// Persons and layout edges to highlight for the open explanation path.
  RelationPathHighlight get pathHighlight {
    final RelationExplanationSelection? selection = explanationSelection;
    if (selection == null) {
      return RelationPathHighlight.empty();
    }
    final RelationExplanation? explanation = selectedExplanation;
    if (explanation != null) {
      return RelationPathHighlight.forExplanation(_layout, explanation);
    }
    return RelationPathHighlight.endpoints(
      selection.centerId,
      selection.targetId,
    );
  }

  /// Opens the "how are we related?" explanation for [targetId] against the
  /// current snapshot without changing the center.
  ///
  /// Returns `false` while the current perspective is pending. Selecting the
  /// center or an unknown person throws [ArgumentError].
  bool openExplanation(PersonId targetId) {
    if (!tree.hasPerson(targetId)) {
      throw ArgumentError.value(
        targetId.value,
        'targetId',
        'person is not in tree "${tree.id.value}"',
      );
    }
    if (targetId == centerId) {
      throw ArgumentError.value(
        targetId.value,
        'targetId',
        'the center person has no relation to explain to itself',
      );
    }
    final PerspectiveSnapshot? currentSnapshot = snapshot;
    if (currentSnapshot == null) {
      return false;
    }
    final RelationExplanationSelection selection =
        RelationExplanationSelection.open(
          snapshot: currentSnapshot,
          targetId: targetId,
        );
    if (_explanationSelection == selection) {
      return false;
    }
    _explanationSelection = selection;
    _notify();
    return true;
  }

  /// Selects one explanation index to highlight; the center stays unchanged.
  ///
  /// Throws [StateError] when no explanation is open and [RangeError] when
  /// [index] is outside the target's explanations.
  void selectExplanation(int index) {
    final RelationExplanationSelection? selection = explanationSelection;
    if (selection == null) {
      throw StateError('No relation explanation is open');
    }
    final List<RelationExplanation> entries = explanations;
    if (index < 0 || index >= entries.length) {
      throw RangeError.index(index, entries, 'index');
    }
    if (selection.selectedExplanationIndex == index) {
      return;
    }
    _explanationSelection = selection.copyWith(selectedExplanationIndex: index);
    _notify();
  }

  /// Closes any open explanation and clears its path highlight.
  void closeExplanation() {
    if (_explanationSelection == null) {
      return;
    }
    _explanationSelection = null;
    _notify();
  }

  /// Selects [personId] as the center and immediately invalidates old labels.
  ///
  /// Re-selecting the current center is a no-op; tapping another occurrence of
  /// the same person keeps one perspective. Selecting an unknown person throws
  /// [ArgumentError] without changing state. Any open explanation is closed in
  /// the same transition because its center or target perspective changed.
  void selectCenter(PersonId personId) {
    final PerspectiveRequest? request = _coordinator.changeCenter(personId);
    if (request == null) {
      return;
    }
    _explanationSelection = null;
    _resolutionError = null;
    _resolveRequest(request, notifyPending: true);
  }

  /// Applies an immutable edit of the current tree and refreshes perspective.
  void editTree(FamilyTree editedTree) {
    if (editedTree.id != _coordinator.treeId) {
      replaceTree(editedTree);
      return;
    }
    if (identical(editedTree, _coordinator.tree)) {
      return;
    }
    final PerspectiveRequest? request = _coordinator.applyEdit(editedTree);
    _explanationSelection = null;
    _layout = TreeLayout.compute(editedTree, metrics: _metrics);
    _resolutionError = null;
    if (request == null) {
      _notify();
      return;
    }
    _resolveRequest(request, notifyPending: true);
  }

  /// Restores data into the same tree with a new restore generation.
  ///
  /// Person identifiers, occurrence identifiers and the selected center (when
  /// still present) are preserved; stale results from the old generation are
  /// rejected even if they carry the same center.
  void restoreTree(FamilyTree restoredTree, {int? restoreGeneration}) {
    final PerspectiveRequest? request = _coordinator.restoreTree(
      restoredTree,
      restoreGeneration: restoreGeneration,
    );
    _explanationSelection = null;
    _layout = TreeLayout.compute(restoredTree, metrics: _metrics);
    _resolutionError = null;
    if (request == null) {
      _notify();
      return;
    }
    _resolveRequest(request, notifyPending: true);
  }

  /// Switches to another tree, resetting revision and restore generation.
  void replaceTree(FamilyTree replacement, {PersonId? initialCenterId}) {
    final PerspectiveRequest? request = _coordinator.replaceTree(
      replacement,
      initialCenterId: initialCenterId,
    );
    _explanationSelection = null;
    _layout = TreeLayout.compute(replacement, metrics: _metrics);
    _resolutionError = null;
    if (request == null) {
      _notify();
      return;
    }
    _resolveRequest(request, notifyPending: true);
  }

  /// Applies a new tree from the parent widget: edits keep the tree identity
  /// and revision, while another tree identity replaces the coordinator state.
  void updateTree(FamilyTree nextTree) {
    if (identical(nextTree, _coordinator.tree)) {
      return;
    }
    if (nextTree.id != _coordinator.treeId) {
      replaceTree(nextTree);
    } else {
      editTree(nextTree);
    }
  }

  void _resolveRequest(
    PerspectiveRequest request, {
    required bool notifyPending,
  }) {
    final FamilyTree requestTree = _coordinator.tree;
    final FutureOr<PerspectiveSnapshot> outcome;
    try {
      outcome = _resolver(requestTree, request);
    } catch (error) {
      if (!_disposed && _coordinator.currentRequest == request) {
        _resolutionError = error;
        if (notifyPending) {
          notifyListeners();
        }
      }
      return;
    }
    if (outcome is Future<PerspectiveSnapshot>) {
      if (!_disposed && notifyPending) {
        notifyListeners();
      }
      outcome.then(
        (PerspectiveSnapshot snapshot) {
          if (_disposed) {
            return;
          }
          try {
            final PerspectiveSnapshot? accepted = _coordinator.acceptSnapshot(
              snapshot,
            );
            if (accepted == null) {
              return;
            }
          } catch (error) {
            if (_coordinator.currentRequest != request) {
              return;
            }
            _resolutionError = error;
            notifyListeners();
            return;
          }
          _resolutionError = null;
          notifyListeners();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (_disposed || _coordinator.currentRequest != request) {
            return;
          }
          _resolutionError = error;
          notifyListeners();
        },
      );
      return;
    }
    final PerspectiveSnapshot? accepted = _coordinator.acceptSnapshot(outcome);
    if (accepted != null) {
      _resolutionError = null;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

PerspectiveSnapshot _computeSynchronously(
  FamilyTree tree,
  PerspectiveRequest request,
) => const PerspectiveComputer().compute(tree, request);
