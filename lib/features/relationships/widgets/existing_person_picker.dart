import 'package:material_ui/material_ui.dart';

import '../../../application/family/people_directory.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';

/// Opens the full-screen existing-person picker.
///
/// Selection returns the exact [PersonId] only; it never resolves a person by
/// display name. [excluded] people (such as the pinned owner) are hidden.
Future<PersonId?> showExistingPersonPicker(
  BuildContext context, {
  required FamilyTree tree,
  PersonId? anchorId,
  Set<PersonId> excluded = const <PersonId>{},
  PersonId? selectedId,
  String title = '',
  PersonSex? requiredSex,
}) {
  return Navigator.of(context).push<PersonId>(
    MaterialPageRoute<PersonId>(
      fullscreenDialog: true,
      builder: (BuildContext routeContext) => ExistingPersonPicker(
        tree: tree,
        anchorId: anchorId,
        excluded: excluded,
        selectedId: selectedId,
        title: title,
        requiredSex: requiredSex,
      ),
    ),
  );
}

/// Full-screen searchable picker that selects one existing person by id.
class ExistingPersonPicker extends StatefulWidget {
  const ExistingPersonPicker({
    super.key,
    required this.tree,
    this.anchorId,
    this.excluded = const <PersonId>{},
    this.selectedId,
    this.title = '',
    this.requiredSex,
  });

  final FamilyTree tree;
  final PersonId? anchorId;
  final Set<PersonId> excluded;
  final PersonId? selectedId;
  final String title;

  /// When set, only people with exactly this recorded sex are listed.
  final PersonSex? requiredSex;

  @override
  State<ExistingPersonPicker> createState() => _ExistingPersonPickerState();
}

class _ExistingPersonPickerState extends State<ExistingPersonPicker> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final Color muted = design.slate;
    final PeopleDirectory directory = PeopleDirectory.fromTree(
      widget.tree,
      anchorId: widget.anchorId,
    );
    final String normalizedQuery = normalizePersonSearchText(_query);
    final List<PeopleEntry> entries = directory.entries
        .where((PeopleEntry entry) {
          if (widget.excluded.contains(entry.person.id)) {
            return false;
          }
          if (widget.requiredSex != null &&
              entry.person.sex != widget.requiredSex) {
            return false;
          }
          if (normalizedQuery.isEmpty) {
            return true;
          }
          if (entry.matchesNormalizedQuery(normalizedQuery)) {
            return true;
          }
          return entry.person.id.value.toLowerCase().contains(
            normalizedQuery.toLowerCase(),
          );
        })
        .toList(growable: false);

    return AppPageShell(
      key: const ValueKey<String>('existing-person-picker'),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          widget.title.isEmpty
              ? l10n.addPersonExistingPickerTitle
              : widget.title,
          key: const ValueKey<String>('existing-person-picker-title'),
        ),
        leading: IconButton(
          key: const ValueKey<String>('existing-picker-close'),
          tooltip: l10n.addRelativeClose,
          onPressed: () => Navigator.of(context).maybePop(),
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const ValueKey<String>('existing-picker-search'),
                controller: _searchController,
                onChanged: (String value) => setState(() => _query = value),
                decoration: InputDecoration(
                  labelText: l10n.addPersonExistingPickerHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            if (widget.requiredSex != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.existingPickerRequiredSexHint(
                    widget.requiredSex == PersonSex.male
                        ? l10n.addPersonSexMale
                        : l10n.addPersonSexFemale,
                  ),
                  key: const ValueKey<String>(
                    'existing-picker-required-sex-hint',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
            Expanded(
              child: entries.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        l10n.addPersonExistingEmpty,
                        key: const ValueKey<String>('existing-picker-empty'),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: muted,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                      itemCount: entries.length,
                      itemBuilder: (BuildContext context, int index) {
                        final PeopleEntry entry = entries[index];
                        final bool selected =
                            entry.person.id == widget.selectedId;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            key: ValueKey<String>(
                              'existing-picker-option-${entry.person.id.value}',
                            ),
                            index: index,
                            personIdValue: entry.person.id.value,
                            radius: 20,
                            showDeco: false,
                            padding: EdgeInsets.zero,
                            side: selected
                                ? BorderSide(
                                    color: theme.colorScheme.primary,
                                    width: 2,
                                  )
                                : BorderSide(
                                    color: design.cardBorder,
                                    width: 2,
                                  ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () =>
                                  Navigator.of(context).pop(entry.person.id),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 56,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        entry.person.displayName,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: design.ink,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.peopleIdLabel(
                                          '\u2066${entry.person.id.value}\u2069',
                                        ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: muted),
                                      ),
                                      if (entry.fatherNames.isNotEmpty)
                                        Text(
                                          l10n.peopleFatherLabel(
                                            entry.fatherNames.join(
                                              l10n.peopleListSeparator,
                                            ),
                                          ),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(color: muted),
                                        ),
                                      if (entry.motherNames.isNotEmpty)
                                        Text(
                                          l10n.peopleMotherLabel(
                                            entry.motherNames.join(
                                              l10n.peopleListSeparator,
                                            ),
                                          ),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(color: muted),
                                        ),
                                      if (entry.hasSimilarName)
                                        Text(
                                          l10n.addSimilarTitle,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme.colorScheme.error,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
