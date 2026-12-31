import 'package:material_ui/material_ui.dart';

import '../../../domain/family/breastfeeding_link.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/family/union_period.dart';
import '../../../domain/validation/graph_validator.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';

/// Minimal breastfeeding-mahram entry/removal section shown in the profile.
class PersonBreastfeedingSection extends StatefulWidget {
  const PersonBreastfeedingSection({
    super.key,
    required this.tree,
    required this.personId,
    required this.onTreeChanged,
  });

  final FamilyTree tree;
  final PersonId personId;
  final ValueChanged<FamilyTree> onTreeChanged;

  @override
  State<PersonBreastfeedingSection> createState() =>
      _PersonBreastfeedingSectionState();
}

class _PersonBreastfeedingSectionState
    extends State<PersonBreastfeedingSection> {
  String? _error;

  void _add() {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _BreastfeedingDialog(
          tree: widget.tree,
          initialChildId: widget.personId,
          onAdd: (BreastfeedingLink link) {
            final FamilyTreeChange change = widget.tree.tryAddBreastfeedingLink(
              link,
            );
            switch (change) {
              case FamilyTreeChanged(:final FamilyTree tree):
                setState(() {
                  _error = null;
                });
                widget.onTreeChanged(tree);
                return null;
              case FamilyTreeRejected(:final List<GraphIssue> issues):
                final AppLocalizations l10n = AppLocalizations.of(context);
                return _errorLabel(
                  l10n,
                  issues.isEmpty ? null : issues.first.code,
                );
            }
          },
        );
      },
    );
  }

  String _errorLabel(AppLocalizations l10n, GraphIssueCode? code) {
    return switch (code) {
      GraphIssueCode.selfBreastfeedingLink => l10n.addErrorBreastfeedingSelf,
      GraphIssueCode.breastfeedingWetNurseSexMismatch ||
      GraphIssueCode.breastfeedingFatherSexMismatch =>
        l10n.addErrorBreastfeedingSex,
      GraphIssueCode.duplicateBreastfeedingLink =>
        l10n.addErrorBreastfeedingDuplicate,
      GraphIssueCode.unknownBreastfeedingPerson =>
        l10n.addErrorBreastfeedingUnknown,
      _ => l10n.personUnionError,
    };
  }

  void _remove(BreastfeedingLink link) {
    final FamilyTreeChange change = widget.tree.tryRemoveBreastfeedingLink(
      link,
    );
    if (change is FamilyTreeChanged) {
      setState(() {
        _error = null;
      });
      widget.onTreeChanged(change.tree);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<BreastfeedingLink> links = widget.tree.breastfeedingLinksOf(
      widget.personId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            l10n.addBreastfeedingTitle,
            key: const ValueKey<String>('person-breastfeeding-section'),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        for (final BreastfeedingLink link in links)
          Row(
            key: ValueKey<String>(
              'person-breastfeeding-link-${link.childId.value}-${link.wetNurseId.value}',
            ),
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.addBreastfeedingStatement(
                    widget.tree.personById(link.wetNurseId)?.displayName ??
                        link.wetNurseId.value,
                    widget.tree.personById(link.childId)?.displayName ??
                        link.childId.value,
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              IconButton(
                key: ValueKey<String>(
                  'person-breastfeeding-remove-${link.childId.value}-${link.wetNurseId.value}',
                ),
                tooltip: l10n.addBreastfeedingRemove,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                onPressed: () => _remove(link),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey<String>('person-breastfeeding-add'),
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: _add,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addBreastfeedingAdd),
          ),
        ),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              key: const ValueKey<String>('person-breastfeeding-error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _BreastfeedingDialog extends StatefulWidget {
  const _BreastfeedingDialog({
    required this.tree,
    required this.initialChildId,
    required this.onAdd,
  });

  final FamilyTree tree;
  final PersonId initialChildId;
  final String? Function(BreastfeedingLink) onAdd;

  @override
  State<_BreastfeedingDialog> createState() => _BreastfeedingDialogState();
}

class _BreastfeedingDialogState extends State<_BreastfeedingDialog> {
  late PersonId? _childId = widget.initialChildId;
  PersonId? _nurseId;
  PersonId? _husbandId;
  String? _error;

  List<Person> _femaleNurses() {
    final List<Person> list = widget.tree.people
        .where((Person p) => p.sex == PersonSex.female && p.id != _childId)
        .toList();
    list.sort((Person a, Person b) => a.id.value.compareTo(b.id.value));
    return list;
  }

  List<Person> _husbandsOf(PersonId? nurseId) {
    if (nurseId == null) {
      return const <Person>[];
    }
    final Set<PersonId> seen = <PersonId>{};
    final List<Person> result = <Person>[];
    for (final UnionPeriod union in widget.tree.unionsOf(nurseId)) {
      final PersonId? partner = union.partnerOf(nurseId);
      if (partner == null || partner == _childId || !seen.add(partner)) {
        continue;
      }
      final Person? person = widget.tree.personById(partner);
      if (person != null && person.sex == PersonSex.male) {
        result.add(person);
      }
    }
    result.sort((Person a, Person b) => a.id.value.compareTo(b.id.value));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<Person> people = <Person>[...widget.tree.people]
      ..sort((Person a, Person b) => a.id.value.compareTo(b.id.value));
    final List<Person> nurses = _femaleNurses();
    final List<Person> husbands = _husbandsOf(_nurseId);
    return AppDialogShell(
      key: const ValueKey<String>('person-breastfeeding-dialog'),
      title: l10n.addBreastfeedingTitle,
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.personBreastfeedingChild,
            style: theme.textTheme.titleSmall,
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final Person p in people)
                ChoiceChip(
                  key: ValueKey<String>(
                    'person-breastfeeding-child-${p.id.value}',
                  ),
                  label: Text(p.displayName),
                  selected: _childId == p.id,
                  onSelected: (_) => setState(() {
                    _childId = p.id;
                    if (_nurseId == _childId) {
                      _nurseId = null;
                    }
                    if (_husbandId == _childId) {
                      _husbandId = null;
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.personBreastfeedingNurse,
            style: theme.textTheme.titleSmall,
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final Person p in nurses)
                ChoiceChip(
                  key: ValueKey<String>(
                    'person-breastfeeding-nurse-${p.id.value}',
                  ),
                  label: Text(p.displayName),
                  selected: _nurseId == p.id,
                  onSelected: (_) => setState(() {
                    _nurseId = p.id;
                    _husbandId = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.personBreastfeedingHusband,
            style: theme.textTheme.titleSmall,
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              ChoiceChip(
                key: const ValueKey<String>(
                  'person-breastfeeding-husband-none',
                ),
                label: Text(l10n.personBreastfeedingHusbandNone),
                selected: _husbandId == null,
                onSelected: (_) => setState(() {
                  _husbandId = null;
                }),
              ),
              for (final Person p in husbands)
                ChoiceChip(
                  key: ValueKey<String>(
                    'person-breastfeeding-husband-${p.id.value}',
                  ),
                  label: Text(p.displayName),
                  selected: _husbandId == p.id,
                  onSelected: (_) => setState(() {
                    _husbandId = p.id;
                  }),
                ),
            ],
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                key: const ValueKey<String>('person-breastfeeding-error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('person-breastfeeding-cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.personBreastfeedingCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('person-breastfeeding-confirm'),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _childId == null || _nurseId == null
              ? null
              : () {
                  final BreastfeedingLink link = BreastfeedingLink(
                    childId: _childId!,
                    wetNurseId: _nurseId!,
                    wetNurseHusbandId: _husbandId,
                  );
                  final String? error = widget.onAdd(link);
                  if (error == null) {
                    Navigator.of(context).pop();
                  } else {
                    setState(() {
                      _error = error;
                    });
                  }
                },
          child: Text(l10n.personBreastfeedingConfirm),
        ),
      ],
    );
  }
}
