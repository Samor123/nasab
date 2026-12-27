/// Calendar system attached to a stored date. Dates are never converted
/// silently between calendars.
enum CalendarSystem { gregorian, hijri }

/// Smallest recorded component of a [PartialDate].
enum DatePrecision { year, month, day }

/// A calendar date that may be known only to the year or month.
///
/// Constructors reject impossible components. A Gregorian day is checked
/// against the real month length; a Hijri day accepts 1..30 because month
/// lengths depend on the calendar implementation and observation.
///
/// When [isApproximate] is true, [rawValue] is required so the originally
/// entered approximate value is preserved verbatim alongside the normalized
/// components.
class PartialDate {
  factory PartialDate.year(
    int year, {
    CalendarSystem calendar = CalendarSystem.gregorian,
    bool isApproximate = false,
    String? rawValue,
  }) {
    _checkYear(year);
    _checkRawValue(isApproximate, rawValue);
    return PartialDate._(
      year: year,
      month: null,
      day: null,
      calendar: calendar,
      isApproximate: isApproximate,
      rawValue: rawValue,
    );
  }

  factory PartialDate.month(
    int year,
    int month, {
    CalendarSystem calendar = CalendarSystem.gregorian,
    bool isApproximate = false,
    String? rawValue,
  }) {
    _checkYear(year);
    _checkMonth(month);
    _checkRawValue(isApproximate, rawValue);
    return PartialDate._(
      year: year,
      month: month,
      day: null,
      calendar: calendar,
      isApproximate: isApproximate,
      rawValue: rawValue,
    );
  }

  factory PartialDate.day(
    int year,
    int month,
    int day, {
    CalendarSystem calendar = CalendarSystem.gregorian,
    bool isApproximate = false,
    String? rawValue,
  }) {
    _checkYear(year);
    _checkMonth(month);
    _checkDay(calendar, year, month, day);
    _checkRawValue(isApproximate, rawValue);
    return PartialDate._(
      year: year,
      month: month,
      day: day,
      calendar: calendar,
      isApproximate: isApproximate,
      rawValue: rawValue,
    );
  }

  const PartialDate._({
    required this.year,
    required this.month,
    required this.day,
    required this.calendar,
    required this.isApproximate,
    required this.rawValue,
  });

  final int year;
  final int? month;
  final int? day;
  final CalendarSystem calendar;
  final bool isApproximate;

  /// Original entered value, kept exactly. Always present for approximate
  /// dates and optional for exact or partial dates.
  final String? rawValue;

  DatePrecision get precision {
    if (day != null) {
      return DatePrecision.day;
    }
    if (month != null) {
      return DatePrecision.month;
    }
    return DatePrecision.year;
  }

  /// Whether this date is definitely earlier than [other].
  ///
  /// Precision is respected: `2000` is not definitely before March 2000.
  /// Dates on different calendars are not comparable and return `false`.
  bool isDefinitelyBefore(PartialDate other) {
    if (calendar != other.calendar) {
      return false;
    }
    return _compareParts(
          year,
          month ?? 12,
          day ?? _lastDayOfMonth,
          other.year,
          other.month ?? 1,
          other.day ?? 1,
        ) <
        0;
  }

  /// Whether this date is definitely later than [other].
  ///
  /// Precision is respected: March 2000 is not definitely after `2000`.
  /// Dates on different calendars are not comparable and return `false`.
  bool isDefinitelyAfter(PartialDate other) {
    if (calendar != other.calendar) {
      return false;
    }
    return _compareParts(
          year,
          month ?? 1,
          day ?? 1,
          other.year,
          other.month ?? 12,
          other.day ?? other._lastDayOfMonth,
        ) >
        0;
  }

  int get _lastDayOfMonth {
    final int resolvedMonth = month ?? 12;
    return calendar == CalendarSystem.hijri
        ? 30
        : _gregorianDaysInMonth(year, resolvedMonth);
  }

  @override
  bool operator ==(Object other) =>
      other is PartialDate &&
      other.year == year &&
      other.month == month &&
      other.day == day &&
      other.calendar == calendar &&
      other.isApproximate == isApproximate &&
      other.rawValue == rawValue;

  @override
  int get hashCode =>
      Object.hash(year, month, day, calendar, isApproximate, rawValue);

  @override
  String toString() {
    final StringBuffer buffer = StringBuffer();
    buffer.write(year);
    if (month != null) {
      buffer
        ..write('-')
        ..write(month!.toString().padLeft(2, '0'));
    }
    if (day != null) {
      buffer
        ..write('-')
        ..write(day!.toString().padLeft(2, '0'));
    }
    if (isApproximate) {
      buffer.write('~');
    }
    return 'PartialDate(${buffer.toString()}, ${calendar.name})';
  }
}

void _checkYear(int year) {
  if (year < 1) {
    throw ArgumentError.value(year, 'year', 'year must be positive');
  }
}

void _checkMonth(int month) {
  if (month < 1 || month > 12) {
    throw RangeError.range(month, 1, 12, 'month');
  }
}

void _checkDay(CalendarSystem calendar, int year, int month, int day) {
  final int maxDay = calendar == CalendarSystem.hijri
      ? 30
      : _gregorianDaysInMonth(year, month);
  if (day < 1 || day > maxDay) {
    throw RangeError.range(day, 1, maxDay, 'day');
  }
}

void _checkRawValue(bool isApproximate, String? rawValue) {
  if (rawValue != null && rawValue.trim().isEmpty) {
    throw ArgumentError.value(
      rawValue,
      'rawValue',
      'original value must not be blank when provided',
    );
  }
  if (isApproximate && rawValue == null) {
    throw ArgumentError(
      'Approximate dates must preserve the original entered value in rawValue',
    );
  }
}

int _gregorianDaysInMonth(int year, int month) {
  const List<int> days = <int>[31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (month == 2 && _isGregorianLeapYear(year)) {
    return 29;
  }
  return days[month - 1];
}

bool _isGregorianLeapYear(int year) =>
    year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

int _compareParts(
  int yearA,
  int monthA,
  int dayA,
  int yearB,
  int monthB,
  int dayB,
) {
  if (yearA != yearB) {
    return yearA.compareTo(yearB);
  }
  if (monthA != monthB) {
    return monthA.compareTo(monthB);
  }
  return dayA.compareTo(dayB);
}
