import '../../domain/family/breastfeeding_link.dart';
import '../../domain/family/claim.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/family/union_period.dart';
import '../../domain/validation/graph_validator.dart';
import '../../domain/validation/mahram_gate.dart';
import 'add_relative.dart';
import 'people_directory.dart';
import 'shared_parent_sibling.dart';

export 'shared_parent_sibling.dart'
    show
        AddPersonSiblingKind,
        AddPersonSiblingKindInfo,
        needsSiblingClaim,
        requiredSharedParentRoles,
        siblingClaimFor;

/// Explicit sex choice of the unified add-person draft.
///
/// Unlike `PersonSex?`, this distinguishes "not chosen yet" ([unset]) from the
/// deliberate "not specified" choice ([unknown]) that stores `Person.sex ==
/// null`. Sex is never inferred from a display name.
enum AddPersonSex { unset, male, female, unknown }

extension AddPersonSexInfo on AddPersonSex {
  bool get isChosen => this != AddPersonSex.unset;

  /// Sex stored on [Person], or `null` for [unknown] and [unset].
  PersonSex? get personSex => switch (this) {
    AddPersonSex.male => PersonSex.male,
    AddPersonSex.female => PersonSex.female,
    AddPersonSex.unset || AddPersonSex.unknown => null,
  };
}

/// The six direct relative kinds offered as rows for the new person.
enum AddPersonRelativeKind { father, mother, son, daughter, brother, sister }

extension AddPersonRelativeKindInfo on AddPersonRelativeKind {
  bool get isParent =>
      this == AddPersonRelativeKind.father ||
      this == AddPersonRelativeKind.mother;

  bool get isSibling =>
      this == AddPersonRelativeKind.brother ||
      this == AddPersonRelativeKind.sister;

  bool get isChild =>
      this == AddPersonRelativeKind.son ||
      this == AddPersonRelativeKind.daughter;

  ParentRole? get parentRole => switch (this) {
    AddPersonRelativeKind.father => ParentRole.father,
    AddPersonRelativeKind.mother => ParentRole.mother,
    _ => null,
  };

  /// Sex recorded for a newly created person in this row.
  PersonSex get personSex => switch (this) {
    AddPersonRelativeKind.father ||
    AddPersonRelativeKind.son ||
    AddPersonRelativeKind.brother => PersonSex.male,
    AddPersonRelativeKind.mother ||
    AddPersonRelativeKind.daughter ||
    AddPersonRelativeKind.sister => PersonSex.female,
  };
}

/// Closed selection model for the other parent of a subject's child.
enum AddPersonOtherParentChoice { unknown, existing, newPerson }

/// Closed selection model for one required shared parent of a sibling add.
enum AddPersonSharedParentChoice { unset, unknown, existing, newPerson }

/// Field context carried by an [AddPersonProblem], when applicable.
enum AddPersonProblemField {
  otherParent,
  otherParentNewName,
  sharedFather,
  sharedFatherNewName,
  sharedMother,
  sharedMotherNewName,
}

/// Per-role view of the shared-parent section rendered by the add sheet.
class AddPersonSharedParentSlot {
  const AddPersonSharedParentSlot({
    required this.role,
    required this.choice,
    required this.pinned,
    this.personId,
    this.displayName,
    this.trimmedNewName = '',
    this.problems = const <AddPersonProblem>[],
  });

  final ParentRole role;
  final AddPersonSharedParentChoice choice;
  final bool pinned;
  final PersonId? personId;
  final String? displayName;
  final String trimmedNewName;
  final List<AddPersonProblem> problems;

  bool get hasProblem => problems.isNotEmpty;

  @override
  String toString() =>
      'AddPersonSharedParentSlot(${role.name}, ${choice.name}, '
      'pinned:$pinned${personId == null ? '' : ', ${personId!.value}'})';
}

/// One registered partner of the subject offered in the other-parent section.
class AddOtherParentPartnerOption {
  const AddOtherParentPartnerOption({
    required this.personId,
    required this.displayName,
    required this.unionId,
    required this.unionState,
    required this.enabled,
    this.disabledReason,
  });

  final PersonId personId;
  final String displayName;
  final UnionId unionId;
  final UnionState unionState;
  final bool enabled;
  final AddPersonProblemCode? disabledReason;

  @override
  String toString() =>
      'AddOtherParentPartnerOption(${personId.value}, ${unionId.value}, '
      '${unionState.name}${enabled ? '' : ', disabled:$disabledReason'})';
}

/// One co-parent derived from confirmed biological parent links only.
class AddOtherParentCoParentOption {
  const AddOtherParentCoParentOption({
    required this.personId,
    required this.displayName,
    required this.role,
    required this.enabled,
    this.disabledReason,
  });

  final PersonId personId;
  final String displayName;
  final ParentRole role;
  final bool enabled;
  final AddPersonProblemCode? disabledReason;

  @override
  String toString() =>
      'AddOtherParentCoParentOption(${personId.value}, ${role.name}'
      '${enabled ? '' : ', disabled:$disabledReason'})';
}

/// Independent suggestion shown after saving a child with a known other parent.
class AddSameOtherParentSuggestion {
  const AddSameOtherParentSuggestion({
    required this.otherParentId,
    required this.role,
  });

  final PersonId otherParentId;
  final ParentRole role;

  @override
  bool operator ==(Object other) =>
      other is AddSameOtherParentSuggestion &&
      other.otherParentId == otherParentId &&
      other.role == role;

  @override
  int get hashCode => Object.hash(otherParentId, role);

  @override
  String toString() =>
      'AddSameOtherParentSuggestion(${otherParentId.value}, ${role.name})';
}

/// One optional direct relative row belonging to the new person.
///
/// [key] is a stable caller-owned key, never an index, so removing a row keeps
/// the text and state of the remaining rows untouched.
class AddPersonRelativeRow {
  const AddPersonRelativeRow({
    required this.key,
    required this.kind,
    this.existingPersonId,
    this.name = '',
    this.siblingKind = AddPersonSiblingKind.unspecified,
  });

  final int key;
  final AddPersonRelativeKind kind;

  /// Existing person picked from this tree, or `null` for a new person.
  final PersonId? existingPersonId;
  final String name;
  final AddPersonSiblingKind siblingKind;

  bool get isExisting => existingPersonId != null;

  AddPersonRelativeRow copyWith({
    PersonId? existingPersonId,
    bool clearExistingPersonId = false,
    String? name,
    AddPersonSiblingKind? siblingKind,
  }) {
    return AddPersonRelativeRow(
      key: key,
      kind: kind,
      existingPersonId: clearExistingPersonId
          ? null
          : existingPersonId ?? this.existingPersonId,
      name: name ?? this.name,
      siblingKind: siblingKind ?? this.siblingKind,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AddPersonRelativeRow &&
      other.key == key &&
      other.kind == kind &&
      other.existingPersonId == existingPersonId &&
      other.name == name &&
      other.siblingKind == siblingKind;

  @override
  int get hashCode =>
      Object.hash(key, kind, existingPersonId, name, siblingKind);

  @override
  String toString() =>
      'AddPersonRelativeRow($key, ${kind.name}, '
      '${existingPersonId?.value ?? name})';
}

/// Immutable inputs of the unified add-person / add-relative planner.
class AddPersonDraft {
  const AddPersonDraft({
    this.relation,
    this.targetMode = AddTargetMode.newPerson,
    this.existingTargetId,
    this.newPersonName = '',
    this.targetSex = AddPersonSex.unset,
    this.rows = const <AddPersonRelativeRow>[],
    this.otherParentChoice = AddPersonOtherParentChoice.unknown,
    this.otherParentId,
    this.otherParentNewName = '',
    this.linkParentsAsCurrentSpouse = false,
    this.sharedFatherChoice = AddPersonSharedParentChoice.unset,
    this.sharedFatherId,
    this.sharedFatherNewName = '',
    this.sharedMotherChoice = AddPersonSharedParentChoice.unset,
    this.sharedMotherId,
    this.sharedMotherNewName = '',
    this.spouseConsummated = true,
    this.acknowledgeClaimWarnings = false,
  });

  final AddRelativeKind? relation;
  final AddTargetMode targetMode;
  final PersonId? existingTargetId;
  final String newPersonName;
  final AddPersonSex targetSex;
  final List<AddPersonRelativeRow> rows;
  final AddPersonOtherParentChoice otherParentChoice;
  final PersonId? otherParentId;
  final String otherParentNewName;
  final bool linkParentsAsCurrentSpouse;
  final AddPersonSharedParentChoice sharedFatherChoice;
  final PersonId? sharedFatherId;
  final String sharedFatherNewName;
  final AddPersonSharedParentChoice sharedMotherChoice;
  final PersonId? sharedMotherId;
  final String sharedMotherNewName;

  /// Whether a newly recorded spouse union is consummated (true) or a
  /// pre-consummation contract (false).
  final bool spouseConsummated;

  /// Explicit acknowledgement of claim-contradiction warnings.
  final bool acknowledgeClaimWarnings;

  AddPersonDraft copyWith({
    Object? relation = _unset,
    AddTargetMode? targetMode,
    Object? existingTargetId = _unset,
    String? newPersonName,
    AddPersonSex? targetSex,
    List<AddPersonRelativeRow>? rows,
    AddPersonOtherParentChoice? otherParentChoice,
    Object? otherParentId = _unset,
    String? otherParentNewName,
    bool? linkParentsAsCurrentSpouse,
    AddPersonSharedParentChoice? sharedFatherChoice,
    Object? sharedFatherId = _unset,
    String? sharedFatherNewName,
    AddPersonSharedParentChoice? sharedMotherChoice,
    Object? sharedMotherId = _unset,
    String? sharedMotherNewName,
    bool? spouseConsummated,
    bool? acknowledgeClaimWarnings,
  }) {
    return AddPersonDraft(
      relation: identical(relation, _unset)
          ? this.relation
          : relation as AddRelativeKind?,
      targetMode: targetMode ?? this.targetMode,
      existingTargetId: identical(existingTargetId, _unset)
          ? this.existingTargetId
          : existingTargetId as PersonId?,
      newPersonName: newPersonName ?? this.newPersonName,
      targetSex: targetSex ?? this.targetSex,
      rows: rows ?? this.rows,
      otherParentChoice: otherParentChoice ?? this.otherParentChoice,
      otherParentId: identical(otherParentId, _unset)
          ? this.otherParentId
          : otherParentId as PersonId?,
      otherParentNewName: otherParentNewName ?? this.otherParentNewName,
      linkParentsAsCurrentSpouse:
          linkParentsAsCurrentSpouse ?? this.linkParentsAsCurrentSpouse,
      sharedFatherChoice: sharedFatherChoice ?? this.sharedFatherChoice,
      sharedFatherId: identical(sharedFatherId, _unset)
          ? this.sharedFatherId
          : sharedFatherId as PersonId?,
      sharedFatherNewName: sharedFatherNewName ?? this.sharedFatherNewName,
      sharedMotherChoice: sharedMotherChoice ?? this.sharedMotherChoice,
      sharedMotherId: identical(sharedMotherId, _unset)
          ? this.sharedMotherId
          : sharedMotherId as PersonId?,
      sharedMotherNewName: sharedMotherNewName ?? this.sharedMotherNewName,
      spouseConsummated: spouseConsummated ?? this.spouseConsummated,
      acknowledgeClaimWarnings:
          acknowledgeClaimWarnings ?? this.acknowledgeClaimWarnings,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AddPersonDraft &&
      other.relation == relation &&
      other.targetMode == targetMode &&
      other.existingTargetId == existingTargetId &&
      other.newPersonName == newPersonName &&
      other.targetSex == targetSex &&
      _sameRows(other.rows, rows) &&
      other.otherParentChoice == otherParentChoice &&
      other.otherParentId == otherParentId &&
      other.otherParentNewName == otherParentNewName &&
      other.linkParentsAsCurrentSpouse == linkParentsAsCurrentSpouse &&
      other.sharedFatherChoice == sharedFatherChoice &&
      other.sharedFatherId == sharedFatherId &&
      other.sharedFatherNewName == sharedFatherNewName &&
      other.sharedMotherChoice == sharedMotherChoice &&
      other.sharedMotherId == sharedMotherId &&
      other.sharedMotherNewName == sharedMotherNewName &&
      other.spouseConsummated == spouseConsummated &&
      other.acknowledgeClaimWarnings == acknowledgeClaimWarnings;

  @override
  int get hashCode => Object.hash(
    relation,
    targetMode,
    existingTargetId,
    newPersonName,
    targetSex,
    Object.hashAll(rows),
    otherParentChoice,
    otherParentId,
    otherParentNewName,
    linkParentsAsCurrentSpouse,
    sharedFatherChoice,
    sharedFatherId,
    sharedFatherNewName,
    sharedMotherChoice,
    sharedMotherId,
    sharedMotherNewName,
    spouseConsummated,
    acknowledgeClaimWarnings,
  );
}

const Object _unset = Object();

bool _sameRows(
  List<AddPersonRelativeRow> first,
  List<AddPersonRelativeRow> second,
) {
  if (identical(first, second)) {
    return true;
  }
  if (first.length != second.length) {
    return false;
  }
  for (int index = 0; index < first.length; index++) {
    if (first[index] != second[index]) {
      return false;
    }
  }
  return true;
}

/// Machine-readable reasons the unified add-person flow cannot save.
enum AddPersonProblemCode {
  treeMismatch,
  subjectMissing,
  firstPersonTreeNotEmpty,
  relationRequired,
  blankName,
  sexRequired,
  sexRoleConflict,
  unknownParentSex,
  targetMissing,
  targetIsSubject,
  otherParentSameAsSubject,
  otherParentIsTarget,
  otherParentNameRequired,
  sharedParentRequired,
  sharedParentNameRequired,
  sharedParentIsCenter,
  sharedParentIsTarget,
  sharedParentDuplicate,
  conflictingSiblingClaim,
  duplicateParentRow,
  rowPersonConflict,
  duplicateRowPerson,
  duplicateParentLink,
  conflictingBiologicalParent,
  parentRoleConflict,
  duplicateClaim,
  duplicateClaimId,
  duplicateUnionId,
  duplicateCurrentUnion,
  unionLimitExceeded,
  forbiddenUnion,
  claimWarningPending,
  ancestryCycle,
  parentRoleAmbiguous,
  selfParentLink,
  selfUnion,
  unionEndBeforeStart,
  currentUnionHasEndDate,
  graphRejected,
}

/// One blocking validation or graph problem with optional field context.
class AddPersonProblem {
  const AddPersonProblem(
    this.code, {
    this.rowKey,
    this.field,
    this.personIds = const <PersonId>[],
    this.graphIssueCode,
    this.reason,
    this.message,
  });

  final AddPersonProblemCode code;

  /// Stable key of the relative row this problem belongs to, when any.
  final int? rowKey;

  /// Form field this problem belongs to, when any.
  final AddPersonProblemField? field;
  final List<PersonId> personIds;
  final GraphIssueCode? graphIssueCode;
  final UnionForbiddenReason? reason;
  final String? message;

  @override
  String toString() =>
      'AddPersonProblem(${code.name}'
      '${rowKey == null ? '' : ', row $rowKey'}'
      '${field == null ? '' : ', ${field!.name}'}'
      '${graphIssueCode == null ? '' : ', ${graphIssueCode!.name}'})';
}

/// Pure result of validating one unified add-person draft against a snapshot.
class AddPersonPlan {
  const AddPersonPlan({
    required this.treeId,
    required this.subjectId,
    required this.subjectEntry,
    required this.subjectSimilarEntries,
    required this.isFirstPerson,
    required this.relation,
    required this.targetMode,
    required this.existingTarget,
    required this.trimmedNewName,
    required this.targetSex,
    required this.effectiveSex,
    required this.sexLocked,
    required this.otherParentChoice,
    required this.otherParent,
    required this.otherParentRole,
    required this.otherParentPartners,
    required this.otherParentCoParents,
    required this.trimmedOtherParentNewName,
    required this.otherParentNewSimilarEntries,
    required this.otherParentNewSex,
    required this.canLinkOtherParentsAsSpouse,
    required this.willCreateOtherParentsUnion,
    required this.otherParentHasExistingCurrentUnion,
    required this.rows,
    required this.fatherDisplayName,
    required this.motherDisplayName,
    required this.canLinkParentsAsSpouse,
    required this.willCreateParentsUnion,
    required this.similarNewNameEntries,
    required this.problems,
    required this.canSave,
    required this.siblingSuggestions,
    this.requiredSharedParentRoles = const <ParentRole>[],
    this.pinnedSharedParentIds = const <ParentRole, PersonId>{},
    this.sharedParentSlots = const <AddPersonSharedParentSlot>[],
    this.missingSharedParentRoles = const <ParentRole>[],
    this.pendingSharedParentNewNames = const <ParentRole, String>{},
    this.claimWarnings = const <MahramClaimWarning>[],
  });

  final FamilyTreeId treeId;
  final PersonId? subjectId;
  final PeopleEntry? subjectEntry;
  final List<PeopleEntry> subjectSimilarEntries;
  final bool isFirstPerson;
  final AddRelativeKind? relation;
  final AddTargetMode targetMode;
  final Person? existingTarget;
  final String trimmedNewName;

  /// Raw explicit sex choice in the draft.
  final AddPersonSex targetSex;

  /// Effective sex after applying a sex-defining relationship kind.
  final AddPersonSex effectiveSex;

  /// Whether the relationship kind itself defines and locks the sex.
  final bool sexLocked;
  final AddPersonOtherParentChoice otherParentChoice;

  /// Existing person selected as the other parent, or `null`.
  final Person? otherParent;

  /// Parent role required for the other parent (opposite of the subject).
  final ParentRole? otherParentRole;

  /// Registered partners of the subject, deterministic priority order.
  final List<AddOtherParentPartnerOption> otherParentPartners;

  /// Co-parents derived from confirmed biological links of the subject's
  /// registered children, excluding partners, deterministic order.
  final List<AddOtherParentCoParentOption> otherParentCoParents;

  /// Trimmed name entered for a new other parent.
  final String trimmedOtherParentNewName;

  /// Existing people whose normalized name matches the new other parent name.
  final List<PeopleEntry> otherParentNewSimilarEntries;

  /// Fixed opposite sex for a newly created other parent, or `null`.
  final PersonSex? otherParentNewSex;

  /// Whether a valid known other parent is available for the union option.
  final bool canLinkOtherParentsAsSpouse;

  /// Whether saving will create the other-parent current union.
  final bool willCreateOtherParentsUnion;

  /// Whether a current union already exists between the subject and selected
  /// other parent.
  final bool otherParentHasExistingCurrentUnion;
  final List<AddPersonRelativeRow> rows;
  final String? fatherDisplayName;
  final String? motherDisplayName;
  final bool canLinkParentsAsSpouse;
  final bool willCreateParentsUnion;
  final List<PeopleEntry> similarNewNameEntries;
  final List<AddPersonProblem> problems;
  final bool canSave;
  final List<AddRelativeSiblingSuggestion> siblingSuggestions;
  final List<ParentRole> requiredSharedParentRoles;
  final Map<ParentRole, PersonId> pinnedSharedParentIds;
  final List<AddPersonSharedParentSlot> sharedParentSlots;
  final List<ParentRole> missingSharedParentRoles;
  final Map<ParentRole, String> pendingSharedParentNewNames;
  final List<MahramClaimWarning> claimWarnings;

  AddPersonSharedParentSlot? sharedParentSlotFor(ParentRole role) {
    for (final AddPersonSharedParentSlot slot in sharedParentSlots) {
      if (slot.role == role) {
        return slot;
      }
    }
    return null;
  }

  bool get hasSharedParentSection => requiredSharedParentRoles.isNotEmpty;

  bool get hasSharedParentProblems => problems.any(
    (AddPersonProblem problem) =>
        problem.field == AddPersonProblemField.sharedFather ||
        problem.field == AddPersonProblemField.sharedFatherNewName ||
        problem.field == AddPersonProblemField.sharedMother ||
        problem.field == AddPersonProblemField.sharedMotherNewName,
  );

  bool get hasSimilarNewName => similarNewNameEntries.isNotEmpty;

  bool get hasSimilarOtherParentNewName =>
      otherParentNewSimilarEntries.isNotEmpty;

  bool get subjectHasSimilarName => subjectSimilarEntries.isNotEmpty;

  PersonId? get existingTargetId => existingTarget?.id;

  String get targetDisplayName => targetMode == AddTargetMode.existingPerson
      ? existingTarget?.displayName ?? ''
      : trimmedNewName;

  bool get needsSexChoice => !sexLocked && (isFirstPerson || relation != null);

  bool get hasRowProblems =>
      problems.any((AddPersonProblem problem) => problem.rowKey != null);
}

/// Result of a save or sibling-confirmation attempt.
sealed class AddPersonSaveResult {
  const AddPersonSaveResult();
}

/// Accepted edit with the new immutable tree.
final class AddPersonSaved extends AddPersonSaveResult {
  const AddPersonSaved({
    required this.tree,
    required this.subjectId,
    required this.createdPersonId,
    required this.linkedPersonId,
    required this.relation,
    required this.firstPerson,
    required this.siblingConfirmed,
    this.savedOtherParentId,
    this.savedSpouseId,
    this.sharedParentGuidance = false,
    this.sharedParentUnderReview = false,
  });

  final FamilyTree tree;
  final PersonId? subjectId;
  final PersonId? createdPersonId;
  final PersonId? linkedPersonId;
  final AddRelativeKind? relation;
  final bool firstPerson;
  final bool siblingConfirmed;

  /// Saved other parent of a saved subject child, when known.
  final PersonId? savedOtherParentId;

  /// Saved spouse target of a saved husband/wife relation, when applicable.
  final PersonId? savedSpouseId;

  /// Whether a typed sibling save left an explicit unknown shared parent and
  /// therefore should show the guidance notice in the saved banner.
  final bool sharedParentGuidance;

  /// Whether a claim between the sibling pair ended under review after save.
  final bool sharedParentUnderReview;

  /// Person that becomes the center after saving the first person.
  PersonId? get centerId => firstPerson ? createdPersonId : subjectId;
}

/// Rejected edit; the tree is untouched.
final class AddPersonRejected extends AddPersonSaveResult {
  AddPersonRejected(List<AddPersonProblem> problems)
    : problems = List<AddPersonProblem>.unmodifiable(problems);

  final List<AddPersonProblem> problems;
}

class _AddPersonEvaluation {
  const _AddPersonEvaluation(
    this.plan,
    this.candidateTree,
    this.createdPersonId,
    this.linkedPersonId, {
    this.savedOtherParentId,
    this.sharedParentGuidance = false,
    this.sharedParentUnderReview = false,
  });

  final AddPersonPlan plan;
  final FamilyTree? candidateTree;
  final PersonId? createdPersonId;
  final PersonId? linkedPersonId;
  final PersonId? savedOtherParentId;
  final bool sharedParentGuidance;
  final bool sharedParentUnderReview;
}

class _SharedParentResolution {
  const _SharedParentResolution({
    this.requiredRoles = const <ParentRole>[],
    this.pinnedIds = const <ParentRole, PersonId>{},
    this.existingIds = const <ParentRole, PersonId>{},
    this.newPersonNames = const <ParentRole, String>{},
    this.slots = const <AddPersonSharedParentSlot>[],
    this.missingRoles = const <ParentRole>[],
    this.problems = const <AddPersonProblem>[],
  });

  final List<ParentRole> requiredRoles;
  final Map<ParentRole, PersonId> pinnedIds;

  /// Chosen existing parents for roles without a pinned parent.
  final Map<ParentRole, PersonId> existingIds;

  /// Trimmed names for roles choosing a new parent.
  final Map<ParentRole, String> newPersonNames;
  final List<AddPersonSharedParentSlot> slots;
  final List<ParentRole> missingRoles;
  final List<AddPersonProblem> problems;
}

class _PendingClaim {
  const _PendingClaim({
    required this.subjectId,
    required this.relativeId,
    required this.relation,
    this.rowKey,
  });

  final PersonId subjectId;
  final PersonId relativeId;
  final ClaimRelation relation;
  final int? rowKey;
}

class _PendingUnion {
  const _PendingUnion(
    this.personAId,
    this.personBId, {
    this.rowKey,
    this.state = UnionState.current,
    this.consummation = ConsummationStatus.consummated,
  });

  final PersonId personAId;
  final PersonId personBId;
  final int? rowKey;
  final UnionState state;
  final ConsummationStatus consummation;
}

/// Validates and plans unified add-person edits against one immutable tree.
class AddPersonPlanner {
  const AddPersonPlanner();

  AddPersonPlan plan({
    required FamilyTree tree,
    required PersonId? subjectId,
    required AddPersonDraft draft,
    PersonId? lastSavedParentId,
    ParentRole? lastSavedParentRole,
  }) {
    return _evaluate(
      tree: tree,
      subjectId: subjectId,
      draft: draft,
      lastSavedParentId: lastSavedParentId,
      lastSavedParentRole: lastSavedParentRole,
    ).plan;
  }

  _AddPersonEvaluation _evaluate({
    required FamilyTree tree,
    required PersonId? subjectId,
    required AddPersonDraft draft,
    PersonId? lastSavedParentId,
    ParentRole? lastSavedParentRole,
  }) {
    final List<AddPersonProblem> problems = <AddPersonProblem>[];
    final PeopleDirectory directory = PeopleDirectory.fromTree(
      tree,
      anchorId: subjectId,
    );
    final PeopleEntry? subjectEntry = subjectId == null
        ? null
        : directory.entryById(subjectId);
    final Person? subject = subjectId == null
        ? null
        : tree.personById(subjectId);
    final bool isFirstPerson = subjectId == null;

    if (subjectId != null && subject == null) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.subjectMissing,
          personIds: <PersonId>[subjectId],
        ),
      );
    }
    if (isFirstPerson && tree.people.isNotEmpty) {
      problems.add(
        const AddPersonProblem(AddPersonProblemCode.firstPersonTreeNotEmpty),
      );
    }

    final AddRelativeKind? relation = isFirstPerson ? null : draft.relation;
    if (!isFirstPerson && relation == null) {
      problems.add(AddPersonProblem(AddPersonProblemCode.relationRequired));
    }
    final bool childOfCenter =
        !isFirstPerson && relation != null && relation.isChildOfSubject;
    final bool parentOfCenter =
        !isFirstPerson && relation != null && relation.isParentOfSubject;
    final bool siblingOfCenter =
        !isFirstPerson && relation != null && relation.isSibling;
    final AddPersonSiblingKind siblingKind = siblingOfCenter
        ? _siblingKindForRelation(relation)
        : AddPersonSiblingKind.unspecified;
    final bool typedSibling = siblingOfCenter && siblingKind.isTyped;
    final ParentRole? centerParentRole = subject == null
        ? null
        : _roleForSex(subject.sex);
    final ParentRole? otherParentRole = !childOfCenter
        ? null
        : switch (centerParentRole) {
            ParentRole.father => ParentRole.mother,
            ParentRole.mother => ParentRole.father,
            null => null,
          };

    final AddTargetMode targetMode = isFirstPerson
        ? AddTargetMode.newPerson
        : draft.targetMode;
    final bool targetIsNew = targetMode == AddTargetMode.newPerson;
    final String trimmedName = draft.newPersonName.trim();
    final String trimmedOtherParentNewName = draft.otherParentNewName.trim();
    final Person? existingTarget =
        !targetIsNew && draft.existingTargetId != null
        ? tree.personById(draft.existingTargetId!)
        : null;
    final Person? otherParent =
        childOfCenter &&
            draft.otherParentChoice == AddPersonOtherParentChoice.existing &&
            draft.otherParentId != null
        ? tree.personById(draft.otherParentId!)
        : null;

    final List<PeopleEntry> subjectSimilar = <PeopleEntry>[];
    if (subjectEntry != null) {
      for (final PersonId peerId in subjectEntry.similarNamePeerIds) {
        final PeopleEntry? peer = directory.entryById(peerId);
        if (peer != null) {
          subjectSimilar.add(peer);
        }
      }
    }

    final List<PeopleEntry> similarNew = <PeopleEntry>[];
    if (targetIsNew && trimmedName.isNotEmpty) {
      final String normalized = normalizePersonSearchText(trimmedName);
      for (final PeopleEntry entry in directory.entries) {
        if (entry.normalizedName == normalized) {
          similarNew.add(entry);
        }
      }
    }

    final AddRelativeKind? relationOrNull = relation;
    final PersonSex? relationSex = relationOrNull?.impliedSex;
    final bool sexLocked = !isFirstPerson && relationSex != null;
    AddPersonSex effectiveSex = AddPersonSex.unset;

    if (targetIsNew) {
      if (trimmedName.isEmpty) {
        problems.add(const AddPersonProblem(AddPersonProblemCode.blankName));
      }
      if (isFirstPerson) {
        if (draft.targetSex == AddPersonSex.unset) {
          problems.add(
            const AddPersonProblem(AddPersonProblemCode.sexRequired),
          );
        }
        effectiveSex = draft.targetSex;
      } else if (relationOrNull != null) {
        if (relationSex != null) {
          if (draft.targetSex.isChosen &&
              draft.targetSex.personSex != relationSex) {
            problems.add(
              const AddPersonProblem(AddPersonProblemCode.sexRoleConflict),
            );
          }
          effectiveSex = relationSex == PersonSex.male
              ? AddPersonSex.male
              : AddPersonSex.female;
        } else {
          if (draft.targetSex == AddPersonSex.unset) {
            problems.add(
              const AddPersonProblem(AddPersonProblemCode.sexRequired),
            );
          }
          effectiveSex = draft.targetSex;
        }
      } else {
        effectiveSex = draft.targetSex;
      }
    } else {
      // Existing target mode.
      if (draft.existingTargetId == null) {
        problems.add(
          const AddPersonProblem(AddPersonProblemCode.targetMissing),
        );
      } else if (existingTarget == null) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.targetMissing,
            personIds: <PersonId>[draft.existingTargetId!],
          ),
        );
      } else if (existingTarget.id == subjectId) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.targetIsSubject,
            personIds: <PersonId>[existingTarget.id],
          ),
        );
      } else if (relationOrNull != null) {
        final PersonSex? targetSex = existingTarget.sex;
        if (relationSex != null &&
            targetSex != null &&
            targetSex != relationSex) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.sexRoleConflict,
              personIds: <PersonId>[existingTarget.id],
            ),
          );
        }
        if (relationOrNull.isParentOfSubject &&
            targetSex == null &&
            existingTarget.id != subjectId) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.unknownParentSex,
              personIds: <PersonId>[existingTarget.id],
            ),
          );
        }
      }
      effectiveSex = draft.targetSex;
    }

    // Center role checks for child relations and explicit other parent.
    final List<AddPersonRelativeRow> activeRows = targetIsNew
        ? List<AddPersonRelativeRow>.unmodifiable(draft.rows)
        : const <AddPersonRelativeRow>[];
    final AddPersonRelativeRow? fatherRow = _firstRowOfKind(
      activeRows,
      AddPersonRelativeKind.father,
    );
    final AddPersonRelativeRow? motherRow = _firstRowOfKind(
      activeRows,
      AddPersonRelativeKind.mother,
    );
    final List<AddPersonRelativeRow> fatherRows = activeRows
        .where(
          (AddPersonRelativeRow row) =>
              row.kind.isParent && row.kind == AddPersonRelativeKind.father,
        )
        .toList(growable: false);
    final List<AddPersonRelativeRow> motherRows = activeRows
        .where(
          (AddPersonRelativeRow row) =>
              row.kind.isParent && row.kind == AddPersonRelativeKind.mother,
        )
        .toList(growable: false);
    if (fatherRows.length > 1) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.duplicateParentRow,
          rowKey: fatherRows[1].key,
        ),
      );
    }
    if (motherRows.length > 1) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.duplicateParentRow,
          rowKey: motherRows[1].key,
        ),
      );
    }

    if (!isFirstPerson && subject != null) {
      if (childOfCenter && centerParentRole == null) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.unknownParentSex,
            personIds: <PersonId>[subject.id],
          ),
        );
      }
      if (childOfCenter && centerParentRole != null && targetIsNew) {
        if (_hasOppositeParentRole(tree, subject.id, centerParentRole)) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.parentRoleConflict,
              personIds: <PersonId>[subject.id],
            ),
          );
        }
      }
    }
    if (parentOfCenter && existingTarget != null) {
      final ParentRole role = relationOrNull!.directParentRole!;
      _checkExistingParentRole(
        tree: tree,
        existingTarget: existingTarget,
        subjectId: subjectId,
        role: role,
        problems: problems,
      );
    }
    if (childOfCenter && existingTarget != null && subject != null) {
      final ParentRole? role = centerParentRole;
      if (role != null) {
        if (_hasOppositeParentRole(tree, subject.id, role)) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.parentRoleConflict,
              personIds: <PersonId>[subject.id],
            ),
          );
        }
        _checkConfirmedParentConflict(
          tree: tree,
          childId: existingTarget.id,
          parentId: subject.id,
          role: role,
          problems: problems,
          allowDuplicateCheck: true,
        );
        if (otherParentRole != null) {
          switch (draft.otherParentChoice) {
            case AddPersonOtherParentChoice.unknown:
              break;
            case AddPersonOtherParentChoice.existing:
              if (otherParent != null &&
                  otherParent.id != subjectId &&
                  otherParent.id != existingTarget.id &&
                  _roleForSex(otherParent.sex) == otherParentRole &&
                  !_hasOppositeParentRole(
                    tree,
                    otherParent.id,
                    otherParentRole,
                  )) {
                _checkConfirmedParentConflict(
                  tree: tree,
                  childId: existingTarget.id,
                  parentId: otherParent.id,
                  role: otherParentRole,
                  problems: problems,
                  allowDuplicateCheck: true,
                );
              }
              break;
            case AddPersonOtherParentChoice.newPerson:
              if (trimmedOtherParentNewName.isNotEmpty) {
                for (final ParentLink link in tree.parentLinksOfChild(
                  existingTarget.id,
                )) {
                  if (!link.establishesBiologicalLineage ||
                      link.role != otherParentRole) {
                    continue;
                  }
                  problems.add(
                    AddPersonProblem(
                      AddPersonProblemCode.conflictingBiologicalParent,
                      field: AddPersonProblemField.otherParent,
                      personIds: <PersonId>[existingTarget.id, link.parentId],
                    ),
                  );
                  break;
                }
              }
              break;
          }
        }
      }
    }
    if (childOfCenter && !isFirstPerson) {
      switch (draft.otherParentChoice) {
        case AddPersonOtherParentChoice.unknown:
          break;
        case AddPersonOtherParentChoice.existing:
          if (draft.otherParentId == null) {
            problems.add(
              const AddPersonProblem(
                AddPersonProblemCode.targetMissing,
                field: AddPersonProblemField.otherParent,
              ),
            );
          } else if (otherParent == null) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.targetMissing,
                field: AddPersonProblemField.otherParent,
                personIds: <PersonId>[draft.otherParentId!],
              ),
            );
          } else {
            if (otherParent.id == subjectId) {
              problems.add(
                AddPersonProblem(
                  AddPersonProblemCode.otherParentSameAsSubject,
                  field: AddPersonProblemField.otherParent,
                  personIds: <PersonId>[otherParent.id],
                ),
              );
            }
            if (existingTarget != null && otherParent.id == existingTarget.id) {
              problems.add(
                AddPersonProblem(
                  AddPersonProblemCode.otherParentIsTarget,
                  field: AddPersonProblemField.otherParent,
                  personIds: <PersonId>[otherParent.id],
                ),
              );
            }
            final ParentRole? otherRole = _roleForSex(otherParent.sex);
            if (otherRole == null) {
              problems.add(
                AddPersonProblem(
                  AddPersonProblemCode.unknownParentSex,
                  field: AddPersonProblemField.otherParent,
                  personIds: <PersonId>[otherParent.id],
                ),
              );
            } else if (centerParentRole != null &&
                otherRole == centerParentRole &&
                otherParent.id != subjectId) {
              problems.add(
                AddPersonProblem(
                  AddPersonProblemCode.parentRoleConflict,
                  field: AddPersonProblemField.otherParent,
                  personIds: <PersonId>[otherParent.id],
                ),
              );
            }
            if (otherRole != null &&
                _hasOppositeParentRole(tree, otherParent.id, otherRole)) {
              problems.add(
                AddPersonProblem(
                  AddPersonProblemCode.parentRoleConflict,
                  field: AddPersonProblemField.otherParent,
                  personIds: <PersonId>[otherParent.id],
                ),
              );
            }
          }
          break;
        case AddPersonOtherParentChoice.newPerson:
          if (trimmedOtherParentNewName.isEmpty) {
            problems.add(
              const AddPersonProblem(
                AddPersonProblemCode.otherParentNameRequired,
                field: AddPersonProblemField.otherParentNewName,
              ),
            );
          }
          break;
      }
    }

    // Row validation (new target only).
    final Map<PersonId, int> existingRowIds = <PersonId, int>{};
    for (final AddPersonRelativeRow row in activeRows) {
      if (siblingOfCenter && row.kind.isParent) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.rowPersonConflict,
            rowKey: row.key,
          ),
        );
        continue;
      }
      if (row.isExisting) {
        final PersonId id = row.existingPersonId!;
        final Person? person = tree.personById(id);
        if (person == null) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.targetMissing,
              rowKey: row.key,
              personIds: <PersonId>[id],
            ),
          );
          continue;
        }
        if (person.id == subjectId) {
          final bool allowedCenterParentRow =
              childOfCenter &&
              row.kind.isParent &&
              centerParentRole != null &&
              row.kind.parentRole == centerParentRole;
          if (!allowedCenterParentRow) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.rowPersonConflict,
                rowKey: row.key,
                personIds: <PersonId>[id],
              ),
            );
            continue;
          }
        }
        final int? previousRowKey = existingRowIds[id];
        if (previousRowKey != null) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.duplicateRowPerson,
              rowKey: row.key,
              personIds: <PersonId>[id],
            ),
          );
          continue;
        }
        existingRowIds[id] = row.key;
        if (row.kind.isParent) {
          final ParentRole role = row.kind.parentRole!;
          if (person.sex == null) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.unknownParentSex,
                rowKey: row.key,
                personIds: <PersonId>[id],
              ),
            );
          } else if (_roleForSex(person.sex) != role) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.sexRoleConflict,
                rowKey: row.key,
                personIds: <PersonId>[id],
              ),
            );
          } else if (_hasOppositeParentRole(tree, id, role)) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.parentRoleConflict,
                rowKey: row.key,
                personIds: <PersonId>[id],
              ),
            );
          }
        } else if (row.kind.isChild || row.kind.isSibling) {
          final PersonSex required = row.kind.personSex;
          if (person.sex != null && person.sex != required) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.sexRoleConflict,
                rowKey: row.key,
                personIds: <PersonId>[id],
              ),
            );
          }
        }
      } else {
        if (row.name.trim().isEmpty) {
          problems.add(
            AddPersonProblem(AddPersonProblemCode.blankName, rowKey: row.key),
          );
        }
      }
    }

    // R02: a new person of unspecified sex cannot fill a parent role.
    if (targetIsNew && effectiveSex.personSex == null) {
      for (final AddPersonRelativeRow row in activeRows) {
        if (row.kind.isChild) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.unknownParentSex,
              rowKey: row.key,
            ),
          );
          break;
        }
      }
    }

    // Parent pair resolution and unification with the other-parent selection.
    final _ParentResolution parents = _resolvePreviewParents(
      isFirstPerson: isFirstPerson,
      targetIsNew: targetIsNew,
      childOfCenter: childOfCenter,
      subject: subject,
      subjectId: subjectId,
      centerParentRole: centerParentRole,
      fatherRow: fatherRow,
      motherRow: motherRow,
      draft: draft,
      otherParent: otherParent,
      trimmedOtherParentNewName: trimmedOtherParentNewName,
      tree: tree,
      problems: problems,
    );

    final bool canLinkParentsAsSpouse =
        !siblingOfCenter &&
        targetIsNew &&
        parents.fatherKey != null &&
        parents.motherKey != null &&
        parents.fatherKey != parents.motherKey;
    final bool willCreateParentsUnion =
        canLinkParentsAsSpouse && draft.linkParentsAsCurrentSpouse;

    final List<AddOtherParentPartnerOption> otherParentPartners =
        childOfCenter && subject != null
        ? _otherParentPartners(
            tree: tree,
            subjectId: subjectId,
            otherParentRole: otherParentRole,
          )
        : const <AddOtherParentPartnerOption>[];
    final List<AddOtherParentCoParentOption> otherParentCoParents =
        childOfCenter && subject != null
        ? _otherParentCoParents(
            tree: tree,
            subjectId: subjectId,
            otherParentRole: otherParentRole,
            partnerIds: <PersonId>{
              for (final AddOtherParentPartnerOption option
                  in otherParentPartners)
                option.personId,
            },
          )
        : const <AddOtherParentCoParentOption>[];
    final List<PeopleEntry> similarOtherParentNew =
        childOfCenter &&
            draft.otherParentChoice == AddPersonOtherParentChoice.newPerson &&
            trimmedOtherParentNewName.isNotEmpty
        ? _similarOtherParentNewEntries(
            directory: directory,
            trimmedName: trimmedOtherParentNewName,
            subjectId: subjectId,
            existingTargetId: existingTarget?.id,
            otherParentRole: otherParentRole,
          )
        : const <PeopleEntry>[];
    final bool otherParentIsValidExisting =
        draft.otherParentChoice == AddPersonOtherParentChoice.existing &&
        otherParent != null &&
        otherParent.id != subjectId &&
        (existingTarget == null || otherParent.id != existingTarget.id) &&
        otherParentRole != null &&
        _roleForSex(otherParent.sex) == otherParentRole &&
        !_hasOppositeParentRole(tree, otherParent.id, otherParentRole);
    final bool otherParentIsValidNew =
        draft.otherParentChoice == AddPersonOtherParentChoice.newPerson &&
        otherParentRole != null &&
        trimmedOtherParentNewName.isNotEmpty;
    final bool canLinkOtherParentsAsSpouse =
        childOfCenter && (otherParentIsValidExisting || otherParentIsValidNew);
    final bool otherParentHasExistingCurrentUnion =
        otherParentIsValidExisting &&
        tree
            .unionsOf(subjectId!)
            .any(
              (UnionPeriod union) =>
                  union.isCurrent &&
                  union.involves(subjectId) &&
                  union.involves(otherParent.id),
            );
    final bool willCreateOtherParentsUnion =
        canLinkOtherParentsAsSpouse &&
        draft.linkParentsAsCurrentSpouse &&
        !otherParentHasExistingCurrentUnion;
    final PersonSex? otherParentNewSex =
        childOfCenter && otherParentRole != null
        ? (otherParentRole == ParentRole.mother
              ? PersonSex.female
              : PersonSex.male)
        : null;
    final String? fatherDisplayName = _previewParentName(
      tree: tree,
      key: parents.fatherKey,
      rows: activeRows,
      subject: subject,
      subjectId: subjectId,
      isCenterLocked:
          childOfCenter &&
          centerParentRole == ParentRole.father &&
          parents.fatherIsSubject,
      trimmedOtherParentNewName: trimmedOtherParentNewName,
    );
    final String? motherDisplayName = _previewParentName(
      tree: tree,
      key: parents.motherKey,
      rows: activeRows,
      subject: subject,
      subjectId: subjectId,
      isCenterLocked:
          childOfCenter &&
          centerParentRole == ParentRole.mother &&
          parents.motherIsSubject,
      trimmedOtherParentNewName: trimmedOtherParentNewName,
    );

    final List<AddRelativeSiblingSuggestion> suggestions =
        isFirstPerson ||
            subjectEntry == null ||
            lastSavedParentId == null ||
            lastSavedParentRole == null
        ? const <AddRelativeSiblingSuggestion>[]
        : _siblingSuggestions(
            tree: tree,
            subjectId: subjectId,
            parentId: lastSavedParentId,
            parentRole: lastSavedParentRole,
          );

    final _SharedParentResolution sharedParents = _resolveSharedParents(
      tree: tree,
      subject: subject,
      subjectId: subjectId,
      siblingOfCenter: siblingOfCenter,
      siblingKind: siblingKind,
      targetIsNew: targetIsNew,
      existingTarget: existingTarget,
      draft: draft,
      problems: problems,
    );

    // Build the candidate tree only when cheap checks pass.
    FamilyTree? candidateTree;
    PersonId? createdPersonId;
    PersonId? linkedPersonId;
    PersonId? savedOtherParentId;
    List<MahramClaimWarning> claimWarnings = const <MahramClaimWarning>[];
    if (problems.isEmpty) {
      final _BuildResult build = _buildCandidate(
        tree: tree,
        subjectId: subjectId,
        subject: subject,
        draft: draft,
        relation: relationOrNull,
        targetMode: targetMode,
        existingTarget: existingTarget,
        trimmedName: trimmedName,
        trimmedOtherParentNewName: trimmedOtherParentNewName,
        effectiveSex: effectiveSex,
        activeRows: activeRows,
        centerParentRole: centerParentRole,
        childOfCenter: childOfCenter,
        parents: parents,
        otherParent: otherParent,
        siblingOfCenter: siblingOfCenter,
        siblingKind: siblingKind,
        sharedParents: sharedParents,
      );
      claimWarnings = build.claimWarnings;
      if (build.problems.isNotEmpty) {
        problems.addAll(build.problems);
      } else {
        candidateTree = build.tree;
        createdPersonId = build.createdPersonId;
        linkedPersonId = build.linkedPersonId;
        savedOtherParentId = build.savedOtherParentId;
      }
    }

    final bool sharedParentGuidance =
        typedSibling &&
        sharedParents.slots.any(
          (AddPersonSharedParentSlot slot) =>
              !slot.pinned &&
              slot.choice == AddPersonSharedParentChoice.unknown,
        );
    bool sharedParentUnderReview = false;
    final PersonId? resolvedTargetId = existingTarget?.id ?? createdPersonId;
    if (candidateTree != null && siblingOfCenter && resolvedTargetId != null) {
      for (final RelationClaim claim in candidateTree.claims) {
        final bool betweenPair =
            (claim.subjectId == subjectId &&
                claim.relativeId == resolvedTargetId) ||
            (claim.subjectId == resolvedTargetId &&
                claim.relativeId == subjectId);
        if (betweenPair && claim.status == ClaimStatus.underReview) {
          sharedParentUnderReview = true;
          break;
        }
      }
    }

    final AddPersonPlan plan = AddPersonPlan(
      treeId: tree.id,
      subjectId: subjectId,
      subjectEntry: subjectEntry,
      subjectSimilarEntries: List<PeopleEntry>.unmodifiable(subjectSimilar),
      isFirstPerson: isFirstPerson,
      relation: relation,
      targetMode: targetMode,
      existingTarget: existingTarget,
      trimmedNewName: trimmedName,
      targetSex: draft.targetSex,
      effectiveSex: effectiveSex,
      sexLocked: sexLocked,
      otherParentChoice: draft.otherParentChoice,
      otherParent: otherParent,
      otherParentRole: otherParentRole,
      otherParentPartners: List<AddOtherParentPartnerOption>.unmodifiable(
        otherParentPartners,
      ),
      otherParentCoParents: List<AddOtherParentCoParentOption>.unmodifiable(
        otherParentCoParents,
      ),
      trimmedOtherParentNewName: trimmedOtherParentNewName,
      otherParentNewSimilarEntries: List<PeopleEntry>.unmodifiable(
        similarOtherParentNew,
      ),
      otherParentNewSex: otherParentNewSex,
      canLinkOtherParentsAsSpouse: canLinkOtherParentsAsSpouse,
      willCreateOtherParentsUnion: willCreateOtherParentsUnion,
      otherParentHasExistingCurrentUnion: otherParentHasExistingCurrentUnion,
      rows: activeRows,
      fatherDisplayName: fatherDisplayName,
      motherDisplayName: motherDisplayName,
      canLinkParentsAsSpouse: canLinkParentsAsSpouse,
      willCreateParentsUnion: willCreateParentsUnion,
      similarNewNameEntries: List<PeopleEntry>.unmodifiable(similarNew),
      problems: List<AddPersonProblem>.unmodifiable(problems),
      canSave: problems.isEmpty && candidateTree != null,
      siblingSuggestions: List<AddRelativeSiblingSuggestion>.unmodifiable(
        suggestions,
      ),
      requiredSharedParentRoles: List<ParentRole>.unmodifiable(
        sharedParents.requiredRoles,
      ),
      pinnedSharedParentIds: Map<ParentRole, PersonId>.unmodifiable(
        sharedParents.pinnedIds,
      ),
      sharedParentSlots: List<AddPersonSharedParentSlot>.unmodifiable(
        sharedParents.slots,
      ),
      missingSharedParentRoles: List<ParentRole>.unmodifiable(
        sharedParents.missingRoles,
      ),
      pendingSharedParentNewNames: Map<ParentRole, String>.unmodifiable(
        sharedParents.newPersonNames,
      ),
      claimWarnings: List<MahramClaimWarning>.unmodifiable(claimWarnings),
    );
    return _AddPersonEvaluation(
      plan,
      candidateTree,
      createdPersonId,
      linkedPersonId,
      savedOtherParentId: savedOtherParentId,
      sharedParentGuidance: sharedParentGuidance,
      sharedParentUnderReview: sharedParentUnderReview,
    );
  }

  _SharedParentResolution _resolveSharedParents({
    required FamilyTree tree,
    required Person? subject,
    required PersonId? subjectId,
    required bool siblingOfCenter,
    required AddPersonSiblingKind siblingKind,
    required bool targetIsNew,
    required Person? existingTarget,
    required AddPersonDraft draft,
    required List<AddPersonProblem> problems,
  }) {
    if (!siblingOfCenter ||
        !siblingKind.isTyped ||
        subject == null ||
        subjectId == null) {
      return const _SharedParentResolution();
    }
    final List<ParentRole> requiredRoles = requiredSharedParentRoles(
      siblingKind,
    );
    if (!targetIsNew && existingTarget == null) {
      // The section is hidden until an existing target is chosen; do not
      // surface shared-parent errors before that.
      return _SharedParentResolution(requiredRoles: requiredRoles);
    }
    final Map<ParentRole, PersonId> pinnedIds = <ParentRole, PersonId>{};
    final Map<ParentRole, PersonId> existingIds = <ParentRole, PersonId>{};
    final Map<ParentRole, String> newNames = <ParentRole, String>{};
    final Map<ParentRole, AddPersonSharedParentChoice> slotChoices =
        <ParentRole, AddPersonSharedParentChoice>{};
    final Map<ParentRole, PersonId?> slotPersonIds = <ParentRole, PersonId?>{};
    final Map<ParentRole, String?> slotDisplayNames = <ParentRole, String?>{};
    final Map<ParentRole, String> slotNewNames = <ParentRole, String>{};
    final Map<ParentRole, List<AddPersonProblem>> roleProblems =
        <ParentRole, List<AddPersonProblem>>{
          for (final ParentRole role in requiredRoles)
            role: <AddPersonProblem>[],
        };
    final List<ParentRole> missingRoles = <ParentRole>[];

    AddPersonProblemField roleField(ParentRole role) =>
        role == ParentRole.father
        ? AddPersonProblemField.sharedFather
        : AddPersonProblemField.sharedMother;
    AddPersonProblemField roleNewNameField(ParentRole role) =>
        role == ParentRole.father
        ? AddPersonProblemField.sharedFatherNewName
        : AddPersonProblemField.sharedMotherNewName;

    PersonId? confirmedParent(PersonId childId, ParentRole role) {
      for (final ParentLink link in tree.parentLinksOfChild(childId)) {
        if (link.establishesBiologicalLineage && link.role == role) {
          return link.parentId;
        }
      }
      return null;
    }

    void addRoleProblem(ParentRole role, AddPersonProblem problem) {
      roleProblems[role]!.add(problem);
      problems.add(problem);
    }

    for (final ParentRole role in requiredRoles) {
      final PersonId? centerParent = confirmedParent(subjectId, role);
      final PersonId? targetParent = !targetIsNew && existingTarget != null
          ? confirmedParent(existingTarget.id, role)
          : null;
      if (centerParent != null && targetParent != null) {
        if (centerParent == targetParent) {
          pinnedIds[role] = centerParent;
          slotChoices[role] = AddPersonSharedParentChoice.existing;
          slotPersonIds[role] = centerParent;
          slotDisplayNames[role] = tree.personById(centerParent)?.displayName;
          continue;
        }
        addRoleProblem(
          role,
          AddPersonProblem(
            AddPersonProblemCode.conflictingBiologicalParent,
            field: roleField(role),
            personIds: <PersonId>[
              subjectId,
              if (existingTarget != null) existingTarget.id,
              centerParent,
              targetParent,
            ],
          ),
        );
        slotChoices[role] = AddPersonSharedParentChoice.unset;
        continue;
      }
      if (centerParent != null || targetParent != null) {
        final PersonId pinned = centerParent ?? targetParent!;
        pinnedIds[role] = pinned;
        slotChoices[role] = AddPersonSharedParentChoice.existing;
        slotPersonIds[role] = pinned;
        slotDisplayNames[role] = tree.personById(pinned)?.displayName;
        continue;
      }

      final AddPersonSharedParentChoice choice = role == ParentRole.father
          ? draft.sharedFatherChoice
          : draft.sharedMotherChoice;
      final PersonId? chosenId = role == ParentRole.father
          ? draft.sharedFatherId
          : draft.sharedMotherId;
      final String chosenNewName = role == ParentRole.father
          ? draft.sharedFatherNewName
          : draft.sharedMotherNewName;
      final String trimmedNewName = chosenNewName.trim();
      slotChoices[role] = choice;
      switch (choice) {
        case AddPersonSharedParentChoice.unset:
          missingRoles.add(role);
          addRoleProblem(
            role,
            AddPersonProblem(
              AddPersonProblemCode.sharedParentRequired,
              field: roleField(role),
            ),
          );
        case AddPersonSharedParentChoice.unknown:
          break;
        case AddPersonSharedParentChoice.existing:
          slotPersonIds[role] = chosenId;
          final Person? chosen = chosenId == null
              ? null
              : tree.personById(chosenId);
          if (chosenId == null || chosen == null) {
            addRoleProblem(
              role,
              AddPersonProblem(
                AddPersonProblemCode.targetMissing,
                field: roleField(role),
                personIds: <PersonId>[?chosenId],
              ),
            );
            break;
          }
          slotDisplayNames[role] = chosen.displayName;
          if (chosen.id == subjectId) {
            addRoleProblem(
              role,
              AddPersonProblem(
                AddPersonProblemCode.sharedParentIsCenter,
                field: roleField(role),
                personIds: <PersonId>[chosen.id],
              ),
            );
            break;
          }
          if (existingTarget != null && chosen.id == existingTarget.id) {
            addRoleProblem(
              role,
              AddPersonProblem(
                AddPersonProblemCode.sharedParentIsTarget,
                field: roleField(role),
                personIds: <PersonId>[chosen.id],
              ),
            );
            break;
          }
          final PersonSex? chosenSex = chosen.sex;
          if (chosenSex == null) {
            addRoleProblem(
              role,
              AddPersonProblem(
                AddPersonProblemCode.unknownParentSex,
                field: roleField(role),
                personIds: <PersonId>[chosen.id],
              ),
            );
            break;
          }
          if (_roleForSex(chosenSex) != role) {
            addRoleProblem(
              role,
              AddPersonProblem(
                AddPersonProblemCode.sexRoleConflict,
                field: roleField(role),
                personIds: <PersonId>[chosen.id],
              ),
            );
            break;
          }
          if (_hasOppositeParentRole(tree, chosen.id, role)) {
            addRoleProblem(
              role,
              AddPersonProblem(
                AddPersonProblemCode.parentRoleConflict,
                field: roleField(role),
                personIds: <PersonId>[chosen.id],
              ),
            );
            break;
          }
          existingIds[role] = chosen.id;
        case AddPersonSharedParentChoice.newPerson:
          slotNewNames[role] = trimmedNewName;
          if (trimmedNewName.isEmpty) {
            addRoleProblem(
              role,
              AddPersonProblem(
                AddPersonProblemCode.sharedParentNameRequired,
                field: roleNewNameField(role),
              ),
            );
          } else {
            newNames[role] = trimmedNewName;
          }
      }
    }

    // A single existing person cannot fill both parent roles.
    if (requiredRoles.contains(ParentRole.father) &&
        requiredRoles.contains(ParentRole.mother)) {
      final PersonId? fatherId =
          pinnedIds[ParentRole.father] ??
          existingIds[ParentRole.father] ??
          (slotChoices[ParentRole.father] ==
                  AddPersonSharedParentChoice.existing
              ? slotPersonIds[ParentRole.father]
              : null);
      final PersonId? motherId =
          pinnedIds[ParentRole.mother] ??
          existingIds[ParentRole.mother] ??
          (slotChoices[ParentRole.mother] ==
                  AddPersonSharedParentChoice.existing
              ? slotPersonIds[ParentRole.mother]
              : null);
      if (fatherId != null && fatherId == motherId) {
        final PersonId duplicateId = fatherId;
        final bool motherPinned = pinnedIds.containsKey(ParentRole.mother);
        final bool fatherPinned = pinnedIds.containsKey(ParentRole.father);
        final ParentRole blameRole = motherPinned && !fatherPinned
            ? ParentRole.father
            : ParentRole.mother;
        final Person? duplicatePerson = tree.personById(duplicateId);
        final ParentRole oppositeRole = blameRole == ParentRole.father
            ? ParentRole.mother
            : ParentRole.father;
        final bool oppositeLinkExists =
            duplicatePerson != null &&
            _hasOppositeParentRole(tree, duplicateId, oppositeRole);
        final AddPersonProblem conflicting = AddPersonProblem(
          oppositeLinkExists
              ? AddPersonProblemCode.parentRoleConflict
              : AddPersonProblemCode.sharedParentDuplicate,
          field: roleField(blameRole),
          personIds: <PersonId>[duplicateId, subjectId],
        );
        roleProblems[blameRole]!.add(conflicting);
        problems.add(conflicting);
      }
    }

    final List<AddPersonSharedParentSlot> slots = <AddPersonSharedParentSlot>[];
    for (final ParentRole role in requiredRoles) {
      final AddPersonSharedParentChoice choice =
          slotChoices[role] ?? AddPersonSharedParentChoice.unset;
      final bool pinned = pinnedIds.containsKey(role);
      slots.add(
        AddPersonSharedParentSlot(
          role: role,
          choice: pinned ? AddPersonSharedParentChoice.existing : choice,
          pinned: pinned,
          personId: pinned ? pinnedIds[role] : slotPersonIds[role],
          displayName: slotDisplayNames[role],
          trimmedNewName: slotNewNames[role] ?? '',
          problems: List<AddPersonProblem>.unmodifiable(
            roleProblems[role] ?? const <AddPersonProblem>[],
          ),
        ),
      );
    }

    return _SharedParentResolution(
      requiredRoles: requiredRoles,
      pinnedIds: pinnedIds,
      existingIds: existingIds,
      newPersonNames: newNames,
      slots: slots,
      missingRoles: missingRoles,
      problems: const <AddPersonProblem>[],
    );
  }

  void _checkExistingParentRole({
    required FamilyTree tree,
    required Person existingTarget,
    required PersonId subjectId,
    required ParentRole role,
    required List<AddPersonProblem> problems,
  }) {
    final PersonSex? sex = existingTarget.sex;
    if (sex == null) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.unknownParentSex,
          personIds: <PersonId>[existingTarget.id],
        ),
      );
    } else if (_roleForSex(sex) != role) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.sexRoleConflict,
          personIds: <PersonId>[existingTarget.id],
        ),
      );
    }
    if (_hasOppositeParentRole(tree, existingTarget.id, role)) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.parentRoleConflict,
          personIds: <PersonId>[existingTarget.id],
        ),
      );
    }
    _checkConfirmedParentConflict(
      tree: tree,
      childId: subjectId,
      parentId: existingTarget.id,
      role: role,
      problems: problems,
      allowDuplicateCheck: true,
    );
  }

  void _checkConfirmedParentConflict({
    required FamilyTree tree,
    required PersonId childId,
    required PersonId parentId,
    required ParentRole role,
    required List<AddPersonProblem> problems,
    required bool allowDuplicateCheck,
  }) {
    for (final ParentLink link in tree.parentLinksOfChild(childId)) {
      if (!link.establishesBiologicalLineage || link.role != role) {
        continue;
      }
      if (link.parentId == parentId) {
        if (allowDuplicateCheck) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.duplicateParentLink,
              personIds: <PersonId>[parentId, childId],
            ),
          );
        }
      } else {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.conflictingBiologicalParent,
            personIds: <PersonId>[childId, link.parentId, parentId],
          ),
        );
      }
    }
  }

  _ParentResolution _resolvePreviewParents({
    required bool isFirstPerson,
    required bool targetIsNew,
    required bool childOfCenter,
    required Person? subject,
    required PersonId? subjectId,
    required ParentRole? centerParentRole,
    required AddPersonRelativeRow? fatherRow,
    required AddPersonRelativeRow? motherRow,
    required AddPersonDraft draft,
    required Person? otherParent,
    required String trimmedOtherParentNewName,
    required FamilyTree tree,
    required List<AddPersonProblem> problems,
  }) {
    if (!targetIsNew) {
      return const _ParentResolution();
    }
    Object? fatherKey;
    Object? motherKey;
    bool fatherIsSubject = false;
    bool motherIsSubject = false;
    final bool hasFatherRow = fatherRow != null;
    final bool hasMotherRow = motherRow != null;

    AddPersonRelativeRow? oppositeRow;
    if (childOfCenter && centerParentRole != null) {
      final bool centerIsFather = centerParentRole == ParentRole.father;
      final AddPersonRelativeRow? matchingRow = centerIsFather
          ? fatherRow
          : motherRow;
      if (matchingRow != null) {
        if (matchingRow.isExisting &&
            matchingRow.existingPersonId == subjectId) {
          // Same center person in the locked parent row: one link only.
        } else {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.conflictingBiologicalParent,
              rowKey: matchingRow.key,
              personIds: <PersonId>[?subjectId],
            ),
          );
        }
      }
      oppositeRow = centerIsFather ? motherRow : fatherRow;
      Object? oppositeKey;
      if (oppositeRow != null) {
        switch (draft.otherParentChoice) {
          case AddPersonOtherParentChoice.unknown:
            oppositeKey = oppositeRow.isExisting
                ? oppositeRow.existingPersonId!
                : _rowKeyMarker(oppositeRow.key);
            break;
          case AddPersonOtherParentChoice.existing:
            if (oppositeRow.isExisting &&
                draft.otherParentId != null &&
                oppositeRow.existingPersonId == draft.otherParentId) {
              oppositeKey = draft.otherParentId;
            } else {
              problems.add(
                AddPersonProblem(
                  AddPersonProblemCode.conflictingBiologicalParent,
                  rowKey: oppositeRow.key,
                  personIds: <PersonId>[
                    if (draft.otherParentId != null) draft.otherParentId!,
                  ],
                ),
              );
            }
            break;
          case AddPersonOtherParentChoice.newPerson:
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.conflictingBiologicalParent,
                rowKey: oppositeRow.key,
                personIds: <PersonId>[
                  if (oppositeRow.isExisting) oppositeRow.existingPersonId!,
                ],
              ),
            );
            break;
        }
      } else {
        switch (draft.otherParentChoice) {
          case AddPersonOtherParentChoice.unknown:
            break;
          case AddPersonOtherParentChoice.existing:
            if (draft.otherParentId != null) {
              oppositeKey = draft.otherParentId;
            }
            break;
          case AddPersonOtherParentChoice.newPerson:
            if (trimmedOtherParentNewName.isNotEmpty) {
              oppositeKey = const _NewOtherParentMarker();
            }
            break;
        }
      }
      if (oppositeKey != null) {
        if (centerIsFather) {
          motherKey = oppositeKey;
        } else {
          fatherKey = oppositeKey;
        }
      }
      if (centerIsFather) {
        fatherKey = subjectId;
        fatherIsSubject = true;
      } else {
        motherKey = subjectId;
        motherIsSubject = true;
      }
    } else {
      if (hasFatherRow) {
        fatherKey = fatherRow.isExisting
            ? fatherRow.existingPersonId!
            : _rowKeyMarker(fatherRow.key);
      }
      if (hasMotherRow) {
        motherKey = motherRow.isExisting
            ? motherRow.existingPersonId!
            : _rowKeyMarker(motherRow.key);
      }
    }

    if (fatherKey != null &&
        motherKey != null &&
        fatherKey.runtimeType == motherKey.runtimeType &&
        fatherKey is PersonId &&
        fatherKey == motherKey) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.duplicateRowPerson,
          rowKey: motherRow?.key ?? fatherRow?.key,
          personIds: <PersonId>[fatherKey],
        ),
      );
    }

    return _ParentResolution(
      fatherKey: fatherKey,
      motherKey: motherKey,
      fatherIsSubject: fatherIsSubject,
      motherIsSubject: motherIsSubject,
    );
  }

  String? _previewParentName({
    required FamilyTree tree,
    required Object? key,
    required List<AddPersonRelativeRow> rows,
    required Person? subject,
    required PersonId? subjectId,
    required bool isCenterLocked,
    required String trimmedOtherParentNewName,
  }) {
    if (key == null) {
      return null;
    }
    if (key is PersonId) {
      if (isCenterLocked && key == subjectId) {
        return subject?.displayName;
      }
      return tree.personById(key)?.displayName;
    }
    if (key is _RowKeyMarker) {
      for (final AddPersonRelativeRow row in rows) {
        if (row.key == key.value) {
          return row.name.trim();
        }
      }
    }
    if (key is _NewOtherParentMarker) {
      return trimmedOtherParentNewName;
    }
    return null;
  }

  List<AddOtherParentPartnerOption> _otherParentPartners({
    required FamilyTree tree,
    required PersonId subjectId,
    required ParentRole? otherParentRole,
  }) {
    final Map<PersonId, AddOtherParentPartnerOption> best =
        <PersonId, AddOtherParentPartnerOption>{};
    for (final UnionPeriod union in tree.unionsOf(subjectId)) {
      final PersonId? partnerId = union.partnerOf(subjectId);
      if (partnerId == null || partnerId == subjectId) {
        continue;
      }
      final Person? partner = tree.personById(partnerId);
      if (partner == null || partner.id == subjectId) {
        continue;
      }
      final AddPersonProblemCode? disabledReason = _otherParentDisabledReason(
        tree: tree,
        person: partner,
        requiredRole: otherParentRole,
      );
      final AddOtherParentPartnerOption candidate = AddOtherParentPartnerOption(
        personId: partner.id,
        displayName: partner.displayName,
        unionId: union.id,
        unionState: union.state,
        enabled: disabledReason == null,
        disabledReason: disabledReason,
      );
      final AddOtherParentPartnerOption? existing = best[partnerId];
      if (existing == null) {
        best[partnerId] = candidate;
        continue;
      }
      final int stateCompare = _unionStatePriority(candidate.unionState)
          .compareTo(_unionStatePriority(existing.unionState));
      final bool better =
          stateCompare < 0 ||
          (stateCompare == 0 &&
              _compareNaturalIds(
                    candidate.unionId.value,
                    existing.unionId.value,
                  ) <
                  0);
      if (better) {
        best[partnerId] = candidate;
      }
    }
    final List<AddOtherParentPartnerOption> options = best.values.toList();
    options.sort((
      AddOtherParentPartnerOption first,
      AddOtherParentPartnerOption second,
    ) {
      final int stateCompare = _unionStatePriority(first.unionState)
          .compareTo(_unionStatePriority(second.unionState));
      if (stateCompare != 0) {
        return stateCompare;
      }
      final int unionCompare = _compareNaturalIds(
        first.unionId.value,
        second.unionId.value,
      );
      if (unionCompare != 0) {
        return unionCompare;
      }
      return _compareNaturalIds(first.personId.value, second.personId.value);
    });
    return options;
  }

  List<AddOtherParentCoParentOption> _otherParentCoParents({
    required FamilyTree tree,
    required PersonId subjectId,
    required ParentRole? otherParentRole,
    required Set<PersonId> partnerIds,
  }) {
    if (otherParentRole == null) {
      return const <AddOtherParentCoParentOption>[];
    }
    final Map<PersonId, ParentRole> roles = <PersonId, ParentRole>{};
    final Map<PersonId, String> normalizedNames = <PersonId, String>{};
    for (final ParentLink link in tree.parentLinksOfParent(subjectId)) {
      if (!link.establishesBiologicalLineage ||
          link.status != ParentLinkStatus.confirmed) {
        continue;
      }
      for (final ParentLink other in tree.parentLinksOfChild(link.childId)) {
        if (!other.establishesBiologicalLineage ||
            other.status != ParentLinkStatus.confirmed) {
          continue;
        }
        if (other.parentId == subjectId || other.parentId == link.parentId) {
          continue;
        }
        if (other.role == link.role) {
          continue;
        }
        if (partnerIds.contains(other.parentId)) {
          continue;
        }
        final Person? person = tree.personById(other.parentId);
        if (person == null || person.id == subjectId) {
          continue;
        }
        roles.putIfAbsent(person.id, () => other.role);
        normalizedNames.putIfAbsent(
          person.id,
          () => normalizePersonSearchText(person.displayName),
        );
      }
    }
    final List<AddOtherParentCoParentOption> options =
        <AddOtherParentCoParentOption>[];
    for (final MapEntry<PersonId, ParentRole> entry in roles.entries) {
      final Person person = tree.personById(entry.key)!;
      final AddPersonProblemCode? disabledReason = _otherParentDisabledReason(
        tree: tree,
        person: person,
        requiredRole: otherParentRole,
      );
      options.add(
        AddOtherParentCoParentOption(
          personId: person.id,
          displayName: person.displayName,
          role: entry.value,
          enabled: disabledReason == null,
          disabledReason: disabledReason,
        ),
      );
    }
    options.sort((
      AddOtherParentCoParentOption first,
      AddOtherParentCoParentOption second,
    ) {
      final int nameCompare = normalizedNames[first.personId]!.compareTo(
        normalizedNames[second.personId]!,
      );
      if (nameCompare != 0) {
        return nameCompare;
      }
      return _compareNaturalIds(first.personId.value, second.personId.value);
    });
    return options;
  }

  AddPersonProblemCode? _otherParentDisabledReason({
    required FamilyTree tree,
    required Person person,
    required ParentRole? requiredRole,
  }) {
    if (requiredRole == null) {
      return AddPersonProblemCode.unknownParentSex;
    }
    final ParentRole? sexRole = _roleForSex(person.sex);
    if (sexRole == null) {
      return AddPersonProblemCode.unknownParentSex;
    }
    if (sexRole != requiredRole) {
      return AddPersonProblemCode.parentRoleConflict;
    }
    if (_hasOppositeParentRole(tree, person.id, requiredRole)) {
      return AddPersonProblemCode.parentRoleConflict;
    }
    return null;
  }

  List<PeopleEntry> _similarOtherParentNewEntries({
    required PeopleDirectory directory,
    required String trimmedName,
    required PersonId? subjectId,
    required PersonId? existingTargetId,
    required ParentRole? otherParentRole,
  }) {
    final String normalized = normalizePersonSearchText(trimmedName);
    if (normalized.isEmpty || otherParentRole == null) {
      return const <PeopleEntry>[];
    }
    final List<PeopleEntry> result = <PeopleEntry>[];
    for (final PeopleEntry entry in directory.entries) {
      if (entry.normalizedName != normalized) {
        continue;
      }
      if (entry.person.id == subjectId || entry.person.id == existingTargetId) {
        continue;
      }
      // A same-name suggestion is only actionable when the existing person's
      // recorded sex fits the required parent role; never infer sex from name.
      if (_roleForSex(entry.person.sex) != otherParentRole) {
        continue;
      }
      result.add(entry);
    }
    result.sort(
      (PeopleEntry first, PeopleEntry second) =>
          _compareNaturalIds(first.person.id.value, second.person.id.value),
    );
    return result;
  }

  _BuildResult _buildCandidate({
    required FamilyTree tree,
    required PersonId? subjectId,
    required Person? subject,
    required AddPersonDraft draft,
    required AddRelativeKind? relation,
    required AddTargetMode targetMode,
    required Person? existingTarget,
    required String trimmedName,
    required String trimmedOtherParentNewName,
    required AddPersonSex effectiveSex,
    required List<AddPersonRelativeRow> activeRows,
    required ParentRole? centerParentRole,
    required bool childOfCenter,
    required _ParentResolution parents,
    required Person? otherParent,
    required bool siblingOfCenter,
    required AddPersonSiblingKind siblingKind,
    required _SharedParentResolution sharedParents,
  }) {
    final List<AddPersonProblem> problems = <AddPersonProblem>[];
    final List<Person> people = List<Person>.of(tree.people);
    final List<ParentLink> parentLinks = List<ParentLink>.of(tree.parentLinks);
    final List<UnionPeriod> unions = List<UnionPeriod>.of(tree.unions);
    final List<BreastfeedingLink> breastfeedingLinks =
        List<BreastfeedingLink>.of(tree.breastfeedingLinks);
    final List<RelationClaim> claims = List<RelationClaim>.of(tree.claims);
    final Map<PersonId, Person> peopleById = <PersonId, Person>{
      for (final Person person in people) person.id: person,
    };
    final Set<PersonId> usedPersonIds = <PersonId>{...peopleById.keys};

    PersonId nextPersonId() {
      int index = 1;
      while (usedPersonIds.contains(PersonId('p$index'))) {
        index++;
      }
      final PersonId id = PersonId('p$index');
      usedPersonIds.add(id);
      return id;
    }

    PersonId addPerson(String name, PersonSex? sex) {
      final PersonId id = nextPersonId();
      final Person person = Person(id: id, displayName: name, sex: sex);
      people.add(person);
      peopleById[id] = person;
      return id;
    }

    final bool targetIsNew = targetMode == AddTargetMode.newPerson;
    final bool isFirstPerson = subjectId == null;
    final PersonId? centerId = subjectId;
    PersonId? createdPersonId;
    PersonId? linkedPersonId;
    late final PersonId targetId;
    if (targetIsNew) {
      targetId = addPerson(trimmedName, effectiveSex.personSex);
      createdPersonId = targetId;
      linkedPersonId = targetId;
    } else {
      targetId = existingTarget!.id;
      linkedPersonId = targetId;
    }

    // Shared parents of a typed sibling are allocated right after the new
    // target (father first, then mother) so pN allocation stays deterministic.
    final Map<ParentRole, PersonId> sharedParentIds = <ParentRole, PersonId>{
      ...sharedParents.pinnedIds,
      ...sharedParents.existingIds,
    };
    for (final ParentRole role in <ParentRole>[
      ParentRole.father,
      ParentRole.mother,
    ]) {
      if (!sharedParents.requiredRoles.contains(role) ||
          sharedParents.pinnedIds.containsKey(role)) {
        continue;
      }
      final String? newName = sharedParents.newPersonNames[role];
      if (newName != null && newName.isNotEmpty) {
        sharedParentIds[role] = addPerson(
          newName,
          role == ParentRole.father ? PersonSex.male : PersonSex.female,
        );
      }
    }

    final ParentRole? otherParentRole = centerParentRole == null
        ? null
        : (centerParentRole == ParentRole.father
              ? ParentRole.mother
              : ParentRole.father);
    final PersonSex? newOtherParentSex = switch (otherParentRole) {
      ParentRole.father => PersonSex.male,
      ParentRole.mother => PersonSex.female,
      null => null,
    };
    PersonId? newOtherParentId;
    if (childOfCenter &&
        draft.otherParentChoice == AddPersonOtherParentChoice.newPerson &&
        trimmedOtherParentNewName.isNotEmpty &&
        newOtherParentSex != null) {
      newOtherParentId = addPerson(
        trimmedOtherParentNewName,
        newOtherParentSex,
      );
    }
    final PersonId? savedOtherParentId = !childOfCenter
        ? null
        : switch (draft.otherParentChoice) {
            AddPersonOtherParentChoice.unknown => null,
            AddPersonOtherParentChoice.existing => otherParent?.id,
            AddPersonOtherParentChoice.newPerson => newOtherParentId,
          };

    final Map<int, PersonId> rowPersonIds = <int, PersonId>{};
    PersonId resolveRow(AddPersonRelativeRow row) {
      final PersonId? existing = row.existingPersonId;
      if (existing != null) {
        rowPersonIds[row.key] = existing;
        return existing;
      }
      final PersonId? cached = rowPersonIds[row.key];
      if (cached != null) {
        return cached;
      }
      final PersonId id = addPerson(row.name.trim(), row.kind.personSex);
      rowPersonIds[row.key] = id;
      return id;
    }

    // Allocate new people in deterministic order: father, mother, siblings in
    // display order, then children in display order.
    final AddPersonRelativeRow? fatherRow = _firstRowOfKind(
      targetIsNew ? activeRows : const <AddPersonRelativeRow>[],
      AddPersonRelativeKind.father,
    );
    final AddPersonRelativeRow? motherRow = _firstRowOfKind(
      targetIsNew ? activeRows : const <AddPersonRelativeRow>[],
      AddPersonRelativeKind.mother,
    );
    PersonId? resolvedFatherId;
    PersonId? resolvedMotherId;

    if (targetIsNew) {
      if (childOfCenter && centerParentRole != null) {
        final bool centerIsFather = centerParentRole == ParentRole.father;
        resolvedFatherId = centerIsFather ? subjectId : null;
        resolvedMotherId = centerIsFather ? null : subjectId;
        final AddPersonRelativeRow? oppositeRow = centerIsFather
            ? motherRow
            : fatherRow;
        PersonId? oppositeId;
        switch (draft.otherParentChoice) {
          case AddPersonOtherParentChoice.unknown:
            if (oppositeRow != null) {
              oppositeId = resolveRow(oppositeRow);
            }
            break;
          case AddPersonOtherParentChoice.existing:
            oppositeId = otherParent?.id ?? draft.otherParentId;
            break;
          case AddPersonOtherParentChoice.newPerson:
            oppositeId = newOtherParentId;
            break;
        }
        if (centerIsFather) {
          resolvedMotherId = oppositeId;
        } else {
          resolvedFatherId = oppositeId;
        }
      } else {
        if (fatherRow != null) {
          resolvedFatherId = resolveRow(fatherRow);
        }
        if (motherRow != null) {
          resolvedMotherId = resolveRow(motherRow);
        }
      }
    } else if (childOfCenter && centerParentRole != null) {
      final bool centerIsFather = centerParentRole == ParentRole.father;
      final PersonId? oppositeId = savedOtherParentId;
      if (centerIsFather) {
        resolvedFatherId = subjectId;
        resolvedMotherId = oppositeId;
      } else {
        resolvedMotherId = subjectId;
        resolvedFatherId = oppositeId;
      }
    }

    final List<AddPersonRelativeRow> siblingRows = targetIsNew
        ? activeRows
              .where((AddPersonRelativeRow row) => row.kind.isSibling)
              .toList(growable: false)
        : const <AddPersonRelativeRow>[];
    for (final AddPersonRelativeRow row in siblingRows) {
      resolveRow(row);
    }
    final List<AddPersonRelativeRow> childRows = targetIsNew
        ? activeRows
              .where((AddPersonRelativeRow row) => row.kind.isChild)
              .toList(growable: false)
        : const <AddPersonRelativeRow>[];
    for (final AddPersonRelativeRow row in childRows) {
      resolveRow(row);
    }
    // Any remaining row kinds (defensive) are allocated after children so the
    // documented order stays intact.
    for (final AddPersonRelativeRow row
        in targetIsNew ? activeRows : const <AddPersonRelativeRow>[]) {
      resolveRow(row);
    }

    final List<_PendingClaim> pendingClaims = <_PendingClaim>[];
    final List<_PendingUnion> pendingUnions = <_PendingUnion>[];

    void addPendingClaim(
      PersonId subject,
      PersonId relative,
      ClaimRelation claimRelation, {
      int? rowKey,
    }) {
      final bool duplicateInTree = claims.any(
        (RelationClaim claim) =>
            claim.subjectId == subject &&
            claim.relativeId == relative &&
            claim.relation == claimRelation,
      );
      final bool duplicatePending = pendingClaims.any(
        (_PendingClaim claim) =>
            claim.subjectId == subject &&
            claim.relativeId == relative &&
            claim.relation == claimRelation,
      );
      if (duplicateInTree || duplicatePending) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.duplicateClaim,
            rowKey: rowKey,
            personIds: <PersonId>[subject, relative],
          ),
        );
        return;
      }
      pendingClaims.add(
        _PendingClaim(
          subjectId: subject,
          relativeId: relative,
          relation: claimRelation,
          rowKey: rowKey,
        ),
      );
    }

    bool hasConfirmedLink(
      PersonId parentId,
      PersonId childId,
      ParentRole role,
    ) {
      return parentLinks.any(
        (ParentLink link) =>
            link.parentId == parentId &&
            link.childId == childId &&
            link.role == role &&
            link.type == ParentLinkType.biological &&
            link.status == ParentLinkStatus.confirmed,
      );
    }

    PersonId? confirmedParentId(PersonId childId, ParentRole role) {
      for (final ParentLink link in parentLinks) {
        if (link.childId == childId &&
            link.role == role &&
            link.establishesBiologicalLineage) {
          return link.parentId;
        }
      }
      return null;
    }

    void addParentLink(
      PersonId parentId,
      PersonId childId,
      ParentRole role, {
      int? rowKey,
      bool skipExactDuplicate = false,
      AddPersonProblemField? field,
    }) {
      if (hasConfirmedLink(parentId, childId, role)) {
        if (skipExactDuplicate) {
          return;
        }
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.duplicateParentLink,
            rowKey: rowKey,
            field: field,
            personIds: <PersonId>[parentId, childId],
          ),
        );
        return;
      }
      if (parentId == childId) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.selfParentLink,
            rowKey: rowKey,
            field: field,
            personIds: <PersonId>[parentId],
          ),
        );
        return;
      }
      final Person? parent = peopleById[parentId];
      if (parent == null) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.targetMissing,
            rowKey: rowKey,
            field: field,
            personIds: <PersonId>[parentId],
          ),
        );
        return;
      }
      final PersonSex? parentSex = parent.sex;
      if (parentSex == null) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.unknownParentSex,
            rowKey: rowKey,
            field: field,
            personIds: <PersonId>[parentId],
          ),
        );
        return;
      }
      if (_roleForSex(parentSex) != role) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.sexRoleConflict,
            rowKey: rowKey,
            field: field,
            personIds: <PersonId>[parentId],
          ),
        );
        return;
      }
      for (final ParentLink link in parentLinks) {
        if (!link.establishesBiologicalLineage) {
          continue;
        }
        if (link.parentId == parentId && link.role != role) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.parentRoleConflict,
              rowKey: rowKey,
              field: field,
              personIds: <PersonId>[parentId],
            ),
          );
          return;
        }
        if (link.childId == childId &&
            link.role == role &&
            link.parentId != parentId) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.conflictingBiologicalParent,
              rowKey: rowKey,
              field: field,
              personIds: <PersonId>[childId, link.parentId, parentId],
            ),
          );
          return;
        }
      }
      parentLinks.add(
        ParentLink(
          parentId: parentId,
          childId: childId,
          role: role,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        ),
      );
    }

    /// Adds the missing confirmed biological link for a parent that already
    /// exists as confirmed biological parent of the other sibling. The existing
    /// fact is copied as-is (no sex inference or correction); GraphValidator
    /// still rejects cycles, role ambiguity and duplicate links.
    void addPinnedParentLink(
      PersonId parentId,
      PersonId childId,
      ParentRole role, {
      AddPersonProblemField? field,
    }) {
      if (parentId == childId) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.selfParentLink,
            field: field,
            personIds: <PersonId>[parentId],
          ),
        );
        return;
      }
      if (parentLinks.any(
        (ParentLink link) =>
            link.parentId == parentId &&
            link.childId == childId &&
            link.role == role &&
            link.type == ParentLinkType.biological &&
            link.status == ParentLinkStatus.confirmed,
      )) {
        return;
      }
      parentLinks.add(
        ParentLink(
          parentId: parentId,
          childId: childId,
          role: role,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        ),
      );
    }

    bool claimExists({
      required PersonId subject,
      required PersonId relative,
      required ClaimRelation relation,
    }) {
      if (claims.any(
        (RelationClaim claim) =>
            claim.subjectId == subject &&
            claim.relativeId == relative &&
            claim.relation == relation,
      )) {
        return true;
      }
      return pendingClaims.any(
        (_PendingClaim claim) =>
            claim.subjectId == subject &&
            claim.relativeId == relative &&
            claim.relation == relation,
      );
    }

    bool addSiblingClaimsBetween({
      required PersonId firstId,
      required PersonId secondId,
      required AddPersonSiblingKind kind,
      required PersonSex? firstSex,
      required PersonSex? secondSex,
      int? rowKey,
    }) {
      final ClaimRelation forward = siblingClaimFor(kind, secondSex);
      final ClaimRelation reverse = siblingClaimFor(kind, firstSex);
      bool conflicts = false;
      for (final RelationClaim claim in claims) {
        if (claim.subjectId == firstId && claim.relativeId == secondId) {
          if (claim.relation != forward) {
            conflicts = true;
          }
        } else if (claim.subjectId == secondId && claim.relativeId == firstId) {
          if (claim.relation != reverse) {
            conflicts = true;
          }
        }
      }
      for (final _PendingClaim claim in pendingClaims) {
        if (claim.subjectId == firstId && claim.relativeId == secondId) {
          if (claim.relation != forward) {
            conflicts = true;
          }
        } else if (claim.subjectId == secondId && claim.relativeId == firstId) {
          if (claim.relation != reverse) {
            conflicts = true;
          }
        }
      }
      if (conflicts) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.conflictingSiblingClaim,
            rowKey: rowKey,
            personIds: <PersonId>[firstId, secondId],
          ),
        );
        return false;
      }
      if (!claimExists(
        subject: firstId,
        relative: secondId,
        relation: forward,
      )) {
        pendingClaims.add(
          _PendingClaim(
            subjectId: firstId,
            relativeId: secondId,
            relation: forward,
            rowKey: rowKey,
          ),
        );
      }
      if (!claimExists(
        subject: secondId,
        relative: firstId,
        relation: reverse,
      )) {
        pendingClaims.add(
          _PendingClaim(
            subjectId: secondId,
            relativeId: firstId,
            relation: reverse,
            rowKey: rowKey,
          ),
        );
      }
      return true;
    }

    void applySibling({
      required PersonId sourceId,
      required PersonId targetPersonId,
      required AddPersonSiblingKind kind,
      int? rowKey,
    }) {
      final PersonId? sourceFather = confirmedParentId(
        sourceId,
        ParentRole.father,
      );
      final PersonId? sourceMother = confirmedParentId(
        sourceId,
        ParentRole.mother,
      );
      if (kind == AddPersonSiblingKind.full ||
          kind == AddPersonSiblingKind.paternal) {
        if (sourceFather != null) {
          addParentLink(
            sourceFather,
            targetPersonId,
            ParentRole.father,
            rowKey: rowKey,
            skipExactDuplicate: true,
          );
        }
      }
      if (kind == AddPersonSiblingKind.full ||
          kind == AddPersonSiblingKind.maternal) {
        if (sourceMother != null) {
          addParentLink(
            sourceMother,
            targetPersonId,
            ParentRole.mother,
            rowKey: rowKey,
            skipExactDuplicate: true,
          );
        }
      }
      final bool needsClaim = needsSiblingClaim(
        kind,
        firstFatherId: confirmedParentId(sourceId, ParentRole.father),
        firstMotherId: confirmedParentId(sourceId, ParentRole.mother),
        secondFatherId: confirmedParentId(targetPersonId, ParentRole.father),
        secondMotherId: confirmedParentId(targetPersonId, ParentRole.mother),
      );
      if (needsClaim) {
        addSiblingClaimsBetween(
          firstId: sourceId,
          secondId: targetPersonId,
          kind: kind,
          firstSex: peopleById[sourceId]?.sex,
          secondSex: peopleById[targetPersonId]?.sex,
          rowKey: rowKey,
        );
      }
    }

    bool isActiveUnionState(UnionState state) =>
        state == UnionState.contracted ||
        state == UnionState.current ||
        state == UnionState.revocablyDivorced;

    void addCurrentUnion(
      PersonId a,
      PersonId b, {
      int? rowKey,
      UnionState state = UnionState.current,
      ConsummationStatus consummation = ConsummationStatus.consummated,
    }) {
      if (a == b) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.selfUnion,
            rowKey: rowKey,
            personIds: <PersonId>[a],
          ),
        );
        return;
      }
      bool duplicatesPair(PersonId first, PersonId second) {
        final bool forward = (first == a && second == b);
        final bool backward = (first == b && second == a);
        return forward || backward;
      }

      for (final UnionPeriod union in unions) {
        if (isActiveUnionState(union.state) &&
            duplicatesPair(union.personAId, union.personBId)) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.duplicateCurrentUnion,
              rowKey: rowKey,
              personIds: <PersonId>[a, b],
            ),
          );
          return;
        }
      }
      for (final _PendingUnion pending in pendingUnions) {
        if (duplicatesPair(pending.personAId, pending.personBId)) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.duplicateCurrentUnion,
              rowKey: rowKey,
              personIds: <PersonId>[a, b],
            ),
          );
          return;
        }
      }
      pendingUnions.add(
        _PendingUnion(
          a,
          b,
          rowKey: rowKey,
          state: state,
          consummation: consummation,
        ),
      );
    }

    // 0. Shared parent links for a typed sibling of the center.
    if (siblingOfCenter &&
        siblingKind.isTyped &&
        centerId != null &&
        sharedParents.requiredRoles.isNotEmpty) {
      for (final ParentRole role in sharedParents.requiredRoles) {
        final PersonId? parentId = sharedParentIds[role];
        if (parentId == null) {
          continue;
        }
        final AddPersonProblemField field = role == ParentRole.father
            ? AddPersonProblemField.sharedFather
            : AddPersonProblemField.sharedMother;
        if (sharedParents.pinnedIds.containsKey(role)) {
          addPinnedParentLink(parentId, centerId, role, field: field);
          addPinnedParentLink(parentId, targetId, role, field: field);
        } else {
          addParentLink(
            parentId,
            centerId,
            role,
            skipExactDuplicate: true,
            field: field,
          );
          addParentLink(
            parentId,
            targetId,
            role,
            skipExactDuplicate: true,
            field: field,
          );
        }
      }
    }

    // 1. Center relation to the subject.
    if (relation != null && !isFirstPerson && centerId != null) {
      if (relation.isParentOfSubject) {
        addParentLink(targetId, centerId, relation.directParentRole!);
      } else if (relation.isChildOfSubject) {
        if (centerParentRole != null) {
          addParentLink(centerId, targetId, centerParentRole);
          final ParentRole otherRole = centerParentRole == ParentRole.father
              ? ParentRole.mother
              : ParentRole.father;
          final PersonId? otherId = centerParentRole == ParentRole.father
              ? resolvedMotherId
              : resolvedFatherId;
          if (otherId != null && otherId != centerId) {
            addParentLink(
              otherId,
              targetId,
              otherRole,
              skipExactDuplicate: true,
            );
          }
        }
      } else if (relation.isSpouse) {
        addCurrentUnion(
          centerId,
          targetId,
          state: draft.spouseConsummated
              ? UnionState.current
              : UnionState.contracted,
          consummation: draft.spouseConsummated
              ? ConsummationStatus.consummated
              : ConsummationStatus.notConsummated,
        );
      } else if (relation.isSibling) {
        final bool needsClaim = needsSiblingClaim(
          siblingKind,
          firstFatherId: confirmedParentId(centerId, ParentRole.father),
          firstMotherId: confirmedParentId(centerId, ParentRole.mother),
          secondFatherId: confirmedParentId(targetId, ParentRole.father),
          secondMotherId: confirmedParentId(targetId, ParentRole.mother),
        );
        if (needsClaim) {
          addSiblingClaimsBetween(
            firstId: centerId,
            secondId: targetId,
            kind: siblingKind,
            firstSex: subject?.sex,
            secondSex: targetIsNew
                ? effectiveSex.personSex
                : existingTarget?.sex,
          );
        }
      } else if (relation.claimRelation != null) {
        addPendingClaim(centerId, targetId, relation.claimRelation!);
      }
    }

    // 2. Target's own parent links from the relatives rows.
    if (targetIsNew) {
      if (childOfCenter) {
        // Parent links were already added from the center relation above.
      } else {
        if (resolvedFatherId != null) {
          addParentLink(
            resolvedFatherId,
            targetId,
            ParentRole.father,
            rowKey: fatherRow?.key,
          );
        }
        if (resolvedMotherId != null) {
          addParentLink(
            resolvedMotherId,
            targetId,
            ParentRole.mother,
            rowKey: motherRow?.key,
          );
        }
      }
    }

    // 3. Sibling rows of the new person.
    if (targetIsNew) {
      for (final AddPersonRelativeRow row in siblingRows) {
        final PersonId? siblingId = rowPersonIds[row.key];
        if (siblingId == null) {
          continue;
        }
        applySibling(
          sourceId: targetId,
          targetPersonId: siblingId,
          kind: row.siblingKind,
          rowKey: row.key,
        );
      }
      // 4. Child rows of the new person.
      final ParentRole? targetRole = _roleForSex(effectiveSex.personSex);
      for (final AddPersonRelativeRow row in childRows) {
        final PersonId? childId = rowPersonIds[row.key];
        if (childId == null) {
          continue;
        }
        if (targetRole == null) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.unknownParentSex,
              rowKey: row.key,
            ),
          );
          continue;
        }
        addParentLink(targetId, childId, targetRole, rowKey: row.key);
      }
    }

    // 5. Explicit current union option (one pending union source).
    if (!siblingOfCenter && draft.linkParentsAsCurrentSpouse) {
      if (childOfCenter) {
        if (savedOtherParentId != null &&
            centerId != null &&
            savedOtherParentId != centerId) {
          addCurrentUnion(centerId, savedOtherParentId, rowKey: null);
        }
      } else if (targetIsNew &&
          resolvedFatherId != null &&
          resolvedMotherId != null &&
          resolvedFatherId != resolvedMotherId) {
        addCurrentUnion(resolvedFatherId, resolvedMotherId, rowKey: null);
      }
    }

    // 6. Assign deterministic claim ids.
    final Set<String> usedClaimIds = <String>{
      for (final RelationClaim claim in claims) claim.id.value,
    };
    ClaimId nextClaimId() {
      int index = 1;
      while (usedClaimIds.contains('claim-$index')) {
        index++;
      }
      final String value = 'claim-$index';
      usedClaimIds.add(value);
      return ClaimId(value);
    }

    for (final _PendingClaim pending in pendingClaims) {
      claims.add(
        RelationClaim(
          id: nextClaimId(),
          subjectId: pending.subjectId,
          relativeId: pending.relativeId,
          relation: pending.relation,
          source: ClaimSource.userEntered,
        ),
      );
    }

    // 7. Assign deterministic union ids, enforce limits and targeted mahram.
    final Set<String> usedUnionIds = <String>{
      for (final UnionPeriod union in unions) union.id.value,
    };
    UnionId nextUnionId() {
      int index = 1;
      while (usedUnionIds.contains('u$index')) {
        index++;
      }
      final String value = 'u$index';
      usedUnionIds.add(value);
      return UnionId(value);
    }

    List<UnionPeriod> pendingBuilt = <UnionPeriod>[
      for (final _PendingUnion pending in pendingUnions)
        UnionPeriod(
          id: nextUnionId(),
          personAId: pending.personAId,
          personBId: pending.personBId,
          state: pending.state,
          consummation: pending.consummation,
        ),
    ];
    final List<MahramClaimWarning> claimWarnings = <MahramClaimWarning>[];
    if (pendingBuilt.isNotEmpty) {
      final MahramGate gate = const MahramGate();
      final List<UnionPeriod> withAcks = <UnionPeriod>[];
      for (final UnionPeriod pending in pendingBuilt) {
        final MahramCheckResult check = gate.checkCandidate(
          people: people,
          parentLinks: parentLinks,
          unions: unions,
          breastfeedingLinks: breastfeedingLinks,
          claims: claims,
          candidateUnion: pending,
        );
        final List<MahramClaimWarning> warnings = check.claimWarnings;
        for (final MahramClaimWarning warning in warnings) {
          if (!claimWarnings.any(
            (MahramClaimWarning w) => w.claimId == warning.claimId,
          )) {
            claimWarnings.add(warning);
          }
        }
        withAcks.add(
          draft.acknowledgeClaimWarnings && warnings.isNotEmpty
              ? pending.copyWith(
                  acknowledgedClaimIds: warnings
                      .map((MahramClaimWarning w) => w.claimId)
                      .toList(growable: false),
                )
              : pending,
        );
      }
      pendingBuilt = withAcks;
    }
    if (claimWarnings.isNotEmpty && !draft.acknowledgeClaimWarnings) {
      problems.add(
        AddPersonProblem(
          AddPersonProblemCode.claimWarningPending,
          personIds: <PersonId>[
            for (final MahramClaimWarning warning
                in claimWarnings) ...<PersonId>[
              warning.subjectId,
              warning.relativeId,
            ],
          ],
        ),
      );
      return _BuildResult(
        null,
        problems,
        createdPersonId: createdPersonId,
        linkedPersonId: linkedPersonId,
        savedOtherParentId: savedOtherParentId,
        claimWarnings: claimWarnings,
      );
    }
    unions.addAll(pendingBuilt);

    if (problems.isNotEmpty) {
      return _BuildResult(
        null,
        problems,
        createdPersonId: createdPersonId,
        linkedPersonId: linkedPersonId,
        savedOtherParentId: savedOtherParentId,
        claimWarnings: claimWarnings,
      );
    }

    try {
      final FamilyTree candidate = FamilyTree.fromParts(
        id: tree.id,
        name: tree.name,
        ownerId: tree.ownerId,
        people: people,
        parentLinks: parentLinks,
        unions: unions,
        breastfeedingLinks: breastfeedingLinks,
        claims: claims,
        duplicateSuspicions: tree.duplicateSuspicions,
        mergeRecords: tree.mergeRecords,
      );
      return _BuildResult(
        candidate,
        const <AddPersonProblem>[],
        createdPersonId: createdPersonId,
        linkedPersonId: linkedPersonId,
        savedOtherParentId: savedOtherParentId,
        claimWarnings: claimWarnings,
      );
    } on FamilyGraphException catch (error) {
      problems.addAll(
        _problemsFromGraphIssues(
          error.issues,
          siblingOfCenter: siblingOfCenter,
          siblingKind: siblingKind,
          sharedParents: sharedParents,
          sharedParentIds: sharedParentIds,
        ),
      );
      return _BuildResult(
        null,
        problems,
        createdPersonId: createdPersonId,
        linkedPersonId: linkedPersonId,
        savedOtherParentId: savedOtherParentId,
        claimWarnings: claimWarnings,
      );
    }
  }
}

class _RowKeyMarker {
  const _RowKeyMarker(this.value);

  final int value;

  @override
  bool operator ==(Object other) =>
      other is _RowKeyMarker && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

_RowKeyMarker _rowKeyMarker(int key) => _RowKeyMarker(key);

class _NewOtherParentMarker {
  const _NewOtherParentMarker();
}

int _unionStatePriority(UnionState state) {
  return switch (state) {
    UnionState.current => 0,
    UnionState.contracted => 1,
    UnionState.revocablyDivorced => 2,
    UnionState.irrevocablyDivorced => 3,
    UnionState.waitingPeriod => 4,
    UnionState.widowed => 5,
    UnionState.unknown => 6,
  };
}

int _compareNaturalIds(String first, String second) {
  int i = 0;
  int j = 0;
  while (i < first.length && j < second.length) {
    final int firstCode = first.codeUnitAt(i);
    final int secondCode = second.codeUnitAt(j);
    final bool firstDigit = firstCode >= 48 && firstCode <= 57;
    final bool secondDigit = secondCode >= 48 && secondCode <= 57;
    if (firstDigit && secondDigit) {
      final int startI = i;
      final int startJ = j;
      while (i < first.length) {
        final int code = first.codeUnitAt(i);
        if (code < 48 || code > 57) {
          break;
        }
        i++;
      }
      while (j < second.length) {
        final int code = second.codeUnitAt(j);
        if (code < 48 || code > 57) {
          break;
        }
        j++;
      }
      String firstNumber = first.substring(startI, i);
      String secondNumber = second.substring(startJ, j);
      final String trimmedFirst = firstNumber.replaceFirst(
        RegExp(r'^0+(?=\d)'),
        '',
      );
      final String trimmedSecond = secondNumber.replaceFirst(
        RegExp(r'^0+(?=\d)'),
        '',
      );
      if (trimmedFirst.length != trimmedSecond.length) {
        return trimmedFirst.length.compareTo(trimmedSecond.length);
      }
      final int numberCompare = trimmedFirst.compareTo(trimmedSecond);
      if (numberCompare != 0) {
        return numberCompare;
      }
      continue;
    }
    final int charCompare = firstCode.compareTo(secondCode);
    if (charCompare != 0) {
      return charCompare;
    }
    i++;
    j++;
  }
  return (first.length - i).compareTo(second.length - j);
}

class _ParentResolution {
  const _ParentResolution({
    this.fatherKey,
    this.motherKey,
    this.fatherIsSubject = false,
    this.motherIsSubject = false,
  });

  final Object? fatherKey;
  final Object? motherKey;
  final bool fatherIsSubject;
  final bool motherIsSubject;
}

class _BuildResult {
  const _BuildResult(
    this.tree,
    this.problems, {
    this.createdPersonId,
    this.linkedPersonId,
    this.savedOtherParentId,
    this.claimWarnings = const <MahramClaimWarning>[],
  });

  final FamilyTree? tree;
  final List<AddPersonProblem> problems;
  final PersonId? createdPersonId;
  final PersonId? linkedPersonId;
  final PersonId? savedOtherParentId;
  final List<MahramClaimWarning> claimWarnings;
}

AddPersonRelativeRow? _firstRowOfKind(
  List<AddPersonRelativeRow> rows,
  AddPersonRelativeKind kind,
) {
  for (final AddPersonRelativeRow row in rows) {
    if (row.kind == kind) {
      return row;
    }
  }
  return null;
}

ParentRole? _roleForSex(PersonSex? sex) {
  return switch (sex) {
    PersonSex.male => ParentRole.father,
    PersonSex.female => ParentRole.mother,
    null => null,
  };
}

AddPersonSiblingKind _siblingKindForRelation(AddRelativeKind? relation) {
  return switch (relation) {
    AddRelativeKind.fullBrother ||
    AddRelativeKind.fullSister => AddPersonSiblingKind.full,
    AddRelativeKind.paternalBrother ||
    AddRelativeKind.paternalSister => AddPersonSiblingKind.paternal,
    AddRelativeKind.maternalBrother ||
    AddRelativeKind.maternalSister => AddPersonSiblingKind.maternal,
    _ => AddPersonSiblingKind.unspecified,
  };
}

bool _hasOppositeParentRole(
  FamilyTree tree,
  PersonId personId,
  ParentRole intendedRole,
) {
  for (final ParentLink link in tree.parentLinksOfParent(personId)) {
    if (link.establishesBiologicalLineage && link.role != intendedRole) {
      return true;
    }
  }
  return false;
}

List<AddPersonProblem> _problemsFromGraphIssues(
  List<GraphIssue> issues, {
  bool siblingOfCenter = false,
  AddPersonSiblingKind siblingKind = AddPersonSiblingKind.unspecified,
  _SharedParentResolution? sharedParents,
  Map<ParentRole, PersonId> sharedParentIds = const <ParentRole, PersonId>{},
}) {
  AddPersonProblemField? fieldFor(GraphIssue issue) {
    if (!siblingOfCenter ||
        !siblingKind.isTyped ||
        sharedParents == null ||
        sharedParents.requiredRoles.isEmpty) {
      return null;
    }
    AddPersonProblemField roleField(ParentRole role) =>
        role == ParentRole.father
        ? AddPersonProblemField.sharedFather
        : AddPersonProblemField.sharedMother;
    final ParentRole? role = issue.role;
    if (role != null && sharedParents.requiredRoles.contains(role)) {
      return roleField(role);
    }
    final List<PersonId> ids = issue.cycle.isNotEmpty
        ? issue.cycle
        : issue.personIds;
    for (final ParentRole requiredRole in sharedParents.requiredRoles) {
      final PersonId? parentId = sharedParentIds[requiredRole];
      if (parentId != null && ids.contains(parentId)) {
        return roleField(requiredRole);
      }
    }
    return null;
  }

  return <AddPersonProblem>[
    for (final GraphIssue issue in issues)
      AddPersonProblem(
        issue.code == GraphIssueCode.forbiddenUnion &&
                (issue.reason == UnionForbiddenReason.fifthWife ||
                    issue.reason == UnionForbiddenReason.womanSecondUnion)
            ? AddPersonProblemCode.unionLimitExceeded
            : _problemCodeForGraphIssue(issue.code),
        field: fieldFor(issue),
        graphIssueCode: issue.code,
        reason: issue.reason,
        personIds: issue.personIds,
        message: issue.message,
      ),
  ];
}

AddPersonProblemCode _problemCodeForGraphIssue(GraphIssueCode code) {
  return switch (code) {
    GraphIssueCode.conflictingBiologicalParent =>
      AddPersonProblemCode.conflictingBiologicalParent,
    GraphIssueCode.duplicateParentLink =>
      AddPersonProblemCode.duplicateParentLink,
    GraphIssueCode.ancestryCycle => AddPersonProblemCode.ancestryCycle,
    GraphIssueCode.parentRoleAmbiguous =>
      AddPersonProblemCode.parentRoleAmbiguous,
    GraphIssueCode.forbiddenUnion => AddPersonProblemCode.forbiddenUnion,
    GraphIssueCode.duplicateClaim => AddPersonProblemCode.duplicateClaim,
    GraphIssueCode.duplicateClaimId => AddPersonProblemCode.duplicateClaimId,
    GraphIssueCode.duplicateUnionId => AddPersonProblemCode.duplicateUnionId,
    GraphIssueCode.selfParentLink => AddPersonProblemCode.selfParentLink,
    GraphIssueCode.selfUnion => AddPersonProblemCode.selfUnion,
    GraphIssueCode.unionEndBeforeStart =>
      AddPersonProblemCode.unionEndBeforeStart,
    GraphIssueCode.currentUnionHasEndDate =>
      AddPersonProblemCode.currentUnionHasEndDate,
    GraphIssueCode.parentSexMismatch => AddPersonProblemCode.sexRoleConflict,
    GraphIssueCode.unknownPerson => AddPersonProblemCode.targetMissing,
    _ => AddPersonProblemCode.graphRejected,
  };
}

/// Mutable session for one opened unified add-person / add-relative flow.
///
/// The pinned subject identity is fixed when the session opens. Saving checks
/// the supplied latest tree, pins the selected identities, never redirects to
/// a similar name, builds the whole batch atomically and resets the form after
/// an accepted later save while keeping the relation and owner. The planner
/// result is cached by tree identity and draft instance so redraws and typing
/// do not rebuild the candidate tree.
class AddPersonSession {
  AddPersonSession({required FamilyTree tree, required this.subjectId})
    : _tree = tree,
      _treeId = tree.id;

  FamilyTree _tree;
  final FamilyTreeId _treeId;
  final PersonId? subjectId;
  AddPersonDraft _draft = const AddPersonDraft();
  PersonId? _lastSavedParentId;
  ParentRole? _lastSavedParentRole;
  bool _siblingConfirmedNotice = false;
  bool _dirty = false;
  int _nextRowKey = 1;
  AddSameOtherParentSuggestion? _sameParentSuggestion;
  PersonId? _shortcutSpouseId;

  FamilyTree? _cachedTree;
  AddPersonDraft? _cachedDraft;
  AddPersonPlan? _cachedPlan;

  FamilyTree get tree => _tree;
  FamilyTreeId get treeId => _treeId;
  AddPersonDraft get draft => _draft;
  bool get siblingConfirmedNotice => _siblingConfirmedNotice;
  bool get isDirty => _dirty;

  /// Independent same-other-parent suggestion, valid against the current tree.
  AddSameOtherParentSuggestion? get sameOtherParentSuggestion {
    final AddSameOtherParentSuggestion? suggestion = _sameParentSuggestion;
    if (suggestion == null) {
      return null;
    }
    if (_draft.relation == null || !_draft.relation!.isChildOfSubject) {
      _sameParentSuggestion = null;
      return null;
    }
    final Person? otherParent = _tree.personById(suggestion.otherParentId);
    final Person? subject = subjectId == null
        ? null
        : _tree.personById(subjectId!);
    final ParentRole? otherRole = otherParent == null
        ? null
        : _roleForSex(otherParent.sex);
    final ParentRole? centerRole = subject == null
        ? null
        : _roleForSex(subject.sex);
    if (otherParent == null ||
        otherRole == null ||
        centerRole == null ||
        otherRole != suggestion.role ||
        otherRole == centerRole ||
        otherParent.id == subjectId) {
      _sameParentSuggestion = null;
      return null;
    }
    return suggestion;
  }

  /// Saved spouse target of visible child shortcuts, or `null` when ineligible.
  PersonId? get spouseShortcutSpouseId {
    final PersonId? spouseId = _shortcutSpouseId;
    if (spouseId == null) {
      return null;
    }
    if (subjectId == null) {
      _shortcutSpouseId = null;
      return null;
    }
    final Person? subject = _tree.personById(subjectId!);
    final Person? spouse = _tree.personById(spouseId);
    final ParentRole? centerRole = subject == null
        ? null
        : _roleForSex(subject.sex);
    final ParentRole? spouseRole = spouse == null
        ? null
        : _roleForSex(spouse.sex);
    if (centerRole == null ||
        spouseRole == null ||
        spouseRole == centerRole ||
        spouseId == subjectId) {
      _shortcutSpouseId = null;
      return null;
    }
    return spouseId;
  }

  bool clearSuggestionAndShortcuts() {
    final bool changed =
        _sameParentSuggestion != null || _shortcutSpouseId != null;
    _sameParentSuggestion = null;
    _shortcutSpouseId = null;
    return changed;
  }

  AddPersonPlan get plan {
    if (identical(_cachedTree, _tree) &&
        identical(_cachedDraft, _draft) &&
        _cachedPlan != null) {
      return _cachedPlan!;
    }
    final AddPersonPlan computed = const AddPersonPlanner().plan(
      tree: _tree,
      subjectId: subjectId,
      draft: _draft,
      lastSavedParentId: _lastSavedParentId,
      lastSavedParentRole: _lastSavedParentRole,
    );
    _cachedTree = _tree;
    _cachedDraft = _draft;
    _cachedPlan = computed;
    return computed;
  }

  void _invalidate() {
    _cachedPlan = null;
  }

  bool setRelation(AddRelativeKind? relation) {
    if (_draft.relation == relation) {
      return false;
    }
    final bool wasChild =
        _draft.relation != null && _draft.relation!.isChildOfSubject;
    final bool isChild = relation != null && relation.isChildOfSubject;
    if (wasChild && !isChild) {
      _sameParentSuggestion = null;
    }
    _shortcutSpouseId = null;
    // The relationship kind may define sex: update the visible sex choice and
    // clear any previous explicit choice so the new kind is not contradicted.
    _draft = _draft.copyWith(
      relation: relation,
      targetSex: AddPersonSex.unset,
      otherParentChoice: AddPersonOtherParentChoice.unknown,
      otherParentId: null,
      otherParentNewName: '',
      linkParentsAsCurrentSpouse: false,
      sharedFatherChoice: AddPersonSharedParentChoice.unset,
      sharedFatherId: null,
      sharedFatherNewName: '',
      sharedMotherChoice: AddPersonSharedParentChoice.unset,
      sharedMotherId: null,
      sharedMotherNewName: '',
      spouseConsummated: true,
      acknowledgeClaimWarnings: false,
    );
    _dirty = true;
    _siblingConfirmedNotice = false;
    _invalidate();
    return true;
  }

  bool setSpouseConsummated(bool value) {
    if (_draft.spouseConsummated == value) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(spouseConsummated: value);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setAcknowledgeClaimWarnings(bool value) {
    if (_draft.acknowledgeClaimWarnings == value) {
      return false;
    }
    _draft = _draft.copyWith(acknowledgeClaimWarnings: value);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setTargetMode(AddTargetMode mode) {
    if (_draft.targetMode == mode) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(
      targetMode: mode,
      linkParentsAsCurrentSpouse: false,
      sharedFatherChoice: AddPersonSharedParentChoice.unset,
      sharedFatherId: null,
      sharedFatherNewName: '',
      sharedMotherChoice: AddPersonSharedParentChoice.unset,
      sharedMotherId: null,
      sharedMotherNewName: '',
      acknowledgeClaimWarnings: false,
    );
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setExistingTarget(PersonId? personId) {
    if (_draft.existingTargetId == personId) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(
      existingTargetId: personId,
      sharedFatherChoice: AddPersonSharedParentChoice.unset,
      sharedFatherId: null,
      sharedFatherNewName: '',
      sharedMotherChoice: AddPersonSharedParentChoice.unset,
      sharedMotherId: null,
      sharedMotherNewName: '',
      acknowledgeClaimWarnings: false,
    );
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setNewPersonName(String name) {
    if (_draft.newPersonName == name) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(newPersonName: name);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setTargetSex(AddPersonSex sex) {
    if (_draft.targetSex == sex) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(targetSex: sex);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool _applyOtherParentChoice({
    required AddPersonOtherParentChoice choice,
    Object? otherParentId = _unset,
    String? otherParentNewName,
  }) {
    final PersonId? nextId = identical(otherParentId, _unset)
        ? _draft.otherParentId
        : otherParentId as PersonId?;
    final String nextName = otherParentNewName ?? _draft.otherParentNewName;
    final bool draftChanged =
        _draft.otherParentChoice != choice ||
        _draft.otherParentId != nextId ||
        _draft.otherParentNewName != nextName;
    if (draftChanged) {
      _draft = _draft.copyWith(
        otherParentChoice: choice,
        otherParentId: nextId,
        otherParentNewName: nextName,
        linkParentsAsCurrentSpouse: false,
      );
      _dirty = true;
      _invalidate();
    }
    final bool hadSuggestion = _sameParentSuggestion != null;
    final bool hadShortcut = _shortcutSpouseId != null;
    _sameParentSuggestion = null;
    _shortcutSpouseId = null;
    return draftChanged || hadSuggestion || hadShortcut;
  }

  bool setOtherParent(PersonId? personId) {
    return _applyOtherParentChoice(
      choice: personId == null
          ? AddPersonOtherParentChoice.unknown
          : AddPersonOtherParentChoice.existing,
      otherParentId: personId,
    );
  }

  bool setOtherParentUnknown() {
    return _applyOtherParentChoice(
      choice: AddPersonOtherParentChoice.unknown,
      otherParentId: null,
    );
  }

  bool setOtherParentNewPerson() {
    return _applyOtherParentChoice(
      choice: AddPersonOtherParentChoice.newPerson,
      otherParentId: null,
    );
  }

  bool setOtherParentNewName(String name) {
    return _applyOtherParentChoice(
      choice: AddPersonOtherParentChoice.newPerson,
      otherParentId: null,
      otherParentNewName: name,
    );
  }

  bool useSameOtherParentSuggestion() {
    final AddSameOtherParentSuggestion? suggestion = sameOtherParentSuggestion;
    if (suggestion == null) {
      return false;
    }
    _sameParentSuggestion = null;
    _shortcutSpouseId = null;
    final bool draftChanged =
        _draft.otherParentChoice != AddPersonOtherParentChoice.existing ||
        _draft.otherParentId != suggestion.otherParentId ||
        _draft.linkParentsAsCurrentSpouse;
    _draft = _draft.copyWith(
      otherParentChoice: AddPersonOtherParentChoice.existing,
      otherParentId: suggestion.otherParentId,
      linkParentsAsCurrentSpouse: false,
      sharedFatherChoice: AddPersonSharedParentChoice.unset,
      sharedFatherId: null,
      sharedFatherNewName: '',
      sharedMotherChoice: AddPersonSharedParentChoice.unset,
      sharedMotherId: null,
      sharedMotherNewName: '',
    );
    if (draftChanged) {
      _dirty = true;
    }
    _invalidate();
    return true;
  }

  bool dismissSameOtherParentSuggestion() {
    if (_sameParentSuggestion == null) {
      return false;
    }
    _sameParentSuggestion = null;
    return true;
  }

  bool useSpouseShortcut(AddRelativeKind childRelation) {
    if (!childRelation.isChildOfSubject) {
      return false;
    }
    final PersonId? spouseId = spouseShortcutSpouseId;
    if (spouseId == null) {
      return false;
    }
    _shortcutSpouseId = null;
    _sameParentSuggestion = null;
    _draft = _draft.copyWith(
      relation: childRelation,
      targetMode: AddTargetMode.newPerson,
      existingTargetId: null,
      newPersonName: '',
      targetSex: AddPersonSex.unset,
      rows: const <AddPersonRelativeRow>[],
      otherParentChoice: AddPersonOtherParentChoice.existing,
      otherParentId: spouseId,
      otherParentNewName: '',
      linkParentsAsCurrentSpouse: false,
      sharedFatherChoice: AddPersonSharedParentChoice.unset,
      sharedFatherId: null,
      sharedFatherNewName: '',
      sharedMotherChoice: AddPersonSharedParentChoice.unset,
      sharedMotherId: null,
      sharedMotherNewName: '',
      spouseConsummated: true,
      acknowledgeClaimWarnings: false,
    );
    _dirty = true;
    _siblingConfirmedNotice = false;
    _invalidate();
    return true;
  }

  bool setSharedParentUnknown(ParentRole role) {
    final AddPersonSharedParentChoice oldChoice = role == ParentRole.father
        ? _draft.sharedFatherChoice
        : _draft.sharedMotherChoice;
    final PersonId? oldId = role == ParentRole.father
        ? _draft.sharedFatherId
        : _draft.sharedMotherId;
    final String oldName = role == ParentRole.father
        ? _draft.sharedFatherNewName
        : _draft.sharedMotherNewName;
    if (oldChoice == AddPersonSharedParentChoice.unknown &&
        oldId == null &&
        oldName.isEmpty) {
      return false;
    }
    _draft = role == ParentRole.father
        ? _draft.copyWith(
            sharedFatherChoice: AddPersonSharedParentChoice.unknown,
            sharedFatherId: null,
            sharedFatherNewName: '',
          )
        : _draft.copyWith(
            sharedMotherChoice: AddPersonSharedParentChoice.unknown,
            sharedMotherId: null,
            sharedMotherNewName: '',
          );
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setSharedParentNewPerson(ParentRole role) {
    final AddPersonSharedParentChoice oldChoice = role == ParentRole.father
        ? _draft.sharedFatherChoice
        : _draft.sharedMotherChoice;
    final PersonId? oldId = role == ParentRole.father
        ? _draft.sharedFatherId
        : _draft.sharedMotherId;
    if (oldChoice == AddPersonSharedParentChoice.newPerson && oldId == null) {
      return false;
    }
    _draft = role == ParentRole.father
        ? _draft.copyWith(
            sharedFatherChoice: AddPersonSharedParentChoice.newPerson,
            sharedFatherId: null,
            sharedFatherNewName: '',
          )
        : _draft.copyWith(
            sharedMotherChoice: AddPersonSharedParentChoice.newPerson,
            sharedMotherId: null,
            sharedMotherNewName: '',
          );
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setSharedParentExisting(ParentRole role, PersonId? personId) {
    final AddPersonSharedParentChoice oldChoice = role == ParentRole.father
        ? _draft.sharedFatherChoice
        : _draft.sharedMotherChoice;
    final PersonId? oldId = role == ParentRole.father
        ? _draft.sharedFatherId
        : _draft.sharedMotherId;
    if (oldChoice == AddPersonSharedParentChoice.existing &&
        oldId == personId) {
      return false;
    }
    _draft = role == ParentRole.father
        ? _draft.copyWith(
            sharedFatherChoice: AddPersonSharedParentChoice.existing,
            sharedFatherId: personId,
            sharedFatherNewName: '',
          )
        : _draft.copyWith(
            sharedMotherChoice: AddPersonSharedParentChoice.existing,
            sharedMotherId: personId,
            sharedMotherNewName: '',
          );
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setSharedParentNewName(ParentRole role, String name) {
    final AddPersonSharedParentChoice oldChoice = role == ParentRole.father
        ? _draft.sharedFatherChoice
        : _draft.sharedMotherChoice;
    final String oldName = role == ParentRole.father
        ? _draft.sharedFatherNewName
        : _draft.sharedMotherNewName;
    if (oldChoice == AddPersonSharedParentChoice.newPerson && oldName == name) {
      return false;
    }
    _draft = role == ParentRole.father
        ? _draft.copyWith(
            sharedFatherChoice: AddPersonSharedParentChoice.newPerson,
            sharedFatherId: null,
            sharedFatherNewName: name,
          )
        : _draft.copyWith(
            sharedMotherChoice: AddPersonSharedParentChoice.newPerson,
            sharedMotherId: null,
            sharedMotherNewName: name,
          );
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setLinkParentsAsCurrentSpouse(bool value) {
    if (_draft.linkParentsAsCurrentSpouse == value) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(linkParentsAsCurrentSpouse: value);
    _dirty = true;
    _sanitizeParentsUnion();
    _invalidate();
    return true;
  }

  int addRow(
    AddPersonRelativeKind kind, {
    AddPersonSiblingKind siblingKind = AddPersonSiblingKind.unspecified,
  }) {
    _shortcutSpouseId = null;
    final int key = _nextRowKey++;
    _draft = _draft.copyWith(
      rows: <AddPersonRelativeRow>[
        ..._draft.rows,
        AddPersonRelativeRow(key: key, kind: kind, siblingKind: siblingKind),
      ],
    );
    _dirty = true;
    _sanitizeParentsUnion();
    _invalidate();
    return key;
  }

  bool removeRow(int key) {
    final List<AddPersonRelativeRow> next = _draft.rows
        .where((AddPersonRelativeRow row) => row.key != key)
        .toList(growable: false);
    if (next.length == _draft.rows.length) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(rows: next);
    _dirty = true;
    _sanitizeParentsUnion();
    _invalidate();
    return true;
  }

  bool setRowName(int key, String name) {
    bool changed = false;
    final List<AddPersonRelativeRow> next = <AddPersonRelativeRow>[
      for (final AddPersonRelativeRow row in _draft.rows)
        if (row.key == key && row.name != name)
          () {
            changed = true;
            return row.copyWith(name: name);
          }()
        else
          row,
    ];
    if (!changed) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(rows: next);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setRowExistingPerson(int key, PersonId personId) {
    bool changed = false;
    final List<AddPersonRelativeRow> next = <AddPersonRelativeRow>[
      for (final AddPersonRelativeRow row in _draft.rows)
        if (row.key == key && row.existingPersonId != personId)
          () {
            changed = true;
            return row.copyWith(existingPersonId: personId);
          }()
        else
          row,
    ];
    if (!changed) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(rows: next);
    _dirty = true;
    _sanitizeParentsUnion();
    _invalidate();
    return true;
  }

  bool setRowUseNewPerson(int key) {
    bool changed = false;
    final List<AddPersonRelativeRow> next = <AddPersonRelativeRow>[
      for (final AddPersonRelativeRow row in _draft.rows)
        if (row.key == key && row.isExisting)
          () {
            changed = true;
            return row.copyWith(clearExistingPersonId: true, name: '');
          }()
        else
          row,
    ];
    if (!changed) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(rows: next);
    _dirty = true;
    _sanitizeParentsUnion();
    _invalidate();
    return true;
  }

  bool setRowSiblingKind(int key, AddPersonSiblingKind kind) {
    bool changed = false;
    final List<AddPersonRelativeRow> next = <AddPersonRelativeRow>[
      for (final AddPersonRelativeRow row in _draft.rows)
        if (row.key == key && row.kind.isSibling && row.siblingKind != kind)
          () {
            changed = true;
            return row.copyWith(siblingKind: kind);
          }()
        else
          row,
    ];
    if (!changed) {
      return false;
    }
    _shortcutSpouseId = null;
    _draft = _draft.copyWith(rows: next);
    _dirty = true;
    _invalidate();
    return true;
  }

  void _sanitizeParentsUnion() {
    if (!_draft.linkParentsAsCurrentSpouse) {
      return;
    }
    final AddPersonPlan plan = const AddPersonPlanner().plan(
      tree: _tree,
      subjectId: subjectId,
      draft: _draft,
    );
    if (!plan.canLinkParentsAsSpouse && !plan.canLinkOtherParentsAsSpouse) {
      _draft = _draft.copyWith(linkParentsAsCurrentSpouse: false);
    }
  }

  /// Attempts to save the current draft against [latestTree].
  AddPersonSaveResult save({FamilyTree? latestTree}) {
    if (latestTree == null || latestTree.id != _treeId) {
      return AddPersonRejected(const <AddPersonProblem>[
        AddPersonProblem(AddPersonProblemCode.treeMismatch),
      ]);
    }
    final _AddPersonEvaluation evaluation = const AddPersonPlanner()._evaluate(
      tree: latestTree,
      subjectId: subjectId,
      draft: _draft,
      lastSavedParentId: _lastSavedParentId,
      lastSavedParentRole: _lastSavedParentRole,
    );
    final FamilyTree? prepared = evaluation.candidateTree;
    if (!evaluation.plan.canSave || prepared == null) {
      final List<AddPersonProblem> problems = evaluation.plan.problems.isEmpty
          ? const <AddPersonProblem>[
              AddPersonProblem(AddPersonProblemCode.graphRejected),
            ]
          : evaluation.plan.problems;
      return AddPersonRejected(problems);
    }
    final bool isFirstPerson = subjectId == null;
    final AddRelativeKind? savedRelation = evaluation.plan.relation;
    _tree = prepared;
    _lastSavedParentId = null;
    _lastSavedParentRole = null;
    if (!isFirstPerson &&
        savedRelation != null &&
        savedRelation.isParentOfSubject &&
        evaluation.linkedPersonId != null) {
      _lastSavedParentId = evaluation.linkedPersonId;
      _lastSavedParentRole = savedRelation.directParentRole;
    }
    _siblingConfirmedNotice = false;
    _sameParentSuggestion = null;
    _shortcutSpouseId = null;
    PersonId? savedSpouseId;
    if (!isFirstPerson && savedRelation != null) {
      if (savedRelation.isChildOfSubject) {
        final PersonId? otherParentId = evaluation.savedOtherParentId;
        if (otherParentId != null && subjectId != null) {
          final Person? center = prepared.personById(subjectId!);
          final ParentRole? centerRole = center == null
              ? null
              : _roleForSex(center.sex);
          if (centerRole != null) {
            final ParentRole otherRole = centerRole == ParentRole.father
                ? ParentRole.mother
                : ParentRole.father;
            final Person? otherPerson = prepared.personById(otherParentId);
            if (otherPerson != null &&
                _roleForSex(otherPerson.sex) == otherRole) {
              _sameParentSuggestion = AddSameOtherParentSuggestion(
                otherParentId: otherPerson.id,
                role: otherRole,
              );
            }
          }
        }
      } else if (savedRelation.isSpouse) {
        final PersonId? spouseId = evaluation.linkedPersonId;
        if (spouseId != null && subjectId != null && spouseId != subjectId) {
          savedSpouseId = spouseId;
          final Person? center = prepared.personById(subjectId!);
          final Person? spouse = prepared.personById(spouseId);
          final ParentRole? centerRole = center == null
              ? null
              : _roleForSex(center.sex);
          final ParentRole? spouseRole = spouse == null
              ? null
              : _roleForSex(spouse.sex);
          if (centerRole != null &&
              spouseRole != null &&
              spouseRole != centerRole) {
            _shortcutSpouseId = spouseId;
          }
        }
      }
    }
    _draft = AddPersonDraft(relation: isFirstPerson ? null : savedRelation);
    _dirty = false;
    _cachedPlan = null;
    return AddPersonSaved(
      tree: prepared,
      subjectId: subjectId,
      createdPersonId: evaluation.createdPersonId,
      linkedPersonId: evaluation.linkedPersonId,
      relation: savedRelation,
      firstPerson: isFirstPerson,
      siblingConfirmed: false,
      savedOtherParentId: evaluation.savedOtherParentId,
      savedSpouseId: savedSpouseId,
      sharedParentGuidance: evaluation.sharedParentGuidance,
      sharedParentUnderReview: evaluation.sharedParentUnderReview,
    );
  }

  /// Confirms siblinghood between a newly saved parent of the pinned subject
  /// and a pending uncle or aunt declaration, without inventing grandparents.
  AddPersonSaveResult confirmSibling({
    required PersonId parentId,
    required PersonId relativeId,
    FamilyTree? latestTree,
  }) {
    final FamilyTree current = latestTree ?? _tree;
    if (current.id != _treeId) {
      return AddPersonRejected(const <AddPersonProblem>[
        AddPersonProblem(AddPersonProblemCode.treeMismatch),
      ]);
    }
    final PersonId? owner = subjectId;
    final PersonId? savedParentId = _lastSavedParentId;
    final ParentRole? parentRole = _lastSavedParentRole;
    if (owner == null || parentRole == null || savedParentId != parentId) {
      return AddPersonRejected(<AddPersonProblem>[
        AddPersonProblem(
          savedParentId == parentId
              ? AddPersonProblemCode.subjectMissing
              : AddPersonProblemCode.duplicateClaim,
          personIds: owner == null ? const <PersonId>[] : <PersonId>[owner],
        ),
      ]);
    }
    final Person? subject = current.personById(owner);
    final Person? parent = current.personById(parentId);
    final Person? relative = current.personById(relativeId);
    if (subject == null) {
      return AddPersonRejected(<AddPersonProblem>[
        AddPersonProblem(
          AddPersonProblemCode.subjectMissing,
          personIds: <PersonId>[owner],
        ),
      ]);
    }
    if (parent == null || relative == null || parentId == relativeId) {
      return AddPersonRejected(<AddPersonProblem>[
        AddPersonProblem(
          AddPersonProblemCode.targetMissing,
          personIds: <PersonId>[
            if (parent == null) parentId,
            if (relative == null) relativeId,
          ],
        ),
      ]);
    }
    final bool pending = current.claims.any(
      (RelationClaim claim) =>
          claim.subjectId == owner &&
          claim.relativeId == relativeId &&
          (claim.status == ClaimStatus.declared ||
              claim.status == ClaimStatus.needsConfirmation) &&
          _claimMatchesParentSide(claim.relation, parentRole),
    );
    if (!pending) {
      return AddPersonRejected(const <AddPersonProblem>[
        AddPersonProblem(AddPersonProblemCode.duplicateClaim),
      ]);
    }
    final bool alreadyConfirmed = current.claims.any(
      (RelationClaim claim) =>
          ((claim.subjectId == parentId && claim.relativeId == relativeId) ||
              (claim.subjectId == relativeId &&
                  claim.relativeId == parentId)) &&
          _isSiblingClaimRelation(claim.relation),
    );
    if (alreadyConfirmed) {
      _siblingConfirmedNotice = true;
      return AddPersonRejected(const <AddPersonProblem>[
        AddPersonProblem(AddPersonProblemCode.duplicateClaim),
      ]);
    }
    final Set<String> used = <String>{
      for (final RelationClaim claim in current.claims) claim.id.value,
    };
    int index = 1;
    while (used.contains('claim-$index')) {
      index++;
    }
    final ClaimRelation relation = switch (relative.sex) {
      PersonSex.male => ClaimRelation.brotherUnspecified,
      PersonSex.female => ClaimRelation.sisterUnspecified,
      null => ClaimRelation.siblingUnspecified,
    };
    final RelationClaim claim = RelationClaim(
      id: ClaimId('claim-$index'),
      subjectId: parentId,
      relativeId: relativeId,
      relation: relation,
      source: ClaimSource.userEntered,
    );
    final FamilyTreeChange change = current.tryAddClaim(claim);
    switch (change) {
      case FamilyTreeRejected(:final List<GraphIssue> issues):
        return AddPersonRejected(_problemsFromGraphIssues(issues));
      case FamilyTreeChanged(:final FamilyTree tree):
        _tree = tree;
        _lastSavedParentId = null;
        _lastSavedParentRole = null;
        _siblingConfirmedNotice = true;
        _sameParentSuggestion = null;
        _shortcutSpouseId = null;
        _cachedPlan = null;
        return AddPersonSaved(
          tree: tree,
          subjectId: owner,
          createdPersonId: null,
          linkedPersonId: relativeId,
          relation: null,
          firstPerson: false,
          siblingConfirmed: true,
        );
    }
  }
}

List<AddRelativeSiblingSuggestion> _siblingSuggestions({
  required FamilyTree tree,
  required PersonId subjectId,
  required PersonId parentId,
  required ParentRole parentRole,
}) {
  final Person? parent = tree.personById(parentId);
  if (parent == null) {
    return const <AddRelativeSiblingSuggestion>[];
  }
  final List<AddRelativeSiblingSuggestion> suggestions =
      <AddRelativeSiblingSuggestion>[];
  for (final RelationClaim claim in tree.claims) {
    if (claim.subjectId != subjectId ||
        (claim.status != ClaimStatus.declared &&
            claim.status != ClaimStatus.needsConfirmation) ||
        !_claimMatchesParentSide(claim.relation, parentRole)) {
      continue;
    }
    final Person? relative = tree.personById(claim.relativeId);
    if (relative == null || relative.id == parentId) {
      continue;
    }
    final bool alreadyConfirmed = tree.claims.any(
      (RelationClaim existing) =>
          ((existing.subjectId == parentId &&
                  existing.relativeId == relative.id) ||
              (existing.subjectId == relative.id &&
                  existing.relativeId == parentId)) &&
          _isSiblingClaimRelation(existing.relation),
    );
    if (alreadyConfirmed) {
      continue;
    }
    suggestions.add(
      AddRelativeSiblingSuggestion(
        parentId: parentId,
        parentName: parent.displayName,
        relativeId: relative.id,
        relativeName: relative.displayName,
        sourceClaimId: claim.id,
      ),
    );
  }
  return suggestions;
}

bool _claimMatchesParentSide(ClaimRelation relation, ParentRole parentRole) {
  return switch (parentRole) {
    ParentRole.mother =>
      relation == ClaimRelation.maternalUncle ||
          relation == ClaimRelation.maternalAunt,
    ParentRole.father =>
      relation == ClaimRelation.paternalUncle ||
          relation == ClaimRelation.paternalAunt,
  };
}

bool _isSiblingClaimRelation(ClaimRelation relation) {
  return switch (relation) {
    ClaimRelation.fullBrother ||
    ClaimRelation.fullSister ||
    ClaimRelation.fullSiblingUnspecified ||
    ClaimRelation.paternalBrother ||
    ClaimRelation.paternalSister ||
    ClaimRelation.paternalSiblingUnspecified ||
    ClaimRelation.maternalBrother ||
    ClaimRelation.maternalSister ||
    ClaimRelation.maternalSiblingUnspecified ||
    ClaimRelation.brotherUnspecified ||
    ClaimRelation.sisterUnspecified ||
    ClaimRelation.siblingUnspecified => true,
    _ => false,
  };
}
