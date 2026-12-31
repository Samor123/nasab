import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/rules/claim_sibling_bridge_index.dart';

import '../../support/kinship_builders.dart';

const List<ClaimRelation> _siblingRelations = <ClaimRelation>[
  ClaimRelation.fullBrother,
  ClaimRelation.fullSister,
  ClaimRelation.fullSiblingUnspecified,
  ClaimRelation.paternalBrother,
  ClaimRelation.paternalSister,
  ClaimRelation.paternalSiblingUnspecified,
  ClaimRelation.maternalBrother,
  ClaimRelation.maternalSister,
  ClaimRelation.maternalSiblingUnspecified,
  ClaimRelation.brotherUnspecified,
  ClaimRelation.sisterUnspecified,
  ClaimRelation.siblingUnspecified,
];

SiblingKind _expectedKind(ClaimRelation relation) => switch (relation) {
  ClaimRelation.fullBrother ||
  ClaimRelation.fullSister ||
  ClaimRelation.fullSiblingUnspecified => SiblingKind.full,
  ClaimRelation.paternalBrother ||
  ClaimRelation.paternalSister ||
  ClaimRelation.paternalSiblingUnspecified => SiblingKind.paternal,
  ClaimRelation.maternalBrother ||
  ClaimRelation.maternalSister ||
  ClaimRelation.maternalSiblingUnspecified => SiblingKind.maternal,
  _ => SiblingKind.unspecified,
};

FamilyTree _tree({
  required List<Person> people,
  List<ParentLink> links = const <ParentLink>[],
  List<RelationClaim> claims = const <RelationClaim>[],
}) => testTree(
  id: 'bridge-index',
  people: people,
  parentLinks: links,
  claims: claims,
);

void main() {
  group('ClaimSiblingBridgeIndex.mergedBridge', () {
    test('all twelve sibling relations map to the expected kind across accepted statuses, sources and directions', () {
      for (final ClaimRelation relation in _siblingRelations) {
        for (final ClaimStatus status in <ClaimStatus>[
          ClaimStatus.declared,
          ClaimStatus.verified,
          ClaimStatus.needsConfirmation,
        ]) {
          for (final ClaimSource source in ClaimSource.values) {
            final DeclaredSiblingBridge? forward =
                ClaimSiblingBridgeIndex.mergedBridge(
                  firstPersonId: PersonId('a'),
                  secondPersonId: PersonId('b'),
                  claims: <RelationClaim>[
                    testClaim(
                      'c1',
                      subjectId: 'a',
                      relativeId: 'b',
                      relation: relation,
                      status: status,
                      source: source,
                    ),
                  ],
                );
            expect(
              forward,
              isNotNull,
              reason: '${relation.name} $status $source',
            );
            expect(forward!.firstPersonId, PersonId('a'));
            expect(forward.secondPersonId, PersonId('b'));
            expect(forward.kind, _expectedKind(relation));
            expect(forward.claimIds, <ClaimId>[ClaimId('c1')]);

            final DeclaredSiblingBridge? reverse =
                ClaimSiblingBridgeIndex.mergedBridge(
                  firstPersonId: PersonId('a'),
                  secondPersonId: PersonId('b'),
                  claims: <RelationClaim>[
                    testClaim(
                      'c1',
                      subjectId: 'b',
                      relativeId: 'a',
                      relation: relation,
                      status: status,
                      source: source,
                    ),
                  ],
                );
            expect(reverse, forward, reason: 'reverse ${relation.name}');
          }
        }
      }
    });

    test('underReview claims are excluded before merging', () {
      for (final ClaimRelation relation in _siblingRelations) {
        for (final ClaimSource source in ClaimSource.values) {
          for (final bool reverse in <bool>[false, true]) {
            expect(
              ClaimSiblingBridgeIndex.mergedBridge(
                firstPersonId: PersonId('a'),
                secondPersonId: PersonId('b'),
                claims: <RelationClaim>[
                  testClaim(
                    'c1',
                    subjectId: reverse ? 'b' : 'a',
                    relativeId: reverse ? 'a' : 'b',
                    relation: relation,
                    status: ClaimStatus.underReview,
                    source: source,
                  ),
                ],
              ),
              isNull,
              reason: '${relation.name} $source $reverse',
            );
          }
        }
      }
    });

    test('an underReview claim on the same pair does not cancel a valid declaration', () {
      final DeclaredSiblingBridge? bridge =
          ClaimSiblingBridgeIndex.mergedBridge(
            firstPersonId: PersonId('a'),
            secondPersonId: PersonId('b'),
            claims: <RelationClaim>[
              testClaim(
                'c1',
                subjectId: 'a',
                relativeId: 'b',
                relation: ClaimRelation.brotherUnspecified,
                status: ClaimStatus.declared,
              ),
              testClaim(
                'c2',
                subjectId: 'b',
                relativeId: 'a',
                relation: ClaimRelation.fullSister,
                status: ClaimStatus.underReview,
              ),
            ],
          );
      expect(bridge, isNotNull);
      expect(bridge!.kind, SiblingKind.unspecified);
      expect(bridge.claimIds, <ClaimId>[ClaimId('c1')]);
    });

    test('specified kinds absorb unspecified claims and collect every source id sorted', () {
      final DeclaredSiblingBridge? bridge =
          ClaimSiblingBridgeIndex.mergedBridge(
            firstPersonId: PersonId('b'),
            secondPersonId: PersonId('a'),
            claims: <RelationClaim>[
              testClaim(
                'claim-3',
                subjectId: 'a',
                relativeId: 'b',
                relation: ClaimRelation.brotherUnspecified,
              ),
              testClaim(
                'claim-1',
                subjectId: 'b',
                relativeId: 'a',
                relation: ClaimRelation.fullBrother,
              ),
              testClaim(
                'claim-2',
                subjectId: 'a',
                relativeId: 'b',
                relation: ClaimRelation.sisterUnspecified,
                status: ClaimStatus.needsConfirmation,
              ),
            ],
          );
      expect(bridge, isNotNull);
      expect(bridge!.firstPersonId, PersonId('a'));
      expect(bridge.secondPersonId, PersonId('b'));
      expect(bridge.kind, SiblingKind.full);
      expect(bridge.claimIds, <ClaimId>[
        ClaimId('claim-1'),
        ClaimId('claim-2'),
        ClaimId('claim-3'),
      ]);
    });

    test('conflicting specified kinds never produce a bridge', () {
      final List<(ClaimRelation, ClaimRelation)> pairs =
          <(ClaimRelation, ClaimRelation)>[
            (ClaimRelation.fullBrother, ClaimRelation.paternalBrother),
            (ClaimRelation.fullSister, ClaimRelation.maternalSister),
            (ClaimRelation.paternalBrother, ClaimRelation.maternalSister),
          ];
      for (final (ClaimRelation first, ClaimRelation second) in pairs) {
        expect(
          ClaimSiblingBridgeIndex.mergedBridge(
            firstPersonId: PersonId('a'),
            secondPersonId: PersonId('b'),
            claims: <RelationClaim>[
              testClaim('c1', subjectId: 'a', relativeId: 'b', relation: first),
              testClaim(
                'c2',
                subjectId: 'b',
                relativeId: 'a',
                relation: second,
              ),
            ],
          ),
          isNull,
          reason: '${first.name} + ${second.name}',
        );
      }
    });

    test(
      'non-sibling relations, unrelated pairs and self pairs are ignored',
      () {
        expect(
          ClaimSiblingBridgeIndex.mergedBridge(
            firstPersonId: PersonId('a'),
            secondPersonId: PersonId('b'),
            claims: <RelationClaim>[
              testClaim(
                'c1',
                subjectId: 'a',
                relativeId: 'b',
                relation: ClaimRelation.maternalUncle,
              ),
              testClaim(
                'c2',
                subjectId: 'c',
                relativeId: 'd',
                relation: ClaimRelation.brotherUnspecified,
              ),
            ],
          ),
          isNull,
        );
        expect(
          ClaimSiblingBridgeIndex.mergedBridge(
            firstPersonId: PersonId('a'),
            secondPersonId: PersonId('a'),
            claims: <RelationClaim>[
              testClaim(
                'c1',
                subjectId: 'a',
                relativeId: 'a',
                relation: ClaimRelation.brotherUnspecified,
              ),
            ],
          ),
          isNull,
        );
      },
    );
  });

  group('ClaimSiblingBridgeIndex.forTree', () {
    test('builds one canonical bridge per eligible pair with sorted sources and adjacency', () {
      final FamilyTree tree = _tree(
        people: <Person>[
          testPerson('b', sex: PersonSex.male),
          testPerson('a', sex: PersonSex.male),
          testPerson('c', sex: PersonSex.male),
        ],
        claims: <RelationClaim>[
          testClaim(
            'claim-2',
            subjectId: 'b',
            relativeId: 'a',
            relation: ClaimRelation.brotherUnspecified,
          ),
          testClaim(
            'claim-1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.brotherUnspecified,
          ),
          testClaim(
            'claim-3',
            subjectId: 'c',
            relativeId: 'a',
            relation: ClaimRelation.paternalBrother,
          ),
        ],
      );
      final ClaimSiblingBridgeIndex index = ClaimSiblingBridgeIndex.forTree(
        tree,
      );
      expect(index.bridges, hasLength(2));
      expect(index.bridges.first.firstPersonId, PersonId('a'));
      expect(index.bridges.first.secondPersonId, PersonId('b'));
      expect(index.bridges.first.claimIds, <ClaimId>[
        ClaimId('claim-1'),
        ClaimId('claim-2'),
      ]);
      expect(index.bridges.last.firstPersonId, PersonId('a'));
      expect(index.bridges.last.secondPersonId, PersonId('c'));
      expect(
        index.bridgeBetween(PersonId('b'), PersonId('a')),
        index.bridges.first,
      );
      expect(
        index
            .bridgesFor(PersonId('a'))
            .map((DeclaredSiblingBridge b) => b.otherSide(PersonId('a'))),
        <PersonId?>[PersonId('b'), PersonId('c')],
      );
      expect(index.bridgesFor(PersonId('b')), <DeclaredSiblingBridge>[
        index.bridges.first,
      ]);
      expect(index.bridgesFor(PersonId('c')), <DeclaredSiblingBridge>[
        index.bridges.last,
      ]);
      expect(index.bridgesFor(PersonId('unknown')), isEmpty);
    });

    test('excludes direct parent links, indirect ancestors, co-parents and shared confirmed parents', () {
      // Direct parent link between claim endpoints.
      final FamilyTree direct = _tree(
        people: <Person>[
          testPerson('m', sex: PersonSex.female),
          testPerson('c', sex: PersonSex.male),
        ],
        links: <ParentLink>[motherLink('m', 'c')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'm',
            relativeId: 'c',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      expect(ClaimSiblingBridgeIndex.forTree(direct).bridges, isEmpty);

      // Indirect ancestor relation.
      final FamilyTree ancestor = _tree(
        people: <Person>[
          testPerson('gp', sex: PersonSex.male),
          testPerson('p', sex: PersonSex.male),
          testPerson('g', sex: PersonSex.male),
        ],
        links: <ParentLink>[fatherLink('gp', 'p'), fatherLink('p', 'g')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'gp',
            relativeId: 'g',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      expect(ClaimSiblingBridgeIndex.forTree(ancestor).bridges, isEmpty);

      // Co-parents of one confirmed child.
      final FamilyTree coParents = _tree(
        people: <Person>[
          testPerson('f', sex: PersonSex.male),
          testPerson('m', sex: PersonSex.female),
          testPerson('child', sex: PersonSex.male),
        ],
        links: <ParentLink>[fatherLink('f', 'child'), motherLink('m', 'child')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'f',
            relativeId: 'm',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      expect(ClaimSiblingBridgeIndex.forTree(coParents).bridges, isEmpty);

      // Already sharing a confirmed biological parent.
      final FamilyTree sharedParent = _tree(
        people: <Person>[
          testPerson('f', sex: PersonSex.male),
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
        ],
        links: <ParentLink>[fatherLink('f', 'a'), fatherLink('f', 'b')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ],
      );
      expect(ClaimSiblingBridgeIndex.forTree(sharedParent).bridges, isEmpty);
    });

    test('applies the contradiction matrix including the stricter unspecified rule', () {
      FamilyTree build({
        required String claimRelation,
        required List<ParentLink> links,
      }) => _tree(
        people: <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('f1', sex: PersonSex.male),
          testPerson('m1', sex: PersonSex.female),
          testPerson('f2', sex: PersonSex.male),
          testPerson('m2', sex: PersonSex.female),
        ],
        links: links,
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: switch (claimRelation) {
              'full' => ClaimRelation.fullBrother,
              'paternal' => ClaimRelation.paternalBrother,
              'maternal' => ClaimRelation.maternalBrother,
              _ => ClaimRelation.brotherUnspecified,
            },
          ),
        ],
      );

      final List<ParentLink> differentFathers = <ParentLink>[
        fatherLink('f1', 'a'),
        motherLink('m1', 'a'),
        fatherLink('f2', 'b'),
        motherLink('m1', 'b'),
      ];
      expect(
        ClaimSiblingBridgeIndex.forTree(
          build(claimRelation: 'full', links: differentFathers),
        ).bridges,
        isEmpty,
        reason: 'full conflicts with different fathers',
      );
      expect(
        ClaimSiblingBridgeIndex.forTree(
          build(claimRelation: 'paternal', links: differentFathers),
        ).bridges,
        isEmpty,
        reason: 'paternal conflicts with different fathers',
      );
      expect(
        ClaimSiblingBridgeIndex.forTree(
          build(claimRelation: 'maternal', links: differentFathers),
        ).bridges,
        isEmpty,
        reason: 'maternal shares a confirmed mother and is already structural',
      );
      // Maternal conflicts with a shared father.
      final List<ParentLink> sameFather = <ParentLink>[
        fatherLink('f1', 'a'),
        motherLink('m1', 'a'),
        fatherLink('f1', 'b'),
        motherLink('m2', 'b'),
      ];
      expect(
        ClaimSiblingBridgeIndex.forTree(
          build(claimRelation: 'maternal', links: sameFather),
        ).bridges,
        isEmpty,
        reason: 'maternal conflicts with shared father',
      );
      // Paternal conflicts with a shared mother (also already structural).
      expect(
        ClaimSiblingBridgeIndex.forTree(
          build(claimRelation: 'paternal', links: differentFathers),
        ).bridges,
        isEmpty,
        reason: 'paternal conflicts with different fathers and shared mother',
      );
      // A maternal claim with only one side's parents recorded does not
      // contradict and is not structurally proven, so the bridge is eligible.
      expect(
        ClaimSiblingBridgeIndex.forTree(
          build(
            claimRelation: 'maternal',
            links: <ParentLink>[fatherLink('f1', 'a'), motherLink('m1', 'a')],
          ),
        ).bridges,
        hasLength(1),
        reason: 'maternal allowed when the other side has no confirmed parents',
      );
      // Unspecified is not marked underReview by ClaimRules here but the F18
      // index must reject different confirmed fathers and mothers together.
      final List<ParentLink> differentBoth = <ParentLink>[
        fatherLink('f1', 'a'),
        motherLink('m1', 'a'),
        fatherLink('f2', 'b'),
        motherLink('m2', 'b'),
      ];
      final FamilyTree unspecifiedTree = build(
        claimRelation: 'unspecified',
        links: differentBoth,
      );
      expect(unspecifiedTree.claims.single.status, ClaimStatus.declared);
      expect(ClaimSiblingBridgeIndex.forTree(unspecifiedTree).bridges, isEmpty);
      // One confirmed parent on one side only is not a contradiction and does
      // not prove structural siblinghood, so the unspecified bridge is allowed.
      final FamilyTree allowed = build(
        claimRelation: 'unspecified',
        links: <ParentLink>[fatherLink('f1', 'a'), motherLink('m1', 'a')],
      );
      expect(ClaimSiblingBridgeIndex.forTree(allowed).bridges, hasLength(1));
    });

    test(
      'ignores non-biological and non-confirmed parent links for exclusions',
      () {
        final FamilyTree tree = _tree(
          people: <Person>[
            testPerson('p', sex: PersonSex.male),
            testPerson('a', sex: PersonSex.male),
            testPerson('b', sex: PersonSex.male),
          ],
          links: <ParentLink>[
            fatherLink('p', 'a', type: ParentLinkType.adoptive),
            fatherLink('p', 'b', status: ParentLinkStatus.provisional),
          ],
          claims: <RelationClaim>[
            testClaim(
              'c1',
              subjectId: 'a',
              relativeId: 'b',
              relation: ClaimRelation.brotherUnspecified,
            ),
          ],
        );
        expect(ClaimSiblingBridgeIndex.forTree(tree).bridges, hasLength(1));
      },
    );

    test('caches by tree identity, rebuilds for a new tree with the same id, and is input-order independent', () {
      FamilyTree build({bool reverse = false}) {
        final List<Person> people = <Person>[
          testPerson('a', sex: PersonSex.male),
          testPerson('b', sex: PersonSex.male),
          testPerson('c', sex: PersonSex.male),
        ];
        final List<RelationClaim> claims = <RelationClaim>[
          testClaim(
            'c2',
            subjectId: 'b',
            relativeId: 'a',
            relation: ClaimRelation.brotherUnspecified,
          ),
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.brotherUnspecified,
          ),
        ];
        return testTree(
          id: 'same-id',
          people: reverse ? people.reversed.toList() : people,
          claims: reverse ? claims.reversed.toList() : claims,
        );
      }

      final FamilyTree first = build();
      final int before = ClaimSiblingBridgeIndex.buildCount;
      final ClaimSiblingBridgeIndex index = ClaimSiblingBridgeIndex.forTree(
        first,
      );
      expect(ClaimSiblingBridgeIndex.forTree(first), same(index));
      expect(ClaimSiblingBridgeIndex.buildCount, before + 1);
      final FamilyTree changed = acceptedTree(
        first.tryAddPerson(testPerson('d', sex: PersonSex.male)),
      );
      expect(ClaimSiblingBridgeIndex.forTree(changed), isNot(same(index)));
      expect(ClaimSiblingBridgeIndex.buildCount, before + 2);

      final ClaimSiblingBridgeIndex reversed = ClaimSiblingBridgeIndex.forTree(
        build(reverse: true),
      );
      expect(reversed.bridges, index.bridges);
    });
  });
}
