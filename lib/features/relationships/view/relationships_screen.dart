import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_person.dart';
import '../../../application/family/add_relative.dart';
import '../../../application/family/people_directory.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/parent_link.dart';
import '../../../domain/family/person.dart';
import '../../../domain/validation/mahram_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../state/relationships_controller.dart';
import '../widgets/existing_person_picker.dart';
import '../widgets/other_parent_section.dart';
import '../widgets/same_other_parent_suggestion_card.dart';
import '../widgets/shared_parent_section.dart';
import '../widgets/spouse_shortcut_buttons.dart';

/// Unified add-person / add-relative sheet for one pinned relation owner.
///
/// The same sheet creates the first person of an empty tree and any later
/// relative of the pinned owner. Name and sex are mandatory (sex is a tri-state
/// choice and may be locked by a sex-defining relationship kind), the optional
/// direct-relatives section belongs to the new person only, and saving is
/// atomic through [AddPersonSession]. The sheet never resolves a person by
/// display name and never redirects an edit when the pinned owner disappeared.
class RelationshipsScreen extends StatefulWidget {
  const RelationshipsScreen({
    super.key,
    required this.initialTree,
    required this.subjectId,
    required this.readLatestTree,
    required this.onTreeChanged,
    this.onClose,
  });

  /// Tree snapshot when the add flow was opened.
  final FamilyTree initialTree;

  /// Pinned relation owner identity, or `null` when adding the first person.
  final PersonId? subjectId;

  /// Reads the current stored tree before each save/confirmation. Returning
  /// `null` rejects the edit instead of redirecting it.
  final FamilyTree? Function() readLatestTree;

  /// Called with each accepted immutable edit so the app can persist it.
  final ValueChanged<FamilyTree> onTreeChanged;

  /// Optional explicit close callback for hosts outside a modal route.
  final VoidCallback? onClose;

  @override
  State<RelationshipsScreen> createState() => _RelationshipsScreenState();
}

class _RelationshipsScreenState extends State<RelationshipsScreen> {
  late RelationshipsController _controller;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _otherParentNewNameController =
      TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _addRowFocusNode = FocusNode();
  final FocusNode _suggestionUseFocusNode = FocusNode();
  final FocusNode _shortcutSonFocusNode = FocusNode();
  final GlobalKey _nameFieldAnchorKey = GlobalKey();
  final Map<int, TextEditingController> _rowNameControllers =
      <int, TextEditingController>{};
  final Map<int, FocusNode> _rowFocusNodes = <int, FocusNode>{};
  final Map<ParentRole, TextEditingController> _sharedNewNameControllers =
      <ParentRole, TextEditingController>{
        ParentRole.father: TextEditingController(),
        ParentRole.mother: TextEditingController(),
      };
  final Map<ParentRole, FocusNode> _sharedExistingFocusNodes =
      <ParentRole, FocusNode>{
        ParentRole.father: FocusNode(),
        ParentRole.mother: FocusNode(),
      };
  final Map<ParentRole, FocusNode> _sharedChangeFocusNodes =
      <ParentRole, FocusNode>{
        ParentRole.father: FocusNode(),
        ParentRole.mother: FocusNode(),
      };
  final Map<ParentRole, FocusNode> _sharedNameFocusNodes =
      <ParentRole, FocusNode>{
        ParentRole.father: FocusNode(),
        ParentRole.mother: FocusNode(),
      };
  final Map<ParentRole, FocusNode> _sharedRoleFocusNodes =
      <ParentRole, FocusNode>{
        ParentRole.father: FocusNode(),
        ParentRole.mother: FocusNode(),
      };
  final Map<ParentRole, GlobalKey> _sharedRoleAnchorKeys =
      <ParentRole, GlobalKey>{
        ParentRole.father: GlobalKey(),
        ParentRole.mother: GlobalKey(),
      };
  final Set<ParentRole> _sharedTouchedRoles = <ParentRole>{};
  bool _relativesExpanded = false;
  bool _nameTouched = false;
  bool _allowPop = false;

  @override
  void initState() {
    super.initState();
    _controller = RelationshipsController(
      tree: widget.initialTree,
      subjectId: widget.subjectId,
    );
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant RelationshipsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTree.id != widget.initialTree.id ||
        oldWidget.subjectId != widget.subjectId) {
      _controller.removeListener(_onControllerChanged);
      _controller.dispose();
      _controller = RelationshipsController(
        tree: widget.initialTree,
        subjectId: widget.subjectId,
      );
      _controller.addListener(_onControllerChanged);
      _disposeRowControllers();
      _nameController.clear();
      _otherParentNewNameController.clear();
      _syncSharedNewNameControllers();
      _sharedTouchedRoles.clear();
      _relativesExpanded = false;
      _nameTouched = false;
      _allowPop = false;
    }
  }

  void _onControllerChanged() {
    if (!mounted) {
      return;
    }
    _syncRowControllers();
    _syncOtherParentNameController();
    _syncSharedNewNameControllers();
    setState(() {});
  }

  void _syncSharedNewNameControllers() {
    for (final ParentRole role in ParentRole.values) {
      final String draftName = role == ParentRole.father
          ? _controller.draft.sharedFatherNewName
          : _controller.draft.sharedMotherNewName;
      final TextEditingController controller = _sharedNewNameControllers[role]!;
      if (controller.text == draftName) {
        continue;
      }
      controller.value = TextEditingValue(
        text: draftName,
        selection: TextSelection.collapsed(offset: draftName.length),
      );
    }
  }

  void _syncOtherParentNameController() {
    final String draftName = _controller.draft.otherParentNewName;
    if (_otherParentNewNameController.text == draftName) {
      return;
    }
    _otherParentNewNameController.value = TextEditingValue(
      text: draftName,
      selection: TextSelection.collapsed(offset: draftName.length),
    );
  }

  void _syncRowControllers() {
    final Set<int> activeKeys = <int>{
      for (final AddPersonRelativeRow row in _controller.draft.rows) row.key,
    };
    for (final int key in _rowNameControllers.keys.toList()) {
      if (!activeKeys.contains(key)) {
        _rowNameControllers.remove(key)?.dispose();
        _rowFocusNodes.remove(key)?.dispose();
      }
    }
    for (final AddPersonRelativeRow row in _controller.draft.rows) {
      _rowNameControllers.putIfAbsent(
        row.key,
        () => TextEditingController(text: row.name),
      );
      _rowFocusNodes.putIfAbsent(row.key, () => FocusNode());
    }
    for (final AddPersonRelativeRow row in _controller.draft.rows) {
      final TextEditingController? text = _rowNameControllers[row.key];
      if (text != null && text.text != row.name && row.name.isEmpty) {
        text.clear();
      }
    }
  }

  void _disposeRowControllers() {
    for (final TextEditingController controller in _rowNameControllers.values) {
      controller.dispose();
    }
    _rowNameControllers.clear();
    for (final FocusNode node in _rowFocusNodes.values) {
      node.dispose();
    }
    _rowFocusNodes.clear();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _nameController.dispose();
    _otherParentNewNameController.dispose();
    _scrollController.dispose();
    _nameFocusNode.dispose();
    _addRowFocusNode.dispose();
    _suggestionUseFocusNode.dispose();
    _shortcutSonFocusNode.dispose();
    _disposeRowControllers();
    for (final TextEditingController controller
        in _sharedNewNameControllers.values) {
      controller.dispose();
    }
    for (final FocusNode node in <FocusNode>[
      ..._sharedExistingFocusNodes.values,
      ..._sharedChangeFocusNodes.values,
      ..._sharedNameFocusNodes.values,
      ..._sharedRoleFocusNodes.values,
    ]) {
      node.dispose();
    }
    super.dispose();
  }

  void _close() {
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _requestClose() async {
    if (!_controller.isDirty) {
      _close();
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? discard = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        final AppDesignColors design = AppDesignColors.of(dialogContext);
        return AppDialogShell(
          key: const ValueKey<String>('add-person-discard-dialog'),
          title: l10n.addPersonDiscardTitle,
          scrollable: true,
          actions: <Widget>[
            TextButton(
              key: const ValueKey<String>('add-person-keep-editing'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.addPersonKeepEditing),
            ),
            FilledButton(
              key: const ValueKey<String>('add-person-discard'),
              style: FilledButton.styleFrom(
                backgroundColor: design.dangerButtonBackground,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.addPersonDiscard),
            ),
          ],
        );
      },
    );
    if (discard == true && mounted) {
      _forceClose();
    }
  }

  void _forceClose() {
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      Navigator.of(context).maybePop();
    });
  }

  void _save() {
    final AddPersonSaveResult result = _controller.save(
      latestTree: widget.readLatestTree(),
    );
    if (result is AddPersonRejected) {
      _focusSharedParentAfterRejection(result);
      return;
    }
    if (result is! AddPersonSaved) {
      return;
    }
    widget.onTreeChanged(result.tree);
    if (result.firstPerson) {
      _disposeRowControllers();
      _nameController.clear();
      _otherParentNewNameController.clear();
      _syncSharedNewNameControllers();
      _sharedTouchedRoles.clear();
      _forceClose();
      return;
    }
    // Later save: keep the owner and relation, reset everything else.
    _disposeRowControllers();
    _nameController.clear();
    _otherParentNewNameController.clear();
    _syncSharedNewNameControllers();
    _sharedTouchedRoles.clear();
    setState(() {
      _relativesExpanded = false;
      _nameTouched = false;
      _allowPop = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      if (_controller.sameOtherParentSuggestion != null) {
        _suggestionUseFocusNode.requestFocus();
        return;
      }
      if (_controller.spouseShortcutSpouseId != null) {
        _shortcutSonFocusNode.requestFocus();
        return;
      }
      _nameFocusNode.requestFocus();
    });
  }

  void _focusNameField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final BuildContext? anchorContext = _nameFieldAnchorKey.currentContext;
      if (anchorContext != null) {
        Scrollable.ensureVisible(anchorContext, alignment: 0.1);
      }
      _nameFocusNode.requestFocus();
    });
  }

  void _useSameParentSuggestion() {
    if (_controller.useSameOtherParentSuggestion()) {
      _focusNameField();
    }
  }

  void _dismissSameParentSuggestion() {
    _controller.dismissSameOtherParentSuggestion();
  }

  void _useSpouseShortcut(AddRelativeKind childRelation) {
    if (_controller.useSpouseShortcut(childRelation)) {
      setState(() {
        _relativesExpanded = false;
        _nameTouched = false;
      });
      _focusNameField();
    }
  }

  void _confirmSibling(AddRelativeSiblingSuggestion suggestion) {
    final AddPersonSaveResult result = _controller.confirmSibling(
      suggestion: suggestion,
      latestTree: widget.readLatestTree(),
    );
    if (result is AddPersonSaved) {
      widget.onTreeChanged(result.tree);
    }
  }

  AddPersonSharedParentChoice _sharedChoice(ParentRole role) =>
      role == ParentRole.father
      ? _controller.draft.sharedFatherChoice
      : _controller.draft.sharedMotherChoice;

  PersonId? _sharedId(ParentRole role) => role == ParentRole.father
      ? _controller.draft.sharedFatherId
      : _controller.draft.sharedMotherId;

  Future<void> _pickSharedParentExisting(
    ParentRole role, {
    bool fromChange = false,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ParentRole otherRole = role == ParentRole.father
        ? ParentRole.mother
        : ParentRole.father;
    final Set<PersonId> excluded = <PersonId>{
      if (_controller.subjectId != null) _controller.subjectId!,
      if (_controller.draft.existingTargetId != null)
        _controller.draft.existingTargetId!,
      ?_controller.plan.pinnedSharedParentIds[otherRole],
      if (_sharedChoice(otherRole) == AddPersonSharedParentChoice.existing &&
          _sharedId(otherRole) != null)
        _sharedId(otherRole)!,
    };
    final String title = role == ParentRole.father
        ? l10n.addSharedParentPickerTitleFather
        : l10n.addSharedParentPickerTitleMother;
    final PersonId? picked = await showExistingPersonPicker(
      context,
      tree: _controller.tree,
      anchorId: _controller.subjectId,
      excluded: excluded,
      selectedId: _sharedId(role),
      title: title,
      requiredSex: role == ParentRole.father
          ? PersonSex.male
          : PersonSex.female,
    );
    if (!mounted) {
      return;
    }
    if (picked != null) {
      _sharedTouchedRoles.add(role);
      _controller.setSharedParentExisting(role, picked);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _sharedChangeFocusNodes[role]!.requestFocus();
        }
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        if (fromChange) {
          _sharedChangeFocusNodes[role]!.requestFocus();
        } else {
          _sharedExistingFocusNodes[role]!.requestFocus();
        }
      });
    }
  }

  void _selectSharedParentNew(ParentRole role) {
    _sharedTouchedRoles.add(role);
    _controller.setSharedParentNewPerson(role);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final BuildContext? anchor = _sharedRoleAnchorKeys[role]!.currentContext;
      if (anchor != null) {
        Scrollable.ensureVisible(anchor, alignment: 0.1);
      }
      _sharedNameFocusNodes[role]!.requestFocus();
    });
  }

  void _selectSharedParentUnknown(ParentRole role) {
    _sharedTouchedRoles.add(role);
    _controller.setSharedParentUnknown(role);
  }

  void _onSharedParentNewNameChanged(ParentRole role, String value) {
    _sharedTouchedRoles.add(role);
    _controller.setSharedParentNewName(role, value);
  }

  void _focusSharedParentAfterRejection(AddPersonRejected rejected) {
    ParentRole? role;
    bool preferNameField = false;
    for (final AddPersonProblem problem in rejected.problems) {
      switch (problem.field) {
        case AddPersonProblemField.sharedFather:
          role = ParentRole.father;
        case AddPersonProblemField.sharedFatherNewName:
          role = ParentRole.father;
          preferNameField = true;
        case AddPersonProblemField.sharedMother:
          role = ParentRole.mother;
        case AddPersonProblemField.sharedMotherNewName:
          role = ParentRole.mother;
          preferNameField = true;
        case null:
        case AddPersonProblemField.otherParent:
        case AddPersonProblemField.otherParentNewName:
          break;
      }
      if (role != null) {
        break;
      }
    }
    role ??= _controller.plan.missingSharedParentRoles.isEmpty
        ? null
        : _controller.plan.missingSharedParentRoles.first;
    if (role == null) {
      return;
    }
    final ParentRole targetRole = role;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final BuildContext? anchor =
          _sharedRoleAnchorKeys[targetRole]!.currentContext;
      if (anchor != null) {
        Scrollable.ensureVisible(anchor, alignment: 0.1);
      }
      if (preferNameField &&
          _sharedChoice(targetRole) == AddPersonSharedParentChoice.newPerson) {
        _sharedNameFocusNodes[targetRole]!.requestFocus();
      } else {
        _sharedRoleFocusNodes[targetRole]!.requestFocus();
      }
    });
  }

  String _kindLabel(AppLocalizations l10n, AddRelativeKind kind) {
    return switch (kind) {
      AddRelativeKind.father => l10n.addKindFather,
      AddRelativeKind.mother => l10n.addKindMother,
      AddRelativeKind.son => l10n.addKindSon,
      AddRelativeKind.daughter => l10n.addKindDaughter,
      AddRelativeKind.husband => l10n.addKindHusband,
      AddRelativeKind.wife => l10n.addKindWife,
      AddRelativeKind.fullBrother => l10n.addKindFullBrother,
      AddRelativeKind.paternalBrother => l10n.addKindPaternalBrother,
      AddRelativeKind.maternalBrother => l10n.addKindMaternalBrother,
      AddRelativeKind.brotherUnspecified => l10n.addKindBrotherUnspecified,
      AddRelativeKind.fullSister => l10n.addKindFullSister,
      AddRelativeKind.paternalSister => l10n.addKindPaternalSister,
      AddRelativeKind.maternalSister => l10n.addKindMaternalSister,
      AddRelativeKind.sisterUnspecified => l10n.addKindSisterUnspecified,
      AddRelativeKind.siblingUnspecified => l10n.addKindSiblingUnspecified,
      AddRelativeKind.paternalUncle => l10n.addKindPaternalUncle,
      AddRelativeKind.paternalAunt => l10n.addKindPaternalAunt,
      AddRelativeKind.maternalUncle => l10n.addKindMaternalUncle,
      AddRelativeKind.maternalAunt => l10n.addKindMaternalAunt,
      AddRelativeKind.fatherSiblingUnspecified =>
        l10n.addKindFatherSiblingUnspecified,
      AddRelativeKind.motherSiblingUnspecified =>
        l10n.addKindMotherSiblingUnspecified,
    };
  }

  String _rowKindLabel(AppLocalizations l10n, AddPersonRelativeKind kind) {
    return switch (kind) {
      AddPersonRelativeKind.father => l10n.addRowKindFather,
      AddPersonRelativeKind.mother => l10n.addRowKindMother,
      AddPersonRelativeKind.son => l10n.addRowKindSon,
      AddPersonRelativeKind.daughter => l10n.addRowKindDaughter,
      AddPersonRelativeKind.brother => l10n.addRowKindBrother,
      AddPersonRelativeKind.sister => l10n.addRowKindSister,
    };
  }

  String _siblingKindLabel(AppLocalizations l10n, AddPersonSiblingKind kind) {
    return switch (kind) {
      AddPersonSiblingKind.full => l10n.addSiblingKindFull,
      AddPersonSiblingKind.paternal => l10n.addSiblingKindPaternal,
      AddPersonSiblingKind.maternal => l10n.addSiblingKindMaternal,
      AddPersonSiblingKind.unspecified => l10n.addSiblingKindUnspecified,
    };
  }

  String _sexLabel(AppLocalizations l10n, AddPersonSex sex) {
    return switch (sex) {
      AddPersonSex.male => l10n.addPersonSexMale,
      AddPersonSex.female => l10n.addPersonSexFemale,
      AddPersonSex.unknown || AddPersonSex.unset => l10n.addPersonSexUnknown,
    };
  }

  String? _reasonLabel(AppLocalizations l10n, UnionForbiddenReason? reason) {
    return switch (reason) {
      UnionForbiddenReason.lineageAscendant =>
        l10n.addErrorForbiddenNasabAncestry,
      UnionForbiddenReason.lineageSiblings =>
        l10n.addErrorForbiddenNasabSiblings,
      UnionForbiddenReason.lineageUncleAunt =>
        l10n.addErrorForbiddenNasabUnclesAunts,
      UnionForbiddenReason.lineageNephewNiece =>
        l10n.addErrorForbiddenNasabNephewsNieces,
      UnionForbiddenReason.breastfeedingKinship =>
        l10n.addErrorForbiddenBreastfeeding,
      UnionForbiddenReason.spouseAscendant =>
        l10n.addErrorForbiddenAffinitySpouseAscendant,
      UnionForbiddenReason.stepdaughter =>
        l10n.addErrorForbiddenAffinityStepdaughter,
      UnionForbiddenReason.mothersHusband =>
        l10n.addErrorForbiddenAffinityMothersHusband,
      UnionForbiddenReason.sonsWife => l10n.addErrorForbiddenAffinitySonsWife,
      UnionForbiddenReason.stepson => l10n.addErrorForbiddenAffinityStepson,
      UnionForbiddenReason.fathersWife =>
        l10n.addErrorForbiddenAffinityFathersWife,
      UnionForbiddenReason.daughtersHusband =>
        l10n.addErrorForbiddenAffinityDaughtersHusband,
      UnionForbiddenReason.twoSisters => l10n.addErrorForbiddenTwoSisters,
      UnionForbiddenReason.womanAndAunt => l10n.addErrorForbiddenAuntNiece,
      UnionForbiddenReason.fifthWife => l10n.addErrorForbiddenFifthWife,
      UnionForbiddenReason.womanSecondUnion =>
        l10n.addErrorForbiddenWomanSecondUnion,
      UnionForbiddenReason.iddah => l10n.addErrorForbiddenIddah,
      UnionForbiddenReason.unionBeforeBirth =>
        l10n.addErrorForbiddenUnionBeforeBirth,
      UnionForbiddenReason.unionAfterDeath =>
        l10n.addErrorForbiddenUnionAfterDeath,
      UnionForbiddenReason.unionEndBeforeBirth =>
        l10n.addErrorForbiddenUnionEndBeforeBirth,
      UnionForbiddenReason.unionEndAfterDeath =>
        l10n.addErrorForbiddenUnionEndAfterDeath,
      UnionForbiddenReason.consummationStateConflict =>
        l10n.addErrorForbiddenConsummationState,
      UnionForbiddenReason.temporalUnknown =>
        l10n.addErrorForbiddenUnknownTemporal,
      UnionForbiddenReason.claimContradiction =>
        l10n.addWarningClaimContradictsUnion,
      null => null,
    };
  }

  String _problemLabel(AppLocalizations l10n, AddPersonProblem problem) {
    final String? reasonLabel = _reasonLabel(l10n, problem.reason);
    if (reasonLabel != null) {
      return reasonLabel;
    }
    return switch (problem.code) {
      AddPersonProblemCode.treeMismatch => l10n.addErrorTreeMismatch,
      AddPersonProblemCode.subjectMissing => l10n.addErrorSubjectMissing,
      AddPersonProblemCode.firstPersonTreeNotEmpty =>
        l10n.addErrorFirstPersonTreeNotEmpty,
      AddPersonProblemCode.relationRequired => l10n.addRelativeSubtitle,
      AddPersonProblemCode.blankName =>
        problem.rowKey == null
            ? l10n.addRelativeNameRequired
            : l10n.addErrorRowMissingName,
      AddPersonProblemCode.sexRequired => l10n.addErrorSexRequired,
      AddPersonProblemCode.sexRoleConflict => l10n.addErrorSexRoleConflict,
      AddPersonProblemCode.unknownParentSex => l10n.addErrorUnknownParentSex,
      AddPersonProblemCode.targetMissing => l10n.addErrorTargetMissing,
      AddPersonProblemCode.targetIsSubject => l10n.addErrorTargetSame,
      AddPersonProblemCode.otherParentSameAsSubject =>
        l10n.addErrorOtherParentSame,
      AddPersonProblemCode.otherParentIsTarget =>
        l10n.addErrorOtherParentIsTarget,
      AddPersonProblemCode.otherParentNameRequired =>
        l10n.addErrorOtherParentNameRequired,
      AddPersonProblemCode.sharedParentRequired ||
      AddPersonProblemCode.sharedParentNameRequired ||
      AddPersonProblemCode.sharedParentIsCenter ||
      AddPersonProblemCode.sharedParentIsTarget ||
      AddPersonProblemCode.sharedParentDuplicate ||
      AddPersonProblemCode.conflictingSiblingClaim => sharedParentProblemLabel(
        l10n,
        problem,
      ),
      AddPersonProblemCode.duplicateParentRow =>
        l10n.addErrorDuplicateParentRow,
      AddPersonProblemCode.rowPersonConflict => l10n.addErrorRowPersonConflict,
      AddPersonProblemCode.duplicateRowPerson =>
        l10n.addErrorDuplicateRowPerson,
      AddPersonProblemCode.duplicateParentLink => l10n.addErrorDuplicateLink,
      AddPersonProblemCode.conflictingBiologicalParent =>
        l10n.addErrorParentConflict,
      AddPersonProblemCode.parentRoleConflict =>
        l10n.addErrorParentRoleConflict,
      AddPersonProblemCode.duplicateClaim ||
      AddPersonProblemCode.duplicateClaimId => l10n.addErrorDuplicateClaim,
      AddPersonProblemCode.duplicateUnionId ||
      AddPersonProblemCode.duplicateCurrentUnion => l10n.addErrorDuplicateUnion,
      AddPersonProblemCode.unionLimitExceeded => l10n.addErrorUnionLimit,
      AddPersonProblemCode.forbiddenUnion => l10n.addErrorForbiddenUnion,
      AddPersonProblemCode.claimWarningPending =>
        l10n.addWarningClaimContradictsUnion,
      AddPersonProblemCode.ancestryCycle => l10n.addErrorCycle,
      AddPersonProblemCode.parentRoleAmbiguous =>
        l10n.addErrorParentRoleConflict,
      AddPersonProblemCode.selfParentLink ||
      AddPersonProblemCode.selfUnion => l10n.addErrorTargetSame,
      AddPersonProblemCode.unionEndBeforeStart ||
      AddPersonProblemCode.currentUnionHasEndDate ||
      AddPersonProblemCode.graphRejected => l10n.addErrorRejected,
    };
  }

  List<String> _problemLines(
    AppLocalizations l10n,
    AddPersonPlan plan,
    List<AddPersonProblem> lastProblems,
  ) {
    final Iterable<AddPersonProblem> source = lastProblems.isNotEmpty
        ? lastProblems
        : plan.problems.where(
            (AddPersonProblem problem) =>
                problem.rowKey == null &&
                problem.code != AddPersonProblemCode.relationRequired &&
                problem.code != AddPersonProblemCode.blankName &&
                problem.code != AddPersonProblemCode.sexRequired &&
                problem.code != AddPersonProblemCode.targetMissing &&
                problem.code != AddPersonProblemCode.sharedParentRequired &&
                problem.code != AddPersonProblemCode.claimWarningPending,
          );
    final Set<String> lines = <String>{};
    for (final AddPersonProblem problem in source) {
      if (problem.field == AddPersonProblemField.otherParentNewName) {
        continue;
      }
      lines.add(_problemLabel(l10n, problem));
    }
    return lines.toList(growable: false);
  }

  Widget _personCues(
    BuildContext context,
    AppLocalizations l10n,
    PeopleEntry entry, {
    Key? fatherKey,
    Key? motherKey,
    Key? noParentKey,
  }) {
    final ThemeData theme = Theme.of(context);
    final Color muted = theme.colorScheme.onSurfaceVariant;
    final List<Widget> lines = <Widget>[];
    if (entry.fatherNames.isNotEmpty) {
      lines.add(
        Text(
          l10n.peopleFatherLabel(
            entry.fatherNames.join(l10n.peopleListSeparator),
          ),
          key: fatherKey,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      );
    }
    if (entry.motherNames.isNotEmpty) {
      lines.add(
        Text(
          l10n.peopleMotherLabel(
            entry.motherNames.join(l10n.peopleListSeparator),
          ),
          key: motherKey,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      );
    }
    if (entry.fatherNames.isEmpty && entry.motherNames.isEmpty) {
      lines.add(
        Text(
          l10n.addRelativeNoParentCue,
          key: noParentKey,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines,
    );
  }

  bool _isDirectKind(AddRelativeKind? relation) {
    return relation == AddRelativeKind.father ||
        relation == AddRelativeKind.mother ||
        relation == AddRelativeKind.son ||
        relation == AddRelativeKind.daughter ||
        relation == AddRelativeKind.fullBrother ||
        relation == AddRelativeKind.fullSister;
  }

  Future<void> _openRelationPicker() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AddRelativeKind? selected =
        await showModalBottomSheet<AddRelativeKind>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          builder: (BuildContext sheetContext) {
            return AppSheetSurface(
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.addRelationOtherTitle,
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final AddRelativeKind kind
                              in AddRelativeKind.values)
                            ChoiceChip(
                              key: ValueKey<String>(
                                'add-relative-kind-${kind.name}',
                              ),
                              label: Text(_kindLabel(l10n, kind)),
                              selected: _controller.plan.relation == kind,
                              onSelected: (_) =>
                                  Navigator.of(sheetContext).pop(kind),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
    if (selected != null && mounted) {
      _controller.setRelation(selected);
      _focusNameIfNewTarget();
    }
  }

  void _focusNameIfNewTarget() {
    if (_controller.draft.targetMode != AddTargetMode.newPerson) {
      return;
    }
    if (_controller.subjectId == null && _controller.draft.relation == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _nameFocusNode.requestFocus();
        }
      });
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _nameFocusNode.requestFocus();
      }
    });
  }

  Future<void> _pickExistingTarget() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PersonId? picked = await showExistingPersonPicker(
      context,
      tree: _controller.tree,
      anchorId: _controller.subjectId,
      excluded: <PersonId>{
        if (_controller.subjectId != null) _controller.subjectId!,
      },
      selectedId: _controller.draft.existingTargetId,
      title: l10n.addPersonExistingPickerTitle,
    );
    if (picked != null && mounted) {
      _controller.setExistingTarget(picked);
    }
  }

  Future<void> _pickRowExisting(int rowKey) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AddPersonRelativeRow? row = _rowByKey(rowKey);
    if (row == null) {
      return;
    }
    final Set<PersonId> excluded = <PersonId>{
      if (_controller.subjectId != null) _controller.subjectId!,
      for (final AddPersonRelativeRow other in _controller.draft.rows)
        if (other.key != rowKey && other.existingPersonId != null)
          other.existingPersonId!,
    };
    final PersonId? picked = await showExistingPersonPicker(
      context,
      tree: _controller.tree,
      anchorId: _controller.subjectId,
      excluded: excluded,
      selectedId: row.existingPersonId,
      title: l10n.addPersonExistingPickerTitle,
    );
    if (picked != null && mounted) {
      _controller.setRowExistingPerson(rowKey, picked);
      if (_shouldUnifyOtherParent(row)) {
        _controller.setOtherParent(picked);
      }
    }
  }

  bool _shouldUnifyOtherParent(AddPersonRelativeRow row) {
    final AddPersonPlan plan = _controller.plan;
    final AddRelativeKind? relation = plan.relation;
    if (relation == null || !relation.isChildOfSubject) {
      return false;
    }
    final Person? subject = plan.subjectEntry?.person;
    if (subject == null || subject.sex == null) {
      return false;
    }
    final ParentRole centerRole = subject.sex == PersonSex.male
        ? ParentRole.father
        : ParentRole.mother;
    final ParentRole? rowRole = row.kind.parentRole;
    return rowRole != null && rowRole != centerRole;
  }

  AddPersonRelativeRow? _rowByKey(int rowKey) {
    for (final AddPersonRelativeRow row in _controller.draft.rows) {
      if (row.key == rowKey) {
        return row;
      }
    }
    return null;
  }

  Future<void> _addRelativeRow() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AddPersonPlan plan = _controller.plan;
    final bool hasFatherRow = plan.rows.any(
      (AddPersonRelativeRow row) => row.kind == AddPersonRelativeKind.father,
    );
    final bool hasMotherRow = plan.rows.any(
      (AddPersonRelativeRow row) => row.kind == AddPersonRelativeKind.mother,
    );
    final bool isChildRelation =
        plan.relation != null && plan.relation!.isChildOfSubject;
    final bool isSiblingRelation =
        plan.relation != null && plan.relation!.isSibling;
    ParentRole? centerParentRole;
    final Person? subject = plan.subjectEntry?.person;
    if (plan.relation != null &&
        plan.relation!.isChildOfSubject &&
        subject?.sex != null) {
      centerParentRole = subject!.sex == PersonSex.male
          ? ParentRole.father
          : ParentRole.mother;
    }
    final AddPersonRelativeKind? picked =
        await showModalBottomSheet<AddPersonRelativeKind>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          builder: (BuildContext sheetContext) {
            return AppSheetSurface(
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.addPersonAddRelativeTitle,
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final AddPersonRelativeKind kind
                              in AddPersonRelativeKind.values)
                            if (!((isChildRelation || isSiblingRelation) &&
                                kind.isParent))
                              ChoiceChip(
                                key: ValueKey<String>(
                                  'add-row-kind-${kind.name}',
                                ),
                                label: Text(_rowKindLabel(l10n, kind)),
                                selected: false,
                                onSelected:
                                    (kind == AddPersonRelativeKind.father &&
                                            (hasFatherRow ||
                                                centerParentRole ==
                                                    ParentRole.father)) ||
                                        (kind == AddPersonRelativeKind.mother &&
                                            (hasMotherRow ||
                                                centerParentRole ==
                                                    ParentRole.mother))
                                    ? null
                                    : (_) =>
                                          Navigator.of(sheetContext).pop(kind),
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
    if (picked != null && mounted) {
      final int key = _controller.addRow(picked);
      setState(() {
        _relativesExpanded = true;
      });
      _syncRowControllers();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _rowFocusNodes[key]?.requestFocus();
        }
      });
    }
  }

  void _removeRow(int rowKey) {
    final List<AddPersonRelativeRow> rows = _controller.plan.rows;
    final int index = rows.indexWhere(
      (AddPersonRelativeRow row) => row.key == rowKey,
    );
    final int? nextKey = index >= 0 && index + 1 < rows.length
        ? rows[index + 1].key
        : null;
    _controller.removeRow(rowKey);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final FocusNode? next = nextKey == null ? null : _rowFocusNodes[nextKey];
      if (next != null) {
        next.requestFocus();
      } else {
        _addRowFocusNode.requestFocus();
      }
    });
  }

  Future<void> _pickOtherParentExisting() async {
    final AddPersonPlan plan = _controller.plan;
    final ParentRole? role = plan.otherParentRole;
    if (role == null) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String title = role == ParentRole.mother
        ? l10n.addOtherParentExistingPickerTitleMother
        : l10n.addOtherParentExistingPickerTitleFather;
    final PersonId? picked = await showExistingPersonPicker(
      context,
      tree: _controller.tree,
      anchorId: _controller.subjectId,
      excluded: <PersonId>{
        if (_controller.subjectId != null) _controller.subjectId!,
        if (_controller.draft.existingTargetId != null)
          _controller.draft.existingTargetId!,
        for (final AddOtherParentPartnerOption option
            in plan.otherParentPartners)
          option.personId,
        for (final AddOtherParentCoParentOption option
            in plan.otherParentCoParents)
          option.personId,
      },
      selectedId: _controller.draft.otherParentId,
      title: title,
      requiredSex: role == ParentRole.mother
          ? PersonSex.female
          : PersonSex.male,
    );
    if (picked != null && mounted) {
      _controller.setOtherParent(picked);
    }
  }

  List<String> _footerMissing(
    AppLocalizations l10n,
    AddPersonPlan plan,
    AddPersonDraft draft,
  ) {
    if (plan.canSave) {
      return const <String>[];
    }
    final List<String> missing = <String>[];
    final bool targetNew =
        plan.isFirstPerson || plan.targetMode == AddTargetMode.newPerson;
    if (!plan.isFirstPerson && plan.relation == null) {
      missing.add(l10n.addPersonMissingRelation);
    }
    if (targetNew && (plan.isFirstPerson || plan.relation != null)) {
      if (plan.trimmedNewName.isEmpty) {
        missing.add(l10n.addPersonMissingName);
      }
      if (plan.needsSexChoice &&
          draft.targetSex == AddPersonSex.unset &&
          plan.effectiveSex == AddPersonSex.unset) {
        missing.add(l10n.addPersonMissingSex);
      }
    }
    if (!targetNew && plan.existingTargetId == null) {
      missing.add(l10n.addPersonMissingTarget);
    }
    for (final ParentRole role in plan.missingSharedParentRoles) {
      missing.add(
        role == ParentRole.father
            ? l10n.addSharedParentMissingFather
            : l10n.addSharedParentMissingMother,
      );
    }
    if (plan.problems.any(
      (AddPersonProblem problem) => problem.rowKey != null,
    )) {
      missing.add(l10n.addPersonMissingRows);
    }
    if (missing.isEmpty && (plan.problems.isNotEmpty || !plan.canSave)) {
      missing.add(l10n.addProblemsTitle);
    }
    return missing;
  }

  Widget _buildRelationChooser(
    BuildContext context,
    AppLocalizations l10n,
    AddPersonPlan plan,
  ) {
    final ThemeData theme = Theme.of(context);
    final AddRelativeKind? relation = plan.relation;
    final List<({AddRelativeKind kind, String key, String label})> direct =
        <({AddRelativeKind kind, String key, String label})>[
          (
            kind: AddRelativeKind.father,
            key: 'add-direct-kind-father',
            label: _kindLabel(l10n, AddRelativeKind.father),
          ),
          (
            kind: AddRelativeKind.mother,
            key: 'add-direct-kind-mother',
            label: _kindLabel(l10n, AddRelativeKind.mother),
          ),
          (
            kind: AddRelativeKind.son,
            key: 'add-direct-kind-son',
            label: _kindLabel(l10n, AddRelativeKind.son),
          ),
          (
            kind: AddRelativeKind.daughter,
            key: 'add-direct-kind-daughter',
            label: _kindLabel(l10n, AddRelativeKind.daughter),
          ),
          (
            kind: AddRelativeKind.fullBrother,
            key: 'add-direct-kind-brother',
            label: l10n.addDirectBrother,
          ),
          (
            kind: AddRelativeKind.fullSister,
            key: 'add-direct-kind-sister',
            label: l10n.addDirectSister,
          ),
        ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.addRelativeKindLabel, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final entry in direct)
                ChoiceChip(
                  key: ValueKey<String>(entry.key),
                  label: Text(entry.label),
                  selected: relation == entry.kind,
                  onSelected: (_) {
                    _controller.setRelation(entry.kind);
                    _focusNameIfNewTarget();
                  },
                ),
              ActionChip(
                key: const ValueKey<String>('add-relation-other'),
                avatar: const Icon(Icons.expand_more_rounded, size: 18),
                label: Text(l10n.addRelationOther),
                onPressed: _openRelationPicker,
              ),
            ],
          ),
          if (relation != null && !_isDirectKind(relation)) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const ValueKey<String>('add-relation-selected'),
                onPressed: _openRelationPicker,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: Text(_kindLabel(l10n, relation)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSexChooser(
    BuildContext context,
    AppLocalizations l10n,
    AddPersonPlan plan,
  ) {
    final ThemeData theme = Theme.of(context);
    final bool locked = plan.sexLocked;
    final AddPersonSex selectedSex = locked
        ? plan.effectiveSex
        : plan.targetSex;
    final List<({AddPersonSex sex, String key, String label})> choices =
        <({AddPersonSex sex, String key, String label})>[
          (
            sex: AddPersonSex.male,
            key: 'add-person-sex-male',
            label: l10n.addPersonSexMale,
          ),
          (
            sex: AddPersonSex.female,
            key: 'add-person-sex-female',
            label: l10n.addPersonSexFemale,
          ),
          (
            sex: AddPersonSex.unknown,
            key: 'add-person-sex-unknown',
            label: l10n.addPersonSexUnknown,
          ),
        ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.addPersonSexLabel, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final choice in choices)
                ChoiceChip(
                  key: ValueKey<String>(choice.key),
                  label: Text(choice.label),
                  selected: selectedSex == choice.sex,
                  onSelected: locked
                      ? null
                      : (_) => _controller.setTargetSex(choice.sex),
                ),
            ],
          ),
          if (locked) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.addPersonSexLockedByRelation,
              key: const ValueKey<String>('add-person-sex-locked-note'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRelativeRow(
    BuildContext context,
    AppLocalizations l10n,
    AddPersonPlan plan,
    AddPersonRelativeRow row,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String kindLabel = _rowKindLabel(l10n, row.kind);
    final Person? existing = row.existingPersonId == null
        ? null
        : _controller.tree.personById(row.existingPersonId!);
    final String? displayName =
        existing?.displayName ??
        (row.name.trim().isEmpty ? null : row.name.trim());
    final String removeLabel = displayName == null
        ? l10n.addRowRemoveKind(kindLabel)
        : l10n.addRowRemoveNamed(kindLabel, displayName);
    final List<AddPersonProblem> rowProblems = plan.problems
        .where((AddPersonProblem problem) => problem.rowKey == row.key)
        .toList(growable: false);
    final bool siblingParentRow =
        row.kind.isParent && plan.relation != null && plan.relation!.isSibling;
    final Set<String> errorLines = <String>{
      for (final AddPersonProblem problem in rowProblems)
        if (siblingParentRow &&
            problem.code == AddPersonProblemCode.rowPersonConflict)
          l10n.addSharedParentRowParentNotAllowed
        else
          _problemLabel(l10n, problem),
    };
    return AppCard(
      key: ValueKey<String>('add-person-row-${row.key}'),
      index: 1,
      margin: const EdgeInsets.only(bottom: 10),
      radius: 20,
      showDeco: false,
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  kindLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: ValueKey<String>('add-person-row-delete-${row.key}'),
                tooltip: removeLabel,
                onPressed: () => _removeRow(row.key),
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          if (row.isExisting)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  existing?.displayName ?? '',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.peopleIdLabel(
                    '\u2066${row.existingPersonId?.value ?? ''}\u2069',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    OutlinedButton(
                      key: ValueKey<String>('add-person-row-change-${row.key}'),
                      onPressed: () => _pickRowExisting(row.key),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: Text(l10n.addRowChangePerson),
                    ),
                    TextButton(
                      key: ValueKey<String>('add-person-row-new-${row.key}'),
                      onPressed: () => _controller.setRowUseNewPerson(row.key),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: Text(l10n.addTargetNew),
                    ),
                  ],
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  key: ValueKey<String>('add-person-row-name-${row.key}'),
                  controller: _rowNameControllers[row.key],
                  focusNode: _rowFocusNodes[row.key],
                  onChanged: (String value) =>
                      _controller.setRowName(row.key, value),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.addRelativeNameLabel,
                    hintText: l10n.addRelativeNameHint,
                  ),
                ),
                if (!plan.isFirstPerson) ...<Widget>[
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: ValueKey<String>('add-person-row-choose-${row.key}'),
                      onPressed: () => _pickRowExisting(row.key),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      icon: const Icon(Icons.person_search_rounded, size: 18),
                      label: Text(l10n.addRowChooseExisting),
                    ),
                  ),
                ],
              ],
            ),
          if (row.kind.isSibling) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.addRowSiblingKindLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final AddPersonSiblingKind kind
                    in AddPersonSiblingKind.values)
                  ChoiceChip(
                    key: ValueKey<String>(
                      'add-person-row-sibling-kind-${row.key}-${kind.name}',
                    ),
                    label: Text(_siblingKindLabel(l10n, kind)),
                    selected: row.siblingKind == kind,
                    onSelected: (_) =>
                        _controller.setRowSiblingKind(row.key, kind),
                  ),
              ],
            ),
          ],
          if (errorLines.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            for (final (int index, String line) in errorLines.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  line,
                  key: index == 0
                      ? ValueKey<String>('add-person-row-error-${row.key}')
                      : null,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRelativesSection(
    BuildContext context,
    AppLocalizations l10n,
    AddPersonPlan plan,
    AddPersonDraft draft,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool hasRowProblems = plan.hasRowProblems;
    final int count = plan.rows.length;
    final String countLabel = l10n.addPersonRelativesCount(count);
    final String title = l10n.addPersonRelativesTitle;
    ParentRole? lockedCenterRole;
    final AddRelativeKind? relation = plan.relation;
    final Person? subject = plan.subjectEntry?.person;
    if (!plan.isFirstPerson &&
        relation != null &&
        relation.isChildOfSubject &&
        subject?.sex != null) {
      lockedCenterRole = subject!.sex == PersonSex.male
          ? ParentRole.father
          : ParentRole.mother;
    }
    final bool showLockedCenterParent =
        lockedCenterRole != null && subject != null;
    return AppCard(
      key: const ValueKey<String>('add-person-relatives-section'),
      index: 1,
      margin: const EdgeInsets.only(bottom: 12),
      radius: 20,
      showDeco: false,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            key: const ValueKey<String>(
              'add-person-relatives-toggle-semantics',
            ),
            button: true,
            expanded: _relativesExpanded,
            label: hasRowProblems
                ? '$title, $countLabel, ${l10n.addPersonRelativesErrorBadge}'
                : '$title, $countLabel',
            child: InkWell(
              key: const ValueKey<String>('add-person-relatives-toggle'),
              onTap: () =>
                  setState(() => _relativesExpanded = !_relativesExpanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _relativesExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              countLabel,
                              key: const ValueKey<String>(
                                'add-person-relatives-count',
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasRowProblems)
                        Icon(
                          Icons.error_outline_rounded,
                          key: const ValueKey<String>(
                            'add-person-relatives-error-badge',
                          ),
                          color: colors.error,
                          semanticLabel: l10n.addPersonRelativesErrorBadge,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_relativesExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.addPersonRelativesTitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (showLockedCenterParent)
                    AppCard(
                      key: const ValueKey<String>(
                        'add-person-center-parent-locked',
                      ),
                      index: 2,
                      margin: const EdgeInsets.only(bottom: 8),
                      radius: 16,
                      showDeco: false,
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: <Widget>[
                          const Icon(Icons.lock_outline_rounded, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${lockedCenterRole == ParentRole.father ? l10n.addRowKindFather : l10n.addRowKindMother}: ${subject.displayName}',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final AddPersonRelativeRow row in plan.rows)
                    _buildRelativeRow(context, l10n, plan, row),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('add-person-add-relative'),
                    focusNode: _addRowFocusNode,
                    onPressed: _addRelativeRow,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addPersonAddRelative),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String? _sharedParentSummaryLine(
    AppLocalizations l10n,
    AddPersonPlan plan,
    AddPersonDraft draft,
    ParentRole role,
  ) {
    final AddPersonSharedParentSlot? slot = plan.sharedParentSlotFor(role);
    if (slot == null) {
      return null;
    }
    final String roleLabel = role == ParentRole.father
        ? l10n.addSharedParentRoleFather
        : l10n.addSharedParentRoleMother;
    if (slot.pinned) {
      final String name = slot.displayName ?? slot.personId?.value ?? '';
      return l10n.addSharedParentSummaryPinned(
        roleLabel,
        '\u2066$name\u2069',
        '\u2066${slot.personId?.value ?? ''}\u2069',
      );
    }
    final AddPersonSharedParentChoice choice = role == ParentRole.father
        ? draft.sharedFatherChoice
        : draft.sharedMotherChoice;
    final PersonId? pickedId = role == ParentRole.father
        ? draft.sharedFatherId
        : draft.sharedMotherId;
    final String trimmedNewName =
        (role == ParentRole.father
                ? draft.sharedFatherNewName
                : draft.sharedMotherNewName)
            .trim();
    return switch (choice) {
      AddPersonSharedParentChoice.unset => null,
      AddPersonSharedParentChoice.unknown => l10n.addSharedParentSummaryUnknown(
        roleLabel,
      ),
      AddPersonSharedParentChoice.existing => () {
        if (pickedId == null) {
          return null;
        }
        final String? name =
            slot.displayName ??
            _controller.tree.personById(pickedId)?.displayName;
        if (name == null) {
          return null;
        }
        return l10n.addSharedParentSummaryExisting(
          roleLabel,
          '\u2066$name\u2069',
          '\u2066${pickedId.value}\u2069',
        );
      }(),
      AddPersonSharedParentChoice.newPerson =>
        trimmedNewName.isEmpty
            ? null
            : l10n.addSharedParentSummaryNew(
                roleLabel,
                '\u2066$trimmedNewName\u2069',
              ),
    };
  }

  String? _summaryText(AppLocalizations l10n, AddPersonPlan plan) {
    if (plan.isFirstPerson) {
      if (plan.trimmedNewName.isEmpty) {
        return null;
      }
      return l10n.addSummaryFirst(plan.trimmedNewName);
    }
    final AddRelativeKind? relation = plan.relation;
    if (relation == null) {
      return null;
    }
    final String target = plan.targetDisplayName;
    if (target.isEmpty) {
      return null;
    }
    final String subjectName =
        plan.subjectEntry?.person.displayName ?? plan.subjectId?.value ?? '';
    final String relationLabel = _kindLabel(l10n, relation);
    if (plan.targetMode == AddTargetMode.existingPerson) {
      final Person? existing = plan.existingTarget;
      if (existing == null) {
        return null;
      }
      return l10n.addSummaryExisting(
        existing.displayName,
        '\u2066${existing.id.value}\u2069',
        relationLabel,
        subjectName,
      );
    }
    return l10n.addSummaryNew(target, relationLabel, subjectName);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppDesignColors design = AppDesignColors.of(context);
    final AddPersonPlan plan = _controller.plan;
    final AddPersonDraft draft = _controller.draft;
    final PeopleEntry? subjectEntry = plan.subjectEntry;
    final List<AddPersonProblem> lastProblems = _controller.lastProblems;
    final List<String> problemLines = _problemLines(l10n, plan, lastProblems);
    final AddPersonSaved? lastSaved = _controller.lastSaved;
    final bool isFirstPerson = plan.isFirstPerson;
    final AddRelativeKind? relation = plan.relation;
    final bool targetIsNew =
        isFirstPerson || plan.targetMode == AddTargetMode.newPerson;
    final bool showRelatives =
        targetIsNew && (isFirstPerson || relation != null);
    final bool childOfCenter =
        !isFirstPerson && relation != null && relation.isChildOfSubject;
    final bool siblingOfCenter =
        !isFirstPerson && relation != null && relation.isSibling;
    final bool typedSibling =
        siblingOfCenter &&
        (relation == AddRelativeKind.fullBrother ||
            relation == AddRelativeKind.fullSister ||
            relation == AddRelativeKind.paternalBrother ||
            relation == AddRelativeKind.paternalSister ||
            relation == AddRelativeKind.maternalBrother ||
            relation == AddRelativeKind.maternalSister);
    final bool sharedSectionVisible =
        typedSibling && (targetIsNew || plan.existingTarget != null);
    final AddSameOtherParentSuggestion? sameParentSuggestion =
        _controller.sameOtherParentSuggestion;
    final Person? suggestionOtherParent = sameParentSuggestion == null
        ? null
        : _controller.tree.personById(sameParentSuggestion.otherParentId);
    final AddSameOtherParentSuggestion? visibleSuggestion =
        sameParentSuggestion != null && suggestionOtherParent != null
        ? sameParentSuggestion
        : null;
    final PersonId? shortcutSpouseId = _controller.spouseShortcutSpouseId;
    final Person? shortcutSpouse = shortcutSpouseId == null
        ? null
        : _controller.tree.personById(shortcutSpouseId);
    final PersonId? visibleShortcutSpouseId =
        shortcutSpouseId != null && shortcutSpouse != null
        ? shortcutSpouseId
        : null;

    final Widget subjectCard = subjectEntry == null
        ? const SizedBox.shrink()
        : AppCard(
            key: const ValueKey<String>('add-relative-subject'),
            index: 0,
            margin: const EdgeInsets.only(bottom: 12),
            radius: 20,
            showDeco: false,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.addRelativeSubjectLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subjectEntry.person.displayName,
                  key: const ValueKey<String>('add-relative-subject-name'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: design.ink,
                  ),
                ),
                Text(
                  l10n.peopleIdLabel(subjectEntry.person.id.value),
                  key: const ValueKey<String>('add-relative-subject-id'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: design.slate,
                  ),
                ),
                const SizedBox(height: 4),
                _personCues(
                  context,
                  l10n,
                  subjectEntry,
                  fatherKey: const ValueKey<String>(
                    'add-relative-subject-father',
                  ),
                  motherKey: const ValueKey<String>(
                    'add-relative-subject-mother',
                  ),
                  noParentKey: const ValueKey<String>(
                    'add-relative-subject-no-parents',
                  ),
                ),
                if (plan.subjectSimilarEntries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l10n.addRelativeSimilarSubject(
                        plan.subjectSimilarEntries
                            .map(
                              (PeopleEntry peer) =>
                                  '${peer.person.displayName} '
                                  '(${peer.person.id.value})',
                            )
                            .join(l10n.peopleListSeparator),
                      ),
                      key: const ValueKey<String>(
                        'add-relative-subject-similar',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          );

    final Widget relationField = isFirstPerson
        ? const SizedBox.shrink()
        : _buildRelationChooser(context, l10n, plan);

    final Widget targetModeSelector = isFirstPerson
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  key: const ValueKey<String>('add-target-new'),
                  label: Text(l10n.addTargetNew),
                  selected: plan.targetMode == AddTargetMode.newPerson,
                  onSelected: (_) {
                    _controller.setTargetMode(AddTargetMode.newPerson);
                    _focusNameIfNewTarget();
                  },
                ),
                ChoiceChip(
                  key: const ValueKey<String>('add-target-existing'),
                  label: Text(l10n.addTargetExisting),
                  selected: plan.targetMode == AddTargetMode.existingPerson,
                  onSelected: (_) =>
                      _controller.setTargetMode(AddTargetMode.existingPerson),
                ),
              ],
            ),
          );

    final Widget newTargetFields =
        targetIsNew && (isFirstPerson || relation != null)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                key: _nameFieldAnchorKey,
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  key: const ValueKey<String>('add-relative-name-field'),
                  controller: _nameController,
                  focusNode: _nameFocusNode,
                  onChanged: (String value) {
                    if (!_nameTouched) {
                      setState(() => _nameTouched = true);
                    }
                    _controller.setNewPersonName(value);
                  },
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.addRelativeNameLabel,
                    hintText: l10n.addRelativeNameHint,
                    prefixIcon: const Icon(Icons.person_add_alt_1_rounded),
                    errorText: _nameTouched && plan.trimmedNewName.isEmpty
                        ? l10n.addRelativeNameRequired
                        : null,
                  ),
                ),
              ),
              _buildSexChooser(context, l10n, plan),
            ],
          )
        : const SizedBox.shrink();

    final Widget existingTargetSection =
        !isFirstPerson && plan.targetMode == AddTargetMode.existingPerson
        ? Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const ValueKey<String>(
                    'add-relative-existing-search-field',
                  ),
                  onPressed: _pickExistingTarget,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  icon: const Icon(Icons.person_search_rounded),
                  label: Text(l10n.addPersonExistingPickerTitle),
                ),
                if (plan.existingTarget != null) ...<Widget>[
                  const SizedBox(height: 8),
                  AppCard(
                    key: const ValueKey<String>('add-existing-selected'),
                    index: 1,
                    margin: EdgeInsets.zero,
                    radius: 16,
                    showDeco: false,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          plan.existingTarget!.displayName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: design.ink,
                          ),
                        ),
                        Text(
                          l10n.peopleIdLabel(
                            '\u2066${plan.existingTarget!.id.value}\u2069',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: design.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          )
        : const SizedBox.shrink();

    final Widget similarNewSection =
        plan.hasSimilarNewName &&
            targetIsNew &&
            (isFirstPerson || relation != null)
        ? AppCard(
            key: const ValueKey<String>('add-similar-names'),
            tint: design.semanticRedFill,
            side: BorderSide(color: design.semanticRedBorder),
            shadows: const <BoxShadow>[],
            margin: const EdgeInsets.only(bottom: 12),
            radius: 20,
            showDeco: false,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.addSimilarTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: design.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                for (final PeopleEntry entry in plan.similarNewNameEntries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${entry.person.displayName} — '
                          '${l10n.peopleIdLabel(entry.person.id.value)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: design.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        _personCues(context, l10n, entry),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            key: ValueKey<String>(
                              'add-similar-use-${entry.person.id.value}',
                            ),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            onPressed: () {
                              _controller.setTargetMode(
                                AddTargetMode.existingPerson,
                              );
                              _controller.setExistingTarget(entry.person.id);
                            },
                            child: Text(
                              l10n.addSimilarUse(entry.person.id.value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          )
        : const SizedBox.shrink();

    final Widget otherParentSection = childOfCenter
        ? OtherParentSection(
            plan: plan,
            draft: draft,
            subjectName: subjectEntry?.person.displayName ?? '',
            newNameController: _otherParentNewNameController,
            showNameError:
                draft.otherParentChoice ==
                    AddPersonOtherParentChoice.newPerson &&
                plan.trimmedOtherParentNewName.isEmpty,
            onSelectUnknown: _controller.setOtherParentUnknown,
            onSelectPartner: _controller.setOtherParent,
            onSelectCoParent: _controller.setOtherParent,
            onSelectNew: _controller.setOtherParentNewPerson,
            onNewNameChanged: _controller.setOtherParentNewName,
            onPickExisting: _pickOtherParentExisting,
            onUseSimilar: _controller.setOtherParent,
            onToggleUnion: _controller.setLinkParentsAsCurrentSpouse,
          )
        : const SizedBox.shrink();

    final Widget sharedParentSection = sharedSectionVisible
        ? SharedParentSection(
            plan: plan,
            draft: draft,
            subjectName: subjectEntry?.person.displayName ?? '',
            newNameControllers: _sharedNewNameControllers,
            existingFocusNodes: _sharedExistingFocusNodes,
            changeFocusNodes: _sharedChangeFocusNodes,
            nameFocusNodes: _sharedNameFocusNodes,
            roleFocusNodes: _sharedRoleFocusNodes,
            roleAnchorKeys: _sharedRoleAnchorKeys,
            touchedRoles: _sharedTouchedRoles,
            showAllErrors: lastProblems.isNotEmpty,
            lastProblems: lastProblems,
            onSelectExisting: (ParentRole role) =>
                _pickSharedParentExisting(role),
            onChangeExisting: (ParentRole role) =>
                _pickSharedParentExisting(role, fromChange: true),
            onSelectNew: _selectSharedParentNew,
            onSelectUnknown: _selectSharedParentUnknown,
            onNewNameChanged: _onSharedParentNewNameChanged,
          )
        : const SizedBox.shrink();

    final Widget relativesSection = showRelatives
        ? _buildRelativesSection(context, l10n, plan, draft)
        : const SizedBox.shrink();

    final bool isSpouseRelation =
        !isFirstPerson && relation != null && relation.isSpouse;
    final Widget spouseConsummationCard = !isSpouseRelation
        ? const SizedBox.shrink()
        : AppCard(
            key: const ValueKey<String>('add-person-spouse-consummation-card'),
            index: 1,
            margin: const EdgeInsets.only(bottom: 12),
            radius: 20,
            showDeco: false,
            padding: EdgeInsets.zero,
            child: CheckboxListTile(
              key: const ValueKey<String>('add-person-spouse-consummated'),
              value: draft.spouseConsummated,
              onChanged: (bool? value) =>
                  _controller.setSpouseConsummated(value ?? false),
              title: Text(l10n.addSpouseConsummatedLabel),
              subtitle: Text(l10n.addSpouseConsummatedHint),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          );

    final Widget claimWarningCard = plan.claimWarnings.isEmpty
        ? const SizedBox.shrink()
        : AppCard(
            key: const ValueKey<String>('add-relative-claim-warning'),
            tint: design.semanticRedFill,
            side: BorderSide(color: design.semanticRedBorder),
            shadows: const <BoxShadow>[],
            margin: const EdgeInsets.only(bottom: 12),
            radius: 20,
            showDeco: false,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Text(
                    l10n.addWarningClaimContradictsUnion,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: design.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                CheckboxListTile(
                  key: const ValueKey<String>('add-claim-warning-ack'),
                  value: draft.acknowledgeClaimWarnings,
                  onChanged: (bool? value) =>
                      _controller.setAcknowledgeClaimWarnings(value ?? false),
                  title: Text(l10n.addClaimWarningAcknowledge),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
          );

    final Widget parentsUnionOption =
        targetIsNew &&
            (isFirstPerson || relation != null) &&
            !childOfCenter &&
            !siblingOfCenter &&
            plan.canLinkParentsAsSpouse
        ? AppCard(
            key: const ValueKey<String>('add-person-parents-union-card'),
            index: 1,
            margin: const EdgeInsets.only(bottom: 12),
            radius: 20,
            showDeco: false,
            padding: EdgeInsets.zero,
            child: CheckboxListTile(
              key: const ValueKey<String>('add-person-link-parents-spouse'),
              value: draft.linkParentsAsCurrentSpouse,
              onChanged: (bool? value) =>
                  _controller.setLinkParentsAsCurrentSpouse(value ?? false),
              title: Text(l10n.addPersonSpouseLinkOption),
              subtitle: Text(l10n.addPersonSpouseLinkHint),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          )
        : const SizedBox.shrink();

    final String? summaryText = _summaryText(l10n, plan);
    final String summarySubjectName =
        subjectEntry?.person.displayName ?? plan.subjectId?.value ?? '';
    final String childOtherName =
        draft.otherParentChoice == AddPersonOtherParentChoice.newPerson
        ? plan.trimmedOtherParentNewName
        : (plan.otherParent?.displayName ?? '');
    final String? otherParentSummary = childOfCenter
        ? switch (draft.otherParentChoice) {
            AddPersonOtherParentChoice.unknown =>
              l10n.addSummaryChildOtherUnknown,
            AddPersonOtherParentChoice.existing =>
              plan.otherParent == null
                  ? l10n.addSummaryChildOtherUnknown
                  : l10n.addSummaryChildOtherParent(
                      plan.otherParent!.displayName,
                    ),
            AddPersonOtherParentChoice.newPerson =>
              plan.trimmedOtherParentNewName.isEmpty
                  ? null
                  : l10n.addSummaryChildOtherParentNew(
                      plan.trimmedOtherParentNewName,
                    ),
          }
        : null;
    final String? childUnionSummary = !childOfCenter
        ? null
        : plan.otherParentHasExistingCurrentUnion
        ? l10n.addRelativeSummaryExistingOtherUnion(
            summarySubjectName,
            childOtherName,
          )
        : plan.willCreateOtherParentsUnion
        ? l10n.addRelativeSummaryOtherUnion(summarySubjectName, childOtherName)
        : l10n.addRelativeSummaryNoOtherUnion(summarySubjectName);
    final Widget summaryCard = AppCard(
      key: const ValueKey<String>('add-relative-summary'),
      index: 2,
      margin: const EdgeInsets.only(bottom: 12),
      radius: 20,
      showDeco: false,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.addSummaryLabel,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: design.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            summaryText ?? l10n.addRelativeSubtitle,
            key: const ValueKey<String>('add-relative-summary-text'),
            style: theme.textTheme.bodyMedium?.copyWith(color: design.ink),
          ),
          if (targetIsNew &&
              (isFirstPerson || relation != null) &&
              plan.effectiveSex != AddPersonSex.unset) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.personProfileSexValue(_sexLabel(l10n, plan.effectiveSex)),
              key: const ValueKey<String>('add-person-summary-sex'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (showRelatives) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.addPersonRelativesCount(plan.rows.length),
              key: const ValueKey<String>('add-person-summary-relatives'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (sharedSectionVisible)
            for (final ParentRole role in plan.requiredSharedParentRoles)
              if (_sharedParentSummaryLine(l10n, plan, draft, role)
                  case final String line) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  line,
                  key: ValueKey<String>(
                    'add-shared-parent-summary-${role.name}',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
          if (otherParentSummary != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              otherParentSummary,
              key: const ValueKey<String>('add-relative-summary-other-parent'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (childUnionSummary != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              childUnionSummary,
              key: const ValueKey<String>('add-relative-summary-other-union'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (!childOfCenter && plan.canLinkParentsAsSpouse) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              plan.willCreateParentsUnion
                  ? l10n.addPersonSummaryParentsUnion
                  : l10n.addPersonSummaryNoParentsUnion,
              key: const ValueKey<String>('add-person-summary-union'),
              style: theme.textTheme.bodySmall?.copyWith(color: design.slate),
            ),
          ],
        ],
      ),
    );

    final Widget problemsCard = problemLines.isEmpty
        ? const SizedBox.shrink()
        : Semantics(
            liveRegion: true,
            container: true,
            child: AppCard(
              key: const ValueKey<String>('add-relative-problems'),
              tint: design.semanticRedFill,
              side: BorderSide(color: design.semanticRedBorder),
              shadows: const <BoxShadow>[],
              margin: const EdgeInsets.only(bottom: 12),
              radius: 20,
              showDeco: false,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.addProblemsTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: design.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final String line in problemLines)
                    Text(
                      line,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: design.ink,
                      ),
                    ),
                ],
              ),
            ),
          );

    final Widget savedBanner;
    if (lastSaved == null) {
      savedBanner = const SizedBox.shrink();
    } else {
      final String baseMessage = lastSaved.siblingConfirmed
          ? l10n.addSiblingConfirmed
          : l10n.addSavedBanner;
      final bool showSuggestionWithBanner =
          !lastSaved.siblingConfirmed &&
          visibleSuggestion != null &&
          suggestionOtherParent != null;
      final String bannerText = showSuggestionWithBanner
          ? l10n.addSavedWithSuggestion(
              baseMessage,
              SameOtherParentSuggestionCard.titleFor(
                l10n,
                visibleSuggestion,
                suggestionOtherParent.displayName,
              ),
            )
          : baseMessage;
      final bool showShortcuts =
          !lastSaved.siblingConfirmed &&
          visibleShortcutSpouseId != null &&
          shortcutSpouse != null;
      savedBanner = Semantics(
        liveRegion: true,
        container: true,
        child: AppCard(
          key: const ValueKey<String>('add-relative-saved'),
          index: 3,
          margin: const EdgeInsets.only(bottom: 12),
          radius: 20,
          showDeco: false,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                bannerText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: design.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (lastSaved.sharedParentGuidance) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  l10n.addSharedParentSavedGuidance,
                  key: const ValueKey<String>(
                    'add-shared-parent-saved-guidance',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: design.slate,
                  ),
                ),
              ],
              if (lastSaved.sharedParentUnderReview) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  l10n.addSharedParentSavedUnderReview,
                  key: const ValueKey<String>(
                    'add-shared-parent-saved-under-review',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: design.slate,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (showShortcuts) ...<Widget>[
                const SizedBox(height: 8),
                SpouseShortcutButtons(
                  spouseId: visibleShortcutSpouseId,
                  spouseName: shortcutSpouse.displayName,
                  onAddChild: _useSpouseShortcut,
                  sonFocusNode: _shortcutSonFocusNode,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final Widget suggestionCard =
        visibleSuggestion == null || suggestionOtherParent == null
        ? const SizedBox.shrink()
        : SameOtherParentSuggestionCard(
            suggestion: visibleSuggestion,
            otherParentName: suggestionOtherParent.displayName,
            onUse: _useSameParentSuggestion,
            onDismiss: _dismissSameParentSuggestion,
            useFocusNode: _suggestionUseFocusNode,
          );

    final Widget siblingSuggestions = plan.siblingSuggestions.isEmpty
        ? const SizedBox.shrink()
        : Column(
            children: <Widget>[
              for (final AddRelativeSiblingSuggestion suggestion
                  in plan.siblingSuggestions)
                AppCard(
                  key: ValueKey<String>(
                    'add-sibling-suggestion-${suggestion.relativeId.value}',
                  ),
                  index: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  radius: 20,
                  showDeco: false,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.addSiblingSuggestionTitle(
                          suggestion.parentName,
                          suggestion.relativeName,
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: design.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.addSiblingSuggestionBody,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: design.slate,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.tonal(
                        key: ValueKey<String>(
                          'add-sibling-confirm-${suggestion.relativeId.value}',
                        ),
                        onPressed: () => _confirmSibling(suggestion),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                        child: Text(l10n.addSiblingConfirm),
                      ),
                    ],
                  ),
                ),
            ],
          );

    final String title = subjectEntry == null
        ? l10n.addRelativeFirstTitle
        : l10n.addRelativeTitle(subjectEntry.person.displayName);
    final List<String> footerMissing = _footerMissing(l10n, plan, draft);
    final String footerHint = lastProblems.isNotEmpty
        ? l10n.addProblemsTitle
        : footerMissing.join(' • ');
    final double scaledBody = MediaQuery.textScalerOf(context).scale(14);
    final Size viewport = MediaQuery.sizeOf(context);
    final bool compactHeaderFooter =
        scaledBody > 21 || viewport.width < 360 || viewport.height < 560;

    Widget headerText(Widget child) {
      if (!compactHeaderFooter) {
        return child;
      }
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: child,
      );
    }

    return PopScope(
      canPop: !_controller.isDirty || _allowPop,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _requestClose();
        }
      },
      child: AppSheetSurface(
        child: Material(
          key: const ValueKey<String>('add-relative-sheet'),
          color: Colors.transparent,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                headerText(
                                  Text(
                                    title,
                                    key: const ValueKey<String>(
                                      'add-relative-title',
                                    ),
                                    softWrap: !compactHeaderFooter,
                                    maxLines: compactHeaderFooter ? 1 : null,
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                headerText(
                                  Text(
                                    l10n.addRelativeSubtitle,
                                    softWrap: !compactHeaderFooter,
                                    maxLines: compactHeaderFooter ? 1 : null,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          key: const ValueKey<String>('add-relative-close'),
                          tooltip: l10n.addRelativeClose,
                          onPressed: _requestClose,
                          constraints: const BoxConstraints.tightFor(
                            width: 48,
                            height: 48,
                          ),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: childOfCenter
                            ? <Widget>[
                                savedBanner,
                                suggestionCard,
                                subjectCard,
                                relationField,
                                targetModeSelector,
                                existingTargetSection,
                                otherParentSection,
                                newTargetFields,
                                similarNewSection,
                                relativesSection,
                                parentsUnionOption,
                                spouseConsummationCard,
                                claimWarningCard,
                                summaryCard,
                                problemsCard,
                                siblingSuggestions,
                              ]
                            : <Widget>[
                                savedBanner,
                                suggestionCard,
                                subjectCard,
                                relationField,
                                targetModeSelector,
                                newTargetFields,
                                existingTargetSection,
                                similarNewSection,
                                sharedParentSection,
                                relativesSection,
                                parentsUnionOption,
                                spouseConsummationCard,
                                claimWarningCard,
                                summaryCard,
                                problemsCard,
                                siblingSuggestions,
                              ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    decoration: BoxDecoration(
                      color: design.surface,
                      border: Border(
                        top: BorderSide(color: design.borderStrong),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (footerHint.isNotEmpty) ...<Widget>[
                          headerText(
                            Text(
                              footerHint,
                              key: const ValueKey<String>(
                                'add-person-footer-hint',
                              ),
                              softWrap: !compactHeaderFooter,
                              maxLines: compactHeaderFooter ? 1 : null,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: lastProblems.isNotEmpty
                                    ? colors.error
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        FilledButton.icon(
                          key: const ValueKey<String>('add-relative-save'),
                          onPressed: plan.canSave ? _save : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          icon: const Icon(Icons.save_rounded),
                          label: Text(l10n.addSave),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
