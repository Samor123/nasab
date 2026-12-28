import 'package:material_ui/material_ui.dart';

import '../../../application/family/person_profile.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';

/// View state controller for one pinned person profile.
///
/// Wraps one pure-Dart [PersonProfileSession], notifies once per effective
/// draft change and exposes the latest save result/problems so the sheet never
/// owns domain rules. Editing never changes the pinned tree or person identity.
class PersonProfileController extends ChangeNotifier {
  PersonProfileController({
    required FamilyTree tree,
    required PersonId personId,
  }) : _session = PersonProfileSession(tree: tree, personId: personId);

  final PersonProfileSession _session;
  PersonProfileSaved? _lastSaved;
  List<PersonProfileProblem> _lastProblems = const <PersonProfileProblem>[];
  bool _disposed = false;

  FamilyTreeId get treeId => _session.treeId;

  PersonId get personId => _session.personId;

  Person? get person => _session.person;

  PersonProfileDraft get draft => _session.draft;

  PersonProfileValidation get validation => _session.validation;

  PersonProfileSaved? get lastSaved => _lastSaved;

  List<PersonProfileProblem> get lastProblems => _lastProblems;

  void _update(PersonProfileDraft next) {
    if (next == _session.draft) {
      return;
    }
    _session.updateDraft(next);
    _lastSaved = null;
    _lastProblems = const <PersonProfileProblem>[];
    if (!_disposed) {
      notifyListeners();
    }
  }

  void setDisplayName(String value) =>
      _update(_session.draft.copyWith(displayName: value));

  void setSex(PersonSex? value) => _update(
    value == null
        ? _session.draft.copyWith(clearSex: true)
        : _session.draft.copyWith(sex: value),
  );

  void setLifeStatus(PersonLifeStatus value) =>
      _update(_session.draft.copyWith(lifeStatus: value));

  void setBirthDate(PersonDateDraft value) =>
      _update(_session.draft.copyWith(birthDate: value));

  void setDeathDate(PersonDateDraft value) =>
      _update(_session.draft.copyWith(deathDate: value));

  void setBirthPlace(String value) =>
      _update(_session.draft.copyWith(birthPlace: value));

  void setDeathPlace(String value) =>
      _update(_session.draft.copyWith(deathPlace: value));

  void setOccupation(String value) =>
      _update(_session.draft.copyWith(occupation: value));

  void setEducation(String value) =>
      _update(_session.draft.copyWith(education: value));

  void setResidence(String value) =>
      _update(_session.draft.copyWith(residence: value));

  void setBio(String value) => _update(_session.draft.copyWith(bio: value));

  void setNotes(String value) => _update(_session.draft.copyWith(notes: value));

  void setPhotoRef(String value) =>
      _update(_session.draft.copyWith(photoRef: value));

  /// Saves against [latestTree], or reports a stale/tree mismatch rejection.
  ///
  /// A null [latestTree] rejects with `treeMismatch` and does not redirect.
  PersonProfileSaveResult save({required FamilyTree? latestTree}) {
    final PersonProfileSaveResult result = latestTree == null
        ? PersonProfileRejected(const <PersonProfileProblem>[
            PersonProfileProblem(PersonProfileProblemCode.treeMismatch),
          ])
        : _session.save(latestTree: latestTree);
    switch (result) {
      case PersonProfileSaved():
        _lastSaved = result;
        _lastProblems = const <PersonProfileProblem>[];
      case PersonProfileRejected(:final List<PersonProfileProblem> problems):
        _lastSaved = null;
        _lastProblems = problems;
    }
    if (!_disposed) {
      notifyListeners();
    }
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
