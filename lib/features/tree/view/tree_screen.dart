import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/layout/tree_layout.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/tree_panel.dart';

/// Tree section showing one static vertical layout with synthetic demo data.
///
/// The static view covers N15 only: cards, repeated-position markers and edge
/// routes. Tap-to-center, labels, history and navigation are delivered in later
/// items without changing the layout contract.
class TreeScreen extends StatefulWidget {
  const TreeScreen({
    super.key,
    required this.tree,
    this.metrics = const TreeLayoutMetrics(),
  });

  final FamilyTree tree;
  final TreeLayoutMetrics metrics;

  @override
  State<TreeScreen> createState() => _TreeScreenState();
}

class _TreeScreenState extends State<TreeScreen> {
  late TreeLayout _layout;

  @override
  void initState() {
    super.initState();
    _layout = TreeLayout.compute(widget.tree, metrics: widget.metrics);
  }

  @override
  void didUpdateWidget(covariant TreeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.tree, widget.tree) ||
        oldWidget.metrics != widget.metrics) {
      _layout = TreeLayout.compute(widget.tree, metrics: widget.metrics);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Column(
      key: const ValueKey<String>('page-tree'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                localizations.treeShellTitle,
                key: const ValueKey<String>('page-title-tree'),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                localizations.treeDemoNotice,
                key: const ValueKey<String>('tree-demo-notice'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey<String>('tree-horizontal-scroll'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            child: SingleChildScrollView(
              key: const ValueKey<String>('tree-vertical-scroll'),
              child: TreePanel(
                key: const ValueKey<String>('tree-panel'),
                tree: widget.tree,
                layout: _layout,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
