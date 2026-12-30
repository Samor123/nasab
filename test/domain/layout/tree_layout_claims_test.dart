import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import '../../support/kinship_builders.dart';

int _gen(TreeLayout layout, String personId) =>
    layout.primaryOccurrenceOf(PersonId(personId))!.generation;

TreeLayout _layoutOf(FamilyTree tree) => TreeLayout.compute(tree);

void main() {
  group('F13 claim-aware layout', () {
    test('isolated sibling with declared, verified or needsConfirmation join the center row', () {
      for (final ClaimStatus status in <ClaimStatus>[
        ClaimStatus.declared,
        ClaimStatus.verified,
        ClaimStatus.needsConfirmation,
      ]) {
        final FamilyTree tree = testTree(
          id: 'sibling-${status.name}',
          people: <Person>[
            testPerson('parent', sex: PersonSex.male, name: 'الأب'),
            testPerson('center', sex: PersonSex.male, name: 'المركز'),
            testPerson('sister', sex: PersonSex.female, name: 'الأخت'),
          ],
          parentLinks: <ParentLink>[fatherLink('parent', 'center')],
          claims: <RelationClaim>[
            testClaim(
              'claim-1',
              subjectId: 'center',
              relativeId: 'sister',
              relation: ClaimRelation.sisterUnspecified,
              status: status,
            ),
          ],
        );
        final TreeLayout layout = _layoutOf(tree);
        expect(_gen(layout, 'center'), 1);
        expect(_gen(layout, 'sister'), 1, reason: status.name);
        expect(_gen(layout, 'parent'), 0);
        expect(layout.edges, hasLength(1));
        expect(layout.edges.single.id.value, startsWith('parent:'));
      }
    });

    test(
      'sibling claim moves a whole component: spouse and children together',
      () {
        final FamilyTree tree = testTree(
          id: 'sibling-component',
          people: <Person>[
            testPerson('parent', sex: PersonSex.male, name: 'الأب'),
            testPerson('center', sex: PersonSex.male, name: 'المركز'),
            testPerson('sister', sex: PersonSex.female, name: 'الأخت'),
            testPerson('spouse', sex: PersonSex.male, name: 'الزوج'),
            testPerson('child', sex: PersonSex.male, name: 'الابن'),
          ],
          parentLinks: <ParentLink>[
            fatherLink('parent', 'center'),
            fatherLink('spouse', 'child'),
            motherLink('sister', 'child'),
          ],
          unions: <UnionPeriod>[testUnion('u1', 'sister', 'spouse')],
          claims: <RelationClaim>[
            testClaim(
              'claim-1',
              subjectId: 'center',
              relativeId: 'sister',
              relation: ClaimRelation.sisterUnspecified,
            ),
          ],
        );
        final TreeLayout layout = _layoutOf(tree);
        expect(_gen(layout, 'parent'), 0);
        expect(_gen(layout, 'center'), 1);
        expect(_gen(layout, 'sister'), 1);
        expect(_gen(layout, 'spouse'), 1);
        expect(_gen(layout, 'child'), 2);
        final NodePosition sister = layout.primaryOccurrenceOf(
          PersonId('sister'),
        )!;
        final NodePosition spouse = layout.primaryOccurrenceOf(
          PersonId('spouse'),
        )!;
        expect(sister.generation, spouse.generation);
        expect(sister.bounds.overlaps(spouse.bounds), isFalse);
        // No new edges from claims: 3 links and 1 union only.
        expect(layout.edges, hasLength(4));
        expect(layout.edges.whereType<ParentChildEdgeRoute>(), hasLength(3));
        expect(layout.edges.whereType<UnionEdgeRoute>(), hasLength(1));
      },
    );

    test(
      'all six uncle/aunt claims place the relative one row above the center',
      () {
        const List<ClaimRelation> uncleAuntClaims = <ClaimRelation>[
          ClaimRelation.paternalUncle,
          ClaimRelation.paternalAunt,
          ClaimRelation.fatherSiblingUnspecified,
          ClaimRelation.maternalUncle,
          ClaimRelation.maternalAunt,
          ClaimRelation.motherSiblingUnspecified,
        ];
        for (final ClaimRelation relation in uncleAuntClaims) {
          final PersonSex relativeSex =
              relation == ClaimRelation.paternalAunt ||
                  relation == ClaimRelation.maternalAunt
              ? PersonSex.female
              : PersonSex.male;
          final FamilyTree tree = testTree(
            id: 'uncle-${relation.name}',
            people: <Person>[
              testPerson('center', sex: PersonSex.male, name: 'المركز'),
              testPerson('uncle', sex: relativeSex, name: 'القريب'),
            ],
            claims: <RelationClaim>[
              testClaim(
                'claim-1',
                subjectId: 'center',
                relativeId: 'uncle',
                relation: relation,
              ),
            ],
          );
          final TreeLayout layout = _layoutOf(tree);
          expect(
            _gen(layout, 'uncle'),
            _gen(layout, 'center') - 1,
            reason: relation.name,
          );
          expect(_gen(layout, 'uncle'), 0, reason: 'min normalized to 0');
          expect(_gen(layout, 'center'), 1);
          expect(layout.edges, isEmpty);
        }
      },
    );

    test('underReview claims have no effect on generations', () {
      final FamilyTree withoutClaim = testTree(
        id: 'under-review',
        people: <Person>[
          testPerson('parent', sex: PersonSex.male, name: 'الأب'),
          testPerson('center', sex: PersonSex.male, name: 'المركز'),
          testPerson('sister', sex: PersonSex.female, name: 'الأخت'),
        ],
        parentLinks: <ParentLink>[fatherLink('parent', 'center')],
      );
      final FamilyTree withReview = testTree(
        id: 'under-review',
        people: withoutClaim.people,
        parentLinks: withoutClaim.parentLinks,
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'center',
            relativeId: 'sister',
            // Recorded target sex contradicts "brother", so reconcile keeps
            // this claim under review and layout must ignore it.
            relation: ClaimRelation.maternalBrother,
            status: ClaimStatus.underReview,
          ),
        ],
      );
      final TreeLayout baseline = _layoutOf(withoutClaim);
      final TreeLayout reviewed = _layoutOf(withReview);
      expect(_gen(reviewed, 'sister'), _gen(baseline, 'sister'));
      expect(_gen(reviewed, 'sister'), 0);
      expect(_gen(reviewed, 'center'), 1);
    });

    test('conflicting claims use canonical order independent of list and people order', () {
      FamilyTree build({required bool reverse}) {
        final List<Person> people = <Person>[
          testPerson('a', sex: PersonSex.male, name: 'أ'),
          testPerson('b', sex: PersonSex.male, name: 'ب'),
        ];
        final List<RelationClaim> claims = <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullBrother,
          ),
          testClaim(
            'claim-2',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.paternalUncle,
          ),
        ];
        return testTree(
          id: 'conflict-order',
          people: reverse ? people.reversed.toList() : people,
          claims: reverse ? claims.reversed.toList() : claims,
        );
      }

      final TreeLayout forward = _layoutOf(build(reverse: false));
      final TreeLayout reversed = _layoutOf(build(reverse: true));
      // Sibling (relation.index 0) sorts before uncle (index >= 12), so the
      // delta-0 constraint wins and both stay on the same generation.
      expect(_gen(forward, 'a'), _gen(forward, 'b'));
      expect(_gen(reversed, 'a'), _gen(reversed, 'b'));
      expect(_gen(forward, 'a'), 0);
      expect(_gen(reversed, 'a'), 0);
      expect(
        forward.nodes.map((NodePosition n) => (n.personId, n.generation)),
        reversed.nodes.map((NodePosition n) => (n.personId, n.generation)),
      );
      expect(forward.registry.people, reversed.registry.people);
    });

    test('soft claim conflicting with a hard constraint is ignored', () {
      final FamilyTree hard = testTree(
        id: 'hard-conflict',
        people: <Person>[
          testPerson('p', sex: PersonSex.male, name: 'الجد'),
          testPerson('c', sex: PersonSex.male, name: 'الأب'),
          testPerson('t', sex: PersonSex.male, name: 'الابن'),
        ],
        parentLinks: <ParentLink>[fatherLink('p', 'c'), fatherLink('c', 't')],
      );
      final FamilyTree withClaim = testTree(
        id: 'hard-conflict',
        people: hard.people,
        parentLinks: hard.parentLinks,
        claims: <RelationClaim>[
          testClaim(
            'claim-1',
            subjectId: 'c',
            relativeId: 't',
            relation: ClaimRelation.paternalUncle,
          ),
        ],
      );
      final TreeLayout without = _layoutOf(hard);
      final TreeLayout withConflict = _layoutOf(withClaim);
      expect(_gen(without, 'p'), 0);
      expect(_gen(without, 'c'), 1);
      expect(_gen(without, 't'), 2);
      for (final String id in <String>['p', 'c', 't']) {
        expect(_gen(withConflict, id), _gen(without, id));
      }
    });

    test(
      'F5 fallback path ignores all claims and keeps the parent-only exception',
      () {
        FamilyTree build({required bool withClaim}) => testTree(
          id: 'fallback',
          people: <Person>[
            testPerson('gf', sex: PersonSex.male, name: 'الجد'),
            testPerson('mother', sex: PersonSex.female, name: 'الأم'),
            testPerson('uncle', sex: PersonSex.male, name: 'العم'),
            testPerson('niece', sex: PersonSex.female, name: 'بنت'),
            testPerson('p', sex: PersonSex.male, name: 'والد'),
            testPerson('x', sex: PersonSex.male, name: 'س'),
            testPerson('y', sex: PersonSex.female, name: 'ص'),
          ],
          parentLinks: <ParentLink>[
            fatherLink('gf', 'uncle'),
            fatherLink('gf', 'mother'),
            motherLink('mother', 'niece'),
            fatherLink('p', 'x'),
          ],
          unions: <UnionPeriod>[testUnion('u1', 'uncle', 'niece')],
          claims: withClaim
              ? <RelationClaim>[
                  testClaim(
                    'claim-1',
                    subjectId: 'x',
                    relativeId: 'y',
                    relation: ClaimRelation.sisterUnspecified,
                  ),
                ]
              : const <RelationClaim>[],
        );
        final TreeLayout baseline = _layoutOf(build(withClaim: false));
        final TreeLayout claimed = _layoutOf(build(withClaim: true));
        // The cross-generational uncle-niece union makes exact generations
        // conflict, so the fallback path runs and ignores the sibling claim.
        expect(_gen(baseline, 'y'), 0);
        expect(_gen(claimed, 'y'), 0);
        for (final String id in <String>[
          'gf',
          'mother',
          'uncle',
          'niece',
          'p',
          'x',
          'y',
        ]) {
          expect(_gen(claimed, id), _gen(baseline, id), reason: id);
        }
      },
    );

    test(
      'each final component is normalized to min 0 and spouse rows stay intact',
      () {
        final FamilyTree tree = testTree(
          id: 'components',
          people: <Person>[
            testPerson('p', sex: PersonSex.male, name: 'أب'),
            testPerson('c', sex: PersonSex.male, name: 'ابن'),
            testPerson('s', sex: PersonSex.female, name: 'أخت'),
            testPerson('q', sex: PersonSex.male, name: 'أب 2'),
            testPerson('d', sex: PersonSex.male, name: 'ابن 2'),
            testPerson('u', sex: PersonSex.male, name: 'عم'),
            testPerson('w', sex: PersonSex.female, name: 'زوجة'),
            testPerson('h', sex: PersonSex.male, name: 'زوج'),
          ],
          parentLinks: <ParentLink>[fatherLink('p', 'c'), fatherLink('q', 'd')],
          unions: <UnionPeriod>[testUnion('u1', 'w', 'h')],
          claims: <RelationClaim>[
            testClaim(
              'claim-1',
              subjectId: 'c',
              relativeId: 's',
              relation: ClaimRelation.sisterUnspecified,
            ),
            testClaim(
              'claim-2',
              subjectId: 'd',
              relativeId: 'u',
              relation: ClaimRelation.paternalUncle,
            ),
          ],
        );
        final TreeLayout layout = _layoutOf(tree);
        expect(_gen(layout, 'p'), 0);
        expect(_gen(layout, 'c'), 1);
        expect(_gen(layout, 's'), 1);
        expect(_gen(layout, 'q'), 0);
        expect(_gen(layout, 'd'), 1);
        expect(_gen(layout, 'u'), 0);
        expect(_gen(layout, 'w'), 0);
        expect(_gen(layout, 'h'), 0);
        for (final NodePosition node in layout.nodes) {
          expect(node.generation, greaterThanOrEqualTo(0));
        }
        // Claims added no edges.
        expect(layout.edges.whereType<ParentChildEdgeRoute>(), hasLength(2));
        expect(layout.edges.whereType<UnionEdgeRoute>(), hasLength(1));
      },
    );

    test(
      'layout computation leaves the tree, kinship and evidence unchanged',
      () {
        final FamilyTree tree = testTree(
          id: 'unchanged',
          people: <Person>[
            testPerson('parent', sex: PersonSex.male, name: 'الأب'),
            testPerson('center', sex: PersonSex.male, name: 'المركز'),
            testPerson('sister', sex: PersonSex.female, name: 'الأخت'),
          ],
          parentLinks: <ParentLink>[fatherLink('parent', 'center')],
          claims: <RelationClaim>[
            testClaim(
              'claim-1',
              subjectId: 'parent',
              relativeId: 'sister',
              relation: ClaimRelation.sisterUnspecified,
            ),
          ],
        );
        List<Object> snapshot() => KinshipEngine(tree)
            .resolve(centerId: PersonId('center'), targetId: PersonId('sister'))
            .meanings
            .map((RelationMeaning meaning) => (meaning.code, meaning.evidence))
            .toList();
        final List<Object> before = snapshot();
        final TreeLayout layout = _layoutOf(tree);
        final List<Object> after = snapshot();
        expect(after, before);
        expect(tree.claims, hasLength(1));
        expect(tree.parentLinks, hasLength(1));
        expect(layout.parentChildEdges, hasLength(1));
        expect(layout.edges, hasLength(1));
      },
    );
  });
}
