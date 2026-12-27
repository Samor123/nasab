import 'package:material_ui/material_ui.dart';

import '../../../application/perspective/perspective_snapshot.dart';
import '../../../application/perspective/relation_explanation.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/kinship/kinship_engine.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/formatters/kinship_label.dart';
import '../state/tree_controller.dart';
import '../widgets/tree_panel.dart';

/// Builds the "how are we related?" panel from feature-neutral view data.
///
/// The app layer injects a builder from `features/relationships` so the tree
/// feature never imports another feature and the explanation UI stays in its
/// own feature folder.
typedef TreeExplanationPanelBuilder = Widget Function(
  BuildContext context,
  RelationExplanationViewData data,
);

/// Tree section showing one vertical layout with tap-to-center perspective.
///
/// Every card is a one-tap target. Its person becomes the center immediately
/// and the labels of all cards are rebuilt from the new center's perspective
/// in one state change; while an asynchronous resolution is pending, old
/// labels are already gone instead of being shown under the new center. The
/// camera scrolls the tapped occurrence to the viewport center without moving
/// any card or edge in the layout. Each non-center card also has a separate
/// explanation button that opens the localized "how are we related?" panel
/// and lights the explained path while keeping the current center. Zoom,
/// collapse and scene history belong to N18 and are not part of this screen
/// yet.
class TreeScreen extends StatefulWidget {
  const TreeScreen({
    super.key,
    required this.tree,
    this.metrics = const TreeLayoutMetrics(),
    this.initialCenterId,
    this.resolver,
    this.controller,
    this.explanationPanelBuilder,
  });

  final FamilyTree tree;
  final TreeLayoutMetrics metrics;
  final PersonId? initialCenterId;
  final PerspectiveResolver? resolver;

  /// Optional externally owned controller, used by tests and future storage
  /// wiring. When supplied, the caller owns its lifecycle and tree updates.
  final TreeController? controller;

  /// Optional explanation panel builder supplied by the app layer. When it
  /// is absent the independent explanation buttons are not shown.
  final TreeExplanationPanelBuilder? explanationPanelBuilder;

  @override
  State<TreeScreen> createState() => _TreeScreenState();
}

class _TreeScreenState extends State<TreeScreen> {
  static const double _horizontalPadding = 12;
  static const double _verticalTopPadding = 8;

  late TreeController _controller;
  late bool _ownsController;
  late final ScrollController _horizontalScroll;
  late final ScrollController _verticalScroll;

  @override
  void initState() {
    super.initState();
    _horizontalScroll = ScrollController();
    _verticalScroll = ScrollController();
    _attachController(
      widget.controller ??
          TreeController(
            tree: widget.tree,
            initialCenterId: widget.initialCenterId,
            metrics: widget.metrics,
            resolver: widget.resolver,
          ),
      owned: widget.controller == null,
    );
  }

  void _attachController(TreeController controller, {required bool owned}) {
    _controller = controller;
    _ownsController = owned;
    _controller.addListener(_onControllerChanged);
  }

  void _detachController() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
  }

  @override
  void didUpdateWidget(covariant TreeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      _detachController();
      _attachController(
        widget.controller ??
            TreeController(
              tree: widget.tree,
              initialCenterId: widget.initialCenterId,
              metrics: widget.metrics,
              resolver: widget.resolver,
            ),
        owned: widget.controller == null,
      );
      return;
    }
    if (!_ownsController) {
      return;
    }
    if (oldWidget.metrics != widget.metrics) {
      final PersonId? centerId = _controller.centerId;
      final int restoreGeneration = _controller.restoreGeneration;
      _detachController();
      _attachController(
        TreeController(
          tree: widget.tree,
          initialCenterId: centerId,
          metrics: widget.metrics,
          resolver: widget.resolver,
          restoreGeneration: restoreGeneration,
        ),
        owned: true,
      );
      return;
    }
    if (!identical(oldWidget.tree, widget.tree)) {
      _controller.updateTree(widget.tree);
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _detachController();
    _horizontalScroll.dispose();
    _verticalScroll.dispose();
    super.dispose();
  }

  void _handleNodeTap(NodePosition node) {
    _controller.selectCenter(node.personId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _centerOnOccurrence(node);
    });
  }

  void _centerOnOccurrence(NodePosition node) {
    if (!_horizontalScroll.hasClients || !_verticalScroll.hasClients) {
      return;
    }
    final double targetX = _centeredOffset(
      position: _horizontalScroll.position,
      contentCenter: _horizontalPadding + node.bounds.centerX,
    );
    final double targetY = _centeredOffset(
      position: _verticalScroll.position,
      contentCenter: node.bounds.centerY,
    );
    _horizontalScroll.jumpTo(targetX);
    _verticalScroll.jumpTo(targetY);
  }

  RelationExplanationViewData? _buildExplanationData() {
    if (widget.explanationPanelBuilder == null) {
      return null;
    }
    final RelationExplanationSelection? selection =
        _controller.explanationSelection;
    final KinshipResolution? resolution = _controller.explainedResolution;
    if (selection == null || resolution == null) {
      return null;
    }
    return RelationExplanationViewData(
      tree: _controller.tree,
      centerId: selection.centerId,
      targetId: selection.targetId,
      resolution: resolution,
      selectedExplanationIndex: _controller.selectedExplanationIndex,
      onSelectExplanation: _controller.selectExplanation,
      onClose: _controller.closeExplanation,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TreeLayout layout = _controller.layout;
    final FamilyTree tree = _controller.tree;
    final PersonId? centerId = _controller.centerId;
    final Person? centerPerson = centerId == null
        ? null
        : tree.personById(centerId);
    final PerspectiveSnapshot? snapshot = _controller.snapshot;
    final KinshipLabelFormatter formatter = KinshipLabelFormatter(
      localizations,
    );
    Map<PersonId, KinshipDisplayLabel>? labels;
    if (snapshot != null) {
      final Map<PersonId, KinshipDisplayLabel> formatted =
          <PersonId, KinshipDisplayLabel>{};
      for (final Person person in tree.people) {
        final KinshipResolution? resolution = snapshot.resolutionFor(person.id);
        if (resolution != null) {
          formatted[person.id] = formatter.formatResolution(resolution);
        }
      }
      labels = formatted;
    }
    final RelationPathHighlight highlight = _controller.pathHighlight;
    final RelationExplanationViewData? explanationData =
        _buildExplanationData();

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
              if (centerPerson != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    localizations.treePerspectiveTitle(
                      centerPerson.displayName,
                    ),
                    key: const ValueKey<String>('tree-perspective-title'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (_controller.isPending)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    localizations.treePerspectivePending,
                    key: const ValueKey<String>('tree-perspective-pending'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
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
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final Widget treeView = SingleChildScrollView(
                key: const ValueKey<String>('tree-horizontal-scroll'),
                controller: _horizontalScroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(
                  _horizontalPadding,
                  _verticalTopPadding,
                  _horizontalPadding,
                  24,
                ),
                child: SingleChildScrollView(
                  key: const ValueKey<String>('tree-vertical-scroll'),
                  controller: _verticalScroll,
                  child: TreePanel(
                    key: const ValueKey<String>('tree-panel'),
                    tree: tree,
                    layout: layout,
                    centerId: centerId,
                    labels: labels,
                    samePersonLabel: localizations.treeSamePersonBadge,
                    centerBadgeLabel: localizations.treeCenterBadge,
                    onNodeTap: _handleNodeTap,
                    highlightedPersonIds: highlight.personIds,
                    highlightedEdgeIds: highlight.edgeIds,
                    explainLabel: localizations.relationExplanationButton,
                    onExplainTap: widget.explanationPanelBuilder == null
                        ? null
                        : (PersonId personId) {
                            _controller.openExplanation(personId);
                          },
                  ),
                ),
              );
              if (explanationData == null) {
                return treeView;
              }
              final TreeExplanationPanelBuilder builder =
                  widget.explanationPanelBuilder!;
              final double maxPanelHeight = constraints.maxHeight.isFinite
                  ? constraints.maxHeight * 0.7
                  : 320;
              return Stack(
                children: <Widget>[
                  Positioned.fill(child: treeView),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: 520,
                          maxHeight: maxPanelHeight,
                        ),
                        child: builder(context, explanationData),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

double _centeredOffset({
  required ScrollPosition position,
  required double contentCenter,
}) {
  final double extent = position.maxScrollExtent + position.viewportDimension;
  final double desired = switch (position.axisDirection) {
    AxisDirection.right ||
    AxisDirection.down => contentCenter - position.viewportDimension / 2,
    AxisDirection.left ||
    AxisDirection.up => extent - contentCenter - position.viewportDimension / 2,
  };
  return desired.clamp(0.0, position.maxScrollExtent);
}
