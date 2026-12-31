import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';

/// Locale-independent normalization used by tree name search (0042).
String normalizeTreeSearchText(String input) {
  String value = input.trim().toLowerCase();
  value = value.replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670]'), '');
  value = value.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
  value = value.replaceAll('ى', 'ي');
  value = value.replaceAll('ئ', 'ي');
  value = value.replaceAll('ؤ', 'و');
  value = value.replaceAll('ة', 'ه');
  value = value.replaceAll(RegExp(r'\s+'), ' ');
  return value;
}

/// Opens the name search sheet and returns the selected person id, if any.
Future<PersonId?> showTreeSearchSheet(
  BuildContext context, {
  required FamilyTree tree,
  required String? Function(PersonId personId) relationLabelOf,
}) {
  return showModalBottomSheet<PersonId>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (BuildContext sheetContext) {
      final double height = MediaQuery.sizeOf(sheetContext).height * 0.65;
      return AppSheetSurface(
        child: SizedBox(
          height: height.clamp(240.0, 640.0),
          child: TreeSearchSheet(tree: tree, relationLabelOf: relationLabelOf),
        ),
      );
    },
  );
}

/// Search field and result list for one family tree.
class TreeSearchSheet extends StatefulWidget {
  const TreeSearchSheet({
    super.key,
    required this.tree,
    required this.relationLabelOf,
  });

  final FamilyTree tree;
  final String? Function(PersonId personId) relationLabelOf;

  @override
  State<TreeSearchSheet> createState() => _TreeSearchSheetState();
}

class _TreeSearchSheetState extends State<TreeSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Person> _matches() {
    final String normalizedQuery = normalizeTreeSearchText(_query);
    final List<Person> people = widget.tree.people
        .where(
          (Person person) =>
              normalizedQuery.isEmpty ||
              normalizeTreeSearchText(person.displayName)
                  .contains(normalizedQuery),
        )
        .toList();
    people.sort((Person a, Person b) {
      final int nameComparison = normalizeTreeSearchText(a.displayName)
          .compareTo(normalizeTreeSearchText(b.displayName));
      if (nameComparison != 0) {
        return nameComparison;
      }
      return a.id.value.compareTo(b.id.value);
    });
    return people;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final List<Person> matches = _matches();
    return Container(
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
                  onChanged: (String value) => setState(() => _query = value),
                  onSubmitted: (_) {
                    if (matches.isNotEmpty) {
                      Navigator.of(context).pop(matches.first.id);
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
                  onPressed: () {
                    _controller.clear();
                    setState(() => _query = '');
                  },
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
                      return ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Semantics(
                          button: true,
                          label: relation == null
                              ? person.displayName
                              : '${person.displayName} — $relation',
                          excludeSemantics: true,
                          child: InkWell(
                            key: ValueKey<String>(
                              'tree-search-result-${person.id.value}',
                            ),
                            onTap: () => Navigator.of(context).pop(person.id),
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
  }
}
