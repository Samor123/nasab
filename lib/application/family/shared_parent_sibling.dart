import '../../domain/family/claim.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';

/// Sibling kind selected on a brother/sister row and on sibling relations.
enum AddPersonSiblingKind { full, paternal, maternal, unspecified }

extension AddPersonSiblingKindInfo on AddPersonSiblingKind {
  /// Whether this kind names a specific shared-parent side and therefore
  /// requires the shared-parent section when a sibling is added to the center.
  bool get isTyped => this != AddPersonSiblingKind.unspecified;

  /// Roles that must be shared to complete this sibling kind structurally.
  List<ParentRole> get requiredRoles => switch (this) {
    AddPersonSiblingKind.full => const <ParentRole>[
      ParentRole.father,
      ParentRole.mother,
    ],
    AddPersonSiblingKind.paternal => const <ParentRole>[ParentRole.father],
    AddPersonSiblingKind.maternal => const <ParentRole>[ParentRole.mother],
    AddPersonSiblingKind.unspecified => const <ParentRole>[],
  };
}

/// Single wording map for sibling claims in both directions.
///
/// Only [relativeSex] is used: the recorded sex of the other party, or `null`
/// which selects the explicit unspecified wording. Sex is never guessed from a
/// name, role or relationship.
ClaimRelation siblingClaimFor(
  AddPersonSiblingKind kind,
  PersonSex? relativeSex,
) {
  return switch (kind) {
    AddPersonSiblingKind.full => switch (relativeSex) {
      PersonSex.male => ClaimRelation.fullBrother,
      PersonSex.female => ClaimRelation.fullSister,
      null => ClaimRelation.fullSiblingUnspecified,
    },
    AddPersonSiblingKind.paternal => switch (relativeSex) {
      PersonSex.male => ClaimRelation.paternalBrother,
      PersonSex.female => ClaimRelation.paternalSister,
      null => ClaimRelation.paternalSiblingUnspecified,
    },
    AddPersonSiblingKind.maternal => switch (relativeSex) {
      PersonSex.male => ClaimRelation.maternalBrother,
      PersonSex.female => ClaimRelation.maternalSister,
      null => ClaimRelation.maternalSiblingUnspecified,
    },
    AddPersonSiblingKind.unspecified => switch (relativeSex) {
      PersonSex.male => ClaimRelation.brotherUnspecified,
      PersonSex.female => ClaimRelation.sisterUnspecified,
      null => ClaimRelation.siblingUnspecified,
    },
  };
}

/// Whether a sibling declaration still needs explicit claims because at least
/// one required shared-parent role is not structurally proven.
bool needsSiblingClaim(
  AddPersonSiblingKind kind, {
  required bool hasSharedFather,
  required bool hasSharedMother,
}) {
  return switch (kind) {
    AddPersonSiblingKind.full => !(hasSharedFather && hasSharedMother),
    AddPersonSiblingKind.paternal => !hasSharedFather,
    AddPersonSiblingKind.maternal => !hasSharedMother,
    AddPersonSiblingKind.unspecified => true,
  };
}

/// Required shared-parent roles for [kind] in fixed father-then-mother order.
List<ParentRole> requiredSharedParentRoles(AddPersonSiblingKind kind) =>
    kind.requiredRoles;
