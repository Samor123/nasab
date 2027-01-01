import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

FamilyTree _withOwner(FamilyTree source, PersonId? ownerId) =>
    FamilyTree.fromParts(
      id: source.id,
      name: source.name,
      ownerId: ownerId,
      people: source.people,
      parentLinks: source.parentLinks,
      unions: source.unions,
      claims: source.claims,
      duplicateSuspicions: source.duplicateSuspicions,
    );

Map<String, LayoutRect> _rects(TreeLayout layout) => <String, LayoutRect>{
  for (final NodePosition node in layout.nodes)
    node.occurrenceId.value: node.bounds,
};

Map<String, RelationCode> _codes(
  TreeController controller,
  Iterable<String> ids,
) => <String, RelationCode>{
  for (final String id in ids)
    id: controller.resolutionFor(PersonId(id))!.primaryCode,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FamilyTree ownedBase;

  setUpAll(() {
    final FamilyTree rawBase = domainTreeFromFixture(
      QaFamilyDataset.load().treeById('base')!,
    );
    ownedBase = _withOwner(rawBase, PersonId('p3'));
  });

  test(
    'zoom is bounded, notifies only on change and never moves layout geometry',
    () {
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
      );
      addTearDown(controller.dispose);
      final TreeLayout layoutBefore = controller.layout;
      final Map<String, LayoutRect> rectsBefore = _rects(layoutBefore);
      int notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.zoom, 1.0);
      expect(controller.minZoom, 0.05);
      expect(controller.maxZoom, 2.0);
      expect(controller.nextZoomIn(), 1.6);
      expect(controller.nextZoomOut(), 0.5);
      expect(controller.canZoomIn, isTrue);
      expect(controller.canZoomOut, isTrue);

      expect(controller.setZoom(1.5), 1.5);
      expect(notifications, 1);
      expect(controller.setZoom(1.5), 1.5);
      expect(notifications, 1);
      expect(controller.setZoom(9.0), 2.0);
      expect(notifications, 2);
      expect(() => controller.setZoom(double.nan), throwsArgumentError);
      expect(() => controller.setZoom(double.infinity), throwsArgumentError);
      expect(controller.zoom, 2.0);
      expect(controller.zoomIn(), 2.0);
      expect(notifications, 2);
      expect(controller.zoomOut(), 1.6);
      expect(notifications, 3);
      expect(controller.setZoom(0.1), closeTo(0.1, 1e-9));
      expect(notifications, 4);
      expect(controller.zoomOut(), closeTo(0.1, 1e-9));
      expect(notifications, 4);

      // L01/0045: a center change recomputes the proximity layout with the
      // new center; zoom, explanation and search never recompute the layout.
      controller.selectCenter(PersonId('p5'));
      expect(controller.zoom, closeTo(0.1, 1e-9));
      expect(identical(controller.layout, layoutBefore), isFalse);
      expect(controller.layout.centerId, PersonId('p5'));
      expect(_rects(controller.layout).keys.toSet(), rectsBefore.keys.toSet());
      final TreeLayout layoutAfterCenter = controller.layout;
      expect(controller.openExplanation(PersonId('p4')), isTrue);
      expect(identical(controller.layout, layoutAfterCenter), isTrue);
      controller.closeExplanation();
      expect(identical(controller.layout, layoutAfterCenter), isTrue);

      // Collapsing and expanding a branch reflows the layout (with previous
      // as a soft hint); zoom, center and history stay intact.
      controller.setZoom(1.5);
      final TreeLayout beforeCollapse = controller.layout;
      expect(controller.collapseBranch(PersonId('p3')), isTrue);
      expect(identical(controller.layout, beforeCollapse), isFalse);
      expect(
        controller.layout.nodes.length,
        lessThan(beforeCollapse.nodes.length),
      );
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
      expect(controller.centerId, PersonId('p5'));
      expect(controller.zoom, 1.5);
      expect(controller.expandBranch(PersonId('p3')), isTrue);
      expect(controller.collapsedPersonIds, isEmpty);
      expect(controller.layout.nodes.length, beforeCollapse.nodes.length);
      expect(controller.zoom, 1.5);
      controller.returnToMe();
      expect(controller.zoom, 1.5);
      expect(controller.centerId, PersonId('p3'));
    },
  );

  test(
    'A11 collapse, center change, expand and back/home restore fresh labels',
    () {
      final TreeController controller = TreeController(
        tree: ownedBase,
        initialCenterId: PersonId('p3'),
      );
      addTearDown(controller.dispose);
      controller.setZoom(1.5);
      final TreeLayout layoutBefore = controller.layout;
      final Map<String, LayoutRect> rectsBefore = _rects(layoutBefore);
      final int initialSequence = controller.requestSequence;

      expect(controller.ownerId, PersonId('p3'));
      expect(controller.canReturnToMe, isTrue);
      expect(controller.collapsedPersonIds, isEmpty);
      expect(controller.canGoBack, isFalse);

      // Collapsing p3 hides p7 and p8 while keeping the center card visible.
      expect(controller.collapseBranch(PersonId('p3')), isTrue);
      expect(controller.centerId, PersonId('p3'));
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
      expect(controller.visibility.isPersonVisible(PersonId('p7')), isFalse);
      expect(controller.visibility.isPersonVisible(PersonId('p8')), isFalse);
      expect(controller.canGoBack, isFalse);
      expect(identical(controller.layout, layoutBefore), isFalse);
      expect(
        controller.layout.nodes.length,
        lessThan(layoutBefore.nodes.length),
      );
      expect(
        controller.layout.registry.containsPerson(PersonId('p7')),
        isFalse,
      );
      final TreeLayout collapsedLayout = controller.layout;

      // Changing the center keeps the branch collapsed and recomputes the
      // proximity layout around the new center (L01/0045).
      controller.selectCenter(PersonId('p5'));
      expect(controller.centerId, PersonId('p5'));
      expect(controller.requestSequence, initialSequence + 1);
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
      expect(controller.visibility.isPersonVisible(PersonId('p7')), isFalse);
      expect(controller.visibility.isPersonVisible(PersonId('p8')), isFalse);
      expect(controller.canGoBack, isTrue);
      expect(identical(controller.layout, collapsedLayout), isFalse);
      expect(controller.layout.centerId, PersonId('p5'));
      expect(controller.layout.nodes.length, collapsedLayout.nodes.length);

      // Expanding after the center change reveals p7/p8 with p5 labels and
      // reflows the layout back to all people.
      expect(controller.expandBranch(PersonId('p3')), isTrue);
      expect(controller.collapsedPersonIds, isEmpty);
      expect(controller.visibility.isPersonVisible(PersonId('p7')), isTrue);
      expect(controller.visibility.isPersonVisible(PersonId('p8')), isTrue);
      expect(
        _codes(controller, <String>['p1', 'p2', 'p3', 'p4', 'p7', 'p8']),
        <String, RelationCode>{
          'p1': RelationCode.father,
          'p2': RelationCode.mother,
          'p3': RelationCode.fullBrother,
          'p4': RelationCode.fullBrother,
          'p7': RelationCode.brothersSon,
          'p8': RelationCode.brothersDaughter,
        },
      );
      final TreeLayout expandedLayout = controller.layout;
      expect(identical(expandedLayout, collapsedLayout), isFalse);
      expect(expandedLayout.nodes.length, layoutBefore.nodes.length);
      expect(_rects(expandedLayout).keys.toSet(), rectsBefore.keys.toSet());

      controller.selectCenter(PersonId('p4'));
      expect(
        _codes(controller, <String>['p6', 'p7', 'p8']),
        <String, RelationCode>{
          'p6': RelationCode.brothersWife,
          'p7': RelationCode.brothersSon,
          'p8': RelationCode.brothersDaughter,
        },
      );

      // Back restores p5 with a fresh request; no p4 label remains.
      expect(controller.goBack(), isTrue);
      expect(controller.centerId, PersonId('p5'));
      expect(controller.snapshot!.centerId, PersonId('p5'));
      expect(controller.zoom, 1.5);
      expect(
        _codes(controller, <String>['p4', 'p6', 'p7', 'p8']),
        <String, RelationCode>{
          'p4': RelationCode.fullBrother,
          'p6': RelationCode.brothersWife,
          'p7': RelationCode.brothersSon,
          'p8': RelationCode.brothersDaughter,
        },
      );
      expect(identical(controller.layout, expandedLayout), isFalse);
      expect(controller.layout.centerId, PersonId('p5'));

      // Return to me selects the owner card with fresh p3 labels.
      controller.selectCenter(PersonId('p4'));
      expect(controller.returnToMe(), isTrue);
      expect(controller.centerId, PersonId('p3'));
      expect(controller.snapshot!.centerId, PersonId('p3'));
      expect(controller.zoom, 1.5);
      expect(controller.collapsedPersonIds, isEmpty);
      expect(
        _codes(controller, <String>['p4', 'p6', 'p7', 'p8']),
        <String, RelationCode>{
          'p4': RelationCode.fullBrother,
          'p6': RelationCode.wife,
          'p7': RelationCode.son,
          'p8': RelationCode.daughter,
        },
      );
      expect(controller.canReturnToMe, isTrue);
      expect(controller.returnToMe(), isFalse);
      expect(identical(controller.layout, expandedLayout), isFalse);
      expect(controller.layout.centerId, PersonId('p3'));

      // Back after home returns to p4 with its own labels.
      expect(controller.goBack(), isTrue);
      expect(controller.centerId, PersonId('p4'));
      expect(
        controller.resolutionFor(PersonId('p6'))!.primaryCode,
        RelationCode.brothersWife,
      );
      expect(controller.zoom, 1.5);
    },
  );

  test('collapsing a branch that hides the center recenters to the collapsed root and back restores the scene', () {
    final TreeController controller = TreeController(
      tree: ownedBase,
      initialCenterId: PersonId('p3'),
    );
    addTearDown(controller.dispose);
    final TreeLayout layoutBefore = controller.layout;

    expect(controller.openExplanation(PersonId('p7')), isTrue);
    expect(controller.hasOpenExplanation, isTrue);

    // p1's branch hides p3, p4, p5, p7 and p8, so the center moves to p1.
    expect(controller.collapseBranch(PersonId('p1')), isTrue);
    expect(controller.centerId, PersonId('p1'));
    expect(controller.collapsedPersonIds, <PersonId>{PersonId('p1')});
    expect(controller.hasOpenExplanation, isFalse);
    expect(controller.visibility.isPersonVisible(PersonId('p3')), isFalse);
    expect(controller.visibility.isPersonVisible(PersonId('p7')), isFalse);
    expect(controller.snapshot!.centerId, PersonId('p1'));
    expect(
      _codes(controller, <String>['p3', 'p4', 'p5']),
      <String, RelationCode>{
        'p3': RelationCode.son,
        'p4': RelationCode.son,
        'p5': RelationCode.daughter,
      },
    );
    expect(identical(controller.layout, layoutBefore), isFalse);
    expect(controller.layout.nodes.length, lessThan(layoutBefore.nodes.length));
    final TreeLayout collapsedLayout = controller.layout;

    // Back restores the valid pre-collapse scene (center p3, fully expanded).
    expect(controller.goBack(), isTrue);
    expect(controller.centerId, PersonId('p3'));
    expect(controller.collapsedPersonIds, isEmpty);
    expect(controller.snapshot!.centerId, PersonId('p3'));
    expect(
      controller.resolutionFor(PersonId('p4'))!.primaryCode,
      RelationCode.fullBrother,
    );
    expect(controller.visibility.isPersonVisible(PersonId('p7')), isTrue);
    expect(identical(controller.layout, collapsedLayout), isFalse);
    expect(controller.layout.nodes.length, layoutBefore.nodes.length);

    // A collapsed branch hiding the owner is expanded by returnToMe.
    controller.selectCenter(PersonId('p5'));
    expect(controller.collapseBranch(PersonId('p1')), isTrue);
    expect(controller.centerId, PersonId('p1'));
    expect(controller.collapsedPersonIds, <PersonId>{PersonId('p1')});
    expect(controller.returnToMe(), isTrue);
    expect(controller.centerId, PersonId('p3'));
    expect(controller.collapsedPersonIds, isEmpty);
    expect(controller.visibility.isPersonVisible(PersonId('p3')), isTrue);
    expect(
      controller.resolutionFor(PersonId('p7'))!.primaryCode,
      RelationCode.son,
    );
    expect(controller.layout.nodes.length, layoutBefore.nodes.length);
  });

  test('selecting a hidden person expands branches hiding them and collapse/expand alone adds no history', () {
    final TreeController controller = TreeController(
      tree: ownedBase,
      initialCenterId: PersonId('p3'),
    );
    addTearDown(controller.dispose);
    final TreeLayout layoutBefore = controller.layout;

    expect(controller.collapseBranch(PersonId('p3')), isTrue);
    expect(controller.expandBranch(PersonId('p3')), isTrue);
    expect(controller.canGoBack, isFalse);

    expect(controller.collapseBranch(PersonId('p3')), isTrue);
    expect(controller.visibility.isPersonVisible(PersonId('p7')), isFalse);
    final TreeLayout collapsedLayout = controller.layout;
    expect(collapsedLayout.nodes.length, lessThan(layoutBefore.nodes.length));
    controller.selectCenter(PersonId('p7'));
    expect(controller.collapsedPersonIds, isEmpty);
    expect(controller.centerId, PersonId('p7'));
    expect(controller.visibility.isPersonVisible(PersonId('p7')), isTrue);
    expect(
      controller.resolutionFor(PersonId('p3'))!.primaryCode,
      RelationCode.father,
    );
    expect(controller.canGoBack, isTrue);
    final TreeLayout expandedLayout = controller.layout;
    expect(identical(expandedLayout, collapsedLayout), isFalse);
    expect(expandedLayout.nodes.length, layoutBefore.nodes.length);

    // Back restores the collapsed scene around p3; p7 becomes hidden again.
    expect(controller.goBack(), isTrue);
    expect(controller.centerId, PersonId('p3'));
    expect(controller.collapsedPersonIds, <PersonId>{PersonId('p3')});
    expect(controller.visibility.isPersonVisible(PersonId('p7')), isFalse);
    expect(controller.snapshot!.centerId, PersonId('p3'));
    expect(identical(controller.layout, expandedLayout), isFalse);
    expect(controller.layout.nodes.length, collapsedLayout.nodes.length);
  });

  test('restore clears the tree history; edits prune stale branches; metrics keep navigation state', () {
    final TreeController controller = TreeController(
      tree: ownedBase,
      initialCenterId: PersonId('p3'),
    );
    addTearDown(controller.dispose);
    controller.setZoom(1.5);
    controller.selectCenter(PersonId('p5'));
    controller.selectCenter(PersonId('p4'));
    expect(controller.canGoBack, isTrue);

    controller.restoreTree(ownedBase, restoreGeneration: 1);
    expect(controller.canGoBack, isFalse);
    expect(controller.goBack(), isFalse);
    expect(controller.centerId, PersonId('p4'));
    expect(controller.restoreGeneration, 1);
    expect(controller.zoom, 1.5);

    controller.selectCenter(PersonId('p5'));
    expect(controller.canGoBack, isTrue);
    expect(controller.goBack(), isTrue);
    expect(controller.centerId, PersonId('p4'));

    // Collapse p3, then remove its children so the collapsed root is pruned.
    controller.selectCenter(PersonId('p3'));
    expect(controller.collapseBranch(PersonId('p3')), isTrue);
    expect(controller.visibility.isPersonVisible(PersonId('p7')), isFalse);
    FamilyTree edited = ownedBase;
    for (final link in ownedBase.parentLinks) {
      if (link.parentId == PersonId('p3')) {
        edited = acceptedTree(edited.tryRemoveParentLink(link));
      }
    }
    controller.editTree(edited);
    expect(controller.tree, same(edited));
    expect(controller.centerId, PersonId('p3'));
    expect(controller.collapsedPersonIds, isEmpty);
    expect(controller.expandBranch(PersonId('p3')), isFalse);
    expect(controller.zoom, 1.5);
    expect(controller.visibility.hasChildren(PersonId('p3')), isFalse);

    // Metrics changes recompute the layout but keep zoom, center, branches
    // and history where still valid.
    controller.selectCenter(PersonId('p1'));
    expect(controller.centerId, PersonId('p1'));
    expect(controller.collapseBranch(PersonId('p1')), isTrue);
    expect(controller.centerId, PersonId('p1'));
    expect(controller.collapsedPersonIds, <PersonId>{PersonId('p1')});
    final TreeLayout layoutBefore = controller.layout;
    final int sequenceBefore = controller.requestSequence;
    controller.updateMetrics(
      const TreeLayoutMetrics(cardWidth: 160, cardHeight: 92, padding: 30),
    );
    expect(controller.metrics.cardWidth, 160);
    expect(identical(controller.layout, layoutBefore), isFalse);
    expect(controller.centerId, PersonId('p1'));
    expect(controller.zoom, 1.5);
    expect(controller.collapsedPersonIds, <PersonId>{PersonId('p1')});
    expect(controller.requestSequence, sequenceBefore);
    expect(controller.canGoBack, isTrue);
    for (int first = 0; first < controller.layout.nodes.length; first++) {
      for (
        int second = first + 1;
        second < controller.layout.nodes.length;
        second++
      ) {
        expect(
          controller.layout.nodes[first].bounds.overlaps(
            controller.layout.nodes[second].bounds,
          ),
          isFalse,
        );
      }
    }
    expect(controller.goBack(), isTrue);
    expect(controller.centerId, PersonId('p3'));
    expect(controller.collapsedPersonIds, isEmpty);
    expect(controller.zoom, 1.5);
  });

  test('missing owner keeps the valid center and returnToMe reports false', () {
    final TreeController controller = TreeController(
      tree: ownedBase,
      initialCenterId: PersonId('p3'),
    );
    addTearDown(controller.dispose);
    controller.selectCenter(PersonId('p5'));
    expect(controller.ownerId, PersonId('p3'));
    expect(controller.canReturnToMe, isTrue);

    final FamilyTree ownerless = _withOwner(ownedBase, null);
    controller.editTree(ownerless);
    expect(controller.ownerId, isNull);
    expect(controller.canReturnToMe, isFalse);
    expect(controller.centerId, PersonId('p5'));
    expect(controller.snapshot!.centerId, PersonId('p5'));
    expect(controller.returnToMe(), isFalse);
    expect(controller.centerId, PersonId('p5'));
    expect(
      controller.resolutionFor(PersonId('p7'))!.primaryCode,
      RelationCode.brothersSon,
    );
  });

  test('each tree keeps an independent scene history across replacements', () {
    final TreeController controller = TreeController(
      tree: ownedBase,
      initialCenterId: PersonId('p3'),
    );
    addTearDown(controller.dispose);
    controller.selectCenter(PersonId('p5'));
    expect(controller.canGoBack, isTrue);
    expect(controller.snapshot!.centerId, PersonId('p5'));

    // Replacing the displayed tree exposes only that tree's own history.
    final FamilyTree other = multiMarriageTree();
    controller.replaceTree(other, initialCenterId: PersonId('g1'));
    expect(controller.tree.id, other.id);
    expect(controller.canGoBack, isFalse);
    expect(controller.goBack(), isFalse);
    expect(controller.centerId, PersonId('g1'));

    // History recorded in the second tree pops independently.
    controller.selectCenter(PersonId('w2'));
    expect(controller.canGoBack, isTrue);
    expect(controller.goBack(), isTrue);
    expect(controller.centerId, PersonId('g1'));
    expect(controller.canGoBack, isFalse);

    // Returning to the first tree still has its own previous scene, while no
    // scene from the second tree leaks into it.
    controller.replaceTree(ownedBase, initialCenterId: PersonId('p5'));
    expect(controller.centerId, PersonId('p5'));
    expect(controller.canGoBack, isTrue);
    expect(controller.goBack(), isTrue);
    expect(controller.centerId, PersonId('p3'));
    expect(controller.snapshot!.centerId, PersonId('p3'));
    expect(
      controller.resolutionFor(PersonId('p4'))!.primaryCode,
      RelationCode.fullBrother,
    );
    expect(controller.canGoBack, isFalse);
  });

  test('repeated occurrences of one person are hidden or shown together and share the center', () {
    final FamilyTree tree = multiMarriageTree();
    final TreeController controller = TreeController(
      tree: tree,
      initialCenterId: PersonId('g1'),
    );
    addTearDown(controller.dispose);
    final TreeLayout layoutBefore = controller.layout;
    final List<NodePosition> f1Occurrences = layoutBefore.registry
        .occurrencesOf(PersonId('f1'));
    expect(f1Occurrences.length, greaterThanOrEqualTo(2));

    expect(controller.collapseBranch(PersonId('g1')), isTrue);
    expect(controller.visibility.isPersonVisible(PersonId('f1')), isFalse);
    for (final NodePosition occurrence in f1Occurrences) {
      expect(
        controller.visibility.isOccurrenceVisible(occurrence.occurrenceId),
        isFalse,
      );
    }
    final TreeLayout collapsedLayout = controller.layout;
    expect(identical(collapsedLayout, layoutBefore), isFalse);
    expect(collapsedLayout.nodes.length, lessThan(layoutBefore.nodes.length));

    expect(controller.expandBranch(PersonId('g1')), isTrue);
    expect(controller.visibility.isPersonVisible(PersonId('f1')), isTrue);
    for (final NodePosition occurrence in f1Occurrences) {
      expect(
        controller.visibility.isOccurrenceVisible(occurrence.occurrenceId),
        isTrue,
      );
      expect(
        layoutBefore.registry.personOfOccurrence(occurrence.occurrenceId),
        PersonId('f1'),
      );
    }
    final TreeLayout expandedLayout = controller.layout;
    expect(expandedLayout.nodes.length, layoutBefore.nodes.length);
    controller.selectCenter(PersonId('f1'));
    expect(controller.centerId, PersonId('f1'));
    expect(controller.snapshot!.centerId, PersonId('f1'));
    expect(
      controller.resolutionFor(PersonId('c1'))!.primaryCode,
      RelationCode.son,
    );
    expect(identical(controller.layout, expandedLayout), isFalse);
    expect(controller.layout.centerId, PersonId('f1'));
  });
}
