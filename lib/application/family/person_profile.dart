import '../../domain/family/family_tree.dart';
import '../../domain/family/partial_date.dart';
import '../../domain/family/person.dart';
import '../../domain/validation/date_validator.dart';
import '../../domain/validation/graph_validator.dart';

/// Machine-readable problem codes for the person profile flow.
enum PersonProfileProblemCode {
  treeMismatch,
  personMissing,
  nameRequired,
  birthRawRequired,
  birthYearRequired,
  birthYearInvalid,
  birthMonthRequired,
  birthMonthInvalid,
  birthDayRequired,
  birthDayInvalid,
  deathRawRequired,
  deathYearRequired,
  deathYearInvalid,
  deathMonthRequired,
  deathMonthInvalid,
  deathDayRequired,
  deathDayInvalid,
  deathBeforeBirth,
  parentSexMismatch,
  forbiddenUnion,
  rejected,
}

/// One validation or save problem shown by the person profile UI.
class PersonProfileProblem {
  const PersonProfileProblem(this.code);

  final PersonProfileProblemCode code;

  @override
  bool operator ==(Object other) =>
      other is PersonProfileProblem && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'PersonProfileProblem(${code.name})';
}

/// Editable partial-date fields while their original input is still text.
///
/// Numeric fields accept Arabic-Indic, Extended Arabic-Indic or Western digits.
/// [rawValue] is preserved exactly as entered for approximate dates and is
/// never normalized.
class PersonDateDraft {
  const PersonDateDraft({
    this.hasDate = false,
    this.calendar = CalendarSystem.gregorian,
    this.precision = DatePrecision.year,
    this.isApproximate = false,
    this.rawValue = '',
    this.year = '',
    this.month = '',
    this.day = '',
  });

  factory PersonDateDraft.fromDate(PartialDate? date) {
    if (date == null) {
      return const PersonDateDraft();
    }
    return PersonDateDraft(
      hasDate: true,
      calendar: date.calendar,
      precision: date.precision,
      isApproximate: date.isApproximate,
      rawValue: date.rawValue ?? '',
      year: date.year.toString(),
      month: date.month?.toString() ?? '',
      day: date.day?.toString() ?? '',
    );
  }

  final bool hasDate;
  final CalendarSystem calendar;
  final DatePrecision precision;
  final bool isApproximate;
  final String rawValue;
  final String year;
  final String month;
  final String day;

  PersonDateDraft copyWith({
    bool? hasDate,
    CalendarSystem? calendar,
    DatePrecision? precision,
    bool? isApproximate,
    String? rawValue,
    String? year,
    String? month,
    String? day,
  }) {
    return PersonDateDraft(
      hasDate: hasDate ?? this.hasDate,
      calendar: calendar ?? this.calendar,
      precision: precision ?? this.precision,
      isApproximate: isApproximate ?? this.isApproximate,
      rawValue: rawValue ?? this.rawValue,
      year: year ?? this.year,
      month: month ?? this.month,
      day: day ?? this.day,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PersonDateDraft &&
      other.hasDate == hasDate &&
      other.calendar == calendar &&
      other.precision == precision &&
      other.isApproximate == isApproximate &&
      other.rawValue == rawValue &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(
    hasDate,
    calendar,
    precision,
    isApproximate,
    rawValue,
    year,
    month,
    day,
  );
}

/// Complete editable person profile, independent from any widget.
class PersonProfileDraft {
  const PersonProfileDraft({
    this.displayName = '',
    this.sex,
    this.lifeStatus = PersonLifeStatus.unknown,
    this.birthDate = const PersonDateDraft(),
    this.deathDate = const PersonDateDraft(),
    this.birthPlace = '',
    this.deathPlace = '',
    this.occupation = '',
    this.education = '',
    this.residence = '',
    this.bio = '',
    this.notes = '',
    this.photoRef = '',
  });

  factory PersonProfileDraft.fromPerson(Person person) {
    return PersonProfileDraft(
      displayName: person.displayName,
      sex: person.sex,
      lifeStatus: person.lifeStatus,
      birthDate: PersonDateDraft.fromDate(person.birthDate),
      deathDate: PersonDateDraft.fromDate(person.deathDate),
      birthPlace: person.birthPlace ?? '',
      deathPlace: person.deathPlace ?? '',
      occupation: person.occupation ?? '',
      education: person.education ?? '',
      residence: person.residence ?? '',
      bio: person.bio ?? '',
      notes: person.notes ?? '',
      photoRef: person.photoRef ?? '',
    );
  }

  final String displayName;
  final PersonSex? sex;
  final PersonLifeStatus lifeStatus;
  final PersonDateDraft birthDate;
  final PersonDateDraft deathDate;
  final String birthPlace;
  final String deathPlace;
  final String occupation;
  final String education;
  final String residence;
  final String bio;
  final String notes;
  final String photoRef;

  PersonProfileDraft copyWith({
    String? displayName,
    PersonSex? sex,
    bool clearSex = false,
    PersonLifeStatus? lifeStatus,
    PersonDateDraft? birthDate,
    PersonDateDraft? deathDate,
    String? birthPlace,
    String? deathPlace,
    String? occupation,
    String? education,
    String? residence,
    String? bio,
    String? notes,
    String? photoRef,
  }) {
    return PersonProfileDraft(
      displayName: displayName ?? this.displayName,
      sex: clearSex ? null : sex ?? this.sex,
      lifeStatus: lifeStatus ?? this.lifeStatus,
      birthDate: birthDate ?? this.birthDate,
      deathDate: deathDate ?? this.deathDate,
      birthPlace: birthPlace ?? this.birthPlace,
      deathPlace: deathPlace ?? this.deathPlace,
      occupation: occupation ?? this.occupation,
      education: education ?? this.education,
      residence: residence ?? this.residence,
      bio: bio ?? this.bio,
      notes: notes ?? this.notes,
      photoRef: photoRef ?? this.photoRef,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PersonProfileDraft &&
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
  int get hashCode => Object.hash(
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
  );
}

/// Parsed dates and problems for one draft.
class PersonProfileValidation {
  PersonProfileValidation({
    required this.birthDate,
    required this.deathDate,
    required Iterable<PersonProfileProblem> problems,
  }) : problems = List<PersonProfileProblem>.unmodifiable(problems);

  final PartialDate? birthDate;
  final PartialDate? deathDate;
  final List<PersonProfileProblem> problems;

  bool get isValid => problems.isEmpty;
}

/// Result of extracting and validating partial dates from a profile draft.
class PersonProfileDateParser {
  const PersonProfileDateParser();

  PersonProfileValidation validate(PersonProfileDraft draft) {
    final List<PersonProfileProblem> problems = <PersonProfileProblem>[];
    if (draft.displayName.trim().isEmpty) {
      problems.add(
        const PersonProfileProblem(PersonProfileProblemCode.nameRequired),
      );
    }
    final PartialDate? birth = _parse(
      draft.birthDate,
      isBirth: true,
      problems: problems,
    );
    final PartialDate? death = _parse(
      draft.deathDate,
      isBirth: false,
      problems: problems,
    );
    if (birth != null && death != null) {
      final List<DateIssue> issues = const DateValidator().validateRange(
        birth,
        death,
      );
      if (issues.any(
        (DateIssue issue) => issue.code == DateIssueCode.endBeforeStart,
      )) {
        problems.add(
          const PersonProfileProblem(PersonProfileProblemCode.deathBeforeBirth),
        );
      }
    }
    return PersonProfileValidation(
      birthDate: birth,
      deathDate: death,
      problems: problems,
    );
  }

  PartialDate? _parse(
    PersonDateDraft input, {
    required bool isBirth,
    required List<PersonProfileProblem> problems,
  }) {
    if (!input.hasDate) {
      return null;
    }
    final int before = problems.length;
    final bool approximate = input.isApproximate;
    if (approximate && input.rawValue.trim().isEmpty) {
      problems.add(
        PersonProfileProblem(
          isBirth
              ? PersonProfileProblemCode.birthRawRequired
              : PersonProfileProblemCode.deathRawRequired,
        ),
      );
    }
    final int? year = _parseNumber(input.year);
    if (input.year.trim().isEmpty) {
      problems.add(
        PersonProfileProblem(
          isBirth
              ? PersonProfileProblemCode.birthYearRequired
              : PersonProfileProblemCode.deathYearRequired,
        ),
      );
    } else if (year == null || year < 1) {
      problems.add(
        PersonProfileProblem(
          isBirth
              ? PersonProfileProblemCode.birthYearInvalid
              : PersonProfileProblemCode.deathYearInvalid,
        ),
      );
    }
    int? month;
    if (input.precision != DatePrecision.year) {
      month = _parseNumber(input.month);
      if (input.month.trim().isEmpty) {
        problems.add(
          PersonProfileProblem(
            isBirth
                ? PersonProfileProblemCode.birthMonthRequired
                : PersonProfileProblemCode.deathMonthRequired,
          ),
        );
      } else if (month == null || month < 1 || month > 12) {
        problems.add(
          PersonProfileProblem(
            isBirth
                ? PersonProfileProblemCode.birthMonthInvalid
                : PersonProfileProblemCode.deathMonthInvalid,
          ),
        );
      }
    }
    int? day;
    if (input.precision == DatePrecision.day) {
      day = _parseNumber(input.day);
      if (input.day.trim().isEmpty) {
        problems.add(
          PersonProfileProblem(
            isBirth
                ? PersonProfileProblemCode.birthDayRequired
                : PersonProfileProblemCode.deathDayRequired,
          ),
        );
      } else if (day == null ||
          day < 1 ||
          !_isDayValid(input.calendar, year, month, day)) {
        problems.add(
          PersonProfileProblem(
            isBirth
                ? PersonProfileProblemCode.birthDayInvalid
                : PersonProfileProblemCode.deathDayInvalid,
          ),
        );
      }
    }
    if (problems.length != before || year == null) {
      return null;
    }
    final String? raw = approximate ? input.rawValue : null;
    try {
      return switch (input.precision) {
        DatePrecision.year => PartialDate.year(
          year,
          calendar: input.calendar,
          isApproximate: approximate,
          rawValue: raw,
        ),
        DatePrecision.month => PartialDate.month(
          year,
          month!,
          calendar: input.calendar,
          isApproximate: approximate,
          rawValue: raw,
        ),
        DatePrecision.day => PartialDate.day(
          year,
          month!,
          day!,
          calendar: input.calendar,
          isApproximate: approximate,
          rawValue: raw,
        ),
      };
    } on ArgumentError {
      return null;
    }
  }

  bool _isDayValid(CalendarSystem calendar, int? year, int? month, int day) {
    if (year == null || month == null) {
      // Year or month already reported its own problem.
      return true;
    }
    if (calendar == CalendarSystem.hijri) {
      return day >= 1 && day <= 30;
    }
    try {
      PartialDate.day(year, month, day, calendar: calendar);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  int? _parseNumber(String input) {
    final String normalized = _normalizeDigits(input).trim();
    if (normalized.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(normalized)) {
      return null;
    }
    return int.tryParse(normalized);
  }
}

String _normalizeDigits(String input) {
  final StringBuffer out = StringBuffer();
  for (final int rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      out.writeCharCode(0x30 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      out.writeCharCode(0x30 + (rune - 0x06F0));
    } else {
      out.writeCharCode(rune);
    }
  }
  return out.toString();
}

/// Successful save carrying the new immutable tree revision.
final class PersonProfileSaved extends PersonProfileSaveResult {
  const PersonProfileSaved({required this.tree, required this.person});

  final FamilyTree tree;
  final Person person;
}

/// Rejected save leaving the tree untouched.
final class PersonProfileRejected extends PersonProfileSaveResult {
  PersonProfileRejected(Iterable<PersonProfileProblem> problems)
    : problems = List<PersonProfileProblem>.unmodifiable(problems);

  final List<PersonProfileProblem> problems;
}

/// Base class of person profile save results.
sealed class PersonProfileSaveResult {
  const PersonProfileSaveResult();
}

/// Pure-Dart profile session pinned to one tree and one person identity.
///
/// The session never resolves a person by display name. Saving reads the latest
/// tree supplied by the caller, rejects a different tree identity or a missing
/// person without redirecting, validates partial dates and writes one immutable
/// update through [FamilyTree.tryUpdatePerson].
class PersonProfileSession {
  PersonProfileSession({required FamilyTree tree, required PersonId personId})
    : treeId = tree.id,
      personId = personId,
      person = tree.personById(personId),
      _draft = PersonProfileDraft.fromPerson(
        tree.personById(personId) ??
            Person(id: personId, displayName: personId.value),
      );

  final FamilyTreeId treeId;
  final PersonId personId;
  final Person? person;
  PersonProfileDraft _draft;

  PersonProfileDraft get draft => _draft;

  static const PersonProfileDateParser _parser = PersonProfileDateParser();

  PersonProfileValidation get validation => _parser.validate(_draft);

  void updateDraft(PersonProfileDraft next) {
    _draft = next;
  }

  PersonProfileSaveResult save({required FamilyTree latestTree}) {
    if (latestTree.id != treeId) {
      return PersonProfileRejected(const <PersonProfileProblem>[
        PersonProfileProblem(PersonProfileProblemCode.treeMismatch),
      ]);
    }
    if (!latestTree.hasPerson(personId)) {
      return PersonProfileRejected(const <PersonProfileProblem>[
        PersonProfileProblem(PersonProfileProblemCode.personMissing),
      ]);
    }
    final PersonProfileValidation checked = validation;
    if (!checked.isValid) {
      return PersonProfileRejected(checked.problems);
    }
    final Person updated = Person(
      id: personId,
      displayName: _draft.displayName,
      sex: _draft.sex,
      lifeStatus: _draft.lifeStatus,
      birthDate: checked.birthDate,
      deathDate: checked.deathDate,
      birthPlace: _optionalText(_draft.birthPlace),
      deathPlace: _optionalText(_draft.deathPlace),
      occupation: _optionalText(_draft.occupation),
      education: _optionalText(_draft.education),
      residence: _optionalText(_draft.residence),
      bio: _optionalText(_draft.bio),
      notes: _optionalText(_draft.notes),
      photoRef: _optionalText(_draft.photoRef),
    );
    final FamilyTreeChange change = latestTree.tryUpdatePerson(updated);
    switch (change) {
      case FamilyTreeChanged(:final FamilyTree tree):
        return PersonProfileSaved(tree: tree, person: updated);
      case FamilyTreeRejected(:final List<GraphIssue> issues):
        final List<PersonProfileProblem> problems = <PersonProfileProblem>[];
        for (final GraphIssue issue in issues) {
          final PersonProfileProblemCode code = switch (issue.code) {
            GraphIssueCode.deathBeforeBirth =>
              PersonProfileProblemCode.deathBeforeBirth,
            GraphIssueCode.unknownPerson =>
              PersonProfileProblemCode.personMissing,
            GraphIssueCode.parentSexMismatch =>
              PersonProfileProblemCode.parentSexMismatch,
            GraphIssueCode.forbiddenUnion =>
              PersonProfileProblemCode.forbiddenUnion,
            _ => PersonProfileProblemCode.rejected,
          };
          final PersonProfileProblem problem = PersonProfileProblem(code);
          if (!problems.contains(problem)) {
            problems.add(problem);
          }
        }
        if (problems.isEmpty) {
          problems.add(
            const PersonProfileProblem(PersonProfileProblemCode.rejected),
          );
        }
        return PersonProfileRejected(problems);
    }
  }
}

String? _optionalText(String input) => input.trim().isEmpty ? null : input;
