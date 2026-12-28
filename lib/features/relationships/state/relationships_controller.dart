import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_relative.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/parent_link.dart';
import '../../../domain/family/person.dart';

/// View state controller for the quick-add relative flow.
///
/// It wraps one pure-Dart [AddRelativeSession] for a pinned owner identity,
/// notifies listeners once per effective draft change and exposes the latest
/// save/confirmation result so the sheet can show success or rejection without
/// owning any domain rules.
class RelationshipsController extends ChangeNotifier {
  RelationshipsController({
    required FamilyTree tree,
    required PersonId? subjectId,
  }) : _session = AddRelativeSession(tree: tree, subjectId: subjectId);

  final AddRelativeSession _session;
  AddRelativeSaved? _lastSaved;
  List<AddRelativeProblem> _lastProblems = const <AddRelativeProblem>[];
  bool _disposed = false;

  AddRelativeSession get session => _session;

  FamilyTree get tree => _session.tree;

  FamilyTreeId get treeId => _session.treeId;

  PersonId? get subjectId => _session.subjectId;

  AddRelativeDraft get draft => _session.draft;

  AddRelativePlan get plan => _session.plan;

  AddRelativeSaved? get lastSaved => _lastSaved;

  List<AddRelativeProblem> get lastProblems => _lastProblems;

  void _clearResult() {
    _lastSaved = null;
    _lastProblems = const <AddRelativeProblem>[];
  }

  void setRelation(AddRelativeKind? relation) {
    if (_session.draft.relation == relation) {
      return;
    }
    _session.setRelation(relation);
    _clearResult();
    _notify();
  }

  void setTargetMode(AddTargetMode mode) {
    if (_session.draft.targetMode == mode) {
      return;
    }
    _session.setTargetMode(mode);
    _clearResult();
    _notify();
  }

  void setExistingTarget(PersonId? personId) {
    if (_session.draft.existingTargetId == personId) {
      return;
    }
    _session.setExistingTarget(personId);
    _clearResult();
    _notify();
  }

  void setNewPersonName(String name) {
    if (_session.draft.newPersonName == name) {
      return;
    }
    _session.setNewPersonName(name);
    _clearResult();
    _notify();
  }

  void setOtherParent(PersonId? personId) {
    if (_session.draft.otherParentId == personId) {
      return;
    }
    _session.setOtherParent(personId);
    _clearResult();
    _notify();
  }

  void setSubjectParentRole(ParentRole? role) {
    if (_session.draft.subjectParentRole == role) {
      return;
    }
    _session.setSubjectParentRole(role);
    _clearResult();
    _notify();
  }

  void setOtherParentRole(ParentRole? role) {
    if (_session.draft.otherParentRole == role) {
      return;
    }
    _session.setOtherParentRole(role);
    _clearResult();
    _notify();
  }

  /// Saves against [latestTree] (or reports a stale/tree mismatch rejection).
  ///
  /// A null [latestTree] means the tree is no longer available; the edit is
  /// rejected without redirecting to another tree or person.
  AddRelativeSaveResult save({required FamilyTree? latestTree}) {
    final AddRelativeSaveResult result = latestTree == null
        ? AddRelativeRejected(const <AddRelativeProblem>[
            AddRelativeProblem(AddRelativeProblemCode.treeMismatch),
          ])
        : _session.save(latestTree: latestTree);
    _applyResult(result);
    return result;
  }

  /// Confirms siblinghood for one pending suggestion without fake parents.
  AddRelativeSaveResult confirmSibling({
    required AddRelativeSiblingSuggestion suggestion,
    required FamilyTree? latestTree,
  }) {
    final AddRelativeSaveResult result = latestTree == null
        ? AddRelativeRejected(const <AddRelativeProblem>[
            AddRelativeProblem(AddRelativeProblemCode.treeMismatch),
          ])
        : _session.confirmSibling(
            parentId: suggestion.parentId,
            relativeId: suggestion.relativeId,
            latestTree: latestTree,
          );
    _applyResult(result);
    return result;
  }

  void _applyResult(AddRelativeSaveResult result) {
    switch (result) {
      case AddRelativeSaved():
        _lastSaved = result;
        _lastProblems = const <AddRelativeProblem>[];
      case AddRelativeRejected(:final List<AddRelativeProblem> problems):
        _lastSaved = null;
        _lastProblems = problems;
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
