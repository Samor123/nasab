import '../../domain/family/partial_date.dart';
import '../../l10n/app_localizations.dart';
import 'localized_digits.dart';

/// Formats stored partial dates for display without losing precision,
/// calendar or approximate input.
///
/// Exact and partial dates are rendered with localized month names and digits.
/// An approximate date returns its preserved `rawValue` verbatim, because the
/// user's original wording must not be normalized or silently converted.
class PartialDateLabelFormatter {
  const PartialDateLabelFormatter(this.localizations);

  final AppLocalizations localizations;

  String format(PartialDate date) {
    if (date.isApproximate) {
      return date.rawValue!;
    }
    final bool useArabicIndicDigits = localizations.localeName.startsWith('ar');
    final String year = formatLocalizedDigits(
      date.year,
      useArabicIndicDigits: useArabicIndicDigits,
    );
    final String era = date.calendar == CalendarSystem.hijri
        ? localizations.calendarHijriEra
        : localizations.calendarGregorianEra;
    final int? month = date.month;
    if (month == null) {
      return localizations.dateYear(year, era);
    }
    final String monthName = _monthName(date.calendar, month);
    final int? day = date.day;
    if (day == null) {
      return localizations.dateMonthYear(monthName, year, era);
    }
    return localizations.dateDayMonthYear(
      formatLocalizedDigits(day, useArabicIndicDigits: useArabicIndicDigits),
      monthName,
      year,
      era,
    );
  }

  String _monthName(CalendarSystem calendar, int month) {
    if (calendar == CalendarSystem.hijri) {
      return switch (month) {
        1 => localizations.monthHijri1,
        2 => localizations.monthHijri2,
        3 => localizations.monthHijri3,
        4 => localizations.monthHijri4,
        5 => localizations.monthHijri5,
        6 => localizations.monthHijri6,
        7 => localizations.monthHijri7,
        8 => localizations.monthHijri8,
        9 => localizations.monthHijri9,
        10 => localizations.monthHijri10,
        11 => localizations.monthHijri11,
        12 => localizations.monthHijri12,
        _ => throw RangeError.range(month, 1, 12, 'month'),
      };
    }
    return switch (month) {
      1 => localizations.monthGregorian1,
      2 => localizations.monthGregorian2,
      3 => localizations.monthGregorian3,
      4 => localizations.monthGregorian4,
      5 => localizations.monthGregorian5,
      6 => localizations.monthGregorian6,
      7 => localizations.monthGregorian7,
      8 => localizations.monthGregorian8,
      9 => localizations.monthGregorian9,
      10 => localizations.monthGregorian10,
      11 => localizations.monthGregorian11,
      12 => localizations.monthGregorian12,
      _ => throw RangeError.range(month, 1, 12, 'month'),
    };
  }
}
