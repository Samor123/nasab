import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';
import 'perspective_snapshot.dart';

/// Owns the current perspective identity of one tree and discards stale results.
///
/// Every center change, tree edit and restore issues a new [PerspectiveRequest]
/// whose sequence increases monotonically. The current snapshot is exposed only
/// while its request equals [currentRequest]; when the center changes the old
/// snapshot becomes unreachable in the same call, so no caller can pair old
/// labels with a new center. A result for an older tree, restore generation,
/// data revision, center or request sequence is rejected by [acceptSnapshot].
class PerspectiveCoordinator {
  PerspectiveCoordinator({
    required FamilyTree tree,
    PersonId? initialCenterId,
    int restoreGeneration = 0,
    int dataRevision = 0,
  }) : _tree = tree,
       _restoreGeneration = _nonNegative(
         restoreGeneration,
         'restoreGeneration',
       ),
       _dataRevision = _nonNegative(dataRevision, 'dataRevision'),
       _requestSequence = 0 {
    if (initialCenterId != null && !tree.hasPerson(initialCenterId)) {
      throw ArgumentError.value(
        initialCenterId.value,
        'initialCenterId',
        'person is not in tree "${tree.id.value}"',
      );
    }
    _centerId = _resolveCenter(tree, preferred: initialCenterId);
    _issueRequest();
  }

  FamilyTree _tree;
  int _restoreGeneration;
  int _dataRevision;
  int _requestSequence;
  late PersonId? _centerId;
  PerspectiveRequest? _currentRequest;
  PerspectiveSnapshot? _snapshot;

  FamilyTree get tree => _tree;
  FamilyTreeId get treeId => _tree.id;
  PersonId? get centerId => _centerId;
  int get restoreGeneration => _restoreGeneration;
  int get dataRevision => _dataRevision;
  int get requestSequence => _requestSequence;

  /// Latest request matching the current state, or `null` for an empty tree.
  PerspectiveRequest? get currentRequest => _currentRequest;

  /// Valid snapshot for the current request only; `null` while pending.
  PerspectiveSnapshot? get snapshot {
    final PerspectiveSnapshot? candidate = _snapshot;
    final PerspectiveRequest? current = _currentRequest;
    if (candidate == null || current == null || !candidate.matches(current)) {
      return null;
    }
    return candidate;
  }

  bool get isPending => _currentRequest != null && snapshot == null;

  /// Starts a new perspective request centered on [centerId].
  ///
  /// Returns `null` when the center is already selected (either satisfied or
  /// still pending), so repeated taps on the center card do no redundant work.
  /// Invalidates the previous snapshot immediately when the center changes.
  PerspectiveRequest? changeCenter(PersonId centerId) {
    if (!_tree.hasPerson(centerId)) {
      throw ArgumentError.value(
        centerId.value,
        'centerId',
        'person is not in tree "${_tree.id.value}"',
      );
    }
    if (_centerId == centerId) {
      return null;
    }
    _centerId = centerId;
    return _issueRequest();
  }

  /// Applies an immutable edit of the same tree and starts a new request.
  ///
  /// The data revision increases, so a result from before the edit can never
  /// be accepted even when it targeted the same center and sequence number.
  /// The center is preserved while that person still exists; otherwise the
  /// owner or first person becomes the center.
  PerspectiveRequest? applyEdit(FamilyTree editedTree) {
    if (editedTree.id != _tree.id) {
      throw ArgumentError.value(
        editedTree.id.value,
        'editedTree',
        'an edit must keep tree identity "${_tree.id.value}"; '
            'use replaceTree for another tree',
      );
    }
    _tree = editedTree;
    _dataRevision++;
    _centerId = _resolveCenter(editedTree, preferred: _centerId);
    return _issueRequest();
  }

  /// Restores data into the same tree identity with a newer restore generation.
  ///
  /// Restoring always advances [restoreGeneration] (or uses [restoreGeneration]
  /// when supplied, which must be greater than the previous value), so results
  /// computed before the restore are rejected even if tree, revision, center
  /// and sequence would otherwise be reused. Person and occurrence identifiers
  /// stay those of the restored tree.
  PerspectiveRequest? restoreTree(
    FamilyTree restoredTree, {
    int? restoreGeneration,
  }) {
    if (restoredTree.id != _tree.id) {
      throw ArgumentError.value(
        restoredTree.id.value,
        'restoredTree',
        'restore keeps tree identity "${_tree.id.value}"; '
            'use replaceTree for another tree',
      );
    }
    final int nextGeneration = restoreGeneration ?? _restoreGeneration + 1;
    if (nextGeneration <= _restoreGeneration) {
      throw ArgumentError.value(
        restoreGeneration,
        'restoreGeneration',
        'restore generation must increase',
      );
    }
    _tree = restoredTree;
    _restoreGeneration = nextGeneration;
    _dataRevision++;
    _centerId = _resolveCenter(restoredTree, preferred: _centerId);
    return _issueRequest();
  }

  /// Switches to another tree and resets revision/generation for that tree.
  ///
  /// The request sequence keeps increasing so no earlier result can match.
  PerspectiveRequest? replaceTree(
    FamilyTree replacement, {
    PersonId? initialCenterId,
  }) {
    if (initialCenterId != null && !replacement.hasPerson(initialCenterId)) {
      throw ArgumentError.value(
        initialCenterId.value,
        'initialCenterId',
        'person is not in tree "${replacement.id.value}"',
      );
    }
    _tree = replacement;
    _restoreGeneration = 0;
    _dataRevision = 0;
    _centerId = _resolveCenter(replacement, preferred: initialCenterId);
    return _issueRequest();
  }

  /// Accepts [candidate] only when its request exactly matches current state.
  ///
  /// Returns the accepted snapshot, or `null` when the result is stale (older
  /// tree, restore generation, data revision, center or request sequence).
  PerspectiveSnapshot? acceptSnapshot(PerspectiveSnapshot candidate) {
    final PerspectiveRequest? current = _currentRequest;
    if (current == null || !candidate.matches(current)) {
      return null;
    }
    final Iterable<PersonId> currentPeople = _tree.people.map(
      (Person person) => person.id,
    );
    if (!candidate.coversAll(currentPeople)) {
      throw ArgumentError.value(
        candidate.toString(),
        'candidate',
        'a matching snapshot must cover every person in the current tree',
      );
    }
    _snapshot = candidate;
    return candidate;
  }

  PerspectiveRequest? _issueRequest() {
    _snapshot = null;
    final PersonId? center = _centerId;
    if (center == null) {
      _currentRequest = null;
      return null;
    }
    _requestSequence++;
    final PerspectiveRequest request = PerspectiveRequest(
      treeId: _tree.id,
      restoreGeneration: _restoreGeneration,
      dataRevision: _dataRevision,
      centerId: center,
      requestSequence: _requestSequence,
    );
    _currentRequest = request;
    return request;
  }

  PersonId? _resolveCenter(FamilyTree tree, {PersonId? preferred}) {
    if (preferred != null && tree.hasPerson(preferred)) {
      return preferred;
    }
    final PersonId? owner = tree.ownerId;
    if (owner != null && tree.hasPerson(owner)) {
      return owner;
    }
    if (tree.people.isEmpty) {
      return null;
    }
    final List<Person> sorted = List<Person>.of(tree.people)
      ..sort(
        (Person first, Person second) =>
            first.id.value.compareTo(second.id.value),
      );
    return sorted.first.id;
  }
}

int _nonNegative(int value, String name) {
  if (value < 0) {
    throw ArgumentError.value(value, name, '$name must not be negative');
  }
  return value;
}
