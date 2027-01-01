import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../application/family/undo_edit.dart';
import '../../../application/perspective/change_center.dart';
import '../../../application/perspective/perspective_snapshot.dart';
import '../../../application/perspective/relation_explanation.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/kinship/kinship_engine.dart';
import '../../../domain/kinship/resolution/relation_explainer.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';
import '../navigation/branch_visibility.dart';
import '../navigation/camera_controller.dart';
import '../navigation/scene_history.dart';

/// Holds the tree layout and current perspective of one displayed tree.
///
/// The controller derives the layout from the tree, metrics, direction and
/// the active center (including its clicked occurrence anchor). A center or
/// anchor change immediately recomputes the layout and reorders cards by
/// kinship proximity (decision 0045); zoom, explanation and search changes
/// never move cards or edges. Every center change, tree edit and restore
/// invalidates the old snapshot in the same state transition before a new
/// lookup is dispatched. A late result is accepted only when its request
/// matches the current tree identity, restore generation, data revision,
/// center and request sequence; stale results are ignored and never emit a
/// notification. Navigation state (bounded zoom, collapsed branches and
/// per-tree scene history) lives beside the layout; collapsing or expanding a
/// branch reflows the displayed layout with the previous layout as a soft
/// guide, while restoring a scene recomputes labels from the current snapshot.
class TreeController extends ChangeNotifier {
  TreeController({
    required FamilyTree tree,
    PersonId? initialCenterId,
    TreeLayoutMetrics metrics = const TreeLayoutMetrics(),
    LayoutDirection direction = LayoutDirection.rtl,
    PerspectiveResolver? resolver,
    int restoreGeneration = 0,
    double? initialZoom,
  }) : _metrics = metrics,
       _direction = direction,
       _resolver = resolver ?? _computeSynchronously,
       _camera = CameraController(initialZoom: initialZoom ?? 1.0),
       _hasExplicitInitialZoom = initialZoom != null,
       _coordinator = PerspectiveCoordinator(
         tree: tree,
         initialCenterId: initialCenterId,
         restoreGeneration: restoreGeneration,
       ) {
    _baseLayout = TreeLayout.compute(
      tree,
      metrics: metrics,
      direction: direction,
      centerId: _coordinator.centerId,
    );
    _layout = _baseLayout;
    _visibility = BranchVisibility.resolve(_baseLayout, _collapsedPersonIds);
    final PerspectiveRequest? initial = _coordinator.currentRequest;
    if (initial != null) {
      _resolveRequest(initial, notifyPending: false);
    }
  }

  TreeLayoutMetrics _metrics;
  LayoutDirection _direction;
  final PerspectiveResolver _resolver;
  final CameraController _camera;
  final bool _hasExplicitInitialZoom;
  final SceneHistory _sceneHistory = SceneHistory();
  late final PerspectiveCoordinator _coordinator;
  late TreeLayout _baseLayout;
  late TreeLayout _layout;
  late BranchVisibility _visibility;
  OccurrenceId? _centerOccurrenceId;
  Set<PersonId> _collapsedPersonIds = const <PersonId>{};
  RelationExplanationSelection? _explanationSelection;
  Object? _resolutionError;
  bool _disposed = false;
  final UndoEdit<FamilyTree> _undoHistory = UndoEdit<FamilyTree>();
  bool _isUndoing = false;

  FamilyTree get tree => _coordinator.tree;
  TreeLayout get layout => _layout;
  TreeLayout get baseLayout => _baseLayout;
  TreeLayoutMetrics get metrics => _metrics;
  LayoutDirection get direction => _direction;
  PersonId? get centerId => _coordinator.centerId;
  OccurrenceId? get centerOccurrenceId => _layout.centerOccurrenceId;
  double get zoom => _camera.zoom;

  /// Whether the caller supplied an explicit [initialZoom] opt-out.
  ///
  /// A controller created without an explicit zoom lets the tree screen run
  /// its automatic `fitCore` opening fit, including in the production
  /// AppShell/AppRouter path.
  bool get hasExplicitInitialZoom => _hasExplicitInitialZoom;

  double get minZoom => CameraController.minZoom;
  double get maxZoom => CameraController.maxZoom;
  bool get canZoomIn => _camera.canZoomIn;
  bool get canZoomOut => _camera.canZoomOut;
  double? nextZoomIn() => _camera.nextZoomIn();
  double? nextZoomOut() => _camera.nextZoomOut();

  /// Current collapsed branch roots; immutable snapshot for rendering.
  Set<PersonId> get collapsedPersonIds => _collapsedPersonIds;

  /// Visibility of occurrences and routes after applying collapsed branches.
  BranchVisibility get visibility => _visibility;

  /// Whether a previous valid scene exists for the current tree.
  bool get canGoBack =>
      _sceneHistory.canGoBack(tree.id, isValid: _isSceneValid);

  /// Owner ("me") card when present in the current tree.
  PersonId? get ownerId => tree.ownerId;

  /// Whether the last edit can be undone.
  bool get canUndo => _undoHistory.canUndo;

  /// Whether the return-to-me action can select a valid owner card.
  bool get canReturnToMe {
    final PersonId? owner = tree.ownerId;
    return owner != null && tree.hasPerson(owner);
  }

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

  /// Raises the zoom factor by one step and notifies when it changed.
  double zoomIn() {
    final double before = _camera.zoom;
    final double after = _camera.zoomIn();
    if (after != before) {
      _notify();
    }
    return after;
  }

  /// Lowers the zoom factor by one step and notifies when it changed.
  double zoomOut() {
    final double before = _camera.zoom;
    final double after = _camera.zoomOut();
    if (after != before) {
      _notify();
    }
    return after;
  }

  /// Sets an arbitrary bounded zoom factor (for pinch gestures and buttons).
  double setZoom(double value) {
    final double before = _camera.zoom;
    final double after = _camera.setZoom(value);
    if (after != before) {
      _notify();
    }
    return after;
  }

  /// Selects [personId] as the center and immediately invalidates old labels.
  ///
  /// Selecting an unknown person or an occurrence that does not belong to the
  /// person throws [ArgumentError] without changing state. Re-selecting the
  /// current center with its current active occurrence is a no-op; selecting
  /// another occurrence of the same person (decision 0045) updates the anchor,
  /// recomputes the proximity layout and moves the camera to that occurrence
  /// while keeping one perspective. Changing the center person recomputes the
  /// layout with the new center/occurrence anchor, closes any open
  /// explanation, expands collapsed branches hiding the person and records
  /// the previous scene for the per-tree back action.
  void selectCenter(PersonId personId, {OccurrenceId? occurrenceId}) {
    if (!tree.hasPerson(personId)) {
      throw ArgumentError.value(
        personId.value,
        'centerId',
        'person is not in tree "${tree.id.value}"',
      );
    }
    if (occurrenceId != null) {
      final NodePosition? occurrence = _baseLayout.registry.occurrenceById(
        occurrenceId,
      );
      if (occurrence == null || occurrence.personId != personId) {
        throw ArgumentError.value(
          occurrenceId.value,
          'occurrenceId',
          'occurrence does not belong to person "${personId.value}"',
        );
      }
    }
    if (centerId == personId) {
      final OccurrenceId? currentAnchor =
          _layout.centerOccurrenceId ??
          _baseLayout.primaryOccurrenceOf(personId)?.occurrenceId;
      final OccurrenceId? requestedAnchor = occurrenceId ?? currentAnchor;
      if (requestedAnchor == null || requestedAnchor == currentAnchor) {
        return;
      }
      final TreeScene previousScene = _currentScene();
      final TreeLayout previousDisplay = _layout;
      final TreeLayout previousBase = _baseLayout;
      _sceneHistory.record(tree.id, previousScene);
      _centerOccurrenceId = requestedAnchor;
      _baseLayout = TreeLayout.compute(
        tree,
        metrics: _metrics,
        direction: _direction,
        previous: previousBase,
        centerId: personId,
        centerOccurrenceId: _centerOccurrenceId,
      );
      _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
      _notify();
      return;
    }
    final TreeScene previousScene = _currentScene();
    final Set<PersonId> nextCollapsed = _collapsedWithoutHiding(personId);
    final PerspectiveRequest? request = _coordinator.changeCenter(personId);
    if (request == null) {
      return;
    }
    _sceneHistory.record(tree.id, previousScene);
    final TreeLayout previousDisplay = _layout;
    final TreeLayout previousBase = _baseLayout;
    _centerOccurrenceId = occurrenceId;
    _collapsedPersonIds = Set<PersonId>.unmodifiable(nextCollapsed);
    _baseLayout = TreeLayout.compute(
      tree,
      metrics: _metrics,
      direction: _direction,
      previous: previousBase,
      centerId: personId,
      centerOccurrenceId: _centerOccurrenceId,
    );
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _explanationSelection = null;
    _resolutionError = null;
    _resolveRequest(request, notifyPending: true);
  }

  /// Collapses or expands the branch rooted at [personId], reflowing the
  /// displayed layout with the previous layout as a soft guide. Collapsing
  /// hides descendants and closes an explanation whose target becomes hidden;
  /// if the current center would be hidden the center moves to the collapsed
  /// root in the same transition. Expanding reveals descendants with labels
  /// formatted from the current center's snapshot.
  bool toggleBranch(PersonId personId) {
    if (!tree.hasPerson(personId)) {
      throw ArgumentError.value(
        personId.value,
        'personId',
        'person is not in tree "${tree.id.value}"',
      );
    }
    if (_collapsedPersonIds.contains(personId)) {
      return expandBranch(personId);
    }
    return collapseBranch(personId);
  }

  /// Collapses the branch rooted at [personId], recording the previous scene.
  bool collapseBranch(PersonId personId) {
    if (!tree.hasPerson(personId)) {
      throw ArgumentError.value(
        personId.value,
        'personId',
        'person is not in tree "${tree.id.value}"',
      );
    }
    if (_collapsedPersonIds.contains(personId) ||
        !_visibility.hasChildren(personId)) {
      return false;
    }
    final TreeScene previousScene = _currentScene();
    final Set<PersonId> nextCollapsed = <PersonId>{
      ..._collapsedPersonIds,
      personId,
    };
    final TreeLayout previousDisplay = _layout;
    final BranchVisibility nextVisibility = BranchVisibility.resolve(
      _baseLayout,
      nextCollapsed,
    );
    final PersonId? previousCenter = centerId;
    if (previousCenter != null &&
        previousCenter != personId &&
        !nextVisibility.isPersonVisible(previousCenter)) {
      final Set<PersonId> visibleCollapsed = _collapsedWithoutHiding(
        personId,
        source: nextCollapsed,
      );
      final PerspectiveRequest? request = _coordinator.changeCenter(personId);
      _sceneHistory.record(tree.id, previousScene);
      final TreeLayout previousBase = _baseLayout;
      _centerOccurrenceId = null;
      _collapsedPersonIds = Set<PersonId>.unmodifiable(visibleCollapsed);
      _baseLayout = TreeLayout.compute(
        tree,
        metrics: _metrics,
        direction: _direction,
        previous: previousBase,
        centerId: personId,
        centerOccurrenceId: _centerOccurrenceId,
      );
      _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
      _explanationSelection = null;
      _resolutionError = null;
      if (request == null) {
        _notify();
        return true;
      }
      _resolveRequest(request, notifyPending: true);
      return true;
    }
    _collapsedPersonIds = Set<PersonId>.unmodifiable(nextCollapsed);
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    final PersonId? explained = explainedTargetId;
    if (explained != null && !_visibility.isPersonVisible(explained)) {
      _explanationSelection = null;
    }
    _notify();
    return true;
  }

  /// Expands the collapsed branch rooted at [personId].
  bool expandBranch(PersonId personId) {
    if (!tree.hasPerson(personId)) {
      throw ArgumentError.value(
        personId.value,
        'personId',
        'person is not in tree "${tree.id.value}"',
      );
    }
    if (!_collapsedPersonIds.contains(personId)) {
      return false;
    }
    final Set<PersonId> nextCollapsed = <PersonId>{..._collapsedPersonIds}
      ..remove(personId);
    final TreeLayout previousDisplay = _layout;
    _collapsedPersonIds = Set<PersonId>.unmodifiable(nextCollapsed);
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _notify();
    return true;
  }

  /// Restores the nearest valid previous scene for the current tree.
  ///
  /// Invalid entries whose center no longer exists are skipped. Returning to a
  /// different center issues a fresh perspective request so no old label stays
  /// under the restored center; zoom stays unchanged. Returns `false` when the
  /// current tree has no restorable scene.
  bool goBack() {
    final TreeScene? restored = _sceneHistory.popValid(
      tree.id,
      sanitize: _sanitizeScene,
    );
    if (restored == null) {
      return false;
    }
    final PersonId? previousCenter = centerId;
    final OccurrenceId? restoredAnchor = restored.centerOccurrenceId;
    if (restored.centerId != previousCenter) {
      final PersonId? targetCenter = restored.centerId;
      if (targetCenter == null) {
        return false;
      }
      final PerspectiveRequest? request = _coordinator.changeCenter(
        targetCenter,
      );
      if (request == null) {
        return false;
      }
      final TreeLayout previousDisplay = _layout;
      final TreeLayout previousBase = _baseLayout;
      _centerOccurrenceId = restoredAnchor;
      _collapsedPersonIds = Set<PersonId>.unmodifiable(
        restored.collapsedPersonIds,
      );
      _baseLayout = TreeLayout.compute(
        tree,
        metrics: _metrics,
        direction: _direction,
        previous: previousBase,
        centerId: targetCenter,
        centerOccurrenceId: _centerOccurrenceId,
      );
      _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
      _explanationSelection = null;
      _resolutionError = null;
      _resolveRequest(request, notifyPending: true);
      return true;
    }
    final TreeLayout previousDisplay = _layout;
    final TreeLayout previousBase = _baseLayout;
    final bool anchorChanged = _centerOccurrenceId != restoredAnchor;
    _centerOccurrenceId = restoredAnchor;
    if (anchorChanged) {
      _baseLayout = TreeLayout.compute(
        tree,
        metrics: _metrics,
        direction: _direction,
        previous: previousBase,
        centerId: centerId,
        centerOccurrenceId: _centerOccurrenceId,
      );
    }
    _collapsedPersonIds = Set<PersonId>.unmodifiable(
      restored.collapsedPersonIds,
    );
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _explanationSelection = null;
    _notify();
    return true;
  }

  /// Returns to the tree owner ("me") card when one is present.
  ///
  /// Collapsed branches hiding the owner are expanded, labels are refreshed
  /// from the owner's perspective when the center changes, and the previous
  /// scene is recorded for [goBack]. Returns `false` when the owner card is
  /// absent, already centered and visible.
  bool returnToMe() {
    final PersonId? owner = tree.ownerId;
    if (owner == null || !tree.hasPerson(owner)) {
      return false;
    }
    final Set<PersonId> nextCollapsed = _collapsedWithoutHiding(owner);
    final bool sameCenter = centerId == owner;
    final bool sameCollapsed = _samePersonSet(
      nextCollapsed,
      _collapsedPersonIds,
    );
    if (sameCenter && sameCollapsed) {
      return false;
    }
    final TreeScene previousScene = _currentScene();
    if (!sameCenter) {
      final PerspectiveRequest? request = _coordinator.changeCenter(owner);
      if (request == null) {
        return false;
      }
      _sceneHistory.record(tree.id, previousScene);
      final TreeLayout previousDisplay = _layout;
      final TreeLayout previousBase = _baseLayout;
      _centerOccurrenceId = null;
      _collapsedPersonIds = Set<PersonId>.unmodifiable(nextCollapsed);
      _baseLayout = TreeLayout.compute(
        tree,
        metrics: _metrics,
        direction: _direction,
        previous: previousBase,
        centerId: owner,
        centerOccurrenceId: _centerOccurrenceId,
      );
      _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
      _explanationSelection = null;
      _resolutionError = null;
      _resolveRequest(request, notifyPending: true);
      return true;
    }
    final TreeLayout previousDisplay = _layout;
    _collapsedPersonIds = Set<PersonId>.unmodifiable(nextCollapsed);
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _explanationSelection = null;
    _notify();
    return true;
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
    if (!_isUndoing) {
      _undoHistory.push(_coordinator.tree);
    }
    final PersonId? previousCenter = centerId;
    final PerspectiveRequest? request = _coordinator.applyEdit(editedTree);
    if (centerId != previousCenter) {
      _centerOccurrenceId = null;
    }
    _explanationSelection = null;
    final TreeLayout previousDisplay = _layout;
    _baseLayout = TreeLayout.compute(
      editedTree,
      metrics: _metrics,
      direction: _direction,
      previous: _baseLayout,
      centerId: centerId,
      centerOccurrenceId: _centerOccurrenceId,
    );
    _reconcileCollapsedAfterBaseChange(editedTree);
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _resolutionError = null;
    if (request == null) {
      _notify();
      return;
    }
    _resolveRequest(request, notifyPending: true);
  }

  /// Undoes the last edit by restoring the previous tree snapshot.
  ///
  /// Returns `false` when there is nothing to undo. The restored edit is kept
  /// on the redo stack and can be reapplied with [redo].
  bool undo() {
    final FamilyTree? previous = _undoHistory.undo();
    if (previous == null) {
      return false;
    }
    _isUndoing = true;
    try {
      editTree(previous);
    } finally {
      _isUndoing = false;
    }
    return true;
  }

  /// Reapplies the last undone edit.
  bool redo() {
    final FamilyTree? next = _undoHistory.redo();
    if (next == null) {
      return false;
    }
    _isUndoing = true;
    try {
      editTree(next);
    } finally {
      _isUndoing = false;
    }
    return true;
  }

  /// Restores data into the same tree with a new restore generation.
  ///
  /// Person identifiers, occurrence identifiers and the selected center (when
  /// still present) are preserved; stale results from the old generation are
  /// rejected even if they carry the same center.
  void restoreTree(FamilyTree restoredTree, {int? restoreGeneration}) {
    final PersonId? previousCenter = centerId;
    final PerspectiveRequest? request = _coordinator.restoreTree(
      restoredTree,
      restoreGeneration: restoreGeneration,
    );
    if (centerId != previousCenter) {
      _centerOccurrenceId = null;
    }
    _explanationSelection = null;
    final TreeLayout previousDisplay = _layout;
    _baseLayout = TreeLayout.compute(
      restoredTree,
      metrics: _metrics,
      direction: _direction,
      previous: _baseLayout,
      centerId: centerId,
      centerOccurrenceId: _centerOccurrenceId,
    );
    _reconcileCollapsedAfterBaseChange(restoredTree);
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _sceneHistory.clear(restoredTree.id);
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
    _centerOccurrenceId = null;
    _explanationSelection = null;
    final TreeLayout previousDisplay = _layout;
    _baseLayout = TreeLayout.compute(
      replacement,
      metrics: _metrics,
      direction: _direction,
      centerId: centerId,
      centerOccurrenceId: _centerOccurrenceId,
    );
    _collapsedPersonIds = const <PersonId>{};
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _sceneHistory.prune(replacement.id, isValid: _isSceneValid);
    _resolutionError = null;
    if (request == null) {
      _notify();
      return;
    }
    _resolveRequest(request, notifyPending: true);
  }

  /// Recomputes the layout after metrics change while keeping the selected
  /// center, zoom, collapsed branches and history where still valid.
  void updateMetrics(TreeLayoutMetrics metrics) {
    if (metrics == _metrics) {
      return;
    }
    _metrics = metrics;
    final TreeLayout previousDisplay = _layout;
    _baseLayout = TreeLayout.compute(
      tree,
      metrics: metrics,
      direction: _direction,
      previous: _baseLayout,
      centerId: centerId,
      centerOccurrenceId: _centerOccurrenceId,
    );
    _reconcileCollapsedAfterBaseChange(tree);
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    _notify();
  }

  /// Recomputes the layout for a new reading direction (rtl/ltr).
  ///
  /// Pass `notify: false` only for the synchronous first dependency
  /// resolution inside [TreeScreen], before the first frame is built, so the
  /// initial frame already carries the correct direction without marking
  /// listeners dirty mid-build.
  void updateDirection(LayoutDirection direction, {bool notify = true}) {
    if (direction == _direction) {
      return;
    }
    _direction = direction;
    final TreeLayout previousDisplay = _layout;
    _baseLayout = TreeLayout.compute(
      tree,
      metrics: _metrics,
      direction: direction,
      previous: _baseLayout,
      centerId: centerId,
      centerOccurrenceId: _centerOccurrenceId,
    );
    _reconcileCollapsedAfterBaseChange(tree);
    _refreshVisibilityAndDisplay(previousDisplay: previousDisplay);
    if (notify) {
      _notify();
    }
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

  TreeScene _currentScene() => TreeScene(
    centerId: centerId,
    centerOccurrenceId: _centerOccurrenceId,
    collapsedPersonIds: _collapsedPersonIds,
  );

  bool _isSceneValid(TreeScene scene) {
    final PersonId? sceneCenter = scene.centerId;
    if (sceneCenter == null) {
      return tree.people.isEmpty;
    }
    return tree.hasPerson(sceneCenter);
  }

  TreeScene? _sanitizeScene(TreeScene scene) {
    if (!_isSceneValid(scene)) {
      return null;
    }
    final PersonId? sceneCenter = scene.centerId;
    if (sceneCenter == null) {
      return TreeScene(centerId: null);
    }
    final Set<PersonId> existing = <PersonId>{
      for (final PersonId personId in scene.collapsedPersonIds)
        if (tree.hasPerson(personId) &&
            _visibility.childBearingPersonIds.contains(personId))
          personId,
    };
    final OccurrenceId? anchor = scene.centerOccurrenceId;
    final OccurrenceId? validAnchor =
        anchor != null &&
            _baseLayout.registry.occurrenceById(anchor)?.personId == sceneCenter
        ? anchor
        : null;
    return TreeScene(
      centerId: sceneCenter,
      centerOccurrenceId: validAnchor,
      collapsedPersonIds: _collapsedWithoutHiding(
        sceneCenter,
        source: existing,
      ),
    );
  }

  static bool _samePersonSet(Set<PersonId> first, Set<PersonId> second) {
    if (first.length != second.length) {
      return false;
    }
    for (final PersonId personId in first) {
      if (!second.contains(personId)) {
        return false;
      }
    }
    return true;
  }

  Set<PersonId> _collapsedWithoutHiding(
    PersonId personId, {
    Set<PersonId>? source,
  }) {
    final Set<PersonId> current = source ?? _collapsedPersonIds;
    final Set<PersonId> kept = <PersonId>{};
    for (final PersonId root in current) {
      final Set<PersonId> candidate = <PersonId>{...kept, root};
      final BranchVisibility visibility = BranchVisibility.resolve(
        _baseLayout,
        candidate,
      );
      if (visibility.isPersonVisible(personId)) {
        kept.add(root);
      }
    }
    return kept;
  }

  void _refreshVisibilityAndDisplay({TreeLayout? previousDisplay}) {
    _visibility = BranchVisibility.resolve(_baseLayout, _collapsedPersonIds);
    if (_collapsedPersonIds.isEmpty) {
      _layout = _baseLayout;
      return;
    }
    _layout = TreeLayout.compute(
      tree,
      metrics: _metrics,
      direction: _direction,
      previous: previousDisplay,
      excludedPersonIds: _visibility.hiddenPersonIds,
      centerId: centerId,
      centerOccurrenceId: _centerOccurrenceId,
    );
  }

  void _reconcileCollapsedAfterBaseChange(FamilyTree nextTree) {
    final BranchVisibility full = BranchVisibility.resolve(
      _baseLayout,
      const <PersonId>{},
    );
    final Set<PersonId> existing = <PersonId>{
      for (final PersonId personId in _collapsedPersonIds)
        if (nextTree.hasPerson(personId) &&
            full.childBearingPersonIds.contains(personId))
          personId,
    };
    final PersonId? currentCenter = centerId;
    final Set<PersonId> kept = currentCenter == null
        ? existing
        : _collapsedWithoutHiding(currentCenter, source: existing);
    _collapsedPersonIds = Set<PersonId>.unmodifiable(kept);
    _sceneHistory.prune(nextTree.id, isValid: _isSceneValid);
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
