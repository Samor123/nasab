import 'person.dart';

/// Stable identifier of one duplicate-person suspicion inside a tree.
class SuspicionId {
  SuspicionId(String value) : value = _validateIdentifier(value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is SuspicionId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'SuspicionId($value)';
}

/// Origin of a duplicate-person suspicion.
enum SuspicionSource { userReported, imported }

/// Review record that two person records may describe the same person.
///
/// Raising a suspicion never merges records or changes lineage by itself. It
/// keeps the review context until the records are correctly merged (which
/// removes the suspicion) or the suspicion is otherwise resolved.
class DuplicateSuspicion {
  const DuplicateSuspicion({
    required this.id,
    required this.firstPersonId,
    required this.secondPersonId,
    this.source = SuspicionSource.userReported,
  });

  final SuspicionId id;
  final PersonId firstPersonId;
  final PersonId secondPersonId;
  final SuspicionSource source;

  bool get isSelfSuspicion => firstPersonId == secondPersonId;

  bool involves(PersonId personId) =>
      firstPersonId == personId || secondPersonId == personId;

  PersonId? otherPersonOf(PersonId personId) {
    if (firstPersonId == personId) {
      return secondPersonId;
    }
    if (secondPersonId == personId) {
      return firstPersonId;
    }
    return null;
  }

  DuplicateSuspicion copyWith({
    PersonId? firstPersonId,
    PersonId? secondPersonId,
    SuspicionSource? source,
  }) {
    return DuplicateSuspicion(
      id: id,
      firstPersonId: firstPersonId ?? this.firstPersonId,
      secondPersonId: secondPersonId ?? this.secondPersonId,
      source: source ?? this.source,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DuplicateSuspicion &&
      other.id == id &&
      other.firstPersonId == firstPersonId &&
      other.secondPersonId == secondPersonId &&
      other.source == source;

  @override
  int get hashCode => Object.hash(id, firstPersonId, secondPersonId, source);

  @override
  String toString() =>
      'DuplicateSuspicion(${id.value}: ${firstPersonId.value} =? '
      '${secondPersonId.value})';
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
