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

/// Whether the confirmed biological parent links of both sides prove [kind].
///
/// - `full` is proven only with both a shared father and a shared mother.
/// - `paternal` is proven only with a shared father and two known confirmed
///   different mothers.
/// - `maternal` is proven only with a shared mother and two known confirmed
///   different fathers.
/// - `unspecified` is never structurally proven.
bool isSiblingKindProven(
  AddPersonSiblingKind kind, {
  required PersonId? firstFatherId,
  required PersonId? firstMotherId,
  required PersonId? secondFatherId,
  required PersonId? secondMotherId,
}) {
  final bool sharedFather =
      firstFatherId != null && firstFatherId == secondFatherId;
  final bool sharedMother =
      firstMotherId != null && firstMotherId == secondMotherId;
  return switch (kind) {
    AddPersonSiblingKind.full => sharedFather && sharedMother,
    AddPersonSiblingKind.paternal =>
      sharedFather &&
          firstMotherId != null &&
          secondMotherId != null &&
          firstMotherId != secondMotherId,
    AddPersonSiblingKind.maternal =>
      sharedMother &&
          firstFatherId != null &&
          secondFatherId != null &&
          firstFatherId != secondFatherId,
    AddPersonSiblingKind.unspecified => false,
  };
}

/// Whether a sibling declaration still needs explicit claims because the
/// confirmed parent links of both sides do not prove the chosen [kind].
///
/// Sharing only the required role is not enough: a maternal sibling with a
/// shared mother still needs the claim while the fathers are not both known
/// different, and a paternal sibling with a shared father still needs it while
/// the mothers are not both known different. This never invents the missing
/// parent; the claim carries the chosen type instead.
bool needsSiblingClaim(
  AddPersonSiblingKind kind, {
  required PersonId? firstFatherId,
  required PersonId? firstMotherId,
  required PersonId? secondFatherId,
  required PersonId? secondMotherId,
}) => !isSiblingKindProven(
  kind,
  firstFatherId: firstFatherId,
  firstMotherId: firstMotherId,
  secondFatherId: secondFatherId,
  secondMotherId: secondMotherId,
);

/// Required shared-parent roles for [kind] in fixed father-then-mother order.
List<ParentRole> requiredSharedParentRoles(AddPersonSiblingKind kind) =>
    kind.requiredRoles;
