import '../../family/claim.dart';
import '../../family/family_tree.dart';
import '../../family/parent_link.dart';
import '../../family/person.dart';
import '../../family/union_period.dart';
import '../relation_code.dart';
import '../relation_meaning.dart';
import 'lineage_path_rules.dart';
import 'sibling_rules.dart';

/// Assessment of one [RelationClaim] against the confirmed facts in a tree.
///
/// [claim] is the updated claim carrying the status derived by this
/// assessment. [supportingCode] names the confirmed derived meaning that
/// proves the claim, when there is one. [hasConflict] marks a claim that
/// contradicts recorded confirmed facts and therefore must stay under review
/// without contributing any relation.
class ClaimAssessment {
  const ClaimAssessment({
    required this.claim,
    required this.hasConflict,
    this.supportingCode,
  });

  final RelationClaim claim;
  final bool hasConflict;
  final RelationCode? supportingCode;

  bool get isSupported => supportingCode != null;

  bool get isUnderReview => claim.status == ClaimStatus.underReview;
}

/// Evaluates relation claims against confirmed lineage only.
///
/// A claim never creates a person or shared unknown parent. The rules are
/// deterministic and depend only on confirmed biological links, explicit
/// recorded sex and the stored claim lifecycle:
///
/// - A sibling claim is supported by [SiblingRules] when the derived sibling
///   meaning satisfies the claimed kind and target sex. Generic sibling claims
///   such as `brother_unspecified` are satisfied by a more specific confirmed
///   sibling meaning of the same target sex, while specific claims are never
///   satisfied by a generic derivation.
/// - A sibling claim contradicts recorded facts when the explicitly recorded
///   target sex differs or when a confirmed specific sibling kind (full,
///   paternal or maternal) differs from the claimed specific kind.
/// - Uncle and aunt claims are supported by [LineagePathRules] on the claimed
///   side; an explicitly opposite recorded target sex contradicts them.
///   Absence of proof is never treated as contradiction.
/// - Contradicting evidence puts the claim [ClaimStatus.underReview].
///   Supporting evidence makes it [ClaimStatus.verified]. When evidence that
///   previously supported a claim disappears, the claim is retained as
///   [ClaimStatus.needsConfirmation] instead of being discarded.
class ClaimRules {
  const ClaimRules();

  /// Maps one claim relation to the stable meaning code it asserts.
  static RelationCode codeFor(ClaimRelation relation) {
    return switch (relation) {
      ClaimRelation.fullBrother => RelationCode.fullBrother,
      ClaimRelation.fullSister => RelationCode.fullSister,
      ClaimRelation.fullSiblingUnspecified =>
        RelationCode.fullSiblingUnspecified,
      ClaimRelation.paternalBrother => RelationCode.paternalBrother,
      ClaimRelation.paternalSister => RelationCode.paternalSister,
      ClaimRelation.paternalSiblingUnspecified =>
        RelationCode.paternalSiblingUnspecified,
      ClaimRelation.maternalBrother => RelationCode.maternalBrother,
      ClaimRelation.maternalSister => RelationCode.maternalSister,
      ClaimRelation.maternalSiblingUnspecified =>
        RelationCode.maternalSiblingUnspecified,
      ClaimRelation.brotherUnspecified => RelationCode.brotherUnspecified,
      ClaimRelation.sisterUnspecified => RelationCode.sisterUnspecified,
      ClaimRelation.siblingUnspecified => RelationCode.siblingUnspecified,
      ClaimRelation.paternalUncle => RelationCode.paternalUncle,
      ClaimRelation.paternalAunt => RelationCode.paternalAunt,
      ClaimRelation.fatherSiblingUnspecified =>
        RelationCode.fatherSiblingUnspecified,
      ClaimRelation.maternalUncle => RelationCode.maternalUncle,
      ClaimRelation.maternalAunt => RelationCode.maternalAunt,
      ClaimRelation.motherSiblingUnspecified =>
        RelationCode.motherSiblingUnspecified,
    };
  }

  /// Returns the first derived [code] that satisfies [claim], if any.
  ///
  /// Used by the engine to merge a supported claim into the proven meaning
  /// instead of repeating the same relation for the pair.
  static RelationCode? supportingCodeFor(
    RelationClaim claim,
    Iterable<RelationCode> derivedCodes,
  ) {
    final _RelationProfile claimProfile = _profileForRelation(claim.relation);
    for (final RelationCode code in derivedCodes) {
      final _RelationProfile? derivedProfile = _profileForCode(code);
      if (derivedProfile != null &&
          _isSatisfiedBy(claimProfile, derivedProfile)) {
        return code;
      }
    }
    return null;
  }

  /// Returns the specific sibling code that a compatible specific [claim]
  /// contributes to a generic derived sibling meaning [derivedCode], or `null`
  /// when [claim] is not a specific sibling declaration compatible with it.
  ///
  /// This never verifies the claim: [assess] keeps a specific sibling claim
  /// `declared` (or `needsConfirmation`) while confirmed parents only prove
  /// generic siblinghood, because [supportingCodeFor] does not satisfy a
  /// specific claim with generic evidence. The engine uses this helper only to
  /// present one refined meaning instead of repeating the pair as a generic
  /// proof plus a declaration-only meaning. The target sex follows the
  /// recorded fact encoded in [derivedCode] when it is known, otherwise the
  /// claim's recorded target sex; contradictory sexes are never combined.
  static RelationCode? specificSiblingRefinementFor({
    required RelationClaim claim,
    required RelationCode derivedCode,
  }) {
    final _RelationProfile claimProfile = _profileForRelation(claim.relation);
    final _RelationProfile? derivedProfile = _profileForCode(derivedCode);
    if (claimProfile.group != _ProfileGroup.sibling ||
        claimProfile.siblingKind == _SiblingKind.unspecified ||
        derivedProfile == null ||
        derivedProfile.group != _ProfileGroup.sibling ||
        derivedProfile.siblingKind != _SiblingKind.unspecified) {
      return null;
    }
    if (claimProfile.targetSex != _TargetSex.unspecified &&
        derivedProfile.targetSex != _TargetSex.unspecified &&
        claimProfile.targetSex != derivedProfile.targetSex) {
      return null;
    }
    final _TargetSex targetSex =
        derivedProfile.targetSex != _TargetSex.unspecified
        ? derivedProfile.targetSex
        : claimProfile.targetSex;
    return switch ((claimProfile.siblingKind, targetSex)) {
      (_SiblingKind.full, _TargetSex.male) => RelationCode.fullBrother,
      (_SiblingKind.full, _TargetSex.female) => RelationCode.fullSister,
      (_SiblingKind.full, _TargetSex.unspecified) =>
        RelationCode.fullSiblingUnspecified,
      (_SiblingKind.paternal, _TargetSex.male) => RelationCode.paternalBrother,
      (_SiblingKind.paternal, _TargetSex.female) => RelationCode.paternalSister,
      (_SiblingKind.paternal, _TargetSex.unspecified) =>
        RelationCode.paternalSiblingUnspecified,
      (_SiblingKind.maternal, _TargetSex.male) => RelationCode.maternalBrother,
      (_SiblingKind.maternal, _TargetSex.female) => RelationCode.maternalSister,
      (_SiblingKind.maternal, _TargetSex.unspecified) =>
        RelationCode.maternalSiblingUnspecified,
      (_SiblingKind.unspecified, _) => null,
    };
  }

  /// Assesses one claim against the confirmed facts of [tree].
  ClaimAssessment assess({
    required FamilyTree tree,
    required RelationClaim claim,
  }) {
    final _RelationProfile profile = _profileForRelation(claim.relation);
    final Person? relative = tree.personById(claim.relativeId);
    bool conflict = _contradictsRecordedSex(profile, relative?.sex);
    conflict = conflict || _contradictsConfirmedFacts(tree, claim, profile);
    conflict = conflict || _contradictsOtherClaims(tree, claim, profile);
    RelationCode? supportingCode;

    if (profile.group == _ProfileGroup.sibling) {
      final RelationMeaning? derived = const SiblingRules().evaluate(
        tree: tree,
        centerId: claim.subjectId,
        targetId: claim.relativeId,
      );
      if (derived != null) {
        final _RelationProfile? derivedProfile = _profileForCode(derived.code);
        if (derivedProfile != null) {
          if (profile.siblingKind != _SiblingKind.unspecified &&
              derivedProfile.siblingKind != _SiblingKind.unspecified &&
              profile.siblingKind != derivedProfile.siblingKind) {
            conflict = true;
          }
          if (_isSatisfiedBy(profile, derivedProfile)) {
            supportingCode = derived.code;
          }
        }
      }
      if (profile.siblingKind != _SiblingKind.unspecified &&
          _siblingKindContradictsParents(tree, claim, profile.siblingKind)) {
        conflict = true;
      }
    } else {
      final List<RelationMeaning> derivedMeanings = const LineagePathRules()
          .evaluateAll(
            tree: tree,
            centerId: claim.subjectId,
            targetId: claim.relativeId,
          );
      for (final RelationMeaning meaning in derivedMeanings) {
        final _RelationProfile? derivedProfile = _profileForCode(meaning.code);
        if (derivedProfile != null && _isSatisfiedBy(profile, derivedProfile)) {
          supportingCode = meaning.code;
          break;
        }
      }
    }

    final ClaimStatus status;
    if (conflict) {
      status = ClaimStatus.underReview;
    } else if (supportingCode != null) {
      status = ClaimStatus.verified;
    } else if (claim.status == ClaimStatus.verified ||
        claim.status == ClaimStatus.needsConfirmation) {
      status = ClaimStatus.needsConfirmation;
    } else {
      status = ClaimStatus.declared;
    }

    return ClaimAssessment(
      claim: claim.copyWith(status: status),
      hasConflict: conflict,
      supportingCode: supportingCode,
    );
  }

  /// Recomputes the status of every claim of [tree] against its facts.
  List<RelationClaim> reconcile(FamilyTree tree) {
    return <RelationClaim>[
      for (final RelationClaim claim in tree.claims)
        assess(tree: tree, claim: claim).claim,
    ];
  }
}

enum _ProfileGroup { sibling, uncleAunt }

enum _SiblingKind { full, paternal, maternal, unspecified }

enum _TargetSex { male, female, unspecified }

class _RelationProfile {
  const _RelationProfile({
    required this.group,
    required this.targetSex,
    this.siblingKind = _SiblingKind.unspecified,
    this.paternalSide,
  });

  final _ProfileGroup group;
  final _SiblingKind siblingKind;
  final _TargetSex targetSex;
  final bool? paternalSide;
}

const _RelationProfile _siblingProfile = _RelationProfile(
  group: _ProfileGroup.sibling,
  targetSex: _TargetSex.unspecified,
);

_RelationProfile _profileForRelation(ClaimRelation relation) {
  return switch (relation) {
    ClaimRelation.fullBrother => _sibling(_SiblingKind.full, _TargetSex.male),
    ClaimRelation.fullSister => _sibling(_SiblingKind.full, _TargetSex.female),
    ClaimRelation.fullSiblingUnspecified => _sibling(
      _SiblingKind.full,
      _TargetSex.unspecified,
    ),
    ClaimRelation.paternalBrother => _sibling(
      _SiblingKind.paternal,
      _TargetSex.male,
    ),
    ClaimRelation.paternalSister => _sibling(
      _SiblingKind.paternal,
      _TargetSex.female,
    ),
    ClaimRelation.paternalSiblingUnspecified => _sibling(
      _SiblingKind.paternal,
      _TargetSex.unspecified,
    ),
    ClaimRelation.maternalBrother => _sibling(
      _SiblingKind.maternal,
      _TargetSex.male,
    ),
    ClaimRelation.maternalSister => _sibling(
      _SiblingKind.maternal,
      _TargetSex.female,
    ),
    ClaimRelation.maternalSiblingUnspecified => _sibling(
      _SiblingKind.maternal,
      _TargetSex.unspecified,
    ),
    ClaimRelation.brotherUnspecified => _sibling(
      _SiblingKind.unspecified,
      _TargetSex.male,
    ),
    ClaimRelation.sisterUnspecified => _sibling(
      _SiblingKind.unspecified,
      _TargetSex.female,
    ),
    ClaimRelation.siblingUnspecified => _siblingProfile,
    ClaimRelation.paternalUncle => _uncleAunt(
      paternal: true,
      sex: _TargetSex.male,
    ),
    ClaimRelation.paternalAunt => _uncleAunt(
      paternal: true,
      sex: _TargetSex.female,
    ),
    ClaimRelation.fatherSiblingUnspecified => _uncleAunt(
      paternal: true,
      sex: _TargetSex.unspecified,
    ),
    ClaimRelation.maternalUncle => _uncleAunt(
      paternal: false,
      sex: _TargetSex.male,
    ),
    ClaimRelation.maternalAunt => _uncleAunt(
      paternal: false,
      sex: _TargetSex.female,
    ),
    ClaimRelation.motherSiblingUnspecified => _uncleAunt(
      paternal: false,
      sex: _TargetSex.unspecified,
    ),
  };
}

_RelationProfile _sibling(_SiblingKind kind, _TargetSex sex) =>
    _RelationProfile(
      group: _ProfileGroup.sibling,
      siblingKind: kind,
      targetSex: sex,
    );

_RelationProfile _uncleAunt({
  required bool paternal,
  required _TargetSex sex,
}) => _RelationProfile(
  group: _ProfileGroup.uncleAunt,
  paternalSide: paternal,
  targetSex: sex,
);

_RelationProfile? _profileForCode(RelationCode code) {
  return switch (code) {
    RelationCode.fullBrother => _sibling(_SiblingKind.full, _TargetSex.male),
    RelationCode.fullSister => _sibling(_SiblingKind.full, _TargetSex.female),
    RelationCode.fullSiblingUnspecified => _sibling(
      _SiblingKind.full,
      _TargetSex.unspecified,
    ),
    RelationCode.paternalBrother => _sibling(
      _SiblingKind.paternal,
      _TargetSex.male,
    ),
    RelationCode.paternalSister => _sibling(
      _SiblingKind.paternal,
      _TargetSex.female,
    ),
    RelationCode.paternalSiblingUnspecified => _sibling(
      _SiblingKind.paternal,
      _TargetSex.unspecified,
    ),
    RelationCode.maternalBrother => _sibling(
      _SiblingKind.maternal,
      _TargetSex.male,
    ),
    RelationCode.maternalSister => _sibling(
      _SiblingKind.maternal,
      _TargetSex.female,
    ),
    RelationCode.maternalSiblingUnspecified => _sibling(
      _SiblingKind.maternal,
      _TargetSex.unspecified,
    ),
    RelationCode.brotherUnspecified => _sibling(
      _SiblingKind.unspecified,
      _TargetSex.male,
    ),
    RelationCode.sisterUnspecified => _sibling(
      _SiblingKind.unspecified,
      _TargetSex.female,
    ),
    RelationCode.siblingUnspecified => _siblingProfile,
    RelationCode.paternalUncle => _uncleAunt(
      paternal: true,
      sex: _TargetSex.male,
    ),
    RelationCode.paternalAunt => _uncleAunt(
      paternal: true,
      sex: _TargetSex.female,
    ),
    RelationCode.fatherSiblingUnspecified => _uncleAunt(
      paternal: true,
      sex: _TargetSex.unspecified,
    ),
    RelationCode.maternalUncle => _uncleAunt(
      paternal: false,
      sex: _TargetSex.male,
    ),
    RelationCode.maternalAunt => _uncleAunt(
      paternal: false,
      sex: _TargetSex.female,
    ),
    RelationCode.motherSiblingUnspecified => _uncleAunt(
      paternal: false,
      sex: _TargetSex.unspecified,
    ),
    _ => null,
  };
}

bool _isSatisfiedBy(_RelationProfile claim, _RelationProfile derived) {
  if (claim.group != derived.group) {
    return false;
  }
  if (claim.group == _ProfileGroup.sibling) {
    if (claim.siblingKind != _SiblingKind.unspecified &&
        claim.siblingKind != derived.siblingKind) {
      return false;
    }
  } else if (claim.paternalSide != derived.paternalSide) {
    return false;
  }
  if (claim.targetSex != _TargetSex.unspecified &&
      claim.targetSex != derived.targetSex) {
    return false;
  }
  return true;
}

bool _contradictsConfirmedFacts(
  FamilyTree tree,
  RelationClaim claim,
  _RelationProfile profile,
) {
  // A claim between a person and themselves is rejected earlier by the graph
  // validator; guard here as well.
  if (claim.subjectId == claim.relativeId) {
    return true;
  }
  final bool directLineage =
      tree
          .parentLinksOfChild(claim.subjectId)
          .any(
            (ParentLink link) =>
                link.establishesBiologicalLineage &&
                link.parentId == claim.relativeId,
          ) ||
      tree
          .parentLinksOfChild(claim.relativeId)
          .any(
            (ParentLink link) =>
                link.establishesBiologicalLineage &&
                link.parentId == claim.subjectId,
          );
  if (directLineage) {
    return true;
  }
  if (_isBiologicalAncestor(tree, claim.subjectId, claim.relativeId) ||
      _isBiologicalAncestor(tree, claim.relativeId, claim.subjectId)) {
    return true;
  }
  final bool hasRecordedUnion = tree.unions.any(
    (UnionPeriod union) =>
        union.involves(claim.subjectId) &&
        union.involves(claim.relativeId) &&
        union.state != UnionState.unknown,
  );
  if (hasRecordedUnion) {
    return true;
  }
  // A confirmed sibling cannot also be claimed as an uncle/aunt of the same
  // person, and a confirmed uncle/aunt with the opposite side or sex cannot
  // stand as the claimed relation.
  final RelationMeaning? sibling = const SiblingRules().evaluate(
    tree: tree,
    centerId: claim.subjectId,
    targetId: claim.relativeId,
  );
  if (sibling != null && profile.group == _ProfileGroup.uncleAunt) {
    return true;
  }
  if (profile.group == _ProfileGroup.uncleAunt) {
    final List<RelationMeaning> derived = const LineagePathRules().evaluateAll(
      tree: tree,
      centerId: claim.subjectId,
      targetId: claim.relativeId,
    );
    for (final RelationMeaning meaning in derived) {
      final _RelationProfile? derivedProfile = _profileForCode(meaning.code);
      if (derivedProfile != null &&
          derivedProfile.group == _ProfileGroup.uncleAunt &&
          !_isSatisfiedBy(profile, derivedProfile)) {
        return true;
      }
    }
  }
  return false;
}

bool _isBiologicalAncestor(
  FamilyTree tree,
  PersonId possibleAncestor,
  PersonId personId,
) {
  final Set<PersonId> visited = <PersonId>{personId};
  final List<PersonId> stack = <PersonId>[personId];
  while (stack.isNotEmpty) {
    final PersonId current = stack.removeLast();
    for (final ParentLink link in tree.parentLinksOfChild(current)) {
      if (!link.establishesBiologicalLineage) continue;
      final PersonId parentId = link.parentId;
      if (parentId == possibleAncestor) {
        return true;
      }
      if (visited.add(parentId)) {
        stack.add(parentId);
      }
    }
  }
  return false;
}

bool _contradictsOtherClaims(
  FamilyTree tree,
  RelationClaim claim,
  _RelationProfile profile,
) {
  for (final RelationClaim other in tree.claimsBetween(
    claim.subjectId,
    claim.relativeId,
  )) {
    if (other.id == claim.id) {
      continue;
    }
    final _RelationProfile otherProfile = _profileForRelation(other.relation);
    if (otherProfile.group != profile.group) {
      continue;
    }
    if (profile.group == _ProfileGroup.sibling) {
      final bool kindsConflict =
          profile.siblingKind != _SiblingKind.unspecified &&
          otherProfile.siblingKind != _SiblingKind.unspecified &&
          profile.siblingKind != otherProfile.siblingKind;
      final bool sexConflict =
          profile.targetSex != _TargetSex.unspecified &&
          otherProfile.targetSex != _TargetSex.unspecified &&
          profile.targetSex != otherProfile.targetSex;
      if (kindsConflict || sexConflict) {
        return true;
      }
    } else {
      final bool sideConflict =
          profile.paternalSide != otherProfile.paternalSide;
      final bool sexConflict =
          profile.targetSex != _TargetSex.unspecified &&
          otherProfile.targetSex != _TargetSex.unspecified &&
          profile.targetSex != otherProfile.targetSex;
      if (sideConflict || sexConflict) {
        return true;
      }
    }
  }
  return false;
}

bool _contradictsRecordedSex(_RelationProfile profile, PersonSex? sex) {
  if (sex == null) {
    return false;
  }
  return switch (profile.targetSex) {
    _TargetSex.male => sex == PersonSex.female,
    _TargetSex.female => sex == PersonSex.male,
    _TargetSex.unspecified => false,
  };
}

Map<ParentRole, PersonId> _confirmedParents(FamilyTree tree, PersonId child) {
  final Map<ParentRole, PersonId> parents = <ParentRole, PersonId>{};
  for (final ParentLink link in tree.parentLinksOfChild(child)) {
    if (link.establishesBiologicalLineage) {
      parents[link.role] = link.parentId;
    }
  }
  return parents;
}

bool _siblingKindContradictsParents(
  FamilyTree tree,
  RelationClaim claim,
  _SiblingKind kind,
) {
  final Map<ParentRole, PersonId> subjectParents = _confirmedParents(
    tree,
    claim.subjectId,
  );
  final Map<ParentRole, PersonId> targetParents = _confirmedParents(
    tree,
    claim.relativeId,
  );
  bool knownSame(ParentRole role) {
    final PersonId? first = subjectParents[role];
    final PersonId? second = targetParents[role];
    return first != null && second != null && first == second;
  }

  bool knownDifferent(ParentRole role) {
    final PersonId? first = subjectParents[role];
    final PersonId? second = targetParents[role];
    return first != null && second != null && first != second;
  }

  return switch (kind) {
    _SiblingKind.full =>
      knownDifferent(ParentRole.father) || knownDifferent(ParentRole.mother),
    _SiblingKind.paternal =>
      knownDifferent(ParentRole.father) || knownSame(ParentRole.mother),
    _SiblingKind.maternal =>
      knownDifferent(ParentRole.mother) || knownSame(ParentRole.father),
    _SiblingKind.unspecified => false,
  };
}
