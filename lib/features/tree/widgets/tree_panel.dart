import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';
import '../../../l10n/app_localizations.dart';
import '../rendering/edge_painter.dart';

/// Paints one vertical tree layout with edge routes and positioned cards.
///
/// Every drawn card is a separate occurrence keyed by its occurrence id, while
/// repeated occurrences of one person share the identity shown from
/// [TreeLayout.registry] and carry the localized "same person" marker.
class TreePanel extends StatelessWidget {
  const TreePanel({super.key, required this.tree, required this.layout});

  final FamilyTree tree;
  final TreeLayout layout;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String samePersonLabel = AppLocalizations.of(context)
        .treeSamePersonBadge;

    return SizedBox(
      width: layout.canvasWidth,
      height: layout.canvasHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              key: const ValueKey<String>('tree-edges'),
              painter: TreeEdgePainter(
                edges: layout.edges,
                parentColor: colors.primary,
                unionColor: colors.secondary,
                nonLineageColor: colors.outline,
              ),
            ),
          ),
          for (final NodePosition node in layout.nodes)
            Positioned(
              left: node.bounds.left,
              top: node.bounds.top,
              width: node.bounds.width,
              height: node.bounds.height,
              child: TreePersonCard(
                key: ValueKey<String>('tree-card-${node.occurrenceId.value}'),
                person: tree.personById(node.personId)!,
                node: node,
                isRepeatedPerson: layout.isRepeated(node.personId),
                samePersonLabel: samePersonLabel,
              ),
            ),
        ],
      ),
    );
  }
}

/// Card for one drawn occurrence of a person.
///
/// The card has fixed bounds supplied by [NodePosition.bounds] so the rendered
/// cards match the overlap-free domain layout. Text uses scale-down fitting and
/// single-line ellipsis so large system font sizes never overflow the card.
class TreePersonCard extends StatelessWidget {
  const TreePersonCard({
    super.key,
    required this.person,
    required this.node,
    required this.isRepeatedPerson,
    required this.samePersonLabel,
  });

  final Person person;
  final NodePosition node;
  final bool isRepeatedPerson;
  final String samePersonLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String semanticLabel = isRepeatedPerson
        ? '${person.displayName} — $samePersonLabel'
        : person.displayName;

    return Semantics(
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.outlineVariant, width: 1.2),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            children: <Widget>[
              Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: colors.primary,
              ),
              const SizedBox(height: 2),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      person.displayName,
                      key: ValueKey<String>(
                        'tree-card-name-${node.occurrenceId.value}',
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              if (isRepeatedPerson)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DecoratedBox(
                      key: ValueKey<String>('same-person-${person.id.value}'),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          samePersonLabel,
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
