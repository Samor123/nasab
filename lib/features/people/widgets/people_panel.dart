import 'package:material_ui/material_ui.dart';

import '../../../application/family/people_directory.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/localized_digits.dart';

/// Scrollable people section: search field, identity counts and person rows.
///
/// Rows are keyed by stable [PersonId] and never merge people with identical
/// or similar display names. Each row shows explicit disambiguation cues:
/// the stable identifier, confirmed parent names, relation to the current
/// center when available, and badges for separated people, people hidden in a
/// collapsed branch, similar names and recorded duplicate suspicions. Tapping
/// a row invokes [onOpenPerson] so the app can open that exact identity in the
/// tree without going through a display-name lookup.
class PeoplePanel extends StatelessWidget {
  const PeoplePanel({
    super.key,
    required this.entries,
    required this.totalCount,
    required this.separatedCount,
    required this.hasQuery,
    required this.isTreeEmpty,
    required this.searchController,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.relationLabels,
    required this.duplicateNames,
    required this.claimConflictNames,
    required this.hiddenPersonIds,
    required this.centerId,
    required this.onOpenPerson,
  });

  final List<PeopleEntry> entries;
  final int totalCount;
  final int separatedCount;
  final bool hasQuery;
  final bool isTreeEmpty;
  final TextEditingController searchController;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;

  /// Localized relation label from the current center per person when known.
  final Map<PersonId, String> relationLabels;

  /// Other person display names per suspected duplicate person.
  final Map<PersonId, List<String>> duplicateNames;

  /// Other person display names per person with a claim currently under review.
  final Map<PersonId, List<String>> claimConflictNames;

  /// People currently hidden inside a collapsed branch in the tree.
  final Set<PersonId> hiddenPersonIds;
  final PersonId? centerId;
  final ValueChanged<PersonId>? onOpenPerson;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppDesignColors design = AppDesignColors.of(context);
    final bool useArabicIndicDigits = localizations.localeName.startsWith('ar');
    String digits(int value) => formatLocalizedDigits(
      value,
      useArabicIndicDigits: useArabicIndicDigits,
    );

    final Widget header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            localizations.peopleShellTitle,
            key: const ValueKey<String>('page-title-people'),
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            localizations.peopleShellBody,
            style: theme.textTheme.bodyMedium?.copyWith(color: design.slate),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('people-search-field'),
            controller: searchController,
            onChanged: onQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: localizations.peopleSearchLabel,
              hintText: localizations.peopleSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: hasQuery
                  ? IconButton(
                      key: const ValueKey<String>('people-search-clear'),
                      tooltip: localizations.peopleSearchClear,
                      onPressed: onClearQuery,
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            key: const ValueKey<String>('people-summary'),
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                localizations.peopleTotalCount(digits(totalCount)),
                key: const ValueKey<String>('people-total-count'),
                style: theme.textTheme.labelLarge,
              ),
              if (separatedCount > 0)
                _PeopleBadge(
                  key: const ValueKey<String>('people-separated-count'),
                  label: localizations.peopleSeparatedCount(
                    digits(separatedCount),
                  ),
                  backgroundColor: colors.tertiaryContainer,
                  foregroundColor: colors.onTertiaryContainer,
                  textStyle: theme.textTheme.labelMedium,
                ),
              if (hasQuery)
                Text(
                  localizations.peopleResultCount(digits(entries.length)),
                  key: const ValueKey<String>('people-results-count'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    return CustomScrollView(
      key: const ValueKey<String>('page-people'),
      slivers: <Widget>[
        SliverToBoxAdapter(child: header),
        if (entries.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: Text(
                  isTreeEmpty
                      ? localizations.peopleEmpty
                      : localizations.peopleNoResults,
                  key: ValueKey<String>(
                    isTreeEmpty ? 'people-empty' : 'people-no-results',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((
                BuildContext context,
                int index,
              ) {
                final PeopleEntry entry = entries[index];
                return _PeopleRow(
                  entry: entry,
                  index: index,
                  relationLabel: relationLabels[entry.person.id],
                  duplicateNames:
                      duplicateNames[entry.person.id] ?? const <String>[],
                  claimConflictNames:
                      claimConflictNames[entry.person.id] ?? const <String>[],
                  isCenter: entry.person.id == centerId,
                  isHiddenByCollapsedBranch: hiddenPersonIds.contains(
                    entry.person.id,
                  ),
                  onOpen: onOpenPerson == null
                      ? null
                      : () => onOpenPerson!(entry.person.id),
                );
              }, childCount: entries.length),
            ),
          ),
      ],
    );
  }
}

class _PeopleRow extends StatelessWidget {
  const _PeopleRow({
    required this.entry,
    required this.index,
    required this.relationLabel,
    required this.duplicateNames,
    required this.claimConflictNames,
    required this.isCenter,
    required this.isHiddenByCollapsedBranch,
    required this.onOpen,
  });

  final PeopleEntry entry;
  final int index;
  final String? relationLabel;
  final List<String> duplicateNames;
  final List<String> claimConflictNames;
  final bool isCenter;
  final bool isHiddenByCollapsedBranch;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppDesignColors design = AppDesignColors.of(context);
    final Person person = entry.person;
    final String id = person.id.value;
    final String idLabel = localizations.peopleIdLabel(id);
    final String? fatherLabel = entry.fatherNames.isEmpty
        ? null
        : localizations.peopleFatherLabel(
            entry.fatherNames.join(localizations.peopleListSeparator),
          );
    final String? motherLabel = entry.motherNames.isEmpty
        ? null
        : localizations.peopleMotherLabel(
            entry.motherNames.join(localizations.peopleListSeparator),
          );
    final String? duplicateNote = duplicateNames.isEmpty
        ? null
        : localizations.peopleDuplicateSuspicionNote(
            duplicateNames.join(localizations.peopleListSeparator),
          );
    final String? claimConflictNote = claimConflictNames.isEmpty
        ? null
        : localizations.peopleClaimConflictNote(
            claimConflictNames.join(localizations.peopleListSeparator),
          );
    final String? kinshipLabel = !isCenter && relationLabel != null
        ? localizations.peopleKinshipLabel(relationLabel!)
        : null;

    final List<Widget> badges = <Widget>[];
    final List<String> semanticParts = <String>[person.displayName];
    if (isCenter) {
      badges.add(
        _PeopleBadge(
          key: ValueKey<String>('person-center-$id'),
          label: localizations.peopleCenterBadge,
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          textStyle: theme.textTheme.labelSmall,
        ),
      );
      semanticParts.add(localizations.peopleCenterBadge);
    }
    if (entry.isSeparated) {
      badges.add(
        _PeopleBadge(
          key: ValueKey<String>('person-separated-$id'),
          label: localizations.peopleSeparatedBadge,
          backgroundColor: colors.tertiaryContainer,
          foregroundColor: colors.onTertiaryContainer,
          textStyle: theme.textTheme.labelSmall,
        ),
      );
      semanticParts.add(localizations.peopleSeparatedBadge);
    }
    if (isHiddenByCollapsedBranch) {
      badges.add(
        _PeopleBadge(
          key: ValueKey<String>('person-collapsed-$id'),
          label: localizations.peopleCollapsedBadge,
          backgroundColor: colors.surfaceContainerHighest,
          foregroundColor: colors.onSurfaceVariant,
          textStyle: theme.textTheme.labelSmall,
        ),
      );
      semanticParts.add(localizations.peopleCollapsedBadge);
    }
    if (entry.hasSimilarName) {
      badges.add(
        _PeopleBadge(
          key: ValueKey<String>('person-similar-$id'),
          label: localizations.peopleSimilarNameBadge,
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          textStyle: theme.textTheme.labelSmall,
        ),
      );
      semanticParts.add(localizations.peopleSimilarNameBadge);
    }
    if (entry.hasSuspectedDuplicate) {
      badges.add(
        _PeopleBadge(
          key: ValueKey<String>('person-duplicate-$id'),
          label: localizations.peopleDuplicateSuspicionBadge,
          backgroundColor: colors.errorContainer,
          foregroundColor: colors.onErrorContainer,
          textStyle: theme.textTheme.labelSmall,
        ),
      );
      semanticParts.add(localizations.peopleDuplicateSuspicionBadge);
    }
    if (entry.hasClaimConflict) {
      badges.add(
        _PeopleBadge(
          key: ValueKey<String>('person-claim-conflict-$id'),
          label: localizations.peopleClaimConflictBadge,
          backgroundColor: colors.tertiaryContainer,
          foregroundColor: colors.onTertiaryContainer,
          textStyle: theme.textTheme.labelSmall,
        ),
      );
      semanticParts.add(localizations.peopleClaimConflictBadge);
    }
    if (kinshipLabel != null) {
      semanticParts.add(kinshipLabel);
    }
    semanticParts.add(idLabel);
    if (fatherLabel != null) {
      semanticParts.add(fatherLabel);
    }
    if (motherLabel != null) {
      semanticParts.add(motherLabel);
    }
    if (duplicateNote != null) {
      semanticParts.add(duplicateNote);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        key: ValueKey<String>('person-row-$id'),
        index: index,
        personIdValue: id,
        padding: EdgeInsets.zero,
        radius: 20,
        showDeco: false,
        side: BorderSide(
          color: isCenter ? colors.primary : design.cardBorder,
          width: 2,
        ),
        child: Semantics(
          button: true,
          enabled: onOpen != null,
          label: semanticParts.join(' — '),
          excludeSemantics: true,
          child: InkWell(
            key: ValueKey<String>('person-row-tap-$id'),
            onTap: onOpen,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: isCenter
                          ? colors.secondaryContainer
                          : colors.primaryContainer,
                      foregroundColor: isCenter
                          ? colors.onSecondaryContainer
                          : colors.onPrimaryContainer,
                      child: const Icon(Icons.person_outline_rounded, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            person.displayName,
                            key: ValueKey<String>('person-row-name-$id'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: design.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            idLabel,
                            key: ValueKey<String>('person-row-id-$id'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: design.slate,
                            ),
                          ),
                          if (kinshipLabel != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                kinshipLabel,
                                key: ValueKey<String>(
                                  'person-row-relation-$id',
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (fatherLabel != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                fatherLabel,
                                key: ValueKey<String>('person-row-father-$id'),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: design.slate,
                                ),
                              ),
                            ),
                          if (motherLabel != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                motherLabel,
                                key: ValueKey<String>('person-row-mother-$id'),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: design.slate,
                                ),
                              ),
                            ),
                          if (duplicateNote != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                duplicateNote,
                                key: ValueKey<String>(
                                  'person-row-duplicate-note-$id',
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.error,
                                ),
                              ),
                            ),
                          if (claimConflictNote != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                claimConflictNote,
                                key: ValueKey<String>(
                                  'person-row-claim-conflict-note-$id',
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.tertiary,
                                ),
                              ),
                            ),
                          if (badges.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                key: ValueKey<String>('person-row-badges-$id'),
                                spacing: 4,
                                runSpacing: 4,
                                children: badges,
                              ),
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
      ),
    );
  }
}

class _PeopleBadge extends StatelessWidget {
  const _PeopleBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.textStyle,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: (textStyle ?? Theme.of(context).textTheme.labelMedium)
              ?.copyWith(color: foregroundColor, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
