import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../relation_code.dart';
import '../relation_evidence.dart';
import '../relation_meaning.dart';

/// Derives sibling meanings from confirmed biological parent links.
///
/// At least one confirmed biological parent must be shared. A pair is a full
/// sibling only when both the father and the mother are confirmed and shared.
/// It is a paternal half-sibling only when a father is shared and both mothers
/// are known to be different; similarly a maternal half-sibling needs a shared
/// mother and two known different fathers. Whenever the second parent is
/// missing on either side, or the shared-parent picture does not prove a
/// half-sibling type, the result stays general and never claims full or
/// half-sibling status. Siblinghood is never inferred transitively, and the
/// target's sex only selects wording (brother, sister or neutral sibling); it
/// is never guessed from a name.
class SiblingRules {
  const SiblingRules();

  RelationMeaning? evaluate({
    required FamilyTree tree,
    required PersonId centerId,
    required PersonId targetId,
  }) {
    final Map<ParentRole, ParentLink> centerParents = _lineageParents(
      tree,
      centerId,
    );
    final Map<ParentRole, ParentLink> targetParents = _lineageParents(
      tree,
      targetId,
    );

    final ParentLink? centerFather = centerParents[ParentRole.father];
    final ParentLink? centerMother = centerParents[ParentRole.mother];
    final ParentLink? targetFather = targetParents[ParentRole.father];
    final ParentLink? targetMother = targetParents[ParentRole.mother];

    final bool sharedFather =
        centerFather != null &&
        targetFather != null &&
        centerFather.parentId == targetFather.parentId;
    final bool sharedMother =
        centerMother != null &&
        targetMother != null &&
        centerMother.parentId == targetMother.parentId;

    if (!sharedFather && !sharedMother) {
      return null;
    }

    final SiblingKind kind;
    if (sharedFather && sharedMother) {
      kind = SiblingKind.full;
    } else if (sharedFather) {
      kind =
          centerMother != null &&
              targetMother != null &&
              centerMother.parentId != targetMother.parentId
          ? SiblingKind.paternal
          : SiblingKind.unspecified;
    } else {
      kind =
          centerFather != null &&
              targetFather != null &&
              centerFather.parentId != targetFather.parentId
          ? SiblingKind.maternal
          : SiblingKind.unspecified;
    }

    final List<ParentLink> centerLinks = _sortedLinks(centerParents.values);
    final List<ParentLink> targetLinks = _sortedLinks(targetParents.values);
    final Set<PersonId> targetParentIds = <PersonId>{
      for (final ParentLink link in targetLinks) link.parentId,
    };
    final List<PersonId> sharedParentIds = <PersonId>[
      for (final ParentLink link in centerLinks)
        if (targetParentIds.contains(link.parentId)) link.parentId,
    ];

    final PersonSex? targetSex = tree.personById(targetId)?.sex;
    final RelationCode code = _siblingCode(kind, targetSex);

    return RelationMeaning.proven(
      code: code,
      evidence: SiblingEvidence(
        kind: kind,
        sharedParentIds: sharedParentIds,
        centerParentLinks: centerLinks,
        targetParentLinks: targetLinks,
      ),
    );
  }

  Map<ParentRole, ParentLink> _lineageParents(
    FamilyTree tree,
    PersonId childId,
  ) {
    final Map<ParentRole, ParentLink> parents = <ParentRole, ParentLink>{};
    for (final ParentLink link in tree.parentLinksOfChild(childId)) {
      if (link.establishesBiologicalLineage) {
        parents[link.role] = link;
      }
    }
    return parents;
  }

  List<ParentLink> _sortedLinks(Iterable<ParentLink> links) {
    final List<ParentLink> sorted = links.toList();
    sorted.sort((ParentLink first, ParentLink second) {
      final int roleOrder = first.role.index.compareTo(second.role.index);
      if (roleOrder != 0) {
        return roleOrder;
      }
      final int parentOrder = first.parentId.value.compareTo(
        second.parentId.value,
      );
      if (parentOrder != 0) {
        return parentOrder;
      }
      return first.childId.value.compareTo(second.childId.value);
    });
    return sorted;
  }

  RelationCode _siblingCode(SiblingKind kind, PersonSex? targetSex) {
    return switch ((kind, targetSex)) {
      (SiblingKind.full, PersonSex.male) => RelationCode.fullBrother,
      (SiblingKind.full, PersonSex.female) => RelationCode.fullSister,
      (SiblingKind.full, null) => RelationCode.fullSiblingUnspecified,
      (SiblingKind.paternal, PersonSex.male) => RelationCode.paternalBrother,
      (SiblingKind.paternal, PersonSex.female) => RelationCode.paternalSister,
      (SiblingKind.paternal, null) => RelationCode.paternalSiblingUnspecified,
      (SiblingKind.maternal, PersonSex.male) => RelationCode.maternalBrother,
      (SiblingKind.maternal, PersonSex.female) => RelationCode.maternalSister,
      (SiblingKind.maternal, null) => RelationCode.maternalSiblingUnspecified,
      (SiblingKind.unspecified, PersonSex.male) =>
        RelationCode.brotherUnspecified,
      (SiblingKind.unspecified, PersonSex.female) =>
        RelationCode.sisterUnspecified,
      (SiblingKind.unspecified, null) => RelationCode.siblingUnspecified,
    };
  }
}
