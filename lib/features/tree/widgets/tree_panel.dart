import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/kinship_label.dart';
import '../../../shared/formatters/person_lifespan_formatter.dart';
import '../navigation/branch_visibility.dart';
import '../rendering/edge_painter.dart';

/// Paints one vertical tree layout with edge routes and positioned cards.
///
/// Every drawn card is a separate occurrence keyed by its occurrence id, while
/// repeated occurrences of one person share the identity shown from
/// [TreeLayout.registry] and carry the localized "same person" marker. Every
/// card, including its kinship text, invokes [onNodeTap] with its own
/// occurrence so one tap can select the person as center and move the camera
/// to the tapped position without changing the layout. When
/// [highlightedPersonIds] and [highlightedEdgeIds] are supplied, the explained
/// path cards and routes are emphasized without changing any text or position.
/// When [visibility] is supplied, hidden descendant occurrences and their
/// touching routes are omitted without moving any remaining card; cards with
/// children receive a separate branch collapse/expand control and a collapsed
/// branch indicator that never changes the center on its own.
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
    this.visibility,
    this.collapsedPersonIds = const <PersonId>{},
    this.onToggleBranch,
    this.collapseBranchLabel = '',
    this.expandBranchLabel = '',
    this.collapsedBranchLabel = '',
    this.detailOpacity = 1.0,
    this.visibleBounds,
  });

  final FamilyTree tree;
  final TreeLayout layout;
  final PersonId? centerId;

  /// Layout-space rectangle of cards/edges to build and paint.
  ///
  /// `null` builds the complete layout (used for small trees and by tests);
  /// a value culls far-away cards and routes on large trees while leaving the
  /// geometry and occurrence keys untouched.
  final Rect? visibleBounds;

  /// Formatted labels for the current center, or `null` while pending.
  final Map<PersonId, KinshipDisplayLabel>? labels;
  final String samePersonLabel;
  final String centerBadgeLabel;
  final ValueChanged<NodePosition> onNodeTap;

  /// People on the currently explained path; all their occurrences are lit.
  final Set<PersonId> highlightedPersonIds;

  /// Routed edges on the currently explained path.
  final Set<LayoutEdgeId> highlightedEdgeIds;

  /// Resolved branch visibility; `null` shows the full layout without controls.
  final BranchVisibility? visibility;

  /// Collapsed branch roots, used to show the collapsed indicator.
  final Set<PersonId> collapsedPersonIds;

  /// Called with the tapped card occurrence to toggle its person's branch.
  final ValueChanged<NodePosition>? onToggleBranch;

  /// Localized labels for the collapse and expand controls and indicator.
  final String collapseBranchLabel;
  final String expandBranchLabel;
  final String collapsedBranchLabel;

  /// Opacity of secondary card details (relation text and identity badge).
  ///
  /// The tree screen lowers it when zoomed out so names stay readable while
  /// details fade; at normal or zoomed-in levels it stays at full opacity.
  final double detailOpacity;

  @override
  Widget build(BuildContext context) {
    final AppDesignColors design = AppDesignColors.of(context);
    final BranchVisibility? branch = visibility;
    final Rect? bounds = visibleBounds;
    final List<LayoutEdgeRoute> branchEdges =
        branch == null || branch.hiddenOccurrenceIds.isEmpty
        ? layout.edges
        : layout.edges.where(branch.isEdgeVisible).toList(growable: false);
    final List<LayoutEdgeRoute> visibleEdges = bounds == null
        ? branchEdges
        : branchEdges
              .where((LayoutEdgeRoute edge) => _edgeIntersects(edge, bounds))
              .toList(growable: false);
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
                edges: visibleEdges,
                parentColor: design.parentEdge,
                unionColor: design.unionEdge,
                nonLineageColor: design.nonLineageEdge,
                highlightedEdgeIds: highlightedEdgeIds,
                highlightColor: design.highlightEdge,
              ),
            ),
          ),
          for (final NodePosition node in layout.nodes)
            if ((branch == null ||
                    branch.isOccurrenceVisible(node.occurrenceId)) &&
                (bounds == null || _nodeIntersects(node, bounds)))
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
                  isComposedRelation:
                      node.personId != centerId &&
                      (labels?[node.personId]?.usesComposedLayout ?? false),
                  onTap: () => onNodeTap(node),
                  onToggleBranch:
                      onToggleBranch != null &&
                          branch != null &&
                          branch.hasChildren(node.personId)
                      ? () => onToggleBranch!(node)
                      : null,
                  isBranchCollapsed: collapsedPersonIds.contains(node.personId),
                  collapseBranchLabel: collapseBranchLabel,
                  expandBranchLabel: expandBranchLabel,
                  collapsedBranchLabel: collapsedBranchLabel,
                  detailOpacity: detailOpacity,
                ),
              ),
        ],
      ),
    );
  }
}

bool _nodeIntersects(NodePosition node, Rect bounds) {
  final LayoutRect rect = node.bounds;
  return rect.left <= bounds.right &&
      rect.right >= bounds.left &&
      rect.top <= bounds.bottom &&
      rect.bottom >= bounds.top;
}

bool _edgeIntersects(LayoutEdgeRoute edge, Rect bounds) {
  final LayoutRect rect = edge.bounds;
  return rect.left <= bounds.right &&
      rect.right >= bounds.left &&
      rect.top <= bounds.bottom &&
      rect.bottom >= bounds.top;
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
/// occurrence gets the deep teal fill and gold frame with the center badge.
/// Cards with children expose the branch collapse/expand icon and collapsed
/// indicator with their semantic colors; no avatar or explanation control is
/// drawn on the card. [isHighlighted] paints the soft teal path frame on cards
/// that belong to the currently explained path.
class TreePersonCard extends StatelessWidget {
  const TreePersonCard({
    super.key,
    required this.person,
    required this.node,
    required this.isRepeatedPerson,
    required this.samePersonLabel,
    required this.isCenter,
    required this.relationText,
    this.isComposedRelation = false,
    required this.onTap,
    this.isHighlighted = false,
    this.onToggleBranch,
    this.isBranchCollapsed = false,
    this.collapseBranchLabel = '',
    this.expandBranchLabel = '',
    this.collapsedBranchLabel = '',
    this.detailOpacity = 1.0,
  });

  final Person person;
  final NodePosition node;
  final bool isRepeatedPerson;
  final String samePersonLabel;
  final bool isCenter;
  final bool isHighlighted;
  final String? relationText;

  /// Whether [relationText] is a path-composed label (F7 fallback paths and
  /// F15 mixed collateral paths). Such labels keep a readable fixed font size,
  /// wrap to at most two lines with ellipsis, and expose the full wording
  /// through Semantics, Tooltip and the explanation.
  final bool isComposedRelation;
  final VoidCallback onTap;

  /// Toggles this person's branch; shown only on cards with children.
  final VoidCallback? onToggleBranch;
  final bool isBranchCollapsed;
  final String collapseBranchLabel;
  final String expandBranchLabel;
  final String collapsedBranchLabel;
  final double detailOpacity;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final TextScaler composedRelationScaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.2);
    final AppLocalizations localizations = AppLocalizations.of(context);
    final String? lifespan = PersonLifespanFormatter(localizations)
        .format(person);
    final String semanticLabel = <String>[
      person.displayName,
      ?relationText,
      ?lifespan,
      if (isRepeatedPerson) samePersonLabel,
      if (isBranchCollapsed) collapsedBranchLabel,
    ].join(' — ');
    final bool lit = isHighlighted && !isCenter;

    final Color backgroundColor;
    final Color borderColor;
    final double borderWidth;
    final List<BoxShadow> shadows;
    final Color nameColor;
    final Color relationColor;
    final Color lifespanColor;
    final Color collapseColor = design.treeBranchCollapse(isCenter: isCenter);
    final Color expandColor = design.treeBranchExpand(isCenter: isCenter);
    final Color indicatorBackground = design.treeBranchIndicatorBackground(
      isCenter: isCenter,
    );
    final Color indicatorForeground = design.treeBranchIndicatorForeground(
      isCenter: isCenter,
    );

    if (isCenter) {
      backgroundColor = design.treeCenterFill;
      borderColor = design.treeCenterBorder;
      borderWidth = 2.4;
      shadows = <BoxShadow>[design.treeCenterShadow];
      nameColor = Colors.white;
      relationColor = Colors.white;
      lifespanColor = design.treeCenterLifespan;
    } else if (lit) {
      backgroundColor = design.treeHighlightedFill;
      borderColor = design.treeHighlightedBorder;
      borderWidth = 2.4;
      shadows = <BoxShadow>[design.treeHighlightedShadow];
      nameColor = design.ink;
      relationColor = design.slate;
      lifespanColor = design.slate;
    } else {
      backgroundColor = design.cardFill(personIdValue: person.id.value);
      borderColor = design.cardBorder;
      borderWidth = 2;
      shadows = <BoxShadow>[design.treeRegularShadow];
      nameColor = design.ink;
      relationColor = design.slate;
      lifespanColor = design.slate;
    }

    final BoxDecoration decoration = BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: shadows,
    );

    return DecoratedBox(
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide.none,
        ),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Semantics(
                button: true,
                selected: isCenter,
                label: semanticLabel,
                onTap: onTap,
                child: ExcludeSemantics(
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        onToggleBranch == null ? 6 : 28,
                        4,
                        6,
                        4,
                      ),
                      child: Column(
                        children: <Widget>[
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
                                    color: nameColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Opacity(
                            key: ValueKey<String>(
                              'tree-card-detail-${node.occurrenceId.value}',
                            ),
                            opacity: detailOpacity.clamp(0.0, 1.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (isComposedRelation)
                                  SizedBox(
                                    height: 32,
                                    child: Center(
                                      child: Tooltip(
                                        message: relationText ?? '',
                                        child: Text(
                                          relationText ?? '',
                                          key: ValueKey<String>(
                                            'tree-card-relation-${node.occurrenceId.value}',
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          textScaler: composedRelationScaler,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                fontSize: 11,
                                                height: 1.15,
                                                fontWeight: FontWeight.w600,
                                                color: relationColor,
                                              ),
                                        ),
                                      ),
                                    ),
                                  )
                                else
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
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                                color: relationColor,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (lifespan != null)
                                  SizedBox(
                                    height: 13,
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          lifespan,
                                          key: ValueKey<String>(
                                            'tree-card-lifespan-${node.occurrenceId.value}',
                                          ),
                                          maxLines: 1,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(color: lifespanColor),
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
                                            color: design.treeSamePersonFill,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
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
                                                    color: design
                                                        .treeSamePersonText,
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
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (isBranchCollapsed)
              PositionedDirectional(
                bottom: 1,
                end: 1,
                child: Semantics(
                  label: collapsedBranchLabel,
                  child: DecoratedBox(
                    key: ValueKey<String>(
                      'tree-collapsed-indicator-${node.occurrenceId.value}',
                    ),
                    decoration: BoxDecoration(
                      color: indicatorBackground,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        Icons.account_tree_rounded,
                        size: 11,
                        color: indicatorForeground,
                      ),
                    ),
                  ),
                ),
              ),
            if (onToggleBranch != null)
              PositionedDirectional(
                top: 1,
                start: 1,
                child: Semantics(
                  button: true,
                  toggled: isBranchCollapsed,
                  label: isBranchCollapsed
                      ? expandBranchLabel
                      : collapseBranchLabel,
                  child: InkResponse(
                    key: ValueKey<String>(
                      'tree-card-collapse-${node.occurrenceId.value}',
                    ),
                    onTap: onToggleBranch,
                    radius: 24,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        isBranchCollapsed
                            ? Icons.unfold_more_rounded
                            : Icons.unfold_less_rounded,
                        size: 20,
                        color: isBranchCollapsed ? expandColor : collapseColor,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
