import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';

/// Derives direct parent-child meanings from confirmed biological links only.
///
/// The center is the reference person: a target recorded as the center's
/// father or mother yields [RelationCode.father] or [RelationCode.mother],
/// while a target recorded as the center's child yields
/// [RelationCode.son], [RelationCode.daughter] or
/// [RelationCode.childUnspecified] according to the child's explicitly
/// recorded sex. Sex is never inferred from a name, and adoptive, foster,
/// provisional or under-review links never establish lineage.
class LineageRules {
  const LineageRules();

  RelationMeaning? evaluate({
    required FamilyTree tree,
    required PersonId centerId,
    required PersonId targetId,
  }) {
    for (final ParentLink link in tree.parentLinksOfChild(centerId)) {
      if (!link.establishesBiologicalLineage || link.parentId != targetId) {
        continue;
      }
      final RelationCode code = switch (link.role) {
        ParentRole.father => RelationCode.father,
        ParentRole.mother => RelationCode.mother,
      };
      return RelationMeaning.proven(
        code: code,
        evidence: DirectLineageEvidence(
          link: link,
          direction: LineageDirection.targetIsParentOfCenter,
        ),
      );
    }

    for (final ParentLink link in tree.parentLinksOfParent(centerId)) {
      if (!link.establishesBiologicalLineage || link.childId != targetId) {
        continue;
      }
      final PersonSex? targetSex = tree.personById(targetId)?.sex;
      final RelationCode code = switch (targetSex) {
        PersonSex.male => RelationCode.son,
        PersonSex.female => RelationCode.daughter,
        null => RelationCode.childUnspecified,
      };
      return RelationMeaning.proven(
        code: code,
        evidence: DirectLineageEvidence(
          link: link,
          direction: LineageDirection.targetIsChildOfCenter,
        ),
      );
    }

    return null;
  }
}
