import '../family/partial_date.dart';
import '../family/union_period.dart';

enum DateIssueCode { endBeforeStart, currentStateWithEndDate }

/// One problem found in a date range or a union period.
class DateIssue {
  const DateIssue(this.code, this.message);

  final DateIssueCode code;
  final String message;

  @override
  String toString() => 'DateIssue(${code.name}): $message';
}

/// Validates date ranges and union periods without converting calendars.
///
/// A reversed range is reported only when the end is definitely earlier than
/// the start for the recorded precision. Partial dates that can overlap, and
/// dates on different calendars, are never flagged as contradictions.
class DateValidator {
  const DateValidator();

  List<DateIssue> validateRange(PartialDate? start, PartialDate? end) {
    if (start == null || end == null) {
      return const <DateIssue>[];
    }
    if (start.isDefinitelyAfter(end)) {
      return const <DateIssue>[
        DateIssue(
          DateIssueCode.endBeforeStart,
          'The period end is definitely earlier than its start',
        ),
      ];
    }
    return const <DateIssue>[];
  }

  List<DateIssue> validateUnionPeriod(UnionPeriod union) {
    final List<DateIssue> issues = <DateIssue>[
      ...validateRange(union.start, union.end),
    ];
    if (union.state == UnionState.current && union.end != null) {
      issues.add(
        const DateIssue(
          DateIssueCode.currentStateWithEndDate,
          'A current union cannot have an end date',
        ),
      );
    }
    return List<DateIssue>.unmodifiable(issues);
  }
}
