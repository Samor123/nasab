import '../../domain/family/claim.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/family/union_period.dart';
import '../../domain/validation/graph_validator.dart';
import 'add_relative.dart';
import 'people_directory.dart';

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

/// Sibling kind selected on a brother/sister row.
enum AddPersonSiblingKind { full, paternal, maternal, unspecified }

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
    this.otherParentId,
    this.linkParentsAsCurrentSpouse = false,
  });

  final AddRelativeKind? relation;
  final AddTargetMode targetMode;
  final PersonId? existingTargetId;
  final String newPersonName;
  final AddPersonSex targetSex;
  final List<AddPersonRelativeRow> rows;
  final PersonId? otherParentId;
  final bool linkParentsAsCurrentSpouse;

  AddPersonDraft copyWith({
    Object? relation = _unset,
    AddTargetMode? targetMode,
    Object? existingTargetId = _unset,
    String? newPersonName,
    AddPersonSex? targetSex,
    List<AddPersonRelativeRow>? rows,
    Object? otherParentId = _unset,
    bool? linkParentsAsCurrentSpouse,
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
      otherParentId: identical(otherParentId, _unset)
          ? this.otherParentId
          : otherParentId as PersonId?,
      linkParentsAsCurrentSpouse:
          linkParentsAsCurrentSpouse ?? this.linkParentsAsCurrentSpouse,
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
      other.otherParentId == otherParentId &&
      other.linkParentsAsCurrentSpouse == linkParentsAsCurrentSpouse;

  @override
  int get hashCode => Object.hash(
    relation,
    targetMode,
    existingTargetId,
    newPersonName,
    targetSex,
    Object.hashAll(rows),
    otherParentId,
    linkParentsAsCurrentSpouse,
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
    this.personIds = const <PersonId>[],
    this.graphIssueCode,
    this.message,
  });

  final AddPersonProblemCode code;

  /// Stable key of the relative row this problem belongs to, when any.
  final int? rowKey;
  final List<PersonId> personIds;
  final GraphIssueCode? graphIssueCode;
  final String? message;

  @override
  String toString() =>
      'AddPersonProblem(${code.name}'
      '${rowKey == null ? '' : ', row $rowKey'}'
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
    required this.otherParent,
    required this.rows,
    required this.fatherDisplayName,
    required this.motherDisplayName,
    required this.canLinkParentsAsSpouse,
    required this.willCreateParentsUnion,
    required this.similarNewNameEntries,
    required this.problems,
    required this.canSave,
    required this.siblingSuggestions,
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
  final Person? otherParent;
  final List<AddPersonRelativeRow> rows;
  final String? fatherDisplayName;
  final String? motherDisplayName;
  final bool canLinkParentsAsSpouse;
  final bool willCreateParentsUnion;
  final List<PeopleEntry> similarNewNameEntries;
  final List<AddPersonProblem> problems;
  final bool canSave;
  final List<AddRelativeSiblingSuggestion> siblingSuggestions;

  bool get hasSimilarNewName => similarNewNameEntries.isNotEmpty;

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
  });

  final FamilyTree tree;
  final PersonId? subjectId;
  final PersonId? createdPersonId;
  final PersonId? linkedPersonId;
  final AddRelativeKind? relation;
  final bool firstPerson;
  final bool siblingConfirmed;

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
    this.linkedPersonId,
  );

  final AddPersonPlan plan;
  final FamilyTree? candidateTree;
  final PersonId? createdPersonId;
  final PersonId? linkedPersonId;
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
  const _PendingUnion(this.personAId, this.personBId, {this.rowKey});

  final PersonId personAId;
  final PersonId personBId;
  final int? rowKey;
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

    final AddTargetMode targetMode = isFirstPerson
        ? AddTargetMode.newPerson
        : draft.targetMode;
    final bool targetIsNew = targetMode == AddTargetMode.newPerson;
    final String trimmedName = draft.newPersonName.trim();
    final Person? existingTarget =
        !targetIsNew && draft.existingTargetId != null
        ? tree.personById(draft.existingTargetId!)
        : null;
    final Person? otherParent = draft.otherParentId == null
        ? null
        : tree.personById(draft.otherParentId!);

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

    final bool childOfCenter =
        !isFirstPerson &&
        relationOrNull != null &&
        relationOrNull.isChildOfSubject;
    final bool parentOfCenter =
        !isFirstPerson &&
        relationOrNull != null &&
        relationOrNull.isParentOfSubject;
    ParentRole? centerParentRole;
    if (!isFirstPerson && subject != null) {
      centerParentRole = _roleForSex(subject.sex);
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
      final ParentRole role = relationOrNull.directParentRole!;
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
      }
    }
    if (childOfCenter && !isFirstPerson) {
      if (draft.otherParentId != null) {
        if (otherParent == null) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.targetMissing,
              personIds: <PersonId>[draft.otherParentId!],
            ),
          );
        } else {
          if (otherParent.id == subjectId) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.otherParentSameAsSubject,
                personIds: <PersonId>[otherParent.id],
              ),
            );
          }
          if (existingTarget != null && otherParent.id == existingTarget.id) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.otherParentIsTarget,
                personIds: <PersonId>[otherParent.id],
              ),
            );
          }
          final ParentRole? otherRole = _roleForSex(otherParent.sex);
          if (otherRole == null) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.unknownParentSex,
                personIds: <PersonId>[otherParent.id],
              ),
            );
          } else if (centerParentRole != null &&
              otherRole == centerParentRole &&
              otherParent.id != subjectId) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.parentRoleConflict,
                personIds: <PersonId>[otherParent.id],
              ),
            );
          }
          if (otherRole != null &&
              _hasOppositeParentRole(tree, otherParent.id, otherRole)) {
            problems.add(
              AddPersonProblem(
                AddPersonProblemCode.parentRoleConflict,
                personIds: <PersonId>[otherParent.id],
              ),
            );
          }
        }
      }
    }

    // Row validation (new target only).
    final Map<PersonId, int> existingRowIds = <PersonId, int>{};
    for (final AddPersonRelativeRow row in activeRows) {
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
      tree: tree,
      problems: problems,
    );

    final bool canLinkParentsAsSpouse =
        targetIsNew &&
        parents.fatherKey != null &&
        parents.motherKey != null &&
        parents.fatherKey != parents.motherKey;
    final bool willCreateParentsUnion =
        canLinkParentsAsSpouse && draft.linkParentsAsCurrentSpouse;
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

    // Build the candidate tree only when cheap checks pass.
    FamilyTree? candidateTree;
    PersonId? createdPersonId;
    PersonId? linkedPersonId;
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
        effectiveSex: effectiveSex,
        activeRows: activeRows,
        centerParentRole: centerParentRole,
        childOfCenter: childOfCenter,
        parents: parents,
        otherParent: otherParent,
      );
      if (build.problems.isNotEmpty) {
        problems.addAll(build.problems);
      } else {
        candidateTree = build.tree;
        createdPersonId = build.createdPersonId;
        linkedPersonId = build.linkedPersonId;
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
      otherParent: otherParent,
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
    );
    return _AddPersonEvaluation(
      plan,
      candidateTree,
      createdPersonId,
      linkedPersonId,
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
      if (oppositeRow != null && draft.otherParentId != null) {
        if (!oppositeRow.isExisting ||
            oppositeRow.existingPersonId != draft.otherParentId) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.conflictingBiologicalParent,
              rowKey: oppositeRow.key,
              personIds: <PersonId>[draft.otherParentId!],
            ),
          );
        }
      }
      if (oppositeRow != null) {
        final Object oppositeKey = oppositeRow.isExisting
            ? oppositeRow.existingPersonId!
            : _rowKeyMarker(oppositeRow.key);
        if (draft.otherParentId == null ||
            (oppositeRow.isExisting &&
                oppositeRow.existingPersonId == draft.otherParentId)) {
          if (centerIsFather) {
            motherKey = oppositeKey;
          } else {
            fatherKey = oppositeKey;
          }
        }
      } else if (draft.otherParentId != null) {
        if (centerIsFather) {
          motherKey = draft.otherParentId;
        } else {
          fatherKey = draft.otherParentId;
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
    return null;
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
    required AddPersonSex effectiveSex,
    required List<AddPersonRelativeRow> activeRows,
    required ParentRole? centerParentRole,
    required bool childOfCenter,
    required _ParentResolution parents,
    required Person? otherParent,
  }) {
    final List<AddPersonProblem> problems = <AddPersonProblem>[];
    final List<Person> people = List<Person>.of(tree.people);
    final List<ParentLink> parentLinks = List<ParentLink>.of(tree.parentLinks);
    final List<UnionPeriod> unions = List<UnionPeriod>.of(tree.unions);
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
        if (draft.otherParentId != null) {
          oppositeId = draft.otherParentId;
        } else if (oppositeRow != null) {
          oppositeId = resolveRow(oppositeRow);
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

    void addParentLink(
      PersonId parentId,
      PersonId childId,
      ParentRole role, {
      int? rowKey,
      bool skipExactDuplicate = false,
    }) {
      if (hasConfirmedLink(parentId, childId, role)) {
        if (skipExactDuplicate) {
          return;
        }
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.duplicateParentLink,
            rowKey: rowKey,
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

    ClaimRelation siblingClaim(
      AddPersonSiblingKind kind,
      PersonSex? targetSex,
    ) {
      return switch (kind) {
        AddPersonSiblingKind.full => switch (targetSex) {
          PersonSex.male => ClaimRelation.fullBrother,
          PersonSex.female => ClaimRelation.fullSister,
          null => ClaimRelation.fullSiblingUnspecified,
        },
        AddPersonSiblingKind.paternal => switch (targetSex) {
          PersonSex.male => ClaimRelation.paternalBrother,
          PersonSex.female => ClaimRelation.paternalSister,
          null => ClaimRelation.paternalSiblingUnspecified,
        },
        AddPersonSiblingKind.maternal => switch (targetSex) {
          PersonSex.male => ClaimRelation.maternalBrother,
          PersonSex.female => ClaimRelation.maternalSister,
          null => ClaimRelation.maternalSiblingUnspecified,
        },
        AddPersonSiblingKind.unspecified => switch (targetSex) {
          PersonSex.male => ClaimRelation.brotherUnspecified,
          PersonSex.female => ClaimRelation.sisterUnspecified,
          null => ClaimRelation.siblingUnspecified,
        },
      };
    }

    void applySibling({
      required PersonId sourceId,
      required PersonId targetPersonId,
      required AddPersonSiblingKind kind,
      int? rowKey,
      ClaimRelation? claimOverride,
    }) {
      PersonId? sourceFather;
      PersonId? sourceMother;
      for (final ParentLink link in parentLinks) {
        if (link.childId != sourceId || !link.establishesBiologicalLineage) {
          continue;
        }
        if (link.role == ParentRole.father) {
          sourceFather ??= link.parentId;
        } else {
          sourceMother ??= link.parentId;
        }
      }
      final Person? targetPerson = peopleById[targetPersonId];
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
      final bool needsClaim;
      switch (kind) {
        case AddPersonSiblingKind.full:
          needsClaim = sourceFather == null || sourceMother == null;
        case AddPersonSiblingKind.paternal:
          needsClaim = sourceFather == null;
        case AddPersonSiblingKind.maternal:
          needsClaim = sourceMother == null;
        case AddPersonSiblingKind.unspecified:
          needsClaim = true;
      }
      if (needsClaim) {
        addPendingClaim(
          sourceId,
          targetPersonId,
          claimOverride ?? siblingClaim(kind, targetPerson?.sex),
          rowKey: rowKey,
        );
      }
    }

    void addCurrentUnion(PersonId a, PersonId b, {int? rowKey}) {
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
        if (union.isCurrent &&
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
      pendingUnions.add(_PendingUnion(a, b, rowKey: rowKey));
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
        addCurrentUnion(centerId, targetId);
      } else if (relation.isSibling) {
        final AddPersonSiblingKind kind = switch (relation) {
          AddRelativeKind.fullBrother ||
          AddRelativeKind.fullSister => AddPersonSiblingKind.full,
          AddRelativeKind.paternalBrother ||
          AddRelativeKind.paternalSister => AddPersonSiblingKind.paternal,
          AddRelativeKind.maternalBrother ||
          AddRelativeKind.maternalSister => AddPersonSiblingKind.maternal,
          _ => AddPersonSiblingKind.unspecified,
        };
        applySibling(
          sourceId: centerId,
          targetPersonId: targetId,
          kind: kind,
          claimOverride: relation.claimRelation,
        );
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
          claimOverride: siblingClaim(row.siblingKind, row.kind.personSex),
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

    // 5. Explicit parents' current union option.
    if (targetIsNew &&
        draft.linkParentsAsCurrentSpouse &&
        resolvedFatherId != null &&
        resolvedMotherId != null &&
        resolvedFatherId != resolvedMotherId) {
      addCurrentUnion(resolvedFatherId, resolvedMotherId, rowKey: null);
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

    final List<UnionPeriod> pendingBuilt = <UnionPeriod>[
      for (final _PendingUnion pending in pendingUnions)
        UnionPeriod(
          id: nextUnionId(),
          personAId: pending.personAId,
          personBId: pending.personBId,
          state: UnionState.current,
        ),
    ];
    final Map<PersonId, int> currentCounts = <PersonId, int>{};
    for (final UnionPeriod union in unions) {
      if (!union.isCurrent) {
        continue;
      }
      currentCounts[union.personAId] =
          (currentCounts[union.personAId] ?? 0) + 1;
      currentCounts[union.personBId] =
          (currentCounts[union.personBId] ?? 0) + 1;
    }
    for (final UnionPeriod union in pendingBuilt) {
      currentCounts[union.personAId] =
          (currentCounts[union.personAId] ?? 0) + 1;
      currentCounts[union.personBId] =
          (currentCounts[union.personBId] ?? 0) + 1;
    }
    final Set<PersonId> limitReported = <PersonId>{};
    for (final UnionPeriod union in pendingBuilt) {
      for (final PersonId personId in <PersonId>[
        union.personAId,
        union.personBId,
      ]) {
        if (!limitReported.add(personId)) {
          continue;
        }
        final Person? person = peopleById[personId];
        final int maxCurrent = switch (person?.sex) {
          PersonSex.male => 4,
          PersonSex.female => 1,
          null => 1,
        };
        if ((currentCounts[personId] ?? 0) > maxCurrent) {
          problems.add(
            AddPersonProblem(
              AddPersonProblemCode.unionLimitExceeded,
              personIds: <PersonId>[personId],
            ),
          );
        }
      }
    }
    final List<UnionPeriod> allUnions = <UnionPeriod>[
      ...unions,
      ...pendingBuilt,
    ];
    final GraphValidator validator = const GraphValidator();
    for (final UnionPeriod union in pendingBuilt) {
      for (final GraphIssue issue in validator.forbiddenUnionIssues(
        people: people,
        parentLinks: parentLinks,
        unions: allUnions,
        candidateUnion: union,
      )) {
        problems.add(
          AddPersonProblem(
            AddPersonProblemCode.forbiddenUnion,
            graphIssueCode: issue.code,
            personIds: issue.personIds,
            message: issue.message,
          ),
        );
      }
    }
    unions.addAll(pendingBuilt);

    if (problems.isNotEmpty) {
      return _BuildResult(
        null,
        problems,
        createdPersonId: createdPersonId,
        linkedPersonId: linkedPersonId,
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
        claims: claims,
        duplicateSuspicions: tree.duplicateSuspicions,
        mergeRecords: tree.mergeRecords,
      );
      return _BuildResult(
        candidate,
        const <AddPersonProblem>[],
        createdPersonId: createdPersonId,
        linkedPersonId: linkedPersonId,
      );
    } on FamilyGraphException catch (error) {
      problems.addAll(_problemsFromGraphIssues(error.issues));
      return _BuildResult(
        null,
        problems,
        createdPersonId: createdPersonId,
        linkedPersonId: linkedPersonId,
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
  });

  final FamilyTree? tree;
  final List<AddPersonProblem> problems;
  final PersonId? createdPersonId;
  final PersonId? linkedPersonId;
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

List<AddPersonProblem> _problemsFromGraphIssues(List<GraphIssue> issues) {
  return <AddPersonProblem>[
    for (final GraphIssue issue in issues)
      AddPersonProblem(
        _problemCodeForGraphIssue(issue.code),
        graphIssueCode: issue.code,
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

  FamilyTree? _cachedTree;
  AddPersonDraft? _cachedDraft;
  AddPersonPlan? _cachedPlan;

  FamilyTree get tree => _tree;
  FamilyTreeId get treeId => _treeId;
  AddPersonDraft get draft => _draft;
  bool get siblingConfirmedNotice => _siblingConfirmedNotice;
  bool get isDirty => _dirty;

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
    // The relationship kind may define sex: update the visible sex choice and
    // clear any previous explicit choice so the new kind is not contradicted.
    _draft = _draft.copyWith(
      relation: relation,
      targetSex: AddPersonSex.unset,
      otherParentId: relation != null && relation.isChildOfSubject
          ? _draft.otherParentId
          : null,
    );
    _dirty = true;
    _siblingConfirmedNotice = false;
    _sanitizeParentsUnion();
    _invalidate();
    return true;
  }

  bool setTargetMode(AddTargetMode mode) {
    if (_draft.targetMode == mode) {
      return false;
    }
    _draft = _draft.copyWith(
      targetMode: mode,
      linkParentsAsCurrentSpouse: mode == AddTargetMode.existingPerson
          ? false
          : _draft.linkParentsAsCurrentSpouse,
    );
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setExistingTarget(PersonId? personId) {
    if (_draft.existingTargetId == personId) {
      return false;
    }
    _draft = _draft.copyWith(existingTargetId: personId);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setNewPersonName(String name) {
    if (_draft.newPersonName == name) {
      return false;
    }
    _draft = _draft.copyWith(newPersonName: name);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setTargetSex(AddPersonSex sex) {
    if (_draft.targetSex == sex) {
      return false;
    }
    _draft = _draft.copyWith(targetSex: sex);
    _dirty = true;
    _invalidate();
    return true;
  }

  bool setOtherParent(PersonId? personId) {
    if (_draft.otherParentId == personId) {
      return false;
    }
    _draft = _draft.copyWith(otherParentId: personId);
    _dirty = true;
    _sanitizeParentsUnion();
    _invalidate();
    return true;
  }

  bool setLinkParentsAsCurrentSpouse(bool value) {
    if (_draft.linkParentsAsCurrentSpouse == value) {
      return false;
    }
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
    if (!plan.canLinkParentsAsSpouse) {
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
