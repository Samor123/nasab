import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/resolution/relation_explainer.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

PerspectiveRequest _request(
  FamilyTree tree, {
  String center = 'p7',
  int sequence = 1,
  int revision = 0,
  int restore = 0,
}) => PerspectiveRequest(
  treeId: tree.id,
  restoreGeneration: restore,
  dataRevision: revision,
  centerId: PersonId(center),
  requestSequence: sequence,
);

PerspectiveSnapshot _snapshot(FamilyTree tree, {String center = 'p7'}) =>
    const PerspectiveComputer().compute(tree, _request(tree, center: center));

KinshipResolution _resolve(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target));

void main() {
  late FamilyTree base;
  late FamilyTree affinity;

  setUpAll(() {
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
  });

  group('RelationExplanationSelection', () {
    test(
      'captures both endpoints and resolves only against the exact request',
      () {
        final PerspectiveRequest request = _request(base);
        final PerspectiveSnapshot snapshot = _snapshot(base);
        final RelationExplanationSelection selection =
            RelationExplanationSelection.open(
              snapshot: snapshot,
              targetId: PersonId('p4'),
            );

        expect(selection.request, request);
        expect(selection.centerId, PersonId('p7'));
        expect(selection.targetId, PersonId('p4'));
        expect(selection.selectedExplanationIndex, 0);
        expect(
          selection.resolutionIn(snapshot),
          same(snapshot.resolutionFor(PersonId('p4'))),
        );
        expect(selection.matches(request), isTrue);

        final RelationExplanationSelection otherIndex = selection.copyWith(
          selectedExplanationIndex: 1,
        );
        expect(otherIndex.selectedExplanationIndex, 1);
        expect(otherIndex.request, selection.request);
        expect(otherIndex.targetId, selection.targetId);
        expect(otherIndex, isNot(selection));
      },
    );

    test(
      'rejects any change in the five request parts or another snapshot',
      () {
        final RelationExplanationSelection selection =
            RelationExplanationSelection.open(
              snapshot: _snapshot(base),
              targetId: PersonId('p4'),
            );
        final PerspectiveRequest otherTreeRequest = PerspectiveRequest(
          treeId: FamilyTreeId('other-tree'),
          restoreGeneration: 0,
          dataRevision: 0,
          centerId: PersonId('p7'),
          requestSequence: 1,
        );
        for (final PerspectiveRequest changed in <PerspectiveRequest>[
          otherTreeRequest,
          _request(base, center: 'p3'),
          _request(base, sequence: 2),
          _request(base, revision: 1),
          _request(base, restore: 1),
        ]) {
          expect(selection.matches(changed), isFalse, reason: '$changed');
        }

        final PerspectiveSnapshot otherCenterSnapshot = _snapshot(
          base,
          center: 'p3',
        );
        expect(selection.resolutionIn(otherCenterSnapshot), isNull);
        expect(selection.resolutionIn(null), isNull);
      },
    );

    test('rejects the center, unknown targets and negative indices', () {
      final PerspectiveSnapshot snapshot = _snapshot(base);
      expect(
        () => RelationExplanationSelection.open(
          snapshot: snapshot,
          targetId: PersonId('p7'),
        ),
        throwsArgumentError,
      );
      expect(
        () => RelationExplanationSelection.open(
          snapshot: snapshot,
          targetId: PersonId('missing'),
        ),
        throwsArgumentError,
      );
      expect(
        () => RelationExplanationSelection(
          request: _request(base),
          targetId: PersonId('p4'),
          selectedExplanationIndex: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => RelationExplanationSelection(
          request: _request(base),
          targetId: PersonId('p7'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('RelationPathHighlight', () {
    test(
      'maps each Omar to Khalid evidence to its own people and parent routes',
      () {
        final TreeLayout layout = TreeLayout.compute(base);
        final KinshipResolution resolution = _resolve(base, 'p7', 'p4');
        expect(resolution.explanations, hasLength(2));

        final RelationPathHighlight throughGrandfather =
            RelationPathHighlight.forExplanation(
              layout,
              resolution.explanations[0],
            );
        final RelationPathHighlight throughGrandmother =
            RelationPathHighlight.forExplanation(
              layout,
              resolution.explanations[1],
            );

        expect(throughGrandfather.personIds, <PersonId>{
          PersonId('p7'),
          PersonId('p3'),
          PersonId('p1'),
          PersonId('p4'),
        });
        expect(throughGrandmother.personIds, <PersonId>{
          PersonId('p7'),
          PersonId('p3'),
          PersonId('p2'),
          PersonId('p4'),
        });
        expect(throughGrandfather.edgeIds, hasLength(3));
        expect(throughGrandmother.edgeIds, hasLength(3));
        expect(
          throughGrandfather.edgeIds.difference(throughGrandmother.edgeIds),
          hasLength(2),
        );
        expect(
          throughGrandmother.edgeIds.difference(throughGrandfather.edgeIds),
          hasLength(2),
        );
        final Set<LayoutEdgeId> allEdgeIds = <LayoutEdgeId>{
          for (final LayoutEdgeRoute route in layout.edges) route.id,
        };
        expect(allEdgeIds, containsAll(throughGrandfather.edgeIds));
        expect(allEdgeIds, containsAll(throughGrandmother.edgeIds));
        for (final RelationExplanationStep step
            in resolution.explanations[0].steps) {
          final String childId = step.parentLink!.childId.value;
          final String parentId = step.parentLink!.parentId.value;
          expect(
            throughGrandfather.edgeIds.any(
              (LayoutEdgeId id) =>
                  id.value.contains('parent:$childId:$parentId:'),
            ),
            isTrue,
            reason: '$childId -> $parentId',
          );
        }
        expect(throughGrandfather, isNot(throughGrandmother));
      },
    );

    test(
      'highlights union routes and people for the two B02 affinity paths',
      () {
        final TreeLayout layout = TreeLayout.compute(affinity);
        final KinshipResolution resolution = _resolve(affinity, 'p1', 'p5');
        expect(resolution.explanations, hasLength(2));

        final RelationPathHighlight sisterHusband =
            RelationPathHighlight.forExplanation(
              layout,
              resolution.explanations[0],
            );
        final RelationPathHighlight wifesSisterHusband =
            RelationPathHighlight.forExplanation(
              layout,
              resolution.explanations[1],
            );

        expect(sisterHusband.personIds, <PersonId>{
          PersonId('p1'),
          PersonId('p6'),
          PersonId('p3'),
          PersonId('p5'),
        });
        expect(wifesSisterHusband.personIds, <PersonId>{
          PersonId('p1'),
          PersonId('p2'),
          PersonId('p7'),
          PersonId('p4'),
          PersonId('p5'),
        });
        LayoutEdgeId unionEdge(String unionId) => layout.unionEdges
            .singleWhere(
              (UnionEdgeRoute route) => route.union.id.value == unionId,
            )
            .id;
        expect(sisterHusband.edgeIds, contains(unionEdge('u2')));
        expect(sisterHusband.edgeIds, isNot(contains(unionEdge('u1'))));
        expect(sisterHusband.edgeIds, isNot(contains(unionEdge('u3'))));
        expect(wifesSisterHusband.edgeIds, contains(unionEdge('u1')));
        expect(wifesSisterHusband.edgeIds, contains(unionEdge('u3')));
        expect(wifesSisterHusband.edgeIds, isNot(contains(unionEdge('u2'))));
        expect(sisterHusband.edgeIds, isNot(wifesSisterHusband.edgeIds));
      },
    );

    test(
      'declaration-only explanations highlight both endpoints with no edge',
      () {
        FamilyTree tree = testTree(
          id: 'claim_only',
          people: <Person>[
            testPerson('me', sex: PersonSex.male, name: 'أحمد'),
            testPerson('uncle', sex: PersonSex.male, name: 'سعيد'),
          ],
        );
        tree = acceptedTree(
          tree.tryAddClaim(
            testClaim(
              'c1',
              subjectId: 'me',
              relativeId: 'uncle',
              relation: ClaimRelation.maternalUncle,
            ),
          ),
        );
        final TreeLayout layout = TreeLayout.compute(tree);
        final KinshipResolution resolution = _resolve(tree, 'me', 'uncle');
        final RelationExplanation explanation = resolution.explanations.single;
        expect(explanation.isClaimOnly, isTrue);
        final RelationPathHighlight highlight =
            RelationPathHighlight.forExplanation(layout, explanation);
        expect(highlight.personIds, <PersonId>{
          PersonId('me'),
          PersonId('uncle'),
        });
        expect(highlight.edgeIds, isEmpty);
        expect(
          highlight,
          RelationPathHighlight.endpoints(PersonId('me'), PersonId('uncle')),
        );
        expect(highlight.isEmpty, isFalse);
        expect(RelationPathHighlight.empty().isEmpty, isTrue);
      },
    );
  });
}
