import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/family/union_period.dart';
import '../../../domain/layout/edge_route.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/kinship_label.dart';
import '../../../shared/formatters/localized_digits.dart';
import '../../../shared/formatters/person_lifespan_formatter.dart';
import '../navigation/branch_visibility.dart';
import '../rendering/edge_painter.dart';

/// Three semantic zoom levels of the tree (0042).
enum TreeSemanticZoomLevel { overview, standard, detail }

/// Maps a continuous zoom factor to its semantic content level.
TreeSemanticZoomLevel treeSemanticZoomLevelFor(double zoom) {
  if (zoom < 0.75) {
    return TreeSemanticZoomLevel.overview;
  }
  if (zoom < 1.35) {
    return TreeSemanticZoomLevel.standard;
  }
  return TreeSemanticZoomLevel.detail;
}

/// Paints one vertical tree layout with edge routes and positioned cards.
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
    this.semanticZoomLevel = TreeSemanticZoomLevel.standard,
    this.searchHighlightedId,
  });

  final FamilyTree tree;
  final TreeLayout layout;
  final PersonId? centerId;

  /// Layout-space rectangle of cards/edges to build and paint.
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

  /// Title opacity (clamped to >= 0.9 by the card).
  final double detailOpacity;

  /// Semantic detail level derived from the current zoom (0042).
  final TreeSemanticZoomLevel semanticZoomLevel;

  /// Person currently highlighted by name search, if any.
  final PersonId? searchHighlightedId;

  @override
  Widget build(BuildContext context) {
    final AppDesignColors design = AppDesignColors.of(context);
    final TextDirection textDirection = Directionality.of(context);
    final bool disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Duration animationDuration =
        disableAnimations || layout.nodes.length > 160
        ? Duration.zero
        : const Duration(milliseconds: 220);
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

    final Set<PersonId> spouseIds = <PersonId>{
      if (centerId != null)
        for (final UnionPeriod union in tree.unions)
          if (union.preservesAffinityTitle)
            if (union.personAId == centerId && union.personBId != centerId)
              union.personBId
            else if (union.personBId == centerId && union.personAId != centerId)
              union.personAId,
    };

    final List<NodePosition> visibleNodes = <NodePosition>[
      for (final NodePosition node in layout.nodes)
        if ((branch == null || branch.isOccurrenceVisible(node.occurrenceId)) &&
            (bounds == null || _nodeIntersects(node, bounds)))
          node,
    ];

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
          for (final NodePosition node in visibleNodes)
            AnimatedPositioned(
              key: ValueKey<String>(
                'tree-card-slot-${node.occurrenceId.value}',
              ),
              duration: animationDuration,
              curve: Curves.easeOutCubic,
              left: node.bounds.left,
              top: node.bounds.top,
              width: node.bounds.width,
              height: node.bounds.height,
              child: TreePersonCard(
                key: ValueKey<String>('tree-card-${node.occurrenceId.value}'),
                person: tree.personById(node.personId)!,
                node: node,
                isRepeatedPerson: layout.isRepeated(node.personId),
                occurrenceCount: layout.occurrenceCountOf(node.personId),
                samePersonLabel: samePersonLabel,
                isCenter: node.personId == centerId,
                isSpouse: spouseIds.contains(node.personId),
                isSearchResult: node.personId == searchHighlightedId,
                isHighlighted: highlightedPersonIds.contains(node.personId),
                relationText: node.personId == centerId
                    ? centerBadgeLabel
                    : _formatLabel(labels?[node.personId]),
                isComposedRelation:
                    node.personId != centerId &&
                    (labels?[node.personId]?.usesComposedLayout ?? false),
                semanticZoomLevel: semanticZoomLevel,
                onTap: () => onNodeTap(node),
                isBranchCollapsed: collapsedPersonIds.contains(node.personId),
                collapsedCount: collapsedPersonIds.contains(node.personId)
                    ? branch?.hiddenDescendantCountOf(node.personId)
                    : null,
                detailOpacity: detailOpacity,
              ),
            ),
          // Collapse/expand hit targets are siblings of the cards so the
          // 48x48 target can sit on the card's bottom-end edge without adding
          // a second card-level tap target (0042).
          if (onToggleBranch != null && branch != null)
            for (final NodePosition node in visibleNodes)
              if (branch.hasChildren(node.personId))
                _collapseOverlay(
                  context,
                  node: node,
                  textDirection: textDirection,
                  duration: animationDuration,
                  isCollapsed: collapsedPersonIds.contains(node.personId),
                  design: design,
                  onTap: () => onToggleBranch!(node),
                ),
        ],
      ),
    );
  }

  Widget _collapseOverlay(
    BuildContext context, {
    required NodePosition node,
    required TextDirection textDirection,
    required Duration duration,
    required bool isCollapsed,
    required AppDesignColors design,
    required VoidCallback onTap,
  }) {
    final bool rtl = textDirection == TextDirection.rtl;
    final double cornerX = rtl ? node.bounds.left + 14 : node.bounds.right - 14;
    final double left = (cornerX - 24).clamp(0.0, layout.canvasWidth - 48);
    final double top = (node.bounds.bottom - 48).clamp(
      0.0,
      layout.canvasHeight - 48,
    );
    final bool isCenter = node.personId == centerId;
    final Color iconColor = isCollapsed
        ? design.treeBranchExpand(isCenter: isCenter)
        : design.treeBranchCollapse(isCenter: isCenter);
    return AnimatedPositioned(
      key: ValueKey<String>('tree-collapse-slot-${node.occurrenceId.value}'),
      duration: duration,
      curve: Curves.easeOutCubic,
      left: left,
      top: top,
      width: 48,
      height: 48,
      child: Semantics(
        button: true,
        toggled: isCollapsed,
        label: isCollapsed ? expandBranchLabel : collapseBranchLabel,
        child: InkResponse(
          key: ValueKey<String>(
            'tree-card-collapse-${node.occurrenceId.value}',
          ),
          onTap: onTap,
          radius: 24,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Icon(
              isCollapsed
                  ? Icons.keyboard_arrow_down_rounded
                  : Icons.keyboard_arrow_up_rounded,
              size: 14,
              color: iconColor,
            ),
          ),
        ),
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

/// Card for one drawn occurrence of a person (0042: 136x76, three lines).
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
    this.isSpouse = false,
    this.isSearchResult = false,
    this.occurrenceCount = 1,
    this.semanticZoomLevel = TreeSemanticZoomLevel.standard,
    this.onToggleBranch,
    this.isBranchCollapsed = false,
    this.collapsedCount,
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
  final bool isSpouse;
  final bool isSearchResult;
  final int occurrenceCount;
  final TreeSemanticZoomLevel semanticZoomLevel;
  final String? relationText;
  final bool isComposedRelation;
  final VoidCallback onTap;

  /// Visual hook kept for tests/compatibility; the interactive control is the
  /// sibling overlay rendered by [TreePanel].
  final VoidCallback? onToggleBranch;
  final bool isBranchCollapsed;
  final int? collapsedCount;
  final String collapseBranchLabel;
  final String expandBranchLabel;
  final String collapsedBranchLabel;
  final double detailOpacity;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final AppLocalizations localizations = AppLocalizations.of(context);
    final bool isArabic = localizations.localeName.startsWith('ar');
    final String? lifespan = PersonLifespanFormatter(localizations)
        .format(person);
    final bool isDeceased =
        person.lifeStatus == PersonLifeStatus.deceased ||
        person.deathDate != null;
    final bool showYears =
        lifespan != null &&
        (isDeceased || semanticZoomLevel != TreeSemanticZoomLevel.overview);

    final int extraOccurrences = occurrenceCount > 1 ? occurrenceCount - 1 : 0;
    final String repeatCountText = formatLocalizedDigits(
      extraOccurrences,
      useArabicIndicDigits: isArabic,
    );
    final int? collapsedCountValue = collapsedCount;
    final String? collapsedCountText = collapsedCountValue == null
        ? null
        : formatLocalizedDigits(
            collapsedCountValue,
            useArabicIndicDigits: isArabic,
          );
    final String semanticLabel = <String>[
      person.displayName,
      ?relationText,
      ?lifespan,
      if (isRepeatedPerson) samePersonLabel,
      if (isRepeatedPerson && extraOccurrences > 0)
        localizations.treeRepeatBadgeSemantics(repeatCountText),
      if (isBranchCollapsed)
        collapsedCountText == null
            ? collapsedBranchLabel
            : localizations.treeCollapsedBranchWithCount(collapsedCountText),
    ].join(' — ');

    final Color fillColor;
    final Color borderColor;
    final double borderWidth;
    final Color nameColor;
    final Color relationColor;
    final Color yearsColor;
    final List<BoxShadow> shadows;

    if (isCenter) {
      fillColor = design.treeCenterFill;
      borderColor = design.treeCenterBorder;
      borderWidth = 2.4;
      nameColor = Colors.white;
      relationColor = Colors.white;
      yearsColor = design.treeCenterLifespan;
      shadows = <BoxShadow>[design.treeCenterShadow];
    } else {
      nameColor = design.ink;
      relationColor = design.ink;
      if (isDeceased) {
        fillColor = design.treeDeceasedFill;
        borderColor = isSpouse
            ? design.treeSpouseBorder
            : design.treeDeceasedBorder;
        borderWidth = isSpouse ? 2.4 : 1.5;
        yearsColor = design.treeDeceasedYears;
      } else if (isSpouse) {
        fillColor = design.treeSpouseFill;
        borderColor = design.treeSpouseBorder;
        borderWidth = 2.4;
        yearsColor = design.treeSpouseYears;
      } else {
        fillColor = design.treeCardFill;
        borderColor = design.treeCardBorder;
        borderWidth = 1.5;
        yearsColor = design.treeCardYears;
      }
      shadows = <BoxShadow>[design.treeRegularShadow];
    }

    final Color? ringColor = isHighlighted
        ? design.treeHighlightRing
        : isSearchResult
        ? design.treeSearchRing
        : null;
    final double titleOpacity =
        semanticZoomLevel == TreeSemanticZoomLevel.overview
        ? 0.9
        : detailOpacity.clamp(0.9, 1.0).toDouble();
    final TextScaler textScaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.2);
    final bool isOverview = semanticZoomLevel == TreeSemanticZoomLevel.overview;

    final BoxDecoration decoration = BoxDecoration(
      color: fillColor,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: shadows,
    );

    final Widget relationTextWidget = isComposedRelation
        ? SizedBox(
            height: isOverview ? 16 : 32,
            child: Center(
              child: Tooltip(
                message: relationText ?? '',
                child: Text(
                  relationText ?? '',
                  key: ValueKey<String>(
                    'tree-card-relation-${node.occurrenceId.value}',
                  ),
                  maxLines: isOverview ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  textScaler: textScaler,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: relationColor,
                  ),
                ),
              ),
            ),
          )
        : SizedBox(
            height: 16,
            child: Center(
              child: Tooltip(
                message: relationText ?? '',
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    relationText ?? '',
                    key: ValueKey<String>(
                      'tree-card-relation-${node.occurrenceId.value}',
                    ),
                    maxLines: 1,
                    textScaler: textScaler,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 11,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: relationColor,
                    ),
                  ),
                ),
              ),
            ),
          );

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(
          child: DecoratedBox(
            decoration: decoration,
            child: Material(
              color: Colors.transparent,
              clipBehavior: Clip.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide.none,
              ),
              child: Stack(
                clipBehavior: Clip.none,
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
                              6,
                              2,
                              onToggleBranch == null ? 6 : 18,
                              2,
                            ),
                            child: Column(
                              children: <Widget>[
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      person.displayName,
                                      key: ValueKey<String>(
                                        'tree-card-name-${node.occurrenceId.value}',
                                      ),
                                      maxLines: isComposedRelation ? 1 : 2,
                                      softWrap: true,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      textScaler: textScaler,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontSize: 13,
                                            height: 1.15,
                                            fontWeight: FontWeight.w700,
                                            color: nameColor,
                                          ),
                                    ),
                                  ),
                                ),
                                Opacity(
                                  key: ValueKey<String>(
                                    'tree-card-detail-${node.occurrenceId.value}',
                                  ),
                                  opacity: titleOpacity,
                                  child: relationTextWidget,
                                ),
                                if (showYears)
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
                                          textScaler: textScaler,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontSize: 10,
                                                height: 1.15,
                                                color: yearsColor,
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
                  if (isRepeatedPerson && extraOccurrences > 0)
                    PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: DecoratedBox(
                        key: ValueKey<String>(
                          'tree-card-repeat-${node.occurrenceId.value}',
                        ),
                        decoration: BoxDecoration(
                          color: design.treeRepeatBadgeFill,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: design.treeRepeatBadgeOutline,
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.link_rounded,
                                size: 10,
                                color: design.treeRepeatBadgeForeground,
                              ),
                              const SizedBox(width: 1),
                              Text(
                                '+$repeatCountText',
                                key: ValueKey<String>(
                                  'same-person-${person.id.value}',
                                ),
                                maxLines: 1,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 9,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                  color: design.treeRepeatBadgeForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (isBranchCollapsed)
                    PositionedDirectional(
                      bottom: 1,
                      start: 1,
                      child: Semantics(
                        label: collapsedCountText == null
                            ? collapsedBranchLabel
                            : localizations.treeCollapsedBranchWithCount(
                                collapsedCountText,
                              ),
                        child: DecoratedBox(
                          key: ValueKey<String>(
                            'tree-collapsed-indicator-${node.occurrenceId.value}',
                          ),
                          decoration: BoxDecoration(
                            color: design.treeBranchIndicatorBackground(
                              isCenter: isCenter,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.account_tree_rounded,
                                  size: 11,
                                  color: design.treeBranchIndicatorForeground(
                                    isCenter: isCenter,
                                  ),
                                ),
                                if (collapsedCountText != null)
                                  Text(
                                    '+$collapsedCountText',
                                    style: TextStyle(
                                      fontSize: 9,
                                      height: 1.1,
                                      fontWeight: FontWeight.w700,
                                      color: design
                                          .treeBranchIndicatorForeground(
                                            isCenter: isCenter,
                                          ),
                                    ),
                                  ),
                              ],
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
        if (ringColor != null)
          Positioned(
            left: -2,
            top: -2,
            right: -2,
            bottom: -2,
            child: IgnorePointer(
              child: DecoratedBox(
                key: ValueKey<String>(
                  'tree-card-ring-${node.occurrenceId.value}',
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ringColor, width: 2.5),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
