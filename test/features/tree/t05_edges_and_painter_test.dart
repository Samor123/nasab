import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/layout_fixtures.dart';
import '../../support/t05_layout_fixtures.dart';

double _pathLength(Path path) {
  double total = 0;
  for (final ui.PathMetric metric in path.computeMetrics()) {
    total += metric.length;
  }
  return total;
}

void main() {
  test(
    'rounded polyline shortens sharp corners, keeps bounds and straight lines',
    () {
      const List<LayoutPoint> straight = <LayoutPoint>[
        LayoutPoint(0, 0),
        LayoutPoint(20, 0),
      ];
      final Path straightPath = buildRoundedPolyline(straight, 8);
      expect(_pathLength(straightPath), closeTo(20, 1e-6));
      expect(straightPath.getBounds(), const Rect.fromLTRB(0, 0, 20, 0));

      const List<LayoutPoint> bent = <LayoutPoint>[
        LayoutPoint(0, 0),
        LayoutPoint(0, 10),
        LayoutPoint(10, 10),
        LayoutPoint(10, 20),
      ];
      final Path sharp = buildRoundedPolyline(bent, 0);
      final Path rounded = buildRoundedPolyline(bent, 8);
      expect(_pathLength(sharp), closeTo(30, 1e-6));
      expect(_pathLength(rounded), lessThan(_pathLength(sharp) - 0.1));
      expect(rounded.getBounds(), const Rect.fromLTRB(0, 0, 10, 20));
    },
  );

  test('dashed path follows bends as multiple subpaths', () {
    const List<LayoutPoint> bent = <LayoutPoint>[
      LayoutPoint(0, 0),
      LayoutPoint(0, 30),
      LayoutPoint(40, 30),
      LayoutPoint(40, 60),
    ];
    final Path rounded = buildRoundedPolyline(bent, 8);
    final Path dashed = buildDashedRoundedPath(
      rounded,
      dashLength: 7,
      gapLength: 5,
    );
    final int contours = dashed.computeMetrics().length;
    expect(contours, greaterThan(1));
    expect(_pathLength(dashed), lessThan(_pathLength(rounded)));
    expect(_pathLength(dashed), greaterThan(_pathLength(rounded) * 0.4));
  });

  test(
    'sibling bus lanes stay inside the row gap and routes avoid card interiors',
    () {
      final TreeLayout layout = TreeLayout.compute(ownerCoreScenarioTree());
      expect(layout.parentChildEdges, isNotEmpty);
      final Map<int, Set<double>> lanesByGap = <int, Set<double>>{};
      for (final ParentChildEdgeRoute route in layout.parentChildEdges) {
        final NodePosition parent = layout.registry.occurrenceById(
          route.parentOccurrenceId,
        )!;
        final NodePosition child = layout.registry.occurrenceById(
          route.childOccurrenceId,
        )!;
        expect(parent.generation, lessThan(child.generation));
        if (child.generation == parent.generation + 1) {
          final double gapTop = parent.bounds.bottom;
          final double gapBottom = child.bounds.top;
          // The route starts at the parent card/union midpoint and ends at the
          // child top edge; every intermediate bend/lane point sits in the gap.
          for (int i = 1; i < route.points.length; i++) {
            final LayoutPoint point = route.points[i];
            expect(point.y, greaterThanOrEqualTo(gapTop - 1e-6));
            expect(point.y, lessThanOrEqualTo(gapBottom + 1e-6));
          }
          if (route.points.length > 2) {
            lanesByGap
                .putIfAbsent(parent.generation, () => <double>{})
                .add(route.points[1].y);
          }
        }
      }
      expect(lanesByGap.values.expand((Set<double> s) => s), isNotEmpty);
    },
  );

  testWidgets('TreePanel passes explicit T05 painter geometry tokens', (
    WidgetTester tester,
  ) async {
    final tree = multiMarriageTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: TreePanel(
            tree: tree,
            layout: layout,
            centerId: PersonId('g1'),
            labels: null,
            samePersonLabel: 'same',
            centerBadgeLabel: 'center',
            onNodeTap: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final CustomPaint paint = tester.widget<CustomPaint>(
      find.byKey(const ValueKey<String>('tree-edges')),
    );
    final TreeEdgePainter painter = paint.painter! as TreeEdgePainter;
    expect(painter.strokeWidth, 2.0);
    expect(painter.unionStrokeWidth, 2.5);
    expect(painter.cornerRadius, 8.0);
    expect(painter.unionNodeRadius, 3.5);
    expect(painter.highlightStrokeWidth, 4.5);
    expect(painter.parentColor, const Color(0xFF014242));
    expect(painter.unionColor, const Color(0xFF4F3B00));
    expect(painter.nonLineageColor, const Color(0xFF475569));
    expect(painter.highlightColor, const Color(0xFF3730A3));
    expect(
      painter.shouldRepaint(
        TreeEdgePainter(
          edges: painter.edges,
          parentColor: painter.parentColor,
          unionColor: painter.unionColor,
          nonLineageColor: painter.nonLineageColor,
          unionStrokeWidth: 3.0,
        ),
      ),
      isTrue,
    );
    expect(
      painter.shouldRepaint(
        TreeEdgePainter(
          edges: painter.edges,
          parentColor: painter.parentColor,
          unionColor: painter.unionColor,
          nonLineageColor: painter.nonLineageColor,
          cornerRadius: 4.0,
        ),
      ),
      isTrue,
    );
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    expect(
      () =>
          painter.paint(canvas, Size(layout.canvasWidth, layout.canvasHeight)),
      returnsNormally,
    );
    recorder.endRecording();
    expect(tester.takeException(), isNull);
  });
}
