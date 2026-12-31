import 'claim.dart';
import 'partial_date.dart';
import 'person.dart';

/// Stable identifier of one union record.
class UnionId {
  UnionId(String value) : value = _validateIdentifier(value);

  final String value;

  @override
  bool operator ==(Object other) => other is UnionId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'UnionId($value)';
}

/// State of a union record, following the six union lifecycle states of §3.4
/// (contracted, current, revocably divorced, irrevocably divorced, waiting
/// period, widowed) plus [unknown] when the state itself is not established.
enum UnionState {
  contracted,
  current,
  revocablyDivorced,
  irrevocablyDivorced,
  waitingPeriod,
  widowed,
  unknown,
}

/// Explicit consummation fact of a union, independent from its lifecycle
/// state. [unknown] keeps legacy rows compatible; [contracted] is always
/// treated as not consummated for mahram purposes.
enum ConsummationStatus { unknown, consummated, notConsummated }

/// One marriage or union record for a specific period.
///
/// A record is independent from parenthood and never inferred from shared
/// children. The same two people may marry again through a separate record
/// with its own [UnionId]. Start and end are optional partial dates; an
/// unknown boundary stays `null` instead of being guessed.
class UnionPeriod {
  const UnionPeriod({
    required this.id,
    required this.personAId,
    required this.personBId,
    required this.state,
    this.start,
    this.end,
    this.consummation = ConsummationStatus.unknown,
    this.acknowledgedClaimIds = const <ClaimId>[],
  });

  final UnionId id;
  final PersonId personAId;
  final PersonId personBId;
  final UnionState state;
  final PartialDate? start;
  final PartialDate? end;

  /// Explicit consummation fact (see [ConsummationStatus]).
  final ConsummationStatus consummation;

  /// Declared claims whose contradiction warning the user explicitly
  /// acknowledged when this union was recorded.
  final List<ClaimId> acknowledgedClaimIds;

  bool get isCurrent => state == UnionState.current;

  /// Whether this union keeps affinity (in-law) titles visible under T04.
  ///
  /// Titles remain through contract, current marriage, revocable divorce,
  /// waiting period and widowhood, and disappear after irrevocable divorce.
  /// An unknown state never proves a title.
  bool get preservesAffinityTitle => switch (state) {
    UnionState.contracted ||
    UnionState.current ||
    UnionState.revocablyDivorced ||
    UnionState.waitingPeriod ||
    UnionState.widowed => true,
    UnionState.irrevocablyDivorced || UnionState.unknown => false,
  };

  /// Whether this union is definitely ongoing for temporal-overlap proofs.
  /// Only a current union is known to overlap another current union.
  bool get isOpenEndedForOverlap => state == UnionState.current;

  /// Effective consummation for mahram rules.
  ///
  /// [UnionState.contracted] is never consummated. A legacy union with
  /// [ConsummationStatus.unknown] keeps the old assumption that a non-contract
  /// marriage was consummated until the user records otherwise.
  bool get isConsummatedForMahram {
    if (state == UnionState.contracted ||
        consummation == ConsummationStatus.notConsummated) {
      return false;
    }
    return true;
  }

  bool involves(PersonId personId) =>
      personAId == personId || personBId == personId;

  /// Returns the other party or `null` when [personId] is not a party.
  PersonId? partnerOf(PersonId personId) {
    if (personAId == personId) {
      return personBId;
    }
    if (personBId == personId) {
      return personAId;
    }
    return null;
  }

  UnionPeriod copyWith({
    UnionState? state,
    ConsummationStatus? consummation,
    List<ClaimId>? acknowledgedClaimIds,
    PartialDate? start,
    bool clearStart = false,
    PartialDate? end,
    bool clearEnd = false,
  }) {
    return UnionPeriod(
      id: id,
      personAId: personAId,
      personBId: personBId,
      state: state ?? this.state,
      start: clearStart ? null : start ?? this.start,
      end: clearEnd ? null : end ?? this.end,
      consummation: consummation ?? this.consummation,
      acknowledgedClaimIds: acknowledgedClaimIds ?? this.acknowledgedClaimIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UnionPeriod &&
      other.id == id &&
      other.personAId == personAId &&
      other.personBId == personBId &&
      other.state == state &&
      other.start == start &&
      other.end == end &&
      other.consummation == consummation &&
      _sameClaims(other.acknowledgedClaimIds, acknowledgedClaimIds);

  @override
  int get hashCode => Object.hash(
    id,
    personAId,
    personBId,
    state,
    start,
    end,
    consummation,
    Object.hashAll(acknowledgedClaimIds),
  );

  @override
  String toString() =>
      'UnionPeriod(${id.value}, ${personAId.value} - ${personBId.value}, '
      '${state.name}, ${consummation.name})';
}

bool _sameClaims(List<ClaimId> first, List<ClaimId> second) {
  if (identical(first, second)) {
    return true;
  }
  if (first.length != second.length) {
    return false;
  }
  for (int i = 0; i < first.length; i++) {
    if (first[i] != second[i]) {
      return false;
    }
  }
  return true;
}

String _validateIdentifier(String value) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, 'value', 'identifier must not be blank');
  }
  if (value != value.trim()) {
    throw ArgumentError.value(
      value,
      'value',
      'identifier must not have leading or trailing whitespace',
    );
  }
  return value;
}
