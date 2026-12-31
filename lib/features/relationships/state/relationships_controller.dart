import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_person.dart';
import '../../../application/family/add_relative.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/parent_link.dart';
import '../../../domain/family/person.dart';

/// View state controller for the unified add-person / add-relative flow.
///
/// It wraps one pure-Dart [AddPersonSession] for a pinned owner identity,
/// notifies listeners once per effective draft change and exposes the latest
/// save/confirmation result so the sheet can show success or rejection without
/// owning any domain rules.
class RelationshipsController extends ChangeNotifier {
  RelationshipsController({
    required FamilyTree tree,
    required PersonId? subjectId,
  }) : _session = AddPersonSession(tree: tree, subjectId: subjectId);

  final AddPersonSession _session;
  AddPersonSaved? _lastSaved;
  List<AddPersonProblem> _lastProblems = const <AddPersonProblem>[];
  bool _disposed = false;

  AddPersonSession get session => _session;

  FamilyTree get tree => _session.tree;

  FamilyTreeId get treeId => _session.treeId;

  PersonId? get subjectId => _session.subjectId;

  AddPersonDraft get draft => _session.draft;

  AddPersonPlan get plan => _session.plan;

  bool get isDirty => _session.isDirty;

  AddPersonSaved? get lastSaved => _lastSaved;

  List<AddPersonProblem> get lastProblems => _lastProblems;

  AddSameOtherParentSuggestion? get sameOtherParentSuggestion =>
      _session.sameOtherParentSuggestion;

  PersonId? get spouseShortcutSpouseId => _session.spouseShortcutSpouseId;

  void _clearResult() {
    _lastSaved = null;
    _lastProblems = const <AddPersonProblem>[];
  }

  void _afterChange(bool changed) {
    if (!changed) {
      return;
    }
    _clearResult();
    _notify();
  }

  void setRelation(AddRelativeKind? relation) {
    _afterChange(_session.setRelation(relation));
  }

  void setTargetMode(AddTargetMode mode) {
    _afterChange(_session.setTargetMode(mode));
  }

  void setExistingTarget(PersonId? personId) {
    _afterChange(_session.setExistingTarget(personId));
  }

  void setNewPersonName(String name) {
    _afterChange(_session.setNewPersonName(name));
  }

  void setTargetSex(AddPersonSex sex) {
    _afterChange(_session.setTargetSex(sex));
  }

  void setSpouseConsummated(bool value) {
    _afterChange(_session.setSpouseConsummated(value));
  }

  void setAcknowledgeClaimWarnings(bool value) {
    _afterChange(_session.setAcknowledgeClaimWarnings(value));
  }

  void setOtherParent(PersonId? personId) {
    _afterChange(_session.setOtherParent(personId));
  }

  void setOtherParentUnknown() {
    _afterChange(_session.setOtherParentUnknown());
  }

  void setOtherParentNewPerson() {
    _afterChange(_session.setOtherParentNewPerson());
  }

  void setOtherParentNewName(String name) {
    _afterChange(_session.setOtherParentNewName(name));
  }

  bool useSameOtherParentSuggestion() {
    final bool changed = _session.useSameOtherParentSuggestion();
    if (changed) {
      _clearResult();
      _notify();
    }
    return changed;
  }

  bool dismissSameOtherParentSuggestion() {
    final bool changed = _session.dismissSameOtherParentSuggestion();
    if (changed) {
      _notify();
    }
    return changed;
  }

  bool useSpouseShortcut(AddRelativeKind childRelation) {
    final bool changed = _session.useSpouseShortcut(childRelation);
    if (changed) {
      _clearResult();
      _notify();
    }
    return changed;
  }

  void setLinkParentsAsCurrentSpouse(bool value) {
    _afterChange(_session.setLinkParentsAsCurrentSpouse(value));
  }

  void setSharedParentUnknown(ParentRole role) {
    _afterChange(_session.setSharedParentUnknown(role));
  }

  void setSharedParentNewPerson(ParentRole role) {
    _afterChange(_session.setSharedParentNewPerson(role));
  }

  void setSharedParentExisting(ParentRole role, PersonId? personId) {
    _afterChange(_session.setSharedParentExisting(role, personId));
  }

  void setSharedParentNewName(ParentRole role, String name) {
    _afterChange(_session.setSharedParentNewName(role, name));
  }

  int addRow(
    AddPersonRelativeKind kind, {
    AddPersonSiblingKind siblingKind = AddPersonSiblingKind.unspecified,
  }) {
    final int key = _session.addRow(kind, siblingKind: siblingKind);
    _clearResult();
    _notify();
    return key;
  }

  void removeRow(int key) {
    _afterChange(_session.removeRow(key));
  }

  void setRowName(int key, String name) {
    _afterChange(_session.setRowName(key, name));
  }

  void setRowExistingPerson(int key, PersonId personId) {
    _afterChange(_session.setRowExistingPerson(key, personId));
  }

  void setRowUseNewPerson(int key) {
    _afterChange(_session.setRowUseNewPerson(key));
  }

  void setRowSiblingKind(int key, AddPersonSiblingKind kind) {
    _afterChange(_session.setRowSiblingKind(key, kind));
  }

  /// Legacy no-op retained for callers of the old N21 explicit-role API.
  ///
  /// R02 now forbids linking an unknown-sex parent at all, so explicit parent
  /// roles are never used to bypass the recorded-sex requirement.
  void setSubjectParentRole(Object? role) {}

  /// Legacy no-op retained for callers of the old N21 explicit-role API.
  void setOtherParentRole(Object? role) {}

  /// Saves against [latestTree] (or reports a stale/tree mismatch rejection).
  ///
  /// A null [latestTree] means the tree is no longer available; the edit is
  /// rejected without redirecting to another tree or person.
  AddPersonSaveResult save({required FamilyTree? latestTree}) {
    final AddPersonSaveResult result = latestTree == null
        ? AddPersonRejected(const <AddPersonProblem>[
            AddPersonProblem(AddPersonProblemCode.treeMismatch),
          ])
        : _session.save(latestTree: latestTree);
    _applyResult(result);
    return result;
  }

  /// Confirms siblinghood for one pending suggestion without fake parents.
  AddPersonSaveResult confirmSibling({
    required AddRelativeSiblingSuggestion suggestion,
    required FamilyTree? latestTree,
  }) {
    final AddPersonSaveResult result = latestTree == null
        ? AddPersonRejected(const <AddPersonProblem>[
            AddPersonProblem(AddPersonProblemCode.treeMismatch),
          ])
        : _session.confirmSibling(
            parentId: suggestion.parentId,
            relativeId: suggestion.relativeId,
            latestTree: latestTree,
          );
    _applyResult(result);
    return result;
  }

  void _applyResult(AddPersonSaveResult result) {
    switch (result) {
      case AddPersonSaved():
        _lastSaved = result;
        _lastProblems = const <AddPersonProblem>[];
      case AddPersonRejected(:final List<AddPersonProblem> problems):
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
    _session.clearSuggestionAndShortcuts();
    _disposed = true;
    super.dispose();
  }
}
