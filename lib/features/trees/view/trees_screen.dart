import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/localized_digits.dart';
import '../state/trees_controller.dart';
import '../widgets/new_tree_dialog.dart';

/// Management screen for the local family trees.
///
/// Lists every local tree by position and name, marks the active one, lets the
/// user create another tree from a name only and switches the active tree by
/// its identifier so two trees with identical names never mix.
class TreesScreen extends StatelessWidget {
  const TreesScreen({
    super.key,
    required this.controller,
    this.onOpenTree,
    this.paintBackground = true,
  });

  final LocalTreesController controller;

  /// Called after selecting a tree so the shell can open the tree section.
  final ValueChanged<FamilyTreeId>? onOpenTree;
  final bool paintBackground;

  Future<void> _openNewTreeDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) =>
          NewTreeDialog(controller: controller),
    );
  }

  void _selectTree(FamilyTreeId id) {
    controller.selectTree(id);
    onOpenTree?.call(id);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final bool useArabicIndicDigits = localizations.localeName.startsWith('ar');

    return AppPageShell(
      paintBackground: paintBackground,
      body: ListenableBuilder(
        listenable: controller,
        builder: (BuildContext context, Widget? child) {
          final List<FamilyTree> trees = controller.trees;
          final FamilyTreeId? activeId = controller.activeTreeId;
          return ListView(
            key: const ValueKey<String>('page-trees'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: <Widget>[
              Text(
                localizations.treesShellTitle,
                key: const ValueKey<String>('page-title-trees'),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                localizations.treesShellBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: design.slate,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  key: const ValueKey<String>('trees-create-new'),
                  onPressed: () => _openNewTreeDialog(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(localizations.treesCreateNew),
                ),
              ),
              const SizedBox(height: 12),
              if (trees.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    localizations.treesEmpty,
                    key: const ValueKey<String>('trees-empty'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: design.slate,
                    ),
                  ),
                ),
              for (int index = 0; index < trees.length; index++) ...<Widget>[
                _TreeTile(
                  tree: trees[index],
                  index: index,
                  positionLabel: formatLocalizedDigits(
                    index + 1,
                    useArabicIndicDigits: useArabicIndicDigits,
                  ),
                  peopleCountLabel: localizations.treesPeopleCount(
                    formatLocalizedDigits(
                      trees[index].people.length,
                      useArabicIndicDigits: useArabicIndicDigits,
                    ),
                  ),
                  isActive: trees[index].id == activeId,
                  activeLabel: localizations.treesActiveBadge,
                  onTap: () => _selectTree(trees[index].id),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TreeTile extends StatelessWidget {
  const _TreeTile({
    required this.tree,
    required this.index,
    required this.positionLabel,
    required this.peopleCountLabel,
    required this.isActive,
    required this.activeLabel,
    required this.onTap,
  });

  final FamilyTree tree;
  final int index;
  final String positionLabel;
  final String peopleCountLabel;
  final bool isActive;
  final String activeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String id = tree.id.value;

    return AppCard(
      key: ValueKey<String>('tree-item-$id'),
      index: index,
      tint: isActive ? design.selectedTint : null,
      side: isActive
          ? BorderSide(color: colors.primary, width: 2)
          : BorderSide(color: design.cardBorder, width: 2),
      radius: 20,
      padding: EdgeInsets.zero,
      showDeco: false,
      child: Semantics(
        button: true,
        selected: isActive,
        child: InkWell(
          key: ValueKey<String>('tree-item-tap-$id'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: isActive
                        ? colors.primary
                        : design.selectedTint,
                    foregroundColor: isActive
                        ? colors.onPrimary
                        : colors.onPrimaryContainer,
                    child: Text(
                      positionLabel,
                      key: ValueKey<String>('tree-item-ordinal-$id'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tree.name,
                          key: ValueKey<String>('tree-item-name-$id'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: design.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (isActive)
                              Container(
                                key: ValueKey<String>('tree-active-badge-$id'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.primaryContainer,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  activeLabel,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            Text(
                              peopleCountLabel,
                              key: ValueKey<String>('tree-item-people-$id'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: design.slate,
                              ),
                            ),
                          ],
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
    );
  }
}
