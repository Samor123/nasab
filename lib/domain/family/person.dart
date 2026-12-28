import 'partial_date.dart';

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
/// Every profile field other than the display name is optional; sex stays
/// `null` unless the user records it explicitly and is never inferred from a
/// name. Dates keep their calendar, precision, approximation flag and original
/// approximate wording through [PartialDate]. [photoRef] is an optional local
/// media reference; the app currently renders only synthetic demo avatars.
class Person {
  Person({
    required this.id,
    required String displayName,
    this.sex,
    this.lifeStatus = PersonLifeStatus.unknown,
    this.birthDate,
    this.deathDate,
    String? birthPlace,
    String? deathPlace,
    String? occupation,
    String? education,
    String? residence,
    String? bio,
    String? notes,
    String? photoRef,
  }) : displayName = _validateDisplayName(displayName),
       birthPlace = _validateOptionalText(birthPlace, 'birthPlace'),
       deathPlace = _validateOptionalText(deathPlace, 'deathPlace'),
       occupation = _validateOptionalText(occupation, 'occupation'),
       education = _validateOptionalText(education, 'education'),
       residence = _validateOptionalText(residence, 'residence'),
       bio = _validateOptionalText(bio, 'bio'),
       notes = _validateOptionalText(notes, 'notes'),
       photoRef = _validateOptionalIdentifier(photoRef, 'photoRef');

  final PersonId id;
  final String displayName;

  /// Explicitly recorded sex, or `null` when unknown.
  final PersonSex? sex;
  final PersonLifeStatus lifeStatus;

  /// Optional birth date preserving calendar and precision.
  final PartialDate? birthDate;

  /// Optional death date preserving calendar and precision.
  final PartialDate? deathDate;

  final String? birthPlace;
  final String? deathPlace;
  final String? occupation;
  final String? education;
  final String? residence;
  final String? bio;
  final String? notes;

  /// Optional reference to a local photo asset; never a real family photo in
  /// the demo model.
  final String? photoRef;

  Person copyWith({
    String? displayName,
    PersonSex? sex,
    bool clearSex = false,
    PersonLifeStatus? lifeStatus,
    PartialDate? birthDate,
    bool clearBirthDate = false,
    PartialDate? deathDate,
    bool clearDeathDate = false,
    String? birthPlace,
    bool clearBirthPlace = false,
    String? deathPlace,
    bool clearDeathPlace = false,
    String? occupation,
    bool clearOccupation = false,
    String? education,
    bool clearEducation = false,
    String? residence,
    bool clearResidence = false,
    String? bio,
    bool clearBio = false,
    String? notes,
    bool clearNotes = false,
    String? photoRef,
    bool clearPhotoRef = false,
  }) {
    return Person(
      id: id,
      displayName: displayName ?? this.displayName,
      sex: clearSex ? null : sex ?? this.sex,
      lifeStatus: lifeStatus ?? this.lifeStatus,
      birthDate: clearBirthDate ? null : birthDate ?? this.birthDate,
      deathDate: clearDeathDate ? null : deathDate ?? this.deathDate,
      birthPlace: clearBirthPlace ? null : birthPlace ?? this.birthPlace,
      deathPlace: clearDeathPlace ? null : deathPlace ?? this.deathPlace,
      occupation: clearOccupation ? null : occupation ?? this.occupation,
      education: clearEducation ? null : education ?? this.education,
      residence: clearResidence ? null : residence ?? this.residence,
      bio: clearBio ? null : bio ?? this.bio,
      notes: clearNotes ? null : notes ?? this.notes,
      photoRef: clearPhotoRef ? null : photoRef ?? this.photoRef,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Person &&
      other.id == id &&
      other.displayName == displayName &&
      other.sex == sex &&
      other.lifeStatus == lifeStatus &&
      other.birthDate == birthDate &&
      other.deathDate == deathDate &&
      other.birthPlace == birthPlace &&
      other.deathPlace == deathPlace &&
      other.occupation == occupation &&
      other.education == education &&
      other.residence == residence &&
      other.bio == bio &&
      other.notes == notes &&
      other.photoRef == photoRef;

  @override
  int get hashCode => Object.hashAll(<Object?>[
    id,
    displayName,
    sex,
    lifeStatus,
    birthDate,
    deathDate,
    birthPlace,
    deathPlace,
    occupation,
    education,
    residence,
    bio,
    notes,
    photoRef,
  ]);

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

String? _validateOptionalText(String? value, String argumentName) {
  if (value == null) {
    return null;
  }
  if (value.trim().isEmpty) {
    throw ArgumentError.value(
      value,
      argumentName,
      '$argumentName must not be blank when provided',
    );
  }
  return value;
}

String? _validateOptionalIdentifier(String? value, String argumentName) {
  if (value == null) {
    return null;
  }
  if (value.trim().isEmpty) {
    throw ArgumentError.value(
      value,
      argumentName,
      '$argumentName must not be blank when provided',
    );
  }
  if (value != value.trim()) {
    throw ArgumentError.value(
      value,
      argumentName,
      '$argumentName must not have leading or trailing whitespace',
    );
  }
  return value;
}
