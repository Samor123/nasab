import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_person.dart';
import '../../../application/family/people_directory.dart';
import '../../../domain/family/parent_link.dart';
import '../../../domain/family/person.dart';
import '../../../domain/family/union_period.dart';
import '../../../l10n/app_localizations.dart';

/// Parent-aware other-parent section shown for a child relation.
class OtherParentSection extends StatelessWidget {
  const OtherParentSection({
    super.key,
    required this.plan,
    required this.draft,
    required this.subjectName,
    required this.newNameController,
    required this.showNameError,
    required this.onSelectUnknown,
    required this.onSelectPartner,
    required this.onSelectCoParent,
    required this.onSelectNew,
    required this.onNewNameChanged,
    required this.onPickExisting,
    required this.onUseSimilar,
    required this.onToggleUnion,
  });

  final AddPersonPlan plan;
  final AddPersonDraft draft;
  final String subjectName;
  final TextEditingController newNameController;
  final bool showNameError;
  final VoidCallback onSelectUnknown;
  final ValueChanged<PersonId> onSelectPartner;
  final ValueChanged<PersonId> onSelectCoParent;
  final VoidCallback onSelectNew;
  final ValueChanged<String> onNewNameChanged;
  final VoidCallback onPickExisting;
  final ValueChanged<PersonId> onUseSimilar;
  final ValueChanged<bool> onToggleUnion;

  String _unionStateLabel(AppLocalizations l10n, UnionState state) {
    return switch (state) {
      UnionState.current => l10n.unionStateCurrent,
      UnionState.contracted => l10n.unionStateContracted,
      UnionState.revocablyDivorced => l10n.unionStateRevocablyDivorced,
      UnionState.irrevocablyDivorced => l10n.unionStateIrrevocablyDivorced,
      UnionState.waitingPeriod => l10n.unionStateWaitingPeriod,
      UnionState.widowed => l10n.unionStateWidowed,
      UnionState.unknown => l10n.unionStateUnknown,
    };
  }

  String _disabledReason(AppLocalizations l10n, AddPersonProblemCode? code) {
    if (code == AddPersonProblemCode.unknownParentSex) {
      return l10n.addOtherParentDisabledUnknownSex;
    }
    if (code == AddPersonProblemCode.parentRoleConflict ||
        code == AddPersonProblemCode.sexRoleConflict) {
      return l10n.addOtherParentDisabledSexUnsuitable;
    }
    return l10n.addOtherParentDisabledSexUnsuitable;
  }

  String _sexLabel(AppLocalizations l10n, PersonSex? sex) {
    return switch (sex) {
      PersonSex.male => l10n.addPersonSexMale,
      PersonSex.female => l10n.addPersonSexFemale,
      null => l10n.addPersonSexUnknown,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String title = switch (plan.otherParentRole) {
      ParentRole.mother => l10n.addRowKindMother,
      ParentRole.father => l10n.addRowKindFather,
      null => l10n.addOtherParentLabel,
    };
    final bool existingSelected =
        draft.otherParentChoice == AddPersonOtherParentChoice.existing;
    final bool newSelected =
        draft.otherParentChoice == AddPersonOtherParentChoice.newPerson;
    final bool unknownSelected =
        draft.otherParentChoice == AddPersonOtherParentChoice.unknown;
    final Person? selectedExisting = existingSelected ? plan.otherParent : null;
    final String otherName = switch (draft.otherParentChoice) {
      AddPersonOtherParentChoice.existing =>
        plan.otherParent?.displayName ?? '',
      AddPersonOtherParentChoice.newPerson => plan.trimmedOtherParentNewName,
      AddPersonOtherParentChoice.unknown => '',
    };
    final bool roleKnown = plan.otherParentRole != null;
    final Set<PersonId> listedPersonIds = <PersonId>{
      for (final AddOtherParentPartnerOption option in plan.otherParentPartners)
        option.personId,
      for (final AddOtherParentCoParentOption option
          in plan.otherParentCoParents)
        option.personId,
    };
    final bool showSelectedCard =
        existingSelected &&
        selectedExisting != null &&
        !listedPersonIds.contains(selectedExisting.id);
    final bool sexUnsuitableProblem = plan.problems.any(
      (AddPersonProblem problem) =>
          problem.field == AddPersonProblemField.otherParent &&
          (problem.code == AddPersonProblemCode.parentRoleConflict ||
              problem.code == AddPersonProblemCode.sexRoleConflict ||
              problem.code == AddPersonProblemCode.unknownParentSex),
    );

    return Card(
      key: const ValueKey<String>('add-other-parent-section'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              key: const ValueKey<String>('add-other-parent-title'),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  key: const ValueKey<String>('add-other-parent-unknown'),
                  label: Text(l10n.addOtherParentUnknown),
                  selected: unknownSelected,
                  onSelected: (_) => onSelectUnknown(),
                ),
                for (final AddOtherParentPartnerOption option
                    in plan.otherParentPartners)
                  _buildPartnerChip(context, l10n, option, existingSelected),
                for (final AddOtherParentCoParentOption option
                    in plan.otherParentCoParents)
                  _buildCoParentChip(context, l10n, option, existingSelected),
                Semantics(
                  button: true,
                  selected: newSelected,
                  enabled: roleKnown,
                  label: roleKnown
                      ? l10n.addOtherParentNewOption
                      : '${l10n.addOtherParentNewOption} — '
                            '${l10n.addOtherParentDisabledUnknownSex}',
                  excludeSemantics: true,
                  child: ChoiceChip(
                    key: const ValueKey<String>('add-other-parent-new'),
                    label: Text(l10n.addOtherParentNewOption),
                    selected: newSelected,
                    onSelected: roleKnown ? (_) => onSelectNew() : null,
                  ),
                ),
              ],
            ),
            if (!roleKnown) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                l10n.addOtherParentDisabledUnknownSex,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const ValueKey<String>('add-other-parent-existing'),
                onPressed: roleKnown ? onPickExisting : null,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.person_search_rounded),
                label: Text(l10n.addOtherParentExistingButton),
              ),
            ),
            if (showSelectedCard) ...<Widget>[
              const SizedBox(height: 8),
              Card(
                key: ValueKey<String>(
                  'add-other-parent-existing-${selectedExisting.id.value}',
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
                              selectedExisting.displayName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l10n.peopleIdLabel(
                                '\u2066${selectedExisting.id.value}\u2069',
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
                        key: const ValueKey<String>(
                          'add-other-parent-existing-change',
                        ),
                        onPressed: onPickExisting,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: Text(l10n.addRowChangePerson),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (newSelected) ...<Widget>[
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey<String>('add-other-parent-new-name'),
                controller: newNameController,
                onChanged: onNewNameChanged,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.addOtherParentNewNameLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.addOtherParentNewSexNote(
                  _sexLabel(l10n, plan.otherParentNewSex),
                ),
                key: const ValueKey<String>('add-other-parent-new-sex-note'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (showNameError && plan.trimmedOtherParentNewName.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.addErrorOtherParentNameRequired,
                    key: const ValueKey<String>(
                      'add-error-other-parent-name-required',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (plan.otherParentNewSimilarEntries.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Container(
                  key: const ValueKey<String>('add-other-parent-new-similar'),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.addOtherParentNewSimilar(
                          plan.otherParentNewSimilarEntries
                              .map(
                                (PeopleEntry entry) =>
                                    '${entry.person.displayName} '
                                    '(\u2066${entry.person.id.value}\u2069)',
                              )
                              .join(l10n.peopleListSeparator),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onErrorContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final PeopleEntry entry
                              in plan.otherParentNewSimilarEntries)
                            OutlinedButton(
                              key: ValueKey<String>(
                                'add-other-parent-new-use-'
                                '${entry.person.id.value}',
                              ),
                              onPressed: () => onUseSimilar(entry.person.id),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                              ),
                              child: Text(
                                l10n.addOtherParentNewUse(
                                  '\u2066${entry.person.id.value}\u2069',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
            if (sexUnsuitableProblem) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                l10n.addErrorOtherParentSexUnsuitable,
                key: const ValueKey<String>(
                  'add-error-other-parent-sex-unsuitable',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (plan.canLinkOtherParentsAsSpouse) ...<Widget>[
              const SizedBox(height: 8),
              if (plan.otherParentHasExistingCurrentUnion)
                Card(
                  margin: EdgeInsets.zero,
                  color: colors.surfaceContainerHighest,
                  child: CheckboxListTile(
                    key: const ValueKey<String>(
                      'add-other-parent-record-union',
                    ),
                    value: false,
                    onChanged: null,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      l10n.addOtherParentRecordUnion(subjectName, otherName),
                    ),
                    subtitle: Text(
                      l10n.addOtherParentExistingUnionNote(
                        l10n.unionStateCurrent,
                      ),
                    ),
                  ),
                )
              else
                Card(
                  margin: EdgeInsets.zero,
                  child: CheckboxListTile(
                    key: const ValueKey<String>(
                      'add-other-parent-record-union',
                    ),
                    value: draft.linkParentsAsCurrentSpouse,
                    onChanged: (bool? value) => onToggleUnion(value ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      l10n.addOtherParentRecordUnion(subjectName, otherName),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Text(
              l10n.addOtherParentHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartnerChip(
    BuildContext context,
    AppLocalizations l10n,
    AddOtherParentPartnerOption option,
    bool existingSelected,
  ) {
    final String state = _unionStateLabel(l10n, option.unionState);
    final String? disabledReason = option.enabled
        ? null
        : _disabledReason(l10n, option.disabledReason);
    final String label = l10n.addOtherParentPartnerOption(
      option.displayName,
      state,
    );
    final String fullLabel = disabledReason == null
        ? label
        : '$label — $disabledReason';
    final bool selected =
        existingSelected && draft.otherParentId == option.personId;
    return Semantics(
      button: true,
      selected: selected,
      enabled: option.enabled,
      label: fullLabel,
      excludeSemantics: true,
      child: ChoiceChip(
        key: ValueKey<String>(
          'add-other-parent-partner-${option.personId.value}',
        ),
        label: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label),
            if (disabledReason != null)
              Text(
                disabledReason,
                style: Theme.of(context).textTheme.labelSmall,
              ),
          ],
        ),
        selected: selected,
        onSelected: option.enabled
            ? (_) => onSelectPartner(option.personId)
            : null,
      ),
    );
  }

  Widget _buildCoParentChip(
    BuildContext context,
    AppLocalizations l10n,
    AddOtherParentCoParentOption option,
    bool existingSelected,
  ) {
    final String roleLabel = option.role == ParentRole.mother
        ? l10n.addOtherParentCoParentMother
        : l10n.addOtherParentCoParentFather;
    final String? disabledReason = option.enabled
        ? null
        : _disabledReason(l10n, option.disabledReason);
    final String label = '${option.displayName} — $roleLabel';
    final String fullLabel = disabledReason == null
        ? label
        : '$label — $disabledReason';
    final bool selected =
        existingSelected && draft.otherParentId == option.personId;
    return Semantics(
      button: true,
      selected: selected,
      enabled: option.enabled,
      label: fullLabel,
      excludeSemantics: true,
      child: ChoiceChip(
        key: ValueKey<String>(
          'add-other-parent-coparent-${option.personId.value}',
        ),
        label: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label),
            if (disabledReason != null)
              Text(
                disabledReason,
                style: Theme.of(context).textTheme.labelSmall,
              ),
          ],
        ),
        selected: selected,
        onSelected: option.enabled
            ? (_) => onSelectCoParent(option.personId)
            : null,
      ),
    );
  }
}
