import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/navigation/branch_visibility.dart';
import 'package:nasab/features/tree/rendering/edge_painter.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/t05_layout_fixtures.dart';

FamilyTree _mixedRootDescendantUnitTree() => testTree(
  id: 't09-mixed-unit',
  people: <Person>[
    testPerson('r', sex: PersonSex.male, name: 'الأب'),
    testPerson('d', sex: PersonSex.female, name: 'الابنة'),
  ],
  parentLinks: <ParentLink>[fatherLink('r', 'd')],
  unions: <UnionPeriod>[testUnion('u-rd', 'r', 'd')],
);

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

void main() {
  test('mixed root-descendant unit hides only the descendant and counts one hidden person', () {
    final FamilyTree tree = _mixedRootDescendantUnitTree();
    final TreeLayout layout = TreeLayout.compute(tree);
    final BranchVisibility visibility = BranchVisibility.resolve(
      layout,
      <PersonId>{PersonId('r')},
    );
    expect(visibility.isPersonVisible(PersonId('r')), isTrue);
    expect(visibility.isPersonVisible(PersonId('d')), isFalse);
    expect(
      visibility.isOccurrenceVisible(
        layout.primaryOccurrenceOf(PersonId('r'))!.occurrenceId,
      ),
      isTrue,
    );
    expect(
      visibility.isOccurrenceVisible(
        layout.primaryOccurrenceOf(PersonId('d'))!.occurrenceId,
      ),
      isFalse,
    );
    expect(visibility.hiddenDescendantCountOf(PersonId('r')), 1);
    expect(visibility.hiddenDescendantCountOf(PersonId('d')), 0);
    for (final LayoutEdgeRoute edge in layout.edges) {
      expect(visibility.isEdgeVisible(edge), isFalse, reason: edge.id.value);
    }
  });

  test('shouldRepaint is false for equal rebuilt edge lists and true on any real change', () {
    final TreeLayout layout = TreeLayout.compute(multiMarriageTree());
    final List<LayoutEdgeRoute> edges = layout.edges;
    TreeEdgePainter painter({
      List<LayoutEdgeRoute>? edgeList,
      Set<LayoutEdgeId> highlighted = const <LayoutEdgeId>{},
      Color? highlightColor,
      double strokeWidth = 2.0,
      double unionStrokeWidth = 2.5,
    }) => TreeEdgePainter(
      edges: edgeList ?? edges,
      parentColor: const Color(0xFF014242),
      unionColor: const Color(0xFF4F3B00),
      nonLineageColor: const Color(0xFF475569),
      highlightedEdgeIds: highlighted,
      highlightColor: highlightColor,
      strokeWidth: strokeWidth,
      unionStrokeWidth: unionStrokeWidth,
    );

    final TreeEdgePainter base = painter();
    expect(
      base.shouldRepaint(painter(edgeList: List<LayoutEdgeRoute>.of(edges))),
      isFalse,
    );
    expect(
      base.shouldRepaint(
        painter(edgeList: List<LayoutEdgeRoute>.of(edges.take(1))),
      ),
      isTrue,
    );
    expect(base.shouldRepaint(painter(strokeWidth: 3.0)), isTrue);
    expect(base.shouldRepaint(painter(unionStrokeWidth: 3.0)), isTrue);
    expect(
      base.shouldRepaint(painter(highlightColor: const Color(0xFF3730A3))),
      isTrue,
    );
    final Set<LayoutEdgeId> highlighted = <LayoutEdgeId>{edges.first.id};
    final TreeEdgePainter withHighlight = painter(
      highlighted: highlighted,
      highlightColor: const Color(0xFF3730A3),
    );
    expect(
      withHighlight.shouldRepaint(
        painter(
          highlighted: highlighted,
          highlightColor: const Color(0xFF3730A3),
        ),
      ),
      isFalse,
    );
    expect(
      withHighlight.shouldRepaint(
        painter(
          highlighted: highlighted,
          highlightColor: const Color(0xFFFDE68A),
        ),
      ),
      isTrue,
    );
  });

  testWidgets(
    'painter fills current union node, leaves ended node hollow and dashed, and highlights above',
    (WidgetTester tester) async {
      const Size size = Size(160, 80);
      UnionEdgeRoute route({required String id, required UnionPeriod union}) =>
          UnionEdgeRoute(
            id: LayoutEdgeId(id),
            points: const <LayoutPoint>[
              LayoutPoint(20, 40),
              LayoutPoint(140, 40),
            ],
            union: union,
            personAOccurrenceId: OccurrenceId('occ:a'),
            personBOccurrenceId: OccurrenceId('occ:b'),
          );
      final UnionEdgeRoute current = route(
        id: 'u-current',
        union: testUnion('u1', 'a', 'b'),
      );
      final UnionEdgeRoute ended = route(
        id: 'u-ended',
        union: testUnion('u2', 'a', 'b', state: UnionState.irrevocablyDivorced),
      );
      TreeEdgePainter painter(
        LayoutEdgeRoute edge, {
        Set<LayoutEdgeId> highlight = const <LayoutEdgeId>{},
      }) => TreeEdgePainter(
        edges: <LayoutEdgeRoute>[edge],
        parentColor: const Color(0xFF014242),
        unionColor: const Color(0xFF4F3B00),
        nonLineageColor: const Color(0xFF475569),
        unionNodeRadius: 10.0,
        highlightedEdgeIds: highlight,
        highlightColor: const Color(0xFF3730A3),
      );

      final ByteData currentData = (await tester.runAsync(
        () => _render(painter(current), size),
      ))!;
      expect(_pixel(currentData, 160, 80, 43), const Color(0xFF4F3B00));

      final ByteData endedData = (await tester.runAsync(
        () => _render(painter(ended), size),
      ))!;
      expect(_pixel(endedData, 160, 80, 43).a, 0);
      int transparentAlongLine = 0;
      for (int x = 20; x <= 140; x++) {
        if (_pixel(endedData, 160, x, 40).a == 0) {
          transparentAlongLine++;
        }
      }
      expect(transparentAlongLine, greaterThan(5));

      final ByteData highlightedData = (await tester.runAsync(
        () =>
            _render(painter(ended, highlight: <LayoutEdgeId>{ended.id}), size),
      ))!;
      final Color highlightedPixel = _pixel(highlightedData, 160, 80, 43);
      expect(highlightedPixel.a, 1.0);
      expect(highlightedPixel, const Color(0xFF3730A3));
    },
  );

  testWidgets(
    'painter renders routed six-point side channels without exceptions',
    (WidgetTester tester) async {
      final TreeLayout layout = TreeLayout.compute(crossGenWithChildrenTree());
      final bool hasChannelRoute = layout.parentChildEdges.any(
        (ParentChildEdgeRoute edge) =>
            edge.points.length >= 6 && edge.laneY == null,
      );
      expect(hasChannelRoute, isTrue);
      final TreeEdgePainter painter = TreeEdgePainter(
        edges: layout.edges,
        parentColor: const Color(0xFF014242),
        unionColor: const Color(0xFF4F3B00),
        nonLineageColor: const Color(0xFF475569),
      );
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      expect(
        () => painter.paint(
          canvas,
          Size(layout.canvasWidth, layout.canvasHeight),
        ),
        returnsNormally,
      );
      recorder.endRecording();
      expect(tester.takeException(), isNull);
    },
  );
}
