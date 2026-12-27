import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';
import '../../../shared/formatters/kinship_label.dart';
import '../rendering/edge_painter.dart';

/// Paints one vertical tree layout with edge routes and positioned cards.
///
/// Every drawn card is a separate occurrence keyed by its occurrence id, while
/// repeated occurrences of one person share the identity shown from
/// [TreeLayout.registry] and carry the localized "same person" marker. Every
/// card, including its kinship text, invokes [onNodeTap] with its own
/// occurrence so one tap can select the person as center and move the camera
/// to the tapped position without changing the layout. A separate explanation
/// button invokes [onExplainTap] with the card's person without selecting it
/// as center. When [highlightedPersonIds] and [highlightedEdgeIds] are
/// supplied, the explained path cards and routes are emphasized without
/// changing any text or position.
class TreePanel extends StatelessWidget {
  const TreePanel({
    super.key,
    required this.tree,
    required this.layout,
    required this.centerId,
    required this.labels,
    required this.samePersonLabel,
    required this.centerBadgeLabel,
    required this.onNodeTap,
    this.highlightedPersonIds = const <PersonId>{},
    this.highlightedEdgeIds = const <LayoutEdgeId>{},
    this.onExplainTap,
    this.explainLabel = '',
  });

  final FamilyTree tree;
  final TreeLayout layout;
  final PersonId? centerId;

  /// Formatted labels for the current center, or `null` while pending.
  final Map<PersonId, KinshipDisplayLabel>? labels;
  final String samePersonLabel;
  final String centerBadgeLabel;
  final ValueChanged<NodePosition> onNodeTap;

  /// People on the currently explained path; all their occurrences are lit.
  final Set<PersonId> highlightedPersonIds;

  /// Routed edges on the currently explained path.
  final Set<LayoutEdgeId> highlightedEdgeIds;

  /// Opens the explanation for a person's card when non-null.
  final ValueChanged<PersonId>? onExplainTap;

  /// Localized accessible label and tooltip for the explanation button.
  final String explainLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool canExplain = onExplainTap != null && labels != null;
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
                highlightedEdgeIds: highlightedEdgeIds,
                highlightColor: colors.secondary,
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
                isCenter: node.personId == centerId,
                isHighlighted: highlightedPersonIds.contains(node.personId),
                relationText: node.personId == centerId
                    ? centerBadgeLabel
                    : _formatLabel(labels?[node.personId]),
                onTap: () => onNodeTap(node),
                explainLabel: explainLabel,
                onExplain: canExplain && node.personId != centerId
                    ? () => onExplainTap!(node.personId)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

String? _formatLabel(KinshipDisplayLabel? label) {
  if (label == null) {
    return null;
  }
  final String? badge = label.additionalBadge;
  if (badge == null || badge.isEmpty) {
    return label.primary;
  }
  return '${label.primary} $badge';
}

/// Card for one drawn occurrence of a person.
///
/// The card has fixed bounds supplied by [NodePosition.bounds] so the rendered
/// cards match the overlap-free domain layout. Text uses scale-down fitting and
/// single-line ellipsis so large system font sizes never overflow the card. The
/// whole card is the single-tap target for changing the center; the center
/// occurrence gets the gold frame and the center badge. A separate top-end
/// explanation button, when [onExplain] is supplied, opens "how are we
/// related?" without tapping the card. [isHighlighted] paints the emerald path
/// frame and container on cards that belong to the currently explained path.
class TreePersonCard extends StatelessWidget {
  const TreePersonCard({
    super.key,
    required this.person,
    required this.node,
    required this.isRepeatedPerson,
    required this.samePersonLabel,
    required this.isCenter,
    required this.relationText,
    required this.onTap,
    this.isHighlighted = false,
    this.onExplain,
    this.explainLabel = '',
  });

  final Person person;
  final NodePosition node;
  final bool isRepeatedPerson;
  final String samePersonLabel;
  final bool isCenter;
  final bool isHighlighted;
  final String? relationText;
  final VoidCallback onTap;
  final VoidCallback? onExplain;
  final String explainLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String semanticLabel = <String>[
      person.displayName,
      ?relationText,
      if (isRepeatedPerson) samePersonLabel,
    ].join(' — ');
    final bool lit = isHighlighted && !isCenter;
    final Color borderColor = isCenter
        ? colors.secondary
        : lit
        ? colors.primary
        : colors.outlineVariant;
    final double borderWidth = isCenter || lit ? 2.4 : 1.2;
    final Color backgroundColor = isCenter
        ? colors.secondaryContainer
        : lit
        ? colors.primaryContainer
        : colors.surfaceContainerHighest;
    final Color contentColor = isCenter
        ? colors.onSecondaryContainer
        : lit
        ? colors.onPrimaryContainer
        : colors.onSurface;

    return Material(
      color: backgroundColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Semantics(
              button: true,
              selected: isCenter,
              label: semanticLabel,
              child: ExcludeSemantics(
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      6,
                      4,
                      onExplain == null ? 6 : 28,
                      4,
                    ),
                    child: Column(
                      children: <Widget>[
                        Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: isCenter ? contentColor : colors.primary,
                        ),
                        const SizedBox(height: 1),
                        Expanded(
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                person.displayName,
                                key: ValueKey<String>(
                                  'tree-card-name-${node.occurrenceId.value}',
                                ),
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 16,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                relationText ?? '',
                                key: ValueKey<String>(
                                  'tree-card-relation-${node.occurrenceId.value}',
                                ),
                                maxLines: 1,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isCenter || lit
                                      ? contentColor
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (isRepeatedPerson)
                          SizedBox(
                            height: 13,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: DecoratedBox(
                                  key: ValueKey<String>(
                                    'same-person-${person.id.value}',
                                  ),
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
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: colors.onSecondaryContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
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
              ),
            ),
          ),
          if (onExplain != null)
            PositionedDirectional(
              top: 1,
              end: 1,
              child: Semantics(
                button: true,
                label: explainLabel,
                child: Tooltip(
                  message: explainLabel,
                  excludeFromSemantics: true,
                  child: InkResponse(
                    key: ValueKey<String>(
                      'tree-card-explain-${node.occurrenceId.value}',
                    ),
                    onTap: onExplain,
                    radius: 16,
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: Icon(
                        Icons.help_outline_rounded,
                        size: 17,
                        color: isCenter
                            ? contentColor
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
