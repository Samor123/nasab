import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';

/// Derives foster-parent and foster-child labels from confirmed `foster`
/// parent links only. Foster links never establish biological lineage,
/// siblinghood, mahram status or a composed lineage path.
class FosterRules {
  const FosterRules();

  List<RelationMeaning> evaluateAll({
    required FamilyTree tree,
    required PersonId centerId,
    required PersonId targetId,
  }) {
    if (centerId == targetId) {
      return const <RelationMeaning>[];
    }
    final Map<RelationCode, List<RelationEvidence>> byCode =
        <RelationCode, List<RelationEvidence>>{};
    void collect(RelationCode code, RelationEvidence evidence) {
      byCode.putIfAbsent(code, () => <RelationEvidence>[]).add(evidence);
    }

    for (final ParentLink link in tree.parentLinksOfChild(centerId)) {
      if (link.type != ParentLinkType.foster ||
          link.status != ParentLinkStatus.confirmed ||
          link.parentId != targetId) {
        continue;
      }
      collect(
        link.role == ParentRole.father
            ? RelationCode.fosterFather
            : RelationCode.fosterMother,
        FosterLinkEvidence(
          link: link,
          direction: FosterLinkDirection.targetIsFosterParentOfCenter,
        ),
      );
    }
    final PersonSex? targetSex = tree.personById(targetId)?.sex;
    for (final ParentLink link in tree.parentLinksOfParent(centerId)) {
      if (link.type != ParentLinkType.foster ||
          link.status != ParentLinkStatus.confirmed ||
          link.childId != targetId) {
        continue;
      }
      final RelationCode code = switch (targetSex) {
        PersonSex.male => RelationCode.fosterChildMale,
        PersonSex.female => RelationCode.fosterChildFemale,
        null => RelationCode.fosterChildUnspecified,
      };
      collect(
        code,
        FosterLinkEvidence(
          link: link,
          direction: FosterLinkDirection.centerIsFosterParentOfTarget,
        ),
      );
    }

    if (byCode.isEmpty) {
      return const <RelationMeaning>[];
    }
    final List<RelationMeaning> meanings =
        <RelationMeaning>[
          for (final MapEntry<RelationCode, List<RelationEvidence>> entry
              in byCode.entries)
            RelationMeaning.merged(
              code: entry.key,
              evidences: entry.value.toSet().toList()
                ..sort(compareRelationEvidence),
            ),
        ]..sort(
          (RelationMeaning first, RelationMeaning second) =>
              first.code.index.compareTo(second.code.index),
        );
    return List<RelationMeaning>.unmodifiable(meanings);
  }
}
