import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_relative.dart';
import '../../../application/family/people_directory.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/parent_link.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';
import '../state/relationships_controller.dart';

/// Quick-add and link-existing sheet for one pinned relation owner.
///
/// The screen shows the pinned owner's name, stable identifier and
/// disambiguation cues before saving, supports creating a new person or
/// linking an existing one, lets the user choose or leave unknown the other
/// parent of a child, shows a save summary and records sibling confirmation
/// between a newly added mother/father and a pending uncle/aunt declaration.
/// It never resolves people by display name and never redirects an edit when
/// the pinned owner disappeared from the latest tree.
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
  final TextEditingController _existingSearchController =
      TextEditingController();
  String _existingQuery = '';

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
      _nameController.clear();
      _existingSearchController.clear();
      _existingQuery = '';
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _nameController.dispose();
    _existingSearchController.dispose();
    super.dispose();
  }

  void _close() {
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _save() {
    final AddRelativeSaveResult result = _controller.save(
      latestTree: widget.readLatestTree(),
    );
    if (result is! AddRelativeSaved) {
      return;
    }
    widget.onTreeChanged(result.tree);
    _nameController.clear();
    _existingSearchController.clear();
    _existingQuery = '';
    if (result.firstPerson) {
      _close();
    }
  }

  void _confirmSibling(AddRelativeSiblingSuggestion suggestion) {
    final AddRelativeSaveResult result = _controller.confirmSibling(
      suggestion: suggestion,
      latestTree: widget.readLatestTree(),
    );
    if (result is AddRelativeSaved) {
      widget.onTreeChanged(result.tree);
    }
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

  String _problemLabel(AppLocalizations l10n, AddRelativeProblem problem) {
    return switch (problem.code) {
      AddRelativeProblemCode.treeMismatch => l10n.addErrorTreeMismatch,
      AddRelativeProblemCode.subjectMissing => l10n.addErrorSubjectMissing,
      AddRelativeProblemCode.relationRequired => l10n.addRelativeSubtitle,
      AddRelativeProblemCode.blankName => l10n.addRelativeNameRequired,
      AddRelativeProblemCode.targetMissing => l10n.addErrorTargetMissing,
      AddRelativeProblemCode.targetIsSubject => l10n.addErrorTargetSame,
      AddRelativeProblemCode.targetSexConflict => l10n.addErrorTargetSex,
      AddRelativeProblemCode.subjectParentRoleRequired =>
        l10n.addErrorSubjectRole,
      AddRelativeProblemCode.otherParentMissing => l10n.addErrorTargetMissing,
      AddRelativeProblemCode.otherParentSameAsSubject ||
      AddRelativeProblemCode.otherParentIsTarget =>
        l10n.addErrorOtherParentSame,
      AddRelativeProblemCode.otherParentRoleRequired =>
        l10n.addErrorOtherParentRole,
      AddRelativeProblemCode.parentRoleConflict =>
        l10n.addErrorParentRoleConflict,
      AddRelativeProblemCode.duplicateCurrentUnion =>
        l10n.addErrorDuplicateUnion,
      AddRelativeProblemCode.conflictingBiologicalParent =>
        l10n.addErrorParentConflict,
      AddRelativeProblemCode.duplicateParentLink => l10n.addErrorDuplicateLink,
      AddRelativeProblemCode.ancestryCycle => l10n.addErrorCycle,
      AddRelativeProblemCode.duplicateClaim ||
      AddRelativeProblemCode.duplicateClaimId ||
      AddRelativeProblemCode.duplicateSiblingClaim =>
        l10n.addErrorDuplicateClaim,
      AddRelativeProblemCode.staleSiblingSuggestion =>
        l10n.addErrorSubjectMissing,
      AddRelativeProblemCode.duplicateUnionId ||
      AddRelativeProblemCode.graphRejected => l10n.addErrorRejected,
    };
  }

  List<String> _problemLines(AppLocalizations l10n, AddRelativePlan plan) {
    final bool hasExplicitRejection = _controller.lastProblems.isNotEmpty;
    final Iterable<AddRelativeProblem> source = hasExplicitRejection
        ? _controller.lastProblems
        : plan.problems.where(
            (AddRelativeProblem problem) =>
                problem.code != AddRelativeProblemCode.relationRequired &&
                !(problem.code == AddRelativeProblemCode.blankName &&
                    _controller.draft.newPersonName.trim().isEmpty),
          );
    final Set<String> lines = <String>{};
    for (final AddRelativeProblem problem in source) {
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

  String? _summaryText(AppLocalizations l10n, AddRelativePlan plan) {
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
        existing.id.value,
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
    final AddRelativePlan plan = _controller.plan;
    final PeopleEntry? subjectEntry = plan.subjectEntry;
    final List<String> problemLines = _problemLines(l10n, plan);
    final AddRelativeSaved? lastSaved = _controller.lastSaved;
    final bool isFirstPerson = plan.isFirstPerson;
    final AddRelativeKind? relation = plan.relation;

    final Widget subjectCard = subjectEntry == null
        ? const SizedBox.shrink()
        : Card(
            key: const ValueKey<String>('add-relative-subject'),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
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
                    ),
                  ),
                  Text(
                    l10n.peopleIdLabel(subjectEntry.person.id.value),
                    key: const ValueKey<String>('add-relative-subject-id'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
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
            ),
          );

    final Widget relationField = isFirstPerson
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.addRelativeKindLabel,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final AddRelativeKind kind in AddRelativeKind.values)
                      ChoiceChip(
                        key: ValueKey<String>('add-relative-kind-${kind.name}'),
                        label: Text(_kindLabel(l10n, kind)),
                        selected: relation == kind,
                        onSelected: (_) => _controller.setRelation(kind),
                      ),
                  ],
                ),
              ],
            ),
          );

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
                  onSelected: (_) =>
                      _controller.setTargetMode(AddTargetMode.newPerson),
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

    final Widget newTargetField =
        isFirstPerson || plan.targetMode == AddTargetMode.newPerson
        ? Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              key: const ValueKey<String>('add-relative-name-field'),
              controller: _nameController,
              onChanged: _controller.setNewPersonName,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.addRelativeNameLabel,
                hintText: l10n.addRelativeNameHint,
                prefixIcon: const Icon(Icons.person_add_alt_1_rounded),
                border: const OutlineInputBorder(),
              ),
            ),
          )
        : const SizedBox.shrink();

    final List<PeopleEntry> existingEntries = isFirstPerson
        ? const <PeopleEntry>[]
        : PeopleDirectory.fromTree(_controller.tree, anchorId: plan.subjectId)
              .search(_existingQuery)
              .where((PeopleEntry entry) => entry.person.id != plan.subjectId)
              .toList(growable: false);

    final Widget existingTargetSection =
        !isFirstPerson && plan.targetMode == AddTargetMode.existingPerson
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                key: const ValueKey<String>(
                  'add-relative-existing-search-field',
                ),
                controller: _existingSearchController,
                onChanged: (String value) {
                  setState(() {
                    _existingQuery = value;
                  });
                },
                decoration: InputDecoration(
                  labelText: l10n.addExistingSearchLabel,
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              if (existingEntries.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    l10n.addExistingEmpty,
                    key: const ValueKey<String>('add-existing-empty'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (final PeopleEntry entry in existingEntries)
                  Card(
                    key: ValueKey<String>(
                      'add-existing-option-${entry.person.id.value}',
                    ),
                    margin: const EdgeInsets.only(bottom: 6),
                    color: plan.existingTargetId == entry.person.id
                        ? colors.primaryContainer
                        : null,
                    child: InkWell(
                      key: ValueKey<String>(
                        'add-existing-option-tap-${entry.person.id.value}',
                      ),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () =>
                          _controller.setExistingTarget(entry.person.id),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                plan.existingTargetId == entry.person.id
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      entry.person.displayName,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      l10n.peopleIdLabel(entry.person.id.value),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                    _personCues(context, l10n, entry),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 6),
            ],
          )
        : const SizedBox.shrink();

    final Widget similarNewSection =
        plan.hasSimilarNewName && plan.targetMode == AddTargetMode.newPerson
        ? Card(
            key: const ValueKey<String>('add-similar-names'),
            margin: const EdgeInsets.only(bottom: 12),
            color: colors.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.addSimilarTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onErrorContainer,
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
                              color: colors.onErrorContainer,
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
            ),
          )
        : const SizedBox.shrink();

    final List<Person> otherParentCandidates = isFirstPerson
        ? const <Person>[]
        : _controller.tree.people
              .where(
                (Person person) =>
                    person.id != plan.subjectId &&
                    person.id != plan.existingTargetId,
              )
              .toList(growable: false);

    final Widget childSection =
        !isFirstPerson && relation != null && relation.isChildOfSubject
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (plan.needsSubjectParentRole) ...<Widget>[
                Text(
                  l10n.addSubjectRoleLabel,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    ChoiceChip(
                      key: const ValueKey<String>('add-subject-role-father'),
                      label: Text(l10n.addRoleFather),
                      selected:
                          _controller.draft.subjectParentRole ==
                          ParentRole.father,
                      onSelected: (_) =>
                          _controller.setSubjectParentRole(ParentRole.father),
                    ),
                    ChoiceChip(
                      key: const ValueKey<String>('add-subject-role-mother'),
                      label: Text(l10n.addRoleMother),
                      selected:
                          _controller.draft.subjectParentRole ==
                          ParentRole.mother,
                      onSelected: (_) =>
                          _controller.setSubjectParentRole(ParentRole.mother),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Text(l10n.addOtherParentLabel, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    key: const ValueKey<String>('add-other-parent-unknown'),
                    label: Text(l10n.addOtherParentUnknown),
                    selected: _controller.draft.otherParentId == null,
                    onSelected: (_) => _controller.setOtherParent(null),
                  ),
                  for (final Person person in otherParentCandidates)
                    ChoiceChip(
                      key: ValueKey<String>(
                        'add-other-parent-${person.id.value}',
                      ),
                      label: Text('${person.displayName} (${person.id.value})'),
                      selected: _controller.draft.otherParentId == person.id,
                      onSelected: (_) => _controller.setOtherParent(person.id),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.addOtherParentHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (plan.needsOtherParentRole) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  l10n.addOtherParentRoleLabel,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    ChoiceChip(
                      key: const ValueKey<String>(
                        'add-other-parent-role-father',
                      ),
                      label: Text(l10n.addRoleFather),
                      selected:
                          _controller.draft.otherParentRole ==
                          ParentRole.father,
                      onSelected: (_) =>
                          _controller.setOtherParentRole(ParentRole.father),
                    ),
                    ChoiceChip(
                      key: const ValueKey<String>(
                        'add-other-parent-role-mother',
                      ),
                      label: Text(l10n.addRoleMother),
                      selected:
                          _controller.draft.otherParentRole ==
                          ParentRole.mother,
                      onSelected: (_) =>
                          _controller.setOtherParentRole(ParentRole.mother),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
            ],
          )
        : const SizedBox.shrink();

    final String? summaryText = _summaryText(l10n, plan);
    final Widget summaryCard = Card(
      key: const ValueKey<String>('add-relative-summary'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.addSummaryLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              summaryText ?? l10n.addRelativeSubtitle,
              key: const ValueKey<String>('add-relative-summary-text'),
              style: theme.textTheme.bodyMedium,
            ),
            if (!isFirstPerson &&
                relation != null &&
                relation.isChildOfSubject) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                plan.otherParent == null
                    ? l10n.addSummaryChildOtherUnknown
                    : l10n.addSummaryChildOtherParent(
                        plan.otherParent!.displayName,
                      ),
                key: const ValueKey<String>(
                  'add-relative-summary-other-parent',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final Widget problemsCard = problemLines.isEmpty
        ? const SizedBox.shrink()
        : Card(
            key: const ValueKey<String>('add-relative-problems'),
            margin: const EdgeInsets.only(bottom: 12),
            color: colors.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.addProblemsTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final String line in problemLines)
                    Text(
                      line,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                ],
              ),
            ),
          );

    final Widget savedBanner = lastSaved == null
        ? const SizedBox.shrink()
        : Card(
            key: const ValueKey<String>('add-relative-saved'),
            margin: const EdgeInsets.only(bottom: 12),
            color: colors.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                lastSaved.siblingConfirmed
                    ? l10n.addSiblingConfirmed
                    : l10n.addSavedBanner,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );

    final Widget siblingSuggestions = plan.siblingSuggestions.isEmpty
        ? const SizedBox.shrink()
        : Column(
            children: <Widget>[
              for (final AddRelativeSiblingSuggestion suggestion
                  in plan.siblingSuggestions)
                Card(
                  key: ValueKey<String>(
                    'add-sibling-suggestion-${suggestion.relativeId.value}',
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  color: colors.secondaryContainer,
                  child: Padding(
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
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.addSiblingSuggestionBody,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSecondaryContainer,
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
                ),
            ],
          );

    final String title = subjectEntry == null
        ? l10n.addRelativeFirstTitle
        : l10n.addRelativeTitle(subjectEntry.person.displayName);

    return Material(
      key: const ValueKey<String>('add-relative-sheet'),
      color: colors.surface,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        key: const ValueKey<String>('add-relative-title'),
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('add-relative-close'),
                      tooltip: l10n.addRelativeClose,
                      onPressed: _close,
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.addRelativeSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                subjectCard,
                relationField,
                targetModeSelector,
                newTargetField,
                existingTargetSection,
                similarNewSection,
                childSection,
                summaryCard,
                problemsCard,
                savedBanner,
                siblingSuggestions,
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
        ),
      ),
    );
  }
}
