import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/layout/node_position.dart';

/// One restorable tree scene: selected center, clicked occurrence anchor and
/// collapsed branches.
///
/// Zoom and pan belong to the camera and are deliberately kept across scene
/// restoration, while the scene itself stores perspective identity, the
/// center occurrence anchor (L01/0045) and which branches were collapsed.
class TreeScene {
  TreeScene({
    required this.centerId,
    this.centerOccurrenceId,
    Iterable<PersonId> collapsedPersonIds = const <PersonId>[],
  }) : collapsedPersonIds = Set<PersonId>.unmodifiable(collapsedPersonIds);

  final PersonId? centerId;
  final OccurrenceId? centerOccurrenceId;
  final Set<PersonId> collapsedPersonIds;

  bool sameAs(TreeScene other) {
    if (centerId != other.centerId ||
        centerOccurrenceId != other.centerOccurrenceId ||
        collapsedPersonIds.length != other.collapsedPersonIds.length) {
      return false;
    }
    for (final PersonId personId in collapsedPersonIds) {
      if (!other.collapsedPersonIds.contains(personId)) {
        return false;
      }
    }
    return true;
  }

  @override
  bool operator ==(Object other) => other is TreeScene && sameAs(other);

  @override
  int get hashCode => Object.hash(
    centerId,
    centerOccurrenceId,
    Object.hashAllUnordered(collapsedPersonIds),
  );

  @override
  String toString() =>
      'TreeScene(center: ${centerId?.value}, collapsed: '
      '${collapsedPersonIds.map((PersonId id) => id.value).toList()})';
}

/// Per-tree stack of previous scenes for the tree back action.
///
/// Each tree identifier owns an independent stack, so restoring a scene in one
/// tree never consumes or observes another tree's history. Consecutive
/// duplicate scenes are not recorded, and callers may skip entries that became
/// invalid after data edits through [popValid].
class SceneHistory {
  SceneHistory({this.maxEntriesPerTree = 50}) : assert(maxEntriesPerTree > 0);

  final int maxEntriesPerTree;
  final Map<String, List<TreeScene>> _byTree = <String, List<TreeScene>>{};

  int depthOf(FamilyTreeId treeId) => _byTree[treeId.value]?.length ?? 0;

  bool canGoBack(
    FamilyTreeId treeId, {
    required bool Function(TreeScene scene) isValid,
  }) {
    final List<TreeScene>? entries = _byTree[treeId.value];
    if (entries == null) {
      return false;
    }
    for (final TreeScene scene in entries.reversed) {
      if (isValid(scene)) {
        return true;
      }
    }
    return false;
  }

  void record(FamilyTreeId treeId, TreeScene scene) {
    final List<TreeScene> entries = _byTree.putIfAbsent(
      treeId.value,
      () => <TreeScene>[],
    );
    if (entries.isNotEmpty && entries.last.sameAs(scene)) {
      return;
    }
    entries.add(scene);
    while (entries.length > maxEntriesPerTree) {
      entries.removeAt(0);
    }
  }

  /// Removes and returns the nearest valid previous scene for [treeId].
  ///
  /// Invalid entries are discarded while valid ones are sanitized by
  /// [sanitize], which returns `null` when the entry cannot be restored.
  TreeScene? popValid(
    FamilyTreeId treeId, {
    required TreeScene? Function(TreeScene scene) sanitize,
  }) {
    final List<TreeScene>? entries = _byTree[treeId.value];
    if (entries == null) {
      return null;
    }
    while (entries.isNotEmpty) {
      final TreeScene? restored = sanitize(entries.removeLast());
      if (restored != null) {
        return restored;
      }
    }
    return null;
  }

  void prune(
    FamilyTreeId treeId, {
    required bool Function(TreeScene scene) isValid,
  }) {
    final List<TreeScene>? entries = _byTree[treeId.value];
    if (entries == null) {
      return;
    }
    entries.removeWhere((TreeScene scene) => !isValid(scene));
  }

  void clear(FamilyTreeId treeId) {
    _byTree.remove(treeId.value);
  }
}
