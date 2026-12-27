import 'dart:async';

import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';
import '../../domain/kinship/kinship_engine.dart';
import '../../domain/kinship/search_limits.dart';

/// Identity of one perspective computation request.
///
/// Matching is exact on all five parts: tree, restore generation, data
/// revision, center person and request sequence. A result computed for any
/// older value of one of these parts is stale and must be ignored.
class PerspectiveRequest {
  PerspectiveRequest({
    required this.treeId,
    required this.restoreGeneration,
    required this.dataRevision,
    required this.centerId,
    required this.requestSequence,
  }) {
    if (restoreGeneration < 0) {
      throw ArgumentError.value(
        restoreGeneration,
        'restoreGeneration',
        'restore generation must not be negative',
      );
    }
    if (dataRevision < 0) {
      throw ArgumentError.value(
        dataRevision,
        'dataRevision',
        'data revision must not be negative',
      );
    }
    if (requestSequence < 1) {
      throw ArgumentError.value(
        requestSequence,
        'requestSequence',
        'request sequence must be at least one',
      );
    }
  }

  final FamilyTreeId treeId;
  final int restoreGeneration;
  final int dataRevision;
  final PersonId centerId;
  final int requestSequence;

  /// Whether this request is the exact same perspective computation as
  /// [other], checking every part explicitly.
  bool matches(PerspectiveRequest other) =>
      treeId == other.treeId &&
      restoreGeneration == other.restoreGeneration &&
      dataRevision == other.dataRevision &&
      centerId == other.centerId &&
      requestSequence == other.requestSequence;

  @override
  bool operator ==(Object other) =>
      other is PerspectiveRequest && matches(other);

  @override
  int get hashCode => Object.hash(
    treeId,
    restoreGeneration,
    dataRevision,
    centerId,
    requestSequence,
  );

  @override
  String toString() =>
      'PerspectiveRequest(${treeId.value}, restore $restoreGeneration, '
      'revision $dataRevision, center ${centerId.value}, '
      'sequence $requestSequence)';
}

/// Kinship resolutions for every person of one tree seen from one center.
///
/// The snapshot is bound to the exact [PerspectiveRequest] that produced it.
/// It keeps one resolution per person identity, including the center itself,
/// in deterministic target-id order. Display formatting stays outside the
/// application layer so switching language never recomputes kinship.
class PerspectiveSnapshot {
  PerspectiveSnapshot({
    required this.request,
    required Iterable<KinshipResolution> resolutions,
  }) {
    final List<KinshipResolution> sorted =
        List<KinshipResolution>.of(resolutions)..sort(
          (KinshipResolution first, KinshipResolution second) =>
              first.targetId.value.compareTo(second.targetId.value),
        );
    if (sorted.isEmpty) {
      throw ArgumentError.value(
        resolutions,
        'resolutions',
        'a perspective snapshot needs at least one resolution',
      );
    }
    final Map<PersonId, KinshipResolution> byTarget =
        <PersonId, KinshipResolution>{};
    for (final KinshipResolution resolution in sorted) {
      if (resolution.centerId != request.centerId) {
        throw ArgumentError.value(
          resolution.centerId.value,
          'resolutions',
          'resolution center does not match request center',
        );
      }
      if (byTarget.containsKey(resolution.targetId)) {
        throw ArgumentError.value(
          resolution.targetId.value,
          'resolutions',
          'duplicate resolution target',
        );
      }
      byTarget[resolution.targetId] = resolution;
    }
    if (!byTarget.containsKey(request.centerId)) {
      throw ArgumentError.value(
        request.centerId.value,
        'resolutions',
        'the snapshot must include the center person',
      );
    }
    this.resolutions = List<KinshipResolution>.unmodifiable(sorted);
    _byTarget = Map<PersonId, KinshipResolution>.unmodifiable(byTarget);
  }

  final PerspectiveRequest request;
  late final List<KinshipResolution> resolutions;
  late final Map<PersonId, KinshipResolution> _byTarget;

  FamilyTreeId get treeId => request.treeId;
  int get restoreGeneration => request.restoreGeneration;
  int get dataRevision => request.dataRevision;
  PersonId get centerId => request.centerId;
  int get requestSequence => request.requestSequence;

  /// Whether this snapshot was produced for exactly [other].
  bool matches(PerspectiveRequest other) => request.matches(other);

  bool get isComplete => resolutions.every(
    (KinshipResolution resolution) => resolution.isComplete,
  );

  List<PersonId> get targetIds => List<PersonId>.unmodifiable(_byTarget.keys);

  bool coversAll(Iterable<PersonId> personIds) {
    int count = 0;
    for (final PersonId personId in personIds) {
      if (!_byTarget.containsKey(personId)) {
        return false;
      }
      count++;
    }
    return count == _byTarget.length;
  }

  KinshipResolution? resolutionFor(PersonId targetId) => _byTarget[targetId];

  @override
  String toString() =>
      'PerspectiveSnapshot($request, ${resolutions.length} resolutions)';
}

/// Computes a [PerspectiveSnapshot] for one [PerspectiveRequest] on one tree.
///
/// This is the default synchronous resolver. It validates the tree identity
/// and center before resolving every person in deterministic order.
class PerspectiveComputer {
  const PerspectiveComputer({this.searchLimits = const KinshipSearchLimits()});

  final KinshipSearchLimits searchLimits;

  PerspectiveSnapshot compute(FamilyTree tree, PerspectiveRequest request) {
    if (request.treeId != tree.id) {
      throw ArgumentError.value(
        request.treeId.value,
        'request',
        'tree identity does not match tree "${tree.id.value}"',
      );
    }
    if (!tree.hasPerson(request.centerId)) {
      throw ArgumentError.value(
        request.centerId.value,
        'request',
        'center person is not in tree "${tree.id.value}"',
      );
    }
    final List<Person> sortedPeople = List<Person>.of(tree.people)
      ..sort(
        (Person first, Person second) =>
            first.id.value.compareTo(second.id.value),
      );
    final KinshipEngine engine = KinshipEngine(
      tree,
      searchLimits: searchLimits,
    );
    return PerspectiveSnapshot(
      request: request,
      resolutions: <KinshipResolution>[
        for (final Person person in sortedPeople)
          engine.resolve(centerId: request.centerId, targetId: person.id),
      ],
    );
  }
}

/// Produces a snapshot for a request, synchronously or asynchronously.
///
/// Asynchronous resolvers must tag their result with the request they were
/// given; [PerspectiveCoordinator] accepts a snapshot only while its request
/// still matches the current perspective state.
typedef PerspectiveResolver = FutureOr<PerspectiveSnapshot> Function(
  FamilyTree tree,
  PerspectiveRequest request,
);
