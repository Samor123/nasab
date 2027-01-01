import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';

/// Locale-independent normalization used by tree name search (0042/0043).
///
/// Trims, lowercases, removes ZWNJ/ZWJ, bidi controls, tatweel and diacritics,
/// unifies alef/yeh/kaf variants (including Persian `ی`/`ک`) and ta marbuta,
/// and collapses whitespace.
String normalizeTreeSearchText(String input) {
  String value = input.trim().toLowerCase();
  value = value.replaceAll(
    RegExp(
      r'[\u200B-\u200F\u202A-\u202E\u2060\u0640\u064B-\u065F\u0670\u06D6-\u06ED]',
    ),
    '',
  );
  value = value.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
  value = value.replaceAll('ى', 'ي');
  value = value.replaceAll('ی', 'ي');
  value = value.replaceAll('ئ', 'ي');
  value = value.replaceAll('ؤ', 'و');
  value = value.replaceAll('ة', 'ه');
  value = value.replaceAll('ک', 'ك');
  value = value.replaceAll(RegExp(r'\s+'), ' ');
  return value.trim();
}

/// Opens the name search sheet and returns the selected person id, if any.
Future<PersonId?> showTreeSearchSheet(
  BuildContext context, {
  required FamilyTree tree,
  required String? Function(PersonId personId) relationLabelOf,
  Listenable? revision,
}) {
  return showModalBottomSheet<PersonId>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (BuildContext sheetContext) {
      final MediaQueryData media = MediaQuery.of(sheetContext);
      final double bottomInset = media.viewInsets.bottom;
      final double availableHeight = math.max(
        0.0,
        media.size.height - bottomInset,
      );
      final double desiredHeight = (availableHeight * 0.65).clamp(160.0, 640.0);
      final double height = math.min(availableHeight, desiredHeight);
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: AppSheetSurface(
          child: SizedBox(
            height: height,
            child: TreeSearchSheet(
              tree: tree,
              relationLabelOf: relationLabelOf,
              revision: revision,
            ),
          ),
        ),
      );
    },
  );
}

class _TreeSearchEntry {
  _TreeSearchEntry(this.person, this.normalizedName);

  final Person person;
  final String normalizedName;
}

/// Search field and result list for one family tree.
class TreeSearchSheet extends StatefulWidget {
  const TreeSearchSheet({
    super.key,
    required this.tree,
    required this.relationLabelOf,
    this.revision,
  });

  final FamilyTree tree;
  final String? Function(PersonId personId) relationLabelOf;

  /// Optional controller/listenable whose snapshot updates relation labels
  /// while the sheet is open.
  final Listenable? revision;

  @override
  State<TreeSearchSheet> createState() => _TreeSearchSheetState();
}

class _TreeSearchSheetState extends State<TreeSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  late List<_TreeSearchEntry> _entries;
  String _normalizedQuery = '';

  @override
  void initState() {
    super.initState();
    _rebuildIndex();
    widget.revision?.addListener(_handleRevision);
  }

  @override
  void didUpdateWidget(covariant TreeSearchSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.tree, widget.tree)) {
      _rebuildIndex();
    }
    if (!identical(oldWidget.revision, widget.revision)) {
      oldWidget.revision?.removeListener(_handleRevision);
      widget.revision?.addListener(_handleRevision);
    }
  }

  @override
  void dispose() {
    widget.revision?.removeListener(_handleRevision);
    _controller.dispose();
    super.dispose();
  }

  void _handleRevision() {
    if (mounted) {
      setState(() {});
    }
  }

  void _rebuildIndex() {
    final List<_TreeSearchEntry> entries = <_TreeSearchEntry>[
      for (final Person person in widget.tree.people)
        _TreeSearchEntry(person, normalizeTreeSearchText(person.displayName)),
    ];
    entries.sort((_TreeSearchEntry first, _TreeSearchEntry second) {
      final int byName = first.normalizedName.compareTo(second.normalizedName);
      if (byName != 0) {
        return byName;
      }
      return first.person.id.value.compareTo(second.person.id.value);
    });
    _entries = entries;
  }

  List<Person> _matches() {
    if (_normalizedQuery.isEmpty) {
      return const <Person>[];
    }
    return <Person>[
      for (final _TreeSearchEntry entry in _entries)
        if (entry.normalizedName.contains(_normalizedQuery)) entry.person,
    ];
  }

  void _onQueryChanged(String value) {
    final String normalized = normalizeTreeSearchText(value);
    if (normalized == _normalizedQuery) {
      if (_controller.text != value) {
        setState(() {});
      }
      return;
    }
    setState(() => _normalizedQuery = normalized);
  }

  void _clearQuery() {
    _controller.clear();
    setState(() => _normalizedQuery = '');
  }

  void _select(PersonId personId) {
    Navigator.of(context).pop(personId);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final List<Person> matches = _matches();
    final Widget content = Container(
      key: const ValueKey<String>('tree-search-sheet'),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('tree-search-field'),
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: (_) {
                    if (_normalizedQuery.isNotEmpty && matches.isNotEmpty) {
                      _select(matches.first.id);
                    }
                  },
                  decoration: InputDecoration(
                    hintText: localizations.treeSearchHint,
                    labelText: localizations.treeSearchOpen,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Semantics(
                button: true,
                label: localizations.treeSearchClear,
                child: IconButton(
                  key: const ValueKey<String>('tree-search-clear'),
                  tooltip: localizations.treeSearchClear,
                  onPressed: _clearQuery,
                  icon: const Icon(Icons.clear_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: matches.isEmpty
                ? Center(
                    child: Text(
                      localizations.treeSearchEmpty,
                      key: const ValueKey<String>('tree-search-empty'),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: design.slate),
                    ),
                  )
                : ListView.builder(
                    key: const ValueKey<String>('tree-search-results'),
                    itemCount: matches.length,
                    itemBuilder: (BuildContext context, int index) {
                      final Person person = matches[index];
                      final String? relation = widget.relationLabelOf(
                        person.id,
                      );
                      final String label = relation == null
                          ? person.displayName
                          : '${person.displayName} — $relation';
                      return ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Semantics(
                          button: true,
                          label: label,
                          onTap: () => _select(person.id),
                          excludeSemantics: true,
                          child: InkWell(
                            key: ValueKey<String>(
                              'tree-search-result-${person.id.value}',
                            ),
                            onTap: () => _select(person.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Text(
                                    person.displayName,
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: design.ink,
                                        ),
                                  ),
                                  if (relation != null)
                                    Text(
                                      relation,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: design.slate),
                                    ),
                                ],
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
    );
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).maybePop();
        },
      },
      child: Focus(autofocus: true, child: content),
    );
  }
}
