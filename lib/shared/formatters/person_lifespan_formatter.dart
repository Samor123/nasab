import '../../domain/family/partial_date.dart';
import '../../domain/family/person.dart';
import '../../l10n/app_localizations.dart';
import 'localized_digits.dart';

/// Formats the compact birth/death year snippet shown on a tree card.
///
/// An approximate date keeps its original `rawValue` verbatim. Exact dates show
/// the localized year and era without changing calendar or precision. When
/// both dates exist they are joined with an en dash; a missing date is simply
/// omitted.
class PersonLifespanFormatter {
  const PersonLifespanFormatter(this.localizations);

  final AppLocalizations localizations;

  String? format(Person person) {
    final String? birth = _snippet(person.birthDate);
    final String? death = _snippet(person.deathDate);
    if (birth == null && death == null) {
      return null;
    }
    if (birth != null && death != null) {
      return '$birth–$death';
    }
    return birth ?? death;
  }

  String? _snippet(PartialDate? date) {
    if (date == null) {
      return null;
    }
    if (date.isApproximate) {
      return date.rawValue!;
    }
    final String year = formatLocalizedDigits(
      date.year,
      useArabicIndicDigits: localizations.localeName.startsWith('ar'),
    );
    final String era = date.calendar == CalendarSystem.hijri
        ? localizations.calendarHijriEra
        : localizations.calendarGregorianEra;
    return localizations.dateYear(year, era);
  }
}
