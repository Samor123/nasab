// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/data/backup/backup_serializer.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import 'perf_tree_generator.dart';

/// Performance harness phase flag.
///
/// `PERF_AUTO=false` only loads the 10k tree and reports first frame / warm
/// resume timings for P01. The default runs the automated P02 interaction
/// script after the first frame.
const bool _runAutomation = bool.fromEnvironment(
  'PERF_AUTO',
  defaultValue: true,
);

const bool _forceSeed = bool.fromEnvironment('PERF_SEED', defaultValue: false);

const double _frameBudgetMs = 1000 / 60;

Future<void> main() async {
  final Stopwatch processWatch = Stopwatch()..start();
  final DateTime startWall = DateTime.now();
  WidgetsFlutterBinding.ensureInitialized();
  final Directory directory = await getApplicationDocumentsDirectory();
  final File file = File(p.join(directory.path, 'nasab_perf_10k.v1.json'));
  const BackupSerializer serializer = BackupSerializer();

  if (_forceSeed || !await file.exists()) {
    final PerfTreeFixture fixture = PerfTreeFixture.generate();
    final String encoded = jsonEncode(serializer.serializeTree(fixture.tree));
    await file.writeAsString(encoded, flush: true);
    print(
      'PERF_SEEDED persons=${fixture.personCount} '
      'links=${fixture.tree.parentLinks.length} '
      'unions=${fixture.unionCount} cousinUnions=${fixture.cousinUnionCount} '
      'photos=${fixture.photoCount} bytes=${encoded.length} '
      'seed=${fixture.seed} elapsedMs=${processWatch.elapsedMilliseconds}',
    );
    runApp(const _SeedDoneApp());
    return;
  }

  final Stopwatch loadWatch = Stopwatch()..start();
  final String encoded = await file.readAsString();
  final int readMs = loadWatch.elapsedMilliseconds;
  final FamilyTree tree = serializer.deserializeTree(
    jsonDecode(encoded) as Map<String, dynamic>,
  );
  final int loadMs = loadWatch.elapsedMilliseconds;
  // Start at the middle generation where the wide branches are densest, like
  // reopening a stored tree whose last center was inside the family.
  final PersonId initialCenter = tree.people[tree.people.length ~/ 2].id;
  final Stopwatch controllerWatch = Stopwatch()..start();
  final TreeController controller = TreeController(
    tree: tree,
    initialCenterId: initialCenter,
  );
  final int controllerMs = controllerWatch.elapsedMilliseconds;
  final TreeLayout layout = controller.layout;
  print(
    'PERF_LOAD persons=${tree.people.length} links=${tree.parentLinks.length} '
    'unions=${tree.unions.length} nodes=${layout.nodes.length} '
    'edges=${layout.edges.length} readMs=$readMs loadMs=$loadMs '
    'layoutMs=$controllerMs',
  );
  runApp(
    PerfApp(
      controller: controller,
      processWatch: processWatch,
      startWall: startWall,
    ),
  );
}

class _SeedDoneApp extends StatelessWidget {
  const _SeedDoneApp();

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xFF000000),
        child: Center(child: Text('PERF_SEEDED')),
      ),
    );
  }
}

class PerfApp extends StatelessWidget {
  const PerfApp({
    super.key,
    required this.controller,
    required this.processWatch,
    required this.startWall,
  });

  final TreeController controller;
  final Stopwatch processWatch;
  final DateTime startWall;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: PerfHome(
        controller: controller,
        processWatch: processWatch,
        startWall: startWall,
      ),
    );
  }
}

class _VisibleCard {
  _VisibleCard({required this.personId, required this.position});

  final PersonId personId;
  final Offset position;
}

class PerfHome extends StatefulWidget {
  const PerfHome({
    super.key,
    required this.controller,
    required this.processWatch,
    required this.startWall,
  });

  final TreeController controller;
  final Stopwatch processWatch;
  final DateTime startWall;

  @override
  State<PerfHome> createState() => _PerfHomeState();
}

class _PerfHomeState extends State<PerfHome> with WidgetsBindingObserver {
  AppLocalizations? _localizations;
  bool _readyLogged = false;
  bool _automationRunning = false;
  bool _warmResumePending = false;
  DateTime? _resumedAt;
  int _pointerId = 100;

  // Frame timing collection for the navigation phase.
  bool _collectFrames = false;
  final List<FrameTiming> _navigationFrames = <FrameTiming>[];
  bool _navigationDragActive = false;
  Offset _navigationPointer = Offset.zero;
  int _navigationPointerId = 0;
  int _navigationTicks = 0;
  Duration _navigationStamp = Duration.zero;
  Stopwatch _navigationWatch = Stopwatch();
  Completer<void>? _navigationDone;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    WidgetsBinding.instance.addPostFrameCallback(_onFirstFrame);
  }

  @override
  void dispose() {
    _navigationDone = null;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _readyLogged) {
      _resumedAt = DateTime.now();
      _warmResumePending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_warmResumePending || _resumedAt == null) {
          return;
        }
        _warmResumePending = false;
        final int ms = DateTime.now().difference(_resumedAt!).inMilliseconds;
        print(
          'PERF_WARM_RESUME_MS ms=$ms '
          'sinceMainMs=${DateTime.now().difference(widget.startWall).inMilliseconds}',
        );
      });
    }
  }

  void _onTimings(List<FrameTiming> timings) {
    if (_collectFrames) {
      _navigationFrames.addAll(timings);
    }
  }

  bool _secondFrameScheduled = false;

  void _onFirstFrame(Duration _) {
    if (_readyLogged || _secondFrameScheduled) {
      return;
    }
    _secondFrameScheduled = true;
    // TreeScreen performs the initial camera jump for large layouts in this
    // frame's post-frame callback; report ready on the following frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_readyLogged) {
        return;
      }
      _readyLogged = true;
      final int elapsed = widget.processWatch.elapsedMilliseconds;
      final int sinceWall = DateTime.now()
          .difference(widget.startWall)
          .inMilliseconds;
      final TreeLayout layout = widget.controller.layout;
      final List<_VisibleCard> cards = _visibleCards();
      final bool centerVisible = cards.any(
        (_VisibleCard c) => c.personId == widget.controller.centerId,
      );
      final int builtWidgets = _allElements()
          .where((Element e) => e.widget is TreePersonCard)
          .length;
      print(
        'PERF_FIRST_FRAME elapsedMs=$elapsed sinceWallMs=$sinceWall '
        'persons=${widget.controller.tree.people.length} '
        'nodes=${layout.nodes.length} edges=${layout.edges.length} '
        'builtCards=${cards.length} builtWidgets=$builtWidgets '
        'centerVisible=$centerVisible '
        'hasLabels=${widget.controller.snapshot != null} '
        'labelsOk=${_verifyVisibleLabels()}',
      );
      if (_runAutomation) {
        unawaited(_runP02());
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (BuildContext context) {
        _localizations = AppLocalizations.of(context);
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: TreeScreen(
              controller: widget.controller,
              tree: widget.controller.tree,
              showDemoNotice: false,
              showTreeName: true,
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Element inspection helpers
  // ---------------------------------------------------------------------

  Iterable<Element> _allElements() sync* {
    final Element? root = WidgetsBinding.instance.rootElement;
    if (root == null) {
      return;
    }
    final List<Element> stack = <Element>[root];
    while (stack.isNotEmpty) {
      final Element element = stack.removeLast();
      yield element;
      element.visitChildren((Element child) => stack.add(child));
    }
  }

  List<_VisibleCard> _visibleCards() {
    final List<_VisibleCard> cards = <_VisibleCard>[];
    final Size screen =
        WidgetsBinding.instance.platformDispatcher.views.first.physicalSize /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    final double bottomLimit = screen.height - 128;
    final double topLimit = 120;
    for (final Element element in _allElements()) {
      final Widget widget = element.widget;
      if (widget is! TreePersonCard) {
        continue;
      }
      final RenderObject? render = element.renderObject;
      if (render is! RenderBox || !render.hasSize || !render.attached) {
        continue;
      }
      final Offset center = render.localToGlobal(
        render.size.center(Offset.zero),
      );
      if (center.dy < topLimit || center.dy > bottomLimit) {
        continue;
      }
      if (center.dx < 4 || center.dx > screen.width - 4) {
        continue;
      }
      // Ensure the card is inside the visible tree viewport.
      final Element? viewport = _elementWithKey('tree-vertical-scroll');
      if (viewport != null) {
        final RenderObject? viewRender = viewport.renderObject;
        if (viewRender is RenderBox && viewRender.hasSize) {
          final Rect rect =
              viewRender.localToGlobal(Offset.zero) & viewRender.size;
          if (!rect.contains(center)) {
            continue;
          }
        }
      }
      cards.add(_VisibleCard(personId: widget.person.id, position: center));
    }
    cards.sort((a, b) {
      final int dy = a.position.dy.compareTo(b.position.dy);
      return dy != 0 ? dy : a.position.dx.compareTo(b.position.dx);
    });
    return cards;
  }

  Element? _elementWithKey(String keyValue) {
    final ValueKey<String> key = ValueKey<String>(keyValue);
    for (final Element element in _allElements()) {
      if (element.widget.key == key) {
        return element;
      }
    }
    return null;
  }

  bool _verifyVisibleLabels() {
    final AppLocalizations? localizations = _localizations;
    final TreeController controller = widget.controller;
    final snapshot = controller.snapshot;
    if (localizations == null || snapshot == null) {
      return false;
    }
    final KinshipLabelFormatter formatter = KinshipLabelFormatter(
      localizations,
    );
    final String centerBadge = localizations.treeCenterBadge;
    int relationTexts = 0;
    int mismatches = 0;
    for (final Element element in _allElements()) {
      final Widget widget = element.widget;
      if (widget is! Text) {
        continue;
      }
      final Key? key = widget.key;
      if (key is! ValueKey<String> ||
          !key.value.startsWith('tree-card-relation-')) {
        continue;
      }
      relationTexts++;
      final String occurrenceId = key.value.substring(
        'tree-card-relation-'.length,
      );
      final NodePosition? node = controller.layout.registry.occurrenceById(
        OccurrenceId(occurrenceId),
      );
      if (node == null) {
        mismatches++;
        continue;
      }
      String expected;
      if (node.personId == controller.centerId) {
        expected = centerBadge;
      } else {
        final resolution = snapshot.resolutionFor(node.personId);
        if (resolution == null) {
          mismatches++;
          continue;
        }
        final KinshipDisplayLabel label = formatter.formatResolution(
          resolution,
        );
        final String? badge = label.additionalBadge;
        expected = badge == null || badge.isEmpty
            ? label.primary
            : '${label.primary} $badge';
      }
      if ((widget.data ?? '') != expected) {
        mismatches++;
      }
    }
    return relationTexts > 0 && mismatches == 0;
  }

  // ---------------------------------------------------------------------
  // Pointer injection helpers (real hit testing and gesture arena)
  // ---------------------------------------------------------------------

  void _injectDown(Offset position, Duration timeStamp, int pointer) {
    final int viewId =
        WidgetsBinding.instance.platformDispatcher.implicitView?.viewId ?? 0;
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(
        viewId: viewId,
        pointer: pointer,
        position: position,
        timeStamp: timeStamp,
        kind: PointerDeviceKind.touch,
        device: 1,
      ),
    );
  }

  void _injectUp(Offset position, Duration timeStamp, int pointer) {
    final int viewId =
        WidgetsBinding.instance.platformDispatcher.implicitView?.viewId ?? 0;
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(
        viewId: viewId,
        pointer: pointer,
        position: position,
        timeStamp: timeStamp,
        kind: PointerDeviceKind.touch,
        device: 1,
      ),
    );
  }

  void _injectMove(
    Offset position,
    Offset delta,
    Duration timeStamp,
    int pointer,
  ) {
    final int viewId =
        WidgetsBinding.instance.platformDispatcher.implicitView?.viewId ?? 0;
    GestureBinding.instance.handlePointerEvent(
      PointerMoveEvent(
        viewId: viewId,
        pointer: pointer,
        position: position,
        delta: delta,
        timeStamp: timeStamp,
        kind: PointerDeviceKind.touch,
        device: 1,
      ),
    );
  }

  void _tapAt(Offset position) {
    final Duration stamp = Duration(
      microseconds: DateTime.now().microsecondsSinceEpoch,
    );
    final int pointer = _pointerId++;
    _injectDown(position, stamp, pointer);
    _injectUp(position, stamp + const Duration(milliseconds: 8), pointer);
  }

  Future<void> _nextFrame() {
    final Completer<void> completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    WidgetsBinding.instance.scheduleFrame();
    return completer.future;
  }

  // ---------------------------------------------------------------------
  // P02 script
  // ---------------------------------------------------------------------

  Future<void> _runP02() async {
    if (_automationRunning) {
      return;
    }
    _automationRunning = true;
    // Let the first frame settle.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) {
      return;
    }
    await _runTapLatency();
    if (!mounted) {
      return;
    }
    await _runRapidTaps();
    if (!mounted) {
      return;
    }
    await _runNavigationMinute();
    if (!mounted) {
      return;
    }
    print('PERF_DONE');
  }

  Future<void> _runTapLatency() async {
    final List<int> latencies = <int>[];
    final Set<String> centers = <String>{};
    int skipped = 0;
    int badFrames = 0;
    int wrongTargets = 0;
    for (int index = 0; index < 100; index++) {
      final List<_VisibleCard> cards = _visibleCards();
      if (cards.isEmpty) {
        skipped++;
        await Future<void>.delayed(const Duration(milliseconds: 32));
        continue;
      }
      // Pick a visible card that is not the current center.
      final PersonId currentCenter = widget.controller.centerId!;
      final List<_VisibleCard> candidates = cards
          .where((_VisibleCard c) => c.personId != currentCenter)
          .toList(growable: false);
      if (candidates.isEmpty) {
        skipped++;
        continue;
      }
      final _VisibleCard target = candidates[index % candidates.length];
      final PersonId wanted = target.personId;
      final DateTime tapStart = DateTime.now();
      _tapAt(target.position);
      final bool changed = widget.controller.centerId == wanted;
      if (!changed) {
        wrongTargets++;
        await Future<void>.delayed(const Duration(milliseconds: 32));
        continue;
      }
      await _nextFrame();
      final int elapsed = DateTime.now().difference(tapStart).inMilliseconds;
      final bool labelsOk = _verifyVisibleLabels();
      latencies.add(elapsed);
      centers.add(widget.controller.centerId!.value);
      if (!labelsOk) {
        badFrames++;
      }
      // Wait for the 220ms camera animation before picking the next target.
      await Future<void>.delayed(const Duration(milliseconds: 260));
    }
    final List<int> sorted = List<int>.of(latencies)..sort();
    final int under100 = latencies.where((int ms) => ms <= 100).length;
    final int p95 = sorted.isEmpty
        ? -1
        : sorted[((sorted.length * 95 + 99) ~/ 100) - 1];
    final int maxMs = sorted.isEmpty ? -1 : sorted.last;
    print(
      'PERF_P02_TAPS count=${latencies.length} under100ms=$under100 '
      'p95ms=$p95 maxMs=$maxMs badLabelFrames=$badFrames '
      'distinctCenters=${centers.length} skipped=$skipped '
      'wrongTargets=$wrongTargets',
    );
  }

  Future<void> _runRapidTaps() async {
    int taps = 0;
    for (int index = 0; index < 20; index++) {
      final List<_VisibleCard> cards = _visibleCards();
      if (cards.isEmpty) {
        break;
      }
      final PersonId currentCenter = widget.controller.centerId!;
      final List<_VisibleCard> candidates = cards
          .where((_VisibleCard c) => c.personId != currentCenter)
          .toList(growable: false);
      if (candidates.isEmpty) {
        break;
      }
      final _VisibleCard target = candidates[(index * 3) % candidates.length];
      _tapAt(target.position);
      taps++;
      await Future<void>.delayed(const Duration(milliseconds: 24));
    }
    // Verify final frame after the burst.
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await _nextFrame();
    final bool labelsOk = _verifyVisibleLabels();
    print(
      'PERF_P02_RAPID taps=$taps finalCenter=${widget.controller.centerId?.value} '
      'labelsOk=$labelsOk builtCards=${_visibleCards().length}',
    );
    // Let the last camera animation settle.
    await Future<void>.delayed(const Duration(milliseconds: 320));
  }

  void _onNavigationFrame(Duration _) {
    if (!_navigationDragActive) {
      return;
    }
    _navigationTicks++;
    final int ticks = _navigationTicks;
    // Oscillate the drag over a bounded area: 24 frames at 60 Hz (~0.4s) in
    // one direction, then reverse. One pointer move is injected per vsync so
    // the minute exercises the real frame pipeline.
    final int leg = ticks ~/ 24;
    final double dx = leg.isEven ? 8.0 : -8.0;
    final double dy = (ticks % 48) < 24 ? 1.5 : -1.5;
    final Offset delta = Offset(dx, dy);
    final Offset next = _navigationPointer + delta;
    _injectMove(
      next,
      delta,
      _navigationStamp +
          Duration(microseconds: _navigationWatch.elapsedMicroseconds),
      _navigationPointerId,
    );
    _navigationPointer = next;
    if (_navigationWatch.elapsedMilliseconds >= 60000) {
      _navigationDragActive = false;
      _injectUp(
        _navigationPointer,
        _navigationStamp +
            Duration(microseconds: _navigationWatch.elapsedMicroseconds),
        _navigationPointerId,
      );
      final Completer<void>? done = _navigationDone;
      _navigationDone = null;
      if (done != null && !done.isCompleted) {
        done.complete();
      }
      return;
    }
    WidgetsBinding.instance.scheduleFrame();
    WidgetsBinding.instance.addPostFrameCallback(_onNavigationFrame);
  }

  Future<void> _runNavigationMinute() async {
    final Element? viewport = _elementWithKey('tree-horizontal-scroll');
    Rect area = const Rect.fromLTWH(20, 160, 360, 600);
    if (viewport != null) {
      final RenderObject? render = viewport.renderObject;
      if (render is RenderBox && render.hasSize) {
        area = render.localToGlobal(Offset.zero) & render.size;
      }
    }
    _navigationPointer = area.center;
    _navigationPointerId = _pointerId++;
    _navigationStamp = Duration(
      microseconds: DateTime.now().microsecondsSinceEpoch,
    );
    _navigationTicks = 0;
    _injectDown(_navigationPointer, _navigationStamp, _navigationPointerId);
    _navigationDragActive = true;
    _navigationFrames.clear();
    _collectFrames = true;
    _navigationWatch = Stopwatch()..start();
    final Completer<void> finished = Completer<void>();
    _navigationDone = finished;
    WidgetsBinding.instance.scheduleFrame();
    WidgetsBinding.instance.addPostFrameCallback(_onNavigationFrame);
    await finished.future;
    _navigationDragActive = false;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _collectFrames = false;
    final List<FrameTiming> frames = List<FrameTiming>.of(_navigationFrames);
    int jank = 0;
    int totalSpanJank = 0;
    int buildJank = 0;
    int rasterJank = 0;
    double sumBuild = 0;
    double sumRaster = 0;
    double sumTotal = 0;
    int overBudget = 0;
    for (final FrameTiming frame in frames) {
      final double build = frame.buildDuration.inMicroseconds / 1000.0;
      final double raster = frame.rasterDuration.inMicroseconds / 1000.0;
      final double total = frame.totalSpan.inMicroseconds / 1000.0;
      sumBuild += build;
      sumRaster += raster;
      sumTotal += total;
      if (build > _frameBudgetMs) {
        buildJank++;
      }
      if (raster > _frameBudgetMs) {
        rasterJank++;
      }
      final bool slow = build > _frameBudgetMs || raster > _frameBudgetMs;
      if (slow) {
        jank++;
      }
      if (total > _frameBudgetMs) {
        totalSpanJank++;
      }
      if (total <= _frameBudgetMs) {
        overBudget++;
      }
    }
    final int count = frames.length;
    final double withinPercent = count == 0 ? 0 : (overBudget * 100.0 / count);
    print(
      'PERF_P02_NAV frames=$count withinBudget=$overBudget '
      'withinPercent=${withinPercent.toStringAsFixed(2)} '
      'jank=$jank buildJank=$buildJank rasterJank=$rasterJank '
      'totalSpanJank=$totalSpanJank '
      'avgBuildMs=${count == 0 ? 0 : (sumBuild / count).toStringAsFixed(2)} '
      'avgRasterMs=${count == 0 ? 0 : (sumRaster / count).toStringAsFixed(2)} '
      'avgTotalMs=${count == 0 ? 0 : (sumTotal / count).toStringAsFixed(2)} '
      'dragActive=$_navigationDragActive',
    );
  }
}
