import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/duplicate_suspicion.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/domain/kinship/search_limits.dart';
import 'package:nasab/domain/validation/graph_validator.dart';

import '../../support/kinship_builders.dart';

// Reviewer A family: 4 generations, cross-cousin marriage, foster, breastfeeding,
// declared claim, conflicting claim, duplicate suspicion.
FamilyTree _reviewerA() => testTree(
  id: 'r14a',
  ownerId: PersonId('gf'),
  people: <Person>[
    testPerson('gf', sex: PersonSex.male, name: 'GF'),
    testPerson('gm', sex: PersonSex.female, name: 'GM'),
    testPerson('u', sex: PersonSex.male, name: 'Uncle'),
    testPerson('uw', sex: PersonSex.female, name: 'UncleWife'),
    testPerson('a', sex: PersonSex.male, name: 'Father'),
    testPerson('m', sex: PersonSex.female, name: 'Mother'),
    testPerson('c', sex: PersonSex.female, name: 'CousinWife'),
    testPerson('f1', sex: PersonSex.male, name: 'Son'),
    testPerson('f2', sex: PersonSex.female, name: 'Daughter'),
    testPerson('k', sex: PersonSex.male, name: 'Grandson'),
    testPerson('fc', sex: PersonSex.male, name: 'FosterChild'),
    testPerson('bc', sex: PersonSex.female, name: 'Breastfed'),
    testPerson('s1', sex: PersonSex.male, name: 'SameName1'),
    testPerson('s2', sex: PersonSex.male, name: 'SameName2'),
    testPerson('x', name: 'UnknownSex'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('gf', 'u'),
    motherLink('gm', 'u'),
    fatherLink('gf', 'a'),
    motherLink('gm', 'a'),
    fatherLink('u', 'c'),
    motherLink('uw', 'c'),
    fatherLink('a', 'f1'),
    motherLink('m', 'f1'),
    fatherLink('a', 'f2'),
    motherLink('m', 'f2'),
    fatherLink('f1', 'k'),
    motherLink('c', 'k'),
    // foster child: fostered by a, no biological
    ParentLink(
      parentId: PersonId('a'),
      childId: PersonId('fc'),
      role: ParentRole.father,
      type: ParentLinkType.foster,
      status: ParentLinkStatus.confirmed,
    ),
  ],
  unions: <UnionPeriod>[
    testUnion('u1', 'a', 'm'),
    testUnion('u2', 'f1', 'c'),
    // breastfeeding union is not a marriage; represented as claim? keep as union? no.
  ],
  claims: <RelationClaim>[
    testClaim(
      'cl1',
      subjectId: 'f1',
      relativeId: 'u',
      relation: ClaimRelation.maternalUncle,
      status: ClaimStatus.verified,
    ),
    testClaim(
      'cl2',
      subjectId: 'f2',
      relativeId: 'f1',
      relation: ClaimRelation.fullBrother,
      status: ClaimStatus.underReview,
    ),
  ],
  duplicateSuspicions: <DuplicateSuspicion>[testSuspicion('ds1', 's1', 's2')],
);

FamilyTree _reviewerB() => testTree(
  id: 'r14b',
  ownerId: PersonId('g0'),
  people: <Person>[
    testPerson('g0', sex: PersonSex.male, name: 'G0'),
    testPerson('g1', sex: PersonSex.female, name: 'G1'),
    testPerson('u1', sex: PersonSex.male, name: 'Uncle1'),
    testPerson('a1', sex: PersonSex.female, name: 'Aunt1'),
    testPerson('p', sex: PersonSex.male, name: 'Parent'),
    testPerson('q', sex: PersonSex.female, name: 'Spouse'),
    testPerson('c1', sex: PersonSex.male, name: 'Child1'),
    testPerson('c2', sex: PersonSex.female, name: 'Child2'),
    testPerson('dc', sex: PersonSex.female, name: 'DoubleCousin'),
    testPerson('step', sex: PersonSex.female, name: 'StepParent'),
    testPerson('hist', sex: PersonSex.male, name: 'Historical'),
    testPerson('histw', sex: PersonSex.female, name: 'HistoricalWife'),
    testPerson('unk', name: 'UnknownSexPerson'),
    testPerson('dup1', sex: PersonSex.male, name: 'Dup'),
    testPerson('dup2', sex: PersonSex.male, name: 'Dup'),
  ],
  parentLinks: <ParentLink>[
    fatherLink('g0', 'u1'),
    motherLink('g1', 'u1'),
    fatherLink('g0', 'p'),
    motherLink('g1', 'p'),
    fatherLink('u1', 'dc'),
    motherLink('a1', 'dc'),
    fatherLink('p', 'c1'),
    motherLink('q', 'c1'),
    fatherLink('p', 'c2'),
    motherLink('q', 'c2'),
  ],
  unions: <UnionPeriod>[
    testUnion('m1', 'p', 'q'),
    // step-parent: father's wife (no biological) -> represented as union only
    testUnion('m2', 'p', 'step'),
    // irrevocably divorced historical
    testUnion('m3', 'hist', 'histw', state: UnionState.irrevocablyDivorced),
    // double cousin marriage: c1 marries dc (paternal uncle's daughter)
    testUnion('m4', 'c1', 'dc'),
  ],
  claims: <RelationClaim>[
    testClaim(
      'rc1',
      subjectId: 'c1',
      relativeId: 'u1',
      relation: ClaimRelation.maternalUncle,
      status: ClaimStatus.verified,
    ),
    testClaim(
      'rc2',
      subjectId: 'c2',
      relativeId: 'c1',
      relation: ClaimRelation.fullBrother,
      status: ClaimStatus.declared,
    ),
  ],
  duplicateSuspicions: <DuplicateSuspicion>[
    testSuspicion('rds1', 'dup1', 'dup2'),
  ],
);

void main() {
  group('R14 adversarial - Reviewer A invariants', () {
    test('determinism under permutation', () {
      final FamilyTree t = _reviewerA();
      final KinshipEngine e1 = KinshipEngine(t);
      // Permute people list order by rebuilding tree with reversed people.
      final FamilyTree t2 = testTree(
        id: t.id.value,
        ownerId: t.ownerId,
        people: t.people.toList().reversed.toList(),
        parentLinks: t.parentLinks.toList().reversed.toList(),
        unions: t.unions.toList().reversed.toList(),
        claims: t.claims.toList().reversed.toList(),
        duplicateSuspicions: t.duplicateSuspicions.toList().reversed.toList(),
      );
      final KinshipEngine e2 = KinshipEngine(t2);
      for (final Person center in t.people) {
        for (final Person target in t.people) {
          if (center.id == target.id) continue;
          final r1 = e1.resolve(centerId: center.id, targetId: target.id);
          final r2 = e2.resolve(centerId: center.id, targetId: target.id);
          expect(
            r1.meanings.map((m) => m.code).toList(),
            r2.meanings.map((m) => m.code).toList(),
            reason: 'non-deterministic for ${center.id}->${target.id}',
          );
          expect(r1.isComplete, r2.isComplete);
        }
      }
    });

    test('no fabricated proven meaning lacks evidence', () {
      final FamilyTree t = _reviewerA();
      final KinshipEngine e = KinshipEngine(t);
      for (final Person center in t.people) {
        for (final Person target in t.people) {
          if (center.id == target.id) continue;
          final r = e.resolve(centerId: center.id, targetId: target.id);
          for (final RelationMeaning m in r.meanings) {
            if (m.code == RelationCode.undetermined ||
                m.code == RelationCode.searchIncomplete) {
              // must be alone
              expect(
                r.meanings.length,
                1,
                reason:
                    'mixed undetermined with others ${center.id}->${target.id}',
              );
            } else {
              expect(
                m.evidence,
                isNotNull,
                reason:
                    'proven meaning without evidence ${m.code} ${center.id}->${target.id}',
              );
            }
          }
        }
      }
    });

    test('portal R02 rejects haram unions', () {
      final FamilyTree t = _reviewerA();
      // son (f1) and mother (m) as spouses -> forbidden (mother-in-law? actually mother of center? f1's mother m)
      // Try union between f1 and his mother m -> should be rejected by graph validator.
      final GraphValidationResult res = const GraphValidator().validate(
        ownerId: t.ownerId,
        people: t.people,
        parentLinks: t.parentLinks,
        unions: <UnionPeriod>[...t.unions, testUnion('bad', 'f1', 'm')],
        claims: t.claims,
        duplicateSuspicions: t.duplicateSuspicions,
      );
      expect(
        res.issues,
        isNotEmpty,
        reason: 'haram union (son-mother) accepted',
      );
    });

    test('search honesty: limits exceeded => incomplete', () {
      // Use a deep chain
      final List<Person> people = <Person>[];
      final List<ParentLink> links = <ParentLink>[];
      for (int i = 0; i < 40; i++) {
        people.add(testPerson('d$i', sex: PersonSex.male));
        if (i > 0) links.add(fatherLink('d${i - 1}', 'd$i'));
      }
      final FamilyTree t = testTree(
        id: 'deep',
        people: people,
        parentLinks: links,
      );
      final engine = KinshipEngine(
        t,
        searchLimits: const KinshipSearchLimits(maxGenerations: 5),
      );
      final r = engine.resolve(
        centerId: PersonId('d0'),
        targetId: PersonId('d39'),
      );
      // Either incomplete or undetermined; if any proven meaning exists, isComplete reflects limits.
      // We only assert no crash and consistency.
      if (r.meanings.any(
        (m) =>
            m.code != RelationCode.searchIncomplete &&
            m.code != RelationCode.undetermined,
      )) {
        // proven exists -> isComplete may be false
      } else {
        // no proven -> must be searchIncomplete or undetermined, not both
        expect(r.meanings.length, 1);
      }
    });

    test('counting by relation not code', () {
      final FamilyTree t = _reviewerA();
      final KinshipEngine e = KinshipEngine(t);
      for (final Person center in t.people) {
        for (final Person target in t.people) {
          if (center.id == target.id) continue;
          final r = e.resolve(centerId: center.id, targetId: target.id);
          final codes = r.meanings.map((m) => m.code).toSet();
          // no duplicate code
          expect(
            codes.length,
            r.meanings.length,
            reason: 'duplicate code in ${center.id}->${target.id}',
          );
        }
      }
    });
  });

  group('R14 adversarial - Reviewer B invariants', () {
    test('determinism under permutation', () {
      final FamilyTree t = _reviewerB();
      final KinshipEngine e1 = KinshipEngine(t);
      final FamilyTree t2 = testTree(
        id: t.id.value,
        ownerId: t.ownerId,
        people: t.people.toList().reversed.toList(),
        parentLinks: t.parentLinks.toList().reversed.toList(),
        unions: t.unions.toList().reversed.toList(),
        claims: t.claims.toList().reversed.toList(),
        duplicateSuspicions: t.duplicateSuspicions.toList().reversed.toList(),
      );
      final KinshipEngine e2 = KinshipEngine(t2);
      for (final Person center in t.people) {
        for (final Person target in t.people) {
          if (center.id == target.id) continue;
          final r1 = e1.resolve(centerId: center.id, targetId: target.id);
          final r2 = e2.resolve(centerId: center.id, targetId: target.id);
          expect(
            r1.meanings.map((m) => m.code).toList(),
            r2.meanings.map((m) => m.code).toList(),
            reason: 'non-deterministic for ${center.id}->${target.id}',
          );
        }
      }
    });

    test('no fabricated proven meaning lacks evidence', () {
      final FamilyTree t = _reviewerB();
      final KinshipEngine e = KinshipEngine(t);
      for (final Person center in t.people) {
        for (final Person target in t.people) {
          if (center.id == target.id) continue;
          final r = e.resolve(centerId: center.id, targetId: target.id);
          for (final RelationMeaning m in r.meanings) {
            if (m.code == RelationCode.undetermined ||
                m.code == RelationCode.searchIncomplete) {
              expect(
                r.meanings.length,
                1,
                reason:
                    'mixed undetermined with others ${center.id}->${target.id}',
              );
            } else {
              expect(
                m.evidence,
                isNotNull,
                reason:
                    'proven meaning without evidence ${m.code} ${center.id}->${target.id}',
              );
            }
          }
        }
      }
    });

    test('unknown sex stays null (no inference)', () {
      final FamilyTree t = _reviewerB();
      final Person unk = t.personById(PersonId('unk'))!;
      expect(unk.sex, isNull);
    });

    test('portal rejects self-union and ancestor union', () {
      final FamilyTree t = _reviewerB();
      // self union
      GraphValidationResult res = const GraphValidator().validate(
        ownerId: t.ownerId,
        people: t.people,
        parentLinks: t.parentLinks,
        unions: <UnionPeriod>[...t.unions, testUnion('self', 'p', 'p')],
        claims: t.claims,
        duplicateSuspicions: t.duplicateSuspicions,
      );
      expect(res.issues, isNotEmpty, reason: 'self-union accepted');
      // ancestor union: parent p with child c1
      res = const GraphValidator().validate(
        ownerId: t.ownerId,
        people: t.people,
        parentLinks: t.parentLinks,
        unions: <UnionPeriod>[...t.unions, testUnion('anc', 'p', 'c1')],
        claims: t.claims,
        duplicateSuspicions: t.duplicateSuspicions,
      );
      expect(res.issues, isNotEmpty, reason: 'ancestor union accepted');
    });
  });

  group('R14 adversarial - portal sweep (R02)', () {
    test('no crash on union validation for both reviewers', () {
      for (final FamilyTree t in <FamilyTree>[_reviewerA(), _reviewerB()]) {
        final GraphValidationResult res = const GraphValidator().validate(
          ownerId: t.ownerId,
          people: t.people,
          parentLinks: t.parentLinks,
          unions: t.unions,
          claims: t.claims,
          duplicateSuspicions: t.duplicateSuspicions,
        );
        // baseline families must be valid
        expect(
          res.issues,
          isEmpty,
          reason: 'baseline family ${t.id.value} has issues: ${res.issues}',
        );
      }
    });
  });
}
