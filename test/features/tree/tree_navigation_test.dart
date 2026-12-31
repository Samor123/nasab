import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/navigation/branch_visibility.dart';
import 'package:nasab/features/tree/navigation/camera_controller.dart';
import 'package:nasab/features/tree/navigation/scene_history.dart';

import '../../support/layout_fixtures.dart';

void main() {
  group('CameraController', () {
    test('steps between bounded minimum and maximum zoom', () {
      final CameraController camera = CameraController();
      expect(camera.zoom, 1.0);
      expect(camera.canZoomIn, isTrue);
      expect(camera.canZoomOut, isTrue);

      expect(camera.zoomIn(), 1.6);
      expect(camera.canZoomIn, isFalse);
      expect(camera.zoomIn(), 1.6);
      expect(camera.zoom, 1.6);

      expect(camera.zoomOut(), 1.0);
      expect(camera.zoomOut(), 0.5);
      expect(camera.canZoomOut, isFalse);
      expect(camera.zoomOut(), 0.5);
      expect(CameraController.minZoom, 0.05);
      expect(CameraController.maxZoom, 2.0);
    });

    test('clamps arbitrary finite zoom and rejects non-finite values', () {
      final CameraController camera = CameraController(initialZoom: 1.5);
      expect(camera.zoom, 1.5);
      expect(camera.setZoom(0.1), closeTo(0.1, 1e-9));
      expect(camera.setZoom(9.0), CameraController.maxZoom);
      expect(camera.setZoom(1.1), closeTo(1.1, 1e-9));
      expect(camera.setZoom(0.01), CameraController.minZoom);
      expect(camera.setZoom(1.25), 1.25);
      expect(() => camera.setZoom(double.nan), throwsArgumentError);
      expect(() => camera.setZoom(double.infinity), throwsArgumentError);
      expect(camera.zoom, 1.25);
    });
  });

  group('BranchVisibility', () {
    late TreeLayout layout;

    setUpAll(() {
      layout = TreeLayout.compute(multiMarriageTree());
    });

    test('no collapsed branches means every card and edge is visible', () {
      final BranchVisibility visibility = BranchVisibility.resolve(
        layout,
        const <PersonId>{},
      );
      expect(visibility.hiddenOccurrenceIds, isEmpty);
      expect(visibility.hiddenPersonIds, isEmpty);
      expect(visibility.childBearingPersonIds, isNotEmpty);
      expect(
        visibility.childBearingPersonIds,
        containsAll(<PersonId>[
          PersonId('g1'),
          PersonId('g2'),
          PersonId('f1'),
          PersonId('w1'),
          PersonId('w2'),
          PersonId('h2'),
        ]),
      );
      expect(visibility.hasChildren(PersonId('f1')), isTrue);
      expect(visibility.hasChildren(PersonId('c1')), isFalse);
      for (final LayoutEdgeRoute edge in layout.edges) {
        expect(visibility.isEdgeVisible(edge), isTrue);
      }
      for (final NodePosition node in layout.nodes) {
        expect(visibility.isOccurrenceVisible(node.occurrenceId), isTrue);
        expect(visibility.isPersonVisible(node.personId), isTrue);
      }
    });

    test('collapsing a person hides all descendant occurrences and edges', () {
      final BranchVisibility visibility = BranchVisibility.resolve(
        layout,
        <PersonId>{PersonId('f1')},
      );
      expect(
        visibility.isOccurrenceVisible(
          layout.primaryOccurrenceOf(PersonId('f1'))!.occurrenceId,
        ),
        isTrue,
      );
      expect(visibility.isPersonVisible(PersonId('f1')), isTrue);
      expect(visibility.isPersonVisible(PersonId('w1')), isTrue);
      expect(visibility.isPersonVisible(PersonId('w2')), isTrue);
      for (final String id in <String>['c1', 'c2', 'c3', 'c4']) {
        expect(visibility.isPersonVisible(PersonId(id)), isFalse, reason: id);
        for (final NodePosition occurrence in layout.occurrencesOf(
          PersonId(id),
        )) {
          expect(
            visibility.isOccurrenceVisible(occurrence.occurrenceId),
            isFalse,
            reason: occurrence.occurrenceId.value,
          );
        }
      }
      // c5 is the child of w2 and h2, not of f1, so it stays visible.
      expect(visibility.isPersonVisible(PersonId('c5')), isTrue);
      expect(visibility.hiddenOccurrenceIds, hasLength(4));
      expect(visibility.hiddenDescendantCountOf(PersonId('f1')), 4);
      expect(visibility.hiddenDescendantCountOf(PersonId('c1')), 0);
      for (final ParentChildEdgeRoute edge in layout.parentChildEdges) {
        final bool touchesHidden =
            visibility.hiddenOccurrenceIds.contains(edge.parentOccurrenceId) ||
            visibility.hiddenOccurrenceIds.contains(edge.childOccurrenceId);
        expect(
          visibility.isEdgeVisible(edge),
          !touchesHidden,
          reason: edge.id.value,
        );
      }
      final UnionEdgeRoute f1W1 = layout.unionEdges.singleWhere(
        (UnionEdgeRoute route) => route.union.id.value == 'u2',
      );
      expect(visibility.isEdgeVisible(f1W1), isTrue);
    });

    test(
      'collapsing an ancestor hides repeated occurrences and union edges',
      () {
        final BranchVisibility visibility = BranchVisibility.resolve(
          layout,
          <PersonId>{PersonId('g1')},
        );
        expect(visibility.isPersonVisible(PersonId('g1')), isTrue);
        expect(visibility.isPersonVisible(PersonId('g2')), isTrue);
        for (final String id in <String>['f1', 'f2', 'c1', 'c2', 'c3', 'c4']) {
          expect(visibility.isPersonVisible(PersonId(id)), isFalse, reason: id);
        }
        // c5 descends from w2 and h2, who are spouses rather than descendants.
        expect(visibility.isPersonVisible(PersonId('c5')), isTrue);
        for (final NodePosition occurrence in layout.occurrencesOf(
          PersonId('f1'),
        )) {
          expect(
            visibility.isOccurrenceVisible(occurrence.occurrenceId),
            isFalse,
          );
        }
        // Whole units are hidden: w1 has no other visible unit, while w2 stays
        // visible through her separate unit with h2 (and child c5).
        expect(visibility.isPersonVisible(PersonId('w1')), isFalse);
        expect(visibility.isPersonVisible(PersonId('w2')), isTrue);
        expect(visibility.isPersonVisible(PersonId('h2')), isTrue);
        expect(visibility.hiddenDescendantCountOf(PersonId('g1')), 7);
        final UnionEdgeRoute f1W1 = layout.unionEdges.singleWhere(
          (UnionEdgeRoute route) => route.union.id.value == 'u2',
        );
        expect(visibility.isEdgeVisible(f1W1), isFalse);
        final UnionEdgeRoute g1G2 = layout.unionEdges.singleWhere(
          (UnionEdgeRoute route) => route.union.id.value == 'u1',
        );
        expect(visibility.isEdgeVisible(g1G2), isTrue);
      },
    );

    test('collapsing nested branches keeps the root visible and counts each branch', () {
      final BranchVisibility visibility = BranchVisibility.resolve(
        layout,
        <PersonId>{PersonId('f1'), PersonId('w2')},
      );
      expect(visibility.isPersonVisible(PersonId('f1')), isTrue);
      expect(visibility.isPersonVisible(PersonId('w2')), isTrue);
      expect(visibility.isPersonVisible(PersonId('c3')), isFalse);
      expect(visibility.isPersonVisible(PersonId('c5')), isFalse);
      expect(visibility.hiddenDescendantCountOf(PersonId('w2')), 2);
      expect(visibility.hiddenDescendantCountOf(PersonId('f1')), 4);
    });
  });

  group('SceneHistory', () {
    final FamilyTreeId firstTree = FamilyTreeId('first');
    final FamilyTreeId secondTree = FamilyTreeId('second');

    TreeScene scene(
      String? center, [
      List<String> collapsed = const <String>[],
    ]) => TreeScene(
      centerId: center == null ? null : PersonId(center),
      collapsedPersonIds: collapsed.map(PersonId.new),
    );

    test(
      'stores scenes per tree with consecutive deduplication and popping',
      () {
        final SceneHistory history = SceneHistory();
        expect(history.depthOf(firstTree), 0);
        expect(history.canGoBack(firstTree, isValid: (_) => true), isFalse);

        history.record(firstTree, scene('p1'));
        history.record(firstTree, scene('p2'));
        history.record(firstTree, scene('p2'));
        expect(history.depthOf(firstTree), 2);
        expect(history.depthOf(secondTree), 0);
        expect(history.canGoBack(firstTree, isValid: (_) => true), isTrue);

        history.record(secondTree, scene('q1'));
        expect(history.depthOf(secondTree), 1);
        expect(history.depthOf(firstTree), 2);

        expect(
          history.popValid(firstTree, sanitize: (TreeScene entry) => entry),
          scene('p2'),
        );
        expect(
          history.popValid(firstTree, sanitize: (TreeScene entry) => entry),
          scene('p1'),
        );
        expect(
          history.popValid(firstTree, sanitize: (TreeScene entry) => entry),
          isNull,
        );
        expect(history.depthOf(firstTree), 0);
        expect(history.canGoBack(secondTree, isValid: (_) => true), isTrue);
      },
    );

    test('skips invalid entries, prunes, clears and bounds each stack', () {
      final SceneHistory history = SceneHistory(maxEntriesPerTree: 3);
      history.record(firstTree, scene('p1'));
      history.record(firstTree, scene('p2'));
      history.record(firstTree, scene('p3'));
      history.record(firstTree, scene('p4'));
      expect(history.depthOf(firstTree), 3);
      expect(
        history.canGoBack(
          firstTree,
          isValid: (TreeScene entry) => entry.centerId == PersonId('missing'),
        ),
        isFalse,
      );
      final List<String> poppedCenters = <String>[];
      TreeScene? next;
      while ((next = history.popValid(
            firstTree,
            sanitize: (TreeScene entry) =>
                entry.centerId == PersonId('p4') ? null : entry,
          )) !=
          null) {
        poppedCenters.add(next!.centerId!.value);
      }
      expect(poppedCenters, <String>['p3', 'p2']);
      expect(history.depthOf(firstTree), 0);

      history.record(firstTree, scene('p1'));
      history.record(firstTree, scene('p2'));
      history.prune(
        firstTree,
        isValid: (TreeScene entry) => entry.centerId == PersonId('p2'),
      );
      expect(history.depthOf(firstTree), 1);
      history.clear(firstTree);
      expect(history.depthOf(firstTree), 0);
    });

    test('scene identity includes the set of collapsed branches', () {
      expect(scene('p1'), scene('p1'));
      expect(scene('p1', <String>['a', 'b']), scene('p1', <String>['b', 'a']));
      expect(scene('p1', <String>['a']), isNot(scene('p1')));
      expect(scene('p1', <String>['a']), isNot(scene('p2', <String>['a'])));
      expect(scene(null), isNot(scene('p1')));
      expect(scene('p1').hashCode, scene('p1').hashCode);
      expect(
        scene('p1', <String>['a', 'b']).hashCode,
        scene('p1', <String>['b', 'a']).hashCode,
      );
    });
  });
}
