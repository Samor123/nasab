import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/partial_date_label.dart';

void main() {
  late PartialDateLabelFormatter arabic;
  late PartialDateLabelFormatter english;

  setUpAll(() {
    arabic = PartialDateLabelFormatter(
      lookupAppLocalizations(const Locale('ar')),
    );
    english = PartialDateLabelFormatter(
      lookupAppLocalizations(const Locale('en')),
    );
  });

  test('formats Gregorian precision levels with Arabic digits', () {
    expect(arabic.format(PartialDate.day(2026, 12, 27)), '٢٧ ديسمبر ٢٠٢٦ م');
    expect(arabic.format(PartialDate.month(2026, 3)), 'مارس ٢٠٢٦ م');
    expect(arabic.format(PartialDate.year(1950)), '١٩٥٠ م');
    expect(arabic.format(PartialDate.day(2024, 2, 29)), '٢٩ فبراير ٢٠٢٤ م');
  });

  test('formats Hijri dates with the Hijri calendar era', () {
    expect(
      arabic.format(
        PartialDate.day(1448, 6, 27, calendar: CalendarSystem.hijri),
      ),
      '٢٧ جمادى الآخرة ١٤٤٨ هـ',
    );
    expect(
      arabic.format(
        PartialDate.day(1447, 9, 10, calendar: CalendarSystem.hijri),
      ),
      '١٠ رمضان ١٤٤٧ هـ',
    );
    expect(
      arabic.format(PartialDate.year(1448, calendar: CalendarSystem.hijri)),
      '١٤٤٨ هـ',
    );
  });

  test('preserves approximate raw values verbatim without conversion', () {
    const String raw = 'نحو ١٩٥٠ تقريبًا';
    expect(
      arabic.format(PartialDate.year(1950, isApproximate: true, rawValue: raw)),
      raw,
    );
    expect(
      english.format(
        PartialDate.year(1950, isApproximate: true, rawValue: 'c. 1950'),
      ),
      'c. 1950',
    );
  });

  test('formats English dates and uses Latin digits', () {
    expect(
      english.format(PartialDate.day(2026, 12, 27)),
      '27 December 2026 CE',
    );
    expect(
      english.format(
        PartialDate.day(1448, 3, 1, calendar: CalendarSystem.hijri),
      ),
      '1 Rabi al-Awwal 1448 AH',
    );
    expect(english.format(PartialDate.year(2026)), '2026 CE');
  });

  test('uses distinct month names for both calendars', () {
    final String gregorian = arabic.format(PartialDate.month(2026, 3));
    final String hijri = arabic.format(
      PartialDate.month(1448, 3, calendar: CalendarSystem.hijri),
    );
    expect(gregorian, startsWith('مارس'));
    expect(hijri, startsWith('ربيع الأول'));
    expect(gregorian, isNot(hijri));
  });
}
