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
  });

  final UnionId id;
  final PersonId personAId;
  final PersonId personBId;
  final UnionState state;
  final PartialDate? start;
  final PartialDate? end;

  bool get isCurrent => state == UnionState.current;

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

  @override
  bool operator ==(Object other) =>
      other is UnionPeriod &&
      other.id == id &&
      other.personAId == personAId &&
      other.personBId == personBId &&
      other.state == state &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(id, personAId, personBId, state, start, end);

  @override
  String toString() =>
      'UnionPeriod(${id.value}, ${personAId.value} - ${personBId.value}, '
      '${state.name})';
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
