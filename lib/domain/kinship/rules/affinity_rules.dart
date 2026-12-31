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
    _collectSpouseParent(tree, centerUnions, centerId, targetId, collect);
    _collectSpouseSibling(
      tree,
      centerUnions,
      siblings,
      centerId,
      targetId,
      collect,
    );
    _collectParentSpouse(tree, centerId, targetId, collect);
    _collectStepChild(tree, centerUnions, centerId, targetId, collect);
    _collectUncleAuntSpouse(tree, centerId, targetId, collect);
    _collectHusbandsSistersHusband(
      tree,
      centerUnions,
      targetUnions,
      siblings,
      centerId,
      targetId,
      collect,
    );
    _collectWifesBrothersWife(
      tree,
      centerUnions,
      targetUnions,
      siblings,
      centerId,
      targetId,
      collect,
    );
    _collectGrandchildSpouse(tree, centerId, targetId, collect);
    _collectSpouseGrandparent(tree, centerUnions, centerId, targetId, collect);
    _collectSharedChildren(tree, centerUnions, centerId, targetId, collect);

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
    if (!union.preservesAffinityTitle) {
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
    if (!union.preservesAffinityTitle) {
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
    if (!union.preservesAffinityTitle) {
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
  if (targetUnions.isEmpty) {
    return;
  }
  for (final UnionPeriod centerUnion in centerUnions) {
    if (!centerUnion.preservesAffinityTitle) continue;
    final PersonId? spouseId = centerUnion.partnerOf(centerId);
    if (spouseId == null || spouseId == targetId) {
      continue;
    }
    if (tree.personById(spouseId)?.sex != PersonSex.female) {
      continue;
    }
    for (final UnionPeriod sisterUnion in targetUnions) {
      if (!sisterUnion.preservesAffinityTitle) continue;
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
  if (targetUnions.isEmpty) {
    return;
  }
  for (final UnionPeriod centerUnion in centerUnions) {
    if (!centerUnion.preservesAffinityTitle) continue;
    final PersonId? husbandId = centerUnion.partnerOf(centerId);
    if (husbandId == null || husbandId == targetId) {
      continue;
    }
    if (tree.personById(husbandId)?.sex != PersonSex.male) {
      continue;
    }
    for (final UnionPeriod brotherUnion in targetUnions) {
      if (!brotherUnion.preservesAffinityTitle) continue;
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
    if (!centerUnion.preservesAffinityTitle) continue;
    final PersonId? sharedSpouseId = centerUnion.partnerOf(centerId);
    if (sharedSpouseId == null || sharedSpouseId == targetId) {
      continue;
    }
    if (tree.personById(sharedSpouseId)?.sex != PersonSex.male) {
      continue;
    }
    for (final UnionPeriod targetUnion in targetUnions) {
      if (!targetUnion.preservesAffinityTitle) continue;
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

void _collectSpouseParent(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? centerSex = tree.personById(centerId)?.sex;
  // wifesFather / wifesMother: center male, target parent of center's wife.
  if (centerSex == PersonSex.male) {
    for (final UnionPeriod union in centerUnions) {
      if (!union.preservesAffinityTitle) continue;
      final PersonId? spouseId = union.partnerOf(centerId);
      if (spouseId == null) continue;
      if (tree.personById(spouseId)?.sex != PersonSex.female) continue;
      for (final ParentLink link in tree.parentLinksOfChild(spouseId)) {
        if (!link.establishesBiologicalLineage) continue;
        if (link.parentId != targetId) continue;
        collect(
          link.role == ParentRole.father
              ? RelationCode.wifesFather
              : RelationCode.wifesMother,
          SpouseParentEvidence(
            spouseId: spouseId,
            union: union,
            parentLink: link,
          ),
        );
      }
    }
  }
  // husbandsFather / husbandsMother: center female, target parent of center's husband.
  if (centerSex == PersonSex.female) {
    for (final UnionPeriod union in centerUnions) {
      if (!union.preservesAffinityTitle) continue;
      final PersonId? spouseId = union.partnerOf(centerId);
      if (spouseId == null) continue;
      if (tree.personById(spouseId)?.sex != PersonSex.male) continue;
      for (final ParentLink link in tree.parentLinksOfChild(spouseId)) {
        if (!link.establishesBiologicalLineage) continue;
        if (link.parentId != targetId) continue;
        collect(
          link.role == ParentRole.father
              ? RelationCode.husbandsFather
              : RelationCode.husbandsMother,
          SpouseParentEvidence(
            spouseId: spouseId,
            union: union,
            parentLink: link,
          ),
        );
      }
    }
  }
}

void _collectSpouseSibling(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  _SiblingLookup siblings,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? centerSex = tree.personById(centerId)?.sex;
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  for (final UnionPeriod union in centerUnions) {
    if (!union.preservesAffinityTitle) continue;
    final PersonId? spouseId = union.partnerOf(centerId);
    if (spouseId == null || spouseId == targetId) continue;
    final SiblingEvidence? sibling = siblings.between(spouseId, targetId);
    if (sibling == null) continue;
    final PersonSex? spouseSex = tree.personById(spouseId)?.sex;
    if (spouseSex == PersonSex.female && centerSex == PersonSex.male) {
      if (targetSex == PersonSex.male) {
        collect(
          RelationCode.wifesBrother,
          SpouseSiblingEvidence(
            spouseId: spouseId,
            union: union,
            siblingId: targetId,
            siblingEvidence: sibling,
          ),
        );
      } else if (targetSex == PersonSex.female) {
        collect(
          RelationCode.wifesSister,
          SpouseSiblingEvidence(
            spouseId: spouseId,
            union: union,
            siblingId: targetId,
            siblingEvidence: sibling,
          ),
        );
      }
    } else if (spouseSex == PersonSex.male && centerSex == PersonSex.female) {
      if (targetSex == PersonSex.male) {
        collect(
          RelationCode.husbandsBrother,
          SpouseSiblingEvidence(
            spouseId: spouseId,
            union: union,
            siblingId: targetId,
            siblingEvidence: sibling,
          ),
        );
      } else if (targetSex == PersonSex.female) {
        collect(
          RelationCode.husbandsSister,
          SpouseSiblingEvidence(
            spouseId: spouseId,
            union: union,
            siblingId: targetId,
            siblingEvidence: sibling,
          ),
        );
      }
    }
  }
}

void _collectParentSpouse(
  FamilyTree tree,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  final bool targetIsParent = tree
      .parentLinksOfChild(centerId)
      .any(
        (ParentLink l) =>
            l.establishesBiologicalLineage && l.parentId == targetId,
      );
  if (targetIsParent) return;
  // fathersWife: center's father married target (female).
  for (final ParentLink link in tree.parentLinksOfChild(centerId)) {
    if (!link.establishesBiologicalLineage || link.role != ParentRole.father) {
      continue;
    }
    final PersonId fatherId = link.parentId;
    for (final UnionPeriod union in tree.unionsOf(fatherId)) {
      if (!union.preservesAffinityTitle) continue;
      if (union.partnerOf(fatherId) != targetId) continue;
      if (targetSex == PersonSex.female) {
        collect(
          RelationCode.fathersWife,
          ParentSpouseEvidence(
            parentId: fatherId,
            parentLink: link,
            union: union,
          ),
        );
      }
    }
  }
  // mothersHusband: center's mother married target (male).
  for (final ParentLink link in tree.parentLinksOfChild(centerId)) {
    if (!link.establishesBiologicalLineage || link.role != ParentRole.mother) {
      continue;
    }
    final PersonId motherId = link.parentId;
    for (final UnionPeriod union in tree.unionsOf(motherId)) {
      if (!union.preservesAffinityTitle) continue;
      if (union.partnerOf(motherId) != targetId) continue;
      if (targetSex == PersonSex.male) {
        collect(
          RelationCode.mothersHusband,
          ParentSpouseEvidence(
            parentId: motherId,
            parentLink: link,
            union: union,
          ),
        );
      }
    }
  }
}

void _collectStepChild(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  // Skip if target is already a confirmed biological child of center.
  final bool targetIsChild = tree
      .parentLinksOfChild(targetId)
      .any(
        (ParentLink l) =>
            l.establishesBiologicalLineage && l.parentId == centerId,
      );
  if (targetIsChild) return;
  // center is spouse of target's parent.
  for (final UnionPeriod union in centerUnions) {
    if (!union.preservesAffinityTitle) continue;
    final PersonId? spouseId = union.partnerOf(centerId);
    if (spouseId == null) continue;
    for (final ParentLink link in tree.parentLinksOfChild(targetId)) {
      if (!link.establishesBiologicalLineage) continue;
      if (link.parentId != spouseId) continue;
      if (targetSex == PersonSex.male) {
        collect(
          RelationCode.stepson,
          StepChildEvidence(spouseId: spouseId, union: union, childLink: link),
        );
      } else if (targetSex == PersonSex.female) {
        collect(
          RelationCode.stepdaughter,
          StepChildEvidence(spouseId: spouseId, union: union, childLink: link),
        );
      }
    }
  }
}

void _collectUncleAuntSpouse(
  FamilyTree tree,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  if (tree.unionsOf(targetId).isEmpty) {
    return;
  }
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  PersonId? fatherId;
  PersonId? motherId;
  for (final ParentLink link in tree.parentLinksOfChild(centerId)) {
    if (!link.establishesBiologicalLineage) continue;
    if (link.role == ParentRole.father) fatherId = link.parentId;
    if (link.role == ParentRole.mother) motherId = link.parentId;
  }
  final _SiblingLookup siblings = _SiblingLookup(tree);
  if (fatherId != null) {
    for (final PersonId siblingId in _biologicalSiblingsOf(tree, fatherId)) {
      final Person? person = tree.personById(siblingId);
      if (person == null) continue;
      final SiblingEvidence? ev = siblings.between(fatherId, person.id);
      if (ev == null) continue;
      final PersonSex? sibSex = person.sex;
      for (final UnionPeriod union in tree.unionsOf(person.id)) {
        if (!union.preservesAffinityTitle) continue;
        if (union.partnerOf(person.id) != targetId) continue;
        if (sibSex == PersonSex.male && targetSex == PersonSex.female) {
          collect(
            RelationCode.paternalUncleWife,
            SiblingSpouseEvidence(
              siblingId: person.id,
              siblingEvidence: ev,
              union: union,
            ),
          );
        } else if (sibSex == PersonSex.female && targetSex == PersonSex.male) {
          collect(
            RelationCode.paternalAuntHusband,
            SiblingSpouseEvidence(
              siblingId: person.id,
              siblingEvidence: ev,
              union: union,
            ),
          );
        }
      }
    }
  }
  if (motherId != null) {
    for (final PersonId siblingId in _biologicalSiblingsOf(tree, motherId)) {
      final Person? person = tree.personById(siblingId);
      if (person == null) continue;
      final SiblingEvidence? ev = siblings.between(motherId, person.id);
      if (ev == null) continue;
      final PersonSex? sibSex = person.sex;
      for (final UnionPeriod union in tree.unionsOf(person.id)) {
        if (!union.preservesAffinityTitle) continue;
        if (union.partnerOf(person.id) != targetId) continue;
        if (sibSex == PersonSex.male && targetSex == PersonSex.female) {
          collect(
            RelationCode.maternalUncleWife,
            SiblingSpouseEvidence(
              siblingId: person.id,
              siblingEvidence: ev,
              union: union,
            ),
          );
        } else if (sibSex == PersonSex.female && targetSex == PersonSex.male) {
          collect(
            RelationCode.maternalAuntHusband,
            SiblingSpouseEvidence(
              siblingId: person.id,
              siblingEvidence: ev,
              union: union,
            ),
          );
        }
      }
    }
  }
}

void _collectHusbandsSistersHusband(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  List<UnionPeriod> targetUnions,
  _SiblingLookup siblings,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  if (tree.personById(centerId)?.sex != PersonSex.female) return;
  if (tree.personById(targetId)?.sex != PersonSex.male) return;
  if (centerUnions.isEmpty || targetUnions.isEmpty) return;
  for (final UnionPeriod centerUnion in centerUnions) {
    if (!centerUnion.preservesAffinityTitle) continue;
    final PersonId? husbandId = centerUnion.partnerOf(centerId);
    if (husbandId == null || husbandId == targetId) continue;
    if (tree.personById(husbandId)?.sex != PersonSex.male) continue;
    for (final PersonId sisterId in _biologicalSiblingsOf(tree, husbandId)) {
      if (tree.personById(sisterId)?.sex != PersonSex.female) continue;
      final SiblingEvidence? sibling = siblings.between(husbandId, sisterId);
      if (sibling == null) continue;
      for (final UnionPeriod sisterUnion in targetUnions) {
        if (!sisterUnion.preservesAffinityTitle) continue;
        if (centerUnion.id == sisterUnion.id) continue;
        if (sisterUnion.partnerOf(targetId) != sisterId) continue;
        if (!_overlapsInTime(centerUnion, sisterUnion)) continue;
        collect(
          RelationCode.husbandsSistersHusband,
          SpousesSiblingSpouseEvidence(
            centerUnion: centerUnion,
            spouseId: husbandId,
            spouseSiblingId: sisterId,
            spouseSiblingEvidence: sibling,
            siblingUnion: sisterUnion,
          ),
        );
      }
    }
  }
}

void _collectWifesBrothersWife(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  List<UnionPeriod> targetUnions,
  _SiblingLookup siblings,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  if (tree.personById(centerId)?.sex != PersonSex.male) return;
  if (tree.personById(targetId)?.sex != PersonSex.female) return;
  if (centerUnions.isEmpty || targetUnions.isEmpty) return;
  for (final UnionPeriod centerUnion in centerUnions) {
    if (!centerUnion.preservesAffinityTitle) continue;
    final PersonId? wifeId = centerUnion.partnerOf(centerId);
    if (wifeId == null || wifeId == targetId) continue;
    if (tree.personById(wifeId)?.sex != PersonSex.female) continue;
    for (final PersonId brotherId in _biologicalSiblingsOf(tree, wifeId)) {
      if (tree.personById(brotherId)?.sex != PersonSex.male) continue;
      final SiblingEvidence? sibling = siblings.between(wifeId, brotherId);
      if (sibling == null) continue;
      for (final UnionPeriod brotherUnion in targetUnions) {
        if (!brotherUnion.preservesAffinityTitle) continue;
        if (centerUnion.id == brotherUnion.id) continue;
        if (brotherUnion.partnerOf(targetId) != brotherId) continue;
        if (!_overlapsInTime(centerUnion, brotherUnion)) continue;
        collect(
          RelationCode.wifesBrothersWife,
          SpousesSiblingSpouseEvidence(
            centerUnion: centerUnion,
            spouseId: wifeId,
            spouseSiblingId: brotherId,
            spouseSiblingEvidence: sibling,
            siblingUnion: brotherUnion,
          ),
        );
      }
    }
  }
}

void _collectGrandchildSpouse(
  FamilyTree tree,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? targetSex = tree.personById(targetId)?.sex;
  // center's confirmed grandchild married target (active union, T04).
  // Walk only confirmed children of the center and their confirmed children
  // instead of scanning every person for every resolution.
  for (final ParentLink childLink in tree.parentLinksOfParent(centerId)) {
    if (!childLink.establishesBiologicalLineage) continue;
    final PersonId intermediateId = childLink.childId;
    for (final ParentLink grandchildLink in tree.parentLinksOfParent(
      intermediateId,
    )) {
      if (!grandchildLink.establishesBiologicalLineage) continue;
      final PersonId grandchildId = grandchildLink.childId;
      final PersonSex? grandchildSex = tree.personById(grandchildId)?.sex;
      final RelationCode? code = switch ((grandchildSex, targetSex)) {
        (PersonSex.male, PersonSex.female) => RelationCode.grandsonsWife,
        (PersonSex.female, PersonSex.male) =>
          RelationCode.granddaughtersHusband,
        _ => null,
      };
      if (code == null) continue;
      final ParentLink? link2 = _confirmedParentLink(
        tree,
        centerId,
        intermediateId,
      );
      final ParentLink? link1 = _confirmedParentLink(
        tree,
        intermediateId,
        grandchildId,
      );
      if (link1 == null || link2 == null) continue;
      final LineagePathEvidence path = LineagePathEvidence(
        steps: <LineageStep>[
          LineageStep(link: link2, direction: LineageStepDirection.toChild),
          LineageStep(link: link1, direction: LineageStepDirection.toChild),
        ],
      );
      for (final UnionPeriod union in tree.unionsOf(grandchildId)) {
        if (!union.preservesAffinityTitle) continue;
        if (union.partnerOf(grandchildId) != targetId) continue;
        collect(
          code,
          GrandchildSpouseEvidence(
            grandchildId: grandchildId,
            lineage: path,
            union: union,
          ),
        );
      }
    }
  }
}

void _collectSpouseGrandparent(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  final PersonSex? centerSex = tree.personById(centerId)?.sex;
  for (final UnionPeriod union in centerUnions) {
    if (!union.preservesAffinityTitle) continue;
    final PersonId? spouseId = union.partnerOf(centerId);
    if (spouseId == null || spouseId == targetId) continue;
    final PersonSex? spouseSex = tree.personById(spouseId)?.sex;
    final bool centerIsMale =
        centerSex == PersonSex.male && spouseSex == PersonSex.female;
    final bool centerIsFemale =
        centerSex == PersonSex.female && spouseSex == PersonSex.male;
    if (!centerIsMale && !centerIsFemale) continue;
    for (final ParentLink parentLink in tree.parentLinksOfChild(spouseId)) {
      if (!parentLink.establishesBiologicalLineage) continue;
      final PersonId parentId = parentLink.parentId;
      for (final ParentLink grandparentLink in tree.parentLinksOfChild(
        parentId,
      )) {
        if (!grandparentLink.establishesBiologicalLineage) continue;
        if (grandparentLink.parentId != targetId) continue;
        final bool isGrandfather = grandparentLink.role == ParentRole.father;
        final RelationCode code = centerIsMale
            ? (isGrandfather
                  ? RelationCode.wifesGrandfather
                  : RelationCode.wifesGrandmother)
            : (isGrandfather
                  ? RelationCode.husbandsGrandfather
                  : RelationCode.husbandsGrandmother);
        collect(
          code,
          SpouseGrandparentEvidence(
            spouseId: spouseId,
            union: union,
            parentLink: parentLink,
            grandparentLink: grandparentLink,
          ),
        );
      }
    }
  }
}

void _collectSharedChildren(
  FamilyTree tree,
  List<UnionPeriod> centerUnions,
  PersonId centerId,
  PersonId targetId,
  void Function(RelationCode, RelationEvidence) collect,
) {
  if (centerUnions.any(
    (UnionPeriod union) =>
        union.involves(targetId) && union.preservesAffinityTitle,
  )) {
    return;
  }
  final List<ParentLink> centerChildLinks = tree
      .parentLinksOfParent(centerId)
      .where((ParentLink link) => link.establishesBiologicalLineage)
      .toList();
  if (centerChildLinks.isEmpty) return;
  final List<UnionPeriod> endedUnions = centerUnions
      .where(
        (UnionPeriod union) =>
            union.involves(targetId) &&
            union.state == UnionState.irrevocablyDivorced,
      )
      .toList();
  if (endedUnions.isEmpty) return;
  for (final UnionPeriod union in endedUnions) {
    final List<ParentLink> centerLinks = <ParentLink>[];
    final List<ParentLink> targetLinks = <ParentLink>[];
    ParentRole? centerRole;
    ParentRole? targetRole;
    for (final ParentLink centerLink in centerChildLinks) {
      final PersonId childId = centerLink.childId;
      ParentLink? targetLink;
      for (final ParentLink candidate in tree.parentLinksOfChild(childId)) {
        if (candidate.parentId == targetId &&
            candidate.establishesBiologicalLineage) {
          targetLink = candidate;
          break;
        }
      }
      if (targetLink == null) continue;
      if (centerLink.role == targetLink.role) continue;
      centerLinks.add(centerLink);
      targetLinks.add(targetLink);
      centerRole = centerLink.role;
      targetRole = targetLink.role;
    }
    if (centerLinks.isEmpty) continue;
    final RelationCode code =
        centerRole == ParentRole.father && targetRole == ParentRole.mother
        ? RelationCode.motherOfMyChildren
        : RelationCode.fatherOfMyChildren;
    collect(
      code,
      SharedChildrenEvidence(
        union: union,
        centerChildLinks: centerLinks,
        targetChildLinks: targetLinks,
      ),
    );
  }
}

Iterable<PersonId> _biologicalSiblingsOf(
  FamilyTree tree,
  PersonId personId,
) sync* {
  final Set<PersonId> seen = <PersonId>{personId};
  for (final ParentLink parentLink in tree.parentLinksOfChild(personId)) {
    if (!parentLink.establishesBiologicalLineage) continue;
    for (final ParentLink childLink in tree.parentLinksOfParent(
      parentLink.parentId,
    )) {
      if (!childLink.establishesBiologicalLineage) continue;
      final PersonId siblingId = childLink.childId;
      if (seen.add(siblingId)) {
        yield siblingId;
      }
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
  if (union.isOpenEndedForOverlap) {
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
