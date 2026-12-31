import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/rules/sibling_constraint_index.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/kinship_builders.dart';

KinshipResolution _resolve(FamilyTree tree, String center, String target) =>
    KinshipEngine(tree)
        .resolve(centerId: PersonId(center), targetId: PersonId(target));

FamilyTree _reversed(FamilyTree tree) => FamilyTree.fromParts(
  id: tree.id,
  name: tree.name,
  ownerId: tree.ownerId,
  people: tree.people.reversed.toList(),
  parentLinks: tree.parentLinks.reversed.toList(),
  unions: tree.unions.reversed.toList(),
  claims: tree.claims.reversed.toList(),
  duplicateSuspicions: tree.duplicateSuspicions.reversed.toList(),
);

FamilyTree _family({
  required List<Person> people,
  required List<ParentLink> links,
  required List<RelationClaim> claims,
  String id = 'sibling-constraints',
}) => testTree(id: id, people: people, parentLinks: links, claims: claims);

/// Owner family: mom and fullSister are full sisters (gf/gm), while
/// maternalSister shares only gm. Third-party claims between mom and
/// maternalSister identify the maternal type.
FamilyTree _maternalOwnerTree({
  bool bothDirections = false,
  ClaimStatus? firstClaimStatus,
  ClaimRelation firstRelation = ClaimRelation.maternalSister,
}) {
  final List<RelationClaim> claims = <RelationClaim>[
    RelationClaim(
      id: ClaimId('c1'),
      subjectId: PersonId('mom'),
      relativeId: PersonId('maternalSis'),
      relation: firstRelation,
      status: firstClaimStatus ?? ClaimStatus.declared,
    ),
    if (bothDirections)
      testClaim(
        'c2',
        subjectId: 'maternalSis',
        relativeId: 'mom',
        relation: ClaimRelation.maternalSister,
      ),
  ];
  return _family(
    id: 'maternal-owner',
    people: <Person>[
      testPerson('gf', sex: PersonSex.male, name: 'الجد'),
      testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
      testPerson('mom', sex: PersonSex.female, name: 'الأم'),
      testPerson('fullSis', sex: PersonSex.female, name: 'الشقيقة'),
      testPerson('maternalSis', sex: PersonSex.female, name: 'الأخت لأم'),
    ],
    links: <ParentLink>[
      fatherLink('gf', 'mom'),
      motherLink('gm', 'mom'),
      fatherLink('gf', 'fullSis'),
      motherLink('gm', 'fullSis'),
      motherLink('gm', 'maternalSis'),
    ],
    claims: claims,
  );
}

/// Paternal mirror: fullBrother and dad share both parents (gf/gm), while
/// paternalBrother shares only gf. Third-party claims between dad and
/// paternalBrother identify the paternal type.
FamilyTree _paternalOwnerTree() {
  return _family(
    id: 'paternal-owner',
    people: <Person>[
      testPerson('gf', sex: PersonSex.male, name: 'الجد'),
      testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
      testPerson('dad', sex: PersonSex.male, name: 'الأب'),
      testPerson('fullBro', sex: PersonSex.male, name: 'الشقيق'),
      testPerson('paternalBro', sex: PersonSex.male, name: 'الأخ لأب'),
    ],
    links: <ParentLink>[
      fatherLink('gf', 'dad'),
      motherLink('gm', 'dad'),
      fatherLink('gf', 'fullBro'),
      motherLink('gm', 'fullBro'),
      fatherLink('gf', 'paternalBro'),
    ],
    claims: <RelationClaim>[
      testClaim(
        'c1',
        subjectId: 'dad',
        relativeId: 'paternalBro',
        relation: ClaimRelation.paternalBrother,
      ),
      testClaim(
        'c2',
        subjectId: 'paternalBro',
        relativeId: 'dad',
        relation: ClaimRelation.paternalBrother,
      ),
    ],
  );
}

void main() {
  late KinshipLabelFormatter arabic;

  setUpAll(() {
    arabic = KinshipLabelFormatter(lookupAppLocalizations(const Locale('ar')));
  });

  test('third-party maternal claim refines a generic shared-mother sibling to أختي لأمي in both directions', () {
    final FamilyTree tree = _maternalOwnerTree();
    expect(tree.claims, hasLength(1));
    expect(tree.claims.single.status, ClaimStatus.declared);
    for (final (String center, String target) in <(String, String)>[
      ('fullSis', 'maternalSis'),
      ('maternalSis', 'fullSis'),
    ]) {
      final KinshipResolution resolution = _resolve(tree, center, target);
      expect(resolution.primaryCode, RelationCode.maternalSister);
      expect(resolution.meanings, hasLength(1));
      expect(resolution.additionalRelationCount, 0);
      final RelationMeaning meaning = resolution.primary;
      expect(meaning.evidence, isA<SiblingEvidence>());
      final SiblingEvidence evidence = meaning.evidence! as SiblingEvidence;
      expect(evidence.kind, SiblingKind.unspecified);
      expect(evidence.sharedParentIds, <PersonId>[PersonId('gm')]);
      expect(meaning.claims, isEmpty);
      expect(meaning.supportingClaimIds, <ClaimId>[ClaimId('c1')]);
      expect(
        arabic.formatResolution(resolution, tree: tree).primary,
        'أختي لأمي',
      );
    }
    // No invented parent link or reverse claim.
    expect(tree.parentLinksOfChild(PersonId('maternalSis')), hasLength(1));
    expect(tree.claims, hasLength(1));
  });

  test('third-party paternal claim refines a generic shared-father sibling to أخي لأبي in both directions', () {
    final FamilyTree tree = _paternalOwnerTree();
    expect(
      tree.claims.every(
        (RelationClaim claim) => claim.status == ClaimStatus.declared,
      ),
      isTrue,
    );
    for (final (String center, String target) in <(String, String)>[
      ('fullBro', 'paternalBro'),
      ('paternalBro', 'fullBro'),
    ]) {
      final KinshipResolution resolution = _resolve(tree, center, target);
      expect(resolution.primaryCode, RelationCode.paternalBrother);
      expect(resolution.meanings, hasLength(1));
      expect(resolution.additionalRelationCount, 0);
      final SiblingEvidence evidence =
          resolution.primary.evidence! as SiblingEvidence;
      expect(evidence.kind, SiblingKind.unspecified);
      expect(evidence.sharedParentIds, <PersonId>[PersonId('gf')]);
      expect(resolution.primary.supportingClaimIds, <ClaimId>[
        ClaimId('c1'),
        ClaimId('c2'),
      ]);
      expect(
        arabic.formatResolution(resolution, tree: tree).primary,
        'أخي لأبي',
      );
    }
  });

  test('paternal third-party claim refines a generic shared-father sister to أختي لأبي', () {
    final FamilyTree tree = _family(
      id: 'paternal-owner-female',
      people: <Person>[
        testPerson('gf', sex: PersonSex.male, name: 'الجد'),
        testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
        testPerson('dad', sex: PersonSex.male, name: 'الأب'),
        testPerson('fullSis', sex: PersonSex.female, name: 'الشقيقة'),
        testPerson('paternalSis', sex: PersonSex.female, name: 'الأخت لأب'),
      ],
      links: <ParentLink>[
        fatherLink('gf', 'dad'),
        motherLink('gm', 'dad'),
        fatherLink('gf', 'fullSis'),
        motherLink('gm', 'fullSis'),
        fatherLink('gf', 'paternalSis'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'dad',
          relativeId: 'paternalSis',
          relation: ClaimRelation.paternalSister,
        ),
        testClaim(
          'c2',
          subjectId: 'paternalSis',
          relativeId: 'dad',
          relation: ClaimRelation.paternalBrother,
        ),
      ],
    );
    expect(
      tree.claims.every(
        (RelationClaim claim) => claim.status == ClaimStatus.declared,
      ),
      isTrue,
    );
    for (final (String center, String target) in <(String, String)>[
      ('fullSis', 'paternalSis'),
      ('paternalSis', 'fullSis'),
    ]) {
      final KinshipResolution resolution = _resolve(tree, center, target);
      expect(resolution.primaryCode, RelationCode.paternalSister);
      expect(resolution.meanings, hasLength(1));
      expect(resolution.additionalRelationCount, 0);
      expect(resolution.primary.supportingClaimIds, <ClaimId>[
        ClaimId('c1'),
        ClaimId('c2'),
      ]);
      expect(
        arabic.formatResolution(resolution, tree: tree).primary,
        'أختي لأبي',
      );
    }
  });

  test('generic sibling declarations merge as a source in the refined meaning without a second relation', () {
    FamilyTree tree = _maternalOwnerTree(bothDirections: true);
    tree = acceptedTree(
      tree.tryAddClaim(
        testClaim(
          'c3',
          subjectId: 'fullSis',
          relativeId: 'maternalSis',
          relation: ClaimRelation.siblingUnspecified,
        ),
      ),
    );
    expect(tree.claimById(ClaimId('c3'))!.status, ClaimStatus.verified);
    final KinshipResolution resolution = _resolve(
      tree,
      'fullSis',
      'maternalSis',
    );
    expect(resolution.meanings, hasLength(1));
    expect(resolution.primaryCode, RelationCode.maternalSister);
    expect(resolution.additionalRelationCount, 0);
    expect(
      resolution.primary.claims.map((RelationClaim claim) => claim.id),
      <ClaimId>[ClaimId('c3')],
    );
    expect(resolution.primary.supportingClaimIds, <ClaimId>[
      ClaimId('c1'),
      ClaimId('c2'),
    ]);
  });

  test('direct and third-party refinement merge when they agree on the same type', () {
    FamilyTree tree = _maternalOwnerTree();
    tree = acceptedTree(
      tree.tryAddClaim(
        testClaim(
          'c3',
          subjectId: 'fullSis',
          relativeId: 'maternalSis',
          relation: ClaimRelation.maternalSister,
        ),
      ),
    );
    expect(tree.claimById(ClaimId('c3'))!.status, ClaimStatus.declared);
    final KinshipResolution resolution = _resolve(
      tree,
      'fullSis',
      'maternalSis',
    );
    expect(resolution.meanings, hasLength(1));
    expect(resolution.primaryCode, RelationCode.maternalSister);
    expect(
      resolution.primary.claims.map((RelationClaim claim) => claim.id),
      <ClaimId>[ClaimId('c3')],
    );
    expect(resolution.primary.supportingClaimIds, <ClaimId>[
      ClaimId('c1'),
      ClaimId('c3'),
    ]);
    // The reverse direction has no direct claim for c3 and must not pick it up.
    final KinshipResolution reverse = _resolve(tree, 'maternalSis', 'fullSis');
    expect(reverse.primaryCode, RelationCode.maternalSister);
    expect(reverse.primary.claims, isEmpty);
    expect(reverse.primary.supportingClaimIds, <ClaimId>[ClaimId('c1')]);
  });

  test('conflicting direct and third-party specific types cancel refinement and keep the direct declaration only', () {
    FamilyTree tree = _maternalOwnerTree();
    tree = acceptedTree(
      tree.tryAddClaim(
        testClaim(
          'c3',
          subjectId: 'fullSis',
          relativeId: 'maternalSis',
          relation: ClaimRelation.fullSister,
        ),
      ),
    );
    expect(tree.claimById(ClaimId('c3'))!.status, ClaimStatus.declared);
    final KinshipResolution resolution = _resolve(
      tree,
      'fullSis',
      'maternalSis',
    );
    expect(
      resolution.meanings.map((RelationMeaning meaning) => meaning.code),
      <RelationCode>[RelationCode.sisterUnspecified, RelationCode.fullSister],
    );
    final RelationMeaning generic = resolution.meanings[0];
    expect(generic.evidence, isA<SiblingEvidence>());
    expect(
      (generic.evidence! as SiblingEvidence).kind,
      SiblingKind.unspecified,
    );
    expect(generic.supportingClaimIds, isEmpty);
    expect(resolution.primaryCode, RelationCode.sisterUnspecified);
    expect(resolution.additionalRelationCount, 1);
    final RelationMeaning declaration = resolution.meanings[1];
    expect(declaration.evidence, isA<ClaimEvidence>());
    expect(declaration.claims.single.id, ClaimId('c3'));
    expect(declaration.supportingClaimIds, isEmpty);
    expect(arabic.formatResolution(resolution, tree: tree).primary, 'أختي');
  });

  test(
    'two conflicting direct specific claims keep F13 behavior unchanged',
    () {
      FamilyTree tree = _maternalOwnerTree();
      tree = acceptedTree(
        tree.tryAddClaim(
          testClaim(
            'c3',
            subjectId: 'fullSis',
            relativeId: 'maternalSis',
            relation: ClaimRelation.fullSister,
          ),
        ),
      );
      tree = acceptedTree(
        tree.tryAddClaim(
          testClaim(
            'c4',
            subjectId: 'fullSis',
            relativeId: 'maternalSis',
            relation: ClaimRelation.maternalSister,
          ),
        ),
      );
      expect(tree.claimById(ClaimId('c4'))!.status, ClaimStatus.declared);
      final KinshipResolution resolution = _resolve(
        tree,
        'fullSis',
        'maternalSis',
      );
      expect(resolution.primaryCode, RelationCode.sisterUnspecified);
      expect(resolution.primary.evidence, isA<SiblingEvidence>());
      expect(resolution.primary.supportingClaimIds, isEmpty);
      expect(
        resolution.meanings
            .where(
              (RelationMeaning meaning) =>
                  meaning.code != RelationCode.sisterUnspecified,
            )
            .every(
              (RelationMeaning meaning) => meaning.evidence is ClaimEvidence,
            ),
        isTrue,
      );
      expect(resolution.additionalRelationCount, 2);
    },
  );

  test('a real underReview claim with conflicting recorded sex never refines a generic sibling', () {
    final FamilyTree tree = _maternalOwnerTree(
      firstRelation: ClaimRelation.maternalBrother,
    );
    // maternalSis is recorded female while the claim calls her a brother, so
    // FamilyTree reconciliation really moves this claim under review.
    expect(tree.claims.single.status, ClaimStatus.underReview);
    for (final (String center, String target) in <(String, String)>[
      ('fullSis', 'maternalSis'),
      ('maternalSis', 'fullSis'),
    ]) {
      final KinshipResolution resolution = _resolve(tree, center, target);
      expect(resolution.primaryCode, RelationCode.sisterUnspecified);
      expect(resolution.meanings, hasLength(1));
      expect(resolution.primary.supportingClaimIds, isEmpty);
      expect(arabic.formatResolution(resolution, tree: tree).primary, 'أختي');
    }
  });

  test('needsConfirmation third-party claim stays effective after its supporting evidence is retracted', () {
    FamilyTree tree = _family(
      id: 'needs-confirmation',
      people: <Person>[
        testPerson('gf', sex: PersonSex.male, name: 'الجد'),
        testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
        testPerson('otherDad', sex: PersonSex.male, name: 'الأب الآخر'),
        testPerson('mom', sex: PersonSex.female, name: 'الأم'),
        testPerson('fullSis', sex: PersonSex.female, name: 'الشقيقة'),
        testPerson('maternalSis', sex: PersonSex.female, name: 'الأخت لأم'),
      ],
      links: <ParentLink>[
        fatherLink('gf', 'mom'),
        motherLink('gm', 'mom'),
        motherLink('gm', 'maternalSis'),
        fatherLink('otherDad', 'maternalSis'),
        fatherLink('gf', 'fullSis'),
        motherLink('gm', 'fullSis'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'mom',
          relativeId: 'maternalSis',
          relation: ClaimRelation.maternalSister,
        ),
      ],
    );
    // With two known different fathers the claim is verified by facts.
    expect(tree.claims.single.status, ClaimStatus.verified);
    final FamilyTree retracted = acceptedTree(
      tree.tryRemoveParentLink(fatherLink('otherDad', 'maternalSis')),
    );
    expect(retracted.claims.single.status, ClaimStatus.needsConfirmation);
    expect(
      KinshipEngine(retracted)
          .resolve(
            centerId: PersonId('fullSis'),
            targetId: PersonId('maternalSis'),
          )
          .primaryCode,
      RelationCode.maternalSister,
    );
  });

  test('a verified third-party claim in the tree is accepted without altering the generic proof', () {
    // mom and maternalSis are structurally maternal siblings here, so the
    // claim c1 is genuinely verified; the query pair still receives its
    // specific type from the structures themselves, never an invented extra.
    final FamilyTree tree = _family(
      id: 'verified-claim',
      people: <Person>[
        testPerson('gf', sex: PersonSex.male, name: 'الجد'),
        testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
        testPerson('otherDad', sex: PersonSex.male, name: 'الأب الآخر'),
        testPerson('mom', sex: PersonSex.female, name: 'الأم'),
        testPerson('fullSis', sex: PersonSex.female, name: 'الشقيقة'),
        testPerson('maternalSis', sex: PersonSex.female, name: 'الأخت لأم'),
      ],
      links: <ParentLink>[
        fatherLink('gf', 'mom'),
        motherLink('gm', 'mom'),
        motherLink('gm', 'maternalSis'),
        fatherLink('otherDad', 'maternalSis'),
        fatherLink('gf', 'fullSis'),
        motherLink('gm', 'fullSis'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'mom',
          relativeId: 'maternalSis',
          relation: ClaimRelation.maternalSister,
        ),
      ],
    );
    expect(tree.claims.single.status, ClaimStatus.verified);
    final KinshipResolution resolution = _resolve(
      tree,
      'fullSis',
      'maternalSis',
    );
    expect(resolution.primaryCode, RelationCode.maternalSister);
    expect(resolution.meanings, hasLength(1));
    final SiblingEvidence evidence =
        resolution.primary.evidence! as SiblingEvidence;
    expect(evidence.kind, SiblingKind.maternal);
    expect(resolution.primary.supportingClaimIds, isEmpty);
  });

  test('multi-step constraint chains propagate equality then inequality', () {
    final FamilyTree tree = _family(
      id: 'multi-step',
      people: <Person>[
        testPerson('f', sex: PersonSex.male, name: 'الأب'),
        testPerson('m', sex: PersonSex.female, name: 'الأم'),
        testPerson('a', sex: PersonSex.male, name: 'أحمد'),
        testPerson('b', sex: PersonSex.female, name: 'بدرية'),
        testPerson('x', sex: PersonSex.male, name: 'سعيد'),
        testPerson('y', sex: PersonSex.male, name: 'ياسر'),
      ],
      links: <ParentLink>[
        motherLink('m', 'a'),
        motherLink('m', 'b'),
        fatherLink('f', 'x'),
        fatherLink('f', 'y'),
        motherLink('m', 'y'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'a',
          relativeId: 'x',
          relation: ClaimRelation.paternalBrother,
        ),
        testClaim(
          'c3',
          subjectId: 'y',
          relativeId: 'b',
          relation: ClaimRelation.maternalSister,
        ),
      ],
    );
    expect(
      tree.claims.every(
        (RelationClaim claim) => claim.status == ClaimStatus.declared,
      ),
      isTrue,
    );
    final KinshipResolution resolution = _resolve(tree, 'a', 'b');
    expect(resolution.primaryCode, RelationCode.maternalSister);
    final SiblingEvidence evidence =
        resolution.primary.evidence! as SiblingEvidence;
    expect(evidence.kind, SiblingKind.unspecified);
    expect(evidence.sharedParentIds, <PersonId>[PersonId('m')]);
    expect(resolution.primary.supportingClaimIds, <ClaimId>[
      ClaimId('c1'),
      ClaimId('c3'),
    ]);
    expect(
      arabic.formatResolution(resolution, tree: tree).primary,
      'أختي لأمي',
    );
    final FamilyTree reversed = _reversed(tree);
    expect(_resolve(reversed, 'a', 'b'), resolution);
  });

  test(
    'constraints never create siblinghood without a confirmed shared parent',
    () {
      final FamilyTree tree = _family(
        id: 'no-shared-parent',
        people: <Person>[
          testPerson('f', sex: PersonSex.male, name: 'الأب'),
          testPerson('g', sex: PersonSex.male, name: 'رجل آخر'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.female, name: 'بدرية'),
        ],
        links: <ParentLink>[fatherLink('f', 'a'), fatherLink('g', 'b')],
        claims: <RelationClaim>[
          testClaim(
            'c1',
            subjectId: 'a',
            relativeId: 'b',
            relation: ClaimRelation.fullSister,
          ),
        ],
      );
      final KinshipResolution resolution = _resolve(tree, 'a', 'b');
      expect(
        resolution.meanings.where((RelationMeaning meaning) {
          return meaning.code == RelationCode.fullSister ||
              meaning.code == RelationCode.fullBrother ||
              meaning.code == RelationCode.fullSiblingUnspecified;
        }),
        isEmpty,
      );
      expect(
        resolution.meanings.where((RelationMeaning meaning) {
          return meaning.evidence is SiblingEvidence;
        }),
        isEmpty,
      );
    },
  );

  test('withdrawing third-party claims removes the refinement and a new tree rebuilds the index', () {
    final FamilyTree tree = _maternalOwnerTree(bothDirections: true);
    expect(
      _resolve(tree, 'fullSis', 'maternalSis').primaryCode,
      RelationCode.maternalSister,
    );
    final FamilyTree oneLeft = acceptedTree(
      tree.tryWithdrawClaim(ClaimId('c1')),
    );
    expect(
      _resolve(oneLeft, 'fullSis', 'maternalSis').primaryCode,
      RelationCode.maternalSister,
    );
    final FamilyTree noneLeft = acceptedTree(
      oneLeft.tryWithdrawClaim(ClaimId('c2')),
    );
    final KinshipResolution generic = _resolve(
      noneLeft,
      'fullSis',
      'maternalSis',
    );
    expect(generic.primaryCode, RelationCode.sisterUnspecified);
    expect(generic.primary.evidence, isA<SiblingEvidence>());
    expect(generic.primary.supportingClaimIds, isEmpty);
    expect(arabic.formatResolution(generic, tree: noneLeft).primary, 'أختي');
    // Reversed every input list gives the same refined result.
    final FamilyTree reversed = _reversed(tree);
    expect(
      _resolve(reversed, 'fullSis', 'maternalSis'),
      _resolve(tree, 'fullSis', 'maternalSis'),
    );
  });

  test(
    'isolated trees with the same id never share constraints or results',
    () {
      final FamilyTree withClaims = _maternalOwnerTree();
      final FamilyTree withoutClaims = _maternalOwnerTree(
        firstRelation: ClaimRelation.siblingUnspecified,
      );
      // The second tree declares only a generic sibling claim (excluded from
      // the constraint index), so the generic proof stays unspecified.
      expect(withoutClaims.claims.single.status, ClaimStatus.verified);
      expect(
        _resolve(withClaims, 'fullSis', 'maternalSis').primaryCode,
        RelationCode.maternalSister,
      );
      final KinshipResolution other = _resolve(
        withoutClaims,
        'fullSis',
        'maternalSis',
      );
      expect(other.primaryCode, RelationCode.sisterUnspecified);
      expect(other.primary.supportingClaimIds, isEmpty);
    },
  );

  test('an inconsistent equality component is disabled without affecting another consistent component', () {
    final FamilyTree tree = _family(
      id: 'inconsistent-component',
      people: <Person>[
        // Clean owner component.
        testPerson('gf', sex: PersonSex.male, name: 'الجد'),
        testPerson('gm', sex: PersonSex.female, name: 'الجدة'),
        testPerson('mom', sex: PersonSex.female, name: 'الأم'),
        testPerson('fullSis', sex: PersonSex.female, name: 'الشقيقة'),
        testPerson('maternalSis', sex: PersonSex.female, name: 'الأخت لأم'),
        // Inconsistent component: two known different fathers forced equal.
        testPerson('m2', sex: PersonSex.female, name: 'أم أخرى'),
        testPerson('f2', sex: PersonSex.male, name: 'أب أول'),
        testPerson('f3', sex: PersonSex.male, name: 'أب ثان'),
        testPerson('e1', sex: PersonSex.male, name: 'ابن أول'),
        testPerson('e2', sex: PersonSex.male, name: 'ابن ثان'),
        testPerson('c', sex: PersonSex.female, name: 'بنت'),
        testPerson('d', sex: PersonSex.female, name: 'أخت'),
      ],
      links: <ParentLink>[
        fatherLink('gf', 'mom'),
        motherLink('gm', 'mom'),
        fatherLink('gf', 'fullSis'),
        motherLink('gm', 'fullSis'),
        motherLink('gm', 'maternalSis'),
        fatherLink('f2', 'e1'),
        fatherLink('f3', 'e2'),
        fatherLink('f2', 'c'),
        motherLink('m2', 'c'),
        motherLink('m2', 'd'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'mom',
          relativeId: 'maternalSis',
          relation: ClaimRelation.maternalSister,
        ),
        testClaim(
          'c2',
          subjectId: 'e1',
          relativeId: 'd',
          relation: ClaimRelation.paternalSister,
        ),
        testClaim(
          'c3',
          subjectId: 'e2',
          relativeId: 'd',
          relation: ClaimRelation.paternalSister,
        ),
      ],
    );
    expect(
      tree.claims.every(
        (RelationClaim claim) => claim.status == ClaimStatus.declared,
      ),
      isTrue,
    );
    final KinshipResolution clean = _resolve(tree, 'fullSis', 'maternalSis');
    expect(clean.primaryCode, RelationCode.maternalSister);
    expect(clean.primary.supportingClaimIds, <ClaimId>[ClaimId('c1')]);
    final KinshipResolution dirty = _resolve(tree, 'c', 'd');
    expect(dirty.primaryCode, RelationCode.sisterUnspecified);
    expect(dirty.primary.supportingClaimIds, isEmpty);
  });

  test('a verified third-party inequality contributes to a multi-step refinement chain', () {
    final FamilyTree tree = _family(
      id: 'verified-contributing-edge',
      people: <Person>[
        testPerson('m', sex: PersonSex.female, name: 'الأم'),
        testPerson('a', sex: PersonSex.male, name: 'أحمد'),
        testPerson('b', sex: PersonSex.female, name: 'بدرية'),
        testPerson('f', sex: PersonSex.male, name: 'الأب الأول'),
        testPerson('f2', sex: PersonSex.male, name: 'الأب الثاني'),
        testPerson('mx', sex: PersonSex.female, name: 'الأم الأخرى'),
        testPerson('x', sex: PersonSex.male, name: 'سعيد'),
        testPerson('y', sex: PersonSex.male, name: 'ياسر'),
      ],
      links: <ParentLink>[
        motherLink('m', 'a'),
        motherLink('m', 'b'),
        fatherLink('f', 'x'),
        motherLink('mx', 'x'),
        fatherLink('f2', 'y'),
        motherLink('mx', 'y'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'a',
          relativeId: 'x',
          relation: ClaimRelation.paternalBrother,
        ),
        testClaim(
          'c2',
          subjectId: 'b',
          relativeId: 'y',
          relation: ClaimRelation.paternalBrother,
        ),
        testClaim(
          'c3',
          subjectId: 'x',
          relativeId: 'y',
          relation: ClaimRelation.maternalBrother,
        ),
      ],
    );
    // x and y share mother mx with two known different fathers, so c3 is
    // verified by facts and contributes the verified inequality f != f2.
    expect(tree.claimById(ClaimId('c1'))!.status, ClaimStatus.declared);
    expect(tree.claimById(ClaimId('c2'))!.status, ClaimStatus.declared);
    expect(tree.claimById(ClaimId('c3'))!.status, ClaimStatus.verified);
    final KinshipResolution resolution = _resolve(tree, 'a', 'b');
    expect(resolution.primaryCode, RelationCode.maternalSister);
    final SiblingEvidence evidence =
        resolution.primary.evidence! as SiblingEvidence;
    expect(evidence.kind, SiblingKind.unspecified);
    expect(evidence.sharedParentIds, <PersonId>[PersonId('m')]);
    expect(resolution.primary.supportingClaimIds, <ClaimId>[
      ClaimId('c1'),
      ClaimId('c2'),
      ClaimId('c3'),
    ]);
    expect(
      arabic.formatResolution(resolution, tree: tree).primary,
      'أختي لأمي',
    );
    final FamilyTree reversed = _reversed(tree);
    expect(_resolve(reversed, 'a', 'b'), resolution);
  });

  test('constraint index is cached once per tree identity and rebuilt only for a new tree', () {
    final FamilyTree tree = _maternalOwnerTree();
    final SiblingConstraintIndex first = SiblingConstraintIndex.forTree(tree);
    final SiblingConstraintIndex second = SiblingConstraintIndex.forTree(tree);
    expect(identical(first, second), isTrue);
    final FamilyTree next = acceptedTree(tree.tryWithdrawClaim(ClaimId('c1')));
    final SiblingConstraintIndex rebuilt = SiblingConstraintIndex.forTree(next);
    expect(identical(first, rebuilt), isFalse);
    expect(identical(rebuilt, SiblingConstraintIndex.forTree(next)), isTrue);
  });

  test('performance: 2000 people and 3000 declarations keep one cached index and stable results', () {
    final List<Person> people = <Person>[];
    final List<ParentLink> links = <ParentLink>[];
    final List<RelationClaim> claims = <RelationClaim>[];
    int claimSequence = 0;
    for (int family = 0; family < 500; family++) {
      final String parentId = 'parent$family';
      people.add(testPerson(parentId, sex: PersonSex.male));
      for (int child = 0; child < 3; child++) {
        final String childId = 'child${family}_$child';
        people.add(testPerson(childId, sex: PersonSex.female));
        links.add(fatherLink(parentId, childId));
        for (int direction = 0; direction < 2; direction++) {
          claimSequence++;
          claims.add(
            testClaim(
              'perf-$claimSequence',
              subjectId: direction == 0 ? parentId : childId,
              relativeId: direction == 0 ? childId : parentId,
              relation: ClaimRelation.paternalSiblingUnspecified,
            ),
          );
        }
      }
    }
    // 500 parents + 1500 children = 2000 people, and 3000 declarations.
    expect(people, hasLength(2000));
    expect(links, hasLength(1500));
    expect(claims, hasLength(3000));
    final Stopwatch buildWatch = Stopwatch()..start();
    final FamilyTree tree = _family(
      id: 'performance-2000',
      people: people,
      links: links,
      claims: claims,
    );
    buildWatch.stop();
    final SiblingConstraintIndex index = SiblingConstraintIndex.forTree(tree);
    expect(identical(index, SiblingConstraintIndex.forTree(tree)), isTrue);
    final Stopwatch resolveWatch = Stopwatch()..start();
    final List<RelationCode> codes = <RelationCode>[];
    for (int family = 0; family < 100; family++) {
      final KinshipResolution resolution = _resolve(
        tree,
        'child${family}_0',
        'child${family}_1',
      );
      codes.add(resolution.primaryCode);
      expect(resolution.primary.evidence, isA<SiblingEvidence>());
      expect(
        (resolution.primary.evidence! as SiblingEvidence).sharedParentIds,
        <PersonId>[PersonId('parent$family')],
      );
    }
    resolveWatch.stop();
    expect(codes.toSet(), <RelationCode>{RelationCode.sisterUnspecified});
    expect(identical(index, SiblingConstraintIndex.forTree(tree)), isTrue);
    expect(
      resolveWatch.elapsedMilliseconds,
      lessThan(5000),
      reason: '100 cached-index resolves must stay fast',
    );
    expect(
      buildWatch.elapsedMilliseconds,
      lessThan(20000),
      reason: 'building the synthetic tree must stay bounded',
    );
  });
}
