/// Stable identifier of a person inside one family tree.
///
/// Identifiers are local to a [FamilyTree]: the same id in another tree refers
/// to a different person. Lookups and links never resolve an id across trees.
class PersonId {
  PersonId(String value) : value = _validateIdentifier(value);

  final String value;

  @override
  bool operator ==(Object other) => other is PersonId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'PersonId($value)';
}

/// Sex of a person when it is explicitly recorded.
///
/// `null` on [Person.sex] means unknown. Sex is never inferred from a name.
enum PersonSex { male, female }

/// Life status used by privacy and export rules. Unknown stays distinct from
/// alive and deceased.
enum PersonLifeStatus { unknown, alive, deceased }

/// A person as a stable identity inside one family tree.
///
/// [displayName] is kept exactly as entered, including Arabic or Persian
/// spelling and spacing, and is only required to contain non-whitespace text.
class Person {
  Person({
    required this.id,
    required String displayName,
    this.sex,
    this.lifeStatus = PersonLifeStatus.unknown,
  }) : displayName = _validateDisplayName(displayName);

  final PersonId id;
  final String displayName;

  /// Explicitly recorded sex, or `null` when unknown.
  final PersonSex? sex;
  final PersonLifeStatus lifeStatus;

  Person copyWith({
    String? displayName,
    PersonSex? sex,
    bool clearSex = false,
    PersonLifeStatus? lifeStatus,
  }) {
    return Person(
      id: id,
      displayName: displayName ?? this.displayName,
      sex: clearSex ? null : sex ?? this.sex,
      lifeStatus: lifeStatus ?? this.lifeStatus,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Person &&
      other.id == id &&
      other.displayName == displayName &&
      other.sex == sex &&
      other.lifeStatus == lifeStatus;

  @override
  int get hashCode => Object.hash(id, displayName, sex, lifeStatus);

  @override
  String toString() => 'Person(${id.value}, $displayName)';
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

String _validateDisplayName(String value) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(
      value,
      'displayName',
      'display name must not be blank',
    );
  }
  return value;
}
