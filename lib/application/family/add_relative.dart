import '../../domain/family/claim.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/family/union_period.dart';
import '../../domain/validation/graph_validator.dart';
import '../../domain/validation/mahram_gate.dart';
import 'people_directory.dart';

/// Relationship offered by the quick-add flow.
///
/// Parent, child and spouse kinds create structural records. Sibling kinds use
/// known confirmed parents of the relation owner when available and otherwise
/// stay as explicit declarations. Uncle and aunt kinds are always declarations
/// and never create a placeholder parent.
enum AddRelativeKind {
  father,
  mother,
  son,
  daughter,
  husband,
  wife,
  fullBrother,
  paternalBrother,
  maternalBrother,
  brotherUnspecified,
  fullSister,
  paternalSister,
  maternalSister,
  sisterUnspecified,
  siblingUnspecified,
  paternalUncle,
  paternalAunt,
  maternalUncle,
  maternalAunt,
  fatherSiblingUnspecified,
  motherSiblingUnspecified,
}

extension AddRelativeKindInfo on AddRelativeKind {
  /// Sex explicitly asserted by choosing this relationship, or `null` when the
  /// relationship does not determine it.
  PersonSex? get impliedSex {
    return switch (this) {
      AddRelativeKind.father ||
      AddRelativeKind.son ||
      AddRelativeKind.husband ||
      AddRelativeKind.fullBrother ||
      AddRelativeKind.paternalBrother ||
      AddRelativeKind.maternalBrother ||
      AddRelativeKind.brotherUnspecified ||
      AddRelativeKind.paternalUncle ||
      AddRelativeKind.maternalUncle => PersonSex.male,
      AddRelativeKind.mother ||
      AddRelativeKind.daughter ||
      AddRelativeKind.wife ||
      AddRelativeKind.fullSister ||
      AddRelativeKind.paternalSister ||
      AddRelativeKind.maternalSister ||
      AddRelativeKind.sisterUnspecified ||
      AddRelativeKind.paternalAunt ||
      AddRelativeKind.maternalAunt => PersonSex.female,
      AddRelativeKind.siblingUnspecified ||
      AddRelativeKind.fatherSiblingUnspecified ||
      AddRelativeKind.motherSiblingUnspecified => null,
    };
  }

  bool get isParentOfSubject =>
      this == AddRelativeKind.father || this == AddRelativeKind.mother;

  ParentRole? get directParentRole {
    return switch (this) {
      AddRelativeKind.father => ParentRole.father,
      AddRelativeKind.mother => ParentRole.mother,
      _ => null,
    };
  }

  bool get isChildOfSubject =>
      this == AddRelativeKind.son || this == AddRelativeKind.daughter;

  bool get isSpouse =>
      this == AddRelativeKind.husband || this == AddRelativeKind.wife;

  bool get isSibling =>
      claimRelation != null && _isSiblingClaim(claimRelation!);

  bool get isUncleAunt =>
      claimRelation != null && !_isSiblingClaim(claimRelation!);

  /// Claim asserted for this relationship when no structural proof is built.
  ClaimRelation? get claimRelation {
    return switch (this) {
      AddRelativeKind.fullBrother => ClaimRelation.fullBrother,
      AddRelativeKind.paternalBrother => ClaimRelation.paternalBrother,
      AddRelativeKind.maternalBrother => ClaimRelation.maternalBrother,
      AddRelativeKind.brotherUnspecified => ClaimRelation.brotherUnspecified,
      AddRelativeKind.fullSister => ClaimRelation.fullSister,
      AddRelativeKind.paternalSister => ClaimRelation.paternalSister,
      AddRelativeKind.maternalSister => ClaimRelation.maternalSister,
      AddRelativeKind.sisterUnspecified => ClaimRelation.sisterUnspecified,
      AddRelativeKind.siblingUnspecified => ClaimRelation.siblingUnspecified,
      AddRelativeKind.paternalUncle => ClaimRelation.paternalUncle,
      AddRelativeKind.paternalAunt => ClaimRelation.paternalAunt,
      AddRelativeKind.maternalUncle => ClaimRelation.maternalUncle,
      AddRelativeKind.maternalAunt => ClaimRelation.maternalAunt,
      AddRelativeKind.fatherSiblingUnspecified =>
        ClaimRelation.fatherSiblingUnspecified,
      AddRelativeKind.motherSiblingUnspecified =>
        ClaimRelation.motherSiblingUnspecified,
      _ => null,
    };
  }
}

bool _isSiblingClaim(ClaimRelation relation) {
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

/// Whether the target of the relationship is a new or existing person.
enum AddTargetMode { newPerson, existingPerson }

/// Machine-readable reasons an add or link attempt cannot be saved.
enum AddRelativeProblemCode {
  treeMismatch,
  subjectMissing,
  relationRequired,
  blankName,
  targetMissing,
  targetIsSubject,
  targetSexConflict,
  unknownParentSex,
  subjectParentRoleRequired,
  otherParentMissing,
  otherParentSameAsSubject,
  otherParentIsTarget,
  otherParentRoleRequired,
  parentRoleConflict,
  duplicateCurrentUnion,
  conflictingBiologicalParent,
  duplicateParentLink,
  ancestryCycle,
  duplicateClaim,
  duplicateClaimId,
  duplicateUnionId,
  duplicateSiblingClaim,
  staleSiblingSuggestion,
  forbiddenUnion,
  claimWarningPending,
  unionLimitExceeded,
  graphRejected,
}

/// One blocking validation or graph problem.
class AddRelativeProblem {
  const AddRelativeProblem(
    this.code, {
    this.graphIssueCode,
    this.reason,
    this.personIds = const <PersonId>[],
  });

  final AddRelativeProblemCode code;
  final GraphIssueCode? graphIssueCode;
  final UnionForbiddenReason? reason;
  final List<PersonId> personIds;

  @override
  String toString() =>
      'AddRelativeProblem(${code.name}${graphIssueCode == null ? '' : ':${graphIssueCode!.name}'})';
}

/// Immutable inputs of the quick-add planner.
class AddRelativeDraft {
  const AddRelativeDraft({
    this.relation,
    this.targetMode = AddTargetMode.newPerson,
    this.existingTargetId,
    this.newPersonName = '',
    this.otherParentId,
    this.subjectParentRole,
    this.otherParentRole,
    this.spouseConsummated = true,
    this.acknowledgeClaimWarnings = false,
  });

  final AddRelativeKind? relation;
  final AddTargetMode targetMode;
  final PersonId? existingTargetId;
  final String newPersonName;

  /// Selected other parent for a child, or `null` for unknown.
  final PersonId? otherParentId;

  /// Explicit parent role used only when the relation owner's sex is unknown.
  final ParentRole? subjectParentRole;

  /// Explicit role used only when the other parent's sex is unknown.
  final ParentRole? otherParentRole;
  final bool spouseConsummated;
  final bool acknowledgeClaimWarnings;

  AddRelativeDraft copyWith({
    Object? relation = _unset,
    AddTargetMode? targetMode,
    Object? existingTargetId = _unset,
    String? newPersonName,
    Object? otherParentId = _unset,
    Object? subjectParentRole = _unset,
    Object? otherParentRole = _unset,
    bool? spouseConsummated,
    bool? acknowledgeClaimWarnings,
  }) {
    return AddRelativeDraft(
      relation: identical(relation, _unset)
          ? this.relation
          : relation as AddRelativeKind?,
      targetMode: targetMode ?? this.targetMode,
      existingTargetId: identical(existingTargetId, _unset)
          ? this.existingTargetId
          : existingTargetId as PersonId?,
      newPersonName: newPersonName ?? this.newPersonName,
      otherParentId: identical(otherParentId, _unset)
          ? this.otherParentId
          : otherParentId as PersonId?,
      subjectParentRole: identical(subjectParentRole, _unset)
          ? this.subjectParentRole
          : subjectParentRole as ParentRole?,
      otherParentRole: identical(otherParentRole, _unset)
          ? this.otherParentRole
          : otherParentRole as ParentRole?,
      spouseConsummated: spouseConsummated ?? this.spouseConsummated,
      acknowledgeClaimWarnings:
          acknowledgeClaimWarnings ?? this.acknowledgeClaimWarnings,
    );
  }
}

const Object _unset = Object();

/// A pending sibling confirmation offered after adding the missing parent.
///
/// For example, after a maternal uncle claim exists and the mother is added,
/// confirming siblinghood records a sibling declaration between the mother and
/// the uncle without inventing grandparents.
class AddRelativeSiblingSuggestion {
  const AddRelativeSiblingSuggestion({
    required this.parentId,
    required this.parentName,
    required this.relativeId,
    required this.relativeName,
    required this.sourceClaimId,
  });

  final PersonId parentId;
  final String parentName;
  final PersonId relativeId;
  final String relativeName;
  final ClaimId sourceClaimId;
}

/// Pure result of validating a draft against one tree snapshot.
class AddRelativePlan {
  const AddRelativePlan({
    required this.treeId,
    required this.subjectId,
    required this.subjectEntry,
    required this.subjectSimilarEntries,
    required this.relation,
    required this.targetMode,
    required this.existingTarget,
    required this.trimmedNewName,
    required this.otherParent,
    required this.similarNewNameEntries,
    required this.problems,
    required this.canSave,
    required this.isFirstPerson,
    required this.needsSubjectParentRole,
    required this.needsOtherParentRole,
    required this.siblingSuggestions,
  });

  final FamilyTreeId treeId;
  final PersonId? subjectId;
  final PeopleEntry? subjectEntry;
  final List<PeopleEntry> subjectSimilarEntries;
  final AddRelativeKind? relation;
  final AddTargetMode targetMode;
  final Person? existingTarget;
  final String trimmedNewName;
  final Person? otherParent;
  final List<PeopleEntry> similarNewNameEntries;
  final List<AddRelativeProblem> problems;
  final bool canSave;
  final bool isFirstPerson;
  final bool needsSubjectParentRole;
  final bool needsOtherParentRole;
  final List<AddRelativeSiblingSuggestion> siblingSuggestions;

  bool get hasSimilarNewName => similarNewNameEntries.isNotEmpty;

  bool get subjectHasSimilarName => subjectSimilarEntries.isNotEmpty;

  String get targetDisplayName => targetMode == AddTargetMode.existingPerson
      ? existingTarget?.displayName ?? ''
      : trimmedNewName;

  PersonId? get existingTargetId => existingTarget?.id;
}

/// Result of a save or sibling confirmation attempt.
sealed class AddRelativeSaveResult {
  const AddRelativeSaveResult();
}

/// Accepted edit with the new immutable tree.
final class AddRelativeSaved extends AddRelativeSaveResult {
  const AddRelativeSaved({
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
}

/// Rejected edit; the tree is untouched.
final class AddRelativeRejected extends AddRelativeSaveResult {
  AddRelativeRejected(List<AddRelativeProblem> problems)
    : problems = List<AddRelativeProblem>.unmodifiable(problems);

  final List<AddRelativeProblem> problems;
}

class _AddRelativeEvaluation {
  const _AddRelativeEvaluation(this.plan, this.preparedTree);

  final AddRelativePlan plan;
  final FamilyTree? preparedTree;
}

/// Validates and plans quick-add edits against one immutable tree.
class AddRelativePlanner {
  const AddRelativePlanner();

  AddRelativePlan plan({
    required FamilyTree tree,
    required PersonId? subjectId,
    required AddRelativeDraft draft,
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

  _AddRelativeEvaluation _evaluate({
    required FamilyTree tree,
    required PersonId? subjectId,
    required AddRelativeDraft draft,
    PersonId? lastSavedParentId,
    ParentRole? lastSavedParentRole,
  }) {
    final PeopleDirectory directory = PeopleDirectory.fromTree(
      tree,
      anchorId: subjectId,
    );
    final PeopleEntry? subjectEntry = subjectId == null
        ? null
        : directory.entryById(subjectId);
    final List<AddRelativeProblem> problems = <AddRelativeProblem>[];

    if (subjectId != null && subjectEntry == null) {
      problems.add(
        AddRelativeProblem(
          AddRelativeProblemCode.subjectMissing,
          personIds: <PersonId>[subjectId],
        ),
      );
    }

    final String trimmedName = draft.newPersonName.trim();
    final bool isFirstPerson = subjectId == null;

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
    if (!isFirstPerson &&
        draft.targetMode == AddTargetMode.newPerson &&
        trimmedName.isNotEmpty) {
      final String normalized = normalizePersonSearchText(trimmedName);
      for (final PeopleEntry entry in directory.entries) {
        if (entry.normalizedName == normalized) {
          similarNew.add(entry);
        }
      }
    } else if (isFirstPerson && trimmedName.isNotEmpty) {
      final String normalized = normalizePersonSearchText(trimmedName);
      for (final PeopleEntry entry in directory.entries) {
        if (entry.normalizedName == normalized) {
          similarNew.add(entry);
        }
      }
    }

    final AddRelativeKind? relation = isFirstPerson ? null : draft.relation;
    final Person? existingTarget =
        draft.targetMode == AddTargetMode.existingPerson
        ? (draft.existingTargetId == null
              ? null
              : tree.personById(draft.existingTargetId!))
        : null;
    final Person? subject = subjectId == null
        ? null
        : tree.personById(subjectId);
    final Person? otherParent = draft.otherParentId == null
        ? null
        : tree.personById(draft.otherParentId!);

    if (!isFirstPerson && relation == null) {
      problems.add(
        const AddRelativeProblem(AddRelativeProblemCode.relationRequired),
      );
    }

    if (isFirstPerson || draft.targetMode == AddTargetMode.newPerson) {
      if (trimmedName.isEmpty) {
        problems.add(
          const AddRelativeProblem(AddRelativeProblemCode.blankName),
        );
      }
    } else {
      if (draft.existingTargetId == null) {
        problems.add(
          const AddRelativeProblem(AddRelativeProblemCode.targetMissing),
        );
      } else if (existingTarget == null) {
        problems.add(
          AddRelativeProblem(
            AddRelativeProblemCode.targetMissing,
            personIds: <PersonId>[draft.existingTargetId!],
          ),
        );
      } else if (existingTarget.id == subjectId) {
        problems.add(
          AddRelativeProblem(
            AddRelativeProblemCode.targetIsSubject,
            personIds: <PersonId>[existingTarget.id],
          ),
        );
      }
      if (existingTarget != null &&
          relation?.impliedSex != null &&
          existingTarget.sex != null &&
          existingTarget.sex != relation!.impliedSex) {
        problems.add(
          AddRelativeProblem(
            AddRelativeProblemCode.targetSexConflict,
            personIds: <PersonId>[existingTarget.id],
          ),
        );
      }
      if (existingTarget != null &&
          relation != null &&
          relation.isParentOfSubject &&
          existingTarget.sex == null) {
        problems.add(
          AddRelativeProblem(
            AddRelativeProblemCode.unknownParentSex,
            personIds: <PersonId>[existingTarget.id],
          ),
        );
      }
    }

    ParentRole? resolvedSubjectRole;
    ParentRole? resolvedOtherParentRole;
    final bool needsSubjectRole =
        !isFirstPerson &&
        relation != null &&
        relation.isChildOfSubject &&
        subject != null &&
        subject.sex == null;
    final bool needsOtherParentRole =
        !isFirstPerson &&
        relation != null &&
        relation.isChildOfSubject &&
        otherParent != null &&
        otherParent.sex == null;

    if (!isFirstPerson &&
        relation != null &&
        relation.isChildOfSubject &&
        subject != null) {
      // R02: an explicitly recorded sex is required to fill a parent role.
      // The old 0016 exception for unknown-sex parents is intentionally gone.
      resolvedSubjectRole = _roleForSex(subject.sex);
      if (resolvedSubjectRole == null) {
        problems.add(
          AddRelativeProblem(
            AddRelativeProblemCode.unknownParentSex,
            personIds: <PersonId>[subject.id],
          ),
        );
      }
      if (draft.otherParentId != null) {
        if (otherParent == null) {
          problems.add(
            AddRelativeProblem(
              AddRelativeProblemCode.otherParentMissing,
              personIds: <PersonId>[draft.otherParentId!],
            ),
          );
        } else {
          if (otherParent.id == subjectId) {
            problems.add(
              AddRelativeProblem(
                AddRelativeProblemCode.otherParentSameAsSubject,
                personIds: <PersonId>[otherParent.id],
              ),
            );
          }
          if (existingTarget != null && otherParent.id == existingTarget.id) {
            problems.add(
              AddRelativeProblem(
                AddRelativeProblemCode.otherParentIsTarget,
                personIds: <PersonId>[otherParent.id],
              ),
            );
          }
          if (otherParent.id != subjectId &&
              (existingTarget == null || otherParent.id != existingTarget.id)) {
            resolvedOtherParentRole = _roleForSex(otherParent.sex);
            if (resolvedOtherParentRole == null) {
              problems.add(
                AddRelativeProblem(
                  AddRelativeProblemCode.unknownParentSex,
                  personIds: <PersonId>[otherParent.id],
                ),
              );
            } else if (resolvedSubjectRole != null &&
                resolvedOtherParentRole == resolvedSubjectRole) {
              problems.add(
                const AddRelativeProblem(
                  AddRelativeProblemCode.parentRoleConflict,
                ),
              );
            }
          }
        }
      }
    }

    if (!isFirstPerson &&
        relation != null &&
        relation.isSpouse &&
        existingTarget != null &&
        existingTarget.id != subjectId) {
      final bool hasCurrent = tree.unions.any(
        (UnionPeriod union) =>
            union.isCurrent &&
            union.involves(subjectId) &&
            union.involves(existingTarget.id),
      );
      if (hasCurrent) {
        problems.add(
          AddRelativeProblem(
            AddRelativeProblemCode.duplicateCurrentUnion,
            personIds: <PersonId>[subjectId, existingTarget.id],
          ),
        );
      }
    }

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

    FamilyTree? preparedTree;
    if (problems.isEmpty && (isFirstPerson || subjectEntry != null)) {
      final _CandidateResult candidate = isFirstPerson
          ? _buildFirstPersonCandidate(tree: tree, trimmedName: trimmedName)
          : _buildRelativeCandidate(
              tree: tree,
              subjectId: subjectId,
              subject: subject!,
              draft: draft,
              relation: relation!,
              trimmedName: trimmedName,
              existingTarget: existingTarget,
              otherParent: otherParent,
              resolvedSubjectRole: resolvedSubjectRole,
              resolvedOtherParentRole: resolvedOtherParentRole,
            );
      if (candidate.problems.isNotEmpty) {
        problems.addAll(candidate.problems);
      } else {
        preparedTree = candidate.tree;
      }
    }

    final AddRelativePlan plan = AddRelativePlan(
      treeId: tree.id,
      subjectId: subjectId,
      subjectEntry: subjectEntry,
      subjectSimilarEntries: List<PeopleEntry>.unmodifiable(subjectSimilar),
      relation: relation,
      targetMode: isFirstPerson ? AddTargetMode.newPerson : draft.targetMode,
      existingTarget: existingTarget,
      trimmedNewName: trimmedName,
      otherParent: isFirstPerson ? null : otherParent,
      similarNewNameEntries: List<PeopleEntry>.unmodifiable(similarNew),
      problems: List<AddRelativeProblem>.unmodifiable(problems),
      canSave: problems.isEmpty && preparedTree != null,
      isFirstPerson: isFirstPerson,
      needsSubjectParentRole: needsSubjectRole,
      needsOtherParentRole: needsOtherParentRole,
      siblingSuggestions: List<AddRelativeSiblingSuggestion>.unmodifiable(
        suggestions,
      ),
    );
    return _AddRelativeEvaluation(plan, preparedTree);
  }

  _CandidateResult _buildFirstPersonCandidate({
    required FamilyTree tree,
    required String trimmedName,
  }) {
    final PersonId personId = _nextPersonId(tree);
    final Person person = Person(id: personId, displayName: trimmedName);
    final FamilyTreeChange change = tree.tryAddPerson(person);
    return switch (change) {
      FamilyTreeChanged(:final FamilyTree tree) => _CandidateResult(tree),
      FamilyTreeRejected(:final List<GraphIssue> issues) => _CandidateResult(
        null,
        _problemsFromGraph(issues),
      ),
    };
  }

  _CandidateResult _buildRelativeCandidate({
    required FamilyTree tree,
    required PersonId subjectId,
    required Person subject,
    required AddRelativeDraft draft,
    required AddRelativeKind relation,
    required String trimmedName,
    required Person? existingTarget,
    required Person? otherParent,
    required ParentRole? resolvedSubjectRole,
    required ParentRole? resolvedOtherParentRole,
  }) {
    FamilyTree candidate = tree;
    PersonId? createdPersonId;
    PersonId targetId;
    if (draft.targetMode == AddTargetMode.existingPerson) {
      targetId = existingTarget!.id;
    } else {
      createdPersonId = _nextPersonId(candidate);
      final FamilyTreeChange added = candidate.tryAddPerson(
        Person(
          id: createdPersonId,
          displayName: trimmedName,
          sex: relation.impliedSex,
        ),
      );
      final FamilyTree? afterAdd = _acceptChange(added);
      if (afterAdd == null) {
        return _CandidateResult(null, _problemsFromChange(added));
      }
      candidate = afterAdd;
      targetId = createdPersonId;
    }

    FamilyTreeChange lastChange = FamilyTreeChanged(candidate);

    if (relation.isParentOfSubject) {
      final ParentLink link = ParentLink(
        parentId: targetId,
        childId: subjectId,
        role: relation.directParentRole!,
        type: ParentLinkType.biological,
        status: ParentLinkStatus.confirmed,
      );
      if (candidate.parentLinks.contains(link)) {
        return const _CandidateResult(null, <AddRelativeProblem>[
          AddRelativeProblem(AddRelativeProblemCode.duplicateParentLink),
        ]);
      }
      lastChange = candidate.tryAddParentLink(link);
      final FamilyTree? next = _acceptChange(lastChange);
      if (next == null) {
        return _CandidateResult(null, _problemsFromChange(lastChange));
      }
      candidate = next;
    } else if (relation.isChildOfSubject) {
      final ParentLink subjectLink = ParentLink(
        parentId: subjectId,
        childId: targetId,
        role: resolvedSubjectRole!,
        type: ParentLinkType.biological,
        status: ParentLinkStatus.confirmed,
      );
      if (candidate.parentLinks.contains(subjectLink)) {
        return const _CandidateResult(null, <AddRelativeProblem>[
          AddRelativeProblem(AddRelativeProblemCode.duplicateParentLink),
        ]);
      }
      lastChange = candidate.tryAddParentLink(subjectLink);
      final FamilyTree? next = _acceptChange(lastChange);
      if (next == null) {
        return _CandidateResult(null, _problemsFromChange(lastChange));
      }
      candidate = next;
      if (otherParent != null && otherParent.id != subjectId) {
        final ParentLink otherLink = ParentLink(
          parentId: otherParent.id,
          childId: targetId,
          role: resolvedOtherParentRole!,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        );
        if (candidate.parentLinks.contains(otherLink)) {
          return const _CandidateResult(null, <AddRelativeProblem>[
            AddRelativeProblem(AddRelativeProblemCode.duplicateParentLink),
          ]);
        }
        lastChange = candidate.tryAddParentLink(otherLink);
        final FamilyTree? nextWithOther = _acceptChange(lastChange);
        if (nextWithOther == null) {
          return _CandidateResult(null, _problemsFromChange(lastChange));
        }
        candidate = nextWithOther;
      }
    } else if (relation.isSpouse) {
      UnionPeriod union = UnionPeriod(
        id: _nextUnionId(candidate),
        personAId: subjectId,
        personBId: targetId,
        state: draft.spouseConsummated
            ? UnionState.current
            : UnionState.contracted,
        consummation: draft.spouseConsummated
            ? ConsummationStatus.consummated
            : ConsummationStatus.notConsummated,
      );
      final MahramCheckResult check = const MahramGate().checkCandidate(
        people: candidate.people,
        parentLinks: candidate.parentLinks,
        unions: candidate.unions,
        breastfeedingLinks: candidate.breastfeedingLinks,
        claims: candidate.claims,
        candidateUnion: union,
      );
      if (check.claimWarnings.isNotEmpty) {
        if (!draft.acknowledgeClaimWarnings) {
          return _CandidateResult(null, <AddRelativeProblem>[
            AddRelativeProblem(
              AddRelativeProblemCode.claimWarningPending,
              personIds: <PersonId>[
                for (final MahramClaimWarning warning in check.claimWarnings)
                  warning.subjectId,
                for (final MahramClaimWarning warning in check.claimWarnings)
                  warning.relativeId,
              ],
            ),
          ]);
        }
        union = union.copyWith(
          acknowledgedClaimIds: check.claimWarnings
              .map((MahramClaimWarning warning) => warning.claimId)
              .toList(growable: false),
        );
      }
      lastChange = candidate.tryAddUnion(union);
      final FamilyTree? next = _acceptChange(lastChange);
      if (next == null) {
        return _CandidateResult(null, _problemsFromChange(lastChange));
      }
      candidate = next;
    } else if (relation.isSibling) {
      // Only the parents that the sibling kind actually shares are copied, and
      // only when they are already confirmed biological links of the relation
      // owner. Unspecified sibling kinds never fabricate a shared parent: they
      // stay as an explicit declaration instead.
      final bool copyFather;
      final bool copyMother;
      switch (relation) {
        case AddRelativeKind.fullBrother || AddRelativeKind.fullSister:
          copyFather = true;
          copyMother = true;
        case AddRelativeKind.paternalBrother || AddRelativeKind.paternalSister:
          copyFather = true;
          copyMother = false;
        case AddRelativeKind.maternalBrother || AddRelativeKind.maternalSister:
          copyFather = false;
          copyMother = true;
        case AddRelativeKind.brotherUnspecified ||
            AddRelativeKind.sisterUnspecified ||
            AddRelativeKind.siblingUnspecified:
          copyFather = false;
          copyMother = false;
        default:
          copyFather = false;
          copyMother = false;
      }
      final List<ParentLink> lineageLinks = <ParentLink>[
        for (final ParentLink link in candidate.parentLinksOfChild(subjectId))
          if (link.establishesBiologicalLineage &&
              ((link.role == ParentRole.father && copyFather) ||
                  (link.role == ParentRole.mother && copyMother)))
            link,
      ];
      if (lineageLinks.isNotEmpty) {
        for (final ParentLink parentLink in lineageLinks) {
          final ParentLink siblingLink = ParentLink(
            parentId: parentLink.parentId,
            childId: targetId,
            role: parentLink.role,
            type: ParentLinkType.biological,
            status: ParentLinkStatus.confirmed,
          );
          if (candidate.parentLinks.contains(siblingLink)) {
            continue;
          }
          lastChange = candidate.tryAddParentLink(siblingLink);
          final FamilyTree? next = _acceptChange(lastChange);
          if (next == null) {
            return _CandidateResult(null, _problemsFromChange(lastChange));
          }
          candidate = next;
        }
      }
      final bool isFullSiblingKind =
          relation == AddRelativeKind.fullBrother ||
          relation == AddRelativeKind.fullSister;
      final bool hasKnownFather = candidate
          .parentLinksOfChild(subjectId)
          .any(
            (ParentLink link) =>
                link.establishesBiologicalLineage &&
                link.role == ParentRole.father,
          );
      final bool hasKnownMother = candidate
          .parentLinksOfChild(subjectId)
          .any(
            (ParentLink link) =>
                link.establishesBiologicalLineage &&
                link.role == ParentRole.mother,
          );
      final bool needsClaim =
          lineageLinks.isEmpty ||
          (isFullSiblingKind && (!hasKnownFather || !hasKnownMother));
      if (needsClaim) {
        final Person? targetPerson = candidate.personById(targetId);
        final ClaimRelation claimRelation = isFullSiblingKind
            ? switch (targetPerson?.sex) {
                PersonSex.male => ClaimRelation.fullBrother,
                PersonSex.female => ClaimRelation.fullSister,
                null => ClaimRelation.fullSiblingUnspecified,
              }
            : relation.claimRelation!;
        final RelationClaim claim = RelationClaim(
          id: _nextClaimId(candidate),
          subjectId: subjectId,
          relativeId: targetId,
          relation: claimRelation,
          source: ClaimSource.userEntered,
        );
        if (_hasClaimFact(candidate, claim)) {
          return _CandidateResult(null, const <AddRelativeProblem>[
            AddRelativeProblem(AddRelativeProblemCode.duplicateClaim),
          ]);
        }
        lastChange = candidate.tryAddClaim(claim);
        final FamilyTree? next = _acceptChange(lastChange);
        if (next == null) {
          return _CandidateResult(null, _problemsFromChange(lastChange));
        }
        candidate = next;
      }
    } else if (relation.claimRelation != null) {
      final RelationClaim claim = RelationClaim(
        id: _nextClaimId(candidate),
        subjectId: subjectId,
        relativeId: targetId,
        relation: relation.claimRelation!,
        source: ClaimSource.userEntered,
      );
      if (_hasClaimFact(candidate, claim)) {
        return _CandidateResult(null, const <AddRelativeProblem>[
          AddRelativeProblem(AddRelativeProblemCode.duplicateClaim),
        ]);
      }
      lastChange = candidate.tryAddClaim(claim);
      final FamilyTree? next = _acceptChange(lastChange);
      if (next == null) {
        return _CandidateResult(null, _problemsFromChange(lastChange));
      }
      candidate = next;
    }

    return _CandidateResult(
      candidate,
      const <AddRelativeProblem>[],
      createdPersonId,
      targetId,
    );
  }

  _CandidateResult _confirmSibling({
    required FamilyTree tree,
    required PersonId subjectId,
    required PersonId parentId,
    required PersonId relativeId,
    required ParentRole parentRole,
  }) {
    final Person? subject = tree.personById(subjectId);
    final Person? parent = tree.personById(parentId);
    final Person? relative = tree.personById(relativeId);
    if (subject == null) {
      return _CandidateResult(null, <AddRelativeProblem>[
        AddRelativeProblem(
          AddRelativeProblemCode.subjectMissing,
          personIds: <PersonId>[subjectId],
        ),
      ]);
    }
    if (parent == null || relative == null) {
      return _CandidateResult(null, <AddRelativeProblem>[
        AddRelativeProblem(
          AddRelativeProblemCode.targetMissing,
          personIds: <PersonId>[
            if (parent == null) parentId,
            if (relative == null) relativeId,
          ],
        ),
      ]);
    }
    if (parentId == relativeId) {
      return const _CandidateResult(null, <AddRelativeProblem>[
        AddRelativeProblem(AddRelativeProblemCode.targetIsSubject),
      ]);
    }
    final bool pending = tree.claims.any(
      (RelationClaim claim) =>
          claim.subjectId == subjectId &&
          claim.relativeId == relativeId &&
          (claim.status == ClaimStatus.declared ||
              claim.status == ClaimStatus.needsConfirmation) &&
          _claimMatchesParentSide(claim.relation, parentRole),
    );
    if (!pending) {
      return const _CandidateResult(null, <AddRelativeProblem>[
        AddRelativeProblem(AddRelativeProblemCode.staleSiblingSuggestion),
      ]);
    }
    final bool alreadyConfirmed = tree.claims.any(
      (RelationClaim claim) =>
          ((claim.subjectId == parentId && claim.relativeId == relativeId) ||
              (claim.subjectId == relativeId &&
                  claim.relativeId == parentId)) &&
          _isSiblingClaim(claim.relation),
    );
    if (alreadyConfirmed) {
      return const _CandidateResult(null, <AddRelativeProblem>[
        AddRelativeProblem(AddRelativeProblemCode.duplicateSiblingClaim),
      ]);
    }
    final ClaimRelation relation = switch (relative.sex) {
      PersonSex.male => ClaimRelation.brotherUnspecified,
      PersonSex.female => ClaimRelation.sisterUnspecified,
      null => ClaimRelation.siblingUnspecified,
    };
    final RelationClaim claim = RelationClaim(
      id: _nextClaimId(tree),
      subjectId: parentId,
      relativeId: relativeId,
      relation: relation,
      source: ClaimSource.userEntered,
    );
    final FamilyTreeChange change = tree.tryAddClaim(claim);
    final FamilyTree? candidate = _acceptChange(change);
    if (candidate == null) {
      return _CandidateResult(null, _problemsFromChange(change));
    }
    return _CandidateResult(candidate);
  }
}

FamilyTree? _acceptChange(FamilyTreeChange change) {
  return switch (change) {
    FamilyTreeChanged(:final FamilyTree tree) => tree,
    FamilyTreeRejected() => null,
  };
}

List<AddRelativeProblem> _problemsFromChange(FamilyTreeChange change) {
  if (change is FamilyTreeRejected) {
    return _problemsFromGraph(change.issues);
  }
  return const <AddRelativeProblem>[];
}

List<AddRelativeProblem> _problemsFromGraph(List<GraphIssue> issues) {
  return <AddRelativeProblem>[
    for (final GraphIssue issue in issues)
      AddRelativeProblem(
        issue.code == GraphIssueCode.forbiddenUnion &&
                (issue.reason == UnionForbiddenReason.fifthWife ||
                    issue.reason == UnionForbiddenReason.womanSecondUnion)
            ? AddRelativeProblemCode.unionLimitExceeded
            : _problemForGraphIssue(issue.code),
        graphIssueCode: issue.code,
        reason: issue.reason,
        personIds: issue.personIds,
      ),
  ];
}

AddRelativeProblemCode _problemForGraphIssue(GraphIssueCode code) {
  return switch (code) {
    GraphIssueCode.conflictingBiologicalParent =>
      AddRelativeProblemCode.conflictingBiologicalParent,
    GraphIssueCode.duplicateParentLink =>
      AddRelativeProblemCode.duplicateParentLink,
    GraphIssueCode.ancestryCycle => AddRelativeProblemCode.ancestryCycle,
    GraphIssueCode.duplicateClaim => AddRelativeProblemCode.duplicateClaim,
    GraphIssueCode.duplicateClaimId => AddRelativeProblemCode.duplicateClaimId,
    GraphIssueCode.duplicateUnionId => AddRelativeProblemCode.duplicateUnionId,
    GraphIssueCode.forbiddenUnion => AddRelativeProblemCode.forbiddenUnion,
    _ => AddRelativeProblemCode.graphRejected,
  };
}

class _CandidateResult {
  const _CandidateResult(
    this.tree, [
    this.problems = const <AddRelativeProblem>[],
    this.createdPersonId,
    this.linkedPersonId,
  ]);

  final FamilyTree? tree;
  final List<AddRelativeProblem> problems;
  final PersonId? createdPersonId;
  final PersonId? linkedPersonId;
}

/// Mutable session for one opened quick-add flow.
///
/// The relation owner identity is pinned when the session opens. Saving checks
/// the supplied latest tree and never redirects the edit to another person when
/// the pinned owner disappeared. After a successful save the session keeps the
/// owner and relation, clears the target fields and clears the other-parent
/// choice so it never carries implicitly to the next child.
class AddRelativeSession {
  AddRelativeSession({required FamilyTree tree, required this.subjectId})
    : _tree = tree,
      _treeId = tree.id;

  FamilyTree _tree;
  final FamilyTreeId _treeId;
  final PersonId? subjectId;
  AddRelativeDraft _draft = const AddRelativeDraft();
  PersonId? _lastSavedParentId;
  ParentRole? _lastSavedParentRole;
  bool _siblingConfirmedNotice = false;

  FamilyTree get tree => _tree;
  FamilyTreeId get treeId => _treeId;
  AddRelativeDraft get draft => _draft;
  bool get siblingConfirmedNotice => _siblingConfirmedNotice;

  AddRelativePlan get plan => const AddRelativePlanner().plan(
    tree: _tree,
    subjectId: subjectId,
    draft: _draft,
    lastSavedParentId: _lastSavedParentId,
    lastSavedParentRole: _lastSavedParentRole,
  );

  void setRelation(AddRelativeKind? relation) {
    if (_draft.relation == relation) {
      return;
    }
    _draft = _draft.copyWith(relation: relation);
    _siblingConfirmedNotice = false;
  }

  void setTargetMode(AddTargetMode mode) {
    if (_draft.targetMode == mode) {
      return;
    }
    _draft = _draft.copyWith(targetMode: mode);
  }

  void setExistingTarget(PersonId? personId) {
    if (_draft.existingTargetId == personId) {
      return;
    }
    _draft = _draft.copyWith(existingTargetId: personId);
  }

  void setNewPersonName(String name) {
    if (_draft.newPersonName == name) {
      return;
    }
    _draft = _draft.copyWith(newPersonName: name);
  }

  void setOtherParent(PersonId? personId) {
    if (_draft.otherParentId == personId) {
      return;
    }
    _draft = _draft.copyWith(
      otherParentId: personId,
      otherParentRole: personId == null ? null : _draft.otherParentRole,
    );
  }

  void setSubjectParentRole(ParentRole? role) {
    if (_draft.subjectParentRole == role) {
      return;
    }
    _draft = _draft.copyWith(subjectParentRole: role);
  }

  void setOtherParentRole(ParentRole? role) {
    if (_draft.otherParentRole == role) {
      return;
    }
    _draft = _draft.copyWith(otherParentRole: role);
  }

  /// Attempts to save the current draft.
  ///
  /// When [latestTree] is supplied it is treated as the current stored tree;
  /// a changed tree identity, missing pinned owner or missing selected person
  /// rejects the edit without changing anything or choosing a new owner.
  AddRelativeSaveResult save({FamilyTree? latestTree}) {
    final FamilyTree current = latestTree ?? _tree;
    if (current.id != _treeId) {
      return AddRelativeRejected(const <AddRelativeProblem>[
        AddRelativeProblem(AddRelativeProblemCode.treeMismatch),
      ]);
    }
    final bool isFirstPerson = subjectId == null;
    final _AddRelativeEvaluation evaluation = const AddRelativePlanner()
        ._evaluate(
          tree: current,
          subjectId: subjectId,
          draft: _draft,
          lastSavedParentId: _lastSavedParentId,
          lastSavedParentRole: _lastSavedParentRole,
        );
    final FamilyTree? prepared = evaluation.preparedTree;
    if (!evaluation.plan.canSave || prepared == null) {
      final List<AddRelativeProblem> problems = evaluation.plan.problems.isEmpty
          ? const <AddRelativeProblem>[
              AddRelativeProblem(AddRelativeProblemCode.graphRejected),
            ]
          : evaluation.plan.problems;
      return AddRelativeRejected(problems);
    }
    final AddRelativeKind? savedRelation = evaluation.plan.relation;
    PersonId? createdPersonId;
    PersonId? linkedPersonId;
    if (isFirstPerson) {
      final Set<PersonId> before = <PersonId>{
        for (final Person person in current.people) person.id,
      };
      for (final Person person in prepared.people) {
        if (!before.contains(person.id)) {
          createdPersonId = person.id;
          linkedPersonId = person.id;
          break;
        }
      }
    } else {
      final Set<PersonId> before = <PersonId>{
        for (final Person person in current.people) person.id,
      };
      for (final Person person in prepared.people) {
        if (!before.contains(person.id)) {
          createdPersonId = person.id;
          break;
        }
      }
      linkedPersonId =
          evaluation.plan.targetMode == AddTargetMode.existingPerson
          ? evaluation.plan.existingTarget?.id
          : createdPersonId;
    }
    _tree = prepared;
    _lastSavedParentId = null;
    _lastSavedParentRole = null;
    if (!isFirstPerson &&
        savedRelation != null &&
        savedRelation.isParentOfSubject &&
        linkedPersonId != null) {
      _lastSavedParentId = linkedPersonId;
      _lastSavedParentRole = savedRelation.directParentRole;
    }
    _siblingConfirmedNotice = false;
    _draft = _draft.copyWith(
      newPersonName: '',
      targetMode: AddTargetMode.newPerson,
      existingTargetId: null,
      otherParentId: null,
      otherParentRole: null,
      subjectParentRole: null,
    );
    return AddRelativeSaved(
      tree: prepared,
      subjectId: subjectId,
      createdPersonId: createdPersonId,
      linkedPersonId: linkedPersonId,
      relation: savedRelation,
      firstPerson: isFirstPerson,
      siblingConfirmed: false,
    );
  }

  /// Confirms siblinghood between the newly added parent and a pending uncle
  /// or aunt claim of the pinned relation owner.
  AddRelativeSaveResult confirmSibling({
    required PersonId parentId,
    required PersonId relativeId,
    FamilyTree? latestTree,
  }) {
    final FamilyTree current = latestTree ?? _tree;
    if (current.id != _treeId) {
      return AddRelativeRejected(const <AddRelativeProblem>[
        AddRelativeProblem(AddRelativeProblemCode.treeMismatch),
      ]);
    }
    final PersonId? ownerId = subjectId;
    final PersonId? savedParentId = _lastSavedParentId;
    final ParentRole? parentRole = _lastSavedParentRole;
    if (ownerId == null || parentRole == null || savedParentId != parentId) {
      return AddRelativeRejected(<AddRelativeProblem>[
        AddRelativeProblem(
          savedParentId == parentId
              ? AddRelativeProblemCode.subjectMissing
              : AddRelativeProblemCode.staleSiblingSuggestion,
          personIds: <PersonId>[?ownerId],
        ),
      ]);
    }
    final _CandidateResult result = const AddRelativePlanner()._confirmSibling(
      tree: current,
      subjectId: ownerId,
      parentId: parentId,
      relativeId: relativeId,
      parentRole: parentRole,
    );
    if (result.tree == null) {
      return AddRelativeRejected(result.problems);
    }
    _tree = result.tree!;
    _lastSavedParentId = null;
    _lastSavedParentRole = null;
    _siblingConfirmedNotice = true;
    return AddRelativeSaved(
      tree: _tree,
      subjectId: ownerId,
      createdPersonId: null,
      linkedPersonId: relativeId,
      relation: null,
      firstPerson: false,
      siblingConfirmed: true,
    );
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
          _isSiblingClaim(existing.relation),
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

bool _hasClaimFact(FamilyTree tree, RelationClaim claim) {
  return tree.claims.any(
    (RelationClaim existing) =>
        existing.subjectId == claim.subjectId &&
        existing.relativeId == claim.relativeId &&
        existing.relation == claim.relation,
  );
}

ParentRole? _roleForSex(PersonSex? sex) {
  return switch (sex) {
    PersonSex.male => ParentRole.father,
    PersonSex.female => ParentRole.mother,
    null => null,
  };
}

PersonId _nextPersonId(FamilyTree tree) {
  int index = 1;
  while (tree.hasPerson(PersonId('p$index'))) {
    index++;
  }
  return PersonId('p$index');
}

ClaimId _nextClaimId(FamilyTree tree) {
  final Set<String> used = <String>{
    for (final RelationClaim claim in tree.claims) claim.id.value,
  };
  int index = 1;
  while (used.contains('claim-$index')) {
    index++;
  }
  return ClaimId('claim-$index');
}

UnionId _nextUnionId(FamilyTree tree) {
  final Set<String> used = <String>{
    for (final UnionPeriod union in tree.unions) union.id.value,
  };
  int index = 1;
  while (used.contains('u$index')) {
    index++;
  }
  return UnionId('u$index');
}
