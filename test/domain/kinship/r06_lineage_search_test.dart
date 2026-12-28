import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';

import 'dart:math';

import '../../support/kinship_builders.dart';

void main() {
  group('R06 lineage search acceptance', () {
    test(
      'wife father is maternal grandfather of the child without manual link',
      () {
        // child -> mother -> maternal grandfather
        final tree = testTree(
          people: [
            testPerson('child', sex: PersonSex.male),
            testPerson('mother', sex: PersonSex.female),
            testPerson('mgf', sex: PersonSex.male),
          ],
          parentLinks: [
            motherLink('mother', 'child'),
            fatherLink('mgf', 'mother'),
          ],
        );
        final engine = KinshipEngine(tree);
        final r = engine.resolve(
          centerId: PersonId('child'),
          targetId: PersonId('mgf'),
        );
        expect(r.primaryCode, RelationCode.maternalGrandfather);
      },
    );

    test('double cousin yields two distinct lineage meanings', () {
      // Two brothers F1,F2 with parents GF/GM; two sisters M1,M2 with parents GF2/GM2.
      // Marriages: F1-M1 and F2-M2 (cousin marriage both sides).
      // Children: C1 (F1,M1), C2 (F2,M2). C1 and C2 are double cousins.
      final tree = testTree(
        people: [
          testPerson('gfP', sex: PersonSex.male),
          testPerson('gmP', sex: PersonSex.female),
          testPerson('gfM', sex: PersonSex.male),
          testPerson('gmM', sex: PersonSex.female),
          testPerson('f1', sex: PersonSex.male),
          testPerson('f2', sex: PersonSex.male),
          testPerson('m1', sex: PersonSex.female),
          testPerson('m2', sex: PersonSex.female),
          testPerson('c1', sex: PersonSex.male),
          testPerson('c2', sex: PersonSex.male),
        ],
        parentLinks: [
          fatherLink('gfP', 'f1'),
          motherLink('gmP', 'f1'),
          fatherLink('gfP', 'f2'),
          motherLink('gmP', 'f2'),
          fatherLink('gfM', 'm1'),
          motherLink('gmM', 'm1'),
          fatherLink('gfM', 'm2'),
          motherLink('gmM', 'm2'),
          fatherLink('f1', 'c1'),
          motherLink('m1', 'c1'),
          fatherLink('f2', 'c2'),
          motherLink('m2', 'c2'),
        ],
      );
      final engine = KinshipEngine(tree);
      final r = engine.resolve(
        centerId: PersonId('c1'),
        targetId: PersonId('c2'),
      );
      final codes = r.meanings.map((m) => m.code).toSet();
      // Double cousin: one link through the fathers (paternal uncle's son),
      // one through the mothers (maternal aunt's son).
      expect(codes.contains(RelationCode.paternalUncleSon), isTrue);
      expect(codes.contains(RelationCode.maternalAuntSon), isTrue);
      expect(r.provenRelationCount, 2);
    });

    test(
      'R06 property: random small graphs never crash and keep unique codes',
      () {
        final rng = Random(20261229);
        for (int trial = 0; trial < 40; trial++) {
          final int personCount = 6 + rng.nextInt(7);
          final people = <Person>[];
          for (int i = 0; i < personCount; i++) {
            people.add(
              testPerson(
                'p$i',
                sex: rng.nextBool() ? PersonSex.male : PersonSex.female,
              ),
            );
          }
          final links = <ParentLink>[];
          // Build a layered DAG to avoid cycles: person i's parents are from lower indices.
          for (int child = 2; child < personCount; child++) {
            int? fatherIndex;
            int? motherIndex;
            if (rng.nextDouble() < 0.7) {
              fatherIndex = rng.nextInt(child);
              links.add(fatherLink('p$fatherIndex', 'p$child'));
            }
            if (rng.nextDouble() < 0.7) {
              // avoid same person acting as both father and mother of one child
              int m = rng.nextInt(child);
              if (fatherIndex != null) {
                while (m == fatherIndex) {
                  m = rng.nextInt(child);
                }
              }
              motherIndex = m;
              links.add(motherLink('p$motherIndex', 'p$child'));
            }
          }
          // Add a cousin-marriage style cross link by ensuring two siblings share parents
          // (already possible above). No unions needed for blood search.
          final tree = testTree(people: people, parentLinks: links);
          final engine = KinshipEngine(tree);
          for (int a = 0; a < personCount; a++) {
            for (int b = a + 1; b < personCount; b++) {
              final r = engine.resolve(
                centerId: PersonId('p$a'),
                targetId: PersonId('p$b'),
              );
              expect(r.meanings, isNotEmpty);
              final codes = r.meanings.map((m) => m.code).toList();
              expect(
                codes.toSet().length,
                codes.length,
                reason: 'duplicate codes in trial $trial',
              );
              if (!r.isComplete) {
                expect(r.additionalRelationCount, isNull);
              }
            }
          }
        }
      },
    );
  });
}
