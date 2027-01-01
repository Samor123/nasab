import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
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
import '../navigation/camera_controller.dart';
import '../state/tree_controller.dart';
import '../../../shared/widgets/person_avatar.dart';
import '../widgets/explain_target_picker.dart';
import '../widgets/tree_panel.dart';
import '../widgets/tree_search_sheet.dart';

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
/// layout immediately recomputes its proximity ordering around the tapped
/// occurrence anchor (decision 0045), and the camera scrolls that occurrence
/// to the viewport center. Each non-center card also has a separate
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

class _TreeScreenState extends State<TreeScreen>
    with SingleTickerProviderStateMixin {
  static const double _horizontalPadding = 12;
  static const double _verticalTopPadding = 8;
  static const double _toolbarReserve = 56;
  static const Duration _cameraDuration = Duration(milliseconds: 220);

  /// Layouts with more occurrences than this build only the visible window.
  static const int _virtualizeThreshold = 160;

  /// Extra viewport-space margin kept built around the viewport while
  /// scrolling. It is converted to layout units by dividing by the built zoom,
  /// so the margin stays 360 logical screen pixels at every zoom level.
  static const double _virtualizeOverscan = 360;

  /// Rebuild the virtualized window after this many logical screen pixels of
  /// scroll, well inside [_virtualizeOverscan].
  static const double _rebuildScrollThreshold = 300;

  late TreeController _controller;
  late bool _ownsController;
  late final ScrollController _horizontalScroll;
  late final ScrollController _verticalScroll;
  late final Ticker _flingTicker;
  late TreeLayout _lastObservedLayout;
  PersonId? _lastObservedCenterId;
  bool _lastHadExplanation = false;
  bool _suppressAutoCenter = false;
  bool _initialFitDone = false;
  bool _recenterScheduled = false;
  double _lastBuiltScrollX = 0;
  double _lastBuiltScrollY = 0;
  bool _horizontalInitialized = false;
  bool _verticalInitialized = false;
  bool _multiTouchGesture = false;

  final Map<int, Offset> _activePointers = <int, Offset>{};
  double? _pinchStartDistance;
  double? _pinchStartZoom;
  Offset? _pinchPanelPoint;

  FrictionSimulation? _horizontalFling;
  FrictionSimulation? _verticalFling;
  Duration _flingElapsedOffset = Duration.zero;
  bool _flingFirstTick = true;
  bool _flingActive = false;
  double _builtZoom = 1.0;
  bool _accessibleList = false;

  double _viewportWidth = 0;
  double _viewportHeight = 0;
  double _panelLeft = 0;
  double _panelTop = 0;
  double _contentWidth = 0;

  PersonId? _searchHighlightId;
  String? _searchAnnouncement;
  LayoutDirection? _appliedDirection;
  bool _directionUpdatePending = false;
  bool _scheduleInitialFitPending = false;

  @override
  void initState() {
    super.initState();
    _horizontalScroll = ScrollController()..addListener(_handleScroll);
    _verticalScroll = ScrollController()..addListener(_handleScroll);
    _flingTicker = createTicker(_handleFlingTick);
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
    _scheduleInitialFit();
  }

  void _scheduleInitialFit() {
    if (_scheduleInitialFitPending || _initialFitDone) {
      return;
    }
    _scheduleInitialFitPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduleInitialFitPending = false;
      if (!mounted || _initialFitDone || _directionUpdatePending) {
        return;
      }
      _performInitialFit();
    });
  }

  void _performInitialFit() {
    if (_initialFitDone) {
      return;
    }
    if (_controller.hasExplicitInitialZoom) {
      _initialFitDone = true;
      return;
    }
    if (_controller.centerId == null || _controller.layout.nodes.isEmpty) {
      return;
    }
    _initialFitDone = true;
    _fitCore(animate: false);
  }

  void _attachController(TreeController controller, {required bool owned}) {
    _controller = controller;
    _ownsController = owned;
    _searchHighlightId = null;
    _searchAnnouncement = null;
    _directionUpdatePending = false;
    final LayoutDirection? direction = _appliedDirection;
    if (direction != null && _controller.direction != direction) {
      _controller.updateDirection(direction, notify: false);
    }
    _lastObservedLayout = _controller.layout;
    _lastObservedCenterId = _controller.centerId;
    _lastHadExplanation = _controller.hasOpenExplanation;
    _builtZoom = _controller.zoom;
    _recenterScheduled = false;
    _initialFitDone = false;
    _horizontalInitialized = false;
    _verticalInitialized = false;
    _controller.addListener(_onControllerChanged);
  }

  void _detachController() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final LayoutDirection direction =
        Directionality.of(context) == TextDirection.rtl
        ? LayoutDirection.rtl
        : LayoutDirection.ltr;
    if (_appliedDirection == null) {
      // Resolve the reading direction before the first frame so an English
      // tree is never painted mirrored for one frame. Silently notify=false
      // because no other listener has been attached yet and this runs mid-build.
      _appliedDirection = direction;
      if (_controller.direction != direction) {
        _controller.updateDirection(direction, notify: false);
        _lastObservedLayout = _controller.layout;
        _builtZoom = _controller.zoom;
      }
      _directionUpdatePending = false;
      return;
    }
    if (_appliedDirection != direction) {
      _appliedDirection = direction;
      _directionUpdatePending = true;
      // Later direction changes depend on the inherited locale; update after
      // the build phase so ancestor listeners are never notified mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _appliedDirection != direction) {
          return;
        }
        _directionUpdatePending = false;
        _controller.updateDirection(direction);
        _performInitialFit();
      });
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
      _scheduleInitialFit();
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
    final TreeLayout nextLayout = _controller.layout;
    final bool layoutChanged = !identical(nextLayout, _lastObservedLayout);
    _lastObservedLayout = nextLayout;
    final PersonId? nextCenter = _controller.centerId;
    final bool centerChanged = nextCenter != _lastObservedCenterId;
    _lastObservedCenterId = nextCenter;
    final bool explanationOpened =
        _controller.hasOpenExplanation && !_lastHadExplanation;
    _lastHadExplanation = _controller.hasOpenExplanation;
    if (_searchHighlightId != null && (centerChanged || explanationOpened)) {
      _searchHighlightId = null;
      _searchAnnouncement = null;
    }
    if (_accessibleList && centerChanged) {
      // keep accessible list selection in sync
    }
    _builtZoom = _controller.zoom;
    if (mounted) {
      setState(() {});
    }
    if (!_initialFitDone) {
      if (nextCenter != null && nextLayout.nodes.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          _performInitialFit();
        });
      }
      return;
    }
    if (layoutChanged || (centerChanged && !_suppressAutoCenter)) {
      _scheduleRecenterOnCenter();
    }
  }

  @override
  void dispose() {
    _stopFling();
    _flingTicker.dispose();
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
    if ((x - _lastBuiltScrollX).abs() < _rebuildScrollThreshold &&
        (y - _lastBuiltScrollY).abs() < _rebuildScrollThreshold) {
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
    if (_multiTouchGesture) {
      return;
    }
    _clearSearchHighlight();
    _runSuppressed(
      () => _controller.selectCenter(
        node.personId,
        occurrenceId: node.occurrenceId,
      ),
    );
    _scheduleRecenterOnCenter();
  }

  void _handleBranchToggle(NodePosition node) {
    if (_multiTouchGesture) {
      return;
    }
    _clearSearchHighlight();
    _runSuppressed(() => _controller.toggleBranch(node.personId));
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
    _scheduleRecenterOnCenter();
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

  NodePosition? _visibleCenterOccurrence(PersonId personId) {
    final OccurrenceId? anchored = _controller.layout.centerOccurrenceId;
    if (anchored != null) {
      final NodePosition? occurrence = _controller.layout.registry
          .occurrenceById(anchored);
      if (occurrence != null &&
          occurrence.personId == personId &&
          _controller.visibility.isOccurrenceVisible(occurrence.occurrenceId)) {
        return occurrence;
      }
    }
    return _visiblePrimaryOccurrence(personId);
  }

  /// Schedules one camera move to the current center occurrence.
  ///
  /// The occurrence is always looked up again after the frame from the live
  /// layout, so a reflow or a collapse that hides the old center never reuses
  /// a stale node or occurrence identifier.
  void _scheduleRecenterOnCenter() {
    if (_recenterScheduled) {
      return;
    }
    _recenterScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recenterScheduled = false;
      if (!mounted) {
        return;
      }
      final PersonId? center = _controller.centerId;
      if (center == null) {
        return;
      }
      final NodePosition? occurrence = _visibleCenterOccurrence(center);
      if (occurrence == null) {
        return;
      }
      _moveCameraToOccurrence(occurrence, animate: _shouldAnimateCamera());
    });
  }

  ({
    double panelLeft,
    double panelTop,
    double contentWidth,
    double contentHeight,
  })
  _panelGeometry(double zoom) {
    final double canvasWidth = _controller.layout.canvasWidth;
    final double canvasHeight = _controller.layout.canvasHeight;
    final double zoomedWidth = canvasWidth * zoom;
    final double zoomedHeight = canvasHeight * zoom;
    final double viewportWidth = _viewportWidth;
    final double viewportHeight = _viewportHeight;
    // When the canvas is wider than the viewport, add half a viewport of
    // scroll slack on both sides so any tapped card can reach the viewport
    // center in RTL and LTR. The initial scroll offset (below) reproduces the
    // old leading-edge view with a 12px margin.
    final double horizontalPadding = zoomedWidth <= viewportWidth
        ? (viewportWidth - zoomedWidth) / 2
        : viewportWidth / 2;
    final double contentWidth = zoomedWidth <= viewportWidth
        ? viewportWidth
        : zoomedWidth + viewportWidth;
    final double availableHeight = math.max(
      0.0,
      viewportHeight - _toolbarReserve,
    );
    final double panelTop;
    final double contentHeight;
    if (zoomedHeight + 16 <= availableHeight) {
      panelTop = (availableHeight - zoomedHeight) / 2;
      contentHeight = viewportHeight;
    } else {
      // Half a viewport of vertical slack on both sides lets any tapped or
      // reflowed center card reach the viewport center in both axes, matching
      // the horizontal centering slack below.
      panelTop = viewportHeight / 2;
      contentHeight = zoomedHeight + viewportHeight;
    }
    return (
      panelLeft: horizontalPadding,
      panelTop: panelTop,
      contentWidth: contentWidth,
      contentHeight: contentHeight,
    );
  }

  double _contentXAtLocal(
    ScrollPosition position,
    double localX,
    double contentWidth,
  ) {
    final double leftEdge = position.axisDirection == AxisDirection.left
        ? contentWidth - position.pixels - position.viewportDimension
        : position.pixels;
    return leftEdge + localX;
  }

  double _scrollOffsetForContent(
    ScrollPosition position,
    double contentCoord,
    double contentExtent,
    double anchorLocal,
  ) {
    final double maxExtent = math.max(
      0.0,
      contentExtent - position.viewportDimension,
    );
    final double target;
    if (position.axisDirection == AxisDirection.left ||
        position.axisDirection == AxisDirection.up) {
      target =
          contentExtent -
          position.viewportDimension -
          contentCoord +
          anchorLocal;
    } else {
      target = contentCoord - anchorLocal;
    }
    return target.clamp(0.0, maxExtent);
  }

  ({double x, double y}) _scrollTargetsForPanelPoint(
    double panelX,
    double panelY, {
    required double zoom,
    required double anchorLocalX,
    required double anchorLocalY,
  }) {
    final geometry = _panelGeometry(zoom);
    final double contentX = geometry.panelLeft + panelX * zoom;
    final double contentY = geometry.panelTop + panelY * zoom;
    return (
      x: _scrollOffsetForContent(
        _horizontalScroll.position,
        contentX,
        geometry.contentWidth,
        anchorLocalX,
      ),
      y: _scrollOffsetForContent(
        _verticalScroll.position,
        contentY,
        geometry.contentHeight,
        anchorLocalY,
      ),
    );
  }

  /// Corrects both scroll positions before the next build/paint so a zoom
  /// change is always rendered with a scroll offset computed for that same
  /// zoom. [ScrollPosition.correctPixels] avoids clamping the new extent to
  /// the previous smaller layout and updates the live scroll positions without
  /// producing an intermediate mismatched frame.
  void _correctScrollForPanelPoint(
    double panelX,
    double panelY, {
    required double zoom,
    required Offset anchorLocal,
  }) {
    if (!_horizontalScroll.hasClients || !_verticalScroll.hasClients) {
      return;
    }
    final geometry = _panelGeometry(zoom);
    final double contentX = geometry.panelLeft + panelX * zoom;
    final double contentY = geometry.panelTop + panelY * zoom;
    final double targetX = _scrollOffsetForContent(
      _horizontalScroll.position,
      contentX,
      geometry.contentWidth,
      anchorLocal.dx,
    );
    final double targetY = _scrollOffsetForContent(
      _verticalScroll.position,
      contentY,
      geometry.contentHeight,
      anchorLocal.dy,
    );
    _horizontalScroll.position.correctPixels(targetX);
    _verticalScroll.position.correctPixels(targetY);
  }

  void _scrollToPanelPoint(
    double panelX,
    double panelY, {
    required bool animate,
    bool fitArea = false,
  }) {
    if (!_horizontalScroll.hasClients || !_verticalScroll.hasClients) {
      return;
    }
    final double zoom = _builtZoom;
    final double anchorX = _viewportWidth / 2;
    final double anchorY = fitArea
        ? math.max(0.0, _viewportHeight - _toolbarReserve) / 2
        : _viewportHeight / 2;
    final ({double x, double y}) targets = _scrollTargetsForPanelPoint(
      panelX,
      panelY,
      zoom: zoom,
      anchorLocalX: anchorX,
      anchorLocalY: anchorY,
    );
    final bool unchanged =
        (targets.x - _horizontalScroll.position.pixels).abs() < 0.5 &&
        (targets.y - _verticalScroll.position.pixels).abs() < 0.5;
    if (!animate || unchanged) {
      _horizontalScroll.jumpTo(targets.x);
      _verticalScroll.jumpTo(targets.y);
      return;
    }
    _horizontalScroll.animateTo(
      targets.x,
      duration: _cameraDuration,
      curve: Curves.easeOutCubic,
    );
    _verticalScroll.animateTo(
      targets.y,
      duration: _cameraDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _moveCameraToOccurrence(NodePosition node, {required bool animate}) {
    if (!_horizontalScroll.hasClients || !_verticalScroll.hasClients) {
      return;
    }
    _scrollToPanelPoint(
      node.bounds.centerX,
      node.bounds.centerY,
      animate: animate,
    );
  }

  void _applyZoom(double requested, {Offset? focalLocal}) {
    _stopFling();
    final double oldZoom = _builtZoom;
    final bool canAnchor =
        _horizontalScroll.hasClients &&
        _verticalScroll.hasClients &&
        _viewportWidth > 0 &&
        _horizontalScroll.position.hasContentDimensions &&
        _verticalScroll.position.hasContentDimensions;
    Offset? panelPoint;
    Offset? anchorLocal;
    if (canAnchor) {
      final Offset local =
          focalLocal ?? Offset(_viewportWidth / 2, _viewportHeight / 2);
      final ScrollPosition horizontal = _horizontalScroll.position;
      final ScrollPosition vertical = _verticalScroll.position;
      final double contentX = _contentXAtLocal(
        horizontal,
        local.dx,
        _contentWidth,
      );
      final double contentY = vertical.pixels + local.dy;
      panelPoint = Offset(
        (contentX - _panelLeft) / oldZoom,
        (contentY - _panelTop) / oldZoom,
      );
      anchorLocal = local;
    }
    final double before = _controller.zoom;
    final double applied = _controller.setZoom(requested);
    _builtZoom = applied;
    if (!canAnchor || panelPoint == null || anchorLocal == null) {
      return;
    }
    _correctScrollForPanelPoint(
      panelPoint.dx,
      panelPoint.dy,
      zoom: applied,
      anchorLocal: anchorLocal,
    );
    if (applied == before && mounted) {
      setState(() {});
    }
  }

  void _handlePanStart(DragStartDetails details) {
    _stopFling();
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_activePointers.length >= 2 || _multiTouchGesture) {
      return;
    }
    _stopFling();
    final Offset delta = details.delta;
    if (_horizontalScroll.hasClients) {
      final ScrollPosition horizontal = _horizontalScroll.position;
      // RTL horizontal viewports have AxisDirection.left, so the same finger
      // delta must increase scroll pixels instead of decreasing them.
      final bool reversed =
          horizontal.axisDirection == AxisDirection.left ||
          horizontal.axisDirection == AxisDirection.up;
      final double signedDelta = reversed ? delta.dx : -delta.dx;
      final double target = (horizontal.pixels + signedDelta).clamp(
        horizontal.minScrollExtent,
        horizontal.maxScrollExtent,
      );
      if ((target - horizontal.pixels).abs() > 1e-6) {
        _horizontalScroll.jumpTo(target);
      }
    }
    if (_verticalScroll.hasClients) {
      final ScrollPosition vertical = _verticalScroll.position;
      final bool reversed =
          vertical.axisDirection == AxisDirection.up ||
          vertical.axisDirection == AxisDirection.left;
      final double signedDelta = reversed ? delta.dy : -delta.dy;
      final double target = (vertical.pixels + signedDelta).clamp(
        vertical.minScrollExtent,
        vertical.maxScrollExtent,
      );
      if ((target - vertical.pixels).abs() > 1e-6) {
        _verticalScroll.jumpTo(target);
      }
    }
  }

  void _handlePanEnd(DragEndDetails details) {
    if (_activePointers.length >= 2 || _multiTouchGesture) {
      return;
    }
    _startFling(details.velocity.pixelsPerSecond);
  }

  void _startFling(Offset fingerVelocity) {
    _stopFling();
    if (!_horizontalScroll.hasClients || !_verticalScroll.hasClients) {
      return;
    }
    final ScrollPosition horizontal = _horizontalScroll.position;
    final ScrollPosition vertical = _verticalScroll.position;
    final bool horizontalReversed =
        horizontal.axisDirection == AxisDirection.left ||
        horizontal.axisDirection == AxisDirection.up;
    final bool verticalReversed =
        vertical.axisDirection == AxisDirection.up ||
        vertical.axisDirection == AxisDirection.left;
    final double horizontalVelocity = horizontalReversed
        ? fingerVelocity.dx
        : -fingerVelocity.dx;
    final double verticalVelocity = verticalReversed
        ? fingerVelocity.dy
        : -fingerVelocity.dy;
    const double minFlingVelocity = 50;
    FrictionSimulation? horizontalFling;
    if (horizontalVelocity.abs() >= minFlingVelocity &&
        horizontal.maxScrollExtent > horizontal.minScrollExtent) {
      horizontalFling = FrictionSimulation(
        0.135,
        horizontal.pixels,
        horizontalVelocity,
      );
    }
    FrictionSimulation? verticalFling;
    if (verticalVelocity.abs() >= minFlingVelocity &&
        vertical.maxScrollExtent > vertical.minScrollExtent) {
      verticalFling = FrictionSimulation(
        0.135,
        vertical.pixels,
        verticalVelocity,
      );
    }
    if (horizontalFling == null && verticalFling == null) {
      return;
    }
    _horizontalFling = horizontalFling;
    _verticalFling = verticalFling;
    _flingElapsedOffset = Duration.zero;
    _flingFirstTick = true;
    _flingActive = true;
    _flingTicker.start();
  }

  void _handleFlingTick(Duration elapsed) {
    if (!_flingActive) {
      return;
    }
    if (!mounted ||
        !_horizontalScroll.hasClients ||
        !_verticalScroll.hasClients) {
      _stopFling();
      return;
    }
    Duration effectiveElapsed = elapsed + _flingElapsedOffset;
    if (_flingFirstTick) {
      _flingFirstTick = false;
      if (elapsed == Duration.zero) {
        const Duration firstFrame = Duration(microseconds: 16667);
        _flingElapsedOffset = firstFrame;
        effectiveElapsed = firstFrame;
      }
    }
    final double seconds = math.max(
      0.0,
      effectiveElapsed.inMicroseconds / Duration.microsecondsPerSecond,
    );
    final ScrollPosition horizontal = _horizontalScroll.position;
    final ScrollPosition vertical = _verticalScroll.position;
    final FrictionSimulation? horizontalFling = _horizontalFling;
    if (horizontalFling != null) {
      final double raw = horizontalFling.x(seconds);
      final double target = raw.clamp(
        horizontal.minScrollExtent,
        horizontal.maxScrollExtent,
      );
      if ((target - horizontal.pixels).abs() > 1e-6) {
        _horizontalScroll.jumpTo(target);
      }
      if (horizontalFling.isDone(seconds) || (raw - target).abs() > 1e-9) {
        _horizontalFling = null;
      }
    }
    final FrictionSimulation? verticalFling = _verticalFling;
    if (verticalFling != null) {
      final double raw = verticalFling.x(seconds);
      final double target = raw.clamp(
        vertical.minScrollExtent,
        vertical.maxScrollExtent,
      );
      if ((target - vertical.pixels).abs() > 1e-6) {
        _verticalScroll.jumpTo(target);
      }
      if (verticalFling.isDone(seconds) || (raw - target).abs() > 1e-9) {
        _verticalFling = null;
      }
    }
    if (_horizontalFling == null && _verticalFling == null) {
      _stopFling();
    }
  }

  void _stopFling() {
    if (_flingActive) {
      _flingTicker.stop();
      _flingActive = false;
    }
    _horizontalFling = null;
    _verticalFling = null;
    _flingElapsedOffset = Duration.zero;
    _flingFirstTick = true;
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointers.isEmpty) {
      _multiTouchGesture = false;
    }
    _stopFling();
    _activePointers[event.pointer] = event.localPosition;
    if (_activePointers.length >= 2) {
      _multiTouchGesture = true;
    }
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
    _stopFling();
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
    final Offset midpoint = (points[0] + points[1]) / 2;
    _applyPinchZoom(
      startZoom * (distance / startDistance),
      focalLocal: midpoint,
    );
  }

  void _handlePointerEnd(int pointer) {
    _activePointers.remove(pointer);
    _pinchStartDistance = null;
    _pinchStartZoom = null;
    if (_activePointers.length < 2) {
      _pinchPanelPoint = null;
    }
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
    _pinchPanelPoint = null;
    if (_horizontalScroll.hasClients &&
        _verticalScroll.hasClients &&
        _viewportWidth > 0) {
      final Offset midpoint = (points[0] + points[1]) / 2;
      final double contentX = _contentXAtLocal(
        _horizontalScroll.position,
        midpoint.dx,
        _contentWidth,
      );
      final double contentY = _verticalScroll.position.pixels + midpoint.dy;
      _pinchPanelPoint = Offset(
        (contentX - _panelLeft) / _builtZoom,
        (contentY - _panelTop) / _builtZoom,
      );
    }
  }

  void _applyPinchZoom(double requested, {required Offset focalLocal}) {
    final Offset? panelPoint = _pinchPanelPoint;
    if (panelPoint == null) {
      _applyZoom(requested, focalLocal: focalLocal);
      return;
    }
    final double before = _controller.zoom;
    final double applied = _controller.setZoom(requested);
    _builtZoom = applied;
    _correctScrollForPanelPoint(
      panelPoint.dx,
      panelPoint.dy,
      zoom: applied,
      anchorLocal: focalLocal,
    );
    if (applied == before && mounted) {
      setState(() {});
    }
  }

  void _fitAll({bool animate = true}) {
    if (_viewportWidth <= 0 || _viewportHeight <= 0) {
      return;
    }
    Rect? bounds;
    for (final NodePosition node in _controller.layout.nodes) {
      if (!_controller.visibility.isOccurrenceVisible(node.occurrenceId)) {
        continue;
      }
      final Rect card = Rect.fromLTRB(
        node.bounds.left,
        node.bounds.top,
        node.bounds.right,
        node.bounds.bottom,
      );
      bounds = bounds == null ? card : bounds.expandToInclude(card);
    }
    if (bounds == null) {
      return;
    }
    _applyFitBounds(bounds, animate: animate);
  }

  void _fitCore({bool animate = true}) {
    if (_viewportWidth <= 0 || _viewportHeight <= 0) {
      return;
    }
    final PersonId? center = _controller.centerId;
    if (center == null) {
      return;
    }
    final Set<PersonId> coreIds = <PersonId>{center};
    for (final union in _controller.tree.unions) {
      if (!union.preservesAffinityTitle) {
        continue;
      }
      if (union.personAId == center) {
        coreIds.add(union.personBId);
      } else if (union.personBId == center) {
        coreIds.add(union.personAId);
      }
    }
    for (final link in _controller.tree.parentLinks) {
      if (link.childId == center) {
        coreIds.add(link.parentId);
      }
      if (link.parentId == center) {
        coreIds.add(link.childId);
      }
    }
    Rect? bounds;
    for (final PersonId personId in coreIds) {
      final NodePosition? node =
          _controller.layout.primaryOccurrenceOf(personId) ??
          _firstVisibleOccurrence(personId);
      if (node == null) {
        continue;
      }
      final Rect card = Rect.fromLTRB(
        node.bounds.left,
        node.bounds.top,
        node.bounds.right,
        node.bounds.bottom,
      );
      bounds = bounds == null ? card : bounds.expandToInclude(card);
    }
    if (bounds == null) {
      return;
    }
    _applyFitBounds(bounds, animate: animate);
  }

  NodePosition? _firstVisibleOccurrence(PersonId personId) {
    final List<NodePosition> occurrences = _controller.layout.registry
        .occurrencesOf(personId);
    for (final NodePosition occurrence in occurrences) {
      if (_controller.visibility.isOccurrenceVisible(occurrence.occurrenceId)) {
        return occurrence;
      }
    }
    return null;
  }

  double _readableRibbonHeight(BuildContext context) {
    final double textHeight =
        MediaQuery.textScalerOf(context).scale(13) * 1.3 + 12;
    return math.max(48.0, textHeight);
  }

  void _applyFitBounds(Rect bounds, {required bool animate}) {
    final double availableWidth = math.max(1.0, _viewportWidth - 24);
    final double availableHeight = math.max(
      1.0,
      _viewportHeight - _toolbarReserve - 16,
    );
    double zoomForHeight(double height) => math
        .min(
          availableWidth / math.max(1.0, bounds.width),
          height / math.max(1.0, bounds.height),
        )
        .clamp(CameraController.minZoom, 1.0)
        .toDouble();
    final bool ribbonAlreadyVisible =
        _builtZoom < 0.75; // semantic overview threshold
    double zoom = zoomForHeight(availableHeight);
    if (!ribbonAlreadyVisible && zoom < 0.75) {
      zoom = zoomForHeight(
        math.max(1.0, availableHeight - _readableRibbonHeight(context)),
      );
    }
    _stopFling();
    final double before = _controller.zoom;
    final double applied = _controller.setZoom(zoom);
    _builtZoom = applied;
    if (!_horizontalScroll.hasClients || !_verticalScroll.hasClients) {
      return;
    }
    if (animate && _shouldAnimateCamera() && applied == before) {
      _scrollToPanelPoint(
        bounds.center.dx,
        bounds.center.dy,
        animate: true,
        fitArea: true,
      );
      return;
    }
    final double anchorX = _viewportWidth / 2;
    final double anchorY = math.max(0.0, _viewportHeight - _toolbarReserve) / 2;
    _correctScrollForPanelPoint(
      bounds.center.dx,
      bounds.center.dy,
      zoom: applied,
      anchorLocal: Offset(anchorX, anchorY),
    );
    if (mounted) {
      setState(() {});
    }
  }

  void _clearSearchHighlight() {
    if (_searchHighlightId == null && _searchAnnouncement == null) {
      return;
    }
    setState(() {
      _searchHighlightId = null;
      _searchAnnouncement = null;
    });
  }

  Future<void> _openSearch() async {
    _clearSearchHighlight();
    final AppLocalizations localizations = AppLocalizations.of(context);
    final KinshipLabelFormatter formatter = KinshipLabelFormatter(
      localizations,
    );
    final PersonId? center = _controller.centerId;
    String? relationLabelOf(PersonId personId) {
      if (personId == center) {
        return localizations.treeCenterBadge;
      }
      final resolution = _controller.snapshot?.resolutionFor(personId);
      if (resolution == null) {
        return null;
      }
      return formatter
          .formatResolution(resolution, tree: _controller.tree)
          .primary;
    }

    final PersonId? selected = await showTreeSearchSheet(
      context,
      tree: _controller.tree,
      relationLabelOf: relationLabelOf,
      revision: _controller,
    );
    if (!mounted) {
      return;
    }
    if (selected == null) {
      _clearSearchHighlight();
      return;
    }
    _selectSearchResult(selected);
  }

  void _selectSearchResult(PersonId personId) {
    if (_accessibleList) {
      setState(() => _accessibleList = false);
    }
    final List<PersonId> roots = _controller.collapsedPersonIds.toList()
      ..sort((PersonId a, PersonId b) => a.value.compareTo(b.value));
    for (final PersonId root in roots) {
      if (!_controller.visibility.isPersonVisible(personId)) {
        _controller.expandBranch(root);
      }
    }
    final String name =
        _controller.tree.personById(personId)?.displayName ?? '';
    final String announcement = AppLocalizations.of(context)
        .treeSearchMovedTo(name);
    setState(() {
      _searchHighlightId = personId;
      _searchAnnouncement = announcement;
    });
    final NodePosition? occurrence =
        _firstVisibleOccurrence(personId) ??
        _controller.layout.primaryOccurrenceOf(personId);
    if (occurrence != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final NodePosition? visible = _firstVisibleOccurrence(personId);
        if (visible != null) {
          _scrollToPanelPoint(
            visible.bounds.centerX,
            visible.bounds.centerY,
            animate: _shouldAnimateCamera(),
          );
        }
      });
    }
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
            trailing: widget.explanationPanelBuilder == null || isCenter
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
    _clearSearchHighlight();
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

  Widget _buildCollapseOverlay(
    BuildContext context, {
    required NodePosition node,
    required double zoom,
    required double panelLeft,
    required double panelTop,
    required double contentWidth,
    required bool rtl,
    required Duration duration,
    required AppLocalizations localizations,
    required AppDesignColors design,
  }) {
    final double cardLeft = panelLeft + node.bounds.left * zoom;
    final double cardWidth = node.bounds.width * zoom;
    final double cardBottom = panelTop + node.bounds.bottom * zoom;
    final double centerX = rtl ? cardLeft + 14 : cardLeft + cardWidth - 14;
    final double left = (centerX - 24).clamp(
      0.0,
      math.max(0.0, contentWidth - 48),
    );
    // 12px inside the card bottom edge and 36px into the row gap in screen
    // space; the target is never scaled by the canvas zoom so it stays 48dp.
    final double top = math.max(0.0, cardBottom - 12);
    final bool isCollapsed = _controller.collapsedPersonIds.contains(
      node.personId,
    );
    final bool isCenter = node.personId == _controller.centerId;
    final String name =
        _controller.tree.personById(node.personId)?.displayName ??
        node.personId.value;
    final String label = isCollapsed
        ? localizations.treeExpandBranchFor(name)
        : localizations.treeCollapseBranchFor(name);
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
        label: label,
        child: InkResponse(
          key: ValueKey<String>(
            'tree-card-collapse-${node.occurrenceId.value}',
          ),
          onTap: () => _handleBranchToggle(node),
          radius: 24,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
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
      ),
    );
  }

  void _handleReadableNameTap(PersonId personId) {
    if (!_controller.tree.hasPerson(personId)) {
      return;
    }
    _clearSearchHighlight();
    if (_controller.centerId != personId) {
      _runSuppressed(() => _controller.selectCenter(personId));
      _scheduleRecenterOnCenter();
    }
  }

  Widget _buildReadableNamesRibbon(
    BuildContext context, {
    required FamilyTree tree,
    required TreeLayout layout,
    required AppLocalizations localizations,
    required AppDesignColors design,
  }) {
    final List<Person> people = <Person>[];
    final Set<PersonId> seen = <PersonId>{};
    void add(PersonId personId) {
      if (!seen.add(personId)) {
        return;
      }
      final Person? person = tree.personById(personId);
      if (person != null) {
        people.add(person);
      }
    }

    final PersonId? center = _controller.centerId;
    if (center != null) {
      add(center);
    }
    for (final NodePosition node in layout.nodes) {
      if (_controller.visibility.isOccurrenceVisible(node.occurrenceId)) {
        add(node.personId);
      }
    }
    final double ribbonHeight = _readableRibbonHeight(context);
    return Material(
      key: const ValueKey<String>('tree-readable-names-ribbon'),
      color: design.surface,
      elevation: 2,
      child: SizedBox(
        height: ribbonHeight,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          itemCount: people.length,
          itemBuilder: (BuildContext context, int index) {
            final Person person = people[index];
            final bool isCenter = person.id == center;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Semantics(
                button: true,
                selected: isCenter,
                label: person.displayName,
                child: InkWell(
                  key: ValueKey<String>(
                    'tree-readable-name-${person.id.value}',
                  ),
                  onTap: () => _handleReadableNameTap(person.id),
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isCenter
                            ? design.treeCenterFill
                            : design.treeCardFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCenter
                              ? design.treeCenterBorder
                              : design.treeCardBorder,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        person.displayName,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isCenter ? Colors.white : design.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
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
    final int zoomPercent = (_builtZoom * 100).round();
    final String zoomText = localizations.treeZoomLevel(
      formatLocalizedDigits(
        zoomPercent,
        useArabicIndicDigits: localizations.localeName.startsWith('ar'),
      ),
    );
    final bool canGoBack =
        _controller.canGoBack || _controller.hasOpenExplanation;
    final bool hasOwner = _controller.canReturnToMe;
    final TreeSemanticZoomLevel semanticLevel = treeSemanticZoomLevelFor(
      _builtZoom,
    );
    final String semanticZoomLabel = switch (semanticLevel) {
      TreeSemanticZoomLevel.overview => localizations.treeZoomOverview,
      TreeSemanticZoomLevel.standard => localizations.treeZoomStandard,
      TreeSemanticZoomLevel.detail => localizations.treeZoomDetail,
    };
    final double maxHeaderHeight = math.min(
      320.0,
      math.max(80.0, MediaQuery.sizeOf(context).height * 0.4),
    );
    final double detailOpacity = semanticLevel == TreeSemanticZoomLevel.overview
        ? 0.9
        : 1.0;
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
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxHeaderHeight),
                      child: SingleChildScrollView(
                        key: const ValueKey<String>('tree-header-scroll'),
                        primary: false,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            16,
                            12,
                            16,
                            4,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 96,
                                ),
                                child: Text(
                                  localizations.treeShellTitle,
                                  key: const ValueKey<String>(
                                    'page-title-tree',
                                  ),
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                              if (widget.showTreeName) ...<Widget>[
                                const SizedBox(height: 2),
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 96,
                                  ),
                                  child: Text(
                                    tree.name,
                                    key: const ValueKey<String>(
                                      'tree-active-name',
                                    ),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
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
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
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
                              if (_searchAnnouncement != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Semantics(
                                    key: const ValueKey<String>(
                                      'tree-search-announcement',
                                    ),
                                    liveRegion: true,
                                    child: Text(
                                      _searchAnnouncement!,
                                      key: const ValueKey<String>(
                                        'tree-search-announcement-text',
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: design.slate,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                              if (widget.showDemoNotice) ...<Widget>[
                                const SizedBox(height: 4),
                                Text(
                                  localizations.treeDemoNotice,
                                  key: const ValueKey<String>(
                                    'tree-demo-notice',
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: design.slate,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(
                            key: const ValueKey<String>('tree-search-open'),
                            tooltip: localizations.treeSearchOpen,
                            onPressed: _openSearch,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            ),
                            visualDensity: VisualDensity.standard,
                            icon: const Icon(Icons.search_rounded),
                          ),
                          PopupMenuButton<String>(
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
                                    key: const ValueKey<String>(
                                      'tree-menu-backup',
                                    ),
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
                                    key: const ValueKey<String>(
                                      'tree-menu-export',
                                    ),
                                    value: 'export',
                                    child: Text(localizations.treeMenuExport),
                                  ),
                                  PopupMenuItem<String>(
                                    key: const ValueKey<String>(
                                      'tree-menu-delete',
                                    ),
                                    value: 'delete',
                                    child: Text(localizations.treeMenuDelete),
                                  ),
                                ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!_accessibleList &&
                    tree.people.isNotEmpty &&
                    _builtZoom < 0.75)
                  _buildReadableNamesRibbon(
                    context,
                    tree: tree,
                    layout: layout,
                    localizations: localizations,
                    design: design,
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      _viewportWidth = constraints.maxWidth.isFinite
                          ? constraints.maxWidth
                          : 0;
                      _viewportHeight = constraints.maxHeight.isFinite
                          ? constraints.maxHeight
                          : 0;
                      final double zoom = _builtZoom;
                      final ({
                        double panelLeft,
                        double panelTop,
                        double contentWidth,
                        double contentHeight,
                      })
                      geometry = _panelGeometry(zoom);
                      _panelLeft = geometry.panelLeft;
                      _panelTop = geometry.panelTop;
                      _contentWidth = geometry.contentWidth;
                      if (!_horizontalInitialized) {
                        _horizontalInitialized = true;
                        if (geometry.contentWidth > _viewportWidth) {
                          final double initialOffset =
                              (geometry.panelLeft - _horizontalPadding).clamp(
                                0.0,
                                geometry.contentWidth - _viewportWidth,
                              );
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted ||
                                !_horizontalScroll.hasClients ||
                                _builtZoom != zoom ||
                                _panelGeometry(zoom).contentWidth <=
                                    _viewportWidth) {
                              return;
                            }
                            final ScrollPosition position =
                                _horizontalScroll.position;
                            _horizontalScroll.jumpTo(
                              initialOffset.clamp(
                                0.0,
                                position.maxScrollExtent,
                              ),
                            );
                            if (mounted) {
                              setState(() {});
                            }
                          });
                        }
                      }
                      if (!_verticalInitialized) {
                        _verticalInitialized = true;
                        if (geometry.contentHeight > _viewportHeight) {
                          final double initialOffset =
                              (geometry.panelTop - _verticalTopPadding).clamp(
                                0.0,
                                geometry.contentHeight - _viewportHeight,
                              );
                          if (initialOffset > 0) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted ||
                                  !_verticalScroll.hasClients ||
                                  _builtZoom != zoom ||
                                  _panelGeometry(zoom).contentHeight <=
                                      _viewportHeight) {
                                return;
                              }
                              final ScrollPosition position =
                                  _verticalScroll.position;
                              _verticalScroll.jumpTo(
                                initialOffset.clamp(
                                  position.minScrollExtent,
                                  position.maxScrollExtent,
                                ),
                              );
                              if (mounted) {
                                setState(() {});
                              }
                            });
                          }
                        }
                      }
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
                        final bool horizontalReversed =
                            horizontalPosition != null
                            ? horizontalPosition.axisDirection ==
                                  AxisDirection.left
                            : Directionality.of(context) == TextDirection.rtl;
                        final double leftInChild = horizontalReversed
                            ? geometry.contentWidth - _viewportWidth - hPixels
                            : hPixels;
                        final double left =
                            (leftInChild - geometry.panelLeft) / zoom;
                        final double right =
                            (leftInChild +
                                _viewportWidth -
                                geometry.panelLeft) /
                            zoom;
                        final double top = (vPixels - geometry.panelTop) / zoom;
                        final double bottom =
                            (vPixels + _viewportHeight - geometry.panelTop) /
                            zoom;
                        final double overscan = _virtualizeOverscan / zoom;
                        visibleBounds = Rect.fromLTRB(
                          left - overscan,
                          top - overscan,
                          right + overscan,
                          bottom + overscan,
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
                          collapsedBranchLabel:
                              localizations.treeCollapsedBranch,
                          detailOpacity: detailOpacity,
                          semanticZoomLevel: semanticLevel,
                          searchHighlightedId: _searchHighlightId,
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
                      final MediaQueryData? layoutMedia = MediaQuery.maybeOf(
                        context,
                      );
                      final bool reduceMotion =
                          (layoutMedia?.disableAnimations ?? false) ||
                          (layoutMedia?.accessibleNavigation ?? false);
                      final Duration movementDuration =
                          reduceMotion || layout.nodes.length > 160
                          ? Duration.zero
                          : const Duration(milliseconds: 220);
                      final bool rtl =
                          Directionality.of(context) == TextDirection.rtl;
                      final collapseOverlays = <Widget>[
                        for (final NodePosition node in layout.nodes)
                          if (_controller.visibility.isOccurrenceVisible(
                                node.occurrenceId,
                              ) &&
                              _controller.visibility.hasChildren(
                                node.personId,
                              ) &&
                              (visibleBounds == null ||
                                  _nodeInsideBounds(node, visibleBounds)))
                            _buildCollapseOverlay(
                              context,
                              node: node,
                              zoom: zoom,
                              panelLeft: geometry.panelLeft,
                              panelTop: geometry.panelTop,
                              contentWidth: geometry.contentWidth,
                              rtl: rtl,
                              duration: movementDuration,
                              localizations: localizations,
                              design: design,
                            ),
                      ];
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
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onPanStart: _handlePanStart,
                          onPanUpdate: _handlePanUpdate,
                          onPanEnd: _handlePanEnd,
                          child: SingleChildScrollView(
                            key: const ValueKey<String>(
                              'tree-horizontal-scroll',
                            ),
                            controller: _horizontalScroll,
                            physics: const NeverScrollableScrollPhysics(),
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: geometry.contentWidth,
                              child: SingleChildScrollView(
                                key: const ValueKey<String>(
                                  'tree-vertical-scroll',
                                ),
                                controller: _verticalScroll,
                                physics: const NeverScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: geometry.contentHeight,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: <Widget>[
                                      Positioned(
                                        left: geometry.panelLeft,
                                        top: geometry.panelTop,
                                        width: layout.canvasWidth * zoom,
                                        height: layout.canvasHeight * zoom,
                                        child: zoomedPanel,
                                      ),
                                      ...collapseOverlays,
                                    ],
                                  ),
                                ),
                              ),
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
                          Tooltip(
                            message: localizations.treeFitAll,
                            child: Semantics(
                              button: true,
                              label: localizations.treeFitAll,
                              child: IconButton(
                                key: const ValueKey<String>('tree-fit-all'),
                                onPressed: () => _fitAll(animate: true),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 48,
                                  height: 48,
                                ),
                                visualDensity: VisualDensity.standard,
                                iconSize: 20,
                                color: toolbarActive,
                                disabledColor: toolbarDisabled,
                                icon: const Icon(Icons.fit_screen_rounded),
                              ),
                            ),
                          ),
                          Tooltip(
                            message: localizations.treeFitCore,
                            child: Semantics(
                              button: true,
                              label: localizations.treeFitCore,
                              child: IconButton(
                                key: const ValueKey<String>('tree-fit-core'),
                                onPressed: () => _fitCore(animate: true),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 48,
                                  height: 48,
                                ),
                                visualDensity: VisualDensity.standard,
                                iconSize: 20,
                                color: toolbarActive,
                                disabledColor: toolbarDisabled,
                                icon: const Icon(
                                  Icons.center_focus_strong_rounded,
                                ),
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
                                    onPressed: _controller.nextZoomOut() != null
                                        ? () => _applyZoom(
                                            _controller.nextZoomOut()!,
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
                                  Semantics(
                                    key: const ValueKey<String>(
                                      'tree-zoom-semantics',
                                    ),
                                    container: true,
                                    excludeSemantics: true,
                                    label: '$zoomText — $semanticZoomLabel',
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          Text(
                                            zoomText,
                                            key: const ValueKey<String>(
                                              'tree-zoom-level',
                                            ),
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  color: toolbarActive,
                                                ),
                                          ),
                                          Text(
                                            semanticZoomLabel,
                                            key: const ValueKey<String>(
                                              'tree-zoom-level-label',
                                            ),
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontSize: 10,
                                                  height: 1.05,
                                                  color: toolbarActive,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    key: const ValueKey<String>('tree-zoom-in'),
                                    tooltip: localizations.treeZoomIn,
                                    onPressed: _controller.nextZoomIn() != null
                                        ? () => _applyZoom(
                                            _controller.nextZoomIn()!,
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
