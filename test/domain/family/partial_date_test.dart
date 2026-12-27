import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/partial_date.dart';

void main() {
  group('PartialDate construction', () {
    test('tracks precision for year, month and day dates', () {
      final PartialDate year = PartialDate.year(1990);
      final PartialDate month = PartialDate.month(1990, 7);
      final PartialDate day = PartialDate.day(1990, 7, 14);
      expect(year.precision, DatePrecision.year);
      expect(month.precision, DatePrecision.month);
      expect(day.precision, DatePrecision.day);
      expect(year.month, isNull);
      expect(year.day, isNull);
      expect(month.day, isNull);
      expect(day.calendar, CalendarSystem.gregorian);
      expect(day.isApproximate, isFalse);
      expect(day.rawValue, isNull);
    });

    test('validates Gregorian calendar components', () {
      expect(PartialDate.day(2024, 2, 29).day, 29);
      expect(PartialDate.day(2000, 2, 29).day, 29);
      expect(() => PartialDate.day(2023, 2, 29), throwsRangeError);
      expect(() => PartialDate.day(1900, 2, 29), throwsRangeError);
      expect(() => PartialDate.day(2024, 4, 31), throwsRangeError);
      expect(() => PartialDate.day(2024, 0, 1), throwsRangeError);
      expect(() => PartialDate.day(2024, 13, 1), throwsRangeError);
      expect(() => PartialDate.day(2024, 1, 0), throwsRangeError);
      expect(() => PartialDate.day(2024, 1, 32), throwsRangeError);
      expect(() => PartialDate.year(0), throwsArgumentError);
      expect(() => PartialDate.month(2024, 13), throwsRangeError);
    });

    test('validates Hijri months and accepts days up to 30', () {
      final PartialDate date = PartialDate.day(
        1445,
        9,
        30,
        calendar: CalendarSystem.hijri,
      );
      expect(date.calendar, CalendarSystem.hijri);
      expect(date.day, 30);
      expect(
        () => PartialDate.day(1445, 9, 31, calendar: CalendarSystem.hijri),
        throwsRangeError,
      );
      expect(
        () => PartialDate.month(1445, 13, calendar: CalendarSystem.hijri),
        throwsRangeError,
      );
    });

    test('approximate dates require the original entered value verbatim', () {
      expect(
        () => PartialDate.year(1960, isApproximate: true),
        throwsArgumentError,
      );
      expect(
        () => PartialDate.year(1960, isApproximate: true, rawValue: '   '),
        throwsArgumentError,
      );
      final PartialDate approximate = PartialDate.year(
        1960,
        isApproximate: true,
        rawValue: 'نحو ١٩٦٠',
      );
      expect(approximate.isApproximate, isTrue);
      expect(approximate.rawValue, 'نحو ١٩٦٠');
      final PartialDate exactWithRaw = PartialDate.month(
        1960,
        3,
        rawValue: 'ربيع 1960',
      );
      expect(exactWithRaw.isApproximate, isFalse);
      expect(exactWithRaw.rawValue, 'ربيع 1960');
    });

    test('is a value object', () {
      final PartialDate first = PartialDate.day(1990, 7, 14);
      final PartialDate same = PartialDate.day(1990, 7, 14);
      final PartialDate monthOnly = PartialDate.month(1990, 7);
      final PartialDate otherCalendar = PartialDate.day(
        1990,
        7,
        14,
        calendar: CalendarSystem.hijri,
      );
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(monthOnly));
      expect(first, isNot(otherCalendar));
      expect(
        PartialDate.year(1960, isApproximate: true, rawValue: 'نحو 1960'),
        isNot(PartialDate.year(1960)),
      );
    });
  });

  group('PartialDate precision-aware ordering', () {
    test(
      'orders definite dates across years and within the same precision',
      () {
        expect(
          PartialDate.year(2000).isDefinitelyBefore(PartialDate.year(2001)),
          isTrue,
        );
        expect(
          PartialDate.year(2001).isDefinitelyBefore(PartialDate.year(2000)),
          isFalse,
        );
        expect(
          PartialDate.month(
            2000,
            3,
          ).isDefinitelyBefore(PartialDate.month(2000, 4)),
          isTrue,
        );
        expect(
          PartialDate.month(
            2000,
            4,
          ).isDefinitelyAfter(PartialDate.month(2000, 3)),
          isTrue,
        );
        expect(
          PartialDate.day(
            2000,
            3,
            15,
          ).isDefinitelyAfter(PartialDate.day(2000, 3, 14)),
          isTrue,
        );
        expect(
          PartialDate.day(
            2000,
            3,
            15,
          ).isDefinitelyBefore(PartialDate.day(2000, 3, 15)),
          isFalse,
        );
        expect(
          PartialDate.day(
            2000,
            3,
            15,
          ).isDefinitelyAfter(PartialDate.day(2000, 3, 15)),
          isFalse,
        );
      },
    );

    test('treats overlapping partial dates as not definitely ordered', () {
      final PartialDate year = PartialDate.year(2000);
      final PartialDate march = PartialDate.month(2000, 3);
      final PartialDate march15 = PartialDate.day(2000, 3, 15);
      expect(year.isDefinitelyBefore(march), isFalse);
      expect(year.isDefinitelyAfter(march), isFalse);
      expect(march.isDefinitelyBefore(year), isFalse);
      expect(march.isDefinitelyAfter(year), isFalse);
      expect(march.isDefinitelyBefore(march15), isFalse);
      expect(march.isDefinitelyAfter(march15), isFalse);
      expect(march15.isDefinitelyAfter(march), isFalse);
      expect(march15.isDefinitelyBefore(march), isFalse);
    });

    test('uses precision bounds for edge days', () {
      expect(
        PartialDate.year(1999).isDefinitelyBefore(PartialDate.day(2000, 1, 1)),
        isTrue,
      );
      expect(
        PartialDate.year(2000).isDefinitelyBefore(PartialDate.day(2000, 1, 1)),
        isFalse,
      );
      expect(
        PartialDate.month(
          2000,
          2,
        ).isDefinitelyBefore(PartialDate.day(2000, 3, 1)),
        isTrue,
      );
      expect(
        PartialDate.month(
          2000,
          3,
        ).isDefinitelyBefore(PartialDate.day(2000, 3, 31)),
        isFalse,
      );
      expect(
        PartialDate.day(
          2000,
          3,
          31,
        ).isDefinitelyAfter(PartialDate.month(2000, 3)),
        isFalse,
      );
      expect(
        PartialDate.day(
          2000,
          4,
          1,
        ).isDefinitelyAfter(PartialDate.month(2000, 3)),
        isTrue,
      );
    });

    test('never orders dates from different calendars', () {
      final PartialDate gregorian = PartialDate.year(2000);
      final PartialDate hijri = PartialDate.year(
        1420,
        calendar: CalendarSystem.hijri,
      );
      expect(gregorian.isDefinitelyBefore(hijri), isFalse);
      expect(gregorian.isDefinitelyAfter(hijri), isFalse);
      expect(hijri.isDefinitelyBefore(gregorian), isFalse);
      expect(hijri.isDefinitelyAfter(gregorian), isFalse);
    });
  });
}
