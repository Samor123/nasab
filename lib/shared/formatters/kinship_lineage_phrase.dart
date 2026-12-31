import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/kinship/relation_code.dart';
import '../../domain/kinship/relation_evidence.dart';
import '../../l10n/app_localizations.dart';

/// One nominative/genitive wording of a lineage phrase.
class KinshipLineagePhraseForm {
  const KinshipLineagePhraseForm(this.nominative, this.genitive);

  const KinshipLineagePhraseForm.same(String text)
    : nominative = text,
      genitive = text;

  final String nominative;
  final String genitive;
}

/// A lineage phrase that may carry several explicit alternatives for unknown
/// sex instead of attaching a child word ambiguously to one combined phrase.
class KinshipLineagePhrase {
  KinshipLineagePhrase(Iterable<KinshipLineagePhraseForm> forms, this.separator)
    : forms = List<KinshipLineagePhraseForm>.unmodifiable(forms);

  final List<KinshipLineagePhraseForm> forms;
  final String separator;

  String get nominative => forms
      .map((KinshipLineagePhraseForm form) => form.nominative)
      .join(separator);

  String get genitive => forms
      .map((KinshipLineagePhraseForm form) => form.genitive)
      .join(separator);
}

/// Composes a kinship phrase from a confirmed [LineagePathEvidence] chain.
///
/// This is the single lineage-phrase composer shared by the card label
/// formatter and the role-by-role path formatter. It never invents a link or
/// guesses a sex: unknown branch, intermediate or target sexes expand into
/// explicit alternatives joined by [AppLocalizations.kinshipAlternativesSeparator]
/// before any child word is attached.
KinshipLineagePhrase composeKinshipLineagePhrase({
  required List<LineageStep> steps,
  required FamilyTree? tree,
  required AppLocalizations localizations,
  required String Function(RelationCode code) labelForCode,
  PersonSex? targetSexOverride,
}) {
  final _LineagePhraseComposer composer = _LineagePhraseComposer(
    tree: tree,
    localizations: localizations,
    labelForCode: labelForCode,
    targetSexOverride: targetSexOverride,
  );
  return composer.composeShape(<_LineageShapeStep>[
    for (final LineageStep step in steps)
      _LineageShapeStep(
        direction: step.direction,
        role: step.link.role,
        childId: step.link.childId,
      ),
  ]);
}

/// Composes a kinship phrase from a claim-derived bridge path.
///
/// The virtual canonical shape has the same number of generation steps as an
/// equivalent confirmed lineage path: real ascent steps, the bridge counted as
/// one ascent and one descent step, and real descent steps. The bridge vector
/// carries no invented parent link; only the real endpoint [bridgeToPersonId]
/// supplies the branch sex used by the shared composer.
KinshipLineagePhrase composeKinshipBridgeLineagePhrase({
  required List<LineageStep> ascendingSteps,
  required PersonId bridgeFromPersonId,
  required PersonId bridgeToPersonId,
  required List<LineageStep> descendingSteps,
  required FamilyTree? tree,
  required AppLocalizations localizations,
  required String Function(RelationCode code) labelForCode,
  PersonSex? targetSexOverride,
}) {
  final _LineagePhraseComposer composer = _LineagePhraseComposer(
    tree: tree,
    localizations: localizations,
    labelForCode: labelForCode,
    targetSexOverride: targetSexOverride,
  );
  return composer.composeShape(<_LineageShapeStep>[
    for (final LineageStep step in ascendingSteps)
      _LineageShapeStep(
        direction: step.direction,
        role: step.link.role,
        childId: step.link.childId,
      ),
    _LineageShapeStep(
      direction: LineageStepDirection.toParent,
      role: null,
      childId: bridgeFromPersonId,
    ),
    _LineageShapeStep(
      direction: LineageStepDirection.toChild,
      role: null,
      childId: bridgeToPersonId,
    ),
    for (final LineageStep step in descendingSteps)
      _LineageShapeStep(
        direction: step.direction,
        role: step.link.role,
        childId: step.link.childId,
      ),
  ]);
}

class _LineageShapeStep {
  const _LineageShapeStep({
    required this.direction,
    required this.role,
    required this.childId,
  });

  final LineageStepDirection direction;
  final ParentRole? role;
  final PersonId? childId;
}

class _LineagePhraseComposer {
  _LineagePhraseComposer({
    required this.tree,
    required this.localizations,
    required this.labelForCode,
    required this.targetSexOverride,
  });

  final FamilyTree? tree;
  final AppLocalizations localizations;
  final String Function(RelationCode code) labelForCode;
  final PersonSex? targetSexOverride;

  String get _separator => localizations.kinshipAlternativesSeparator;

  KinshipLineagePhrase composeShape(List<_LineageShapeStep> steps) {
    if (steps.isEmpty) {
      return _single(localizations.relationUndetermined);
    }
    int ascent = 0;
    while (ascent < steps.length &&
        steps[ascent].direction == LineageStepDirection.toParent) {
      ascent++;
    }
    final int descent = steps.length - ascent;
    if (ascent == 0) {
      return _composeDescendant(steps);
    }
    if (descent == 0) {
      return _composeAncestor(steps);
    }
    if (ascent == 1) {
      return _composeSiblingBranch(steps, descent);
    }
    if (ascent == 2) {
      return _composeParentSiblingBranch(steps, descent);
    }
    return _composeHigherCollateral(steps, ascent, descent);
  }

  KinshipLineagePhrase _single(String text) => KinshipLineagePhrase(
    <KinshipLineagePhraseForm>[KinshipLineagePhraseForm.same(text)],
    _separator,
  );

  KinshipLineagePhrase _fromForms(Iterable<KinshipLineagePhraseForm> forms) =>
      KinshipLineagePhrase(forms, _separator);

  String _of(KinshipLineagePhraseForm form) {
    final String value = form.genitive;
    if (value.isEmpty || !localizations.localeName.startsWith('en')) {
      return value;
    }
    return '${value[0].toLowerCase()}${value.substring(1)}';
  }

  PersonSex? _sexOf(PersonId? personId, {required bool isFinalTarget}) {
    final PersonSex? recorded = personId == null
        ? null
        : tree?.personById(personId)?.sex;
    if (recorded != null) {
      return recorded;
    }
    return isFinalTarget ? targetSexOverride : null;
  }

  KinshipLineagePhrase _wrapChild(
    KinshipLineagePhrase phrase,
    PersonSex? childSex,
  ) {
    final List<KinshipLineagePhraseForm> forms = <KinshipLineagePhraseForm>[];
    for (final KinshipLineagePhraseForm parent in phrase.forms) {
      if (childSex == PersonSex.male) {
        forms.add(_childForm(parent, PersonSex.male));
      } else if (childSex == PersonSex.female) {
        forms.add(_childForm(parent, PersonSex.female));
      } else {
        forms.add(_childForm(parent, PersonSex.male));
        forms.add(_childForm(parent, PersonSex.female));
      }
    }
    return _fromForms(forms);
  }

  KinshipLineagePhraseForm _childForm(
    KinshipLineagePhraseForm parent,
    PersonSex? childSex,
  ) {
    final String inner = _of(parent);
    return KinshipLineagePhraseForm.same(switch (childSex) {
      PersonSex.male => localizations.pathSonOf(inner),
      PersonSex.female => localizations.pathDaughterOf(inner),
      null => localizations.pathChildOfUnspecified(inner),
    });
  }

  KinshipLineagePhrase _composeDescendant(List<_LineageShapeStep> steps) {
    final int length = steps.length;
    if (length == 1) {
      final PersonSex? sex = _sexOf(steps.first.childId, isFinalTarget: true);
      if (sex == PersonSex.male) {
        return _single(labelForCode(RelationCode.son));
      }
      if (sex == PersonSex.female) {
        return _single(labelForCode(RelationCode.daughter));
      }
      return _fromForms(<KinshipLineagePhraseForm>[
        KinshipLineagePhraseForm.same(labelForCode(RelationCode.son)),
        KinshipLineagePhraseForm.same(labelForCode(RelationCode.daughter)),
      ]);
    }
    final PersonSex? firstChildSex = _sexOf(
      steps[0].childId,
      isFinalTarget: length == 1,
    );
    final PersonSex? secondSex = _sexOf(
      steps[1].childId,
      isFinalTarget: length == 2,
    );
    final List<PersonSex?> firstOptions = firstChildSex == null
        ? const <PersonSex?>[PersonSex.male, PersonSex.female]
        : <PersonSex?>[firstChildSex];
    final List<PersonSex?> secondOptions = secondSex == null
        ? const <PersonSex?>[PersonSex.male, PersonSex.female]
        : <PersonSex?>[secondSex];
    final List<KinshipLineagePhraseForm> forms = <KinshipLineagePhraseForm>[];
    for (final PersonSex? first in firstOptions) {
      for (final PersonSex? second in secondOptions) {
        forms.add(
          KinshipLineagePhraseForm.same(
            labelForCode(_descendantCode(first, second)),
          ),
        );
      }
    }
    KinshipLineagePhrase phrase = _fromForms(forms);
    for (int index = 2; index < steps.length; index++) {
      phrase = _wrapChild(
        phrase,
        _sexOf(steps[index].childId, isFinalTarget: index == steps.length - 1),
      );
    }
    return phrase;
  }

  KinshipLineagePhrase _composeAncestor(List<_LineageShapeStep> steps) {
    final int length = steps.length;
    if (length == 1) {
      final ParentRole? role = steps[0].role;
      if (role == ParentRole.father) {
        return _single(labelForCode(RelationCode.father));
      }
      if (role == ParentRole.mother) {
        return _single(labelForCode(RelationCode.mother));
      }
      return _single(localizations.relationUndetermined);
    }
    if (length == 2) {
      final ParentRole? side = steps[0].role;
      final ParentRole? targetRole = steps[1].role;
      if (side == null || targetRole == null) {
        return _single(localizations.relationUndetermined);
      }
      return _single(labelForCode(_grandparentCode(side, targetRole)));
    }
    if (length == 3) {
      final ParentRole? side = steps[0].role;
      final ParentRole? targetRole = steps[2].role;
      if (side == null || targetRole == null) {
        return _single(localizations.relationUndetermined);
      }
      return _single(labelForCode(_greatGrandparentCode(side, targetRole)));
    }
    final KinshipLineagePhrase prefix = _composeAncestor(
      steps.sublist(0, length - 1),
    );
    final KinshipLineagePhraseForm prefixForm = prefix.forms.first;
    final String inner = _of(prefixForm);
    final ParentRole? lastRole = steps.last.role;
    if (lastRole == ParentRole.father) {
      return _fromForms(<KinshipLineagePhraseForm>[
        KinshipLineagePhraseForm(
          localizations.pathFatherOf(inner),
          localizations.pathFatherGenitiveOf(inner),
        ),
      ]);
    }
    if (lastRole == ParentRole.mother) {
      return _single(localizations.pathMotherOf(inner));
    }
    return _single(localizations.pathParentOfUnspecified(inner));
  }

  KinshipLineagePhrase _composeSiblingBranch(
    List<_LineageShapeStep> steps,
    int descent,
  ) {
    final PersonSex? siblingSex = _sexOf(
      steps[1].childId,
      isFinalTarget: descent == 1,
    );
    final List<KinshipLineagePhraseForm> base = <KinshipLineagePhraseForm>[];
    if (siblingSex == PersonSex.male) {
      base.add(
        KinshipLineagePhraseForm.same(localizations.relationSiblingPlainMale),
      );
    } else if (siblingSex == PersonSex.female) {
      base.add(
        KinshipLineagePhraseForm.same(localizations.relationSiblingPlainFemale),
      );
    } else {
      base.add(
        KinshipLineagePhraseForm.same(localizations.relationSiblingPlainMale),
      );
      base.add(
        KinshipLineagePhraseForm.same(localizations.relationSiblingPlainFemale),
      );
    }
    KinshipLineagePhrase phrase = _fromForms(base);
    for (int index = 2; index < steps.length; index++) {
      phrase = _wrapChild(
        phrase,
        _sexOf(steps[index].childId, isFinalTarget: index == steps.length - 1),
      );
    }
    return phrase;
  }

  KinshipLineagePhrase _composeParentSiblingBranch(
    List<_LineageShapeStep> steps,
    int descent,
  ) {
    final ParentRole? parentRole = steps[0].role;
    final PersonSex? branchSex = _sexOf(
      steps[2].childId,
      isFinalTarget: descent == 1,
    );
    final List<KinshipLineagePhraseForm> base = <KinshipLineagePhraseForm>[];
    if (parentRole == ParentRole.father) {
      if (branchSex == PersonSex.male) {
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.paternalUncle),
          ),
        );
      } else if (branchSex == PersonSex.female) {
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.paternalAunt),
          ),
        );
      } else {
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.paternalUncle),
          ),
        );
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.paternalAunt),
          ),
        );
      }
    } else if (parentRole == ParentRole.mother) {
      if (branchSex == PersonSex.male) {
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.maternalUncle),
          ),
        );
      } else if (branchSex == PersonSex.female) {
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.maternalAunt),
          ),
        );
      } else {
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.maternalUncle),
          ),
        );
        base.add(
          KinshipLineagePhraseForm.same(
            labelForCode(RelationCode.maternalAunt),
          ),
        );
      }
    } else {
      base.add(
        KinshipLineagePhraseForm.same(localizations.relationUndetermined),
      );
    }
    KinshipLineagePhrase phrase = _fromForms(base);
    for (int index = 3; index < steps.length; index++) {
      phrase = _wrapChild(
        phrase,
        _sexOf(steps[index].childId, isFinalTarget: index == steps.length - 1),
      );
    }
    return phrase;
  }

  KinshipLineagePhrase _composeHigherCollateral(
    List<_LineageShapeStep> steps,
    int ascent,
    int descent,
  ) {
    final KinshipLineagePhrase parentPhrase = _composeAncestor(
      steps.sublist(0, ascent - 2),
    );
    final ParentRole? branchParentRole = steps[ascent - 2].role;
    final PersonSex? branchSex = _sexOf(
      steps[ascent].childId,
      isFinalTarget: descent == 1,
    );
    final List<KinshipLineagePhraseForm> base = <KinshipLineagePhraseForm>[];
    for (final KinshipLineagePhraseForm parent in parentPhrase.forms) {
      if (branchParentRole != ParentRole.father &&
          branchParentRole != ParentRole.mother) {
        base.add(
          KinshipLineagePhraseForm.same(localizations.relationUndetermined),
        );
        continue;
      }
      if (branchSex == PersonSex.male) {
        base.add(
          KinshipLineagePhraseForm.same(
            _greatUncleOrAuntLabel(parent, branchParentRole, PersonSex.male),
          ),
        );
      } else if (branchSex == PersonSex.female) {
        base.add(
          KinshipLineagePhraseForm.same(
            _greatUncleOrAuntLabel(parent, branchParentRole, PersonSex.female),
          ),
        );
      } else {
        base.add(
          KinshipLineagePhraseForm.same(
            _greatUncleOrAuntLabel(parent, branchParentRole, PersonSex.male),
          ),
        );
        base.add(
          KinshipLineagePhraseForm.same(
            _greatUncleOrAuntLabel(parent, branchParentRole, PersonSex.female),
          ),
        );
      }
    }
    KinshipLineagePhrase phrase = _fromForms(base);
    for (int index = ascent + 1; index < steps.length; index++) {
      phrase = _wrapChild(
        phrase,
        _sexOf(steps[index].childId, isFinalTarget: index == steps.length - 1),
      );
    }
    return phrase;
  }

  String _greatUncleOrAuntLabel(
    KinshipLineagePhraseForm parent,
    ParentRole? branchParentRole,
    PersonSex branchSex,
  ) {
    final String inner = _of(parent);
    if (branchParentRole == ParentRole.father) {
      return branchSex == PersonSex.male
          ? localizations.pathPaternalUncleOf(inner)
          : localizations.pathPaternalAuntOf(inner);
    }
    if (branchParentRole == ParentRole.mother) {
      return branchSex == PersonSex.male
          ? localizations.pathMaternalUncleOf(inner)
          : localizations.pathMaternalAuntOf(inner);
    }
    return localizations.relationUndetermined;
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
}
