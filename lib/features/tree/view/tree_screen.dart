import 'package:material_ui/material_ui.dart';

import '../../../application/perspective/perspective_snapshot.dart';
import '../../../application/perspective/relation_explanation.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/kinship/kinship_engine.dart';
import '../../../domain/layout/node_position.dart';
import '../../../domain/layout/tree_layout.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/kinship_label.dart';
import '../../../shared/formatters/localized_digits.dart';
import '../state/tree_controller.dart';
import '../../../shared/widgets/person_avatar.dart';
import '../widgets/explain_target_picker.dart';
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

/// Opens the quick-add relative flow for the current center, or for the first
/// person when the tree has no center yet.
typedef TreeAddRelativeLauncher = Future<void> Function(
  BuildContext context,
  PersonId? subjectId,
);

/// Opens the person profile for one exact person identity.
typedef TreeOpenPersonProfileLauncher = Future<void> Function(
  BuildContext context,
  PersonId personId,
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
/// and lights the explained path while keeping the current center. N18 adds
/// bounded zoom (buttons and two-finger pinch) that keeps the layout geometry
/// fixed, a separate branch collapse/expand control with a collapsed marker,
/// a per-tree back action that closes an open explanation before restoring a
/// previous valid scene, and a return-to-me action for the tree owner card.
/// Dragging scrolls the viewport without selecting a card or opening the
/// explanation; reduced-motion settings replace camera animation with an
/// immediate move.
class TreeScreen extends StatefulWidget {
  const TreeScreen({
    super.key,
    required this.tree,
    this.metrics = const TreeLayoutMetrics(),
    this.initialCenterId,
    this.resolver,
    this.controller,
    this.explanationPanelBuilder,
    this.onAddRelative,
    this.onOpenPersonProfile,
    this.onBackupTree,
    this.onRestoreTree,
    this.onExportTree,
    this.onDeleteTree,
    this.showDemoNotice = true,
    this.showTreeName = false,
    this.paintBackground = true,
  });

  final FamilyTree tree;
  final TreeLayoutMetrics metrics;
  final PersonId? initialCenterId;
  final PerspectiveResolver? resolver;

  /// Optional externally owned controller, used by tests and local tree
  /// wiring. When supplied, the caller owns its lifecycle and tree updates.
  final TreeController? controller;

  /// Optional explanation panel builder supplied by the app layer. When it
  /// is absent the independent explanation buttons are not shown.
  final TreeExplanationPanelBuilder? explanationPanelBuilder;

  /// Optional launcher for the quick-add relative flow supplied by the app
  /// layer. When it is absent the add button is hidden.
  final TreeAddRelativeLauncher? onAddRelative;

  /// Optional launcher for the person profile of the current center supplied
  /// by the app layer. When it is absent the profile button is hidden.
  final TreeOpenPersonProfileLauncher? onOpenPersonProfile;

  /// Optional handlers for the tree options menu. Each item is still shown
  /// when its handler is absent; selecting it then does nothing.
  final Future<void> Function(BuildContext context)? onBackupTree;
  final Future<void> Function(BuildContext context)? onRestoreTree;
  final Future<void> Function(BuildContext context)? onExportTree;
  final Future<void> Function(BuildContext context)? onDeleteTree;

  /// Whether the synthetic demo notice is shown above the viewport.
  ///
  /// Local trees pass `false`; the default keeps the original demo behaviour.
  final bool showDemoNotice;

  /// Whether the active local tree name is shown below the section title.
  ///
  /// Local trees pass `true` so the open tree is named on the tree section.
  final bool showTreeName;

  /// Whether this screen paints [AppBackground] behind itself. The shell passes
  /// `false` because it paints one shared background for all four tabs.
  final bool paintBackground;

  @override
  State<TreeScreen> createState() => _TreeScreenState();
}

class _TreeScreenState extends State<TreeScreen> {
  static const double _horizontalPadding = 12;
  static const double _verticalTopPadding = 8;
  static const Duration _cameraDuration = Duration(milliseconds: 220);

  /// Layouts with more occurrences than this build only the visible window.
  static const int _virtualizeThreshold = 160;

  /// Extra layout-space margin around the viewport kept built while scrolling.
  static const double _virtualizeOverscan = 360;

  late TreeController _controller;
  late bool _ownsController;
  late final ScrollController _horizontalScroll;
  late final ScrollController _verticalScroll;
  PersonId? _lastObservedCenterId;
  bool _suppressAutoCenter = false;
  double _lastBuiltScrollX = 0;
  double _lastBuiltScrollY = 0;

  final Map<int, Offset> _activePointers = <int, Offset>{};
  double? _pinchStartDistance;
  double? _pinchStartZoom;

  bool _zoomAnchorPending = false;
  double _builtZoom = 1.0;
  bool _accessibleList = false;
  double? _zoomFocusPanelX;
  double? _zoomFocusPanelY;

  @override
  void initState() {
    super.initState();
    _horizontalScroll = ScrollController()..addListener(_handleScroll);
    _verticalScroll = ScrollController()..addListener(_handleScroll);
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
    if (_controller.layout.nodes.length > _virtualizeThreshold) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final PersonId? center = _controller.centerId;
        if (center == null) {
          return;
        }
        final NodePosition? occurrence = _visiblePrimaryOccurrence(center);
        if (occurrence != null) {
          _moveCameraToOccurrence(occurrence, animate: false);
        }
      });
    }
  }

  void _attachController(TreeController controller, {required bool owned}) {
    _controller = controller;
    _ownsController = owned;
    _lastObservedCenterId = _controller.centerId;
    _builtZoom = _controller.zoom;
    _zoomAnchorPending = false;
    _zoomFocusPanelX = null;
    _zoomFocusPanelY = null;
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
      _controller.updateMetrics(widget.metrics);
    }
    if (!identical(oldWidget.tree, widget.tree)) {
      _controller.updateTree(widget.tree);
    }
  }

  void _onControllerChanged() {
    final PersonId? nextCenter = _controller.centerId;
    final bool centerChanged = nextCenter != _lastObservedCenterId;
    _lastObservedCenterId = nextCenter;
    if (!_zoomAnchorPending) {
      _builtZoom = _controller.zoom;
    }
    if (mounted) {
      setState(() {});
    }
    if (centerChanged && !_suppressAutoCenter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final PersonId? center = _controller.centerId;
        if (center == null || center != nextCenter) {
          return;
        }
        final NodePosition? occurrence = _visiblePrimaryOccurrence(center);
        if (occurrence != null) {
          _moveCameraToOccurrence(occurrence, animate: _shouldAnimateCamera());
        }
      });
    }
  }

  @override
  void dispose() {
    _detachController();
    _horizontalScroll
      ..removeListener(_handleScroll)
      ..dispose();
    _verticalScroll
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!mounted) {
      return;
    }
    final double x = _horizontalScroll.hasClients
        ? _horizontalScroll.position.pixels
        : 0;
    final double y = _verticalScroll.hasClients
        ? _verticalScroll.position.pixels
        : 0;
    if ((x - _lastBuiltScrollX).abs() < 300 &&
        (y - _lastBuiltScrollY).abs() < 300) {
      return;
    }
    setState(() {});
  }

  bool _shouldAnimateCamera() {
    final MediaQueryData? media = MediaQuery.maybeOf(context);
    if (media == null) {
      return true;
    }
    return !media.disableAnimations && !media.accessibleNavigation;
  }

  void _runSuppressed(VoidCallback action) {
    _suppressAutoCenter = true;
    try {
      action();
    } finally {
      _suppressAutoCenter = false;
    }
  }

  void _handleNodeTap(NodePosition node) {
    _runSuppressed(() => _controller.selectCenter(node.personId));
    _scheduleCenterOnOccurrence(node);
  }

  void _handleBranchToggle(NodePosition node) {
    final bool wasCollapsed = _controller.collapsedPersonIds.contains(
      node.personId,
    );
    _runSuppressed(() => _controller.toggleBranch(node.personId));
    if (!wasCollapsed && _controller.centerId == node.personId) {
      _scheduleCenterOnOccurrence(node);
    }
  }

  void _handleBack() {
    if (_controller.hasOpenExplanation) {
      _controller.closeExplanation();
      return;
    }
    _controller.goBack();
  }

  void _handleReturnToMe() {
    if (!_controller.canReturnToMe) {
      return;
    }
    _runSuppressed(() => _controller.returnToMe());
    final PersonId? owner = _controller.ownerId;
    if (owner == null) {
      return;
    }
    final NodePosition? occurrence = _visiblePrimaryOccurrence(owner);
    if (occurrence != null) {
      _scheduleCenterOnOccurrence(occurrence);
    }
  }

  NodePosition? _visiblePrimaryOccurrence(PersonId personId) {
    final List<NodePosition> occurrences = _controller.layout.registry
        .occurrencesOf(personId);
    for (final NodePosition occurrence in occurrences) {
      if (_controller.visibility.isOccurrenceVisible(occurrence.occurrenceId)) {
        return occurrence;
      }
    }
    return null;
  }

  void _scheduleCenterOnOccurrence(NodePosition node) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (!_controller.visibility.isOccurrenceVisible(node.occurrenceId)) {
        return;
      }
      _moveCameraToOccurrence(node, animate: _shouldAnimateCamera());
    });
  }

  void _moveCameraToOccurrence(NodePosition node, {required bool animate}) {
    if (!_horizontalScroll.hasClients || !_verticalScroll.hasClients) {
      return;
    }
    final double zoom = _controller.zoom;
    final double targetX = _centeredOffset(
      position: _horizontalScroll.position,
      contentCenter: _horizontalPadding + node.bounds.centerX * zoom,
    );
    final double targetY = _centeredOffset(
      position: _verticalScroll.position,
      contentCenter: node.bounds.centerY * zoom,
    );
    final bool unchanged =
        (targetX - _horizontalScroll.position.pixels).abs() < 0.5 &&
        (targetY - _verticalScroll.position.pixels).abs() < 0.5;
    if (!animate || unchanged) {
      _horizontalScroll.jumpTo(targetX);
      _verticalScroll.jumpTo(targetY);
      return;
    }
    _horizontalScroll.animateTo(
      targetX,
      duration: _cameraDuration,
      curve: Curves.easeOutCubic,
    );
    _verticalScroll.animateTo(
      targetY,
      duration: _cameraDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _applyZoom(double requested) {
    final double oldZoom = _controller.zoom;
    final bool canAnchor =
        _horizontalScroll.hasClients && _verticalScroll.hasClients;
    if (!_zoomAnchorPending && canAnchor) {
      final ScrollPosition horizontal = _horizontalScroll.position;
      final ScrollPosition vertical = _verticalScroll.position;
      final double horizontalContent = _contentCenterAtOffset(
        horizontal,
        horizontal.pixels + horizontal.viewportDimension / 2,
      );
      final double verticalContent = _contentCenterAtOffset(
        vertical,
        vertical.pixels + vertical.viewportDimension / 2,
      );
      _zoomFocusPanelX = (horizontalContent - _horizontalPadding) / _builtZoom;
      _zoomFocusPanelY = verticalContent / _builtZoom;
    }
    final double applied = _controller.setZoom(requested);
    if (applied == oldZoom) {
      return;
    }
    if (!canAnchor) {
      _builtZoom = applied;
      _zoomAnchorPending = false;
      _zoomFocusPanelX = null;
      _zoomFocusPanelY = null;
      return;
    }
    if (_zoomAnchorPending) {
      return;
    }
    _zoomAnchorPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final double? panelX = _zoomFocusPanelX;
      final double? panelY = _zoomFocusPanelY;
      _zoomAnchorPending = false;
      _zoomFocusPanelX = null;
      _zoomFocusPanelY = null;
      if (!mounted ||
          !_horizontalScroll.hasClients ||
          !_verticalScroll.hasClients) {
        if (mounted) {
          _builtZoom = _controller.zoom;
        }
        return;
      }
      final double zoom = _controller.zoom;
      _builtZoom = zoom;
      if (panelX == null || panelY == null) {
        return;
      }
      final double targetX = _centeredOffset(
        position: _horizontalScroll.position,
        contentCenter: _horizontalPadding + panelX * zoom,
      );
      final double targetY = _centeredOffset(
        position: _verticalScroll.position,
        contentCenter: panelY * zoom,
      );
      _horizontalScroll.jumpTo(targetX);
      _verticalScroll.jumpTo(targetY);
    });
  }

  void _handlePointerDown(PointerDownEvent event) {
    _activePointers[event.pointer] = event.localPosition;
    if (_activePointers.length == 2) {
      _beginPinch();
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (!_activePointers.containsKey(event.pointer)) {
      return;
    }
    _activePointers[event.pointer] = event.localPosition;
    if (_activePointers.length < 2) {
      return;
    }
    final double? startDistance = _pinchStartDistance;
    final double? startZoom = _pinchStartZoom;
    if (startDistance == null || startZoom == null || startDistance <= 0) {
      return;
    }
    final List<Offset> points = _activePointers.values
        .take(2)
        .toList(growable: false);
    final double distance = (points[0] - points[1]).distance;
    if (distance <= 0) {
      return;
    }
    _applyZoom(startZoom * (distance / startDistance));
  }

  void _handlePointerEnd(int pointer) {
    _activePointers.remove(pointer);
    _pinchStartDistance = null;
    _pinchStartZoom = null;
    if (_activePointers.length >= 2) {
      _beginPinch();
    }
  }

  void _beginPinch() {
    final List<Offset> points = _activePointers.values
        .take(2)
        .toList(growable: false);
    _pinchStartDistance = (points[0] - points[1]).distance;
    _pinchStartZoom = _controller.zoom;
  }

  Widget _buildAccessibleList({
    required BuildContext context,
    required FamilyTree tree,
    required PersonId? centerId,
    required KinshipDisplayLabel? Function(PersonId personId)? labelOf,
    required AppLocalizations localizations,
  }) {
    final List<Person> people = List<Person>.of(tree.people)
      ..sort(
        (Person first, Person second) =>
            first.id.value.compareTo(second.id.value),
      );
    return ListView.builder(
      key: const ValueKey<String>('tree-accessible-list'),
      padding: const EdgeInsets.all(12),
      itemCount: people.length,
      itemBuilder: (BuildContext context, int index) {
        final Person person = people[index];
        final KinshipDisplayLabel? label = labelOf?.call(person.id);
        final String? badge = label?.additionalBadge;
        final String relation = label == null
            ? ''
            : badge == null || badge.isEmpty
            ? label.primary
            : '${label.primary} $badge';
        final bool isCenter = person.id == centerId;
        return Semantics(
          button: true,
          selected: isCenter,
          label: <String>[
            person.displayName,
            if (relation.isNotEmpty) relation,
            if (_controller.layout.registry.isRepeated(person.id))
              localizations.treeSamePersonBadge,
          ].join(' — '),
          child: ListTile(
            leading: PersonAvatar(person: person, size: 40),
            title: Text(person.displayName),
            subtitle: relation.isEmpty ? null : Text(relation),
            selected: isCenter,
            onTap: () => _controller.selectCenter(person.id),
            trailing: widget.explanationPanelBuilder == null
                ? null
                : IconButton(
                    key: ValueKey<String>(
                      'tree-accessible-explain-${person.id.value}',
                    ),
                    tooltip: localizations.relationExplanationButtonFor(
                      person.displayName,
                    ),
                    onPressed: () => _controller.openExplanation(person.id),
                    icon: const Icon(Icons.help_outline_rounded),
                  ),
          ),
        );
      },
    );
  }

  bool _hasExplainTargets(PerspectiveSnapshot snapshot) {
    for (final PersonId personId in snapshot.targetIds) {
      if (personId != snapshot.centerId &&
          _controller.tree.hasPerson(personId)) {
        return true;
      }
    }
    return false;
  }

  Future<void> _openExplainTargets() async {
    final PerspectiveSnapshot? snapshot = _controller.snapshot;
    if (snapshot == null ||
        _controller.isPending ||
        !_hasExplainTargets(snapshot)) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (BuildContext sheetContext) =>
          ExplainTargetPicker(controller: _controller, snapshot: snapshot),
    );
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
    final AppDesignColors design = AppDesignColors.of(context);
    final TreeLayout layout = _controller.layout;
    final FamilyTree tree = _controller.tree;
    final PersonId? centerId = _controller.centerId;
    final Person? centerPerson = centerId == null
        ? null
        : tree.personById(centerId);
    final PerspectiveSnapshot? snapshot = _controller.snapshot;
    final RelationPathHighlight highlight = _controller.pathHighlight;
    final RelationExplanationViewData? explanationData =
        _buildExplanationData();
    final bool hasExplainTargets =
        snapshot != null && _hasExplainTargets(snapshot);
    final bool explainEnabled =
        widget.explanationPanelBuilder != null &&
        !_controller.isPending &&
        snapshot != null &&
        hasExplainTargets;
    final int zoomPercent = (_controller.zoom * 100).round();
    final String zoomText = localizations.treeZoomLevel(
      formatLocalizedDigits(
        zoomPercent,
        useArabicIndicDigits: localizations.localeName.startsWith('ar'),
      ),
    );
    final bool canGoBack =
        _controller.canGoBack || _controller.hasOpenExplanation;
    final bool hasOwner = _controller.canReturnToMe;
    final double detailOpacity = _detailOpacityForZoom(_controller.zoom);
    final Widget? explanationPanel;
    if (explanationData == null) {
      explanationPanel = null;
    } else {
      final TreeExplanationPanelBuilder builder =
          widget.explanationPanelBuilder!;
      final double screenHeight = MediaQuery.sizeOf(context).height;
      final double availableHeight = (screenHeight - 72).clamp(0.0, 10000.0);
      explanationPanel = Positioned(
        left: 12,
        right: 12,
        bottom: 56,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: availableHeight * 0.7,
            ),
            child: builder(context, explanationData),
          ),
        ),
      );
    }

    return AppPageShell(
      paintBackground: widget.paintBackground,
      body: PopScope(
        canPop: !canGoBack,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (didPop) {
            return;
          }
          _handleBack();
        },
        child: Stack(
          key: const ValueKey<String>('page-tree'),
          clipBehavior: Clip.none,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Stack(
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
                          if (widget.showTreeName) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              tree.name,
                              key: const ValueKey<String>('tree-active-name'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          if (centerPerson != null)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                localizations.treePerspectiveTitle(
                                  centerPerson.displayName,
                                ),
                                key: const ValueKey<String>(
                                  'tree-perspective-title',
                                ),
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
                                key: const ValueKey<String>(
                                  'tree-perspective-pending',
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: design.slate,
                                ),
                              ),
                            ),
                          if (widget.showDemoNotice) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              localizations.treeDemoNotice,
                              key: const ValueKey<String>('tree-demo-notice'),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: design.slate,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    PositionedDirectional(
                      top: 12,
                      end: 16,
                      child: PopupMenuButton<String>(
                        key: const ValueKey<String>('tree-options'),
                        tooltip: localizations.treeOptionsMenu,
                        icon: const Icon(Icons.more_vert_rounded),
                        onSelected: (String value) {
                          switch (value) {
                            case 'backup':
                              if (widget.onBackupTree != null) {
                                widget.onBackupTree!(context);
                              }
                              break;
                            case 'restore':
                              if (widget.onRestoreTree != null) {
                                widget.onRestoreTree!(context);
                              }
                              break;
                            case 'export':
                              if (widget.onExportTree != null) {
                                widget.onExportTree!(context);
                              }
                              break;
                            case 'delete':
                              if (widget.onDeleteTree != null) {
                                widget.onDeleteTree!(context);
                              }
                              break;
                          }
                        },
                        itemBuilder: (BuildContext context) =>
                            <PopupMenuEntry<String>>[
                              PopupMenuItem<String>(
                                key: const ValueKey<String>('tree-menu-backup'),
                                value: 'backup',
                                child: Text(localizations.treeMenuBackup),
                              ),
                              PopupMenuItem<String>(
                                key: const ValueKey<String>(
                                  'tree-menu-restore',
                                ),
                                value: 'restore',
                                child: Text(localizations.treeMenuRestore),
                              ),
                              PopupMenuItem<String>(
                                key: const ValueKey<String>('tree-menu-export'),
                                value: 'export',
                                child: Text(localizations.treeMenuExport),
                              ),
                              PopupMenuItem<String>(
                                key: const ValueKey<String>('tree-menu-delete'),
                                value: 'delete',
                                child: Text(localizations.treeMenuDelete),
                              ),
                            ],
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final double zoom = _controller.zoom;
                      final bool virtualize =
                          layout.nodes.length > _virtualizeThreshold;
                      final ScrollPosition? horizontalPosition =
                          _horizontalScroll.hasClients
                          ? _horizontalScroll.position
                          : null;
                      final double hPixels = horizontalPosition?.pixels ?? 0;
                      final double vPixels = _verticalScroll.hasClients
                          ? _verticalScroll.position.pixels
                          : 0;
                      _lastBuiltScrollX = hPixels;
                      _lastBuiltScrollY = vPixels;
                      Rect? visibleBounds;
                      if (virtualize) {
                        final double viewportHeight =
                            constraints.maxHeight.isFinite
                            ? constraints.maxHeight
                            : 0;
                        final bool horizontalReversed =
                            horizontalPosition != null
                            ? horizontalPosition.axisDirection ==
                                  AxisDirection.left
                            : Directionality.of(context) == TextDirection.rtl;
                        final double left;
                        final double right;
                        if (horizontalReversed) {
                          // RTL horizontal SingleChildScrollView places content from
                          // the right edge: offset 0 shows the right end of the canvas.
                          final double childWidth =
                              layout.canvasWidth * zoom +
                              2 * _horizontalPadding;
                          final double leftInChild =
                              childWidth - constraints.maxWidth - hPixels;
                          left = (leftInChild - _horizontalPadding) / zoom;
                          right =
                              (leftInChild -
                                  _horizontalPadding +
                                  constraints.maxWidth) /
                              zoom;
                        } else {
                          left = (hPixels - _horizontalPadding) / zoom;
                          right =
                              (hPixels -
                                  _horizontalPadding +
                                  constraints.maxWidth) /
                              zoom;
                        }
                        visibleBounds = Rect.fromLTRB(
                          left - _virtualizeOverscan,
                          (vPixels - _verticalTopPadding) / zoom -
                              _virtualizeOverscan,
                          right + _virtualizeOverscan,
                          (vPixels - _verticalTopPadding + viewportHeight) /
                                  zoom +
                              _virtualizeOverscan,
                        );
                      }
                      final KinshipLabelFormatter formatter =
                          KinshipLabelFormatter(localizations);
                      Map<PersonId, KinshipDisplayLabel>? labels;
                      if (snapshot != null) {
                        final Map<PersonId, KinshipDisplayLabel> formatted =
                            <PersonId, KinshipDisplayLabel>{};
                        if (visibleBounds == null) {
                          for (final Person person in tree.people) {
                            final KinshipResolution? resolution = snapshot
                                .resolutionFor(person.id);
                            if (resolution != null) {
                              formatted[person.id] = formatter.formatResolution(
                                resolution,
                                tree: tree,
                              );
                            }
                          }
                        } else {
                          for (final NodePosition node in layout.nodes) {
                            if (!_nodeInsideBounds(node, visibleBounds) ||
                                !_controller.visibility.isOccurrenceVisible(
                                  node.occurrenceId,
                                )) {
                              continue;
                            }
                            if (formatted.containsKey(node.personId)) {
                              continue;
                            }
                            final KinshipResolution? resolution = snapshot
                                .resolutionFor(node.personId);
                            if (resolution != null) {
                              formatted[node.personId] = formatter
                                  .formatResolution(resolution, tree: tree);
                            }
                          }
                        }
                        labels = formatted;
                      }
                      KinshipDisplayLabel? labelOf(PersonId personId) {
                        if (snapshot == null) {
                          return null;
                        }
                        final KinshipResolution? resolution = snapshot
                            .resolutionFor(personId);
                        return resolution == null
                            ? null
                            : formatter.formatResolution(
                                resolution,
                                tree: tree,
                              );
                      }

                      final Widget panel = SizedBox(
                        width: layout.canvasWidth,
                        height: layout.canvasHeight,
                        child: TreePanel(
                          key: const ValueKey<String>('tree-panel'),
                          tree: tree,
                          layout: layout,
                          visibleBounds: visibleBounds,
                          centerId: centerId,
                          labels: labels,
                          samePersonLabel: localizations.treeSamePersonBadge,
                          centerBadgeLabel: localizations.treeCenterBadge,
                          onNodeTap: _handleNodeTap,
                          highlightedPersonIds: highlight.personIds,
                          highlightedEdgeIds: highlight.edgeIds,
                          visibility: _controller.visibility,
                          collapsedPersonIds: _controller.collapsedPersonIds,
                          onToggleBranch: _handleBranchToggle,
                          collapseBranchLabel: localizations.treeCollapseBranch,
                          expandBranchLabel: localizations.treeExpandBranch,
                          collapsedBranchLabel:
                              localizations.treeCollapsedBranch,
                          detailOpacity: detailOpacity,
                        ),
                      );
                      final Widget zoomedPanel = SizedBox(
                        width: layout.canvasWidth * zoom,
                        height: layout.canvasHeight * zoom,
                        child: FittedBox(
                          fit: BoxFit.fill,
                          alignment: Alignment.topLeft,
                          child: panel,
                        ),
                      );
                      final Widget treeView = Listener(
                        behavior: HitTestBehavior.translucent,
                        onPointerDown: _handlePointerDown,
                        onPointerMove: _handlePointerMove,
                        onPointerUp: (PointerUpEvent event) {
                          _handlePointerEnd(event.pointer);
                        },
                        onPointerCancel: (PointerCancelEvent event) {
                          _handlePointerEnd(event.pointer);
                        },
                        child: SingleChildScrollView(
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
                            child: Padding(
                              // Let bottom cards scroll clear of the overlay toolbar.
                              padding: const EdgeInsets.only(bottom: 48),
                              child: zoomedPanel,
                            ),
                          ),
                        ),
                      );
                      final Color toolbarActive = design.toolbarActive;
                      final Color toolbarDisabled = design.toolbarDisabled;
                      final Widget toolbarRow = Row(
                        children: <Widget>[
                          if (widget.explanationPanelBuilder != null)
                            Tooltip(
                              message: localizations.relationExplanationButton,
                              child: Semantics(
                                button: true,
                                enabled: explainEnabled,
                                label: localizations.relationExplanationButton,
                                child: IconButton(
                                  key: const ValueKey<String>('tree-explain'),
                                  onPressed: explainEnabled
                                      ? _openExplainTargets
                                      : null,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 48,
                                    height: 48,
                                  ),
                                  visualDensity: VisualDensity.standard,
                                  iconSize: 20,
                                  color: toolbarActive,
                                  disabledColor: toolbarDisabled,
                                  icon: const Icon(Icons.hub_outlined),
                                ),
                              ),
                            ),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  IconButton(
                                    key: const ValueKey<String>('tree-back'),
                                    tooltip: localizations.treeBack,
                                    onPressed: canGoBack ? _handleBack : null,
                                    color: toolbarActive,
                                    disabledColor: toolbarDisabled,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 48,
                                      height: 48,
                                    ),
                                    visualDensity: VisualDensity.standard,
                                    iconSize: 20,
                                    icon: const Icon(Icons.arrow_back_rounded),
                                  ),
                                  IconButton(
                                    key: const ValueKey<String>(
                                      'tree-zoom-out',
                                    ),
                                    tooltip: localizations.treeZoomOut,
                                    onPressed: _controller.canZoomOut
                                        ? () => _applyZoom(
                                            _controller.zoom -
                                                _controller.zoomStep,
                                          )
                                        : null,
                                    color: toolbarActive,
                                    disabledColor: toolbarDisabled,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 48,
                                      height: 48,
                                    ),
                                    visualDensity: VisualDensity.standard,
                                    iconSize: 20,
                                    icon: const Icon(Icons.zoom_out_rounded),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Text(
                                      zoomText,
                                      key: const ValueKey<String>(
                                        'tree-zoom-level',
                                      ),
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(color: toolbarActive),
                                    ),
                                  ),
                                  IconButton(
                                    key: const ValueKey<String>('tree-zoom-in'),
                                    tooltip: localizations.treeZoomIn,
                                    onPressed: _controller.canZoomIn
                                        ? () => _applyZoom(
                                            _controller.zoom +
                                                _controller.zoomStep,
                                          )
                                        : null,
                                    color: toolbarActive,
                                    disabledColor: toolbarDisabled,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 48,
                                      height: 48,
                                    ),
                                    visualDensity: VisualDensity.standard,
                                    iconSize: 20,
                                    icon: const Icon(Icons.zoom_in_rounded),
                                  ),
                                  IconButton(
                                    key: const ValueKey<String>(
                                      'tree-accessible-list-toggle',
                                    ),
                                    tooltip: _accessibleList
                                        ? localizations.treeCanvasView
                                        : localizations.treeAccessibleListView,
                                    onPressed: () {
                                      setState(
                                        () =>
                                            _accessibleList = !_accessibleList,
                                      );
                                    },
                                    color: toolbarActive,
                                    disabledColor: toolbarDisabled,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 48,
                                      height: 48,
                                    ),
                                    visualDensity: VisualDensity.standard,
                                    iconSize: 20,
                                    icon: Icon(
                                      _accessibleList
                                          ? Icons.account_tree_rounded
                                          : Icons.list_rounded,
                                    ),
                                  ),
                                  TextButton.icon(
                                    key: const ValueKey<String>(
                                      'tree-return-to-me',
                                    ),
                                    onPressed: hasOwner
                                        ? _handleReturnToMe
                                        : null,
                                    style: TextButton.styleFrom(
                                      foregroundColor: toolbarActive,
                                      disabledForegroundColor: toolbarDisabled,
                                      minimumSize: const Size(0, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      visualDensity: VisualDensity.standard,
                                      tapTargetSize:
                                          MaterialTapTargetSize.padded,
                                    ),
                                    icon: const Icon(
                                      Icons.person_pin_circle_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      hasOwner
                                          ? localizations.treeReturnToMe
                                          : localizations.treeSetMyCard,
                                    ),
                                  ),
                                  if (widget.onAddRelative != null)
                                    TextButton.icon(
                                      key: const ValueKey<String>(
                                        'tree-add-relative',
                                      ),
                                      onPressed: () => widget.onAddRelative!(
                                        context,
                                        centerId,
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: toolbarActive,
                                        disabledForegroundColor:
                                            toolbarDisabled,
                                        minimumSize: const Size(0, 48),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        visualDensity: VisualDensity.standard,
                                        tapTargetSize:
                                            MaterialTapTargetSize.padded,
                                      ),
                                      icon: const Icon(
                                        Icons.person_add_alt_1_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        centerId == null
                                            ? localizations.addFirstPersonButton
                                            : localizations.addRelativeButton,
                                      ),
                                    ),
                                  if (widget.onOpenPersonProfile != null &&
                                      centerPerson != null)
                                    TextButton.icon(
                                      key: const ValueKey<String>(
                                        'tree-open-profile',
                                      ),
                                      onPressed: () =>
                                          widget.onOpenPersonProfile!(
                                            context,
                                            centerPerson.id,
                                          ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: toolbarActive,
                                        disabledForegroundColor:
                                            toolbarDisabled,
                                        minimumSize: const Size(0, 48),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        visualDensity: VisualDensity.standard,
                                        tapTargetSize:
                                            MaterialTapTargetSize.padded,
                                      ),
                                      icon: const Icon(
                                        Icons.account_circle_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        localizations.treePersonProfile(
                                          centerPerson.displayName,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                      final Widget toolbar = DecoratedBox(
                        key: const ValueKey<String>('tree-toolbar'),
                        decoration: ShapeDecoration(
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: design.cardBorder,
                              width: 2,
                            ),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[design.surface, design.slateTint],
                          ),
                          shadows: <BoxShadow>[
                            BoxShadow(
                              color: design.cardShadowSoft,
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          elevation: 0,
                          surfaceTintColor: Colors.transparent,
                          shape: const StadiumBorder(side: BorderSide.none),
                          clipBehavior: Clip.antiAlias,
                          child: toolbarRow,
                        ),
                      );
                      final Widget mainView = _accessibleList
                          ? _buildAccessibleList(
                              context: context,
                              tree: tree,
                              centerId: centerId,
                              labelOf: labelOf,
                              localizations: localizations,
                            )
                          : treeView;
                      // The tree view stays at the same element slot whether or not
                      // the explanation panel is open so scroll offsets never reset.
                      // The 48px toolbar overlays the bottom edge of the viewport
                      // (the vertical scroll keeps clearance for its cards).
                      return Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Positioned.fill(child: mainView),
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 0,
                            child: toolbar,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            ?explanationPanel,
          ],
        ),
      ),
    );
  }
}

bool _nodeInsideBounds(NodePosition node, Rect bounds) {
  final LayoutRect rect = node.bounds;
  return rect.left <= bounds.right &&
      rect.right >= bounds.left &&
      rect.top <= bounds.bottom &&
      rect.bottom >= bounds.top;
}

double _detailOpacityForZoom(double zoom) {
  const double fadeStart = 1.0;
  const double fadedZoom = 0.5;
  const double minimumOpacity = 0.4;
  if (zoom >= fadeStart) {
    return 1.0;
  }
  if (zoom <= fadedZoom) {
    return minimumOpacity;
  }
  final double progress = (zoom - fadedZoom) / (fadeStart - fadedZoom);
  return minimumOpacity + (1.0 - minimumOpacity) * progress;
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

double _contentCenterAtOffset(ScrollPosition position, double offset) {
  final double extent = position.maxScrollExtent + position.viewportDimension;
  final double value = switch (position.axisDirection) {
    AxisDirection.right || AxisDirection.down => offset,
    AxisDirection.left || AxisDirection.up => extent - offset,
  };
  return value;
}
