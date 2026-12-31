import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/kinship/relation_code.dart';
import '../../domain/kinship/relation_evidence.dart';
import '../../domain/kinship/resolution/relation_explainer.dart';
import '../../l10n/app_localizations.dart';
import 'kinship_label.dart';
import 'kinship_lineage_phrase.dart';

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
    if (explanation.evidence is ClaimDerivedLineageEvidence) {
      return _labels.labelForProven(
        explanation.code,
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
    final int bridgeIndex = steps.indexWhere(
      (RelationExplanationStep step) =>
          step.kind == RelationExplanationStepKind.claimSibling,
    );
    if (bridgeIndex >= 0) {
      return _labelForBridgePath(steps, bridgeIndex, tree);
    }
    int index = 0;
    List<_Phrase> phrases = <_Phrase>[];
    if (_isLineageStep(steps.first)) {
      final int prefixEnd = _lineagePrefixEnd(steps);
      if (prefixEnd > 0) {
        final KinshipLineagePhrase lineage = _composeLineagePhrase(
          steps.sublist(0, prefixEnd),
          tree,
        );
        phrases = <_Phrase>[
          for (final KinshipLineagePhraseForm form in lineage.forms)
            _Phrase(form.nominative, form.genitive),
        ];
        index = prefixEnd;
      }
    }
    while (index < steps.length) {
      final RelationExplanationStep step = steps[index];
      if (phrases.isEmpty) {
        phrases = <_Phrase>[_firstStepLabel(step, tree)];
      } else {
        phrases = <_Phrase>[
          for (final _Phrase phrase in phrases) _appendStep(phrase, step, tree),
        ];
      }
      index++;
    }
    if (phrases.isEmpty) {
      return localizations.relationUndetermined;
    }
    return phrases
        .map((_Phrase phrase) => phrase.nominative)
        .join(localizations.kinshipAlternativesSeparator);
  }

  String _labelForBridgePath(
    List<RelationExplanationStep> steps,
    int bridgeIndex,
    FamilyTree tree,
  ) {
    if (steps
            .where(
              (RelationExplanationStep step) =>
                  step.kind == RelationExplanationStepKind.claimSibling,
            )
            .length !=
        1) {
      return localizations.relationUndetermined;
    }
    final RelationExplanationStep bridge = steps[bridgeIndex];
    final List<LineageStep> ascendingSteps = <LineageStep>[];
    for (int index = 0; index < bridgeIndex; index++) {
      final RelationExplanationStep step = steps[index];
      final ParentLink? link = step.parentLink;
      if (step.kind != RelationExplanationStepKind.toParent || link == null) {
        return localizations.relationUndetermined;
      }
      ascendingSteps.add(
        LineageStep(link: link, direction: LineageStepDirection.toParent),
      );
    }
    final List<LineageStep> descendingSteps = <LineageStep>[];
    for (int index = bridgeIndex + 1; index < steps.length; index++) {
      final RelationExplanationStep step = steps[index];
      final ParentLink? link = step.parentLink;
      if (step.kind != RelationExplanationStepKind.toChild || link == null) {
        return localizations.relationUndetermined;
      }
      descendingSteps.add(
        LineageStep(link: link, direction: LineageStepDirection.toChild),
      );
    }
    return composeKinshipBridgeLineagePhrase(
      ascendingSteps: ascendingSteps,
      bridgeFromPersonId: bridge.fromPersonId,
      bridgeToPersonId: bridge.toPersonId,
      descendingSteps: descendingSteps,
      tree: tree,
      localizations: localizations,
      labelForCode: _labels.labelForCode,
    ).nominative;
  }

  KinshipLineagePhrase _composeLineagePhrase(
    List<RelationExplanationStep> steps,
    FamilyTree tree,
  ) {
    final List<LineageStep> lineageSteps = <LineageStep>[];
    for (final RelationExplanationStep step in steps) {
      final ParentLink? link = step.parentLink;
      if (link == null) {
        return KinshipLineagePhrase(<KinshipLineagePhraseForm>[
          KinshipLineagePhraseForm.same(localizations.relationUndetermined),
        ], localizations.kinshipAlternativesSeparator);
      }
      lineageSteps.add(
        LineageStep(
          link: link,
          direction: step.kind == RelationExplanationStepKind.toParent
              ? LineageStepDirection.toParent
              : LineageStepDirection.toChild,
        ),
      );
    }
    return composeKinshipLineagePhrase(
      steps: lineageSteps,
      tree: tree,
      localizations: localizations,
      labelForCode: _labels.labelForCode,
    );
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
      case RelationExplanationStepKind.claimSibling:
        return _Phrase.same(localizations.relationUndetermined);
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
      case RelationExplanationStepKind.claimSibling:
        return _Phrase.same(localizations.relationUndetermined);
    }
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
