import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_person.dart';
import '../../../domain/family/parent_link.dart';
import '../../../l10n/app_localizations.dart';

/// Localized error label for shared-parent and F13 sibling claim problems.
String sharedParentProblemLabel(
  AppLocalizations l10n,
  AddPersonProblem problem,
) {
  return switch (problem.code) {
    AddPersonProblemCode.sharedParentRequired =>
      l10n.addSharedParentErrorRequired,
    AddPersonProblemCode.sharedParentNameRequired =>
      l10n.addSharedParentErrorName,
    AddPersonProblemCode.sharedParentIsCenter =>
      l10n.addSharedParentErrorSameAsCenter,
    AddPersonProblemCode.sharedParentIsTarget =>
      l10n.addSharedParentErrorSameAsTarget,
    AddPersonProblemCode.sharedParentDuplicate =>
      l10n.addSharedParentErrorDuplicate,
    AddPersonProblemCode.conflictingSiblingClaim =>
      l10n.addSharedParentErrorConflictingClaim,
    AddPersonProblemCode.targetMissing => l10n.addSharedParentErrorMissing,
    AddPersonProblemCode.unknownParentSex ||
    AddPersonProblemCode.sexRoleConflict => l10n.addSharedParentErrorSex,
    AddPersonProblemCode.conflictingBiologicalParent =>
      l10n.addSharedParentErrorParentConflict,
    AddPersonProblemCode.parentRoleConflict =>
      l10n.addSharedParentErrorRoleConflict,
    AddPersonProblemCode.rowPersonConflict =>
      l10n.addSharedParentRowParentNotAllowed,
    AddPersonProblemCode.ancestryCycle => l10n.addErrorCycle,
    AddPersonProblemCode.duplicateParentLink => l10n.addErrorDuplicateLink,
    _ => l10n.addErrorRejected,
  };
}

/// Explicit shared-parent section for a typed sibling add of the center.
class SharedParentSection extends StatelessWidget {
  const SharedParentSection({
    super.key,
    required this.plan,
    required this.draft,
    required this.subjectName,
    required this.newNameControllers,
    required this.existingFocusNodes,
    required this.changeFocusNodes,
    required this.nameFocusNodes,
    required this.roleFocusNodes,
    required this.roleAnchorKeys,
    required this.touchedRoles,
    required this.showAllErrors,
    required this.lastProblems,
    required this.onSelectExisting,
    required this.onChangeExisting,
    required this.onSelectNew,
    required this.onSelectUnknown,
    required this.onNewNameChanged,
  });

  final AddPersonPlan plan;
  final AddPersonDraft draft;
  final String subjectName;
  final Map<ParentRole, TextEditingController> newNameControllers;
  final Map<ParentRole, FocusNode> existingFocusNodes;
  final Map<ParentRole, FocusNode> changeFocusNodes;
  final Map<ParentRole, FocusNode> nameFocusNodes;
  final Map<ParentRole, FocusNode> roleFocusNodes;
  final Map<ParentRole, GlobalKey> roleAnchorKeys;
  final Set<ParentRole> touchedRoles;
  final bool showAllErrors;
  final List<AddPersonProblem> lastProblems;
  final ValueChanged<ParentRole> onSelectExisting;
  final ValueChanged<ParentRole> onChangeExisting;
  final ValueChanged<ParentRole> onSelectNew;
  final ValueChanged<ParentRole> onSelectUnknown;
  final void Function(ParentRole role, String value) onNewNameChanged;

  String _roleLabel(AppLocalizations l10n, ParentRole role) =>
      role == ParentRole.father
      ? l10n.addSharedParentRoleFather
      : l10n.addSharedParentRoleMother;

  List<AddPersonProblem> _roleProblems(ParentRole role) {
    final AddPersonProblemField field = role == ParentRole.father
        ? AddPersonProblemField.sharedFather
        : AddPersonProblemField.sharedMother;
    final AddPersonProblemField newField = role == ParentRole.father
        ? AddPersonProblemField.sharedFatherNewName
        : AddPersonProblemField.sharedMotherNewName;
    final Iterable<AddPersonProblem> source = lastProblems.isNotEmpty
        ? lastProblems
        : plan.problems;
    return source
        .where(
          (AddPersonProblem problem) =>
              problem.field == field || problem.field == newField,
        )
        .toList(growable: false);
  }

  String _roleErrorText(
    AppLocalizations l10n,
    ParentRole role,
    AddPersonProblem problem,
  ) {
    final AddPersonProblemField roleField = role == ParentRole.father
        ? AddPersonProblemField.sharedFather
        : AddPersonProblemField.sharedMother;
    if (problem.code == AddPersonProblemCode.sharedParentRequired &&
        problem.field == roleField) {
      return l10n.addSharedParentErrorRequired;
    }
    if (problem.code == AddPersonProblemCode.targetMissing) {
      return l10n.addSharedParentErrorMissing;
    }
    return sharedParentProblemLabel(l10n, problem);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Card(
      key: const ValueKey<String>('add-shared-parent-section'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.addSharedParentTitle,
              key: const ValueKey<String>('add-shared-parent-title'),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.addSharedParentHint,
              key: const ValueKey<String>('add-shared-parent-hint'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            for (final ParentRole role in plan.requiredSharedParentRoles)
              _buildRoleCard(context, l10n, role),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    BuildContext context,
    AppLocalizations l10n,
    ParentRole role,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String roleName = role.name;
    final String roleLabel = _roleLabel(l10n, role);
    final AddPersonSharedParentSlot? slot = plan.sharedParentSlotFor(role);
    if (slot == null) {
      return const SizedBox.shrink();
    }
    final List<AddPersonProblem> roleProblems = _roleProblems(role);
    final bool showError =
        roleProblems.isNotEmpty &&
        (showAllErrors ||
            touchedRoles.contains(role) ||
            roleProblems.any(
              (AddPersonProblem problem) =>
                  problem.code != AddPersonProblemCode.sharedParentRequired,
            ));
    final bool pinned = slot.pinned;
    final AddPersonSharedParentChoice roleChoice = role == ParentRole.father
        ? draft.sharedFatherChoice
        : draft.sharedMotherChoice;
    final bool existingSelected =
        !pinned && roleChoice == AddPersonSharedParentChoice.existing;
    final bool newSelected =
        !pinned && roleChoice == AddPersonSharedParentChoice.newPerson;
    final bool unknownSelected =
        !pinned && roleChoice == AddPersonSharedParentChoice.unknown;
    final String optionRole = roleLabel;
    final String pinnedName = slot.displayName ?? slot.personId?.value ?? '';
    final String pinnedSubject = '\u2066$subjectName\u2069';
    final String pinnedText = l10n.addSharedParentPinned(
      roleLabel,
      '\u2066$pinnedName\u2069',
      pinnedSubject,
    );
    final Color cardColor = colors.surfaceContainerLow;

    final Widget cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                roleLabel,
                key: ValueKey<String>('add-shared-parent-$roleName-title'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (pinned) ...<Widget>[
          Semantics(
            container: true,
            label: l10n.addSharedParentPinnedSemantics(roleLabel, pinnedName),
            child: ExcludeSemantics(
              child: Text(
                pinnedText,
                key: ValueKey<String>('add-shared-parent-$roleName-pinned'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ] else ...<Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              Semantics(
                button: true,
                selected: existingSelected,
                enabled: true,
                label: l10n.addSharedParentOptionLabel(
                  optionRole,
                  l10n.addSharedParentExisting,
                ),
                excludeSemantics: true,
                child: ChoiceChip(
                  key: ValueKey<String>('add-shared-parent-$roleName-existing'),
                  focusNode: existingFocusNodes[role],
                  label: Text(l10n.addSharedParentExisting),
                  selected: existingSelected,
                  onSelected: (_) => onSelectExisting(role),
                ),
              ),
              Semantics(
                button: true,
                selected: newSelected,
                enabled: true,
                label: l10n.addSharedParentOptionLabel(
                  optionRole,
                  l10n.addSharedParentNew,
                ),
                excludeSemantics: true,
                child: ChoiceChip(
                  key: ValueKey<String>('add-shared-parent-$roleName-new'),
                  label: Text(l10n.addSharedParentNew),
                  selected: newSelected,
                  onSelected: (_) => onSelectNew(role),
                ),
              ),
              Semantics(
                button: true,
                selected: unknownSelected,
                enabled: true,
                label: l10n.addSharedParentOptionLabel(
                  optionRole,
                  l10n.addSharedParentUnknown,
                ),
                excludeSemantics: true,
                child: ChoiceChip(
                  key: ValueKey<String>('add-shared-parent-$roleName-unknown'),
                  label: Text(l10n.addSharedParentUnknown),
                  selected: unknownSelected,
                  onSelected: (_) => onSelectUnknown(role),
                ),
              ),
            ],
          ),
          if (existingSelected && slot.personId != null) ...<Widget>[
            const SizedBox(height: 8),
            Card(
              key: ValueKey<String>(
                'add-shared-parent-$roleName-existing-${slot.personId!.value}',
              ),
              margin: EdgeInsets.zero,
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            slot.displayName ?? slot.personId!.value,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l10n.peopleIdLabel(
                              '\u2066${slot.personId!.value}\u2069',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      key: ValueKey<String>(
                        'add-shared-parent-$roleName-change',
                      ),
                      focusNode: changeFocusNodes[role],
                      onPressed: () => onChangeExisting(role),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: Text(l10n.addSharedParentChange),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (newSelected) ...<Widget>[
            const SizedBox(height: 8),
            TextField(
              key: ValueKey<String>('add-shared-parent-$roleName-new-name'),
              controller: newNameControllers[role],
              focusNode: nameFocusNodes[role],
              onChanged: (String value) => onNewNameChanged(role, value),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.addSharedParentNewNameLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              role == ParentRole.father
                  ? l10n.addSharedParentNewSexFather
                  : l10n.addSharedParentNewSexMother,
              key: ValueKey<String>('add-shared-parent-$roleName-new-sex'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (unknownSelected) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.addSharedParentUnknownGuidance(pinnedSubject),
              key: ValueKey<String>('add-shared-parent-$roleName-guidance'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (showError) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _roleErrorText(l10n, role, roleProblems.first),
              key: ValueKey<String>('add-shared-parent-$roleName-error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ],
    );

    final Widget card = Card(
      key: ValueKey<String>('add-shared-parent-$roleName-card'),
      margin: const EdgeInsets.only(bottom: 10),
      color: cardColor,
      child: Padding(padding: const EdgeInsets.all(10), child: cardContent),
    );

    return KeyedSubtree(
      key: roleAnchorKeys[role],
      child: Focus(
        focusNode: roleFocusNodes[role],
        canRequestFocus: true,
        child: Semantics(container: true, label: roleLabel, child: card),
      ),
    );
  }
}
