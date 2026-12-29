import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/kinship/relation_code.dart';
import '../../domain/kinship/relation_evidence.dart';
import '../../domain/kinship/resolution/relation_explainer.dart';
import '../../l10n/app_localizations.dart';
import 'kinship_label.dart';

/// A composed phrase kept in nominative and genitive forms.
///
/// First-person Arabic phrases such as `أبي` and `أخي` do not change when
/// nested, while constructs such as `أبو زوجتي` become `أبي زوجتي` inside a
/// following genitive. Keeping both forms avoids ungrammatical chains.
class _Phrase {
  const _Phrase(this.nominative, this.genitive);

  const _Phrase.same(String text) : nominative = text, genitive = text;

  final String nominative;
  final String genitive;
}

/// Composes Arabic or English kinship phrases from documented role paths.
///
/// The formatter never invents missing people or evidence. It renders the
/// exact parent/child/sibling/spouse roles already present in a domain
/// [RelationExplanation] or [RelationExplanationStep] list. Compact dictionary
/// wording is used for the direct, ancestor, descendant, sibling, uncle/aunt
/// and cousin shapes; further compositions keep the documented role chain
/// (for example `زوجة عمي`, `ابن عم أبي`, `أبو زوجتي`, `ابن زوجتي`).
class KinshipPathLabelFormatter {
  KinshipPathLabelFormatter(this.localizations)
    : _labels = KinshipLabelFormatter(localizations);

  final AppLocalizations localizations;
  final KinshipLabelFormatter _labels;

  /// Formats the explanation of one meaning from the center's perspective.
  ///
  /// A declaration-only meaning has no traced path, so the explicit fallback
  /// notice is returned instead of a fabricated chain. Empty steps fall back to
  /// the undetermined label.
  String labelForExplanation(RelationExplanation explanation, FamilyTree tree) {
    if (explanation.isClaimOnly) {
      return localizations.relationDeclaredOnlyNotice;
    }
    if (explanation.evidence is ComposedPathEvidence) {
      return _labels.labelForProven(
        RelationCode.composedPath,
        explanation.evidence,
        tree: tree,
      );
    }
    if (explanation.steps.isEmpty) {
      return localizations.relationUndetermined;
    }
    return labelForPath(explanation.steps, tree);
  }

  /// Composes a phrase from ordered role steps starting at the center.
  String labelForPath(List<RelationExplanationStep> steps, FamilyTree tree) {
    if (steps.isEmpty) {
      return localizations.relationUndetermined;
    }
    int index = 0;
    _Phrase? phrase;
    if (_isLineageStep(steps.first)) {
      final int prefixEnd = _lineagePrefixEnd(steps);
      if (prefixEnd > 0) {
        phrase = _composeLineage(steps.sublist(0, prefixEnd), tree);
        index = prefixEnd;
      }
    }
    while (index < steps.length) {
      final RelationExplanationStep step = steps[index];
      if (phrase == null) {
        phrase = _firstStepLabel(step, tree);
      } else {
        phrase = _appendStep(phrase, step, tree);
      }
      index++;
    }
    return phrase?.nominative ?? localizations.relationUndetermined;
  }

  bool _isLineageStep(RelationExplanationStep step) =>
      step.kind == RelationExplanationStepKind.toParent ||
      step.kind == RelationExplanationStepKind.toChild;

  int _lineagePrefixEnd(List<RelationExplanationStep> steps) {
    if (steps.isEmpty || !_isLineageStep(steps.first)) {
      return 0;
    }
    int index = 0;
    while (index < steps.length &&
        steps[index].kind == RelationExplanationStepKind.toParent) {
      index++;
    }
    while (index < steps.length &&
        steps[index].kind == RelationExplanationStepKind.toChild) {
      index++;
    }
    return index;
  }

  _Phrase _firstStepLabel(RelationExplanationStep step, FamilyTree tree) {
    switch (step.kind) {
      case RelationExplanationStepKind.toParent:
        final ParentRole? role = step.parentLink?.role;
        if (role == ParentRole.father) {
          return _Phrase.same(_labels.labelForCode(RelationCode.father));
        }
        if (role == ParentRole.mother) {
          return _Phrase.same(_labels.labelForCode(RelationCode.mother));
        }
        return _Phrase.same(localizations.relationUndetermined);
      case RelationExplanationStepKind.toChild:
        return _firstChildLabel(_sexOfStepChild(step, tree));
      case RelationExplanationStepKind.spouse:
        final PersonSex? sex = tree.personById(step.toPersonId)?.sex;
        return _Phrase.same(switch (sex) {
          PersonSex.male => _labels.labelForCode(RelationCode.husband),
          PersonSex.female => _labels.labelForCode(RelationCode.wife),
          null => _labels.labelForCode(RelationCode.spouseUnspecified),
        });
      case RelationExplanationStepKind.sibling:
        final PersonSex? sex = tree.personById(step.toPersonId)?.sex;
        final SiblingKind? kind = step.siblingEvidence?.kind;
        return _Phrase.same(_siblingPhrase(sex, kind));
    }
  }

  _Phrase _appendStep(
    _Phrase phrase,
    RelationExplanationStep step,
    FamilyTree tree,
  ) {
    switch (step.kind) {
      case RelationExplanationStepKind.toParent:
        final ParentRole? role = step.parentLink?.role;
        if (role == ParentRole.father) {
          return _fatherOf(_of(phrase));
        }
        if (role == ParentRole.mother) {
          return _Phrase.same(localizations.pathMotherOf(_of(phrase)));
        }
        return _Phrase.same(localizations.pathParentOfUnspecified(_of(phrase)));
      case RelationExplanationStepKind.toChild:
        return _childOf(_of(phrase), _sexOfStepChild(step, tree));
      case RelationExplanationStepKind.spouse:
        final PersonSex? sex = tree.personById(step.toPersonId)?.sex;
        return _Phrase.same(switch (sex) {
          PersonSex.male => localizations.pathHusbandOf(_of(phrase)),
          PersonSex.female => localizations.pathWifeOf(_of(phrase)),
          null => localizations.pathSpouseOfUnspecified(_of(phrase)),
        });
      case RelationExplanationStepKind.sibling:
        final PersonSex? sex = tree.personById(step.toPersonId)?.sex;
        if (sex == PersonSex.male) {
          return _Phrase(
            localizations.pathBrotherOf(_of(phrase)),
            localizations.pathBrotherGenitiveOf(_of(phrase)),
          );
        }
        if (sex == PersonSex.female) {
          return _Phrase.same(localizations.pathSisterOf(_of(phrase)));
        }
        return _Phrase.same(
          localizations.pathSiblingOfUnspecified(_of(phrase)),
        );
    }
  }

  _Phrase _composeLineage(
    List<RelationExplanationStep> steps,
    FamilyTree tree,
  ) {
    int ascent = 0;
    while (ascent < steps.length &&
        steps[ascent].kind == RelationExplanationStepKind.toParent) {
      ascent++;
    }
    final int descent = steps.length - ascent;
    if (ascent == 0) {
      return _composeDescendant(steps, tree);
    }
    if (descent == 0) {
      return _composeAncestor(steps, tree);
    }
    if (ascent == 1 && descent == 1) {
      return _phraseOf(_plainSibling(_sexOfStepChild(steps[1], tree)));
    }
    if (ascent == 1) {
      _Phrase phrase = _phraseOf(
        _plainSibling(_sexOfStepChild(steps[1], tree)),
      );
      for (int index = 2; index < steps.length; index++) {
        phrase = _childOf(_of(phrase), _sexOfStepChild(steps[index], tree));
      }
      return phrase;
    }
    if (ascent == 2) {
      final ParentRole? parentRole = steps[0].parentLink?.role;
      _Phrase phrase = _phraseOf(
        _uncleOrAuntLabel(parentRole, _sexOfStepChild(steps[2], tree)),
      );
      for (int index = 3; index < steps.length; index++) {
        phrase = _childOf(_of(phrase), _sexOfStepChild(steps[index], tree));
      }
      return phrase;
    }
    final _Phrase parentPhrase = _composeAncestor(
      steps.sublist(0, ascent - 2),
      tree,
    );
    final ParentRole? branchParentRole = steps[ascent - 2].parentLink?.role;
    final PersonSex? branchSex = _sexOfStepChild(steps[ascent], tree);
    _Phrase phrase = _phraseOf(
      _greatUncleOrAuntLabel(branchParentRole, branchSex, _of(parentPhrase)),
    );
    for (int index = ascent + 1; index < steps.length; index++) {
      phrase = _childOf(_of(phrase), _sexOfStepChild(steps[index], tree));
    }
    return phrase;
  }

  _Phrase _composeDescendant(
    List<RelationExplanationStep> steps,
    FamilyTree tree,
  ) {
    if (steps.length == 1) {
      return _firstChildLabel(_sexOfStepChild(steps.first, tree));
    }
    final PersonSex? firstChildSex = _sexOfStepChild(steps[0], tree);
    final PersonSex? targetSex = _sexOfStepChild(steps[1], tree);
    _Phrase phrase = _phraseOf(
      _labels.labelForCode(_descendantCode(firstChildSex, targetSex)),
    );
    for (int index = 2; index < steps.length; index++) {
      phrase = _childOf(_of(phrase), _sexOfStepChild(steps[index], tree));
    }
    return phrase;
  }

  _Phrase _composeAncestor(
    List<RelationExplanationStep> steps,
    FamilyTree tree,
  ) {
    final int length = steps.length;
    if (length == 1) {
      final ParentRole? role = steps[0].parentLink?.role;
      if (role == ParentRole.father) {
        return _phraseOf(_labels.labelForCode(RelationCode.father));
      }
      if (role == ParentRole.mother) {
        return _phraseOf(_labels.labelForCode(RelationCode.mother));
      }
      return _phraseOf(localizations.relationUndetermined);
    }
    if (length == 2) {
      final ParentRole? side = steps[0].parentLink?.role;
      final ParentRole? targetRole = steps[1].parentLink?.role;
      if (side == null || targetRole == null) {
        return _phraseOf(localizations.relationUndetermined);
      }
      return _phraseOf(
        _labels.labelForCode(_grandparentCode(side, targetRole)),
      );
    }
    if (length == 3) {
      final ParentRole? side = steps[0].parentLink?.role;
      final ParentRole? targetRole = steps[2].parentLink?.role;
      if (side == null || targetRole == null) {
        return _phraseOf(localizations.relationUndetermined);
      }
      return _phraseOf(
        _labels.labelForCode(_greatGrandparentCode(side, targetRole)),
      );
    }
    final _Phrase prefix = _composeAncestor(steps.sublist(0, length - 1), tree);
    final ParentRole? lastRole = steps.last.parentLink?.role;
    if (lastRole == ParentRole.father) {
      return _fatherOf(_of(prefix));
    }
    if (lastRole == ParentRole.mother) {
      return _Phrase.same(localizations.pathMotherOf(_of(prefix)));
    }
    return _Phrase.same(localizations.pathParentOfUnspecified(_of(prefix)));
  }

  RelationCode _descendantCode(PersonSex? firstChildSex, PersonSex? targetSex) {
    if (firstChildSex == PersonSex.male) {
      return switch (targetSex) {
        PersonSex.male => RelationCode.sonsSon,
        PersonSex.female => RelationCode.sonsDaughter,
        null => RelationCode.sonsChildUnspecified,
      };
    }
    if (firstChildSex == PersonSex.female) {
      return switch (targetSex) {
        PersonSex.male => RelationCode.daughtersSon,
        PersonSex.female => RelationCode.daughtersDaughter,
        null => RelationCode.daughtersChildUnspecified,
      };
    }
    return switch (targetSex) {
      PersonSex.male => RelationCode.grandson,
      PersonSex.female => RelationCode.granddaughter,
      null => RelationCode.grandchildUnspecified,
    };
  }

  RelationCode _grandparentCode(ParentRole side, ParentRole targetRole) {
    if (side == ParentRole.father) {
      return targetRole == ParentRole.father
          ? RelationCode.paternalGrandfather
          : RelationCode.paternalGrandmother;
    }
    return targetRole == ParentRole.father
        ? RelationCode.maternalGrandfather
        : RelationCode.maternalGrandmother;
  }

  RelationCode _greatGrandparentCode(ParentRole side, ParentRole targetRole) {
    if (side == ParentRole.father) {
      return targetRole == ParentRole.father
          ? RelationCode.paternalGreatGrandfather
          : RelationCode.paternalGreatGrandmother;
    }
    return targetRole == ParentRole.father
        ? RelationCode.maternalGreatGrandfather
        : RelationCode.maternalGreatGrandmother;
  }

  String _uncleOrAuntLabel(ParentRole? parentRole, PersonSex? branchSex) {
    if (parentRole == ParentRole.father) {
      return _labels.labelForCode(switch (branchSex) {
        PersonSex.male => RelationCode.paternalUncle,
        PersonSex.female => RelationCode.paternalAunt,
        null => RelationCode.fatherSiblingUnspecified,
      });
    }
    if (parentRole == ParentRole.mother) {
      return _labels.labelForCode(switch (branchSex) {
        PersonSex.male => RelationCode.maternalUncle,
        PersonSex.female => RelationCode.maternalAunt,
        null => RelationCode.motherSiblingUnspecified,
      });
    }
    return localizations.relationUndetermined;
  }

  String _greatUncleOrAuntLabel(
    ParentRole? branchParentRole,
    PersonSex? branchSex,
    String parentPhrase,
  ) {
    if (branchParentRole == ParentRole.father) {
      return switch (branchSex) {
        PersonSex.male => localizations.pathPaternalUncleOf(parentPhrase),
        PersonSex.female => localizations.pathPaternalAuntOf(parentPhrase),
        null => localizations.pathPaternalSiblingOfUnspecified(parentPhrase),
      };
    }
    if (branchParentRole == ParentRole.mother) {
      return switch (branchSex) {
        PersonSex.male => localizations.pathMaternalUncleOf(parentPhrase),
        PersonSex.female => localizations.pathMaternalAuntOf(parentPhrase),
        null => localizations.pathMaternalSiblingOfUnspecified(parentPhrase),
      };
    }
    return localizations.relationUndetermined;
  }

  _Phrase _phraseOf(String text) => _Phrase.same(text);

  String _of(_Phrase phrase) {
    final String value = phrase.genitive;
    if (value.isEmpty || !localizations.localeName.startsWith('en')) {
      return value;
    }
    return '${value[0].toLowerCase()}${value.substring(1)}';
  }

  _Phrase _fatherOf(String phrase) => _Phrase(
    localizations.pathFatherOf(phrase),
    localizations.pathFatherGenitiveOf(phrase),
  );

  _Phrase _firstChildLabel(PersonSex? sex) => _phraseOf(
    _labels.labelForCode(switch (sex) {
      PersonSex.male => RelationCode.son,
      PersonSex.female => RelationCode.daughter,
      null => RelationCode.childUnspecified,
    }),
  );

  _Phrase _childOf(String phrase, PersonSex? sex) => _phraseOf(switch (sex) {
    PersonSex.male => localizations.pathSonOf(phrase),
    PersonSex.female => localizations.pathDaughterOf(phrase),
    null => localizations.pathChildOfUnspecified(phrase),
  });

  String _plainSibling(PersonSex? sex) => switch (sex) {
    PersonSex.male => localizations.relationSiblingPlainMale,
    PersonSex.female => localizations.relationSiblingPlainFemale,
    null => localizations.relationSiblingPlainUnspecified,
  };

  String _siblingPhrase(PersonSex? sex, SiblingKind? kind) {
    if (kind == null) {
      return _plainSibling(sex);
    }
    final RelationCode code = switch (kind) {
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
    return _labels.labelForCode(code);
  }

  PersonSex? _sexOfStepChild(RelationExplanationStep step, FamilyTree tree) {
    final childId = step.parentLink?.childId ?? step.toPersonId;
    return tree.personById(childId)?.sex;
  }
}
