import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/partial_date.dart';
import '../../family/person.dart';
import '../../family/union_period.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';
import 'sibling_rules.dart';

/// Derives affinity meanings from explicit union records and confirmed
/// biological ties.
///
/// A marriage is never inferred from parenthood and a recorded sex is never
/// guessed from a name. Spouses and single-marriage in-laws require a current
/// union (`state == UnionState.current`):
///
/// - `wife`, `husband` or `spouse_unspecified` for the target of a current
///   union with the center, selected by the target's explicit sex;
/// - `brothers_wife` / `sisters_husband` when the target has a current union
///   with respectively an explicitly male confirmed biological brother or an
///   explicitly female confirmed biological sister of the center, and the
///   target has the matching explicit sex;
/// - `sons_wife` / `daughters_husband` when the target has a current union
///   with respectively an explicitly male or female confirmed biological child
///   of the center, and the target has the matching explicit sex.
///
/// Compound affinity relations require the involved unions to have definitely
/// overlapped in time. Two current unions always overlap now; otherwise the
/// known period boundaries must prove an intersection at the recorded
/// precision. Unknown dates, different calendars and boundaries that merely
/// touch are never treated as simultaneity.
///
/// - `wifes_sisters_husband` joins the center's union with a wife to her
///   confirmed biological sister's overlapping union with the target husband;
/// - `husbands_brothers_wife` joins the center's union with a husband to his
///   confirmed biological brother's overlapping union with the target wife;
/// - `co_wife` joins two overlapping unions in which the explicitly female
///   center and target share the same explicitly male husband.
///
/// Only confirmed biological parenthood from [SiblingRules] and
/// `establishesBiologicalLineage` links create the sibling or child tie, so
/// adoptive, foster, provisional and under-review links never create an
/// in-law. Unions are visited in a deterministic order by [UnionId]. Every
/// distinct proof of the same code merges into one meaning in canonical
/// evidence order, so the result never depends on the input order of people,
/// links or unions.
class AffinityRules {
  const AffinityRules();

  /// Returns one proven meaning per distinct affinity code between [centerId]
  /// and [targetId], sorted by [RelationCode] declaration order.
  List<RelationMeaning> evaluateAll({
    required FamilyTree tree,
    required PersonId centerId,
    required PersonId targetId,
  }) {
    if (centerId == targetId) {
      return const <RelationMeaning>[];
    }
    final List<UnionPeriod> centerUnions = tree.unionsOf(centerId);
    final List<UnionPeriod> targetUnions = tree.unionsOf(targetId);
    final _SiblingLookup siblings = _SiblingLookup(tree);
    final Map<RelationCode, List<RelationEvidence>> evidencesByCode =
        <RelationCode, List<RelationEvidence>>{};
    void collect(RelationCode code, RelationEvidence evidence) {
      evidencesByCode
          .putIfAbsent(code, () => <RelationEvidence>[])
          .add(evidence);
    }

    _collectDirectSpouse(tree, centerUnions, centerId, targetId, collect);
    _collectSiblingSpouse(
      tree,
      targetUnions,
      siblings,
      centerId,
      targetId,
      collect,
    );
    _collectChildSpouse(tree, targetUnions, centerId, targetId, collect);
    _collectWifesSistersHusband(
      tree,
      centerUnions,
      targetUnions,
      siblings,
      centerId,
      targetId,
      collect,
    );
    _collectHusbandsBrothersWife(
      tree,
      centerUnions,
      targetUnions,
      siblings,
      centerId,
      targetId,
      collect,
    );
    _collectCoWife(
      tree,
      centerUnions,
      targetUnions,
      centerId,
      targetId,
      collect,
    );

    if (evidencesByCode.isEmpty) {
      return const <RelationMeaning>[];
    }
    final List<RelationMeaning> ordered =
        <RelationMeaning>[
          for (final MapEntry<RelationCode, List<RelationEvidence>> entry
              in evidencesByCode.entries)
            RelationMeaning.merged(
              code: entry.key,
              evidences: _sortedUniqueEvidences(entry.value),
            ),
        ]..sort(
          (RelationMeaning first, RelationMeaning second) =>
              first.code.index.compareTo(second.code.index),
        );
    return List<RelationMeaning>.unmodifiable(ordered);
  }
}

List<RelationEvidence> _sortedUniqueEvidences(
  Iterable<RelationEvidence> evidences,
) {
  final List<RelationEvidence> unique = <RelationEvidence>{
    ...evidences,
  }.toList()..sort(compareRelationEvidence);
  return List<RelationEvidence>.unmodifiable(unique);
}

class _SiblingLookup {
  _SiblingLookup(this.tree);

  static const SiblingRules _rules = SiblingRules();

  final FamilyTree tree;
  final Map<(PersonId, PersonId), SiblingEvidence?> _cache =
      <(PersonId, PersonId), SiblingEvidence?>{};

  SiblingEvidence? between(PersonId first, PersonId second) {
    if (first == second) {
      return null;
    }
    return _cache.putIfAbsent((first, second), () {
      final RelationMeaning? meaning = _rules.evaluate(
        tree: tree,
        centerId: first,
        targetId: second,
      );
      return meaning?.evidence as SiblingEvidence?;
    });
  }
}

void _collectDirectSpouse(
  FamilyTree tree,
  List<UnionPeriod> unions,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  for (final UnionPeriod union in unions) {
    if (union.state != UnionState.current) {
      continue;
    }
    if (union.partnerOf(centerId) != targetId) {
      continue;
    }
    final RelationCode code = switch (targetSex) {
      PersonSex.female => RelationCode.wife,
      PersonSex.male => RelationCode.husband,
      null => RelationCode.spouseUnspecified,
    };
    collect(code, SpouseEvidence(union: union));
  }
}

void _collectSiblingSpouse(
  FamilyTree tree,
  List<UnionPeriod> unions,
  _SiblingLookup siblings,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  for (final UnionPeriod union in unions) {
    if (union.state != UnionState.current) {
      continue;
    }
    final PersonId? siblingId = union.partnerOf(targetId);
    if (siblingId == null || siblingId == centerId) {
      continue;
    }
    final SiblingEvidence? sibling = siblings.between(centerId, siblingId);
    if (sibling == null) {
      continue;
    }
    final PersonSex? siblingSex = tree.personById(siblingId)?.sex;
    if (siblingSex == PersonSex.male && targetSex == PersonSex.female) {
      collect(
        RelationCode.brothersWife,
        SiblingSpouseEvidence(
          siblingId: siblingId,
          siblingEvidence: sibling,
          union: union,
        ),
      );
    } else if (siblingSex == PersonSex.female && targetSex == PersonSex.male) {
      collect(
        RelationCode.sistersHusband,
        SiblingSpouseEvidence(
          siblingId: siblingId,
          siblingEvidence: sibling,
          union: union,
        ),
      );
    }
  }
}

void _collectChildSpouse(
  FamilyTree tree,
  List<UnionPeriod> unions,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  for (final UnionPeriod union in unions) {
    if (union.state != UnionState.current) {
      continue;
    }
    final PersonId? childId = union.partnerOf(targetId);
    if (childId == null || childId == centerId) {
      continue;
    }
    final ParentLink? link = _confirmedParentLink(tree, centerId, childId);
    if (link == null) {
      continue;
    }
    final PersonSex? childSex = tree.personById(childId)?.sex;
    final DirectLineageEvidence lineage = DirectLineageEvidence(
      link: link,
      direction: LineageDirection.targetIsChildOfCenter,
    );
    if (childSex == PersonSex.female && targetSex == PersonSex.male) {
      collect(
        RelationCode.daughtersHusband,
        ChildSpouseEvidence(
          childId: childId,
          childLineage: lineage,
          union: union,
        ),
      );
    } else if (childSex == PersonSex.male && targetSex == PersonSex.female) {
      collect(
        RelationCode.sonsWife,
        ChildSpouseEvidence(
          childId: childId,
          childLineage: lineage,
          union: union,
        ),
      );
    }
  }
}

void _collectWifesSistersHusband(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  List<UnionPeriod> targetUnions,
  _SiblingLookup siblings,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  if (tree.personById(targetId)?.sex != PersonSex.male) {
    return;
  }
  for (final UnionPeriod centerUnion in centerUnions) {
    final PersonId? spouseId = centerUnion.partnerOf(centerId);
    if (spouseId == null || spouseId == targetId) {
      continue;
    }
    if (tree.personById(spouseId)?.sex != PersonSex.female) {
      continue;
    }
    for (final UnionPeriod sisterUnion in targetUnions) {
      if (centerUnion.id == sisterUnion.id) {
        continue;
      }
      final PersonId? sisterId = sisterUnion.partnerOf(targetId);
      if (sisterId == null || sisterId == centerId || sisterId == spouseId) {
        continue;
      }
      if (tree.personById(sisterId)?.sex != PersonSex.female) {
        continue;
      }
      final SiblingEvidence? sibling = siblings.between(spouseId, sisterId);
      if (sibling == null) {
        continue;
      }
      if (!_overlapsInTime(centerUnion, sisterUnion)) {
        continue;
      }
      collect(
        RelationCode.wifesSistersHusband,
        SpousesSiblingSpouseEvidence(
          centerUnion: centerUnion,
          spouseId: spouseId,
          spouseSiblingId: sisterId,
          spouseSiblingEvidence: sibling,
          siblingUnion: sisterUnion,
        ),
      );
    }
  }
}

void _collectHusbandsBrothersWife(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  List<UnionPeriod> targetUnions,
  _SiblingLookup siblings,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  if (tree.personById(targetId)?.sex != PersonSex.female) {
    return;
  }
  for (final UnionPeriod centerUnion in centerUnions) {
    final PersonId? husbandId = centerUnion.partnerOf(centerId);
    if (husbandId == null || husbandId == targetId) {
      continue;
    }
    if (tree.personById(husbandId)?.sex != PersonSex.male) {
      continue;
    }
    for (final UnionPeriod brotherUnion in targetUnions) {
      if (centerUnion.id == brotherUnion.id) {
        continue;
      }
      final PersonId? brotherId = brotherUnion.partnerOf(targetId);
      if (brotherId == null ||
          brotherId == centerId ||
          brotherId == husbandId) {
        continue;
      }
      if (tree.personById(brotherId)?.sex != PersonSex.male) {
        continue;
      }
      final SiblingEvidence? sibling = siblings.between(husbandId, brotherId);
      if (sibling == null) {
        continue;
      }
      if (!_overlapsInTime(centerUnion, brotherUnion)) {
        continue;
      }
      collect(
        RelationCode.husbandsBrothersWife,
        SpousesSiblingSpouseEvidence(
          centerUnion: centerUnion,
          spouseId: husbandId,
          spouseSiblingId: brotherId,
          spouseSiblingEvidence: sibling,
          siblingUnion: brotherUnion,
        ),
      );
    }
  }
}

void _collectCoWife(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  List<UnionPeriod> targetUnions,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  if (tree.personById(centerId)?.sex != PersonSex.female ||
      tree.personById(targetId)?.sex != PersonSex.female) {
    return;
  }
  for (final UnionPeriod centerUnion in centerUnions) {
    final PersonId? sharedSpouseId = centerUnion.partnerOf(centerId);
    if (sharedSpouseId == null || sharedSpouseId == targetId) {
      continue;
    }
    if (tree.personById(sharedSpouseId)?.sex != PersonSex.male) {
      continue;
    }
    for (final UnionPeriod targetUnion in targetUnions) {
      if (centerUnion.id == targetUnion.id) {
        continue;
      }
      if (targetUnion.partnerOf(targetId) != sharedSpouseId) {
        continue;
      }
      if (!_overlapsInTime(centerUnion, targetUnion)) {
        continue;
      }
      collect(
        RelationCode.coWife,
        CoWifeEvidence(
          sharedSpouseId: sharedSpouseId,
          centerUnion: centerUnion,
          targetUnion: targetUnion,
        ),
      );
    }
  }
}

ParentLink? _confirmedParentLink(
  FamilyTree tree,
  PersonId parentId,
  PersonId childId,
) {
  for (final ParentLink link in tree.parentLinksOfChild(childId)) {
    if (link.parentId == parentId && link.establishesBiologicalLineage) {
      return link;
    }
  }
  return null;
}

/// Whether [first] and [second] definitely overlapped at some time.
///
/// Each union contributes the latest possible moment it could have started and
/// the earliest possible moment it could have ended. A current union is still
/// ongoing, so its earliest possible end is positive infinity; an unknown
/// start can be arbitrarily late (positive infinity) and an unknown end of a
/// non-current union can be arbitrarily early (negative infinity). Both
/// inequalities must hold for the overlap to be certain. Unknown or
/// incomparable (different-calendar) boundaries therefore never prove
/// simultaneity, while two current unions always intersect now.
bool _overlapsInTime(UnionPeriod first, UnionPeriod second) {
  if (first.id == second.id) {
    return true;
  }
  return _lessOrEqual(_latestStart(first), _earliestEnd(second)) &&
      _lessOrEqual(_latestStart(second), _earliestEnd(first));
}

enum _BoundKind { negativeInfinity, finite, positiveInfinity }

class _Bound {
  const _Bound.negative()
    : kind = _BoundKind.negativeInfinity,
      calendar = null,
      year = 0,
      month = 0,
      day = 0;

  const _Bound.positive()
    : kind = _BoundKind.positiveInfinity,
      calendar = null,
      year = 0,
      month = 0,
      day = 0;

  const _Bound.finite(this.calendar, this.year, this.month, this.day)
    : kind = _BoundKind.finite;

  final _BoundKind kind;
  final CalendarSystem? calendar;
  final int year;
  final int month;
  final int day;
}

_Bound _latestStart(UnionPeriod union) {
  final PartialDate? start = union.start;
  if (start == null) {
    return const _Bound.positive();
  }
  return _upperBound(start);
}

_Bound _earliestEnd(UnionPeriod union) {
  if (union.state == UnionState.current) {
    return const _Bound.positive();
  }
  final PartialDate? end = union.end;
  if (end == null) {
    return const _Bound.negative();
  }
  return _lowerBound(end);
}

_Bound _upperBound(PartialDate date) {
  switch (date.precision) {
    case DatePrecision.year:
      return _Bound.finite(
        date.calendar,
        date.year,
        12,
        _lastDayOfMonth(date.calendar, date.year, 12),
      );
    case DatePrecision.month:
      final int month = date.month!;
      return _Bound.finite(
        date.calendar,
        date.year,
        month,
        _lastDayOfMonth(date.calendar, date.year, month),
      );
    case DatePrecision.day:
      return _Bound.finite(date.calendar, date.year, date.month!, date.day!);
  }
}

_Bound _lowerBound(PartialDate date) {
  switch (date.precision) {
    case DatePrecision.year:
      return _Bound.finite(date.calendar, date.year, 1, 1);
    case DatePrecision.month:
      return _Bound.finite(date.calendar, date.year, date.month!, 1);
    case DatePrecision.day:
      return _Bound.finite(date.calendar, date.year, date.month!, date.day!);
  }
}

int _lastDayOfMonth(CalendarSystem calendar, int year, int month) {
  if (calendar == CalendarSystem.hijri) {
    return 30;
  }
  const List<int> days = <int>[31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (month == 2 && year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)) {
    return 29;
  }
  return days[month - 1];
}

bool _lessOrEqual(_Bound first, _Bound second) {
  if (first.kind == _BoundKind.negativeInfinity) {
    return true;
  }
  if (second.kind == _BoundKind.positiveInfinity) {
    return true;
  }
  if (first.kind == _BoundKind.positiveInfinity) {
    return second.kind == _BoundKind.positiveInfinity;
  }
  if (second.kind == _BoundKind.negativeInfinity) {
    return false;
  }
  if (first.calendar != second.calendar) {
    return false;
  }
  if (first.year != second.year) {
    return first.year < second.year;
  }
  if (first.month != second.month) {
    return first.month < second.month;
  }
  return first.day <= second.day;
}
