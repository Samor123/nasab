import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/merge_record.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';

/// Lists persisted merge records that belong to the person's kept identity and
/// lets the user split one back into two people without losing later edits.
class PersonMergeSection extends StatefulWidget {
  const PersonMergeSection({
    super.key,
    required this.tree,
    required this.personId,
    required this.onTreeChanged,
  });

  final FamilyTree tree;
  final PersonId personId;
  final ValueChanged<FamilyTree> onTreeChanged;

  @override
  State<PersonMergeSection> createState() => _PersonMergeSectionState();
}

class _PersonMergeSectionState extends State<PersonMergeSection> {
  String? _error;

  List<MergeRecord> get _records => widget.tree.mergeRecords
      .where((MergeRecord record) => record.keptPersonId == widget.personId)
      .toList(growable: false);

  Future<void> _confirmSplit(MergeRecord record) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          key: const ValueKey<String>('person-merge-dialog'),
          title: Text(l10n.personMergeConfirmTitle),
          content: Text(l10n.personMergeConfirmBody),
          actions: <Widget>[
            TextButton(
              key: const ValueKey<String>('person-merge-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.personMergeCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('person-merge-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.personMergeConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final FamilyTreeChange change = widget.tree.trySplitPerson(
      keepId: widget.personId,
      duplicateId: record.duplicatePersonId,
    );
    switch (change) {
      case FamilyTreeChanged(:final FamilyTree tree):
        setState(() {
          _error = null;
        });
        widget.onTreeChanged(tree);
      case FamilyTreeRejected():
        setState(() {
          _error = l10n.personMergeError;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<MergeRecord> records = _records;
    if (records.isEmpty) {
      return const SizedBox.shrink();
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Wrap entries = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final MergeRecord record in records)
          Wrap(
            key: ValueKey<String>(
              'person-merge-entry-${record.duplicatePersonId.value}',
            ),
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: <Widget>[
              Text(
                record.duplicatePerson.displayName,
                key: ValueKey<String>(
                  'person-merge-name-${record.duplicatePersonId.value}',
                ),
                style: theme.textTheme.bodyMedium,
              ),
              OutlinedButton.icon(
                key: ValueKey<String>(
                  'person-merge-split-${record.duplicatePersonId.value}',
                ),
                onPressed: () => _confirmSplit(record),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                icon: const Icon(Icons.call_split_rounded),
                label: Text(l10n.personMergeSplitButton),
              ),
            ],
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            l10n.personMergeSectionTitle,
            key: const ValueKey<String>('person-merge-section'),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        entries,
        if (_error != null) ...<Widget>[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              key: const ValueKey<String>('person-merge-error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
