const List<String> _arabicIndicDigits = <String>[
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Formats a non-negative integer with Western or Arabic-Indic digits.
///
/// The caller chooses the digit system from the active localization so the
/// formatter itself stays free of locale lookup and works in pure Dart tests.
String formatLocalizedDigits(int value, {required bool useArabicIndicDigits}) {
  if (value < 0) {
    throw ArgumentError.value(value, 'value', 'must not be negative');
  }
  final String digits = value.toString();
  if (!useArabicIndicDigits) {
    return digits;
  }
  final StringBuffer buffer = StringBuffer();
  for (final int codeUnit in digits.codeUnits) {
    buffer.write(_arabicIndicDigits[codeUnit - 0x30]);
  }
  return buffer.toString();
}
