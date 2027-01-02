import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';

import '../../support/kinship_builders.dart';

Future<ByteData> _render(TreeEdgePainter painter, Size size) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  painter.paint(canvas, size);
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
  final ByteData? data = await image.toByteData(
    format: ui.ImageByteFormat.rawRgba,
  );
  return data!;
}

Color _pixel(ByteData data, int width, int x, int y) {
  final int offset = (y * width + x) * 4;
  return Color.fromARGB(
    data.getUint8(offset + 3),
    data.getUint8(offset),
    data.getUint8(offset + 1),
    data.getUint8(offset + 2),
  );
}

bool _nearColor(Color actual, Color expected, {double tolerance = 0.08}) =>
    (actual.r - expected.r).abs() <= tolerance &&
    (actual.g - expected.g).abs() <= tolerance &&
    (actual.b - expected.b).abs() <= tolerance &&
    actual.a > 0.5;

ParentChildEdgeRoute _parentRoute({
  required LayoutEdgeId id,
  required ParentLink parentLink,
  List<LayoutPoint> points = const <LayoutPoint>[
    LayoutPoint(20, 40),
    LayoutPoint(140, 40),
  ],
}) => ParentChildEdgeRoute(
  id: id,
  points: points,
  parentLink: parentLink,
  parentOccurrenceId: OccurrenceId('occ:parent'),
  childOccurrenceId: OccurrenceId('occ:child'),
);

void main() {
  const Size size = Size(160, 80);
  const Color parentColor = Color(0xFF014242);
  const Color nonLineageColor = Color(0xFF475569);
  const Color highlightColor = Color(0xFFB91C1C);
  const Color unionColor = Color(0xFF4F3B00);

  TreeEdgePainter painter(
    List<LayoutEdgeRoute> edges, {
    Set<LayoutEdgeId> highlighted = const <LayoutEdgeId>{},
  }) => TreeEdgePainter(
    edges: edges,
    parentColor: parentColor,
    unionColor: unionColor,
    nonLineageColor: nonLineageColor,
    highlightedEdgeIds: highlighted,
    highlightColor: highlightColor,
  );

  testWidgets(
    'identical solid and dashed routes both keep their own pattern visible',
    (WidgetTester tester) async {
      final ParentChildEdgeRoute foster = _parentRoute(
        id: LayoutEdgeId('a-foster'),
        parentLink: testLink(
          parentId: 'p',
          childId: 'c',
          role: ParentRole.father,
          type: ParentLinkType.foster,
        ),
      );
      final ParentChildEdgeRoute biological = _parentRoute(
        id: LayoutEdgeId('z-biological'),
        parentLink: testLink(
          parentId: 'p',
          childId: 'c',
          role: ParentRole.mother,
        ),
      );
      final ByteData data = (await tester.runAsync(
        () => _render(
          painter(<LayoutEdgeRoute>[foster, biological]),
          size,
        ),
      ))!;
      int parentPixels = 0;
      int dashedPixels = 0;
      for (int x = 25; x <= 135; x++) {
        final Color pixel = _pixel(data, 160, x, 40);
        if (_nearColor(pixel, parentColor)) {
          parentPixels++;
        }
        if (_nearColor(pixel, nonLineageColor)) {
          dashedPixels++;
        }
      }
      expect(parentPixels, greaterThan(5));
      expect(dashedPixels, greaterThan(5));
    },
  );

  testWidgets(
    'highlight of a dashed route keeps dash gaps open',
    (WidgetTester tester) async {
      final ParentChildEdgeRoute foster = _parentRoute(
        id: LayoutEdgeId('foster-highlight'),
        parentLink: testLink(
          parentId: 'p',
          childId: 'c',
          role: ParentRole.father,
          type: ParentLinkType.foster,
        ),
      );
      final ByteData data = (await tester.runAsync(
        () => _render(
          painter(
            <LayoutEdgeRoute>[foster],
            highlighted: <LayoutEdgeId>{foster.id},
          ),
          size,
        ),
      ))!;
      int highlightPixels = 0;
      int transparentGaps = 0;
      for (int x = 25; x <= 135; x++) {
        final Color pixel = _pixel(data, 160, x, 40);
        if (_nearColor(pixel, highlightColor)) {
          highlightPixels++;
        } else if (pixel.a == 0) {
          transparentGaps++;
        }
      }
      expect(highlightPixels, greaterThan(5));
      expect(transparentGaps, greaterThan(5));

      final UnionEdgeRoute ended = UnionEdgeRoute(
        id: LayoutEdgeId('union-ended-highlight'),
        points: const <LayoutPoint>[LayoutPoint(10, 40), LayoutPoint(150, 40)],
        union: testUnion(
          'u-ended',
          'a',
          'b',
          state: UnionState.irrevocablyDivorced,
        ),
        personAOccurrenceId: OccurrenceId('occ:a'),
        personBOccurrenceId: OccurrenceId('occ:b'),
      );
      final ByteData unionData = (await tester.runAsync(
        () => _render(
          painter(
            <LayoutEdgeRoute>[ended],
            highlighted: <LayoutEdgeId>{ended.id},
          ),
          size,
        ),
      ))!;
      int unionHighlight = 0;
      int unionGaps = 0;
      for (int x = 15; x <= 50; x++) {
        final Color pixel = _pixel(unionData, 160, x, 40);
        if (_nearColor(pixel, highlightColor)) {
          unionHighlight++;
        } else if (pixel.a == 0) {
          unionGaps++;
        }
      }
      expect(unionHighlight, greaterThan(4));
      expect(unionGaps, greaterThan(2));
    },
  );

  testWidgets(
    'crossing solid lines stay continuous with no bridge and no cut',
    (WidgetTester tester) async {
      final ParentChildEdgeRoute horizontal = _parentRoute(
        id: LayoutEdgeId('h'),
        parentLink: testLink(
          parentId: 'h1',
          childId: 'c1',
          role: ParentRole.father,
        ),
        points: const <LayoutPoint>[LayoutPoint(20, 40), LayoutPoint(140, 40)],
      );
      final ParentChildEdgeRoute vertical = _parentRoute(
        id: LayoutEdgeId('v'),
        parentLink: testLink(
          parentId: 'v1',
          childId: 'c2',
          role: ParentRole.mother,
        ),
        points: const <LayoutPoint>[LayoutPoint(80, 10), LayoutPoint(80, 70)],
      );
      final ByteData data = (await tester.runAsync(
        () => _render(
          painter(<LayoutEdgeRoute>[horizontal, vertical]),
          size,
        ),
      ))!;
      for (int x = 21; x < 140; x++) {
        expect(
          _pixel(data, 160, x, 40).a,
          greaterThan(0.5),
          reason: 'horizontal cut at x=$x',
        );
      }
      for (int y = 11; y < 70; y++) {
        expect(
          _pixel(data, 160, 80, y).a,
          greaterThan(0.5),
          reason: 'vertical cut at y=$y',
        );
      }
      expect(_pixel(data, 160, 80, 40).a, greaterThan(0.5));
    },
  );
}
