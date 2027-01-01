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

ParentChildEdgeRoute _parentRoute({
  required LayoutEdgeId id,
  required ParentLink parentLink,
}) => ParentChildEdgeRoute(
  id: id,
  points: const <LayoutPoint>[LayoutPoint(20, 40), LayoutPoint(140, 40)],
  parentLink: parentLink,
  parentOccurrenceId: OccurrenceId('occ:parent'),
  childOccurrenceId: OccurrenceId('occ:child'),
);

void main() {
  const Size size = Size(160, 80);
  const Color parentColor = Color(0xFF014242);
  const Color nonLineageColor = Color(0xFF475569);
  const Color highlightColor = Color(0xFF3730A3);

  TreeEdgePainter painter(
    LayoutEdgeRoute edge, {
    Set<LayoutEdgeId> highlighted = const <LayoutEdgeId>{},
  }) => TreeEdgePainter(
    edges: <LayoutEdgeRoute>[edge],
    parentColor: parentColor,
    unionColor: const Color(0xFF4F3B00),
    nonLineageColor: nonLineageColor,
    highlightedEdgeIds: highlighted,
    highlightColor: highlightColor,
  );

  testWidgets(
    'non-biological and provisional links are dashed while biological is solid',
    (WidgetTester tester) async {
      final ParentChildEdgeRoute biological = _parentRoute(
        id: LayoutEdgeId('bio'),
        parentLink: testLink(
          parentId: 'p',
          childId: 'c',
          role: ParentRole.father,
        ),
      );
      final ParentChildEdgeRoute foster = _parentRoute(
        id: LayoutEdgeId('foster'),
        parentLink: testLink(
          parentId: 'p',
          childId: 'c',
          role: ParentRole.father,
          type: ParentLinkType.foster,
        ),
      );
      final ParentChildEdgeRoute provisional = _parentRoute(
        id: LayoutEdgeId('prov'),
        parentLink: testLink(
          parentId: 'p',
          childId: 'c',
          role: ParentRole.mother,
          status: ParentLinkStatus.provisional,
        ),
      );
      final ByteData bioData = (await tester.runAsync(
        () => _render(painter(biological), size),
      ))!;
      int bioTransparent = 0;
      for (int x = 20; x <= 140; x++) {
        if (_pixel(bioData, 160, x, 40).a == 0) {
          bioTransparent++;
        }
      }
      expect(bioTransparent, 0);
      expect(_pixel(bioData, 160, 80, 40), parentColor);

      for (final ParentChildEdgeRoute route in <ParentChildEdgeRoute>[
        foster,
        provisional,
      ]) {
        final ByteData data = (await tester.runAsync(
          () => _render(painter(route), size),
        ))!;
        int transparentAlongLine = 0;
        for (int x = 20; x <= 140; x++) {
          if (_pixel(data, 160, x, 40).a == 0) {
            transparentAlongLine++;
          }
        }
        expect(transparentAlongLine, greaterThan(5));
        expect(_pixel(data, 160, 80, 36).a, 0);
      }
    },
  );

  testWidgets(
    'highlight redraws above solid and dashed routes with a 4.5 stroke and node fill',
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
      final ParentChildEdgeRoute solidUnder = _parentRoute(
        id: LayoutEdgeId('solid-under'),
        parentLink: testLink(
          parentId: 'p',
          childId: 'c',
          role: ParentRole.mother,
        ),
      );
      final ByteData data = (await tester.runAsync(
        () => _render(
          TreeEdgePainter(
            edges: <LayoutEdgeRoute>[foster, solidUnder],
            parentColor: parentColor,
            unionColor: const Color(0xFF4F3B00),
            nonLineageColor: nonLineageColor,
            highlightedEdgeIds: <LayoutEdgeId>{foster.id},
            highlightColor: highlightColor,
          ),
          size,
        ),
      ))!;
      // The solid biological edge is drawn before the highlight pass, so the
      // overlapping center must be highlight colored, and the 4.5 stroke
      // reaches y=38 while a 2px base line would not.
      expect(_pixel(data, 160, 80, 40), highlightColor);
      expect(_pixel(data, 160, 80, 38).a, 1.0);
      expect(_pixel(data, 160, 80, 38), highlightColor);
      expect(_pixel(data, 160, 80, 36).a, 0);

      final UnionEdgeRoute ended = UnionEdgeRoute(
        id: LayoutEdgeId('union-highlight'),
        points: const <LayoutPoint>[LayoutPoint(20, 40), LayoutPoint(140, 40)],
        union: testUnion(
          'u-ended',
          'a',
          'b',
          state: UnionState.irrevocablyDivorced,
        ),
        personAOccurrenceId: OccurrenceId('occ:a'),
        personBOccurrenceId: OccurrenceId('occ:b'),
      );
      // Default unionNodeRadius=3.5: the node covers distance 3 but not 4.
      final ByteData endedData = (await tester.runAsync(
        () => _render(
          TreeEdgePainter(
            edges: <LayoutEdgeRoute>[ended],
            parentColor: parentColor,
            unionColor: const Color(0xFF4F3B00),
            nonLineageColor: nonLineageColor,
          ),
          size,
        ),
      ))!;
      expect(_pixel(endedData, 160, 80, 43).a, greaterThan(0.2));
      expect(_pixel(endedData, 160, 80, 45).a, 0);

      final ByteData unionData = (await tester.runAsync(
        () => _render(
          TreeEdgePainter(
            edges: <LayoutEdgeRoute>[ended],
            parentColor: parentColor,
            unionColor: const Color(0xFF4F3B00),
            nonLineageColor: nonLineageColor,
            highlightedEdgeIds: <LayoutEdgeId>{ended.id},
            highlightColor: highlightColor,
          ),
          size,
        ),
      ))!;
      final Color highlightedPixel = _pixel(unionData, 160, 80, 43);
      expect(highlightedPixel.a, greaterThan(0.9));
      expect(highlightedPixel.r, closeTo(highlightColor.r, 0.05));
      expect(highlightedPixel.g, closeTo(highlightColor.g, 0.05));
      expect(highlightedPixel.b, closeTo(highlightColor.b, 0.05));
    },
  );
}
