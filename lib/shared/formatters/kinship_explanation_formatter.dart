import '../../domain/family/claim.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/kinship/relation_code.dart';
import '../../domain/kinship/relation_evidence.dart';
import '../../domain/kinship/relation_meaning.dart';
import '../../domain/kinship/resolution/relation_explainer.dart';
import '../../l10n/app_localizations.dart';
import 'kinship_label.dart';

/// Renders one documented relation explanation as a named, role-by-role path.
///
/// Every step is expressed relative to the previous person: the first step
/// uses first-person dictionary wording from the center's perspective, and
/// later steps use a third-person role that agrees with the previous person's
/// recorded sex when it is known. A declaration-only explanation never gets a
/// fabricated path; it keeps the explicit declaration notice instead.
class KinshipExplanationFormatter {
  const KinshipExplanationFormatter(this.localizations);

  final AppLocalizations localizations;

  /// Formats [explanation] as `steps. So target relation.` using names and
  /// roles from [tree]. Missing people or missing roles fall back to the
  /// explicit undetermined wording rather than guessing.
  String describe(RelationExplanation explanation, FamilyTree tree) {
    if (explanation.isClaimOnly) {
      return localizations.relationDeclaredOnlyNotice;
    }
    if (explanation.steps.isEmpty) {
      return localizations.relationUndetermined;
    }
    final Person? target = tree.personById(explanation.targetId);
    if (target == null || target.displayName.trim().isEmpty) {
      return localizations.relationUndetermined;
    }
    final List<String> segments = <String>[];
    PersonId? previousId;
    final bool isComposed = explanation.code == RelationCode.composedPath;
    for (int index = 0; index < explanation.steps.length; index++) {
      final RelationExplanationStep step = explanation.steps[index];
      if (step.kind == RelationExplanationStepKind.claimSibling) {
        final String? first = _displayNameOf(step.fromPersonId, tree);
        final String? second = _displayNameOf(step.toPersonId, tree);
        if (first == null || second == null) {
          return localizations.relationUndetermined;
        }
        segments.add(_claimSiblingStepText(step, first, second));
        previousId = step.toPersonId;
        continue;
      }
      final Person? next = tree.personById(step.toPersonId);
      if (next == null || next.displayName.trim().isEmpty) {
        return localizations.relationUndetermined;
      }
      final String role;
      if (index == 0) {
        role = _centerStepRole(step, tree);
      } else {
        final Person? pivot =
            tree.personById(previousId ?? step.fromPersonId) ??
            tree.personById(step.fromPersonId);
        role = _relativeStepRole(
          step,
          pivot,
          tree,
          includeSiblingKind: isComposed,
        );
      }
      if (role.isEmpty) {
        return localizations.relationUndetermined;
      }
      segments.add('$role ${next.displayName}');
      previousId = step.toPersonId;
    }
    final String relationLabel = KinshipLabelFormatter(localizations)
        .labelForProven(explanation.code, explanation.evidence, tree: tree);
    final String stepsText = segments.join(
      '${localizations.relationExplanationListSeparator} ',
    );
    final String sentence = localizations.relationExplanationSentence(
      stepsText,
      target.displayName,
      isComposed ? relationLabel : _embedRelationLabel(relationLabel),
    );
    final String? reason = _unspecifiedSiblingTypeReason(
      code: explanation.code,
      evidence: explanation.evidence,
    );
    return reason == null ? sentence : '$sentence $reason';
  }

  /// Explains why a generic brother/sister meaning has no named type.
  ///
  /// Returns `null` for every named or specific relation, so fixed full,
  /// paternal and maternal sibling labels never receive this note. The panel
  /// also uses this helper for declaration-only general sibling claims, which
  /// bypass [describe].
  String? unspecifiedSiblingTypeReason(RelationMeaning meaning) =>
      _unspecifiedSiblingTypeReason(
        code: meaning.code,
        evidence: meaning.evidence,
      );

  String? _unspecifiedSiblingTypeReason({
    required RelationCode code,
    required RelationEvidence? evidence,
  }) {
    final bool isGenericSibling =
        code == RelationCode.brotherUnspecified ||
        code == RelationCode.sisterUnspecified ||
        code == RelationCode.siblingUnspecified;
    if (!isGenericSibling) {
      return null;
    }
    if (evidence is SiblingEvidence) {
      final Set<PersonId> shared = evidence.sharedParentIds.toSet();
      bool sharesRole(ParentRole role) {
        final bool centerHas = evidence.centerParentLinks.any(
          (ParentLink link) =>
              link.role == role && shared.contains(link.parentId),
        );
        final bool targetHas = evidence.targetParentLinks.any(
          (ParentLink link) =>
              link.role == role && shared.contains(link.parentId),
        );
        return centerHas && targetHas;
      }

      final bool sharedFather = sharesRole(ParentRole.father);
      final bool sharedMother = sharesRole(ParentRole.mother);
      if (sharedFather && !sharedMother) {
        return localizations.siblingTypeUnspecifiedMissingMother;
      }
      if (sharedMother && !sharedFather) {
        return localizations.siblingTypeUnspecifiedMissingFather;
      }
      return localizations.siblingTypeUnspecifiedInsufficientData;
    }
    if (evidence is ClaimEvidence) {
      final ClaimRelation relation = evidence.claim.relation;
      if (relation == ClaimRelation.brotherUnspecified ||
          relation == ClaimRelation.sisterUnspecified ||
          relation == ClaimRelation.siblingUnspecified) {
        return localizations.siblingTypeUnspecifiedGeneralClaim;
      }
      return localizations.siblingTypeUnspecifiedInsufficientData;
    }
    return localizations.siblingTypeUnspecifiedInsufficientData;
  }

  String? _displayNameOf(PersonId personId, FamilyTree tree) {
    final Person? person = tree.personById(personId);
    if (person == null || person.displayName.trim().isEmpty) {
      return null;
    }
    return person.displayName;
  }

  String _claimSiblingStepText(
    RelationExplanationStep step,
    String first,
    String second,
  ) {
    final SiblingKind kind =
        step.siblingEvidence?.kind ?? SiblingKind.unspecified;
    return switch (kind) {
      SiblingKind.full => localizations.claimSiblingStepFull(first, second),
      SiblingKind.paternal => localizations.claimSiblingStepPaternal(
        first,
        second,
      ),
      SiblingKind.maternal => localizations.claimSiblingStepMaternal(
        first,
        second,
      ),
      SiblingKind.unspecified => localizations.claimSiblingStepUnspecified(
        first,
        second,
      ),
    };
  }

  String _embedRelationLabel(String label) {
    if (!localizations.localeName.startsWith('en') || label.isEmpty) {
      return label;
    }
    return '${label[0].toLowerCase()}${label.substring(1)}';
  }

  String _centerStepRole(RelationExplanationStep step, FamilyTree tree) {
    final KinshipLabelFormatter labels = KinshipLabelFormatter(localizations);
    switch (step.kind) {
      case RelationExplanationStepKind.toParent:
        final ParentRole? role = step.parentLink?.role;
        if (role == ParentRole.father) {
          return labels.labelForCode(RelationCode.father);
        }
        if (role == ParentRole.mother) {
          return labels.labelForCode(RelationCode.mother);
        }
        return '';
      case RelationExplanationStepKind.toChild:
        return labels.labelForCode(switch (_stepChildSex(step, tree)) {
          PersonSex.male => RelationCode.son,
          PersonSex.female => RelationCode.daughter,
          null => RelationCode.childUnspecified,
        });
      case RelationExplanationStepKind.spouse:
        return labels.labelForCode(switch (_stepTargetSex(step, tree)) {
          PersonSex.male => RelationCode.husband,
          PersonSex.female => RelationCode.wife,
          null => RelationCode.spouseUnspecified,
        });
      case RelationExplanationStepKind.sibling:
        final PersonSex? sex = _stepTargetSex(step, tree);
        final SiblingKind? kind = step.siblingEvidence?.kind;
        if (kind == null) {
          return switch (sex) {
            PersonSex.male => localizations.relationSiblingPlainMale,
            PersonSex.female => localizations.relationSiblingPlainFemale,
            null => localizations.relationSiblingPlainUnspecified,
          };
        }
        return labels.labelForCode(_siblingCode(sex, kind));
      case RelationExplanationStepKind.claimSibling:
        return '';
    }
  }

  String _relativeStepRole(
    RelationExplanationStep step,
    Person? pivot,
    FamilyTree tree, {
    bool includeSiblingKind = false,
  }) {
    final PersonSex? pivotSex = pivot?.sex;
    final String pivotName = pivot?.displayName ?? '';
    switch (step.kind) {
      case RelationExplanationStepKind.toParent:
        final ParentRole? role = step.parentLink?.role;
        if (role == ParentRole.father) {
          if (pivotSex == PersonSex.male) {
            return localizations.explainFatherHis;
          }
          if (pivotSex == PersonSex.female) {
            return localizations.explainFatherHer;
          }
          return _personOf(localizations.explainFatherOf, pivotName);
        }
        if (role == ParentRole.mother) {
          if (pivotSex == PersonSex.male) {
            return localizations.explainMotherHis;
          }
          if (pivotSex == PersonSex.female) {
            return localizations.explainMotherHer;
          }
          return _personOf(localizations.explainMotherOf, pivotName);
        }
        return '';
      case RelationExplanationStepKind.toChild:
        switch (_stepChildSex(step, tree)) {
          case PersonSex.male:
            if (pivotSex == PersonSex.male) {
              return localizations.explainSonHis;
            }
            if (pivotSex == PersonSex.female) {
              return localizations.explainSonHer;
            }
            return _personOf(localizations.explainSonOf, pivotName);
          case PersonSex.female:
            if (pivotSex == PersonSex.male) {
              return localizations.explainDaughterHis;
            }
            if (pivotSex == PersonSex.female) {
              return localizations.explainDaughterHer;
            }
            return _personOf(localizations.explainDaughterOf, pivotName);
          case null:
            if (pivotSex == PersonSex.male) {
              return localizations.explainChildHis;
            }
            if (pivotSex == PersonSex.female) {
              return localizations.explainChildHer;
            }
            return _personOf(localizations.explainChildOf, pivotName);
        }
      case RelationExplanationStepKind.spouse:
        switch (_stepTargetSex(step, tree)) {
          case PersonSex.male:
            if (pivotSex == PersonSex.female) {
              return localizations.explainHusbandHer;
            }
            return _personOf(localizations.explainHusbandOf, pivotName);
          case PersonSex.female:
            if (pivotSex == PersonSex.male) {
              return localizations.explainWifeHis;
            }
            return _personOf(localizations.explainWifeOf, pivotName);
          case null:
            if (pivotSex == PersonSex.male) {
              return localizations.explainSpouseHis;
            }
            if (pivotSex == PersonSex.female) {
              return localizations.explainSpouseHer;
            }
            return _personOf(localizations.explainSpouseOf, pivotName);
        }
      case RelationExplanationStepKind.sibling:
        final PersonSex? targetSex = _stepTargetSex(step, tree);
        final String base = switch (targetSex) {
          PersonSex.male =>
            pivotSex == PersonSex.male
                ? localizations.explainBrotherHis
                : pivotSex == PersonSex.female
                ? localizations.explainBrotherHer
                : _personOf(localizations.explainBrotherOf, pivotName),
          PersonSex.female =>
            pivotSex == PersonSex.male
                ? localizations.explainSisterHis
                : pivotSex == PersonSex.female
                ? localizations.explainSisterHer
                : _personOf(localizations.explainSisterOf, pivotName),
          null =>
            pivotSex == PersonSex.male
                ? localizations.explainSiblingHis
                : pivotSex == PersonSex.female
                ? localizations.explainSiblingHer
                : _personOf(localizations.explainSiblingOf, pivotName),
        };
        if (!includeSiblingKind || base.isEmpty) {
          return base;
        }
        final SiblingKind? kind = step.siblingEvidence?.kind;
        if (kind == null || kind == SiblingKind.unspecified) {
          return base;
        }
        final String kindLabel = switch (kind) {
          SiblingKind.full => switch (targetSex) {
            PersonSex.male => localizations.siblingKindFullMale,
            PersonSex.female => localizations.siblingKindFullFemale,
            null => localizations.siblingKindFullUnspecified,
          },
          SiblingKind.paternal => localizations.siblingKindPaternal,
          SiblingKind.maternal => localizations.siblingKindMaternal,
          SiblingKind.unspecified => '',
        };
        if (kindLabel.isEmpty) {
          return base;
        }
        return '$base${localizations.relativeSiblingKindSuffix(kindLabel)}';
      case RelationExplanationStepKind.claimSibling:
        return '';
    }
  }

  String _personOf(String Function(String of) template, String pivotName) {
    if (pivotName.trim().isEmpty) {
      return '';
    }
    return template(pivotName);
  }

  PersonSex? _stepTargetSex(RelationExplanationStep step, FamilyTree tree) =>
      tree.personById(step.toPersonId)?.sex;

  PersonSex? _stepChildSex(RelationExplanationStep step, FamilyTree tree) {
    final PersonId childId = step.parentLink?.childId ?? step.toPersonId;
    return tree.personById(childId)?.sex;
  }

  RelationCode _siblingCode(PersonSex? sex, SiblingKind kind) => switch (kind) {
    SiblingKind.full => switch (sex) {
      PersonSex.male => RelationCode.fullBrother,
      PersonSex.female => RelationCode.fullSister,
      null => RelationCode.fullSiblingUnspecified,
    },
    SiblingKind.paternal => switch (sex) {
      PersonSex.male => RelationCode.paternalBrother,
      PersonSex.female => RelationCode.paternalSister,
      null => RelationCode.paternalSiblingUnspecified,
    },
    SiblingKind.maternal => switch (sex) {
      PersonSex.male => RelationCode.maternalBrother,
      PersonSex.female => RelationCode.maternalSister,
      null => RelationCode.maternalSiblingUnspecified,
    },
    SiblingKind.unspecified => switch (sex) {
      PersonSex.male => RelationCode.brotherUnspecified,
      PersonSex.female => RelationCode.sisterUnspecified,
      null => RelationCode.siblingUnspecified,
    },
  };
}
